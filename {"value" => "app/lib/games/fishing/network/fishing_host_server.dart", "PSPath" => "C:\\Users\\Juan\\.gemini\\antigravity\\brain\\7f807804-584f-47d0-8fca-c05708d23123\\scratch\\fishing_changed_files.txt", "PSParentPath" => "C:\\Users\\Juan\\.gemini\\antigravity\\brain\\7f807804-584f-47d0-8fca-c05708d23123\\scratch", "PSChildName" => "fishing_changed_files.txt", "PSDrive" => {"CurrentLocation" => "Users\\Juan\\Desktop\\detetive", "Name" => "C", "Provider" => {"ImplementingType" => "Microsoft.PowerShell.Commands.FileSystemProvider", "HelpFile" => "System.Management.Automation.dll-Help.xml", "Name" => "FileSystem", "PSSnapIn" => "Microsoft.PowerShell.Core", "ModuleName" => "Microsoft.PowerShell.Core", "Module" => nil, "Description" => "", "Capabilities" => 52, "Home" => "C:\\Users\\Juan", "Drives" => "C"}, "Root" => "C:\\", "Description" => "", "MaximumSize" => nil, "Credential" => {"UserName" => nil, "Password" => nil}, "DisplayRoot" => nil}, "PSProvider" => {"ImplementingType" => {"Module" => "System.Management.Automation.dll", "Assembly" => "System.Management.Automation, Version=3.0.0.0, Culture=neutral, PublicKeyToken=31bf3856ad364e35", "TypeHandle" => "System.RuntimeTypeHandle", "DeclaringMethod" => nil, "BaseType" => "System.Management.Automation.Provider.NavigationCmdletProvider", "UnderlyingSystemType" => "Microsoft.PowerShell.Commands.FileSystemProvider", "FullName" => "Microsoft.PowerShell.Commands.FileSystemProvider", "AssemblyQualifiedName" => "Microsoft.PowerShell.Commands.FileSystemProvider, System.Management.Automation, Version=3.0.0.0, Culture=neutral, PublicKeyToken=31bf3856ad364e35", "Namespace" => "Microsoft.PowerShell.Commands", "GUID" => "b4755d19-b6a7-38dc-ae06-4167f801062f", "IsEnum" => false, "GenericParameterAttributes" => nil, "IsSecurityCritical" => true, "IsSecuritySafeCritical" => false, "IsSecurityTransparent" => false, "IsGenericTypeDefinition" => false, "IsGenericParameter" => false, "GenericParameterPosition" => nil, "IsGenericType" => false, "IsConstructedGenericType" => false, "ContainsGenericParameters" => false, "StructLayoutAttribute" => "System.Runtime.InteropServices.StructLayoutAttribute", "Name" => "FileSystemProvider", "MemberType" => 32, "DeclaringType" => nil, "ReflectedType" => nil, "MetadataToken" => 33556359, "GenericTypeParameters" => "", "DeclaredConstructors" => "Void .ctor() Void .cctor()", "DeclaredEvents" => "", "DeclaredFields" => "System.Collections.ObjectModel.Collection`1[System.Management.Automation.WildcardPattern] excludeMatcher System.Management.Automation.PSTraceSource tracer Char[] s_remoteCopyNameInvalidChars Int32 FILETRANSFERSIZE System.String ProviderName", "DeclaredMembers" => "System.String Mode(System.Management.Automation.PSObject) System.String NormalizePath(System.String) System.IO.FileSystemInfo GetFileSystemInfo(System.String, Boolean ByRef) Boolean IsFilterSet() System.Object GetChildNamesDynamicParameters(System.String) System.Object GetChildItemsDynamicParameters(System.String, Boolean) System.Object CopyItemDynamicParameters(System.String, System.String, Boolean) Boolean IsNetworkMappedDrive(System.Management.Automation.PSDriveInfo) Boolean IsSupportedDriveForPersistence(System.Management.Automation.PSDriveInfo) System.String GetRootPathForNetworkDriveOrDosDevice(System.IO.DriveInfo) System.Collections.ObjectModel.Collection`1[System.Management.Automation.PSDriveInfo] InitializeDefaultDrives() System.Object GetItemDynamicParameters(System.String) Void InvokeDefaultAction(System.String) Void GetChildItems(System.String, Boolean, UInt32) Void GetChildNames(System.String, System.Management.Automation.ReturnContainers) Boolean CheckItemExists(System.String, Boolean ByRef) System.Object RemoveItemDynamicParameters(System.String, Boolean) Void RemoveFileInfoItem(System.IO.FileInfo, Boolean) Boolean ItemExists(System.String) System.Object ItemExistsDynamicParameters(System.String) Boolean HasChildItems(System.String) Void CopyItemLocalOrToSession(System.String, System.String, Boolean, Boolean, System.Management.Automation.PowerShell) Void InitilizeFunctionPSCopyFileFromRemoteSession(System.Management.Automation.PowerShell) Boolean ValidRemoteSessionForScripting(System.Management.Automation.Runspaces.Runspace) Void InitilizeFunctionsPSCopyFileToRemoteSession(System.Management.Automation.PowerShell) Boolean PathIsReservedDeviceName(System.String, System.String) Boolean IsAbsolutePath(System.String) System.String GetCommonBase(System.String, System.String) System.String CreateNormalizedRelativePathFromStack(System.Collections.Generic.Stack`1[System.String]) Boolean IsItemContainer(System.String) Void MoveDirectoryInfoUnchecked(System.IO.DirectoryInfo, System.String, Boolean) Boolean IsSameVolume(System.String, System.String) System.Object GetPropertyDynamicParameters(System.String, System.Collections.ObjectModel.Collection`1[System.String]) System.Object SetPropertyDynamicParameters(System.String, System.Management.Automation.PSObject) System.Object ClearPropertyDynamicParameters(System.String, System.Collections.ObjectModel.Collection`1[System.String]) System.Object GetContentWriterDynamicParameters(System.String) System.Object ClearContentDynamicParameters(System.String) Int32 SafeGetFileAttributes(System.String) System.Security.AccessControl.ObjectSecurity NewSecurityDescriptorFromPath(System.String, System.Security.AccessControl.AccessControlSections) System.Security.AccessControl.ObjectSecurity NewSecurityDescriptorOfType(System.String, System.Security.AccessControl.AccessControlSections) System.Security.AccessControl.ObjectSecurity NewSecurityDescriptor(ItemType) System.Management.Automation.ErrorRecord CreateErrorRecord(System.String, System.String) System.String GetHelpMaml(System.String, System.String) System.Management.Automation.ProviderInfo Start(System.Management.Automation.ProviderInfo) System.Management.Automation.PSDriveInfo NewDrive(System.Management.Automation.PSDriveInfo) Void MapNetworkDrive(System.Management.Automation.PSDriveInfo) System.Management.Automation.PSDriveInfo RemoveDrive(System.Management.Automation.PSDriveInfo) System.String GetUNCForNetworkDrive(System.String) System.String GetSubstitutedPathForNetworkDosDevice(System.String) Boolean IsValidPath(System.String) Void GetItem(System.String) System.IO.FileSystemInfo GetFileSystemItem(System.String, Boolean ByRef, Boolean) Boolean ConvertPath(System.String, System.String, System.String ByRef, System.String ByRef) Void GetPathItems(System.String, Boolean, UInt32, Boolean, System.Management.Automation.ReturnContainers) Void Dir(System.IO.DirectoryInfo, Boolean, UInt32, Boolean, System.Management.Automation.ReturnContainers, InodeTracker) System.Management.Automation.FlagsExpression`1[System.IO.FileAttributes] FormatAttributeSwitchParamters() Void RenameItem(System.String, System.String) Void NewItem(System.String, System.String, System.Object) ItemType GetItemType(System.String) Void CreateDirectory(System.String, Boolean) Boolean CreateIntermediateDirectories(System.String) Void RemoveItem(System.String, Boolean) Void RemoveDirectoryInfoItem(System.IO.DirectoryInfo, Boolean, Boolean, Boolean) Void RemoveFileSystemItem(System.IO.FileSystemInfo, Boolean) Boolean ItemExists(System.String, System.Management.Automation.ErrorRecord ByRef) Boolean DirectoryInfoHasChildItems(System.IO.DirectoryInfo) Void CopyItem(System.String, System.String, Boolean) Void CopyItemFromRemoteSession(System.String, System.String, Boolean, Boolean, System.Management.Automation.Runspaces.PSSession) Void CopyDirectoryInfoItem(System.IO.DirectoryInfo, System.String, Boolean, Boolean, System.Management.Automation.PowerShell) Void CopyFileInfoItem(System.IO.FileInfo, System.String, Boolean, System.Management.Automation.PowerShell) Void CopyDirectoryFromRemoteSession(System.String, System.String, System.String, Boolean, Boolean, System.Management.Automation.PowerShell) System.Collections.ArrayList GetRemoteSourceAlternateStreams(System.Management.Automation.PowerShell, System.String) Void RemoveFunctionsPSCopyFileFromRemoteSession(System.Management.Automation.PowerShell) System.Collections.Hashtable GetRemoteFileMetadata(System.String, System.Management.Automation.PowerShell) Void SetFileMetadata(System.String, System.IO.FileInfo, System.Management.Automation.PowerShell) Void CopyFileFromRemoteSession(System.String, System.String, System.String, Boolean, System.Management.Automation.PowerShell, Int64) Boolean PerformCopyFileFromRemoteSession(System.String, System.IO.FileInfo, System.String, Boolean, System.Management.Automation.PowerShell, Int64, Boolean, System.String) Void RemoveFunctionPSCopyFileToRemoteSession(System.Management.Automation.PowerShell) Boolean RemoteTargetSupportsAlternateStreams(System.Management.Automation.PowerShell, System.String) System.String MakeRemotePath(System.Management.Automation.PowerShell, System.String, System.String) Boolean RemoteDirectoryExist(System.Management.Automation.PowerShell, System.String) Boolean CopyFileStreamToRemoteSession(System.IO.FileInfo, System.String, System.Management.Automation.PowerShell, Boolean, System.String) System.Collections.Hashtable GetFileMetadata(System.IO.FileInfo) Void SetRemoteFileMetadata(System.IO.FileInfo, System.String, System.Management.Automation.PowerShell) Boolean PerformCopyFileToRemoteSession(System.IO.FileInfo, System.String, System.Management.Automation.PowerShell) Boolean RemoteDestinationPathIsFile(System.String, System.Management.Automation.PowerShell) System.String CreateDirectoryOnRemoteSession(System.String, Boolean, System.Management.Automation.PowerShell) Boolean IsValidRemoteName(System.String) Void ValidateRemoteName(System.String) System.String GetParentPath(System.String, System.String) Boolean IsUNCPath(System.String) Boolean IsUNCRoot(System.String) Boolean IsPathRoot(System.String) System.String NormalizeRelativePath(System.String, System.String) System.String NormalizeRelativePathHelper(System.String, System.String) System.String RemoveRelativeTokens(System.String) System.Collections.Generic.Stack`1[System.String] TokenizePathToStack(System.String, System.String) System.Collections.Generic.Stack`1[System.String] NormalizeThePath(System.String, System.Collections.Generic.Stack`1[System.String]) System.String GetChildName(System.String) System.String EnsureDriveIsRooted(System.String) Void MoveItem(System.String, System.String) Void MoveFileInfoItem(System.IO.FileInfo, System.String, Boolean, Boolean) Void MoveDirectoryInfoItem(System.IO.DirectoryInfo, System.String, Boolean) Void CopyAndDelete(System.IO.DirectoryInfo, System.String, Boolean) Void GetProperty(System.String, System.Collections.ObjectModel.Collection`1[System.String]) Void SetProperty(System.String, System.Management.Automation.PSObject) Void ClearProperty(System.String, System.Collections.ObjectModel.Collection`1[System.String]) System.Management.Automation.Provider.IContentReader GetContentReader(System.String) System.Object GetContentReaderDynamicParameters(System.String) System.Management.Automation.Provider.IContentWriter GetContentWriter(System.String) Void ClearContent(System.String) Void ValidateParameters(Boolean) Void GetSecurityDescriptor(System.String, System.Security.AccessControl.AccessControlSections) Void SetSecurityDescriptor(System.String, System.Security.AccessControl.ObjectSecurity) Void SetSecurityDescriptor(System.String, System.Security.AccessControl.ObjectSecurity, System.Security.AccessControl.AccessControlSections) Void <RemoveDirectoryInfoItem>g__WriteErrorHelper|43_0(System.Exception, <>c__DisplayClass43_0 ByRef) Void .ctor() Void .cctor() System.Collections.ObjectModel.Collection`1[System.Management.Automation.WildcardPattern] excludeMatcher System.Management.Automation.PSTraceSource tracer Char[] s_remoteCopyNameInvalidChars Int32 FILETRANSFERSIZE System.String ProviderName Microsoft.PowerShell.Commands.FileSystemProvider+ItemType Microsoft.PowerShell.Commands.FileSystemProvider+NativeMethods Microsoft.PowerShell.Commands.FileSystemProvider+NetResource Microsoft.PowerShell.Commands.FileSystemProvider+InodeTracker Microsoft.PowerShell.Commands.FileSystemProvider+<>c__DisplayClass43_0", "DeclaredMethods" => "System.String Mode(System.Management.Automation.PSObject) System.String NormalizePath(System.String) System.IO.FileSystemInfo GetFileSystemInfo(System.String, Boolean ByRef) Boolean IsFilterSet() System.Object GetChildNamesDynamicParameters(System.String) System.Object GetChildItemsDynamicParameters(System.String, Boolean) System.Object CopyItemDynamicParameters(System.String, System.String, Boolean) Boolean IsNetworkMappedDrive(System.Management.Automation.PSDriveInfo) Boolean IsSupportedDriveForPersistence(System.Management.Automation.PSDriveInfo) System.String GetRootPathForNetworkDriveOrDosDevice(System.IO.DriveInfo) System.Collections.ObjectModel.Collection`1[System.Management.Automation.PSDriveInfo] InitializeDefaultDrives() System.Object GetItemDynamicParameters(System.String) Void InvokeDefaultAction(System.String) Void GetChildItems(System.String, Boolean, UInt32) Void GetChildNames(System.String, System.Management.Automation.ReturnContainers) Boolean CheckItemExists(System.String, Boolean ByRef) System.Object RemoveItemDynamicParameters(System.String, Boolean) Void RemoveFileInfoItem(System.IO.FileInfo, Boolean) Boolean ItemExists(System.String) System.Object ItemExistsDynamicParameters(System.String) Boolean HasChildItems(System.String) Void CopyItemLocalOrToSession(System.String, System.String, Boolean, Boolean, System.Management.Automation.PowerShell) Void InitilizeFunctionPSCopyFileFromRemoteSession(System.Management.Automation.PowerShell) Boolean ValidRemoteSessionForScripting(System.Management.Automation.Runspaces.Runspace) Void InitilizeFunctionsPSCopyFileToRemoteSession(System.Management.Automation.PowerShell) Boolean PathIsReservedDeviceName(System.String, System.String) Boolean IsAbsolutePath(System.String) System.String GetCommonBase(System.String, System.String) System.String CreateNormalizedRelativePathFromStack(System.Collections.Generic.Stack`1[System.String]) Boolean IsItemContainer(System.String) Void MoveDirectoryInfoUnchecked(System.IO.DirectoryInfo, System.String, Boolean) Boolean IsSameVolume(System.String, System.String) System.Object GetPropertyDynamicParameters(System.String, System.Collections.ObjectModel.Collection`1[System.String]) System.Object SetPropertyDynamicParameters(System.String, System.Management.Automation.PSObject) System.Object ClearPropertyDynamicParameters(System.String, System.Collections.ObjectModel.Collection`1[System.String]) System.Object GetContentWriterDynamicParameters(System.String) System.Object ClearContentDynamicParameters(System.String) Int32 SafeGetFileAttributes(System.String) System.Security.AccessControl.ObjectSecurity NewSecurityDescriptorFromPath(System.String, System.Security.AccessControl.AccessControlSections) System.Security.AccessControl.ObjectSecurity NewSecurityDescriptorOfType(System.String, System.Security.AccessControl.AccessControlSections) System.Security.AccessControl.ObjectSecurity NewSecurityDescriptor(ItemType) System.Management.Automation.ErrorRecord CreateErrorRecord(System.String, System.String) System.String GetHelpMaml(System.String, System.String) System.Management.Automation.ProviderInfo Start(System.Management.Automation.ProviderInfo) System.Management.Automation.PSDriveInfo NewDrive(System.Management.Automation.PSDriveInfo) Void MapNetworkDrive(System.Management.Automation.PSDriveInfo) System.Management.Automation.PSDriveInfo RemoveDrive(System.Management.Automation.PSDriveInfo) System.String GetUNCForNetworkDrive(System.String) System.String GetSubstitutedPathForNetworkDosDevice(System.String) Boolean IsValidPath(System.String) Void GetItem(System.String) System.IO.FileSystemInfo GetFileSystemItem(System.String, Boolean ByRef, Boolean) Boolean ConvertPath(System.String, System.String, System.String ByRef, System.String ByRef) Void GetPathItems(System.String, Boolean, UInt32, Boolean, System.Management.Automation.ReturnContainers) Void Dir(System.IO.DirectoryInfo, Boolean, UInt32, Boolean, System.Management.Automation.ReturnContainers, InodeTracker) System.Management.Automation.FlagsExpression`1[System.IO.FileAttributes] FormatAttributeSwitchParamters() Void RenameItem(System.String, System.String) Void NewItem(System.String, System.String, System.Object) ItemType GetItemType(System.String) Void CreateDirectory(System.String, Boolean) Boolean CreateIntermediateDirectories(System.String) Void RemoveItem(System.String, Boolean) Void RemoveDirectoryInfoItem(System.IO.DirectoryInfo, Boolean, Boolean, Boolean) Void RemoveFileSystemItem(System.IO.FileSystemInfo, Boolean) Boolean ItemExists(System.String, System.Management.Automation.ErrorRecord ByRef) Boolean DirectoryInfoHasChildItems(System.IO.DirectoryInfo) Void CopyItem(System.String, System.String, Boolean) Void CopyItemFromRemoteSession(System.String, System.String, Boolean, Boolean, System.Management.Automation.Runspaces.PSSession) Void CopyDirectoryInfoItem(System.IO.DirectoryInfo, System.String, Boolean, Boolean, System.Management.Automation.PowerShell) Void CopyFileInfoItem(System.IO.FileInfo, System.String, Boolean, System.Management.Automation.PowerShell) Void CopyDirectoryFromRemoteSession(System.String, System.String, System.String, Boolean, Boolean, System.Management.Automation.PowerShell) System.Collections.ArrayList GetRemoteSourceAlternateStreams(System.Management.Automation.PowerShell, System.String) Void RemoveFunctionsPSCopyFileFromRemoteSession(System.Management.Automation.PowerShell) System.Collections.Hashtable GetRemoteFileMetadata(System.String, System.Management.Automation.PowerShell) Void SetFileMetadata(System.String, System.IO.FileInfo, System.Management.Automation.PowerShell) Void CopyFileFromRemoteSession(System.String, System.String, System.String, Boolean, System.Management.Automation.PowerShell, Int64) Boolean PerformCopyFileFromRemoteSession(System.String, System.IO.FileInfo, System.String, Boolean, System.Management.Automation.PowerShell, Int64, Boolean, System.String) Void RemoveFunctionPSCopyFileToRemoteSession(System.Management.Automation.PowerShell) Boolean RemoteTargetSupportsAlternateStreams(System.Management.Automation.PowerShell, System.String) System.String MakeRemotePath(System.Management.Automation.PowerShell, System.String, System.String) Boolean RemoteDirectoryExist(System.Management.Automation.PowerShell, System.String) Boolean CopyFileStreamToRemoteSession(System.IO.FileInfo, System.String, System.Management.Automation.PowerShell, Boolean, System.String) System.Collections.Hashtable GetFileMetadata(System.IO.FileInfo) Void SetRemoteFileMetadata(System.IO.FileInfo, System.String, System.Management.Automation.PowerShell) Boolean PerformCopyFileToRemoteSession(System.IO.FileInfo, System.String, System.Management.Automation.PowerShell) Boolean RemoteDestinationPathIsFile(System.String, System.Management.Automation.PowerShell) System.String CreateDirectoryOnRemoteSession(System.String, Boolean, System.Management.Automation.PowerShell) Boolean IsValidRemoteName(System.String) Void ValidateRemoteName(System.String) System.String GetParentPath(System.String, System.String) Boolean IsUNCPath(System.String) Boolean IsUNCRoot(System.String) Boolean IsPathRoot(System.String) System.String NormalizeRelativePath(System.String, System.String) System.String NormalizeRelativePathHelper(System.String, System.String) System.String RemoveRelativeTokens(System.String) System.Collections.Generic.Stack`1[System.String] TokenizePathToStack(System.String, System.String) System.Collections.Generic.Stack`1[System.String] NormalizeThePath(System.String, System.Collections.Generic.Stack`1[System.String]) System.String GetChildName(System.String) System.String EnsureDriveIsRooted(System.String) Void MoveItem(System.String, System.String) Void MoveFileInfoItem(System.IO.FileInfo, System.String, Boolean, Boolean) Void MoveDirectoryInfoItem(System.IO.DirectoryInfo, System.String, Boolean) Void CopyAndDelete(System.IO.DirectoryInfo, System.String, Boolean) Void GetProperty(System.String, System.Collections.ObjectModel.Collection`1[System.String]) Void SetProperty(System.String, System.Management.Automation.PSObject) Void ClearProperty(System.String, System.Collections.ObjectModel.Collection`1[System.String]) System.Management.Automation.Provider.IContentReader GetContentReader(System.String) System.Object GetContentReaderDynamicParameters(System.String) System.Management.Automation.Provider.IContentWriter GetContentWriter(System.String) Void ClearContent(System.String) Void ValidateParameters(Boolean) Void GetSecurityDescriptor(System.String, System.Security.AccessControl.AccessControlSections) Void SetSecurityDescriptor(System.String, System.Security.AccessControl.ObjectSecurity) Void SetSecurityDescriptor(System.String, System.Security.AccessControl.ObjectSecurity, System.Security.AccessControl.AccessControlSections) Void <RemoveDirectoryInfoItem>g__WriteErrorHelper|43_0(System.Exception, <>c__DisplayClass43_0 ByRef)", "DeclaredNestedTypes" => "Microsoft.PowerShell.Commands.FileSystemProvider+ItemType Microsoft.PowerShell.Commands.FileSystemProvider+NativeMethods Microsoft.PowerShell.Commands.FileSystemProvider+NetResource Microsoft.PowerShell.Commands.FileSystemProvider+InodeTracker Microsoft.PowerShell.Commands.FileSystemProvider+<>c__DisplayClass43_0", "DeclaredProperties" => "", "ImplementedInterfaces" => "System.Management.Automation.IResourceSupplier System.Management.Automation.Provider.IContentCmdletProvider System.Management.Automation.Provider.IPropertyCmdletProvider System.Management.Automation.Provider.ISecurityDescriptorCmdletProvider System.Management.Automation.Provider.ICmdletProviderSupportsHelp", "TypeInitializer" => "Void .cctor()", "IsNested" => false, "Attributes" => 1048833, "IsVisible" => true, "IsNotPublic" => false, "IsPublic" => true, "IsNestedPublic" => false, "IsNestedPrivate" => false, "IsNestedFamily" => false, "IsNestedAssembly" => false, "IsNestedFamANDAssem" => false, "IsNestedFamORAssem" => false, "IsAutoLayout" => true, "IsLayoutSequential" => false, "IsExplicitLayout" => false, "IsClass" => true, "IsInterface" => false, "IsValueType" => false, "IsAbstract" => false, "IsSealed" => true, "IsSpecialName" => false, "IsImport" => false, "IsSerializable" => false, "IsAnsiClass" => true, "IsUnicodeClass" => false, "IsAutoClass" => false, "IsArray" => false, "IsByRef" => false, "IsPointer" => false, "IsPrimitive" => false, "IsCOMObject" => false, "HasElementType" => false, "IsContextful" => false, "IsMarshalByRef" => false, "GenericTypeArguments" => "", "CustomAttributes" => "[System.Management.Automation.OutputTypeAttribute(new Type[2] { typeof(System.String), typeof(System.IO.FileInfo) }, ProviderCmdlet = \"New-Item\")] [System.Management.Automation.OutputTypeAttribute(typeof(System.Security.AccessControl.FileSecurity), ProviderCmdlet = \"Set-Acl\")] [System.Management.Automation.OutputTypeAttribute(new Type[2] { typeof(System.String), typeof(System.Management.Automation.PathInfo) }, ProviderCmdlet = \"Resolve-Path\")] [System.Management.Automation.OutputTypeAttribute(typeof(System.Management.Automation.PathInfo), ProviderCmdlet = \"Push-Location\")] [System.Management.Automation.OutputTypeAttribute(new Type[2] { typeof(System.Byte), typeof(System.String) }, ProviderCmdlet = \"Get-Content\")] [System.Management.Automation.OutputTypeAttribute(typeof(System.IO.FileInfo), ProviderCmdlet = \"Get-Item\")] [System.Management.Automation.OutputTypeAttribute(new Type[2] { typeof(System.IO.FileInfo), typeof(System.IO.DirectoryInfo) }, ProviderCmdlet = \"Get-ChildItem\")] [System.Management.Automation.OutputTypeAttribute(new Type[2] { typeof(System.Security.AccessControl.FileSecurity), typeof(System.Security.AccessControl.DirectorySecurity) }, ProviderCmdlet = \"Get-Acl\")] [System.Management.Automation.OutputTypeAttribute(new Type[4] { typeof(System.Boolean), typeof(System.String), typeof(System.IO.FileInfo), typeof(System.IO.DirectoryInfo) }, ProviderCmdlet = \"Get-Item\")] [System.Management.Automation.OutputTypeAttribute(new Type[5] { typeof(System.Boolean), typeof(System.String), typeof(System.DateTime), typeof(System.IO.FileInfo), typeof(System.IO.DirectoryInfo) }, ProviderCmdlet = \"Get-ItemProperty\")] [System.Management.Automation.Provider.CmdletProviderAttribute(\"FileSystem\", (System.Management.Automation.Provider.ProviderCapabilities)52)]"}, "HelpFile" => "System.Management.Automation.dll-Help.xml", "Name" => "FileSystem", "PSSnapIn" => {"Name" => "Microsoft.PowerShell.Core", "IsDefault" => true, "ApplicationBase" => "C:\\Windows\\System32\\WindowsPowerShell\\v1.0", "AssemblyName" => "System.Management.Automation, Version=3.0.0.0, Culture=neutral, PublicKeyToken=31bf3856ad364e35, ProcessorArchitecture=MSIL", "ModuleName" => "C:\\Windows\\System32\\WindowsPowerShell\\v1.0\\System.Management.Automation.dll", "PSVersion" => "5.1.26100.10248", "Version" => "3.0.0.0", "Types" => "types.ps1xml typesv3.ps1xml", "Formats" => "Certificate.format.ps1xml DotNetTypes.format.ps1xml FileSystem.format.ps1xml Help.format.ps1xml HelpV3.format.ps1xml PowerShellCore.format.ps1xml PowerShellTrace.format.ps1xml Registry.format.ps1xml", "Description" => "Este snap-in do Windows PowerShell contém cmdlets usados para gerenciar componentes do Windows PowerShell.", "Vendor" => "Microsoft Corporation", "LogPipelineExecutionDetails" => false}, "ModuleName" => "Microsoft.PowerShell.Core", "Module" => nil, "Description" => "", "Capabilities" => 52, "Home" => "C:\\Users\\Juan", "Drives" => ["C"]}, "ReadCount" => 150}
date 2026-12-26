import '../models/fishing_models.dart';
import 'fishing_host_server_stub.dart'
    if (dart.library.io) 'fishing_host_server_io.dart';

class StartedFishingHostInfo {
  final String roomCode;
  final String hostIp;
  final int port;
  final NetworkConnectionType connectionType;

  const StartedFishingHostInfo({
    required this.roomCode,
    required this.hostIp,
    required this.port,
    required this.connectionType,
  });
}

abstract class FishingHostServer {
  static const int defaultPort = 4549;

  factory FishingHostServer() => createFishingHostServer();

  bool get isRunning;
  FishingState? get authoritativeState;

  Future<StartedFishingHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    int port = defaultPort,
  });

  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload);

  Future<void> stop();
}
