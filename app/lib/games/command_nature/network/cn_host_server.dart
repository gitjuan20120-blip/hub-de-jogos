import '../models/cn_models.dart';
import 'cn_host_server_stub.dart'
    if (dart.library.io) 'cn_host_server_io.dart';

class StartedCnHostInfo {
  final String roomCode;
  final String hostIp;
  final int port;
  final NetworkConnectionType connectionType;

  const StartedCnHostInfo({
    required this.roomCode,
    required this.hostIp,
    required this.port,
    required this.connectionType,
  });
}

abstract class CnHostServer {
  static const int defaultPort = 4554;

  factory CnHostServer() => createCnHostServer();

  bool get isRunning;
  CnState? get authoritativeState;

  Future<StartedCnHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required bool isFourPlayer,
    CnFaction hostFaction = CnFaction.droplet,
    int port = defaultPort,
  });

  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload);

  Future<void> stop();
}
