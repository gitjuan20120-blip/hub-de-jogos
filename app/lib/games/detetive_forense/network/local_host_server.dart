import '../models/game_models.dart';
import 'local_host_server_stub.dart'
    if (dart.library.io) 'local_host_server_io.dart' as impl;

class StartedHostInfo {
  final String roomCode;
  final String hostIp;
  final int port;
  final NetworkConnectionType connectionType;

  const StartedHostInfo({
    required this.roomCode,
    required this.hostIp,
    required this.port,
    required this.connectionType,
  });
}

abstract class LocalHostServer {
  static const int defaultPort = 4545;

  bool get isRunning;
  GameState? get authoritativeState;

  Future<StartedHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    required NetworkConnectionType preferredConnection,
    int port = defaultPort,
  });

  /// Permite que o próprio anfitrião despache ações diretamente ou via WebSocket.
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload);

  Future<void> stop();

  factory LocalHostServer() => impl.createLocalHostServer();
}
