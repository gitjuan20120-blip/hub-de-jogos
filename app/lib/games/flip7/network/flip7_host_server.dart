import '../models/flip7_models.dart';
import 'flip7_host_server_stub.dart'
    if (dart.library.io) 'flip7_host_server_io.dart';

class StartedFlip7HostInfo {
  final String roomCode;
  final String hostIp;
  final int port;
  final NetworkConnectionType connectionType;

  const StartedFlip7HostInfo({
    required this.roomCode,
    required this.hostIp,
    required this.port,
    required this.connectionType,
  });
}

abstract class Flip7HostServer {
  static const int defaultPort = 4550;

  factory Flip7HostServer() => createFlip7HostServer();

  bool get isRunning;
  Flip7State? get authoritativeState;

  Future<StartedFlip7HostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    int port = defaultPort,
  });

  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload);

  Future<void> stop();
}
