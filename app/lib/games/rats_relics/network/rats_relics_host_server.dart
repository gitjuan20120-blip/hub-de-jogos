import '../models/rats_relics_models.dart';
import 'rats_relics_host_server_stub.dart'
    if (dart.library.io) 'rats_relics_host_server_io.dart' as impl;

class StartedRatsRelicsHostInfo {
  final String roomCode;
  final String hostIp;
  final int port;
  final NetworkConnectionType connectionType;

  const StartedRatsRelicsHostInfo({
    required this.roomCode,
    required this.hostIp,
    required this.port,
    required this.connectionType,
  });
}

abstract class RatsRelicsHostServer {
  /// Porta dedicada do jogo Rats & Relics (isolada de todos os demais jogos do Hub).
  static const int defaultPort = 4553;

  bool get isRunning;
  RatsRelicsState? get authoritativeState;

  factory RatsRelicsHostServer() => impl.createRatsRelicsHostServer();

  Future<StartedRatsRelicsHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    int port = defaultPort,
  });

  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload);

  Future<void> stop();
}
