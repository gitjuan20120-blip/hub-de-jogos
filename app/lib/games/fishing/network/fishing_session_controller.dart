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
import '../engine/fishing_engine.dart';
import '../models/fishing_models.dart';
import 'fishing_host_server.dart';

class FishingSessionController extends ChangeNotifier
    implements VoiceSessionView {
  @override
  final VoiceChatService voice = VoiceChatService();

  final FishingHostServer _hostServer = FishingHostServer();
  final FishingEngine _localEngine = FishingEngine();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _localBotTimer;
  DateTime? _botHoldUntil;
  final P2pSessionBridge _p2p = P2pSessionBridge();

  FishingState? _state;
  FishingState? _localAuthoritative;
  String? _selfId;
  String? _errorMessage;
  bool _isConnecting = false;
  bool _isLocalFallback = false;
  bool _isDisposed = false;
  final Map<String, double> _remoteVoiceLevels = {};

  FishingState? get state => _state;
  String? get selfId => _selfId;
  String? get errorMessage => _errorMessage;
  bool get isConnecting => _isConnecting;
  @override
  bool get isP2pOnline => _p2p.isActive;
  String get p2pStatusText => _p2p.statusText;
  List<String> get p2pConnectedRelays => _p2p.connectedRelays;
  int get p2pRemotePeersCount => _p2p.remotePeersCount;
  FishingPlayer? get selfPlayer => _state?.playerById(_selfId);
  bool get isHost => selfPlayer?.isHost ?? false;

  @override
  NetworkConnectionType get activeConnectionType =>
      _state?.connectionType ?? NetworkConnectionType.wifi;

  FishingSessionController() {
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

  List<FishingCard> get legalCardsForSelf {
    if (_state == null || _selfId == null) return const [];
    return _localEngine.legalCardsForPlayer(_state!, _selfId!);
  }

  bool canSelfPlayCard(String cardId) {
    if (_state == null || _selfId == null) return false;
    return _localEngine.canPlayCard(_state!, _selfId!, cardId);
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
      'fp_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}';

  String _genCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    return List.generate(4, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  Future<bool> hostRoom({
    required String playerName,
    required String roomName,
    required int targetPlayerCount,
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    notifyListeners();

    final pid = _genPlayerId();
    _selfId = pid;
    final cleanName =
        playerName.trim().isEmpty ? 'Anfitrião' : playerName.trim();

    if (NetworkInfoService.supportsEmbeddedServer) {
      try {
        final info = await _hostServer.start(
          roomName: roomName,
          hostId: pid,
          hostName: cleanName,
          targetPlayerCount: targetPlayerCount,
        );
        final ok = await _connectWs(
          hostIp: '127.0.0.1',
          port: info.port,
          playerId: pid,
          playerName: cleanName,
        );
        _isConnecting = false;
        notifyListeners();
        return ok;
      } catch (e) {
        _errorMessage = 'Não foi possível criar a sala Wi-Fi de Fishing: $e';
        _isConnecting = false;
        notifyListeners();
        return false;
      }
    }

    _isLocalFallback = true;
    final primary = await NetworkInfoService.pickPrimaryAddress(
      preferred: NetworkConnectionType.wifi,
    );
    _localAuthoritative = _localEngine.createLobby(
      roomCode: _genCode(),
      roomName: roomName,
      hostIp: primary.ip,
      hostPort: FishingHostServer.defaultPort,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: targetPlayerCount,
      hostId: pid,
      hostName: cleanName,
    );
    _state = _localAuthoritative!.forPlayer(pid);
    _localBotTimer = Timer.periodic(
      const Duration(milliseconds: 950),
      (_) => _tickLocalBots(),
    );
    await voice.initialize(selfId: pid, signalSender: (_) {});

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

    final pid = _genPlayerId();
    _selfId = pid;

    final ok = await _connectWs(
      hostIp: hostIp.trim(),
      port: port,
      playerId: pid,
      playerName: playerName.trim().isEmpty ? 'Pescador' : playerName.trim(),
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
              if (stateGameId != null && stateGameId != 'fishing') {
                _errorMessage = 'Esta sala pertence a outro jogo do Hub.';
                if (!completer.isCompleted) completer.complete(false);
                notifyListeners();
                return;
              }
              _state = FishingState.fromJson(
                  decoded['state'] as Map<String, dynamic>);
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
        'gameId': 'fishing',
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

    final pid = _genPlayerId();
    final roomCode = _genCode();
    final cleanHost = hostName.trim().isEmpty ? 'Anfitrião' : hostName.trim();
    final cleanRoom =
        roomName.trim().isEmpty ? 'Pescaria Online' : roomName.trim();
    _selfId = pid;

    final startRes = await _p2p.startHost(
      gameId: 'fishing',
      gameDisplayName: 'Fishing',
      roomCode: roomCode,
      hostPlayerId: pid,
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
      hostPort: FishingHostServer.defaultPort,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: targetPlayerCount,
      hostId: pid,
      hostName: cleanHost,
    );
    _broadcastP2pHostState();
    _localBotTimer = Timer.periodic(
      const Duration(milliseconds: 950),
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

    final pid = _genPlayerId();
    final cleanName =
        playerName.trim().isEmpty ? 'Pescador' : playerName.trim();
    _selfId = pid;

    final res = await _p2p.startClient(
      gameId: 'fishing',
      roomCode: roomCode,
      clientPlayerId: pid,
      playerName: cleanName,
      iceConfig: iceConfig,
      voice: voice,
      onStateReceived: (stateMap) {
        _state = FishingState.fromJson(stateMap);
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
    _state = auth.forPlayer(_selfId!);
    _p2p.broadcastStatePerPlayer((pid) => auth.forPlayer(pid).toJson());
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

  void _tickLocalBots() {
    if ((!_isLocalFallback && !_p2p.isHost) ||
        _localAuthoritative == null ||
        _selfId == null) {
      return;
    }
    if (_botHoldUntil != null && DateTime.now().isBefore(_botHoldUntil!)) {
      return;
    }
    final prevSeq = _localAuthoritative!.completedTrickSeq;
    final next = _localEngine.stepBotIfNeeded(_localAuthoritative!);
    if (next != null) {
      _localAuthoritative = next;
      if (next.completedTrickSeq > prevSeq) {
        _botHoldUntil = DateTime.now().add(const Duration(milliseconds: 2400));
      }
      if (_p2p.isHost) {
        _broadcastP2pHostState();
      } else {
        _state = _localAuthoritative!.forPlayer(_selfId!);
        notifyListeners();
      }
    }
  }

  void _handleAuthoritativeAction(String pid, Map<String, dynamic> payload) {
    if (_localAuthoritative == null || _selfId == null) return;
    final actor = _localAuthoritative!.playerById(pid);
    if (actor == null) return;
    final type = payload['type'] as String? ?? '';
    FishingEngineResult res = FishingEngineResult(_localAuthoritative!);

    switch (type) {
      case 'update_settings':
        if (!actor.isHost) return;
        res = _localEngine.updateSettings(
          _localAuthoritative!,
          targetPlayerCount: (payload['targetPlayerCount'] as num?)?.toInt(),
        );
        break;
      case 'add_bot':
        if (!actor.isHost) return;
        final n = _localAuthoritative!.players.length + 1;
        res = _localEngine.addPlayer(
          _localAuthoritative!,
          playerId: 'fbot_${DateTime.now().microsecondsSinceEpoch}_$n',
          name: 'Bot Pescador $n',
          isBot: true,
        );
        break;
      case 'fill_bots':
        if (!actor.isHost) return;
        var cur = _localAuthoritative!;
        while (cur.players.length < cur.targetPlayerCount) {
          final n = cur.players.length + 1;
          final r = _localEngine.addPlayer(
            cur,
            playerId: 'fbot_${DateTime.now().microsecondsSinceEpoch}_$n',
            name: 'Bot Pescador $n',
            isBot: true,
          );
          if (!r.isOk) break;
          cur = r.state;
        }
        res = FishingEngineResult(cur);
        break;
      case 'remove_player':
        if (!actor.isHost) return;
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
        if (!actor.isHost) return;
        res = _localEngine.startGame(_localAuthoritative!);
        break;
      case 'reset_to_lobby':
        if (!actor.isHost) return;
        res = FishingEngineResult(
            _localEngine.resetToLobby(_localAuthoritative!));
        break;
      case 'play_card':
        res = _localEngine.playCard(
          _localAuthoritative!,
          playerId: pid,
          cardId: payload['cardId'] as String,
        );
        break;
      case 'choose_zero_capture':
        res = _localEngine.chooseZeroCapture(
          _localAuthoritative!,
          playerId: pid,
          cardId: payload['cardId'] as String,
        );
        break;
      case 'choose_next_color':
        res = _localEngine.chooseNextTrickColor(
          _localAuthoritative!,
          playerId: pid,
          color: FishingSuitX.fromId(payload['color'] as String),
        );
        break;
      case 'pass_card_left':
        res = _localEngine.submitPassCardLeft(
          _localAuthoritative!,
          playerId: pid,
          cardId: payload['cardId'] as String,
        );
        break;
      case 'draw_from_boat':
        res = _localEngine.drawFromBoat(_localAuthoritative!, pid);
        break;
      case 'draw_from_ocean':
        res = _localEngine.drawFromOcean(_localAuthoritative!, pid);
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
    final prevSeq = _localAuthoritative!.completedTrickSeq;
    _localAuthoritative = res.state;
    if (res.state.completedTrickSeq > prevSeq) {
      _botHoldUntil = DateTime.now().add(const Duration(milliseconds: 2400));
    }
    _errorMessage = null;
    if (_p2p.isHost) {
      _broadcastP2pHostState();
    } else {
      _state = _localAuthoritative!.forPlayer(_selfId!);
      notifyListeners();
    }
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

  void playCard(String cardId) =>
      _sendRaw({'type': 'play_card', 'cardId': cardId});

  void chooseZeroCapture(String cardId) =>
      _sendRaw({'type': 'choose_zero_capture', 'cardId': cardId});

  void chooseNextColor(FishingSuit color) =>
      _sendRaw({'type': 'choose_next_color', 'color': color.id});

  void submitPassCardLeft(String cardId) =>
      _sendRaw({'type': 'pass_card_left', 'cardId': cardId});

  void drawFromBoat() => _sendRaw({'type': 'draw_from_boat'});

  void drawFromOcean() => _sendRaw({'type': 'draw_from_ocean'});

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
