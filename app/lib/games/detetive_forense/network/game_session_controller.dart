import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/network/network_info_service.dart';
import '../../../core/network/online_server_config.dart';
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
    required NetworkConnectionType preferredConnection,
    bool? useOnline,
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    notifyListeners();

    final playerId = _generatePlayerId();
    _selfId = playerId;

    final onlineCfg = OnlineServerConfig.instance;
    if (!onlineCfg.isInitialized) await onlineCfg.initialize();
    final wantOnline =
        useOnline ?? (onlineCfg.useOnlineMode && onlineCfg.webSocketUri != null);

    if (wantOnline && onlineCfg.webSocketUri != null) {
      final ok = await _connectWebSocketUri(
        uri: onlineCfg.webSocketUri!,
        handshake: {
          'type': 'create_room',
          'gameId': 'detetive_forense',
          'roomName': roomName,
          'playerId': playerId,
          'name': hostName,
          'targetPlayerCount': targetPlayerCount,
        },
        playerId: playerId,
        isOnline: true,
      );
      if (ok || !kIsWeb) {
        _isConnecting = false;
        notifyListeners();
        return ok;
      }
    }

    // Se plataforma suporta servidor embarcado (Android/iOS/Desktop)
    if (!wantOnline && NetworkInfoService.supportsEmbeddedServer) {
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
        _errorMessage = 'Não foi possível iniciar o servidor Wi-Fi/LAN: $e';
        _isConnecting = false;
        notifyListeners();
        return false;
      }
    }

    // Fallback Web (funciona 100% no navegador com Bots opcionais no lobby)
    _isLocalDemoMode = true;
    final primary = await NetworkInfoService.pickPrimaryAddress(
      preferred: preferredConnection,
    );
    _localAuthoritativeState = _localDemoEngine.createLobby(
      roomCode: _generateRoomCode(),
      roomName: roomName,
      hostIp: primary.ip,
      hostPort: LocalHostServer.defaultPort,
      connectionType: NetworkConnectionType.localDemo,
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

  /// Entra em uma sala Online pelo código de 4 letras.
  Future<bool> joinOnlineRoom({
    required String roomCode,
    required String playerName,
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    notifyListeners();

    final cfg = OnlineServerConfig.instance;
    if (!cfg.isInitialized) await cfg.initialize();
    final wsUri = cfg.webSocketUri;
    if (wsUri == null) {
      _errorMessage = 'Nenhum servidor online configurado no Hub.';
      _isConnecting = false;
      notifyListeners();
      return false;
    }

    final playerId = _generatePlayerId();
    _selfId = playerId;

    final ok = await _connectWebSocketUri(
      uri: wsUri,
      handshake: {
        'type': 'join',
        'gameId': 'detetive_forense',
        'roomCode': roomCode.trim().toUpperCase(),
        'playerId': playerId,
        'name': playerName.trim().isEmpty ? 'Detetive' : playerName.trim(),
      },
      playerId: playerId,
      isOnline: true,
    );
    _isConnecting = false;
    notifyListeners();
    return ok;
  }

  /// Entra em uma sala existente via Wi-Fi ou LAN (IP descoberto automaticamente ou digitado).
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
  }) =>
      _connectWebSocketUri(
        uri: Uri.parse('ws://$hostIp:$port/ws'),
        handshake: {
          'type': 'join',
          'gameId': 'detetive_forense',
          'playerId': playerId,
          'name': playerName,
        },
        playerId: playerId,
        isOnline: false,
      );

  Future<bool> _connectWebSocketUri({
    required Uri uri,
    required Map<String, dynamic> handshake,
    required String playerId,
    required bool isOnline,
  }) async {
    try {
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
          _errorMessage = isOnline
              ? 'Conexão perdida com o Servidor Online.'
              : 'Conexão perdida com a sala Wi-Fi/LAN.';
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

      channel.sink.add(jsonEncode(handshake));

      final connected = await firstStateCompleter.future
          .timeout(const Duration(seconds: 6), onTimeout: () => false);

      if (!connected) {
        _errorMessage ??= isOnline
            ? 'Não foi possível entrar na sala online. Verifique o código.'
            : 'Não foi possível entrar na sala em ${uri.host}:${uri.port}. Verifique se ambos estão na mesma rede Wi-Fi ou LAN.';
        await leaveSession();
        return false;
      }

      // Inicializa Chat de Voz WebRTC P2P sobre a mesma conexão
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
      _errorMessage = isOnline
          ? 'Falha ao conectar no servidor online (${uri.host}).'
          : 'Falha ao conectar em ${uri.host}:${uri.port}. Verifique o IP e a rede Wi-Fi/LAN.';
      await leaveSession();
      return false;
    }
  }

  void _sendRaw(Map<String, dynamic> payload) {
    if (_isLocalDemoMode) {
      _handleLocalDemoAction(payload);
      return;
    }
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _handleLocalDemoAction(Map<String, dynamic> payload) {
    if (_localAuthoritativeState == null || _selfId == null) return;
    final pid = _selfId!;
    final type = payload['type'] as String? ?? '';
    EngineResult res = EngineResult(_localAuthoritativeState!);

    switch (type) {
      case 'update_target_count':
        res = _localDemoEngine.updateTargetPlayerCount(
          _localAuthoritativeState!,
          (payload['count'] as num).toInt(),
        );
        break;
      case 'add_bot':
        final n = _localAuthoritativeState!.players.length + 1;
        res = _localDemoEngine.addPlayer(
          _localAuthoritativeState!,
          playerId: 'bot_${DateTime.now().microsecondsSinceEpoch}_$n',
          name: 'Detetive Bot $n',
          isBot: true,
        );
        break;
      case 'fill_bots':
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
        res = _localDemoEngine.removePlayer(
          _localAuthoritativeState!,
          payload['targetId'] as String,
        );
        break;
      case 'start_game':
        res = _localDemoEngine.startGame(_localAuthoritativeState!);
        break;
      case 'reset_to_lobby':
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
      _errorMessage = res.error;
      notifyListeners();
      return;
    }

    _localAuthoritativeState = res.state;
    _errorMessage = null;
    _syncLocalDemoView();
    notifyListeners();
  }

  void _tickLocalBots() {
    if (!_isLocalDemoMode || _localAuthoritativeState == null) return;
    final next = _localDemoEngine.stepBotIfNeeded(_localAuthoritativeState!);
    if (next != null) {
      _localAuthoritativeState = next;
      _syncLocalDemoView();
      notifyListeners();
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
