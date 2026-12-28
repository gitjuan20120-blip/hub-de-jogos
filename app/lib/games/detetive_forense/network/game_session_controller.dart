import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/network/network_info_service.dart';
import '../../../core/network/p2p_online_transport.dart';
import '../../../core/network/p2p_session_bridge.dart';
import '../../../core/voice/voice_chat_service.dart';
import '../../../core/voice/voice_widgets.dart';
import '../engine/game_engine.dart';
import '../models/game_models.dart';
import 'local_host_server.dart';

class GameSessionController extends ChangeNotifier implements VoiceSessionView {
  @override
  final VoiceChatService voice = VoiceChatService();

  @override
  NetworkConnectionType get activeConnectionType =>
      _state?.connectionType ?? NetworkConnectionType.wifi;
  final LocalHostServer _hostServer = LocalHostServer();
  final GameEngine _localDemoEngine = GameEngine();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _localBotTimer;
  final P2pSessionBridge _p2p = P2pSessionBridge();

  GameState? _state;
  GameState? _localAuthoritativeState;
  String? _selfId;
  String? _errorMessage;
  bool _isConnecting = false;
  bool _isLocalDemoMode = false;
  bool _isDisposed = false;
  final Map<String, double> _remoteVoiceLevels = {};

  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  void _safeNotify() {
    notifyListeners();
  }

  GameState? get state => _state;
  String? get selfId => _selfId;
  String? get errorMessage => _errorMessage;
  bool get isConnecting => _isConnecting;
  bool get isInSession => _state != null;
  bool get isLocalDemoMode => _isLocalDemoMode;
  @override
  bool get isP2pOnline => _p2p.isActive;
  String get p2pStatusText => _p2p.statusText;
  List<String> get p2pConnectedRelays => _p2p.connectedRelays;
  int get p2pRemotePeersCount => _p2p.remotePeersCount;

  PlayerState? get selfPlayer => _state?.playerById(_selfId);
  bool get isHost => selfPlayer?.isHost ?? false;

  /// Retorna o nível de áudio atual (0.0 a 1.0) de um jogador na sala.
  double voiceLevelForPlayer(String playerId) {
    final player = _state?.playerById(playerId);
    if (player != null && player.isMuted) return 0.0;
    if (playerId == _selfId) {
      return voice.localAudioLevel;
    }
    final reported = _remoteVoiceLevels[playerId] ?? 0.0;
    final measured = voice.peerAudioLevels[playerId] ?? 0.0;
    return max(reported, measured);
  }

  bool isPlayerSpeaking(String playerId) =>
      voiceLevelForPlayer(playerId) >= VoiceChatService.speakingThreshold;

  /// Lista discreta de jogadores falando neste instante (para sobreposição estilo Discord).
  @override
  List<SpeakingParticipant> get activeSpeakers {
    final s = _state;
    if (s == null) return const [];
    final speakers = <SpeakingParticipant>[];
    for (final p in s.players) {
      if (p.isMuted) continue;
      final level = voiceLevelForPlayer(p.id);
      if (level >= VoiceChatService.speakingThreshold) {
        speakers.add(SpeakingParticipant(
          playerId: p.id,
          name: p.name,
          isSelf: p.id == _selfId,
          level: level,
        ));
      }
    }
    speakers.sort((a, b) => b.level.compareTo(a.level));
    return speakers;
  }

  GameSessionController() {
    voice.addListener(_onVoiceChanged);
  }

  void _onVoiceChanged() {
    _safeNotify();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  String _generatePlayerId() {
    final rng = Random();
    return 'p_${DateTime.now().millisecondsSinceEpoch}_${rng.nextInt(99999)}';
  }

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    return List.generate(4, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  /// Cria uma sala real via Wi-Fi (primário) ou LAN (Android/iOS/Desktop),
  /// ou cria uma sala local interativa quando executado no navegador Web.
  Future<bool> createRoom({
    required String hostName,
    required String roomName,
    required int targetPlayerCount,
    NetworkConnectionType preferredConnection = NetworkConnectionType.wifi,
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    notifyListeners();

    final playerId = _generatePlayerId();
    _selfId = playerId;

    if (NetworkInfoService.supportsEmbeddedServer) {
      try {
        final info = await _hostServer.start(
          roomName: roomName,
          hostId: playerId,
          hostName: hostName,
          targetPlayerCount: targetPlayerCount,
          preferredConnection: preferredConnection,
        );
        final ok = await _connectWebSocket(
          hostIp: '127.0.0.1',
          port: info.port,
          playerId: playerId,
          playerName: hostName,
        );
        _isConnecting = false;
        notifyListeners();
        return ok;
      } catch (e) {
        _errorMessage = 'Não foi possível iniciar a sala Wi-Fi: $e';
        _isConnecting = false;
        notifyListeners();
        return false;
      }
    }

    _isLocalDemoMode = true;
    final primary = await NetworkInfoService.pickPrimaryAddress(
      preferred: preferredConnection,
    );
    _localAuthoritativeState = _localDemoEngine.createLobby(
      roomCode: _generateRoomCode(),
      roomName: roomName,
      hostIp: primary.ip,
      hostPort: LocalHostServer.defaultPort,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: targetPlayerCount,
      hostId: playerId,
      hostName: hostName,
    );

    _syncLocalDemoView();
    _localBotTimer = Timer.periodic(
      const Duration(milliseconds: 1100),
      (_) => _tickLocalBots(),
    );

    await voice.initialize(
      selfId: playerId,
      signalSender: (_) {},
    );

    _isConnecting = false;
    notifyListeners();
    return true;
  }

  /// Entra em uma sala existente via Wi-Fi (descoberta automática ou IP digitado).
  Future<bool> joinRoom({
    required String hostIp,
    required int port,
    required String playerName,
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    notifyListeners();

    final playerId = _generatePlayerId();
    _selfId = playerId;

    final ok = await _connectWebSocket(
      hostIp: hostIp.trim(),
      port: port,
      playerId: playerId,
      playerName: playerName.trim().isEmpty ? 'Detetive' : playerName.trim(),
    );

    _isConnecting = false;
    notifyListeners();
    return ok;
  }

  Future<bool> _connectWebSocket({
    required String hostIp,
    required int port,
    required String playerId,
    required String playerName,
  }) async {
    try {
      final uri = Uri.parse('ws://$hostIp:$port/ws');
      final channel = WebSocketChannel.connect(uri);
      await channel.ready.timeout(const Duration(seconds: 6));
      _channel = channel;

      final firstStateCompleter = Completer<bool>();

      _wsSub = channel.stream.listen(
        (raw) {
          try {
            final decoded = jsonDecode(raw as String);
            if (decoded is! Map<String, dynamic>) return;
            final type = decoded['type'] as String? ?? '';

            if (type == 'state') {
              final stateGameId = decoded['gameId'] as String?;
              if (stateGameId != null && stateGameId != 'detetive_forense') {
                _errorMessage = 'Esta sala pertence a outro jogo do Hub.';
                if (!firstStateCompleter.isCompleted) {
                  firstStateCompleter.complete(false);
                }
                notifyListeners();
                return;
              }
              _state = GameState.fromJson(
                  decoded['state'] as Map<String, dynamic>);
              _errorMessage = null;
              if (!firstStateCompleter.isCompleted) {
                firstStateCompleter.complete(true);
              }
              notifyListeners();
            } else if (type == 'error') {
              _errorMessage = decoded['message'] as String? ?? 'Erro na sala.';
              if (!firstStateCompleter.isCompleted) {
                firstStateCompleter.complete(false);
              }
              notifyListeners();
            } else if (type == 'voice_levels') {
              final rawLevels =
                  (decoded['levels'] as Map<String, dynamic>?) ?? const {};
              _remoteVoiceLevels
                ..clear()
                ..addEntries(
                  rawLevels.entries.map(
                    (e) => MapEntry(e.key, (e.value as num).toDouble()),
                  ),
                );
              notifyListeners();
            } else if (type == 'rtc_peer_joined') {
              final peerId = decoded['peerId'] as String?;
              if (peerId != null) {
                voice.onPeerJoined(peerId);
              }
            } else if (type == 'rtc_peer_left') {
              final peerId = decoded['peerId'] as String?;
              if (peerId != null) {
                voice.removePeer(peerId);
              }
            } else if (type == 'rtc_offer' ||
                type == 'rtc_answer' ||
                type == 'rtc_ice') {
              voice.handleSignal(decoded);
            }
          } catch (_) {}
        },
        onError: (err) {
          _errorMessage = 'Conexão perdida com a sala Wi-Fi.';
          if (!firstStateCompleter.isCompleted) {
            firstStateCompleter.complete(false);
          }
          notifyListeners();
        },
        onDone: () {
          if (!firstStateCompleter.isCompleted) {
            firstStateCompleter.complete(false);
          }
        },
      );

      channel.sink.add(jsonEncode({
        'type': 'join',
        'gameId': 'detetive_forense',
        'playerId': playerId,
        'name': playerName,
      }));

      final connected = await firstStateCompleter.future
          .timeout(const Duration(seconds: 6), onTimeout: () => false);

      if (!connected) {
        _errorMessage ??=
            'Não foi possível entrar na sala em $hostIp:$port. Verifique se ambos estão no mesmo Wi-Fi.';
        await leaveSession();
        return false;
      }

      await voice.initialize(
        selfId: playerId,
        signalSender: (signal) => _sendRaw(signal),
        onLocalActivity: (level, speaking) => _sendRaw({
          'type': 'voice_activity',
          'isSpeaking': speaking,
          'level': level,
        }),
      );

      return true;
    } catch (e) {
      _errorMessage =
          'Falha ao conectar em $hostIp:$port. Verifique o IP e se estão no mesmo Wi-Fi.';
      await leaveSession();
      return false;
    }
  }

  // ==================== MODO ONLINE P2P (WebRTC) ====================

  Future<bool> createOnlineP2pRoom({
    required String hostName,
    required String roomName,
    required int targetPlayerCount,
    P2pIceConfig iceConfig = const P2pIceConfig(),
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    notifyListeners();

    final playerId = _generatePlayerId();
    final roomCode = _generateRoomCode();
    final cleanHost = hostName.trim().isEmpty ? 'Anfitrião' : hostName.trim();
    final cleanRoom =
        roomName.trim().isEmpty ? 'Caso Deception Online' : roomName.trim();
    _selfId = playerId;

    final startRes = await _p2p.startHost(
      gameId: 'detetive_forense',
      gameDisplayName: 'Deception',
      roomCode: roomCode,
      hostPlayerId: playerId,
      roomName: cleanRoom,
      hostName: cleanHost,
      iceConfig: iceConfig,
      voice: voice,
      onClientJoin: _onP2pClientJoin,
      onClientAction: _handleAuthoritativeAction,
      onClientDisconnected: _onP2pClientDisconnected,
      onVoiceLevelsUpdated: (levels) {
        _remoteVoiceLevels
          ..clear()
          ..addAll(levels);
        notifyListeners();
      },
      onStatusNotify: notifyListeners,
    );

    if (!startRes.ok) {
      _errorMessage = startRes.error;
      await leaveSession();
      _isConnecting = false;
      notifyListeners();
      return false;
    }

    _localAuthoritativeState = _localDemoEngine.createLobby(
      roomCode: roomCode,
      roomName: cleanRoom,
      hostIp: 'P2P • $roomCode',
      hostPort: LocalHostServer.defaultPort,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: targetPlayerCount,
      hostId: playerId,
      hostName: cleanHost,
    );
    _broadcastP2pHostState();
    _localBotTimer = Timer.periodic(
      const Duration(milliseconds: 1100),
      (_) => _tickLocalBots(),
    );

    _isConnecting = false;
    notifyListeners();
    return true;
  }

  Future<bool> joinOnlineP2pRoom({
    required String roomCode,
    required String playerName,
    P2pIceConfig iceConfig = const P2pIceConfig(),
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    notifyListeners();

    final playerId = _generatePlayerId();
    final cleanName =
        playerName.trim().isEmpty ? 'Detetive' : playerName.trim();
    _selfId = playerId;

    final res = await _p2p.startClient(
      gameId: 'detetive_forense',
      roomCode: roomCode,
      clientPlayerId: playerId,
      playerName: cleanName,
      iceConfig: iceConfig,
      voice: voice,
      onStateReceived: (stateMap) {
        _state = GameState.fromJson(stateMap);
        _errorMessage = null;
        notifyListeners();
      },
      onErrorMessage: (msg) {
        _errorMessage = msg;
        notifyListeners();
      },
      onVoiceLevelsUpdated: (levels) {
        _remoteVoiceLevels
          ..clear()
          ..addAll(levels);
        notifyListeners();
      },
      onDisconnected: () {
        _errorMessage = 'Túnel P2P encerrado pelo anfitrião ou queda de rede.';
        notifyListeners();
      },
      onStatusNotify: notifyListeners,
    );

    if (!res.ok) {
      _errorMessage = res.error;
      await leaveSession();
      _isConnecting = false;
      notifyListeners();
      return false;
    }

    _isConnecting = false;
    notifyListeners();
    return true;
  }

  void _onP2pClientJoin(String peerId, String pid, String name) {
    final auth = _localAuthoritativeState;
    if (auth == null) return;
    final existing = auth.playerById(pid);
    if (existing != null) {
      _localAuthoritativeState = auth.copyWith(
        players: auth.players
            .map((p) => p.id == pid ? p.copyWith(isConnected: true) : p)
            .toList(),
      );
      _p2p.bindAcceptedClient(peerId, pid);
      _broadcastP2pHostState();
      return;
    }
    final res = _localDemoEngine.addPlayer(auth, playerId: pid, name: name);
    if (!res.isOk) {
      _p2p.sendErrorToPeer(peerId, res.error ?? 'Sala cheia ou partida iniciada.');
      return;
    }
    _localAuthoritativeState = res.state;
    _p2p.bindAcceptedClient(peerId, pid);
    _broadcastP2pHostState();
  }

  void _onP2pClientDisconnected(String pid) {
    final auth = _localAuthoritativeState;
    if (auth == null) return;
    _localAuthoritativeState = auth.copyWith(
      players: auth.players
          .map((p) => p.id == pid ? p.copyWith(isConnected: false) : p)
          .toList(),
    );
    _broadcastP2pHostState();
  }

  void _broadcastP2pHostState() {
    final auth = _localAuthoritativeState;
    if (auth == null || _selfId == null) return;
    _state = auth.forPlayer(_selfId!);
    _p2p.broadcastStatePerPlayer((pid) => auth.forPlayer(pid).toJson());
    notifyListeners();
  }

  void _sendRaw(Map<String, dynamic> payload) {
    if (_p2p.isClient) {
      _p2p.sendFromClient(payload);
      return;
    }
    if ((_p2p.isHost || _isLocalDemoMode) && _selfId != null) {
      _handleAuthoritativeAction(_selfId!, payload);
      return;
    }
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _handleAuthoritativeAction(String pid, Map<String, dynamic> payload) {
    if (_localAuthoritativeState == null || _selfId == null) return;
    final actor = _localAuthoritativeState!.playerById(pid);
    if (actor == null) return;
    final type = payload['type'] as String? ?? '';
    EngineResult res = EngineResult(_localAuthoritativeState!);

    switch (type) {
      case 'update_target_count':
        if (!actor.isHost) return;
        res = _localDemoEngine.updateTargetPlayerCount(
          _localAuthoritativeState!,
          (payload['count'] as num).toInt(),
        );
        break;
      case 'add_bot':
        if (!actor.isHost) return;
        final n = _localAuthoritativeState!.players.length + 1;
        res = _localDemoEngine.addPlayer(
          _localAuthoritativeState!,
          playerId: 'bot_${DateTime.now().microsecondsSinceEpoch}_$n',
          name: 'Detetive Bot $n',
          isBot: true,
        );
        break;
      case 'fill_bots':
        if (!actor.isHost) return;
        var cur = _localAuthoritativeState!;
        while (cur.players.length < cur.targetPlayerCount) {
          final n = cur.players.length + 1;
          final r = _localDemoEngine.addPlayer(
            cur,
            playerId: 'bot_${DateTime.now().microsecondsSinceEpoch}_$n',
            name: 'Detetive Bot $n',
            isBot: true,
          );
          if (!r.isOk) break;
          cur = r.state;
        }
        res = EngineResult(cur);
        break;
      case 'remove_player':
        if (!actor.isHost) return;
        res = _localDemoEngine.removePlayer(
          _localAuthoritativeState!,
          payload['targetId'] as String,
        );
        break;
      case 'start_game':
        if (!actor.isHost) return;
        res = _localDemoEngine.startGame(_localAuthoritativeState!);
        break;
      case 'reset_to_lobby':
        if (!actor.isHost) return;
        res = EngineResult(
            _localDemoEngine.resetToLobby(_localAuthoritativeState!));
        break;
      case 'toggle_mute':
        res = _localDemoEngine.toggleMute(
          _localAuthoritativeState!,
          pid,
          payload['isMuted'] as bool? ?? false,
        );
        break;
      case 'chat':
        res = _localDemoEngine.addChatMessage(
          _localAuthoritativeState!,
          senderId: pid,
          text: payload['text'] as String? ?? '',
        );
        break;
      case 'confirm_role_seen':
        res = _localDemoEngine.confirmRoleSeen(_localAuthoritativeState!, pid);
        break;
      case 'accomplice_suggest_crime':
        res = _localDemoEngine.accompliceSuggestCrime(
          _localAuthoritativeState!,
          playerId: pid,
          weaponId: payload['weaponId'] as String,
          clueId: payload['clueId'] as String,
        );
        break;
      case 'murderer_select_crime':
        res = _localDemoEngine.murdererSelectCrime(
          _localAuthoritativeState!,
          playerId: pid,
          weaponId: payload['weaponId'] as String,
          clueId: payload['clueId'] as String,
        );
        break;
      case 'witness_confirm_seen':
        res = _localDemoEngine.witnessConfirmSeen(
            _localAuthoritativeState!, pid);
        break;
      case 'scientist_setup_round1':
        final rawScenes =
            (payload['sceneOptionIndices'] as Map<String, dynamic>?) ?? {};
        res = _localDemoEngine.scientistSubmitRound1Setup(
          _localAuthoritativeState!,
          playerId: pid,
          causeOptionIndex: (payload['causeOptionIndex'] as num).toInt(),
          selectedLocationTileId: payload['selectedLocationTileId'] as String,
          locationOptionIndex: (payload['locationOptionIndex'] as num).toInt(),
          sceneOptionIndices:
              rawScenes.map((k, v) => MapEntry(k, (v as num).toInt())),
        );
        break;
      case 'finish_speaking_turn':
        res = _localDemoEngine.finishSpeakingTurn(
            _localAuthoritativeState!, pid);
        break;
      case 'scientist_place_next_tile':
        res = _localDemoEngine.scientistPlaceNextRoundTile(
          _localAuthoritativeState!,
          playerId: pid,
          optionIndex: (payload['optionIndex'] as num).toInt(),
        );
        break;
      case 'submit_accusation':
        res = _localDemoEngine.submitBadgeAccusation(
          _localAuthoritativeState!,
          accuserId: pid,
          targetPlayerId: payload['targetPlayerId'] as String,
          weaponId: payload['weaponId'] as String,
          clueId: payload['clueId'] as String,
        );
        break;
      case 'event_countdown':
        final rawOpts =
            (payload['newTileOptionIndices'] as Map<String, dynamic>?) ?? {};
        res = _localDemoEngine.resolveCountdownEvent(
          _localAuthoritativeState!,
          playerId: pid,
          replaceBoardTileIds:
              (payload['replaceBoardTileIds'] as List<dynamic>).cast<String>(),
          newTileOptionIndices:
              rawOpts.map((k, v) => MapEntry(k, (v as num).toInt())),
        );
        break;
      case 'event_excluded_evidence':
        res = _localDemoEngine.resolveExcludedEvidencePick(
          _localAuthoritativeState!,
          playerId: pid,
          clueId: payload['clueId'] as String,
        );
        break;
      case 'event_false_clue':
        res = _localDemoEngine.resolveFalseClueEvent(
          _localAuthoritativeState!,
          playerId: pid,
          boardTileId: payload['boardTileId'] as String,
          newOptionIndex: (payload['newOptionIndex'] as num).toInt(),
        );
        break;
      case 'event_valuable_clue':
        res = _localDemoEngine.resolveValuableClueEvent(
          _localAuthoritativeState!,
          playerId: pid,
          chosenNewTileId: payload['chosenNewTileId'] as String,
          replaceBoardTileId: payload['replaceBoardTileId'] as String,
          newOptionIndex: (payload['newOptionIndex'] as num).toInt(),
        );
        break;
      case 'event_secret_testimony_witness':
        res = _localDemoEngine.resolveSecretTestimonyWitnessPick(
          _localAuthoritativeState!,
          playerId: pid,
          boardTileId: payload['boardTileId'] as String,
        );
        break;
      case 'event_secret_testimony_scientist':
        res = _localDemoEngine.resolveSecretTestimonyScientistMark(
          _localAuthoritativeState!,
          playerId: pid,
          optionIndex: (payload['optionIndex'] as num).toInt(),
        );
        break;
      case 'accomplice_suggest_witness':
        res = _localDemoEngine.accompliceSuggestWitness(
          _localAuthoritativeState!,
          playerId: pid,
          suspectedWitnessId: payload['suspectedWitnessId'] as String,
        );
        break;
      case 'murderer_guess_witness':
        res = _localDemoEngine.murdererGuessWitness(
          _localAuthoritativeState!,
          playerId: pid,
          suspectedWitnessId: payload['suspectedWitnessId'] as String,
        );
        break;
    }

    if (!res.isOk) {
      if (pid == _selfId) {
        _errorMessage = res.error;
        notifyListeners();
      } else {
        _p2p.sendErrorToPlayer(pid, res.error ?? 'Ação inválida.');
      }
      return;
    }

    _localAuthoritativeState = res.state;
    _errorMessage = null;
    if (_p2p.isHost) {
      _broadcastP2pHostState();
    } else {
      _syncLocalDemoView();
      notifyListeners();
    }
  }

  void _tickLocalBots() {
    if ((!_isLocalDemoMode && !_p2p.isHost) ||
        _localAuthoritativeState == null) {
      return;
    }
    final next = _localDemoEngine.stepBotIfNeeded(_localAuthoritativeState!);
    if (next != null) {
      _localAuthoritativeState = next;
      if (_p2p.isHost) {
        _broadcastP2pHostState();
      } else {
        _syncLocalDemoView();
        notifyListeners();
      }
    }
  }

  void _syncLocalDemoView() {
    if (_localAuthoritativeState == null || _selfId == null) return;
    _state = _localAuthoritativeState!.forPlayer(_selfId!);
  }

  // ==================== AÇÕES PÚBLICAS DO USUÁRIO ====================

  @override
  void toggleVoiceMute() {
    voice.toggleMute();
    _sendRaw({'type': 'toggle_mute', 'isMuted': voice.isMuted});
  }

  void updateTargetPlayerCount(int count) =>
      _sendRaw({'type': 'update_target_count', 'count': count});

  void addBot() => _sendRaw({'type': 'add_bot'});

  void fillWithBots() => _sendRaw({'type': 'fill_bots'});

  void removePlayer(String targetId) =>
      _sendRaw({'type': 'remove_player', 'targetId': targetId});

  void startGame() => _sendRaw({'type': 'start_game'});

  void resetToLobby() => _sendRaw({'type': 'reset_to_lobby'});

  void sendChat(String text) => _sendRaw({'type': 'chat', 'text': text});

  void confirmRoleSeen() => _sendRaw({'type': 'confirm_role_seen'});

  void accompliceSuggestCrime(String weaponId, String clueId) => _sendRaw({
        'type': 'accomplice_suggest_crime',
        'weaponId': weaponId,
        'clueId': clueId,
      });

  void murdererSelectCrime(String weaponId, String clueId) => _sendRaw({
        'type': 'murderer_select_crime',
        'weaponId': weaponId,
        'clueId': clueId,
      });

  void witnessConfirmSeen() => _sendRaw({'type': 'witness_confirm_seen'});

  void scientistSubmitRound1Setup({
    required int causeOptionIndex,
    required String selectedLocationTileId,
    required int locationOptionIndex,
    required Map<String, int> sceneOptionIndices,
  }) =>
      _sendRaw({
        'type': 'scientist_setup_round1',
        'causeOptionIndex': causeOptionIndex,
        'selectedLocationTileId': selectedLocationTileId,
        'locationOptionIndex': locationOptionIndex,
        'sceneOptionIndices': sceneOptionIndices,
      });

  void finishSpeakingTurn() => _sendRaw({'type': 'finish_speaking_turn'});

  void scientistPlaceNextTile(int optionIndex) => _sendRaw({
        'type': 'scientist_place_next_tile',
        'optionIndex': optionIndex,
      });

  void submitAccusation({
    required String targetPlayerId,
    required String weaponId,
    required String clueId,
  }) =>
      _sendRaw({
        'type': 'submit_accusation',
        'targetPlayerId': targetPlayerId,
        'weaponId': weaponId,
        'clueId': clueId,
      });

  void resolveCountdownEvent({
    required List<String> replaceBoardTileIds,
    required Map<String, int> newTileOptionIndices,
  }) =>
      _sendRaw({
        'type': 'event_countdown',
        'replaceBoardTileIds': replaceBoardTileIds,
        'newTileOptionIndices': newTileOptionIndices,
      });

  void resolveExcludedEvidencePick(String clueId) => _sendRaw({
        'type': 'event_excluded_evidence',
        'clueId': clueId,
      });

  void resolveFalseClueEvent({
    required String boardTileId,
    required int newOptionIndex,
  }) =>
      _sendRaw({
        'type': 'event_false_clue',
        'boardTileId': boardTileId,
        'newOptionIndex': newOptionIndex,
      });

  void resolveValuableClueEvent({
    required String chosenNewTileId,
    required String replaceBoardTileId,
    required int newOptionIndex,
  }) =>
      _sendRaw({
        'type': 'event_valuable_clue',
        'chosenNewTileId': chosenNewTileId,
        'replaceBoardTileId': replaceBoardTileId,
        'newOptionIndex': newOptionIndex,
      });

  void resolveSecretTestimonyWitnessPick(String boardTileId) => _sendRaw({
        'type': 'event_secret_testimony_witness',
        'boardTileId': boardTileId,
      });

  void resolveSecretTestimonyScientistMark(int optionIndex) => _sendRaw({
        'type': 'event_secret_testimony_scientist',
        'optionIndex': optionIndex,
      });

  void accompliceSuggestWitness(String suspectedWitnessId) => _sendRaw({
        'type': 'accomplice_suggest_witness',
        'suspectedWitnessId': suspectedWitnessId,
      });

  void murdererGuessWitness(String suspectedWitnessId) => _sendRaw({
        'type': 'murderer_guess_witness',
        'suspectedWitnessId': suspectedWitnessId,
      });

  Future<void> leaveSession({bool notify = true}) async {
    _localBotTimer?.cancel();
    _localBotTimer = null;
    await _wsSub?.cancel();
    _wsSub = null;
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    await _p2p.stop();
    await voice.disposeVoice(notify: notify);
    await _hostServer.stop();
    _remoteVoiceLevels.clear();
    _state = null;
    _localAuthoritativeState = null;
    _selfId = null;
    _isLocalDemoMode = false;
    if (notify && !_isDisposed) _safeNotify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    voice.removeListener(_onVoiceChanged);
    unawaited(leaveSession(notify: false));
    voice.dispose();
    super.dispose();
  }
}
