import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/network/network_info_service.dart';
import '../../../core/network/online_server_config.dart';
import '../../../core/voice/voice_chat_service.dart';
import '../../../core/voice/voice_widgets.dart';
import '../engine/uno_engine.dart';
import '../models/uno_models.dart';
import 'uno_host_server.dart';

class UnoSessionController extends ChangeNotifier implements VoiceSessionView {
  @override
  final VoiceChatService voice = VoiceChatService();

  final UnoHostServer _hostServer = UnoHostServer();
  final UnoEngine _localEngine = UnoEngine();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _localBotTimer;

  UnoState? _state;
  UnoState? _localAuthoritative;
  String? _selfId;
  String? _errorMessage;
  bool _isConnecting = false;
  bool _isLocalFallback = false;
  bool _isDisposed = false;
  final Map<String, double> _remoteVoiceLevels = {};

  UnoState? get state => _state;
  String? get selfId => _selfId;
  String? get errorMessage => _errorMessage;
  bool get isConnecting => _isConnecting;
  UnoPlayer? get selfPlayer => _state?.playerById(_selfId);
  bool get isHost => selfPlayer?.isHost ?? false;

  @override
  NetworkConnectionType get activeConnectionType =>
      _state?.connectionType ?? NetworkConnectionType.wifi;

  UnoSessionController() {
    voice.addListener(_onVoiceChanged);
  }

  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  void _onVoiceChanged() => notifyListeners();

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  bool canPlayCard(UnoCard card) {
    if (_state == null) return false;
    return _localEngine.canPlayCard(_state!, card);
  }

  double voiceLevelForPlayer(String playerId) {
    final player = _state?.playerById(playerId);
    if (player != null && player.isMuted) return 0.0;
    if (playerId == _selfId) return voice.localAudioLevel;
    final reported = _remoteVoiceLevels[playerId] ?? 0.0;
    final measured = voice.peerAudioLevels[playerId] ?? 0.0;
    return max(reported, measured);
  }

  @override
  List<SpeakingParticipant> get activeSpeakers {
    final s = _state;
    if (s == null) return const [];
    final speakers = <SpeakingParticipant>[];
    for (final p in s.players) {
      if (p.isMuted) continue;
      final lvl = voiceLevelForPlayer(p.id);
      if (lvl >= VoiceChatService.speakingThreshold) {
        speakers.add(SpeakingParticipant(
          playerId: p.id,
          name: p.name,
          isSelf: p.id == _selfId,
          level: lvl,
        ));
      }
    }
    speakers.sort((a, b) => b.level.compareTo(a.level));
    return speakers;
  }

  String _genPlayerId() =>
      'up_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}';

  String _genCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    return List.generate(4, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  Future<bool> createRoom({
    required String hostName,
    required String roomName,
    required int targetPlayerCount,
    required bool allowStacking,
    bool? useOnline,
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    notifyListeners();

    final pid = _genPlayerId();
    _selfId = pid;

    final onlineCfg = OnlineServerConfig.instance;
    if (!onlineCfg.isInitialized) await onlineCfg.initialize();
    final wantOnline =
        useOnline ?? (onlineCfg.useOnlineMode && onlineCfg.webSocketUri != null);

    if (wantOnline && onlineCfg.webSocketUri != null) {
      final ok = await _connectWsUri(
        uri: onlineCfg.webSocketUri!,
        handshake: {
          'type': 'create_room',
          'gameId': 'uno',
          'roomName': roomName,
          'playerId': pid,
          'name': hostName,
          'targetPlayerCount': targetPlayerCount,
          'allowStacking': allowStacking,
        },
        playerId: pid,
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
          hostId: pid,
          hostName: hostName,
          targetPlayerCount: targetPlayerCount,
          allowStacking: allowStacking,
        );
        final ok = await _connectWs(
          hostIp: '127.0.0.1',
          port: info.port,
          playerId: pid,
          playerName: hostName,
        );
        _isConnecting = false;
        notifyListeners();
        return ok;
      } catch (e) {
        _errorMessage = 'Não foi possível criar a sala Wi-Fi de UNO: $e';
        _isConnecting = false;
        notifyListeners();
        return false;
      }
    }

    // Fallback Web local com Bots jogáveis
    _isLocalFallback = true;
    final primary = await NetworkInfoService.pickPrimaryAddress(
      preferred: NetworkConnectionType.wifi,
    );
    _localAuthoritative = _localEngine.createLobby(
      roomCode: _genCode(),
      roomName: roomName,
      hostIp: primary.ip,
      hostPort: UnoHostServer.defaultPort,
      connectionType: NetworkConnectionType.localDemo,
      targetPlayerCount: targetPlayerCount,
      allowStacking: allowStacking,
      hostId: pid,
      hostName: hostName,
    );
    _state = _localAuthoritative!.forPlayer(pid);
    _localBotTimer = Timer.periodic(
      const Duration(milliseconds: 1050),
      (_) => _tickLocalBots(),
    );
    await voice.initialize(selfId: pid, signalSender: (_) {});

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

    final pid = _genPlayerId();
    _selfId = pid;

    final ok = await _connectWsUri(
      uri: wsUri,
      handshake: {
        'type': 'join',
        'gameId': 'uno',
        'roomCode': roomCode.trim().toUpperCase(),
        'playerId': pid,
        'name': playerName.trim().isEmpty ? 'Jogador' : playerName.trim(),
      },
      playerId: pid,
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

    final pid = _genPlayerId();
    _selfId = pid;

    final ok = await _connectWs(
      hostIp: hostIp.trim(),
      port: port,
      playerId: pid,
      playerName: playerName.trim().isEmpty ? 'Jogador' : playerName.trim(),
    );

    _isConnecting = false;
    notifyListeners();
    return ok;
  }

  Future<bool> _connectWs({
    required String hostIp,
    required int port,
    required String playerId,
    required String playerName,
  }) =>
      _connectWsUri(
        uri: Uri.parse('ws://$hostIp:$port/ws'),
        handshake: {
          'type': 'join',
          'gameId': 'uno',
          'playerId': playerId,
          'name': playerName,
        },
        playerId: playerId,
        isOnline: false,
      );

  Future<bool> _connectWsUri({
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
              if (stateGameId != null && stateGameId != 'uno') {
                _errorMessage = 'Esta sala pertence a outro jogo do Hub.';
                if (!completer.isCompleted) completer.complete(false);
                notifyListeners();
                return;
              }
              _state =
                  UnoState.fromJson(decoded['state'] as Map<String, dynamic>);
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
      _handleLocalAction(payload);
      return;
    }
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _tickLocalBots() {
    if (!_isLocalFallback || _localAuthoritative == null || _selfId == null) {
      return;
    }
    final next = _localEngine.stepBotIfNeeded(_localAuthoritative!);
    if (next != null) {
      _localAuthoritative = next;
      _state = _localAuthoritative!.forPlayer(_selfId!);
      notifyListeners();
    }
  }

  void _handleLocalAction(Map<String, dynamic> payload) {
    if (_localAuthoritative == null || _selfId == null) return;
    final pid = _selfId!;
    final type = payload['type'] as String? ?? '';
    UnoEngineResult res = UnoEngineResult(_localAuthoritative!);

    switch (type) {
      case 'update_settings':
        res = _localEngine.updateSettings(
          _localAuthoritative!,
          targetPlayerCount: (payload['targetPlayerCount'] as num?)?.toInt(),
          allowStacking: payload['allowStacking'] as bool?,
        );
        break;
      case 'add_bot':
        final n = _localAuthoritative!.players.length + 1;
        res = _localEngine.addPlayer(
          _localAuthoritative!,
          playerId: 'ubot_${DateTime.now().microsecondsSinceEpoch}_$n',
          name: 'Bot UNO $n',
          isBot: true,
        );
        break;
      case 'fill_bots':
        var cur = _localAuthoritative!;
        while (cur.players.length < cur.targetPlayerCount) {
          final n = cur.players.length + 1;
          final r = _localEngine.addPlayer(
            cur,
            playerId: 'ubot_${DateTime.now().microsecondsSinceEpoch}_$n',
            name: 'Bot UNO $n',
            isBot: true,
          );
          if (!r.isOk) break;
          cur = r.state;
        }
        res = UnoEngineResult(cur);
        break;
      case 'remove_player':
        res = _localEngine.removePlayer(
          _localAuthoritative!,
          payload['targetId'] as String,
        );
        break;
      case 'toggle_mute':
        res = _localEngine.toggleMute(
          _localAuthoritative!,
          pid,
          payload['isMuted'] as bool? ?? false,
        );
        break;
      case 'start_game':
        res = _localEngine.startGame(_localAuthoritative!);
        break;
      case 'reset_to_lobby':
        res = UnoEngineResult(_localEngine.resetToLobby(_localAuthoritative!));
        break;
      case 'play_card':
        res = _localEngine.playCard(
          _localAuthoritative!,
          playerId: pid,
          cardId: payload['cardId'] as String,
          chosenWildColor: payload['chosenColor'] != null
              ? UnoColorX.fromId(payload['chosenColor'] as String)
              : null,
        );
        break;
      case 'draw_card':
        res = _localEngine.drawCard(_localAuthoritative!, pid);
        break;
      case 'pass_after_draw':
        res = _localEngine.passAfterDraw(_localAuthoritative!, pid);
        break;
      case 'call_uno':
        res = _localEngine.callUno(_localAuthoritative!, pid);
        break;
      case 'catch_uno':
        res = _localEngine.catchMissedUno(_localAuthoritative!, pid);
        break;
    }

    if (!res.isOk) {
      _errorMessage = res.error;
      notifyListeners();
      return;
    }
    _localAuthoritative = res.state;
    _errorMessage = null;
    _state = _localAuthoritative!.forPlayer(pid);
    notifyListeners();
  }

  // ==================== AÇÕES PÚBLICAS ====================

  @override
  void toggleVoiceMute() {
    voice.toggleMute();
    _sendRaw({'type': 'toggle_mute', 'isMuted': voice.isMuted});
  }

  void addBot() => _sendRaw({'type': 'add_bot'});
  void fillWithBots() => _sendRaw({'type': 'fill_bots'});
  void removePlayer(String targetId) =>
      _sendRaw({'type': 'remove_player', 'targetId': targetId});
  void startGame() => _sendRaw({'type': 'start_game'});
  void resetToLobby() => _sendRaw({'type': 'reset_to_lobby'});

  void playCard(String cardId, {UnoColor? chosenColor}) => _sendRaw({
        'type': 'play_card',
        'cardId': cardId,
        if (chosenColor != null) 'chosenColor': chosenColor.id,
      });

  void drawCard() => _sendRaw({'type': 'draw_card'});
  void passAfterDraw() => _sendRaw({'type': 'pass_after_draw'});
  void callUno() => _sendRaw({'type': 'call_uno'});
  void catchMissedUno() => _sendRaw({'type': 'catch_uno'});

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
