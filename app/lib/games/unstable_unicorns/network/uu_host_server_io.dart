import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../../core/network/lan_discovery_service.dart';
import '../../../core/network/network_info_service.dart';
import '../engine/uu_engine.dart';
import '../models/uu_models.dart';
import 'uu_host_server.dart';

UuHostServer createUuHostServer() => _IoUuHostServer();

class _IoUuHostServer implements UuHostServer {
  final UuEngine _engine = UuEngine();
  final Map<String, WebSocket> _socketsByPlayerId = {};
  final Map<String, double> _voiceLevelsByPlayerId = {};

  HttpServer? _httpServer;
  RawDatagramSocket? _udpSocket;
  Timer? _beaconTimer;
  Timer? _botTimer;
  UuState? _state;

  @override
  bool get isRunning => _httpServer != null;

  @override
  UuState? get authoritativeState => _state;

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random();
    return List.generate(4, (_) => chars[r.nextInt(chars.length)]).join();
  }

  @override
  Future<StartedUuHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    bool twoPlayerOfficialVariant = false,
    int port = UuHostServer.defaultPort,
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
      twoPlayerOfficialVariant: twoPlayerOfficialVariant,
      hostId: hostId,
      hostName: hostName,
    );

    server.listen(_handleHttpRequest, onError: (_) {});
    await _startUdpBeacon();

    _botTimer = Timer.periodic(
      const Duration(milliseconds: 900),
      (_) => _tickBots(),
    );

    return StartedUuHostInfo(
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
      'gameId': 'unstable_unicorns',
      'roomCode': s.roomCode,
      'roomName': s.roomName,
      'hostName': hostPlayer.name,
      'hostIp': s.hostIp,
      'port': s.hostPort,
      'currentPlayers': s.players.length,
      'maxPlayers': s.targetPlayerCount,
      'connectionType': s.connectionType.name,
      'started': s.phase != UuPhase.lobby,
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
                incomingGameId != 'unstable_unicorns') {
              socket.add(jsonEncode({
                'type': 'error',
                'message':
                    'Esta sala é de Unstable Unicorns. Abra Unstable Unicorns no Hub para entrar.',
              }));
              unawaited(socket.close());
              return;
            }
            final pid = decoded['playerId'] as String? ?? '';
            final name = decoded['name'] as String? ?? 'Unicórnio';
            if (pid.isEmpty || _state == null) return;

            final existing = _state!.playerById(pid);
            if (existing != null) {
              boundPlayerId = pid;
              _socketsByPlayerId[pid] = socket;
              _state = _state!.copyWith(
                players: _state!.players
                    .map((p) =>
                        p.id == pid ? p.copyWith(isConnected: true) : p)
                    .toList(),
              );
              _broadcastState();
              _notifyVoicePeerJoined(pid);
              return;
            }

            final res = _engine.addPlayer(_state!, playerId: pid, name: name);
            if (!res.isOk) {
              socket.add(jsonEncode({'type': 'error', 'message': res.error}));
              return;
            }
            boundPlayerId = pid;
            _socketsByPlayerId[pid] = socket;
            _state = res.state;
            _broadcastState();
            _notifyVoicePeerJoined(pid);
            return;
          }

          if (boundPlayerId == null) return;

          if (type == 'voice_ready') {
            _notifyVoicePeerJoined(boundPlayerId!);
            return;
          }

          if (type == 'voice_activity') {
            final level =
                ((decoded['level'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);
            final isSpeaking = decoded['isSpeaking'] as bool? ?? false;
            _voiceLevelsByPlayerId[boundPlayerId!] = isSpeaking ? level : 0.0;
            _broadcastVoiceLevels();
            return;
          }

          if (type == 'rtc_offer' ||
              type == 'rtc_answer' ||
              type == 'rtc_ice') {
            final targetId = decoded['to'] as String?;
            if (targetId == null || targetId == boundPlayerId) return;
            final targetSock = _socketsByPlayerId[targetId];
            if (targetSock != null) {
              try {
                targetSock.add(jsonEncode({
                  ...decoded,
                  'from': boundPlayerId,
                }));
              } catch (_) {}
            }
            return;
          }

          handleActionFromPlayer(boundPlayerId!, decoded);
        } catch (_) {}
      },
      onDone: () => _handleDisconnect(boundPlayerId),
      onError: (_) => _handleDisconnect(boundPlayerId),
    );
  }

  void _handleDisconnect(String? playerId) {
    if (playerId == null) return;
    _socketsByPlayerId.remove(playerId);
    _voiceLevelsByPlayerId.remove(playerId);
    final leftMsg = jsonEncode({'type': 'rtc_peer_left', 'peerId': playerId});
    for (final sock in _socketsByPlayerId.values.toList()) {
      try {
        sock.add(leftMsg);
      } catch (_) {}
    }
    if (_state != null) {
      _state = _state!.copyWith(
        players: _state!.players
            .map((p) =>
                p.id == playerId ? p.copyWith(isConnected: false) : p)
            .toList(),
      );
      _broadcastState();
      _broadcastVoiceLevels();
    }
  }

  void _tickBots() {
    if (_state == null) return;
    final next = _engine.stepBotIfNeeded(_state!);
    if (next != null) {
      _state = next;
      _broadcastState();
    }
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {
    if (_state == null) return;
    final type = payload['type'] as String? ?? '';
    final actor = _state!.playerById(playerId);
    if (actor == null) return;

    UuActionResult res = UuActionResult(_state!);

    switch (type) {
      case 'add_bot':
        if (!actor.isHost) {
          res = UuActionResult(_state!,
              error: 'Apenas o anfitrião pode adicionar bots.');
        } else {
          final botNum = _state!.players.where((p) => p.isBot).length + 1;
          res = _engine.addPlayer(
            _state!,
            playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$botNum',
            name: payload['name'] as String? ?? 'Bot Unicórnio $botNum',
            isBot: true,
          );
        }
        break;

      case 'fill_bots':
        if (!actor.isHost) {
          res = UuActionResult(_state!,
              error: 'Apenas o anfitrião pode preencher com bots.');
        } else {
          res = _engine.fillWithBots(_state!);
        }
        break;

      case 'remove_player':
        if (!actor.isHost) {
          res = UuActionResult(_state!,
              error: 'Apenas o anfitrião pode remover jogadores.');
        } else {
          res = _engine.removePlayer(
              _state!, payload['targetPlayerId'] as String? ?? '');
        }
        break;

      case 'start_game':
      case 'play_again':
        if (!actor.isHost) {
          res = UuActionResult(_state!,
              error: 'Apenas o anfitrião pode iniciar a partida.');
        } else {
          res = _engine.startGame(_state!);
        }
        break;

      case 'draw_card':
        res = _engine.drawCardFromDeck(_state!, playerId);
        break;

      case 'play_card':
        res = _engine.playCard(
          _state!,
          playerId: playerId,
          cardId: payload['cardId'] as String? ?? '',
          targetPlayerId: payload['targetPlayerId'] as String?,
        );
        break;

      case 'respond_neigh':
        res = _engine.respondNeigh(
          _state!,
          playerId: playerId,
          instantCardId: payload['cardId'] as String?,
        );
        break;

      case 'submit_choice':
        res = _engine.submitChoice(
          _state!,
          playerId: playerId,
          skip: payload['skip'] as bool? ?? false,
          selectedPlayerId: payload['selectedPlayerId'] as String?,
          selectedCardIds: (payload['selectedCardIds'] as List? ?? const [])
              .map((e) => e.toString())
              .toList(),
        );
        break;

      default:
        return;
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

  void _broadcastState() {
    if (_state == null) return;
    for (final entry in _socketsByPlayerId.entries.toList()) {
      final filtered = _state!.forPlayer(entry.key);
      try {
        entry.value.add(jsonEncode({
          'type': 'state',
          'gameId': 'unstable_unicorns',
          'state': filtered.toJson(),
        }));
      } catch (_) {}
    }
  }

  void _notifyVoicePeerJoined(String newPeerId) {
    final newSock = _socketsByPlayerId[newPeerId];
    for (final entry in _socketsByPlayerId.entries.toList()) {
      if (entry.key == newPeerId) continue;
      try {
        entry.value.add(jsonEncode({
          'type': 'rtc_peer_joined',
          'peerId': newPeerId,
        }));
      } catch (_) {}
      try {
        newSock?.add(jsonEncode({
          'type': 'rtc_peer_joined',
          'peerId': entry.key,
        }));
      } catch (_) {}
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
