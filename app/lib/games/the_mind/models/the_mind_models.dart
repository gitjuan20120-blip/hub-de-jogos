import '../../../core/models/common_network_models.dart';

export '../../../core/models/common_network_models.dart';

enum TheMindPhase {
  lobby,
  syncCheck,
  realtimePlay,
  shurikenVote,
  levelClear,
  victory,
  defeat,
}

class TheMindDiscardedEntry {
  final int cardNumber;
  final String playerId;
  final String playerName;
  final String reason; // 'mistake' ou 'shuriken'

  const TheMindDiscardedEntry({
    required this.cardNumber,
    required this.playerId,
    required this.playerName,
    required this.reason,
  });

  Map<String, dynamic> toJson() => {
        'cardNumber': cardNumber,
        'playerId': playerId,
        'playerName': playerName,
        'reason': reason,
      };

  factory TheMindDiscardedEntry.fromJson(Map<String, dynamic> json) =>
      TheMindDiscardedEntry(
        cardNumber: (json['cardNumber'] as num).toInt(),
        playerId: json['playerId'] as String? ?? '',
        playerName: json['playerName'] as String? ?? 'Jogador',
        reason: json['reason'] as String? ?? 'mistake',
      );
}

class TheMindPlayedCard {
  final int cardNumber;
  final String playerId;
  final String playerName;

  const TheMindPlayedCard({
    required this.cardNumber,
    required this.playerId,
    required this.playerName,
  });

  Map<String, dynamic> toJson() => {
        'cardNumber': cardNumber,
        'playerId': playerId,
        'playerName': playerName,
      };

  factory TheMindPlayedCard.fromJson(Map<String, dynamic> json) =>
      TheMindPlayedCard(
        cardNumber: (json['cardNumber'] as num).toInt(),
        playerId: json['playerId'] as String? ?? '',
        playerName: json['playerName'] as String? ?? 'Jogador',
      );
}

class TheMindPlayer {
  final String id;
  final String name;
  final bool isHost;
  final bool isBot;
  final bool isConnected;
  final bool isMuted;
  final List<int> hand; // Sempre ordenada em ordem crescente!
  final int handCount;
  final bool isReady;
  final bool? shurikenVote;

  const TheMindPlayer({
    required this.id,
    required this.name,
    this.isHost = false,
    this.isBot = false,
    this.isConnected = true,
    this.isMuted = false,
    this.hand = const [],
    this.handCount = 0,
    this.isReady = false,
    this.shurikenVote,
  });

  int get visibleHandCount => hand.isNotEmpty ? hand.length : handCount;

  TheMindPlayer copyWith({
    String? name,
    bool? isHost,
    bool? isBot,
    bool? isConnected,
    bool? isMuted,
    List<int>? hand,
    int? handCount,
    bool? isReady,
    bool? shurikenVote,
    bool clearShurikenVote = false,
  }) {
    final nextHand = hand ?? this.hand;
    return TheMindPlayer(
      id: id,
      name: name ?? this.name,
      isHost: isHost ?? this.isHost,
      isBot: isBot ?? this.isBot,
      isConnected: isConnected ?? this.isConnected,
      isMuted: isMuted ?? this.isMuted,
      hand: nextHand,
      handCount: handCount ?? (hand != null ? nextHand.length : this.handCount),
      isReady: isReady ?? this.isReady,
      shurikenVote:
          clearShurikenVote ? null : (shurikenVote ?? this.shurikenVote),
    );
  }

  TheMindPlayer maskedForOthers() => TheMindPlayer(
        id: id,
        name: name,
        isHost: isHost,
        isBot: isBot,
        isConnected: isConnected,
        isMuted: isMuted,
        hand: const [],
        handCount: visibleHandCount,
        isReady: isReady,
        shurikenVote: shurikenVote,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isHost': isHost,
        'isBot': isBot,
        'isConnected': isConnected,
        'isMuted': isMuted,
        'hand': hand,
        'handCount': visibleHandCount,
        'isReady': isReady,
        'shurikenVote': shurikenVote,
      };

  factory TheMindPlayer.fromJson(Map<String, dynamic> json) {
    final parsedHand = ((json['hand'] as List<dynamic>?) ?? const [])
        .map((e) => (e as num).toInt())
        .toList();
    return TheMindPlayer(
      id: json['id'] as String,
      name: json['name'] as String,
      isHost: json['isHost'] as bool? ?? false,
      isBot: json['isBot'] as bool? ?? false,
      isConnected: json['isConnected'] as bool? ?? true,
      isMuted: json['isMuted'] as bool? ?? false,
      hand: parsedHand,
      handCount: (json['handCount'] as num?)?.toInt() ?? parsedHand.length,
      isReady: json['isReady'] as bool? ?? false,
      shurikenVote: json['shurikenVote'] as bool?,
    );
  }
}

class TheMindState {
  static const int maxLivesCap = 5;
  static const int maxShurikensCap = 3;

  final String roomCode;
  final String roomName;
  final String hostIp;
  final int hostPort;
  final NetworkConnectionType connectionType;
  final int targetPlayerCount;

  final TheMindPhase phase;
  final int currentLevel;
  final int maxLevel;
  final int lives;
  final int shurikens;

  final List<TheMindPlayedCard> tablePile;
  final List<TheMindDiscardedEntry> discardPile;
  final List<TheMindPlayer> players;

  final String? shurikenRequesterId;
  final String? lastMistakeAlert;
  final String? lastRewardMessage;
  final String? lastAnnouncement;
  final List<String> logs;

  final int dealAnimSeq;
  final int playAnimSeq;
  final int lastRealtimeEventMs;

  const TheMindState({
    required this.roomCode,
    required this.roomName,
    required this.hostIp,
    required this.hostPort,
    required this.connectionType,
    required this.targetPlayerCount,
    required this.phase,
    required this.currentLevel,
    required this.maxLevel,
    required this.lives,
    required this.shurikens,
    required this.tablePile,
    required this.discardPile,
    required this.players,
    this.shurikenRequesterId,
    this.lastMistakeAlert,
    this.lastRewardMessage,
    this.lastAnnouncement,
    required this.logs,
    this.dealAnimSeq = 0,
    this.playAnimSeq = 0,
    this.lastRealtimeEventMs = 0,
  });

  int get topTableCard => tablePile.isEmpty ? 0 : tablePile.last.cardNumber;
  int get totalRemainingCards =>
      players.fold<int>(0, (sum, p) => sum + p.visibleHandCount);

  TheMindPlayer? playerById(String? id) {
    if (id == null) return null;
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  TheMindState copyWith({
    int? targetPlayerCount,
    TheMindPhase? phase,
    int? currentLevel,
    int? maxLevel,
    int? lives,
    int? shurikens,
    List<TheMindPlayedCard>? tablePile,
    List<TheMindDiscardedEntry>? discardPile,
    List<TheMindPlayer>? players,
    String? shurikenRequesterId,
    bool clearShurikenRequester = false,
    String? lastMistakeAlert,
    bool clearMistakeAlert = false,
    String? lastRewardMessage,
    bool clearRewardMessage = false,
    String? lastAnnouncement,
    List<String>? logs,
    int? dealAnimSeq,
    int? playAnimSeq,
    int? lastRealtimeEventMs,
  }) =>
      TheMindState(
        roomCode: roomCode,
        roomName: roomName,
        hostIp: hostIp,
        hostPort: hostPort,
        connectionType: connectionType,
        targetPlayerCount: targetPlayerCount ?? this.targetPlayerCount,
        phase: phase ?? this.phase,
        currentLevel: currentLevel ?? this.currentLevel,
        maxLevel: maxLevel ?? this.maxLevel,
        lives: lives ?? this.lives,
        shurikens: shurikens ?? this.shurikens,
        tablePile: tablePile ?? this.tablePile,
        discardPile: discardPile ?? this.discardPile,
        players: players ?? this.players,
        shurikenRequesterId: clearShurikenRequester
            ? null
            : (shurikenRequesterId ?? this.shurikenRequesterId),
        lastMistakeAlert: clearMistakeAlert
            ? null
            : (lastMistakeAlert ?? this.lastMistakeAlert),
        lastRewardMessage: clearRewardMessage
            ? null
            : (lastRewardMessage ?? this.lastRewardMessage),
        lastAnnouncement: lastAnnouncement ?? this.lastAnnouncement,
        logs: logs ?? this.logs,
        dealAnimSeq: dealAnimSeq ?? this.dealAnimSeq,
        playAnimSeq: playAnimSeq ?? this.playAnimSeq,
        lastRealtimeEventMs: lastRealtimeEventMs ?? this.lastRealtimeEventMs,
      );

  /// Filtra o estado para um jogador específico: oculta completamente os números na mão dos aliados!
  TheMindState forViewer(String viewerId) {
    return TheMindState(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: targetPlayerCount,
      phase: phase,
      currentLevel: currentLevel,
      maxLevel: maxLevel,
      lives: lives,
      shurikens: shurikens,
      tablePile: tablePile,
      discardPile: discardPile,
      players: players
          .map((p) => p.id == viewerId ? p : p.maskedForOthers())
          .toList(),
      shurikenRequesterId: shurikenRequesterId,
      lastMistakeAlert: lastMistakeAlert,
      lastRewardMessage: lastRewardMessage,
      lastAnnouncement: lastAnnouncement,
      logs: logs,
      dealAnimSeq: dealAnimSeq,
      playAnimSeq: playAnimSeq,
      lastRealtimeEventMs: lastRealtimeEventMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'roomCode': roomCode,
        'roomName': roomName,
        'hostIp': hostIp,
        'hostPort': hostPort,
        'connectionType': connectionType.name,
        'targetPlayerCount': targetPlayerCount,
        'phase': phase.name,
        'currentLevel': currentLevel,
        'maxLevel': maxLevel,
        'lives': lives,
        'shurikens': shurikens,
        'tablePile': tablePile.map((e) => e.toJson()).toList(),
        'discardPile': discardPile.map((e) => e.toJson()).toList(),
        'players': players.map((p) => p.toJson()).toList(),
        'shurikenRequesterId': shurikenRequesterId,
        'lastMistakeAlert': lastMistakeAlert,
        'lastRewardMessage': lastRewardMessage,
        'lastAnnouncement': lastAnnouncement,
        'logs': logs,
        'dealAnimSeq': dealAnimSeq,
        'playAnimSeq': playAnimSeq,
        'lastRealtimeEventMs': lastRealtimeEventMs,
      };

  factory TheMindState.fromJson(Map<String, dynamic> json) {
    final connName = json['connectionType'] as String? ?? 'wifi';
    final phaseName = json['phase'] as String? ?? 'lobby';
    return TheMindState(
      roomCode: json['roomCode'] as String? ?? '----',
      roomName: json['roomName'] as String? ?? 'Sala The Mind',
      hostIp: json['hostIp'] as String? ?? '127.0.0.1',
      hostPort: (json['hostPort'] as num?)?.toInt() ?? 4552,
      connectionType: NetworkConnectionType.values.firstWhere(
        (e) => e.name == connName,
        orElse: () => NetworkConnectionType.wifi,
      ),
      targetPlayerCount: (json['targetPlayerCount'] as num?)?.toInt() ?? 4,
      phase: TheMindPhase.values.firstWhere(
        (e) => e.name == phaseName,
        orElse: () => TheMindPhase.lobby,
      ),
      currentLevel: (json['currentLevel'] as num?)?.toInt() ?? 0,
      maxLevel: (json['maxLevel'] as num?)?.toInt() ?? 8,
      lives: (json['lives'] as num?)?.toInt() ?? 4,
      shurikens: (json['shurikens'] as num?)?.toInt() ?? 1,
      tablePile: ((json['tablePile'] as List<dynamic>?) ?? const [])
          .map((e) => TheMindPlayedCard.fromJson(e as Map<String, dynamic>))
          .toList(),
      discardPile: ((json['discardPile'] as List<dynamic>?) ?? const [])
          .map((e) => TheMindDiscardedEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      players: ((json['players'] as List<dynamic>?) ?? const [])
          .map((e) => TheMindPlayer.fromJson(e as Map<String, dynamic>))
          .toList(),
      shurikenRequesterId: json['shurikenRequesterId'] as String?,
      lastMistakeAlert: json['lastMistakeAlert'] as String?,
      lastRewardMessage: json['lastRewardMessage'] as String?,
      lastAnnouncement: json['lastAnnouncement'] as String?,
      logs: ((json['logs'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      dealAnimSeq: (json['dealAnimSeq'] as num?)?.toInt() ?? 0,
      playAnimSeq: (json['playAnimSeq'] as num?)?.toInt() ?? 0,
      lastRealtimeEventMs: (json['lastRealtimeEventMs'] as num?)?.toInt() ?? 0,
    );
  }
}
