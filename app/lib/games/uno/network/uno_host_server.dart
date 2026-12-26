import '../models/uno_models.dart';
import 'uno_host_server_stub.dart'
    if (dart.library.io) 'uno_host_server_io.dart' as impl;

class StartedUnoHostInfo {
  final String roomCode;
  final String hostIp;
  final int port;
  final NetworkConnectionType connectionType;

  const StartedUnoHostInfo({
    required this.roomCode,
    required this.hostIp,
    required this.port,
    required this.connectionType,
  });
}

abstract class UnoHostServer {
  static const int defaultPort = 4548;

  bool get isRunning;
  UnoState? get authoritativeState;

  Future<StartedUnoHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    required bool allowStacking,
    int port = defaultPort,
  });

  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload);

  Future<void> stop();

  factory UnoHostServer() => impl.createUnoHostServer();
}
