import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../../core/network/lan_discovery_service.dart';
import '../../../core/network/network_info_service.dart';
import '../engine/scout_engine.dart';
import '../models/scout_models.dart';
import 'scout_host_server.dart';

ScoutHostServer createScoutHostServer() => _IoScoutHostServer();

class _IoScoutHostServer implements ScoutHostServer {
  final ScoutEngine _engine = ScoutEngine();

  HttpServer? _httpServer;
  RawDatagramSocket? _udpSocket;
  Timer? _beaconTimer;
  Timer? _botTimer;

  ScoutState? _state;
  final Map<String, WebSocket> _socketsByPlayerId = {};
  final Map<String, double> _voiceLevelsByPlayerId = {};
  final Set<String> _voiceReadyPlayerIds = {};

  @override
  bool get isRunning => _httpServer != null;

  @override
  ScoutState? get authoritativeState => _state;

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    return List.generate(4, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  @override
  Future<StartedScoutHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    int port = ScoutHostServer.defaultPort,
  }) async {
    await stop();

    final primary = await NetworkInfoService.pickPrimaryAddress(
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
      hostIp: primary.ip,
      hostPort: server.port,
      connectionType: primary.type,
      targetPlayerCount: targetPlayerCount,
      hostId: hostId,
      hostName: hostName,
    );

    server.listen(_handleHttpRequest, onError: (_) {});
    await _startUdpBeacon();

    _botTimer = Timer.periodic(
      const Duration(milliseconds: 1050),
      (_) => _tickBots(),
    );

    return StartedScoutHostInfo(
      roomCode: roomCode,
      hostIp: primary.ip,
      port: server.port,
      connectionType: primary.type,
    );
  }

  Future<void> _startUdpBeacon() async {
    try {
      _udpSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        LanDiscoveryService.discoveryPort,
        reuseAddress: true,
        reusePort: false,
      );
      _udpSocket!.broadcastEnabled = true;
      _udpSocket!.listen((event) {
        if (event != RawSocketEvent.read) return;
        Datagram? dg;
        while ((dg = _udpSocket?.receive()) != null) {
          final text = utf8.decode(dg!.data, allowMalformed: true);
          if (text == LanDiscoveryService.probePayload) {
            _sendBeaconTo(dg.address, dg.port);
          }
        }
      }, onError: (_) {});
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

    _beaconTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _broadcastBeacon(),
    );
    _broadcastBeacon();
  }

  Map<String, dynamic>? _beaconJson() {
    final s = _state;
    if (s == null) return null;
    final hostPlayer = s.players.firstWhere(
      (p) => p.isHost,
      orElse: () => s.players.first,
    );
    return {
      'type': 'mesa_hub_room_beacon',
      'gameId': 'scout',
      'roomCode': s.roomCode,
      'roomName': s.roomName,
      'hostName': hostPlayer.name,
      'hostIp': s.hostIp,
      'port': s.hostPort,
      'currentPlayers': s.players.length,
      'maxPlayers': s.targetPlayerCount,
      'connectionType': s.connectionType.name,
      'started': s.phase != ScoutPhase.lobby,
    };
  }

  Future<void> _broadcastBeacon() async {
    final socket = _udpSocket;
    final json = _beaconJson();
    if (socket == null || json == null) return;
    final bytes = utf8.encode(jsonEncode(json));
    final targets = <InternetAddress>{InternetAddress('255.255.255.255')};
    try {
      final addrs = await NetworkInfoService.listLocalAddresses();
      for (final a in addrs) {
        final parts = a.ip.split('.');
        if (parts.length == 4) {
          targets
              .add(InternetAddress('${parts[0]}.${parts[1]}.${parts[2]}.255'));
        }
      }
    } catch (_) {}
    for (final t in targets) {
      try {
        socket.send(bytes, t, LanDiscoveryService.discoveryPort);
      } catch (_) {}
    }
  }

  void _sendBeaconTo(InternetAddress address, int port) {
    final socket = _udpSocket;
    final json = _beaconJson();
    if (socket == null || json == null) return;
    try {
      socket.send(utf8.encode(jsonEncode(json)), address, port);
    } catch (_) {}
  }

  Future<void> _handleHttpRequest(HttpRequest req) async {
    try {
      if (req.uri.path == '/ws' && WebSocketTransformer.isUpgradeRequest(req)) {
        final ws = await WebSocketTransformer.upgrade(req);
        _attachClientSocket(ws);
        return;
      }
      if (req.uri.path == '/info') {
        final json = _beaconJson();
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode(json ?? {}));
        await req.response.close();
        return;
      }
      req.response.statusCode = HttpStatus.notFound;
      await req.response.close();
    } catch (_) {
      try {
        await req.response.close();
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
                incomingGameId != 'scout') {
              socket.add(jsonEncode({
                'type': 'error',
                'message':
                    'Esta sala é de Scout. Abra Scout no Hub para entrar.',
              }));
              unawaited(socket.close());
              return;
            }

            final pid = decoded['playerId'] as String? ?? '';
            final name = decoded['name'] as String? ?? 'Artista';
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
              _voiceReadyPlayerIds.add(boundPlayerId!);
              _notifyVoicePeerJoined(boundPlayerId!);
            }
            return;
          }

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
              _voiceLevelsByPlayerId[boundPlayerId!] =
                  isSpeaking ? level : 0.0;
              _broadcastVoiceLevels();
            }
            return;
          }

          if (boundPlayerId != null) {
            handleActionFromPlayer(boundPlayerId!, decoded);
          }
        } catch (_) {}
      },
      onDone: () => _handleDisconnect(boundPlayerId),
      onError: (_) => _handleDisconnect(boundPlayerId),
    );
  }

  void _handleDisconnect(String? playerId) {
    if (playerId == null) return;
    _socketsByPlayerId.remove(playerId);
    _voiceReadyPlayerIds.remove(playerId);
    _voiceLevelsByPlayerId.remove(playerId);
    _broadcastVoiceLevels();
    if (_state != null) {
      if (_state!.phase == ScoutPhase.lobby) {
        final target = _state!.playerById(playerId);
        if (target != null && !target.isHost) {
          _state = _engine.removePlayer(_state!, playerId).state;
        }
      } else {
        _state = _state!.copyWith(
          players: _state!.players
              .map((p) =>
                  p.id == playerId ? p.copyWith(isConnected: false) : p)
              .toList(),
        );
      }
      _broadcastState();
    }
    for (final entry in _socketsByPlayerId.entries) {
      try {
        entry.value.add(jsonEncode({
          'type': 'rtc_peer_left',
          'peerId': playerId,
        }));
      } catch (_) {}
    }
  }

  void _notifyVoicePeerJoined(String newPeerId) {
    final newSock = _socketsByPlayerId[newPeerId];
    for (final entry in _socketsByPlayerId.entries) {
      if (entry.key == newPeerId) continue;
      try {
        entry.value.add(jsonEncode({
          'type': 'rtc_peer_joined',
          'peerId': newPeerId,
        }));
        newSock?.add(jsonEncode({
          'type': 'rtc_peer_joined',
          'peerId': entry.key,
        }));
      } catch (_) {}
    }
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {
    final s = _state;
    if (s == null) return;
    final type = payload['type'] as String? ?? '';
    final actor = s.playerById(playerId);
    if (actor == null) return;

    ScoutEngineResult res = ScoutEngineResult(s);

    switch (type) {
      case 'update_target_count':
        if (actor.isHost) {
          res = _engine.updateTargetPlayerCount(
            s,
            (payload['count'] as num).toInt(),
          );
        }
        break;
      case 'add_bot':
        if (actor.isHost) {
          final botNum = s.players.length + 1;
          res = _engine.addPlayer(
            s,
            playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$botNum',
            name: 'Artista $botNum (Bot)',
            isBot: true,
          );
        }
        break;
      case 'fill_bots':
        if (actor.isHost) {
          var working = s;
          while (working.players.length < working.targetPlayerCount) {
            final numIdx = working.players.length + 1;
            final r = _engine.addPlayer(
              working,
              playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$numIdx',
              name: 'Artista $numIdx (Bot)',
              isBot: true,
            );
            if (!r.isOk) break;
            working = r.state;
          }
          res = ScoutEngineResult(working);
        }
        break;
      case 'kick_player':
        if (actor.isHost) {
          final tid = payload['targetId'] as String? ?? '';
          res = _engine.removePlayer(s, tid);
          _socketsByPlayerId.remove(tid)?.close();
        }
        break;
      case 'start_game':
        if (actor.isHost) {
          res = _engine.startGame(s);
        }
        break;
      case 'next_round':
        if (actor.isHost) {
          res = _engine.startNextRound(s);
        }
        break;
      case 'reset_lobby':
        if (actor.isHost) {
          res = _engine.resetToLobby(s);
        }
        break;
      case 'toggle_mute':
        final muted = payload['muted'] as bool? ?? false;
        res = _engine.toggleMute(s, playerId, muted);
        if (muted) {
          _voiceLevelsByPlayerId[playerId] = 0.0;
          _broadcastVoiceLevels();
        }
        break;
      case 'toggle_initial_flip':
        res = _engine.toggleInitialHandOrientation(s, playerId);
        break;
      case 'confirm_orientation':
        res = _engine.confirmInitialOrientation(s, playerId);
        break;
      case 'show':
        final rawIndices = (payload['indices'] as List<dynamic>?) ?? const [];
        final indices = rawIndices.map((e) => (e as num).toInt()).toList();
        res = _engine.performShow(s, playerId, indices);
        break;
      case 'scout':
        final sideName = payload['side'] as String? ?? 'left';
        final side = sideName == 'right'
            ? ScoutEndSide.right
            : ScoutEndSide.left;
        final flip = payload['flip'] as bool? ?? false;
        final insertIndex = (payload['insertIndex'] as num?)?.toInt() ?? 0;
        final useScoutAndShow = payload['useScoutAndShow'] as bool? ?? false;
        res = _engine.performScout(
          s,
          playerId,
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
      _socketsByPlayerId[playerId]?.add(jsonEncode({
        'type': 'error',
        'message': res.error,
      }));
      return;
    }

    _state = res.state;
    _broadcastState();
  }

  void _tickBots() {
    final s = _state;
    if (s == null) return;
    final next = _engine.stepBotIfNeeded(s);
    if (next != null) {
      _state = next;
      _broadcastState();
    }
  }

  void _broadcastState() {
    final s = _state;
    if (s == null) return;
    for (final entry in _socketsByPlayerId.entries) {
      try {
        final filtered = s.forViewer(entry.key);
        entry.value.add(jsonEncode({
          'type': 'state',
          'gameId': 'scout',
          'state': filtered.toJson(),
        }));
      } catch (_) {}
    }
  }

  void _broadcastVoiceLevels() {
    final msg = jsonEncode({
      'type': 'voice_levels',
      'levels': _voiceLevelsByPlayerId,
    });
    for (final sock in _socketsByPlayerId.values) {
      try {
        sock.add(msg);
      } catch (_) {}
    }
  }

  @override
  Future<void> stop() async {
    _beaconTimer?.cancel();
    _beaconTimer = null;
    _botTimer?.cancel();
    _botTimer = null;
    try {
      _udpSocket?.close();
    } catch (_) {}
    _udpSocket = null;
    final sockets = _socketsByPlayerId.values.toList();
    _socketsByPlayerId.clear();
    _voiceReadyPlayerIds.clear();
    _voiceLevelsByPlayerId.clear();
    for (final s in sockets) {
      try {
        await s.close();
      } catch (_) {}
    }
    try {
      await _httpServer?.close(force: true);
    } catch (_) {}
    _httpServer = null;
    _state = null;
  }
}
