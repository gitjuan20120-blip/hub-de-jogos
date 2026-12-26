import '../models/scout_models.dart';
import 'scout_host_server_stub.dart'
    if (dart.library.io) 'scout_host_server_io.dart' as impl;

class StartedScoutHostInfo {
  final String roomCode;
  final String hostIp;
  final int port;
  final NetworkConnectionType connectionType;

  const StartedScoutHostInfo({
    required this.roomCode,
    required this.hostIp,
    required this.port,
    required this.connectionType,
  });
}

abstract class ScoutHostServer {
  static const int defaultPort = 4551;

  bool get isRunning;
  ScoutState? get authoritativeState;

  Future<StartedScoutHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    int port = defaultPort,
  });

  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload);

  Future<void> stop();

  factory ScoutHostServer() => impl.createScoutHostServer();
}
