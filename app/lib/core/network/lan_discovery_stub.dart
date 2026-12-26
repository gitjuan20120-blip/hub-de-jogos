import 'dart:async';

import '../models/common_network_models.dart';
import 'lan_discovery_service.dart';

LanDiscoveryService createLanDiscoveryService() => _StubLanDiscoveryService();

class _StubLanDiscoveryService implements LanDiscoveryService {
  final _controller = StreamController<List<DiscoveredRoom>>.broadcast();

  @override
  Stream<List<DiscoveredRoom>> get roomsStream => _controller.stream;

  @override
  List<DiscoveredRoom> get currentRooms => const [];

  @override
  Future<void> start({String? filterGameId}) async {
    if (!_controller.isClosed) {
      _controller.add(const []);
    }
  }

  @override
  Future<void> triggerProbe() async {}

  @override
  Future<void> stop() async {}
}
