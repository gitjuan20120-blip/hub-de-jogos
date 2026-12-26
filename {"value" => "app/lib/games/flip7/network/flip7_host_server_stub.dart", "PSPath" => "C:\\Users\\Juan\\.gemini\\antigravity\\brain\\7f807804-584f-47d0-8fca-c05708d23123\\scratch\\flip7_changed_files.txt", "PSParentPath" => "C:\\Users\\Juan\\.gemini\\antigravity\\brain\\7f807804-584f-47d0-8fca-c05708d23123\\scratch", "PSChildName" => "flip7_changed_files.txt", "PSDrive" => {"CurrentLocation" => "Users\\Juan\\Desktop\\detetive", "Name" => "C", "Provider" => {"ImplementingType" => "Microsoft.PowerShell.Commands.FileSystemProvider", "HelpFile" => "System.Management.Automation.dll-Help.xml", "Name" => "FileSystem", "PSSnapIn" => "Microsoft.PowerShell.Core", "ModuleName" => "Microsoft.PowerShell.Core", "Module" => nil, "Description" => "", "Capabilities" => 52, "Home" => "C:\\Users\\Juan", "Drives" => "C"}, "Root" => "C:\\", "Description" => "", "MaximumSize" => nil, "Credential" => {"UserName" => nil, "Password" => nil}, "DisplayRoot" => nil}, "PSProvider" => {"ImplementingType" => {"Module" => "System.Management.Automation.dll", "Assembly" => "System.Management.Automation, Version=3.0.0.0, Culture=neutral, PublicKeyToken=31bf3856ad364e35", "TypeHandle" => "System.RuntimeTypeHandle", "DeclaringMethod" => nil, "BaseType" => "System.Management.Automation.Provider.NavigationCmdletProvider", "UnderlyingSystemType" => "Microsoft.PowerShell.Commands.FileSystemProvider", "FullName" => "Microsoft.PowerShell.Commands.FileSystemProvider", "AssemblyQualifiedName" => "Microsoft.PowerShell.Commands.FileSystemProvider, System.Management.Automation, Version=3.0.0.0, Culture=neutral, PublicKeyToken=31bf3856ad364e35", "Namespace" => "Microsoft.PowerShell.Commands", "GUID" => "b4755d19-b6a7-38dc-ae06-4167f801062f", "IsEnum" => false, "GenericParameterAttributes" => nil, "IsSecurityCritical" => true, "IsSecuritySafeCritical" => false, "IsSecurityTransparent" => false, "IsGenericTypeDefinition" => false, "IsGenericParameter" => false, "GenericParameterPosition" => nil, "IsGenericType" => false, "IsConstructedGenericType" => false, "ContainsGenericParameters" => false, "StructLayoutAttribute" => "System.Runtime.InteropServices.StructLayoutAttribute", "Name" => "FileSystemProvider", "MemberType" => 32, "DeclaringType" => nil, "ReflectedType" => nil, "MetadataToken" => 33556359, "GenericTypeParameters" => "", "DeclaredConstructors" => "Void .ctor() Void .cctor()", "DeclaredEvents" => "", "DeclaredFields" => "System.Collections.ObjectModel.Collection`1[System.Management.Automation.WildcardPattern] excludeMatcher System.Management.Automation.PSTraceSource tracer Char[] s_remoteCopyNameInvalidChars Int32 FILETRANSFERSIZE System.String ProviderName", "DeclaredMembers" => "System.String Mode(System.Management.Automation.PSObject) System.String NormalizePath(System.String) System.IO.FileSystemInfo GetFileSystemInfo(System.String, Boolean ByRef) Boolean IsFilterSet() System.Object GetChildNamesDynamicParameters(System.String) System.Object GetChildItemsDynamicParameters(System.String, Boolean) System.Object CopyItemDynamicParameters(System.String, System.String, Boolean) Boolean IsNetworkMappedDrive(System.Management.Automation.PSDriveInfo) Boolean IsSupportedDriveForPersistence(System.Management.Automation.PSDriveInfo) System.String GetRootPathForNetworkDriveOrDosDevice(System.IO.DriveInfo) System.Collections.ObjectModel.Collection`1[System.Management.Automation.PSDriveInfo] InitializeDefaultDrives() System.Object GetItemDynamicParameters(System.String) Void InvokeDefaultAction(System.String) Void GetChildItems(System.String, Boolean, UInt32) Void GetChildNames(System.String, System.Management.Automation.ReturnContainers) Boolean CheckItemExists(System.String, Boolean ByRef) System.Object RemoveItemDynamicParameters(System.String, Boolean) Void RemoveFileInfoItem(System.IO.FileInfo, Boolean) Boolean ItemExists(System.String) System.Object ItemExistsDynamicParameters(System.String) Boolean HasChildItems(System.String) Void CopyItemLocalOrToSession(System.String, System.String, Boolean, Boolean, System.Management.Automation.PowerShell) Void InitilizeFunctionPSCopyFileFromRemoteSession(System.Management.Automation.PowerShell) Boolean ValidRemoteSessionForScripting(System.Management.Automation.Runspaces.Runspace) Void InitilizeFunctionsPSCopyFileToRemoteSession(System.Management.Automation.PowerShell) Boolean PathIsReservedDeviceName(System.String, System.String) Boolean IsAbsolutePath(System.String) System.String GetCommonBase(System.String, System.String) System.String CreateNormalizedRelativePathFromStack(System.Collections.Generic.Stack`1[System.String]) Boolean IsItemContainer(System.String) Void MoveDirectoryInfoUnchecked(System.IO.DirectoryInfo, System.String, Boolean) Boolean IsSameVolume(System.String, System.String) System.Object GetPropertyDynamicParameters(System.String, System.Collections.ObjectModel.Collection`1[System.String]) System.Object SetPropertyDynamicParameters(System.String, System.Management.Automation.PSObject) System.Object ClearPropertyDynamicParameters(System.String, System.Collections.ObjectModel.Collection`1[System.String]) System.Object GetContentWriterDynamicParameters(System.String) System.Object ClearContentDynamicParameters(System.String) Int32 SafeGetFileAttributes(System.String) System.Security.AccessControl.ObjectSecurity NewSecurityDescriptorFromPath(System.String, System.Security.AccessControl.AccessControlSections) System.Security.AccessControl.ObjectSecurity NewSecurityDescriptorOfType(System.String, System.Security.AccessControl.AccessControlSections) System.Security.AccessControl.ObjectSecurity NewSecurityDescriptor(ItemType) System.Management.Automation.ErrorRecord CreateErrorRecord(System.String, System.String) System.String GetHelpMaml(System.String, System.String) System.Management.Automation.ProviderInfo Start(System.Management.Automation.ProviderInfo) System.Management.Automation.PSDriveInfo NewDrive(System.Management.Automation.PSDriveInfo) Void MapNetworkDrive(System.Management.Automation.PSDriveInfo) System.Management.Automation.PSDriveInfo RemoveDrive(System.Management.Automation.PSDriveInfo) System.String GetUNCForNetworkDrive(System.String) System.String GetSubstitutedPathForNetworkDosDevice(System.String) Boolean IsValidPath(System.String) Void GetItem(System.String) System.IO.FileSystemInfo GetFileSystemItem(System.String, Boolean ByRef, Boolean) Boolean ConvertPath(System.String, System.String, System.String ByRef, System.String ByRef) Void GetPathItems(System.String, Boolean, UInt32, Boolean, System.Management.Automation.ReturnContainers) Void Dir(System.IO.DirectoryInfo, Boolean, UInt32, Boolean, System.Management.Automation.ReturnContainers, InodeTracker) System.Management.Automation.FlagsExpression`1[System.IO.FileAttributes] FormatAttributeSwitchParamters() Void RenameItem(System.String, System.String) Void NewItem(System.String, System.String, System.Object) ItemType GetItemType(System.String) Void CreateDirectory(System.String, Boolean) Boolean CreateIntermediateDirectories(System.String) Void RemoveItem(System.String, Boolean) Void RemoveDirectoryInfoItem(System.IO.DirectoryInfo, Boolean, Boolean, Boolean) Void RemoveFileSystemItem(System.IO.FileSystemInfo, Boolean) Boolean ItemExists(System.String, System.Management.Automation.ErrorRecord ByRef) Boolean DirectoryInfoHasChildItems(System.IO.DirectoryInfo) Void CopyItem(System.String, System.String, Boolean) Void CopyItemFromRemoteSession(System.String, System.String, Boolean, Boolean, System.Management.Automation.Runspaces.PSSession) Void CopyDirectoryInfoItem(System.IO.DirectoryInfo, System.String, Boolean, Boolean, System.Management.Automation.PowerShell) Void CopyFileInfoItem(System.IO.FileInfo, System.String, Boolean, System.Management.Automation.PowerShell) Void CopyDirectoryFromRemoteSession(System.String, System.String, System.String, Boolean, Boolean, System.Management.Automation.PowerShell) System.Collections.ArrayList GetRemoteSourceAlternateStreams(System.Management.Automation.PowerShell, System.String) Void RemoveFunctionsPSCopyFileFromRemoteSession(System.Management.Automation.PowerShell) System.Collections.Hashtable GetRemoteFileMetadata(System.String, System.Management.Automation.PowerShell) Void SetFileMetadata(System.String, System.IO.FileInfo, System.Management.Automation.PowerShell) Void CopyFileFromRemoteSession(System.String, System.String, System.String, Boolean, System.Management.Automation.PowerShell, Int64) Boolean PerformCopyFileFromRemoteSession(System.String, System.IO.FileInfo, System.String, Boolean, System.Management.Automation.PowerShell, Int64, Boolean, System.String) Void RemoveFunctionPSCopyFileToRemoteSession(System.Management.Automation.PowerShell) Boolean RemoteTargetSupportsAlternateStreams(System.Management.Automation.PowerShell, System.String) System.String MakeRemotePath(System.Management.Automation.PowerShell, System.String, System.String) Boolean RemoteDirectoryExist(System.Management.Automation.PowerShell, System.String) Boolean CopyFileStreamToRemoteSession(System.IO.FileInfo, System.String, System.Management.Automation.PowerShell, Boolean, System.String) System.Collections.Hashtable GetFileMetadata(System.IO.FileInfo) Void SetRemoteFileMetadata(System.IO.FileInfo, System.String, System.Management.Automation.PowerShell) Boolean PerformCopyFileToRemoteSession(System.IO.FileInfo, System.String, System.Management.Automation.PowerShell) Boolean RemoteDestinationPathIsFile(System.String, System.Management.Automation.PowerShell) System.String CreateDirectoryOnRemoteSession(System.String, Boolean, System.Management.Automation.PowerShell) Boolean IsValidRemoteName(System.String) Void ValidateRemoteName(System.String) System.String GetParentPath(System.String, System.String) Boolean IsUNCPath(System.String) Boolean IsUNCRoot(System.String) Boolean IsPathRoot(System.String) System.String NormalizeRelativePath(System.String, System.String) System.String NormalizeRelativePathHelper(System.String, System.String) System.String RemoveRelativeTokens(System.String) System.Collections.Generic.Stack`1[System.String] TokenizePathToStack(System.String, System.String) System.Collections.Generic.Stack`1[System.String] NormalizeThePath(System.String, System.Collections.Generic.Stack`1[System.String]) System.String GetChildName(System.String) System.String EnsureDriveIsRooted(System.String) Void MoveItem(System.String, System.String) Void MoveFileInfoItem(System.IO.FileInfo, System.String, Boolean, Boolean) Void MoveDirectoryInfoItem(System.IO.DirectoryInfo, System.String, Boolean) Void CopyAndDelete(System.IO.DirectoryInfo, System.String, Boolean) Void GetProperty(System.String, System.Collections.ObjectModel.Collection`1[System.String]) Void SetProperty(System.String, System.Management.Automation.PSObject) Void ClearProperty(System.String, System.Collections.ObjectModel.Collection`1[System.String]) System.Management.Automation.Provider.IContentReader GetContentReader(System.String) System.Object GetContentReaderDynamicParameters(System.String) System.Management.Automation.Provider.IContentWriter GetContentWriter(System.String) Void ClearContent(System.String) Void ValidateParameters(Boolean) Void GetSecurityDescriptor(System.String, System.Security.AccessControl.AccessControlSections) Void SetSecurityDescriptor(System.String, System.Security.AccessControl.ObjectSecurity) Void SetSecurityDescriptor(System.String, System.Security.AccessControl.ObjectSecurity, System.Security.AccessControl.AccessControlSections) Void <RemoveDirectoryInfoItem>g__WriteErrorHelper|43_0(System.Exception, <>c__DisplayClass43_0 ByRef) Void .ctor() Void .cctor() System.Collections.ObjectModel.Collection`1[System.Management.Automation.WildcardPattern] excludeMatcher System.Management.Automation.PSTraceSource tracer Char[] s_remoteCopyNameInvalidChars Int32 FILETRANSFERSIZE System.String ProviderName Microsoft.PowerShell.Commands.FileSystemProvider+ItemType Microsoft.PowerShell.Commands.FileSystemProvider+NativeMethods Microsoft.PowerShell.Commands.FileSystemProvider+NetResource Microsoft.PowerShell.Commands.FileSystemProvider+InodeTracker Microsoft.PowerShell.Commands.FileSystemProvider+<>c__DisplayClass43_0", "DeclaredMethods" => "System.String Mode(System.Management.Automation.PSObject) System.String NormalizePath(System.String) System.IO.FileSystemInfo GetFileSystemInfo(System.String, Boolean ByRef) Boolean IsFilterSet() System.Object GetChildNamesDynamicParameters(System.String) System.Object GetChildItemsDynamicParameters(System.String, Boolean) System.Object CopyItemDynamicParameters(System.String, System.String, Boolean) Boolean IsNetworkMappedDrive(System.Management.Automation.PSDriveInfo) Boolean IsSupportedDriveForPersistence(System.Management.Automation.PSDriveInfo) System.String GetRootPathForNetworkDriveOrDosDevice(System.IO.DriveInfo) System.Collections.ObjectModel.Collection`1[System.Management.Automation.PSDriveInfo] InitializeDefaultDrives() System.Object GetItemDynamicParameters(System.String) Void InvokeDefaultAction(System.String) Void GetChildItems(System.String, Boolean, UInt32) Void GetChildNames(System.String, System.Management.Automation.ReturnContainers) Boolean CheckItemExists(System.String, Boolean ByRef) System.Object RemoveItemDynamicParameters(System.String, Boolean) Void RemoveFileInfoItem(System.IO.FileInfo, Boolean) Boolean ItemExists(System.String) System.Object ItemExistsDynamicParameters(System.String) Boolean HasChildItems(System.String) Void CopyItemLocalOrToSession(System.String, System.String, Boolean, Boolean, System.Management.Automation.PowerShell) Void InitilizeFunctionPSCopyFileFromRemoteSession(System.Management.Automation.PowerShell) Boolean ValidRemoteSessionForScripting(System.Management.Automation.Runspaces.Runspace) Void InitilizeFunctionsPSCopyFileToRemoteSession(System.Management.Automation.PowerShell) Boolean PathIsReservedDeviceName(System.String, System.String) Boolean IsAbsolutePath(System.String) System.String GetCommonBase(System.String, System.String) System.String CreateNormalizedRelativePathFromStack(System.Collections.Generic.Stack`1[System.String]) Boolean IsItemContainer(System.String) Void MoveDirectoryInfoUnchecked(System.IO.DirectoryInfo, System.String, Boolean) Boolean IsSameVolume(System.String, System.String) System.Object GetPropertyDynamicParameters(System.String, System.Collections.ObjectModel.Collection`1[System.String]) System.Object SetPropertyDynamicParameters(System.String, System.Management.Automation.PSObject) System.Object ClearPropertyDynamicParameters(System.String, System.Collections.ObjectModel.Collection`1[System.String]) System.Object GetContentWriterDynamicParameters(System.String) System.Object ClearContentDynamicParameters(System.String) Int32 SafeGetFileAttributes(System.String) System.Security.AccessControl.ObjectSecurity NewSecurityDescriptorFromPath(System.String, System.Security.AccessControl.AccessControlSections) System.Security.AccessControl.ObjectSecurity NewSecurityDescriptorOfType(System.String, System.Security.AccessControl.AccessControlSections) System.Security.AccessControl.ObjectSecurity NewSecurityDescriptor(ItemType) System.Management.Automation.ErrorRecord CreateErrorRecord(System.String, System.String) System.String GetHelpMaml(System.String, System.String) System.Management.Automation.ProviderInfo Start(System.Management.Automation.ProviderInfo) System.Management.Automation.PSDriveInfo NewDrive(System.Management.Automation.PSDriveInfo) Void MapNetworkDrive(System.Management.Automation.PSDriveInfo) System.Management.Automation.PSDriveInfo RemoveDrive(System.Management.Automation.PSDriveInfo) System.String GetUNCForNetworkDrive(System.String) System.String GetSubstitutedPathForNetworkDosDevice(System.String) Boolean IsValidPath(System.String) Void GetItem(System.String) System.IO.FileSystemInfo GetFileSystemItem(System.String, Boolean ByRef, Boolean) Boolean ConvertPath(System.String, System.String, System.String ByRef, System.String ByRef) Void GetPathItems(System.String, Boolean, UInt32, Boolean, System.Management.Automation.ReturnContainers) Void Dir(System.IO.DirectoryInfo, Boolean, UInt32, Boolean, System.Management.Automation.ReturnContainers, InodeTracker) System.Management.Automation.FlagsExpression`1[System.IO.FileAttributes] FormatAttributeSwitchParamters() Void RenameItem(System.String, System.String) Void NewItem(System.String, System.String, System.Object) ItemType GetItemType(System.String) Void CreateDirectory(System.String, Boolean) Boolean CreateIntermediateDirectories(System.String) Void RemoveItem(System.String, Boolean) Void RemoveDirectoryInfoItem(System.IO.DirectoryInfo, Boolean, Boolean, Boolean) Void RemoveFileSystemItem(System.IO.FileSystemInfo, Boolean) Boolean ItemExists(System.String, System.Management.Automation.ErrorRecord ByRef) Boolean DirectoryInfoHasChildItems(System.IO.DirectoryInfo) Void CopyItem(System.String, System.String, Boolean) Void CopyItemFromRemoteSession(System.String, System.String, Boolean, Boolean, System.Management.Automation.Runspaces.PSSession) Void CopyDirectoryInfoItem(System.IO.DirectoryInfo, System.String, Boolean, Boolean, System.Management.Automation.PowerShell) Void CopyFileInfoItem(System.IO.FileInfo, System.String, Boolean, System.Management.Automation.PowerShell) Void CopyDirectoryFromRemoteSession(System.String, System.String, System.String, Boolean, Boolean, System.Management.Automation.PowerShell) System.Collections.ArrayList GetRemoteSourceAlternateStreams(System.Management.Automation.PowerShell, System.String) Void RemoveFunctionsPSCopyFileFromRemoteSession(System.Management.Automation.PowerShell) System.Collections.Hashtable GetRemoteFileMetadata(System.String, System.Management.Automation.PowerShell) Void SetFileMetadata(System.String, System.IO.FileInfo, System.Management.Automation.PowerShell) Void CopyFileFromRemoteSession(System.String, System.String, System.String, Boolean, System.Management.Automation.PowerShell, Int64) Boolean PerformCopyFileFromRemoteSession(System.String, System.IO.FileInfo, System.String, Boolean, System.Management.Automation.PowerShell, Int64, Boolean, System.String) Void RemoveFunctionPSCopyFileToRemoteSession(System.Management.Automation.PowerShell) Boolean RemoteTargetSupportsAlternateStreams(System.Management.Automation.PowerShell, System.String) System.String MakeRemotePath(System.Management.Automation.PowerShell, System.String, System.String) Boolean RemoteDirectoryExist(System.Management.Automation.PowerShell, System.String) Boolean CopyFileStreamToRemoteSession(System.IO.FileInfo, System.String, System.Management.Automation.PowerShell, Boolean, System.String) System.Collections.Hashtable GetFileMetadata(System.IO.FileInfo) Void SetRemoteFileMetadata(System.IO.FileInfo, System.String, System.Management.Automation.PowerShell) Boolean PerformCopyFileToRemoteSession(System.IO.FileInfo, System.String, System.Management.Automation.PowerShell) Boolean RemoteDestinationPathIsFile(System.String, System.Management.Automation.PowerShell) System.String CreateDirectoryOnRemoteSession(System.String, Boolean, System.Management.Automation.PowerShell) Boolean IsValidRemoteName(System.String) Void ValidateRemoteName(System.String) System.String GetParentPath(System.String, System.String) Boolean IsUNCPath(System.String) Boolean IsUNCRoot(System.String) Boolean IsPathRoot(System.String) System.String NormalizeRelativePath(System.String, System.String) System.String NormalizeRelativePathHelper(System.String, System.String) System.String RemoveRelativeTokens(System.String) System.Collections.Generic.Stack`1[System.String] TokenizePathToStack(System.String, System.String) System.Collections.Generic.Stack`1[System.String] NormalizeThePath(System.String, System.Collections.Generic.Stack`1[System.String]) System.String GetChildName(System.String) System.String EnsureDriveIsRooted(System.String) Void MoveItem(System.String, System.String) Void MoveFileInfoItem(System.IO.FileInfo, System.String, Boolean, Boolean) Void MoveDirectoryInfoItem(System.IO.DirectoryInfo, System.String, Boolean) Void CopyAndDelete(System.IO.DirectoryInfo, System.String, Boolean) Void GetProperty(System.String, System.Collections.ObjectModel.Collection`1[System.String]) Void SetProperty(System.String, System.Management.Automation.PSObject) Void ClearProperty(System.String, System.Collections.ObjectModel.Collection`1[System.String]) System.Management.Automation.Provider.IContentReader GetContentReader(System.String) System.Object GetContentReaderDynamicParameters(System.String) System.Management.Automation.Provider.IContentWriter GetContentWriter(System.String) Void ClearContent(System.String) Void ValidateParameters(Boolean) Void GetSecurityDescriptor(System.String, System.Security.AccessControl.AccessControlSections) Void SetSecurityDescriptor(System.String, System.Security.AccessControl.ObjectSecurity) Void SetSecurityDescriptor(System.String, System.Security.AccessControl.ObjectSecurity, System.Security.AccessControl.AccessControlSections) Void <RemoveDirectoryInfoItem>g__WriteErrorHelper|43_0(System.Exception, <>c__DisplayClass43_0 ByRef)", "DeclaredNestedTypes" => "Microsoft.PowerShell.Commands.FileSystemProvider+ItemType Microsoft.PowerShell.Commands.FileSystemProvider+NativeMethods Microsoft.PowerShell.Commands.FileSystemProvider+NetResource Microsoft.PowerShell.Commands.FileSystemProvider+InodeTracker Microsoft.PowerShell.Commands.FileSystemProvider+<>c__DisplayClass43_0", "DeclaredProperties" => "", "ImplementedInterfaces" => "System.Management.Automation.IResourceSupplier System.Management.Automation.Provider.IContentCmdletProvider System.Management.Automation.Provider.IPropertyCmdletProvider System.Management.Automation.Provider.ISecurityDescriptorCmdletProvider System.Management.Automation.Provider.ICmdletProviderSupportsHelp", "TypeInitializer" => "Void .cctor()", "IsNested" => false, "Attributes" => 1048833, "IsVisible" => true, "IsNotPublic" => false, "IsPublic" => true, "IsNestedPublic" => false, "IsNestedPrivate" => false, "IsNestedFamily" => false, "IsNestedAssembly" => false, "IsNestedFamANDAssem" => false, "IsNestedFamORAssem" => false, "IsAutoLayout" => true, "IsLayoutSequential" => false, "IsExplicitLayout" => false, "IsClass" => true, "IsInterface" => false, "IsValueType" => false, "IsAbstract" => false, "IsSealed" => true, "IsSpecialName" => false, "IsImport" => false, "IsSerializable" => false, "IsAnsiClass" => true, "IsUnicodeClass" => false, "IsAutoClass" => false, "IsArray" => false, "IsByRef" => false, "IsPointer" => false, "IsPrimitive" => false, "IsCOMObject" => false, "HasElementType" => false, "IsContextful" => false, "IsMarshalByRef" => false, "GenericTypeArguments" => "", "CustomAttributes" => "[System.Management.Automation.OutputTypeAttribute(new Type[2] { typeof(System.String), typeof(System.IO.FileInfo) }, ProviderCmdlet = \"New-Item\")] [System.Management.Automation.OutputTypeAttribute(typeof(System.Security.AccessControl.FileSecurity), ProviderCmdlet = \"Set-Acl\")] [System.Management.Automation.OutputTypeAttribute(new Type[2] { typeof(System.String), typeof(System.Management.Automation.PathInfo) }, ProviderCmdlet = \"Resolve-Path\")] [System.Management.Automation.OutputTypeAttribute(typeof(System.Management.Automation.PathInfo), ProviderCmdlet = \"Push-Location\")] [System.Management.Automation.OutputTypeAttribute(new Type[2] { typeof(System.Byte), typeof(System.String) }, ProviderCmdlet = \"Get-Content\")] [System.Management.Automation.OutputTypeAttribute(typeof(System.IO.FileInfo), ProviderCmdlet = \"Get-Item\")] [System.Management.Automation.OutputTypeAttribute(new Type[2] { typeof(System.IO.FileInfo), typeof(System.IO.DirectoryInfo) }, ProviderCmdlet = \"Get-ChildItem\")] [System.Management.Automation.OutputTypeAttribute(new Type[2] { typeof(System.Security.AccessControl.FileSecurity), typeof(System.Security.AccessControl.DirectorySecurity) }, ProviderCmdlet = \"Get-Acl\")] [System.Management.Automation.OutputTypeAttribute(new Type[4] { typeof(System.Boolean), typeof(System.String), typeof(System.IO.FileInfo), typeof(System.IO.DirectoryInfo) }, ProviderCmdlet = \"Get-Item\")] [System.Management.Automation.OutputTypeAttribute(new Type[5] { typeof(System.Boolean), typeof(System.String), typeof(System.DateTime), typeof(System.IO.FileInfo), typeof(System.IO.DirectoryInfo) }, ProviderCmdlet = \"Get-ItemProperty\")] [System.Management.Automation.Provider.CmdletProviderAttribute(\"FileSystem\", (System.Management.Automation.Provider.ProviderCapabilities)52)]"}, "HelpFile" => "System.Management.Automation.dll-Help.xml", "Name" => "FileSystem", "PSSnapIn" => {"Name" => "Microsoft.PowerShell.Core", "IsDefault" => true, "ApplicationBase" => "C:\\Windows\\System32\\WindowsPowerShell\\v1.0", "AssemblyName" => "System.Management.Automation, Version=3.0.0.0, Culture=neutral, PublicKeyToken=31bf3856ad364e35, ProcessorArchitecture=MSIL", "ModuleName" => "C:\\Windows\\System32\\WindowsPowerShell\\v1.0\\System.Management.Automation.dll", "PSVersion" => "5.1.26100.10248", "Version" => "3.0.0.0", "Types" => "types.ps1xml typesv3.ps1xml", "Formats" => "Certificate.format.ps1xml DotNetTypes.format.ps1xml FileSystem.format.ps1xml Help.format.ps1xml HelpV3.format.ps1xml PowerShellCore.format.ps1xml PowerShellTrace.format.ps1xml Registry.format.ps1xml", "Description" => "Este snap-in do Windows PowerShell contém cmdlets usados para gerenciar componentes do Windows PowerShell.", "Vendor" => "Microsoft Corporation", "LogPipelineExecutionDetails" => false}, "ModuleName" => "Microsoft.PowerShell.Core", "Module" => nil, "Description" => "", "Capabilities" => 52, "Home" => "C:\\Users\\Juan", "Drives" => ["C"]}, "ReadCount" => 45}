import '../models/flip7_models.dart';
import 'flip7_host_server.dart';

Flip7HostServer createFlip7HostServer() => _StubFlip7HostServer();

class _StubFlip7HostServer implements Flip7HostServer {
  @override
  bool get isRunning => false;

  @override
  Flip7State? get authoritativeState => null;

  @override
  Future<StartedFlip7HostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    int port = Flip7HostServer.defaultPort,
  }) async {
    throw UnsupportedError(
        'Servidor Wi-Fi embarcado suportado em Android, iOS e Desktop.');
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {}

  @override
  Future<void> stop() async {}
}
