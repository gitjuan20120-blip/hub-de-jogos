import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/network/network_info_service.dart';
import '../../../core/network/online_server_config.dart';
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
          'gameId': 'scout',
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

    if (!wantOnline && NetworkInfoService.supportsEmbeddedServer) {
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

    // Fallback Web interativo (permite testar sozinho com Bots no navegador!)
    _isLocalFallback = true;
    final primary = await NetworkInfoService.pickPrimaryAddress();
    _localAuthoritative = _localEngine.createLobby(
      roomCode: _generateRoomCode(),
      roomName: roomName,
      hostIp: primary.ip,
      hostPort: ScoutHostServer.defaultPort,
      connectionType: NetworkConnectionType.localDemo,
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
        'gameId': 'scout',
        'roomCode': roomCode.trim().toUpperCase(),
        'playerId': playerId,
        'name': playerName.trim().isEmpty ? 'Artista' : playerName.trim(),
      },
      playerId: playerId,
      isOnline: true,
    );
    _isConnecting = false;
    notifyListeners();
    return ok;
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
  }) =>
      _connectWebSocketUri(
        uri: Uri.parse('ws://$hostIp:$port/ws'),
        handshake: {
          'type': 'join',
          'gameId': 'scout',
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
          _errorMessage = isOnline
              ? 'Conexão perdida com o Servidor Online.'
              : 'Conexão perdida com a sala Wi-Fi.';
          if (!completer.isCompleted) completer.complete(false);
          notifyListeners();
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete(false);
        },
      );

      channel.sink.add(jsonEncode(handshake));

      final ok = await completer.future
          .timeout(const Duration(seconds: 6), onTimeout: () => false);
      if (!ok) {
        _errorMessage ??= isOnline
            ? 'Não foi possível entrar na sala online. Verifique o código.'
            : 'Não foi possível entrar em ${uri.host}:${uri.port}. Verifique se estão no mesmo Wi-Fi.';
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
      _errorMessage = isOnline
          ? 'Falha ao conectar no servidor online (${uri.host}).'
          : 'Falha ao conectar em ${uri.host}:${uri.port}. Verifique o IP e o Wi-Fi.';
      await leaveSession();
      return false;
    }
  }

  void _sendRaw(Map<String, dynamic> payload) {
    if (_isLocalFallback) {
      _handleLocalFallbackAction(payload);
      return;
    }
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _handleLocalFallbackAction(Map<String, dynamic> payload) {
    final s = _localAuthoritative;
    final pid = _selfId;
    if (s == null || pid == null) return;
    final type = payload['type'] as String? ?? '';
    ScoutEngineResult res = ScoutEngineResult(s);

    switch (type) {
      case 'update_target_count':
        res = _localEngine.updateTargetPlayerCount(
          s,
          (payload['count'] as num).toInt(),
        );
        break;
      case 'add_bot':
        final botNum = s.players.length + 1;
        res = _localEngine.addPlayer(
          s,
          playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$botNum',
          name: 'Artista $botNum (Bot)',
          isBot: true,
        );
        break;
      case 'fill_bots':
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
        res = _localEngine.removePlayer(
          s,
          payload['targetId'] as String? ?? '',
        );
        break;
      case 'start_game':
        res = _localEngine.startGame(s);
        break;
      case 'next_round':
        res = _localEngine.startNextRound(s);
        break;
      case 'reset_lobby':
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
      _errorMessage = res.error;
      notifyListeners();
      return;
    }
    _localAuthoritative = res.state;
    _errorMessage = null;
    _syncLocalFallbackView();
  }

  void _tickLocalBots() {
    if (!_isLocalFallback || _localAuthoritative == null) return;
    final next = _localEngine.stepBotIfNeeded(_localAuthoritative!);
    if (next != null) {
      _localAuthoritative = next;
      _syncLocalFallbackView();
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
