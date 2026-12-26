import '../models/game_models.dart';
import 'local_host_server.dart';

LocalHostServer createLocalHostServer() => _StubLocalHostServer();

class _StubLocalHostServer implements LocalHostServer {
  @override
  bool get isRunning => false;

  @override
  GameState? get authoritativeState => null;

  @override
  Future<StartedHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    required NetworkConnectionType preferredConnection,
    int port = LocalHostServer.defaultPort,
  }) async {
    throw UnsupportedError(
        'Servidor embarcado requer plataforma nativa (Android/iOS/Desktop).');
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {}

  @override
  Future<void> stop() async {}
}
