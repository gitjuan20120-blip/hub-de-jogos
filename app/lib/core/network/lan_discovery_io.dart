import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/common_network_models.dart';
import 'lan_discovery_service.dart';
import 'network_info_service.dart';

LanDiscoveryService createLanDiscoveryService() => _IoLanDiscoveryService();

class _IoLanDiscoveryService implements LanDiscoveryService {
  RawDatagramSocket? _listenSocket;
  RawDatagramSocket? _probeSocket;
  Timer? _probeTimer;
  Timer? _pruneTimer;
  String? _filterGameId;

  final _controller = StreamController<List<DiscoveredRoom>>.broadcast();
  final Map<String, DiscoveredRoom> _rooms = {};

  @override
  Stream<List<DiscoveredRoom>> get roomsStream => _controller.stream;

  @override
  List<DiscoveredRoom> get currentRooms => _sortedRooms();

  List<DiscoveredRoom> _sortedRooms() {
    final list = _rooms.values
        .where((r) => _filterGameId == null || r.gameId == _filterGameId)
        .toList();
    list.sort((a, b) {
      if (a.connectionType == NetworkConnectionType.wifi &&
          b.connectionType != NetworkConnectionType.wifi) {
        return -1;
      }
      if (b.connectionType == NetworkConnectionType.wifi &&
          a.connectionType != NetworkConnectionType.wifi) {
        return 1;
      }
      return b.lastSeenMs.compareTo(a.lastSeenMs);
    });
    return list;
  }

  @override
  Future<void> start({String? filterGameId}) async {
    await stop();
    _filterGameId = filterGameId;
    try {
      _listenSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        LanDiscoveryService.discoveryPort,
        reuseAddress: true,
        reusePort: false,
      );
      _listenSocket!.broadcastEnabled = true;
      _listenSocket!.listen(_onSocketEvent, onError: (_) {});
    } catch (_) {
      try {
        _listenSocket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          0,
          reuseAddress: true,
        );
        _listenSocket!.broadcastEnabled = true;
        _listenSocket!.listen(_onSocketEvent, onError: (_) {});
      } catch (_) {}
    }

    try {
      _probeSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
        reuseAddress: true,
      );
      _probeSocket!.broadcastEnabled = true;
      _probeSocket!.listen(_onSocketEvent, onError: (_) {});
    } catch (_) {}

    await triggerProbe();
    _probeTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => triggerProbe(),
    );
    _pruneTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _pruneStale(),
    );
  }

  void _onSocketEvent(RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    final sockets = [_listenSocket, _probeSocket];
    for (final s in sockets) {
      if (s == null) continue;
      Datagram? dg;
      while ((dg = s.receive()) != null) {
        _handleDatagram(dg!);
      }
    }
  }

  void _handleDatagram(Datagram dg) {
    try {
      final raw = utf8.decode(dg.data);
      if (raw == LanDiscoveryService.probePayload) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      final type = decoded['type'];
      if (type != 'mesa_hub_room_beacon' && type != 'detetive_room_beacon') {
        return;
      }
      final room = DiscoveredRoom.fromJson(
        {
          ...decoded,
          'hostIp': (decoded['hostIp'] as String?)?.isNotEmpty == true
              ? decoded['hostIp']
              : dg.address.address,
        },
      );
      if (_filterGameId != null && room.gameId != _filterGameId) return;

      final key = '${room.gameId}:${room.hostIp}:${room.port}';
      _rooms[key] = room;
      if (!_controller.isClosed) {
        _controller.add(_sortedRooms());
      }
    } catch (_) {}
  }

  @override
  Future<void> triggerProbe() async {
    final socket = _probeSocket ?? _listenSocket;
    if (socket == null) return;
    final bytes = utf8.encode(LanDiscoveryService.probePayload);
    final targets = <InternetAddress>{
      InternetAddress('255.255.255.255'),
    };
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

    for (final target in targets) {
      try {
        socket.send(bytes, target, LanDiscoveryService.discoveryPort);
      } catch (_) {}
    }
  }

  void _pruneStale() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final before = _rooms.length;
    _rooms.removeWhere((_, r) => now - r.lastSeenMs > 8000);
    if (_rooms.length != before && !_controller.isClosed) {
      _controller.add(_sortedRooms());
    }
  }

  @override
  Future<void> stop() async {
    _probeTimer?.cancel();
    _probeTimer = null;
    _pruneTimer?.cancel();
    _pruneTimer = null;
    try {
      _listenSocket?.close();
    } catch (_) {}
    _listenSocket = null;
    try {
      _probeSocket?.close();
    } catch (_) {}
    _probeSocket = null;
    _rooms.clear();
  }
}
