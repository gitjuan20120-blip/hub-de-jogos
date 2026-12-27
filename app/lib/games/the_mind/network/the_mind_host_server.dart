import '../models/the_mind_models.dart';
import 'the_mind_host_server_stub.dart'
    if (dart.library.io) 'the_mind_host_server_io.dart' as impl;

class StartedTheMindHostInfo {
  final String roomCode;
  final String hostIp;
  final int port;
  final NetworkConnectionType connectionType;

  const StartedTheMindHostInfo({
    required this.roomCode,
    required this.hostIp,
    required this.port,
    required this.connectionType,
  });
}

abstract class TheMindHostServer {
  static const int defaultPort = 4552;

  bool get isRunning;
  TheMindState? get authoritativeState;

  Future<StartedTheMindHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    int port = defaultPort,
  });

  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload);

  Future<void> stop();

  factory TheMindHostServer() => impl.createTheMindHostServer();
}
