import '../models/fishing_models.dart';
import 'fishing_host_server.dart';

FishingHostServer createFishingHostServer() => _StubFishingHostServer();

class _StubFishingHostServer implements FishingHostServer {
  @override
  bool get isRunning => false;

  @override
  FishingState? get authoritativeState => null;

  @override
  Future<StartedFishingHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    int port = FishingHostServer.defaultPort,
  }) async {
    throw UnsupportedError(
        'Servidor Wi-Fi embarcado suportado em Android, iOS e Desktop.');
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {}

  @override
  Future<void> stop() async {}
}
