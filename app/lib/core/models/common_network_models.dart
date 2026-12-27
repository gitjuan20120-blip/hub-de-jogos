enum NetworkConnectionType {
  wifi,
  lan,
  online,
  localDemo,
}

extension NetworkConnectionTypeX on NetworkConnectionType {
  String get label {
    switch (this) {
      case NetworkConnectionType.wifi:
        return 'Wi-Fi (Primário)';
      case NetworkConnectionType.lan:
        return 'LAN';
      case NetworkConnectionType.online:
        return 'Online (Internet)';
      case NetworkConnectionType.localDemo:
        return 'Modo Local';
    }
  }
}

class DiscoveredRoom {
  final String gameId;
  final String roomCode;
  final String roomName;
  final String hostName;
  final String hostIp;
  final int port;
  final int currentPlayers;
  final int maxPlayers;
  final NetworkConnectionType connectionType;
  final bool started;
  final int lastSeenMs;

  const DiscoveredRoom({
    required this.gameId,
    required this.roomCode,
    required this.roomName,
    required this.hostName,
    required this.hostIp,
    required this.port,
    required this.currentPlayers,
    required this.maxPlayers,
    required this.connectionType,
    required this.started,
    required this.lastSeenMs,
  });

  Map<String, dynamic> toJson() => {
        'gameId': gameId,
        'roomCode': roomCode,
        'roomName': roomName,
        'hostName': hostName,
        'hostIp': hostIp,
        'port': port,
        'currentPlayers': currentPlayers,
        'maxPlayers': maxPlayers,
        'connectionType': connectionType.name,
        'started': started,
      };

  factory DiscoveredRoom.fromJson(Map<String, dynamic> json, {int? nowMs}) =>
      DiscoveredRoom(
        gameId: json['gameId'] as String? ?? 'detetive_forense',
        roomCode: json['roomCode'] as String? ?? '----',
        roomName: json['roomName'] as String? ?? 'Sala Wi-Fi',
        hostName: json['hostName'] as String? ?? 'Anfitrião',
        hostIp: json['hostIp'] as String? ?? '127.0.0.1',
        port: (json['port'] as num?)?.toInt() ?? 4545,
        currentPlayers: (json['currentPlayers'] as num?)?.toInt() ?? 1,
        maxPlayers: (json['maxPlayers'] as num?)?.toInt() ?? 6,
        connectionType: NetworkConnectionType.values.firstWhere(
          (e) => e.name == json['connectionType'],
          orElse: () => NetworkConnectionType.wifi,
        ),
        started: json['started'] as bool? ?? false,
        lastSeenMs: nowMs ?? DateTime.now().millisecondsSinceEpoch,
      );
}

class SpeakingParticipant {
  final String playerId;
  final String name;
  final bool isSelf;
  final double level;

  const SpeakingParticipant({
    required this.playerId,
    required this.name,
    required this.isSelf,
    required this.level,
  });
}
