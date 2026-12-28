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
import '../engine/cn_engine.dart';
import '../models/cn_models.dart';
import 'cn_host_server.dart';

class CnSessionController extends ChangeNotifier
    implements VoiceSessionView {
  final CnHostServer _hostServer = CnHostServer();
  final CnEngine _localEngine = CnEngine();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _localBotTimer;
  final P2pSessionBridge _p2p = P2pSessionBridge();

  CnState? _state;
  CnState? _localAuthoritativeState;
  String _selfId = '';
  String? _errorMessage;
  bool _isConnecting = false;
  bool _isLocalDemoMode = false;
  bool _isDisposed = false;
  final Map<String, double> _remoteVoiceLevels = {};

  @override
  final VoiceChatService voice = VoiceChatService();

  CnState? get state => _state;
  String get selfId => _selfId;
  String? get errorMessage => _errorMessage;
  bool get isConnecting => _isConnecting;
  bool get isLocalDemoMode => _isLocalDemoMode;
  @override
  bool get isP2pOnline => _p2p.isActive;
  String get p2pStatusText => _p2p.statusText;
  List<String> get p2pConnectedRelays => _p2p.connectedRelays;
  int get p2pRemotePeersCount => _p2p.remotePeersCount;

  @override
  NetworkConnectionType get activeConnectionType =>
      _state?.connectionType ?? NetworkConnectionType.wifi;

  @override
  void toggleVoiceMute() => voice.toggleMute();

  CnPlayer? get selfPlayer => _state?.playerById(_selfId);
  bool get isHost => selfPlayer?.isHost ?? false;

  int get myTeamId => selfPlayer?.teamId ?? 0;
  int get enemyTeamId => 1 - myTeamId;

  bool get isMyTeamTurn => _state?.activeTeamIndex == myTeamId;

  CnPlayer? get teammate {
    final s = _state;
    final me = selfPlayer;
    if (s == null || me == null || !s.isFourPlayer) return null;
    for (final p in s.teamPlayers(me.teamId)) {
      if (p.id != me.id) return p;
    }
    return null;
  }

  List<CnSlotCoord> get availableDaybreakSlots {
    final s = _state;
    if (s == null || !isMyTeamTurn) return const [];
    return _localEngine.availableDaybreakSlots(s);
  }

  List<CnCard> get myEligibleInstants {
    final s = _state;
    if (s == null ||
        s.phase != CnPhase.instantWindow ||
        s.pendingCombat == null) {
      return const [];
    }
    if (s.pendingCombat!.defenderPassedIds.contains(_selfId)) return const [];
    return _localEngine.eligibleInstantsForCombat(s, _selfId, s.pendingCombat!);
  }

  bool get isMyInstantWindow => myEligibleInstants.isNotEmpty;

  bool get isMyMandatoryShift =>
      _state?.phase == CnPhase.mandatoryShift &&
      _state?.pendingChoice?.targetTeamId == myTeamId;

  bool get isMyPendingChoice =>
      _state?.phase == CnPhase.waitingChoice &&
      _state?.pendingChoice?.chooserPlayerId == _selfId;

  bool get mustDrawOrCleanupNow {
    final s = _state;
    if (s == null || !isMyTeamTurn) return false;
    return s.phase == CnPhase.phase4Cleanup &&
        !s.cleanupDonePlayerIds.contains(_selfId);
  }

  Map<CnSlotCoord, List<CnSlotCoord>> validAttackPairsFor(CnCard command) {
    final s = _state;
    if (s == null) return const {};
    return _localEngine.validAttackPairs(s, _selfId, command);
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

  CnSessionController() {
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
    return 'cn_${DateTime.now().millisecondsSinceEpoch}_${r.nextInt(9999)}';
  }

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random();
    return List.generate(4, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Future<bool> createRoom({
    required String hostName,
    required String roomName,
    required bool isFourPlayer,
    CnFaction hostFaction = CnFaction.droplet,
    bool forceLocalMode = false,
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    _safeNotify();

    final playerId = _generatePlayerId();
    _selfId = playerId;

    if (!forceLocalMode && NetworkInfoService.supportsEmbeddedServer) {
      try {
        final info = await _hostServer.start(
          roomName: roomName,
          hostId: playerId,
          hostName: hostName,
          isFourPlayer: isFourPlayer,
          hostFaction: hostFaction,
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
        _errorMessage = 'Erro ao iniciar sala Wi-Fi de Command of Nature: $e';
        _isConnecting = false;
        _safeNotify();
        return false;
      }
    }

    // Modo local interativo (para testes locais sem servidor de socket embarcado)
    _isLocalDemoMode = true;
    _localAuthoritativeState = _localEngine.createLobby(
      roomCode: _generateRoomCode(),
      roomName: roomName,
      hostIp: '127.0.0.1',
      hostPort: CnHostServer.defaultPort,
      connectionType: NetworkConnectionType.wifi,
      isFourPlayer: isFourPlayer,
      hostId: playerId,
      hostName: hostName,
      hostFaction: hostFaction,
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
              _state = CnState.fromJson(msg['state'] as Map<String, dynamic>);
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
        'gameId': 'command_nature',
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

  // ==================== MODO ONLINE P2P (WebRTC) ====================

  Future<bool> createOnlineP2pRoom({
    required String hostName,
    required String roomName,
    required bool isFourPlayer,
    CnFaction hostFaction = CnFaction.droplet,
    P2pIceConfig iceConfig = const P2pIceConfig(),
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    _safeNotify();

    final playerId = _generatePlayerId();
    final roomCode = _generateRoomCode();
    final cleanHost = hostName.trim().isEmpty ? 'Sábio 1' : hostName.trim();
    final cleanRoom =
        roomName.trim().isEmpty ? 'Arena Elemental Online' : roomName.trim();
    _selfId = playerId;

    final startRes = await _p2p.startHost(
      gameId: 'command_nature',
      gameDisplayName: 'Command of Nature',
      roomCode: roomCode,
      hostPlayerId: playerId,
      roomName: cleanRoom,
      hostName: cleanHost,
      iceConfig: iceConfig,
      voice: voice,
      onClientJoin: _onP2pClientJoin,
      onClientAction: _applyAuthoritativeAction,
      onClientDisconnected: _onP2pClientDisconnected,
      onVoiceLevelsUpdated: (levels) {
        _remoteVoiceLevels
          ..clear()
          ..addAll(levels);
        _safeNotify();
      },
      onStatusNotify: _safeNotify,
    );

    if (!startRes.ok) {
      _errorMessage = startRes.error;
      await leaveSession();
      _isConnecting = false;
      _safeNotify();
      return false;
    }

    _localAuthoritativeState = _localEngine.createLobby(
      roomCode: roomCode,
      roomName: cleanRoom,
      hostIp: 'P2P • $roomCode',
      hostPort: CnHostServer.defaultPort,
      connectionType: NetworkConnectionType.wifi,
      isFourPlayer: isFourPlayer,
      hostId: playerId,
      hostName: cleanHost,
      hostFaction: hostFaction,
    );
    _broadcastP2pHostState();
    _localBotTimer = Timer.periodic(
      const Duration(milliseconds: 900),
      (_) => _tickLocalBots(),
    );

    _isConnecting = false;
    _safeNotify();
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
    _safeNotify();

    final playerId = _generatePlayerId();
    final cleanName = playerName.trim().isEmpty ? 'Sábio' : playerName.trim();
    _selfId = playerId;

    final res = await _p2p.startClient(
      gameId: 'command_nature',
      roomCode: roomCode,
      clientPlayerId: playerId,
      playerName: cleanName,
      iceConfig: iceConfig,
      voice: voice,
      onStateReceived: (stateMap) {
        _state = CnState.fromJson(stateMap);
        _errorMessage = null;
        _safeNotify();
      },
      onErrorMessage: (msg) {
        _errorMessage = msg;
        _safeNotify();
      },
      onVoiceLevelsUpdated: (levels) {
        _remoteVoiceLevels
          ..clear()
          ..addAll(levels);
        _safeNotify();
      },
      onDisconnected: () {
        _errorMessage = 'Túnel P2P encerrado pelo anfitrião ou queda de rede.';
        _safeNotify();
      },
      onStatusNotify: _safeNotify,
    );

    if (!res.ok) {
      _errorMessage = res.error;
      await leaveSession();
      _isConnecting = false;
      _safeNotify();
      return false;
    }

    _isConnecting = false;
    _safeNotify();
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
    final res = _localEngine.addPlayer(auth, playerId: pid, name: name);
    if (!res.isOk) {
      _p2p.sendErrorToPeer(peerId, res.error ?? 'Não foi possível entrar na sala.');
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
    if (auth == null || _selfId.isEmpty) return;
    _state = auth.forPlayer(_selfId);
    _p2p.broadcastStatePerPlayer((pid) => auth.forPlayer(pid).toJson());
    _safeNotify();
  }

  void _sendVoiceSignal(Map<String, dynamic> payload) {
    if (_p2p.isClient) {
      _p2p.sendFromClient(payload);
      return;
    }
    if (_isLocalDemoMode || _p2p.isHost) return;
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _sendAction(Map<String, dynamic> payload) {
    _errorMessage = null;
    if (_p2p.isClient) {
      _p2p.sendFromClient(payload);
      return;
    }
    if (_p2p.isHost || _isLocalDemoMode) {
      _applyAuthoritativeAction(_selfId, payload);
      return;
    }
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (e) {
      _errorMessage = 'Falha ao enviar ação: $e';
      _safeNotify();
    }
  }

  void _applyAuthoritativeAction(String pid, Map<String, dynamic> payload) {
    if (_localAuthoritativeState == null) return;
    final actor = _localAuthoritativeState!.playerById(pid);
    if (actor == null) return;
    final type = payload['type'] as String? ?? '';
    CnActionResult res = CnActionResult(_localAuthoritativeState!);

    switch (type) {
      case 'select_faction':
        final fname = payload['faction'] as String? ?? 'droplet';
        final faction = CnFaction.values.firstWhere(
          (f) => f.name == fname,
          orElse: () => CnFaction.droplet,
        );
        res = _localEngine.selectFaction(
            _localAuthoritativeState!, pid, faction);
        break;
      case 'switch_team':
        res = _localEngine.switchTeam(_localAuthoritativeState!, pid);
        break;
      case 'add_bot':
        if (!actor.isHost) return;
        final botNum =
            _localAuthoritativeState!.players.where((p) => p.isBot).length + 1;
        res = _localEngine.addPlayer(
          _localAuthoritativeState!,
          playerId: 'cnbot_${DateTime.now().millisecondsSinceEpoch}_$botNum',
          name: payload['name'] as String? ?? 'Bot Sábio $botNum',
          isBot: true,
        );
        break;
      case 'fill_bots':
        if (!actor.isHost) return;
        res = _localEngine.fillWithBots(_localAuthoritativeState!);
        break;
      case 'remove_player':
        if (!actor.isHost) return;
        res = _localEngine.removePlayer(
          _localAuthoritativeState!,
          payload['targetPlayerId'] as String? ?? '',
        );
        break;
      case 'start_game':
      case 'play_again':
        if (!actor.isHost) return;
        res = _localEngine.startGame(_localAuthoritativeState!);
        break;
      case 'activate_daybreak':
        final rawSlot = payload['slot'] as Map<String, dynamic>?;
        if (rawSlot != null) {
          res = _localEngine.activateDaybreak(
            _localAuthoritativeState!,
            pid,
            CnSlotCoord.fromJson(rawSlot),
          );
        }
        break;
      case 'end_phase_1':
        res = _localEngine.endPhase1(_localAuthoritativeState!, pid);
        break;
      case 'summon_elemental':
        final rawSlot = payload['targetSlot'] as Map<String, dynamic>?;
        if (rawSlot != null) {
          res = _localEngine.summonElemental(
            _localAuthoritativeState!,
            playerId: pid,
            cardId: payload['cardId'] as String? ?? '',
            targetSlot: CnSlotCoord.fromJson(rawSlot),
          );
        }
        break;
      case 'play_command':
        final attRaw = payload['attackerSlot'] as Map<String, dynamic>?;
        final tRaw = (payload['targetSlots'] as List? ?? const [])
            .map((e) => CnSlotCoord.fromJson(e as Map<String, dynamic>))
            .toList();
        res = _localEngine.playCommand(
          _localAuthoritativeState!,
          playerId: pid,
          cardId: payload['cardId'] as String? ?? '',
          attackerSlot: attRaw == null ? null : CnSlotCoord.fromJson(attRaw),
          targetSlots: tRaw,
        );
        break;
      case 'swap_units':
        final aRaw = payload['slotA'] as Map<String, dynamic>?;
        final bRaw = payload['slotB'] as Map<String, dynamic>?;
        if (aRaw != null && bRaw != null) {
          res = _localEngine.swapUnits(
            _localAuthoritativeState!,
            playerId: pid,
            slotA: CnSlotCoord.fromJson(aRaw),
            slotB: CnSlotCoord.fromJson(bRaw),
          );
        }
        break;
      case 'draw_action':
        res = _localEngine.drawAction(_localAuthoritativeState!, pid);
        break;
      case 'use_faction_action':
        res = _localEngine.useFactionAction(
          _localAuthoritativeState!,
          pid,
          payload['level'] as int? ?? 4,
        );
        break;
      case 'end_phase_2':
        res = _localEngine.endPhase2(_localAuthoritativeState!, pid);
        break;
      case 'respond_instant':
        res = _localEngine.respondInstant(
          _localAuthoritativeState!,
          playerId: pid,
          instantCardId: payload['cardId'] as String?,
        );
        break;
      case 'buy_market':
        final sRaw = payload['summonSlot'] as Map<String, dynamic>?;
        res = _localEngine.buyMarketCard(
          _localAuthoritativeState!,
          playerId: pid,
          isElementalMarket: payload['isElementalMarket'] as bool? ?? true,
          openIndex: payload['openIndex'] as int? ?? 0,
          directSummon: payload['directSummon'] as bool? ?? false,
          summonSlot: sRaw == null ? null : CnSlotCoord.fromJson(sRaw),
        );
        break;
      case 'sell_card':
        res = _localEngine.sellHandCard(
          _localAuthoritativeState!,
          pid,
          payload['cardId'] as String? ?? '',
        );
        break;
      case 'refresh_market':
        res = _localEngine.refreshMarket(
          _localAuthoritativeState!,
          pid,
          payload['isElementalMarket'] as bool? ?? true,
        );
        break;
      case 'end_phase_3':
        res = _localEngine.endPhase3(_localAuthoritativeState!, pid);
        break;
      case 'finish_cleanup':
        res = _localEngine.finishCleanup(
          _localAuthoritativeState!,
          playerId: pid,
          discardCardIds: (payload['discardCardIds'] as List? ?? const [])
              .map((e) => e.toString())
              .toList(),
        );
        break;
      case 'submit_shift':
        final rawSlot = payload['sourceSlot'] as Map<String, dynamic>?;
        if (rawSlot != null) {
          res = _localEngine.submitMandatoryShift(
            _localAuthoritativeState!,
            pid,
            CnSlotCoord.fromJson(rawSlot),
          );
        }
        break;
      case 'submit_choice':
        res = _localEngine.submitChoice(
          _localAuthoritativeState!,
          playerId: pid,
          skip: payload['skip'] as bool? ?? false,
          selectedSlots: (payload['selectedSlots'] as List? ?? const [])
              .map((e) => CnSlotCoord.fromJson(e as Map<String, dynamic>))
              .toList(),
          selectedCardIds: (payload['selectedCardIds'] as List? ?? const [])
              .map((e) => e.toString())
              .toList(),
          selectedOptionIndex: payload['selectedOptionIndex'] as int?,
        );
        break;
    }

    if (!res.isOk) {
      if (pid == _selfId) {
        _errorMessage = res.error;
        _safeNotify();
      } else {
        _p2p.sendErrorToPlayer(pid, res.error ?? 'Ação inválida.');
      }
      return;
    }
    _localAuthoritativeState = res.state;
    if (_p2p.isHost) {
      _broadcastP2pHostState();
    } else {
      _syncLocalDemoView();
    }
  }

  void _tickLocalBots() {
    if ((!_isLocalDemoMode && !_p2p.isHost) ||
        _localAuthoritativeState == null) {
      return;
    }
    final next = _localEngine.stepBotIfNeeded(_localAuthoritativeState!);
    if (next != null) {
      _localAuthoritativeState = next;
      if (_p2p.isHost) {
        _broadcastP2pHostState();
      } else {
        _syncLocalDemoView();
      }
    }
  }

  void _syncLocalDemoView() {
    if (_localAuthoritativeState == null) return;
    _state = _localAuthoritativeState!.forPlayer(_selfId);
    _safeNotify();
  }

  // ==================== AÇÕES DA INTERFACE ====================

  void selectFaction(CnFaction faction) =>
      _sendAction({'type': 'select_faction', 'faction': faction.name});
  void switchTeam() => _sendAction({'type': 'switch_team'});
  void addBot() => _sendAction({'type': 'add_bot'});
  void fillWithBots() => _sendAction({'type': 'fill_bots'});
  void removePlayer(String targetPlayerId) =>
      _sendAction({'type': 'remove_player', 'targetPlayerId': targetPlayerId});
  void startGame() => _sendAction({'type': 'start_game'});
  void playAgain() => _sendAction({'type': 'play_again'});

  void activateDaybreak(CnSlotCoord slot) =>
      _sendAction({'type': 'activate_daybreak', 'slot': slot.toJson()});
  void endPhase1() => _sendAction({'type': 'end_phase_1'});

  void summonElemental(String cardId, CnSlotCoord targetSlot) => _sendAction({
        'type': 'summon_elemental',
        'cardId': cardId,
        'targetSlot': targetSlot.toJson(),
      });

  void playCommand(
    String cardId, {
    CnSlotCoord? attackerSlot,
    List<CnSlotCoord> targetSlots = const [],
  }) =>
      _sendAction({
        'type': 'play_command',
        'cardId': cardId,
        if (attackerSlot != null) 'attackerSlot': attackerSlot.toJson(),
        if (targetSlots.isNotEmpty)
          'targetSlots': targetSlots.map((s) => s.toJson()).toList(),
      });

  void swapUnits(CnSlotCoord a, CnSlotCoord b) => _sendAction({
        'type': 'swap_units',
        'slotA': a.toJson(),
        'slotB': b.toJson(),
      });

  void drawAction() => _sendAction({'type': 'draw_action'});

  void useFactionAction(int level) =>
      _sendAction({'type': 'use_faction_action', 'level': level});

  void endPhase2() => _sendAction({'type': 'end_phase_2'});

  void playInstant(String cardId) =>
      _sendAction({'type': 'respond_instant', 'cardId': cardId});

  void passInstant() => _sendAction({'type': 'respond_instant'});

  void buyMarketCard({
    required bool isElementalMarket,
    required int openIndex,
    bool directSummon = false,
    CnSlotCoord? summonSlot,
  }) =>
      _sendAction({
        'type': 'buy_market',
        'isElementalMarket': isElementalMarket,
        'openIndex': openIndex,
        'directSummon': directSummon,
        if (summonSlot != null) 'summonSlot': summonSlot.toJson(),
      });

  void sellHandCard(String cardId) =>
      _sendAction({'type': 'sell_card', 'cardId': cardId});

  void refreshMarket({required bool isElementalMarket}) => _sendAction({
        'type': 'refresh_market',
        'isElementalMarket': isElementalMarket,
      });

  void endPhase3() => _sendAction({'type': 'end_phase_3'});

  void finishCleanup({List<String> discardCardIds = const []}) => _sendAction({
        'type': 'finish_cleanup',
        'discardCardIds': discardCardIds,
      });

  void submitMandatoryShift(CnSlotCoord sourceSlot) =>
      _sendAction({'type': 'submit_shift', 'sourceSlot': sourceSlot.toJson()});

  void submitChoice({
    bool skip = false,
    List<CnSlotCoord> selectedSlots = const [],
    List<String> selectedCardIds = const [],
    int? selectedOptionIndex,
  }) =>
      _sendAction({
        'type': 'submit_choice',
        'skip': skip,
        'selectedSlots': selectedSlots.map((s) => s.toJson()).toList(),
        'selectedCardIds': selectedCardIds,
        if (selectedOptionIndex != null)
          'selectedOptionIndex': selectedOptionIndex,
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
