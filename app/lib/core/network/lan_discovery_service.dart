import '../models/common_network_models.dart';
import 'lan_discovery_stub.dart'
    if (dart.library.io) 'lan_discovery_io.dart' as impl;

abstract class LanDiscoveryService {
  static const int discoveryPort = 4546;
  static const String probePayload = 'DISCOVER_MESA_HUB_ROOM_V1';

  Stream<List<DiscoveredRoom>> get roomsStream;
  List<DiscoveredRoom> get currentRooms;

  Future<void> start({String? filterGameId});
  Future<void> triggerProbe();
  Future<void> stop();

  factory LanDiscoveryService() => impl.createLanDiscoveryService();
}
