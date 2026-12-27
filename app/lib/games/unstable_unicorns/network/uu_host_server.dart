import '../models/uu_models.dart';
import 'uu_host_server_stub.dart'
    if (dart.library.io) 'uu_host_server_io.dart';

class StartedUuHostInfo {
  final String roomCode;
  final String hostIp;
  final int port;
  final NetworkConnectionType connectionType;

  const StartedUuHostInfo({
    required this.roomCode,
    required this.hostIp,
    required this.port,
    required this.connectionType,
  });
}

abstract class UuHostServer {
  static const int defaultPort = 4553;

  factory UuHostServer() => createUuHostServer();

  bool get isRunning;
  UuState? get authoritativeState;

  Future<StartedUuHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    bool twoPlayerOfficialVariant = false,
    int port = defaultPort,
  });

  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload);

  Future<void> stop();
}
