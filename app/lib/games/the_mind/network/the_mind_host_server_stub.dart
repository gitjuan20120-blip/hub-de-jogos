import '../models/the_mind_models.dart';
import 'the_mind_host_server.dart';

TheMindHostServer createTheMindHostServer() => _StubTheMindHostServer();

class _StubTheMindHostServer implements TheMindHostServer {
  @override
  bool get isRunning => false;

  @override
  TheMindState? get authoritativeState => null;

  @override
  Future<StartedTheMindHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    int port = TheMindHostServer.defaultPort,
  }) async {
    throw UnsupportedError('Servidor embarcado requer Android, iOS ou Desktop.');
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {}

  @override
  Future<void> stop() async {}
}
