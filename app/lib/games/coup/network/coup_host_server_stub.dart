import '../models/coup_models.dart';
import 'coup_host_server.dart';

CoupHostServer createCoupHostServer() => _StubCoupHostServer();

class _StubCoupHostServer implements CoupHostServer {
  @override
  bool get isRunning => false;

  @override
  CoupState? get authoritativeState => null;

  @override
  Future<StartedCoupHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    required CoupDeckMode deckMode,
    int port = CoupHostServer.defaultPort,
  }) async {
    throw UnsupportedError('Servidor embarcado requer Android/iOS/Desktop.');
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {}

  @override
  Future<void> stop() async {}
}
