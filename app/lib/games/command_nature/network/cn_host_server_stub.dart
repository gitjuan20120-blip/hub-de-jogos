import '../models/cn_models.dart';
import 'cn_host_server.dart';

CnHostServer createCnHostServer() => _StubCnHostServer();

class _StubCnHostServer implements CnHostServer {
  @override
  bool get isRunning => false;

  @override
  CnState? get authoritativeState => null;

  @override
  Future<StartedCnHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required bool isFourPlayer,
    CnFaction hostFaction = CnFaction.droplet,
    int port = CnHostServer.defaultPort,
  }) async {
    throw UnsupportedError('Sala Wi-Fi suportada em Android e iOS.');
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {}

  @override
  Future<void> stop() async {}
}
