import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/network/network_info_service.dart';
import '../../../core/network/p2p_online_transport.dart';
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

  // Modo Experimental Online P2P (WebRTC DataChannel + sinalização Trystero/MQTT)
  P2pOnlineHost? _p2pHost;
  P2pOnlineClient? _p2pClient;
  final Map<String, String> _p2pPeerToPlayerId = {};
  final Map<String, String> _p2pPlayerToPeerId = {};
  final Map<String, double> _p2pHostVoiceLevels = {};
  String _p2pStatusText = '';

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
  @override
  bool get isP2pOnline => _p2pHost != null || _p2pClient != null;
  String get p2pStatusText => _p2pStatusText;
  List<String> get p2pConnectedRelays =>
      _p2pHost?.connectedRelayNames ??
      _p2pClient?.connectedRelayNames ??
      const [];
  int get p2pRemotePeersCount => _p2pHost?.connectedPeerIds.length ?? 0;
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
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    notifyListeners();

    final pid = _genPlayerId();
    _selfId = pid;

    if (NetworkInfoService.supportsEmbeddedServer) {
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

    _isLocalFallback = true;
    final primary = await NetworkInfoService.pickPrimaryAddress(
      preferred: NetworkConnectionType.wifi,
    );
    _localAuthoritative = _localEngine.createLobby(
      roomCode: _genCode(),
      roomName: roomName,
      hostIp: primary.ip,
      hostPort: UnoHostServer.defaultPort,
      connectionType: NetworkConnectionType.wifi,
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
        'gameId': 'uno',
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

  // ==================== MODO EXPERIMENTAL ONLINE P2P (WebRTC / Trystero MQTT) ====================

  Future<bool> createOnlineP2pRoom({
    required String hostName,
    required String roomName,
    required int targetPlayerCount,
    required bool allowStacking,
    P2pIceConfig iceConfig = const P2pIceConfig(),
  }) async {
    await leaveSession();
    _isConnecting = true;
    _errorMessage = null;
    _p2pStatusText = 'Iniciando sala Online P2P...';
    notifyListeners();

    final pid = _genPlayerId();
    final roomCode = _genCode();
    final cleanHostName =
        hostName.trim().isEmpty ? 'Anfitrião' : hostName.trim();
    final cleanRoomName =
        roomName.trim().isEmpty ? 'Mesa UNO Online' : roomName.trim();
    _selfId = pid;

    final host = P2pOnlineHost(
      gameId: 'uno',
      roomCode: roomCode,
      hostPeerId: pid,
      roomName: cleanRoomName,
      hostName: cleanHostName,
      iceConfig: iceConfig,
      onPeerMessage: _onP2pHostPeerMessage,
      onPeerDisconnected: _onP2pHostPeerDisconnected,
      onStatusChanged: (st) {
        _p2pStatusText = st;
        notifyListeners();
      },
    );
    _p2pHost = host;

    final started = await host.start();
    if (!started) {
      _errorMessage = host.statusText;
      await leaveSession();
      _isConnecting = false;
      notifyListeners();
      return false;
    }

    _localAuthoritative = _localEngine.createLobby(
      roomCode: roomCode,
      roomName: cleanRoomName,
      hostIp: 'P2P • $roomCode',
      hostPort: UnoHostServer.defaultPort,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: targetPlayerCount,
      allowStacking: allowStacking,
      hostId: pid,
      hostName: cleanHostName,
    );
    _state = _localAuthoritative!.forPlayer(pid);
    _localBotTimer = Timer.periodic(
      const Duration(milliseconds: 1050),
      (_) => _tickLocalBots(),
    );

    unawaited(voice.initialize(
      selfId: pid,
      signalSender: (sig) => _relayP2pVoiceSignal(pid, sig),
      onLocalActivity: (level, speaking) =>
          _updateP2pHostVoiceLevel(pid, speaking ? level : 0.0),
      iceServers: iceConfig.toIceServersList(),
    ));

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
    _p2pStatusText = 'Conectando Online P2P...';
    notifyListeners();

    final cleanCode = roomCode.trim().toUpperCase();
    final cleanName =
        playerName.trim().isEmpty ? 'Jogador' : playerName.trim();
    final pid = _genPlayerId();
    _selfId = pid;

    final firstStateCompleter = Completer<bool>();
    final client = P2pOnlineClient(
      gameId: 'uno',
      roomCode: cleanCode,
      clientPeerId: pid,
      iceConfig: iceConfig,
      onMessage: (decoded) {
        _handleClientIncomingMessage(decoded, firstStateCompleter);
      },
      onDisconnected: () {
        _errorMessage = 'Túnel P2P encerrado pelo anfitrião ou queda de rede.';
        _p2pStatusText = 'Desconectado';
        if (!firstStateCompleter.isCompleted) {
          firstStateCompleter.complete(false);
        }
        notifyListeners();
      },
      onStatusChanged: (st) {
        _p2pStatusText = st;
        notifyListeners();
      },
    );
    _p2pClient = client;

    final connected = await client.connect();
    if (!connected) {
      _errorMessage = client.lastError ?? 'Falha ao conectar via WebRTC P2P.';
      await leaveSession();
      _isConnecting = false;
      notifyListeners();
      return false;
    }

    client.send({
      'type': 'join',
      'gameId': 'uno',
      'playerId': pid,
      'name': cleanName,
    });

    final joined = await firstStateCompleter.future
        .timeout(const Duration(seconds: 7), onTimeout: () => false);
    if (!joined) {
      _errorMessage ??= 'Túnel P2P abriu, mas o anfitrião não confirmou a entrada.';
      await leaveSession();
      _isConnecting = false;
      notifyListeners();
      return false;
    }

    unawaited(voice.initialize(
      selfId: pid,
      signalSender: (sig) => _sendRaw(sig),
      onLocalActivity: (level, speaking) => _sendRaw({
        'type': 'voice_activity',
        'isSpeaking': speaking,
        'level': level,
      }),
      iceServers: iceConfig.toIceServersList(),
    ));

    _isConnecting = false;
    notifyListeners();
    return true;
  }

  void _onP2pHostPeerMessage(String peerId, Map<String, dynamic> decoded) {
    if (_localAuthoritative == null || _p2pHost == null) return;
    final type = decoded['type'] as String? ?? '';

    if (type == 'join') {
      final incomingGameId = decoded['gameId'] as String?;
      if (incomingGameId != null &&
          incomingGameId.isNotEmpty &&
          incomingGameId != 'uno') {
        _p2pHost!.sendToPeer(peerId, {
          'type': 'error',
          'message': 'Esta sala P2P é de UNO.',
        });
        return;
      }
      final pid = decoded['playerId'] as String? ?? peerId;
      final name = decoded['name'] as String? ?? 'Jogador';
      final existing = _localAuthoritative!.playerById(pid);
      if (existing != null) {
        _p2pPeerToPlayerId[peerId] = pid;
        _p2pPlayerToPeerId[pid] = peerId;
        _localAuthoritative = _localAuthoritative!.copyWith(
          players: _localAuthoritative!.players
              .map((p) => p.id == pid ? p.copyWith(isConnected: true) : p)
              .toList(),
        );
        _broadcastP2pHostState();
        _notifyP2pVoicePeerJoined(pid);
        return;
      }
      final res = _localEngine.addPlayer(
        _localAuthoritative!,
        playerId: pid,
        name: name,
      );
      if (!res.isOk) {
        _p2pHost!.sendToPeer(peerId, {'type': 'error', 'message': res.error});
        return;
      }
      _p2pPeerToPlayerId[peerId] = pid;
      _p2pPlayerToPeerId[pid] = peerId;
      _localAuthoritative = res.state;
      _broadcastP2pHostState();
      _notifyP2pVoicePeerJoined(pid);
      return;
    }

    final boundPid = _p2pPeerToPlayerId[peerId];
    if (boundPid == null) return;

    if (type == 'voice_ready') {
      _notifyP2pVoicePeerJoined(boundPid);
      return;
    }
    if (type == 'voice_activity') {
      final lvl =
          ((decoded['level'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);
      final speaking = decoded['isSpeaking'] as bool? ?? false;
      _updateP2pHostVoiceLevel(boundPid, speaking ? lvl : 0.0);
      return;
    }
    if (type == 'rtc_offer' || type == 'rtc_answer' || type == 'rtc_ice') {
      _relayP2pVoiceSignal(boundPid, decoded);
      return;
    }

    _handleAuthoritativeAction(boundPid, decoded);
  }

  void _onP2pHostPeerDisconnected(String peerId) {
    final pid = _p2pPeerToPlayerId.remove(peerId);
    if (pid == null) return;
    _p2pPlayerToPeerId.remove(pid);
    _p2pHostVoiceLevels.remove(pid);
    voice.removePeer(pid);
    for (final otherPeer in _p2pPlayerToPeerId.values.toList()) {
      _p2pHost?.sendToPeer(otherPeer, {'type': 'rtc_peer_left', 'peerId': pid});
    }
    if (_localAuthoritative != null) {
      _localAuthoritative = _localAuthoritative!.copyWith(
        players: _localAuthoritative!.players
            .map((p) => p.id == pid ? p.copyWith(isConnected: false) : p)
            .toList(),
      );
      _broadcastP2pHostState();
    }
  }

  void _notifyP2pVoicePeerJoined(String newPid) {
    final hostId = _selfId;
    if (hostId != null && newPid != hostId) {
      voice.onPeerJoined(newPid);
      final newPeerId = _p2pPlayerToPeerId[newPid];
      if (newPeerId != null) {
        _p2pHost?.sendToPeer(
            newPeerId, {'type': 'rtc_peer_joined', 'peerId': hostId});
      }
    }
    final newPeerId = _p2pPlayerToPeerId[newPid];
    for (final entry in _p2pPlayerToPeerId.entries.toList()) {
      if (entry.key == newPid) continue;
      _p2pHost
          ?.sendToPeer(entry.value, {'type': 'rtc_peer_joined', 'peerId': newPid});
      if (newPeerId != null) {
        _p2pHost?.sendToPeer(
            newPeerId, {'type': 'rtc_peer_joined', 'peerId': entry.key});
      }
    }
  }

  void _relayP2pVoiceSignal(String fromPid, Map<String, dynamic> signal) {
    final targetPid = signal['to'] as String?;
    if (targetPid == null || targetPid == fromPid) return;
    final routed = {...signal, 'from': fromPid};
    if (targetPid == _selfId) {
      voice.handleSignal(routed);
      return;
    }
    final targetPeerId = _p2pPlayerToPeerId[targetPid];
    if (targetPeerId != null) {
      _p2pHost?.sendToPeer(targetPeerId, routed);
    }
  }

  void _updateP2pHostVoiceLevel(String pid, double level) {
    _p2pHostVoiceLevels[pid] = level;
    _remoteVoiceLevels
      ..clear()
      ..addAll(_p2pHostVoiceLevels);
    for (final peerId in _p2pPlayerToPeerId.values.toList()) {
      _p2pHost?.sendToPeer(peerId, {
        'type': 'voice_levels',
        'levels': _p2pHostVoiceLevels,
      });
    }
    notifyListeners();
  }

  void _broadcastP2pHostState() {
    final auth = _localAuthoritative;
    if (auth == null || _selfId == null) return;
    _state = auth.forPlayer(_selfId!);
    for (final entry in _p2pPlayerToPeerId.entries.toList()) {
      final filtered = auth.forPlayer(entry.key);
      _p2pHost?.sendToPeer(entry.value, {
        'type': 'state',
        'gameId': 'uno',
        'state': filtered.toJson(),
      });
    }
    notifyListeners();
  }

  void _handleClientIncomingMessage(
    Map<String, dynamic> decoded,
    Completer<bool> completer,
  ) {
    final type = decoded['type'] as String? ?? '';
    if (type == 'state') {
      final stateGameId = decoded['gameId'] as String?;
      if (stateGameId != null && stateGameId != 'uno') {
        _errorMessage = 'Esta sala pertence a outro jogo do Hub.';
        if (!completer.isCompleted) completer.complete(false);
        notifyListeners();
        return;
      }
      _state = UnoState.fromJson(decoded['state'] as Map<String, dynamic>);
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
  }

  void _sendRaw(Map<String, dynamic> payload) {
    if (_p2pClient != null) {
      _p2pClient!.send(payload);
      return;
    }
    if (_p2pHost != null && _selfId != null) {
      _handleAuthoritativeAction(_selfId!, payload);
      return;
    }
    if (_isLocalFallback && _selfId != null) {
      _handleAuthoritativeAction(_selfId!, payload);
      return;
    }
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _tickLocalBots() {
    if ((!_isLocalFallback && _p2pHost == null) ||
        _localAuthoritative == null ||
        _selfId == null) {
      return;
    }
    final next = _localEngine.stepBotIfNeeded(_localAuthoritative!);
    if (next != null) {
      _localAuthoritative = next;
      if (_p2pHost != null) {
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
    UnoEngineResult res = UnoEngineResult(_localAuthoritative!);

    switch (type) {
      case 'update_settings':
        if (!actor.isHost) return;
        res = _localEngine.updateSettings(
          _localAuthoritative!,
          targetPlayerCount: (payload['targetPlayerCount'] as num?)?.toInt(),
          allowStacking: payload['allowStacking'] as bool?,
        );
        break;
      case 'add_bot':
        if (!actor.isHost) return;
        final n = _localAuthoritative!.players.length + 1;
        res = _localEngine.addPlayer(
          _localAuthoritative!,
          playerId: 'ubot_${DateTime.now().microsecondsSinceEpoch}_$n',
          name: 'Bot UNO $n',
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
      if (pid == _selfId) {
        _errorMessage = res.error;
        notifyListeners();
      } else {
        final peerId = _p2pPlayerToPeerId[pid];
        if (peerId != null) {
          _p2pHost?.sendToPeer(peerId, {'type': 'error', 'message': res.error});
        }
      }
      return;
    }
    _localAuthoritative = res.state;
    _errorMessage = null;
    if (_p2pHost != null) {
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
    await _p2pClient?.close();
    _p2pClient = null;
    await _p2pHost?.stop();
    _p2pHost = null;
    _p2pPeerToPlayerId.clear();
    _p2pPlayerToPeerId.clear();
    _p2pHostVoiceLevels.clear();
    _p2pStatusText = '';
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
