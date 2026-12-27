import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/network/network_info_service.dart';
import '../../../core/voice/voice_chat_service.dart';
import '../../../core/voice/voice_widgets.dart';
import '../engine/uu_engine.dart';
import '../models/uu_models.dart';
import 'uu_host_server.dart';

class UuSessionController extends ChangeNotifier
    implements VoiceSessionView {
  final UuHostServer _hostServer = UuHostServer();
  final UuEngine _localEngine = UuEngine();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _localBotTimer;

  UuState? _state;
  UuState? _localAuthoritativeState;
  String _selfId = '';
  String? _errorMessage;
  bool _isConnecting = false;
  bool _isLocalDemoMode = false;
  bool _isDisposed = false;
  final Map<String, double> _remoteVoiceLevels = {};

  @override
  final VoiceChatService voice = VoiceChatService();

  UuState? get state => _state;
  String get selfId => _selfId;
  String? get errorMessage => _errorMessage;
  bool get isConnecting => _isConnecting;
  bool get isLocalDemoMode => _isLocalDemoMode;

  @override
  NetworkConnectionType get activeConnectionType =>
      _state?.connectionType ?? NetworkConnectionType.wifi;

  @override
  void toggleVoiceMute() => voice.toggleMute();

  UuPlayer? get selfPlayer => _state?.playerById(_selfId);
  bool get isHost => selfPlayer?.isHost ?? false;

  bool get isMyTurn => _state?.activePlayer?.id == _selfId;

  bool get isMyDrawPhase =>
      _state?.phase == UuPhase.drawPhase && isMyTurn;

  bool get isMyActionPhase =>
      _state?.phase == UuPhase.actionPhase && isMyTurn;

  bool get canIPlayNeighNow {
    final s = _state;
    final me = selfPlayer;
    if (s == null || me == null) return false;
    if (s.phase != UuPhase.neighWindow || s.neighStack == null) return false;
    final stack = s.neighStack!;
    if (stack.lastActorId == _selfId) return false;
    if (stack.passedPlayerIds.contains(_selfId)) return false;
    if (!me.canPlayInstants) return false;
    return me.hand.any((c) => c.type == UuCardType.instant);
  }

  List<UuCard> get myInstantCards =>
      selfPlayer?.hand.where((c) => c.type == UuCardType.instant).toList() ??
      const [];

  bool get isMyPendingChoice =>
      _state?.phase == UuPhase.waitingChoice &&
      _state?.pendingChoice?.chooserPlayerId == _selfId;

  String? validatePlayCardForSelf(String cardId, {String? targetPlayerId}) {
    final s = _state;
    if (s == null) return 'Sem partida ativa.';
    return _localEngine.validatePlayCard(s, _selfId, cardId,
        targetPlayerId: targetPlayerId);
  }

  double voiceLevelForPlayer(String playerId) {
    if (playerId == _selfId) return voice.isMuted ? 0.0 : voice.localAudioLevel;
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
      if (p.isBot) continue;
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

  UuSessionController() {
    voice.addListener(_onVoiceChanged);
  }

  void _onVoiceChanged() {
    _safeNotify();
  }

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    _safeNotify();
  }

  String _generatePlayerId() {
    final r = Random();
    return 'uu_${DateTime.now().millisecondsSinceEpoch}_${r.nextInt(9999)}';
  }

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random();
    return List.generate(4, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Future<bool> createRoom({
    required String hostName,
    required String roomName,
    required int targetPlayerCount,
    bool twoPlayerOfficialVariant = false,
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    _safeNotify();

    final playerId = _generatePlayerId();
    _selfId = playerId;

    if (NetworkInfoService.supportsEmbeddedServer) {
      try {
        final info = await _hostServer.start(
          roomName: roomName,
          hostId: playerId,
          hostName: hostName,
          targetPlayerCount: targetPlayerCount,
          twoPlayerOfficialVariant: twoPlayerOfficialVariant,
        );
        final ok = await _connectWebSocket(
          hostIp: '127.0.0.1',
          port: info.port,
          playerId: playerId,
          playerName: hostName,
        );
        _isConnecting = false;
        _safeNotify();
        return ok;
      } catch (e) {
        _errorMessage = 'Erro ao iniciar sala Wi-Fi de Unstable Unicorns: $e';
        _isConnecting = false;
        _safeNotify();
        return false;
      }
    }

    // Modo local interativo (para testes locais sem socket embarcado)
    _isLocalDemoMode = true;
    _localAuthoritativeState = _localEngine.createLobby(
      roomCode: _generateRoomCode(),
      roomName: roomName,
      hostIp: '127.0.0.1',
      hostPort: UuHostServer.defaultPort,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: targetPlayerCount,
      twoPlayerOfficialVariant: twoPlayerOfficialVariant,
      hostId: playerId,
      hostName: hostName,
    );
    _syncLocalDemoView();
    _localBotTimer = Timer.periodic(
      const Duration(milliseconds: 900),
      (_) => _tickLocalBots(),
    );
    _isConnecting = false;
    _safeNotify();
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
    _safeNotify();

    final playerId = _generatePlayerId();
    _selfId = playerId;

    final ok = await _connectWebSocket(
      hostIp: hostIp,
      port: port,
      playerId: playerId,
      playerName: playerName,
    );
    _isConnecting = false;
    _safeNotify();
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
      final ch = WebSocketChannel.connect(uri);
      await ch.ready.timeout(const Duration(seconds: 6));
      _channel = ch;

      final firstState = Completer<bool>();
      _wsSub = ch.stream.listen(
        (raw) {
          try {
            final msg = jsonDecode(raw as String);
            if (msg is! Map<String, dynamic>) return;
            final type = msg['type'] as String? ?? '';
            if (type == 'state') {
              _state = UuState.fromJson(msg['state'] as Map<String, dynamic>);
              if (!firstState.isCompleted) firstState.complete(true);
              _safeNotify();
            } else if (type == 'error') {
              _errorMessage = msg['message'] as String? ?? 'Erro na sala.';
              if (!firstState.isCompleted) firstState.complete(false);
              _safeNotify();
            } else if (type == 'rtc_peer_joined') {
              final peerId = msg['peerId'] as String?;
              if (peerId != null) voice.onPeerJoined(peerId);
            } else if (type == 'rtc_peer_left') {
              final peerId = msg['peerId'] as String?;
              if (peerId != null) voice.removePeer(peerId);
            } else if (type == 'voice_levels') {
              final rawLevels = msg['levels'] as Map? ?? const {};
              _remoteVoiceLevels
                ..clear()
                ..addAll(rawLevels.map(
                    (k, v) => MapEntry(k.toString(), (v as num).toDouble())));
              _safeNotify();
            } else if (type == 'rtc_offer' ||
                type == 'rtc_answer' ||
                type == 'rtc_ice') {
              unawaited(voice.handleSignal(msg));
            }
          } catch (_) {}
        },
        onError: (_) {
          if (!firstState.isCompleted) firstState.complete(false);
          _errorMessage = 'Conexão perdida com a sala Wi-Fi.';
          _safeNotify();
        },
        onDone: () {
          if (!firstState.isCompleted) firstState.complete(false);
        },
      );

      ch.sink.add(jsonEncode({
        'type': 'join',
        'gameId': 'unstable_unicorns',
        'playerId': playerId,
        'name': playerName,
      }));

      final connected = await firstState.future
          .timeout(const Duration(seconds: 6), onTimeout: () => false);
      if (connected) {
        unawaited(voice.initialize(
          selfId: playerId,
          signalSender: (sig) => _sendVoiceSignal(sig),
          onLocalActivity: (level, speaking) => _sendVoiceSignal({
            'type': 'voice_activity',
            'isSpeaking': speaking,
            'level': level,
          }),
        ));
      } else {
        await leaveSession();
      }
      return connected;
    } catch (e) {
      _errorMessage = 'Não foi possível conectar via Wi-Fi ($hostIp:$port): $e';
      return false;
    }
  }

  void _sendVoiceSignal(Map<String, dynamic> payload) {
    if (_isLocalDemoMode) return;
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _sendAction(Map<String, dynamic> payload) {
    _errorMessage = null;
    if (_isLocalDemoMode) {
      _applyLocalDemoAction(payload);
      return;
    }
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (e) {
      _errorMessage = 'Falha ao enviar ação: $e';
      _safeNotify();
    }
  }

  void _applyLocalDemoAction(Map<String, dynamic> payload) {
    if (_localAuthoritativeState == null) return;
    final type = payload['type'] as String? ?? '';
    UuActionResult res = UuActionResult(_localAuthoritativeState!);

    switch (type) {
      case 'add_bot':
        final botNum =
            _localAuthoritativeState!.players.where((p) => p.isBot).length + 1;
        res = _localEngine.addPlayer(
          _localAuthoritativeState!,
          playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$botNum',
          name: payload['name'] as String? ?? 'Bot Unicórnio $botNum',
          isBot: true,
        );
        break;
      case 'fill_bots':
        res = _localEngine.fillWithBots(_localAuthoritativeState!);
        break;
      case 'remove_player':
        res = _localEngine.removePlayer(
          _localAuthoritativeState!,
          payload['targetPlayerId'] as String? ?? '',
        );
        break;
      case 'start_game':
      case 'play_again':
        res = _localEngine.startGame(_localAuthoritativeState!);
        break;
      case 'draw_card':
        res = _localEngine.drawCardFromDeck(_localAuthoritativeState!, _selfId);
        break;
      case 'play_card':
        res = _localEngine.playCard(
          _localAuthoritativeState!,
          playerId: _selfId,
          cardId: payload['cardId'] as String? ?? '',
          targetPlayerId: payload['targetPlayerId'] as String?,
        );
        break;
      case 'respond_neigh':
        res = _localEngine.respondNeigh(
          _localAuthoritativeState!,
          playerId: _selfId,
          instantCardId: payload['cardId'] as String?,
        );
        break;
      case 'submit_choice':
        res = _localEngine.submitChoice(
          _localAuthoritativeState!,
          playerId: _selfId,
          skip: payload['skip'] as bool? ?? false,
          selectedPlayerId: payload['selectedPlayerId'] as String?,
          selectedCardIds: (payload['selectedCardIds'] as List? ?? const [])
              .map((e) => e.toString())
              .toList(),
        );
        break;
    }

    if (!res.isOk) {
      _errorMessage = res.error;
      _safeNotify();
      return;
    }
    _localAuthoritativeState = res.state;
    _syncLocalDemoView();
  }

  void _tickLocalBots() {
    if (_localAuthoritativeState == null) return;
    final next = _localEngine.stepBotIfNeeded(_localAuthoritativeState!);
    if (next != null) {
      _localAuthoritativeState = next;
      _syncLocalDemoView();
    }
  }

  void _syncLocalDemoView() {
    if (_localAuthoritativeState == null) return;
    _state = _localAuthoritativeState!.forPlayer(_selfId);
    _safeNotify();
  }

  // ==================== AÇÕES DA INTERFACE ====================

  void addBot() => _sendAction({'type': 'add_bot'});
  void fillWithBots() => _sendAction({'type': 'fill_bots'});
  void removePlayer(String targetPlayerId) =>
      _sendAction({'type': 'remove_player', 'targetPlayerId': targetPlayerId});
  void startGame() => _sendAction({'type': 'start_game'});
  void playAgain() => _sendAction({'type': 'play_again'});
  void drawCard() => _sendAction({'type': 'draw_card'});

  void playCard(String cardId, {String? targetPlayerId}) => _sendAction({
        'type': 'play_card',
        'cardId': cardId,
        if (targetPlayerId != null) 'targetPlayerId': targetPlayerId,
      });

  void playNeigh(String instantCardId) =>
      _sendAction({'type': 'respond_neigh', 'cardId': instantCardId});

  void passNeigh() => _sendAction({'type': 'respond_neigh'});

  void submitChoice({
    bool skip = false,
    String? selectedPlayerId,
    List<String> selectedCardIds = const [],
  }) =>
      _sendAction({
        'type': 'submit_choice',
        'skip': skip,
        if (selectedPlayerId != null) 'selectedPlayerId': selectedPlayerId,
        'selectedCardIds': selectedCardIds,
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
    _state = null;
    _localAuthoritativeState = null;
    _isLocalDemoMode = false;
    _remoteVoiceLevels.clear();
    if (notify) _safeNotify();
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
