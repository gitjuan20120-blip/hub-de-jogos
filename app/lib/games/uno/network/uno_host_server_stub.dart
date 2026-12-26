import '../models/uno_models.dart';
import 'uno_host_server.dart';

UnoHostServer createUnoHostServer() => _StubUnoHostServer();

class _StubUnoHostServer implements UnoHostServer {
  @override
  bool get isRunning => false;

  @override
  UnoState? get authoritativeState => null;

  @override
  Future<StartedUnoHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    required bool allowStacking,
    int port = UnoHostServer.defaultPort,
  }) async {
    throw UnsupportedError('Servidor embarcado requer Android/iOS/Desktop.');
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {}

  @override
  Future<void> stop() async {}
}
