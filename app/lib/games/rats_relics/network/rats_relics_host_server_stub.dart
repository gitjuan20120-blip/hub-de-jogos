import '../models/rats_relics_models.dart';
import 'rats_relics_host_server.dart';

RatsRelicsHostServer createRatsRelicsHostServer() =>
    _StubRatsRelicsHostServer();

class _StubRatsRelicsHostServer implements RatsRelicsHostServer {
  @override
  bool get isRunning => false;

  @override
  RatsRelicsState? get authoritativeState => null;

  @override
  Future<StartedRatsRelicsHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    int port = RatsRelicsHostServer.defaultPort,
  }) async {
    throw UnsupportedError(
      'Servidor Wi-Fi embarcado indisponível no navegador. Use o modo Online ou Bots locais.',
    );
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {}

  @override
  Future<void> stop() async {}
}
