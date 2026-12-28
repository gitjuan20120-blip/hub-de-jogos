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
import '../engine/scout_engine.dart';
import '../models/scout_models.dart';
import 'scout_host_server.dart';

class ScoutSessionController extends ChangeNotifier
    implements VoiceSessionView {
  @override
  final VoiceChatService voice = VoiceChatService();

  final ScoutHostServer _hostServer = ScoutHostServer();
  final ScoutEngine _localEngine = ScoutEngine();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _localBotTimer;
  final P2pSessionBridge _p2p = P2pSessionBridge();

  ScoutState? _state;
  ScoutState? _localAuthoritative;
  String? _selfId;
  String? _errorMessage;
  bool _isConnecting = false;
  bool _isLocalFallback = false;
  bool _isDisposed = false;
  final Map<String, double> _remoteVoiceLevels = {};

  ScoutSessionController() {
    voice.addListener(_onVoiceChanged);
  }

  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  void _onVoiceChanged() => notifyListeners();

  ScoutState? get state => _state;
  String? get selfId => _selfId;
  String? get errorMessage => _errorMessage;
  bool get isConnecting => _isConnecting;
  @override
  bool get isP2pOnline => _p2p.isActive;
  String get p2pStatusText => _p2p.statusText;
  List<String> get p2pConnectedRelays => _p2p.connectedRelays;
  int get p2pRemotePeersCount => _p2p.remotePeersCount;
  ScoutPlayer? get selfPlayer => _state?.playerById(_selfId);
  bool get isHost => selfPlayer?.isHost ?? false;

  @override
  NetworkConnectionType get activeConnectionType =>
      _state?.connectionType ?? NetworkConnectionType.wifi;

  double voiceLevelForPlayer(String playerId) {
    final p = _state?.playerById(playerId);
    if (p != null && p.isMuted) return 0.0;
    if (playerId == _selfId) return voice.localAudioLevel;
    return max(
      _remoteVoiceLevels[playerId] ?? 0.0,
      voice.peerAudioLevels[playerId] ?? 0.0,
    );
  }

  @override
  List<SpeakingParticipant> get activeSpeakers {
    final s = _state;
    if (s == null) return const [];
    final list = <SpeakingParticipant>[];
    for (final p in s.players) {
      if (p.isMuted) continue;
      final lvl = voiceLevelForPlayer(p.id);
      if (lvl >= VoiceChatService.speakingThreshold) {
        list.add(SpeakingParticipant(
          playerId: p.id,
          name: p.name,
          isSelf: p.id == _selfId,
          level: lvl,
        ));
      }
    }
    list.sort((a, b) => b.level.compareTo(a.level));
    return list;
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  String _generatePlayerId() =>
      'sc_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}';

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    return List.generate(4, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  Future<bool> createRoom({
    required String hostName,
    required String roomName,
    required int targetPlayerCount,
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
        _errorMessage = 'Não foi possível criar a sala Scout no Wi-Fi: $e';
        _isConnecting = false;
        notifyListeners();
        return false;
      }
    }

    _isLocalFallback = true;
    final primary = await NetworkInfoService.pickPrimaryAddress();
    _localAuthoritative = _localEngine.createLobby(
      roomCode: _generateRoomCode(),
      roomName: roomName,
      hostIp: primary.ip,
      hostPort: ScoutHostServer.defaultPort,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: targetPlayerCount,
      hostId: playerId,
      hostName: hostName,
    );
    _syncLocalFallbackView();
    _localBotTimer = Timer.periodic(
      const Duration(milliseconds: 1050),
      (_) => _tickLocalBots(),
    );
    await voice.initialize(selfId: playerId, signalSender: (_) {});

    _isConnecting = false;
    notifyListeners();
    return true;
  }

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
      playerName: playerName.trim().isEmpty ? 'Artista' : playerName.trim(),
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

      final completer = Completer<bool>();

      _wsSub = channel.stream.listen(
        (raw) {
          try {
            final decoded = jsonDecode(raw as String);
            if (decoded is! Map<String, dynamic>) return;
            final type = decoded['type'] as String? ?? '';

            if (type == 'state') {
              final stateGameId = decoded['gameId'] as String?;
              if (stateGameId != null && stateGameId != 'scout') {
                _errorMessage = 'Esta sala pertence a outro jogo do Hub.';
                if (!completer.isCompleted) completer.complete(false);
                notifyListeners();
                return;
              }
              _state =
                  ScoutState.fromJson(decoded['state'] as Map<String, dynamic>);
              _errorMessage = null;
              if (!completer.isCompleted) completer.complete(true);
              notifyListeners();
            } else if (type == 'error') {
              _errorMessage = decoded['message'] as String? ?? 'Erro na sala.';
              if (!completer.isCompleted) completer.complete(false);
              notifyListeners();
            } else if (type == 'voice_levels') {
              final rawLevels =
                  (decoded['levels'] as Map<String, dynamic>?) ?? const {};
              _remoteVoiceLevels
                ..clear()
                ..addEntries(
                  rawLevels.entries
                      .map((e) => MapEntry(e.key, (e.value as num).toDouble())),
                );
              notifyListeners();
            } else if (type == 'rtc_peer_joined') {
              final peerId = decoded['peerId'] as String?;
              if (peerId != null) voice.onPeerJoined(peerId);
            } else if (type == 'rtc_peer_left') {
              final peerId = decoded['peerId'] as String?;
              if (peerId != null) voice.removePeer(peerId);
            } else if (type == 'rtc_offer' ||
                type == 'rtc_answer' ||
                type == 'rtc_ice') {
              voice.handleSignal(decoded);
            }
          } catch (_) {}
        },
        onError: (_) {
          _errorMessage = 'Conexão perdida com a sala Wi-Fi.';
          if (!completer.isCompleted) completer.complete(false);
          notifyListeners();
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete(false);
        },
      );

      channel.sink.add(jsonEncode({
        'type': 'join',
        'gameId': 'scout',
        'playerId': playerId,
        'name': playerName,
      }));

      final ok = await completer.future
          .timeout(const Duration(seconds: 6), onTimeout: () => false);
      if (!ok) {
        _errorMessage ??=
            'Não foi possível entrar em $hostIp:$port. Verifique se estão no mesmo Wi-Fi.';
        await leaveSession();
        return false;
      }

      await voice.initialize(
        selfId: playerId,
        signalSender: (sig) => _sendRaw(sig),
        onLocalActivity: (level, speaking) => _sendRaw({
          'type': 'voice_activity',
          'isSpeaking': speaking,
          'level': level,
        }),
      );
      return true;
    } catch (_) {
      _errorMessage =
          'Falha ao conectar em $hostIp:$port. Verifique o IP e o Wi-Fi.';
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
        roomName.trim().isEmpty ? 'Circo Scout Online' : roomName.trim();
    _selfId = playerId;

    final startRes = await _p2p.startHost(
      gameId: 'scout',
      gameDisplayName: 'Scout',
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

    _localAuthoritative = _localEngine.createLobby(
      roomCode: roomCode,
      roomName: cleanRoom,
      hostIp: 'P2P • $roomCode',
      hostPort: ScoutHostServer.defaultPort,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: targetPlayerCount,
      hostId: playerId,
      hostName: cleanHost,
    );
    _broadcastP2pHostState();
    _localBotTimer = Timer.periodic(
      const Duration(milliseconds: 1050),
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
    final cleanName = playerName.trim().isEmpty ? 'Artista' : playerName.trim();
    _selfId = playerId;

    final res = await _p2p.startClient(
      gameId: 'scout',
      roomCode: roomCode,
      clientPlayerId: playerId,
      playerName: cleanName,
      iceConfig: iceConfig,
      voice: voice,
      onStateReceived: (stateMap) {
        _state = ScoutState.fromJson(stateMap);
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
    final auth = _localAuthoritative;
    if (auth == null) return;
    final existing = auth.playerById(pid);
    if (existing != null) {
      _localAuthoritative = auth.copyWith(
        players: auth.players
            .map((p) => p.id == pid ? p.copyWith(isConnected: true) : p)
            .toList(),
      );
      _p2p.bindAcceptedClient(peerId, pid);
      _broadcastP2pHostState();
      return;
    }
    final res = _localEngine.addPlayer(auth, playerId: pid, name: name);
    if (!res.isOk) {
      _p2p.sendErrorToPeer(peerId, res.error ?? 'Não foi possível entrar na sala.');
      return;
    }
    _localAuthoritative = res.state;
    _p2p.bindAcceptedClient(peerId, pid);
    _broadcastP2pHostState();
  }

  void _onP2pClientDisconnected(String pid) {
    final auth = _localAuthoritative;
    if (auth == null) return;
    _localAuthoritative = auth.copyWith(
      players: auth.players
          .map((p) => p.id == pid ? p.copyWith(isConnected: false) : p)
          .toList(),
    );
    _broadcastP2pHostState();
  }

  void _broadcastP2pHostState() {
    final auth = _localAuthoritative;
    if (auth == null || _selfId == null) return;
    _state = auth.forViewer(_selfId!);
    _p2p.broadcastStatePerPlayer((pid) => auth.forViewer(pid).toJson());
    notifyListeners();
  }

  void _sendRaw(Map<String, dynamic> payload) {
    if (_p2p.isClient) {
      _p2p.sendFromClient(payload);
      return;
    }
    if ((_p2p.isHost || _isLocalFallback) && _selfId != null) {
      _handleAuthoritativeAction(_selfId!, payload);
      return;
    }
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _handleAuthoritativeAction(String pid, Map<String, dynamic> payload) {
    final s = _localAuthoritative;
    if (s == null || _selfId == null) return;
    final actor = s.playerById(pid);
    if (actor == null) return;
    final type = payload['type'] as String? ?? '';
    ScoutEngineResult res = ScoutEngineResult(s);

    switch (type) {
      case 'update_target_count':
        if (!actor.isHost) return;
        res = _localEngine.updateTargetPlayerCount(
          s,
          (payload['count'] as num).toInt(),
        );
        break;
      case 'add_bot':
        if (!actor.isHost) return;
        final botNum = s.players.length + 1;
        res = _localEngine.addPlayer(
          s,
          playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$botNum',
          name: 'Artista $botNum (Bot)',
          isBot: true,
        );
        break;
      case 'fill_bots':
        if (!actor.isHost) return;
        var working = s;
        while (working.players.length < working.targetPlayerCount) {
          final numIdx = working.players.length + 1;
          final r = _localEngine.addPlayer(
            working,
            playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$numIdx',
            name: 'Artista $numIdx (Bot)',
            isBot: true,
          );
          if (!r.isOk) break;
          working = r.state;
        }
        res = ScoutEngineResult(working);
        break;
      case 'kick_player':
        if (!actor.isHost) return;
        res = _localEngine.removePlayer(
          s,
          payload['targetId'] as String? ?? '',
        );
        break;
      case 'start_game':
        if (!actor.isHost) return;
        res = _localEngine.startGame(s);
        break;
      case 'next_round':
        if (!actor.isHost) return;
        res = _localEngine.startNextRound(s);
        break;
      case 'reset_lobby':
        if (!actor.isHost) return;
        res = _localEngine.resetToLobby(s);
        break;
      case 'toggle_mute':
        res = _localEngine.toggleMute(
          s,
          pid,
          payload['muted'] as bool? ?? false,
        );
        break;
      case 'toggle_initial_flip':
        res = _localEngine.toggleInitialHandOrientation(s, pid);
        break;
      case 'confirm_orientation':
        res = _localEngine.confirmInitialOrientation(s, pid);
        break;
      case 'show':
        final rawIndices = (payload['indices'] as List<dynamic>?) ?? const [];
        final indices = rawIndices.map((e) => (e as num).toInt()).toList();
        res = _localEngine.performShow(s, pid, indices);
        break;
      case 'scout':
        final sideName = payload['side'] as String? ?? 'left';
        final side = sideName == 'right'
            ? ScoutEndSide.right
            : ScoutEndSide.left;
        final flip = payload['flip'] as bool? ?? false;
        final insertIndex = (payload['insertIndex'] as num?)?.toInt() ?? 0;
        final useScoutAndShow = payload['useScoutAndShow'] as bool? ?? false;
        res = _localEngine.performScout(
          s,
          pid,
          side: side,
          flip: flip,
          insertIndex: insertIndex,
          useScoutAndShow: useScoutAndShow,
        );
        break;
      default:
        return;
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
    _localAuthoritative = res.state;
    _errorMessage = null;
    if (_p2p.isHost) {
      _broadcastP2pHostState();
    } else {
      _syncLocalFallbackView();
    }
  }

  void _tickLocalBots() {
    if ((!_isLocalFallback && !_p2p.isHost) || _localAuthoritative == null) {
      return;
    }
    final next = _localEngine.stepBotIfNeeded(_localAuthoritative!);
    if (next != null) {
      _localAuthoritative = next;
      if (_p2p.isHost) {
        _broadcastP2pHostState();
      } else {
        _syncLocalFallbackView();
      }
    }
  }

  void _syncLocalFallbackView() {
    if (_localAuthoritative == null || _selfId == null) return;
    _state = _localAuthoritative!.forViewer(_selfId!);
    notifyListeners();
  }

  // ==================== AÇÕES DA SALA E DO JOGO ====================

  @override
  void toggleVoiceMute() {
    voice.toggleMute();
    _sendRaw({'type': 'toggle_mute', 'muted': voice.isMuted});
  }

  void updateTargetCount(int count) =>
      _sendRaw({'type': 'update_target_count', 'count': count});

  void addBot() => _sendRaw({'type': 'add_bot'});
  void fillWithBots() => _sendRaw({'type': 'fill_bots'});
  void kickPlayer(String targetId) =>
      _sendRaw({'type': 'kick_player', 'targetId': targetId});

  void startGame() => _sendRaw({'type': 'start_game'});
  void startNextRound() => _sendRaw({'type': 'next_round'});
  void resetToLobby() => _sendRaw({'type': 'reset_lobby'});

  void toggleInitialFlip() => _sendRaw({'type': 'toggle_initial_flip'});
  void confirmInitialOrientation() => _sendRaw({'type': 'confirm_orientation'});

  void performShow(List<int> indices) =>
      _sendRaw({'type': 'show', 'indices': indices});

  void performScout({
    required ScoutEndSide side,
    required bool flip,
    required int insertIndex,
    bool useScoutAndShow = false,
  }) =>
      _sendRaw({
        'type': 'scout',
        'side': side.name,
        'flip': flip,
        'insertIndex': insertIndex,
        'useScoutAndShow': useScoutAndShow,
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
    _localAuthoritative = null;
    _selfId = null;
    _isLocalFallback = false;
    if (notify && !_isDisposed) notifyListeners();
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
