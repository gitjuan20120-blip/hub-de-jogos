import '../models/scout_models.dart';
import 'scout_host_server.dart';

ScoutHostServer createScoutHostServer() => _StubScoutHostServer();

class _StubScoutHostServer implements ScoutHostServer {
  @override
  bool get isRunning => false;

  @override
  ScoutState? get authoritativeState => null;

  @override
  Future<StartedScoutHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    int port = ScoutHostServer.defaultPort,
  }) async {
    throw UnsupportedError('Servidor embarcado requer Android, iOS ou Desktop.');
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {}

  @override
  Future<void> stop() async {}
}
