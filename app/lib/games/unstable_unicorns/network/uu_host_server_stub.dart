import '../models/uu_models.dart';
import 'uu_host_server.dart';

UuHostServer createUuHostServer() => _StubUuHostServer();

class _StubUuHostServer implements UuHostServer {
  @override
  bool get isRunning => false;

  @override
  UuState? get authoritativeState => null;

  @override
  Future<StartedUuHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    bool twoPlayerOfficialVariant = false,
    int port = UuHostServer.defaultPort,
  }) async {
    throw UnsupportedError('Sala Wi-Fi suportada em Android e iOS.');
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {}

  @override
  Future<void> stop() async {}
}
