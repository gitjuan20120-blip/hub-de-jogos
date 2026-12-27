import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../../core/network/lan_discovery_service.dart';
import '../../../core/network/network_info_service.dart';
import '../engine/coup_engine.dart';
import '../models/coup_models.dart';
import 'coup_host_server.dart';

CoupHostServer createCoupHostServer() => _IoCoupHostServer();

class _IoCoupHostServer implements CoupHostServer {
  final CoupEngine _engine = CoupEngine();
  final Map<String, WebSocket> _socketsByPlayerId = {};
  final Map<String, double> _voiceLevelsByPlayerId = {};

  HttpServer? _httpServer;
  RawDatagramSocket? _udpSocket;
  Timer? _beaconTimer;
  Timer? _botTimer;

  CoupState? _state;

  @override
  bool get isRunning => _httpServer != null;

  @override
  CoupState? get authoritativeState => _state;

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    return List.generate(4, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  @override
  Future<StartedCoupHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    required CoupDeckMode deckMode,
    int port = CoupHostServer.defaultPort,
  }) async {
    await stop();

    // Wi-Fi como fonte primária de conexão (conforme README_COUP.txt)
    final primaryAddr = await NetworkInfoService.pickPrimaryAddress(
      preferred: NetworkConnectionType.wifi,
    );

    HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    } catch (_) {
      server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }
    _httpServer = server;

    final roomCode = _generateRoomCode();
    _state = _engine.createLobby(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: primaryAddr.ip,
      hostPort: server.port,
      connectionType: primaryAddr.type,
      targetPlayerCount: targetPlayerCount,
      deckMode: deckMode,
      hostId: hostId,
      hostName: hostName,
    );

    server.listen(_handleHttpRequest, onError: (_) {});
    await _startUdpBeacon();

    _botTimer = Timer.periodic(
      const Duration(milliseconds: 1100),
      (_) => _tickBots(),
    );

    return StartedCoupHostInfo(
      roomCode: roomCode,
      hostIp: primaryAddr.ip,
      port: server.port,
      connectionType: primaryAddr.type,
    );
  }

  Future<void> _startUdpBeacon() async {
    try {
      _udpSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        LanDiscoveryService.discoveryPort,
        reuseAddress: true,
      );
      _udpSocket!.broadcastEnabled = true;
      _udpSocket!.listen((event) {
        if (event != RawSocketEvent.read) return;
        final dg = _udpSocket?.receive();
        if (dg == null) return;
        try {
          final msg = utf8.decode(dg.data);
          if (msg == LanDiscoveryService.probePayload) {
            _sendBeaconTo(dg.address, dg.port);
          }
        } catch (_) {}
      });
    } catch (_) {
      try {
        _udpSocket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          0,
          reuseAddress: true,
        );
        _udpSocket!.broadcastEnabled = true;
      } catch (_) {}
    }

    _broadcastBeacon();
    _beaconTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _broadcastBeacon(),
    );
  }

  Map<String, dynamic> _beaconMap() {
    final s = _state!;
    final hostPlayer = s.players.firstWhere(
      (p) => p.isHost,
      orElse: () => s.players.first,
    );
    return {
      'type': 'mesa_hub_room_beacon',
      'gameId': 'coup',
      'roomCode': s.roomCode,
      'roomName': s.roomName,
      'hostName': hostPlayer.name,
      'hostIp': s.hostIp,
      'port': s.hostPort,
      'currentPlayers': s.players.length,
      'maxPlayers': s.targetPlayerCount,
      'connectionType': s.connectionType.name,
      'started': s.phase != CoupPhase.lobby,
    };
  }

  void _sendBeaconTo(InternetAddress address, int port) {
    final socket = _udpSocket;
    if (socket == null || _state == null) return;
    try {
      final bytes = utf8.encode(jsonEncode(_beaconMap()));
      socket.send(bytes, address, port);
    } catch (_) {}
  }

  Future<void> _broadcastBeacon() async {
    if (_udpSocket == null || _state == null) return;
    final targets = <InternetAddress>{InternetAddress('255.255.255.255')};
    try {
      final parts = _state!.hostIp.split('.');
      if (parts.length == 4) {
        targets.add(InternetAddress('${parts[0]}.${parts[1]}.${parts[2]}.255'));
      }
    } catch (_) {}
    for (final t in targets) {
      _sendBeaconTo(t, LanDiscoveryService.discoveryPort);
    }
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    try {
      request.response.headers
        ..set('Access-Control-Allow-Origin', '*')
        ..set('Access-Control-Allow-Methods', 'GET, OPTIONS');

      if (request.uri.path == '/info') {
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(_beaconMap()));
        await request.response.close();
        return;
      }

      if (request.uri.path == '/ws' &&
          WebSocketTransformer.isUpgradeRequest(request)) {
        final socket = await WebSocketTransformer.upgrade(request);
        _attachClientSocket(socket);
        return;
      }

      request.response.statusCode = HttpStatus.ok;
      request.response.write('Coup Wi-Fi Host');
      await request.response.close();
    } catch (_) {
      try {
        await request.response.close();
      } catch (_) {}
    }
  }

  void _attachClientSocket(WebSocket socket) {
    String? boundPlayerId;

    socket.listen(
      (rawData) {
        try {
          final decoded = jsonDecode(rawData as String);
          if (decoded is! Map<String, dynamic>) return;
          final type = decoded['type'] as String? ?? '';

          if (type == 'join') {
            final incomingGameId = decoded['gameId'] as String?;
            if (incomingGameId != null &&
                incomingGameId.isNotEmpty &&
                incomingGameId != 'coup') {
              socket.add(jsonEncode({
                'type': 'error',
                'message':
                    'Esta sala é de Coup. Abra Coup no Hub para entrar.',
              }));
              unawaited(socket.close());
              return;
            }
            final pid = decoded['playerId'] as String? ?? '';
            final name = decoded['name'] as String? ?? 'Nobre';
            if (pid.isEmpty || _state == null) return;

            final alreadyExists = _state!.players.any((p) => p.id == pid);
            if (!alreadyExists) {
              final res = _engine.addPlayer(_state!, playerId: pid, name: name);
              if (!res.isOk) {
                socket.add(jsonEncode({'type': 'error', 'message': res.error}));
                return;
              }
              _state = res.state;
            } else {
              _state = _state!.copyWith(
                players: _state!.players
                    .map((p) =>
                        p.id == pid ? p.copyWith(isConnected: true) : p)
                    .toList(),
              );
            }

            boundPlayerId = pid;
            _socketsByPlayerId[pid] = socket;
            _broadcastState();
            _notifyVoicePeerJoined(pid);
            return;
          }

          if (type == 'voice_ready') {
            if (boundPlayerId != null) {
              _notifyVoicePeerJoined(boundPlayerId!);
            }
            return;
          }

          // Sinalização WebRTC P2P sem nunca devolver ao próprio remetente (zero retorno de voz!)
          if (type == 'rtc_offer' ||
              type == 'rtc_answer' ||
              type == 'rtc_ice') {
            final toId = decoded['to'] as String?;
            if (toId != null && boundPlayerId != null && toId != boundPlayerId) {
              final targetSocket = _socketsByPlayerId[toId];
              if (targetSocket != null) {
                targetSocket.add(jsonEncode({
                  ...decoded,
                  'from': boundPlayerId,
                }));
              }
            }
            return;
          }

          if (type == 'voice_activity') {
            if (boundPlayerId != null) {
              final level = ((decoded['level'] as num?)?.toDouble() ?? 0.0)
                  .clamp(0.0, 1.0);
              final isSpeaking = decoded['isSpeaking'] as bool? ?? false;
              final player = _state?.playerById(boundPlayerId);
              if (!isSpeaking || (player?.isMuted ?? false) || level <= 0.01) {
                _voiceLevelsByPlayerId.remove(boundPlayerId);
              } else {
                _voiceLevelsByPlayerId[boundPlayerId!] = level;
              }
              _broadcastVoiceLevels();
            }
            return;
          }

          if (boundPlayerId != null) {
            handleActionFromPlayer(boundPlayerId!, decoded);
          }
        } catch (_) {}
      },
      onDone: () {
        if (boundPlayerId != null && _state != null) {
          final pid = boundPlayerId!;
          _socketsByPlayerId.remove(pid);
          _voiceLevelsByPlayerId.remove(pid);
          _state = _engine.removePlayer(_state!, pid).state;
          _broadcastState();
          _broadcastVoiceLevels();
          _notifyVoicePeerLeft(pid);
        }
      },
      onError: (_) {},
    );
  }

  void _notifyVoicePeerJoined(String joinedId) {
    for (final entry in _socketsByPlayerId.entries) {
      if (entry.key == joinedId) continue;
      try {
        entry.value.add(jsonEncode({
          'type': 'rtc_peer_joined',
          'peerId': joinedId,
        }));
      } catch (_) {}
    }
  }

  void _notifyVoicePeerLeft(String leftId) {
    for (final entry in _socketsByPlayerId.entries) {
      try {
        entry.value.add(jsonEncode({
          'type': 'rtc_peer_left',
          'peerId': leftId,
        }));
      } catch (_) {}
    }
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {
    if (_state == null) return;
    final type = payload['type'] as String? ?? '';
    CoupEngineResult res = CoupEngineResult(_state!);

    switch (type) {
      case 'update_settings':
        if (_state!.playerById(playerId)?.isHost == true) {
          res = _engine.updateSettings(
            _state!,
            targetPlayerCount: (payload['targetPlayerCount'] as num?)?.toInt(),
            deckMode: payload['deckMode'] != null
                ? CoupDeckMode.values.firstWhere(
                    (m) => m.name == payload['deckMode'],
                    orElse: () => _state!.deckMode,
                  )
                : null,
          );
        }
        break;
      case 'add_bot':
        if (_state!.playerById(playerId)?.isHost == true) {
          final n = _state!.players.length + 1;
          res = _engine.addPlayer(
            _state!,
            playerId: 'cbot_${DateTime.now().microsecondsSinceEpoch}_$n',
            name: 'Nobre Bot $n',
            isBot: true,
          );
        }
        break;
      case 'fill_bots':
        if (_state!.playerById(playerId)?.isHost == true) {
          var cur = _state!;
          while (cur.players.length < cur.targetPlayerCount) {
            final n = cur.players.length + 1;
            final r = _engine.addPlayer(
              cur,
              playerId: 'cbot_${DateTime.now().microsecondsSinceEpoch}_$n',
              name: 'Nobre Bot $n',
              isBot: true,
            );
            if (!r.isOk) break;
            cur = r.state;
          }
          res = CoupEngineResult(cur);
        }
        break;
      case 'remove_player':
        if (_state!.playerById(playerId)?.isHost == true) {
          res = _engine.removePlayer(_state!, payload['targetId'] as String);
        }
        break;
      case 'start_game':
        if (_state!.playerById(playerId)?.isHost == true) {
          res = _engine.startGame(_state!);
        }
        break;
      case 'reset_to_lobby':
        if (_state!.playerById(playerId)?.isHost == true) {
          res = CoupEngineResult(_engine.resetToLobby(_state!));
        }
        break;
      case 'toggle_mute':
        final muted = payload['isMuted'] as bool? ?? false;
        res = _engine.toggleMute(_state!, playerId, muted);
        if (muted) {
          _voiceLevelsByPlayerId.remove(playerId);
          _broadcastVoiceLevels();
        }
        break;
      case 'declare_action':
        final action = CoupActionType.values.firstWhere(
          (a) => a.name == payload['action'],
          orElse: () => CoupActionType.income,
        );
        final guessed = payload['guessedCharacter'] != null
            ? CoupCharacterX.fromId(payload['guessedCharacter'] as String)
            : null;
        res = _engine.declareAction(
          _state!,
          playerId: playerId,
          action: action,
          targetPlayerId: payload['targetPlayerId'] as String?,
          guessedCharacter: guessed,
        );
        break;
      case 'pass_action':
        res = _engine.passOnAction(_state!, playerId);
        break;
      case 'challenge_action':
        res = _engine.challengeAction(_state!, playerId);
        break;
      case 'block_action':
        res = _engine.blockAction(
          _state!,
          blockerId: playerId,
          character: CoupCharacterX.fromId(payload['character'] as String),
        );
        break;
      case 'pass_block':
        res = _engine.passOnBlock(_state!, playerId);
        break;
      case 'challenge_block':
        res = _engine.challengeBlock(_state!, playerId);
        break;
      case 'choose_influence_loss':
        res = _engine.chooseInfluenceToLose(
          _state!,
          playerId: playerId,
          cardId: payload['cardId'] as String,
        );
        break;
      case 'confirm_exchange':
        res = _engine.confirmExchangeReturn(
          _state!,
          playerId: playerId,
          returnCardIds:
              (payload['returnCardIds'] as List<dynamic>).cast<String>(),
        );
        break;
      case 'examine_target_pick':
        res = _engine.targetChooseCardToExamine(
          _state!,
          playerId: playerId,
          cardId: payload['cardId'] as String,
        );
        break;
      case 'examine_decide':
        res = _engine.inquisitorDecideExamine(
          _state!,
          playerId: playerId,
          forceSwap: payload['forceSwap'] as bool? ?? false,
        );
        break;
      case 'draw_court_deck':
        res = _engine.drawFromCourtDeck(_state!, playerId);
        break;
    }

    if (!res.isOk) {
      final sock = _socketsByPlayerId[playerId];
      if (sock != null) {
        try {
          sock.add(jsonEncode({'type': 'error', 'message': res.error}));
        } catch (_) {}
      }
      return;
    }

    _state = res.state;
    _broadcastState();
  }

  void _tickBots() {
    if (_state == null) return;
    final stepped = _engine.stepBotIfNeeded(_state!);
    if (stepped != null) {
      _state = stepped;
      _broadcastState();
    }
  }

  void _broadcastVoiceLevels() {
    final msg = jsonEncode({
      'type': 'voice_levels',
      'levels': _voiceLevelsByPlayerId,
    });
    for (final sock in _socketsByPlayerId.values.toList()) {
      try {
        sock.add(msg);
      } catch (_) {}
    }
  }

  void _broadcastState() {
    if (_state == null) return;
    for (final entry in _socketsByPlayerId.entries.toList()) {
      final filtered = _state!.forPlayer(entry.key);
      try {
        entry.value.add(jsonEncode({
          'type': 'state',
          'gameId': 'coup',
          'state': filtered.toJson(),
        }));
      } catch (_) {}
    }
  }

  @override
  Future<void> stop() async {
    _botTimer?.cancel();
    _botTimer = null;
    _beaconTimer?.cancel();
    _beaconTimer = null;
    try {
      _udpSocket?.close();
    } catch (_) {}
    _udpSocket = null;
    _voiceLevelsByPlayerId.clear();
    final sockets = _socketsByPlayerId.values.toList();
    _socketsByPlayerId.clear();
    for (final sock in sockets) {
      try {
        await sock.close();
      } catch (_) {}
    }
    try {
      await _httpServer?.close(force: true);
    } catch (_) {}
    _httpServer = null;
    _state = null;
  }
}
