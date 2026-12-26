import '../models/coup_models.dart';
import 'coup_host_server_stub.dart'
    if (dart.library.io) 'coup_host_server_io.dart' as impl;

class StartedCoupHostInfo {
  final String roomCode;
  final String hostIp;
  final int port;
  final NetworkConnectionType connectionType;

  const StartedCoupHostInfo({
    required this.roomCode,
    required this.hostIp,
    required this.port,
    required this.connectionType,
  });
}

abstract class CoupHostServer {
  static const int defaultPort = 4547;

  bool get isRunning;
  CoupState? get authoritativeState;

  Future<StartedCoupHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    required CoupDeckMode deckMode,
    int port = defaultPort,
  });

  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload);

  Future<void> stop();

  factory CoupHostServer() => impl.createCoupHostServer();
}
