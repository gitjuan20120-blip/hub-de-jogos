import '../../../core/models/common_network_models.dart';

export '../../../core/models/common_network_models.dart';

enum ScoutPhase {
  lobby,
  chooseInitialOrientation,
  playerTurn,
  scoutAndShowPendingShow,
  roundEnd,
  gameOver,
}

enum ScoutSetType {
  single,
  run,
  same,
}

enum ScoutEndSide {
  left,
  right,
}

/// Carta oficial de dupla face do SCOUT.
/// No arquivo PNG original (`<nome>_<top>_<bottom>.png`):
/// - `topValue` está em pé no canto superior esquerdo (`isFlipped == false`).
/// - `bottomValue` está invertido na base; quando `isFlipped == true`, giramos 180°.
class ScoutCard {
  final String id;
  final String characterName;
  final int topValue;
  final int bottomValue;
  final String assetPath;
  final bool isFlipped;

  const ScoutCard({
    required this.id,
    required this.characterName,
    required this.topValue,
    required this.bottomValue,
    required this.assetPath,
    this.isFlipped = false,
  });

  int get activeValue => isFlipped ? bottomValue : topValue;
  int get inactiveValue => isFlipped ? topValue : bottomValue;

  bool hasValue(int v) => topValue == v || bottomValue == v;

  bool isPair(int a, int b) =>
      (topValue == a && bottomValue == b) ||
      (topValue == b && bottomValue == a);

  ScoutCard copyWith({bool? isFlipped}) => ScoutCard(
        id: id,
        characterName: characterName,
        topValue: topValue,
        bottomValue: bottomValue,
        assetPath: assetPath,
        isFlipped: isFlipped ?? this.isFlipped,
      );

  ScoutCard flipped() => copyWith(isFlipped: !isFlipped);

  Map<String, dynamic> toJson() => {
        'id': id,
        'characterName': characterName,
        'topValue': topValue,
        'bottomValue': bottomValue,
        'assetPath': assetPath,
        'isFlipped': isFlipped,
      };

  factory ScoutCard.fromJson(Map<String, dynamic> json) => ScoutCard(
        id: json['id'] as String,
        characterName: json['characterName'] as String,
        topValue: (json['topValue'] as num).toInt(),
        bottomValue: (json['bottomValue'] as num).toInt(),
        assetPath: json['assetPath'] as String,
        isFlipped: json['isFlipped'] as bool? ?? false,
      );
}

class ScoutSetEvaluation {
  final bool isValid;
  final ScoutSetType? type;
  final List<int> values;
  final int minValue;
  final int maxValue;
  final String? error;

  const ScoutSetEvaluation({
    required this.isValid,
    this.type,
    this.values = const [],
    this.minValue = 0,
    this.maxValue = 0,
    this.error,
  });

  int get length => values.length;

  String get summaryPtBr {
    if (!isValid || type == null) return error ?? 'Conjunto inválido';
    final joined = values.join('-');
    switch (type!) {
      case ScoutSetType.single:
        return 'Carta Única ($joined)';
      case ScoutSetType.same:
        return '${values.length} Iguais ($joined)';
      case ScoutSetType.run:
        return 'Sequência de ${values.length} ($joined)';
    }
  }
}

class ScoutPlayer {
  final String id;
  final String name;
  final bool isHost;
  final bool isBot;
  final bool isConnected;
  final bool isMuted;
  final int totalScore;
  final List<ScoutCard> hand;
  final int handCount;
  final int capturedCount;
  final int scoutTokens;
  final bool hasScoutAndShowToken;
  final bool orientationConfirmed;
  final bool hasFlippedInitialHand;

  const ScoutPlayer({
    required this.id,
    required this.name,
    this.isHost = false,
    this.isBot = false,
    this.isConnected = true,
    this.isMuted = false,
    this.totalScore = 0,
    this.hand = const [],
    this.handCount = 0,
    this.capturedCount = 0,
    this.scoutTokens = 0,
    this.hasScoutAndShowToken = true,
    this.orientationConfirmed = false,
    this.hasFlippedInitialHand = false,
  });

  int get visibleHandCount => hand.isNotEmpty ? hand.length : handCount;

  ScoutPlayer copyWith({
    String? name,
    bool? isHost,
    bool? isBot,
    bool? isConnected,
    bool? isMuted,
    int? totalScore,
    List<ScoutCard>? hand,
    int? handCount,
    int? capturedCount,
    int? scoutTokens,
    bool? hasScoutAndShowToken,
    bool? orientationConfirmed,
    bool? hasFlippedInitialHand,
  }) {
    final nextHand = hand ?? this.hand;
    return ScoutPlayer(
      id: id,
      name: name ?? this.name,
      isHost: isHost ?? this.isHost,
      isBot: isBot ?? this.isBot,
      isConnected: isConnected ?? this.isConnected,
      isMuted: isMuted ?? this.isMuted,
      totalScore: totalScore ?? this.totalScore,
      hand: nextHand,
      handCount: handCount ?? (hand != null ? nextHand.length : this.handCount),
      capturedCount: capturedCount ?? this.capturedCount,
      scoutTokens: scoutTokens ?? this.scoutTokens,
      hasScoutAndShowToken: hasScoutAndShowToken ?? this.hasScoutAndShowToken,
      orientationConfirmed: orientationConfirmed ?? this.orientationConfirmed,
      hasFlippedInitialHand:
          hasFlippedInitialHand ?? this.hasFlippedInitialHand,
    );
  }

  ScoutPlayer maskedForOthers() => ScoutPlayer(
        id: id,
        name: name,
        isHost: isHost,
        isBot: isBot,
        isConnected: isConnected,
        isMuted: isMuted,
        totalScore: totalScore,
        hand: const [],
        handCount: visibleHandCount,
        capturedCount: capturedCount,
        scoutTokens: scoutTokens,
        hasScoutAndShowToken: hasScoutAndShowToken,
        orientationConfirmed: orientationConfirmed,
        hasFlippedInitialHand: hasFlippedInitialHand,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isHost': isHost,
        'isBot': isBot,
        'isConnected': isConnected,
        'isMuted': isMuted,
        'totalScore': totalScore,
        'hand': hand.map((c) => c.toJson()).toList(),
        'handCount': visibleHandCount,
        'capturedCount': capturedCount,
        'scoutTokens': scoutTokens,
        'hasScoutAndShowToken': hasScoutAndShowToken,
        'orientationConfirmed': orientationConfirmed,
        'hasFlippedInitialHand': hasFlippedInitialHand,
      };

  factory ScoutPlayer.fromJson(Map<String, dynamic> json) {
    final parsedHand = ((json['hand'] as List<dynamic>?) ?? const [])
        .map((e) => ScoutCard.fromJson(e as Map<String, dynamic>))
        .toList();
    return ScoutPlayer(
      id: json['id'] as String,
      name: json['name'] as String,
      isHost: json['isHost'] as bool? ?? false,
      isBot: json['isBot'] as bool? ?? false,
      isConnected: json['isConnected'] as bool? ?? true,
      isMuted: json['isMuted'] as bool? ?? false,
      totalScore: (json['totalScore'] as num?)?.toInt() ?? 0,
      hand: parsedHand,
      handCount: (json['handCount'] as num?)?.toInt() ?? parsedHand.length,
      capturedCount: (json['capturedCount'] as num?)?.toInt() ?? 0,
      scoutTokens: (json['scoutTokens'] as num?)?.toInt() ?? 0,
      hasScoutAndShowToken: json['hasScoutAndShowToken'] as bool? ?? true,
      orientationConfirmed: json['orientationConfirmed'] as bool? ?? false,
      hasFlippedInitialHand: json['hasFlippedInitialHand'] as bool? ?? false,
    );
  }
}

class ScoutRoundBreakdown {
  final String playerId;
  final String playerName;
  final int capturedPoints;
  final int scoutTokenPoints;
  final int handCardsLeft;
  final bool protectedFromHandPenalty;
  final int roundDelta;
  final int totalAfterRound;

  const ScoutRoundBreakdown({
    required this.playerId,
    required this.playerName,
    required this.capturedPoints,
    required this.scoutTokenPoints,
    required this.handCardsLeft,
    required this.protectedFromHandPenalty,
    required this.roundDelta,
    required this.totalAfterRound,
  });

  int get handPenalty => protectedFromHandPenalty ? 0 : handCardsLeft;

  Map<String, dynamic> toJson() => {
        'playerId': playerId,
        'playerName': playerName,
        'capturedPoints': capturedPoints,
        'scoutTokenPoints': scoutTokenPoints,
        'handCardsLeft': handCardsLeft,
        'protectedFromHandPenalty': protectedFromHandPenalty,
        'roundDelta': roundDelta,
        'totalAfterRound': totalAfterRound,
      };

  factory ScoutRoundBreakdown.fromJson(Map<String, dynamic> json) =>
      ScoutRoundBreakdown(
        playerId: json['playerId'] as String,
        playerName: json['playerName'] as String,
        capturedPoints: (json['capturedPoints'] as num?)?.toInt() ?? 0,
        scoutTokenPoints: (json['scoutTokenPoints'] as num?)?.toInt() ?? 0,
        handCardsLeft: (json['handCardsLeft'] as num?)?.toInt() ?? 0,
        protectedFromHandPenalty:
            json['protectedFromHandPenalty'] as bool? ?? false,
        roundDelta: (json['roundDelta'] as num?)?.toInt() ?? 0,
        totalAfterRound: (json['totalAfterRound'] as num?)?.toInt() ?? 0,
      );
}

class ScoutState {
  final String roomCode;
  final String roomName;
  final String hostIp;
  final int hostPort;
  final NetworkConnectionType connectionType;
  final int targetPlayerCount;

  final ScoutPhase phase;
  final int round;
  final int maxRounds;
  final int startingPlayerIndex;
  final int currentPlayerIndex;

  final List<ScoutCard> activeSet;
  final String? activeSetOwnerId;
  final List<ScoutCard> reserveDeck;

  final String? protectedPlayerId;
  final String? roundEndReason;
  final List<ScoutRoundBreakdown> lastRoundBreakdowns;

  final List<ScoutPlayer> players;
  final String? lastAnnouncement;
  final List<String> logs;
  final List<String> winnerIds;
  final int scoutAnimSeq;
  final String? lastScoutedAssetPath;

  const ScoutState({
    required this.roomCode,
    required this.roomName,
    required this.hostIp,
    required this.hostPort,
    required this.connectionType,
    required this.targetPlayerCount,
    required this.phase,
    required this.round,
    required this.maxRounds,
    required this.startingPlayerIndex,
    required this.currentPlayerIndex,
    required this.activeSet,
    this.activeSetOwnerId,
    required this.reserveDeck,
    this.protectedPlayerId,
    this.roundEndReason,
    required this.lastRoundBreakdowns,
    required this.players,
    this.lastAnnouncement,
    required this.logs,
    required this.winnerIds,
    this.scoutAnimSeq = 0,
    this.lastScoutedAssetPath,
  });

  bool get isTwoPlayerMode => players.length == 2;

  ScoutPlayer? playerById(String? id) {
    if (id == null) return null;
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  ScoutPlayer? get currentPlayer =>
      (currentPlayerIndex >= 0 && currentPlayerIndex < players.length)
          ? players[currentPlayerIndex]
          : null;

  ScoutPlayer? get startingPlayer =>
      (startingPlayerIndex >= 0 && startingPlayerIndex < players.length)
          ? players[startingPlayerIndex]
          : null;

  ScoutPlayer? get activeSetOwner => playerById(activeSetOwnerId);

  ScoutState copyWith({
    int? targetPlayerCount,
    ScoutPhase? phase,
    int? round,
    int? maxRounds,
    int? startingPlayerIndex,
    int? currentPlayerIndex,
    List<ScoutCard>? activeSet,
    String? activeSetOwnerId,
    bool clearActiveSetOwner = false,
    List<ScoutCard>? reserveDeck,
    String? protectedPlayerId,
    bool clearProtectedPlayer = false,
    String? roundEndReason,
    bool clearRoundEndReason = false,
    List<ScoutRoundBreakdown>? lastRoundBreakdowns,
    List<ScoutPlayer>? players,
    String? lastAnnouncement,
    bool clearAnnouncement = false,
    List<String>? logs,
    List<String>? winnerIds,
    int? scoutAnimSeq,
    String? lastScoutedAssetPath,
    bool clearLastScoutedAsset = false,
  }) =>
      ScoutState(
        roomCode: roomCode,
        roomName: roomName,
        hostIp: hostIp,
        hostPort: hostPort,
        connectionType: connectionType,
        targetPlayerCount: targetPlayerCount ?? this.targetPlayerCount,
        phase: phase ?? this.phase,
        round: round ?? this.round,
        maxRounds: maxRounds ?? this.maxRounds,
        startingPlayerIndex: startingPlayerIndex ?? this.startingPlayerIndex,
        currentPlayerIndex: currentPlayerIndex ?? this.currentPlayerIndex,
        activeSet: activeSet ?? this.activeSet,
        activeSetOwnerId: clearActiveSetOwner
            ? null
            : (activeSetOwnerId ?? this.activeSetOwnerId),
        reserveDeck: reserveDeck ?? this.reserveDeck,
        protectedPlayerId: clearProtectedPlayer
            ? null
            : (protectedPlayerId ?? this.protectedPlayerId),
        roundEndReason: clearRoundEndReason
            ? null
            : (roundEndReason ?? this.roundEndReason),
        lastRoundBreakdowns: lastRoundBreakdowns ?? this.lastRoundBreakdowns,
        players: players ?? this.players,
        lastAnnouncement: clearAnnouncement
            ? null
            : (lastAnnouncement ?? this.lastAnnouncement),
        logs: logs ?? this.logs,
        winnerIds: winnerIds ?? this.winnerIds,
        scoutAnimSeq: scoutAnimSeq ?? this.scoutAnimSeq,
        lastScoutedAssetPath: clearLastScoutedAsset
            ? null
            : (lastScoutedAssetPath ?? this.lastScoutedAssetPath),
      );

  /// Filtra o estado para um jogador específico: oculta as mãos dos oponentes e o baralho reserva.
  ScoutState forViewer(String viewerId) {
    return ScoutState(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: targetPlayerCount,
      phase: phase,
      round: round,
      maxRounds: maxRounds,
      startingPlayerIndex: startingPlayerIndex,
      currentPlayerIndex: currentPlayerIndex,
      activeSet: activeSet,
      activeSetOwnerId: activeSetOwnerId,
      reserveDeck: const [],
      protectedPlayerId: protectedPlayerId,
      roundEndReason: roundEndReason,
      lastRoundBreakdowns: lastRoundBreakdowns,
      players: players
          .map((p) => p.id == viewerId ? p : p.maskedForOthers())
          .toList(),
      lastAnnouncement: lastAnnouncement,
      logs: logs,
      winnerIds: winnerIds,
      scoutAnimSeq: scoutAnimSeq,
      lastScoutedAssetPath: lastScoutedAssetPath,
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
        'round': round,
        'maxRounds': maxRounds,
        'startingPlayerIndex': startingPlayerIndex,
        'currentPlayerIndex': currentPlayerIndex,
        'activeSet': activeSet.map((c) => c.toJson()).toList(),
        'activeSetOwnerId': activeSetOwnerId,
        'reserveDeck': reserveDeck.map((c) => c.toJson()).toList(),
        'protectedPlayerId': protectedPlayerId,
        'roundEndReason': roundEndReason,
        'lastRoundBreakdowns':
            lastRoundBreakdowns.map((b) => b.toJson()).toList(),
        'players': players.map((p) => p.toJson()).toList(),
        'lastAnnouncement': lastAnnouncement,
        'logs': logs,
        'winnerIds': winnerIds,
        'scoutAnimSeq': scoutAnimSeq,
        'lastScoutedAssetPath': lastScoutedAssetPath,
      };

  factory ScoutState.fromJson(Map<String, dynamic> json) {
    final connName = json['connectionType'] as String? ?? 'wifi';
    final phaseName = json['phase'] as String? ?? 'lobby';
    return ScoutState(
      roomCode: json['roomCode'] as String? ?? '----',
      roomName: json['roomName'] as String? ?? 'Mesa Scout',
      hostIp: json['hostIp'] as String? ?? '127.0.0.1',
      hostPort: (json['hostPort'] as num?)?.toInt() ?? 4551,
      connectionType: NetworkConnectionType.values.firstWhere(
        (e) => e.name == connName,
        orElse: () => NetworkConnectionType.wifi,
      ),
      targetPlayerCount: (json['targetPlayerCount'] as num?)?.toInt() ?? 4,
      phase: ScoutPhase.values.firstWhere(
        (e) => e.name == phaseName,
        orElse: () => ScoutPhase.lobby,
      ),
      round: (json['round'] as num?)?.toInt() ?? 0,
      maxRounds: (json['maxRounds'] as num?)?.toInt() ?? 4,
      startingPlayerIndex: (json['startingPlayerIndex'] as num?)?.toInt() ?? 0,
      currentPlayerIndex: (json['currentPlayerIndex'] as num?)?.toInt() ?? 0,
      activeSet: ((json['activeSet'] as List<dynamic>?) ?? const [])
          .map((e) => ScoutCard.fromJson(e as Map<String, dynamic>))
          .toList(),
      activeSetOwnerId: json['activeSetOwnerId'] as String?,
      reserveDeck: ((json['reserveDeck'] as List<dynamic>?) ?? const [])
          .map((e) => ScoutCard.fromJson(e as Map<String, dynamic>))
          .toList(),
      protectedPlayerId: json['protectedPlayerId'] as String?,
      roundEndReason: json['roundEndReason'] as String?,
      lastRoundBreakdowns:
          ((json['lastRoundBreakdowns'] as List<dynamic>?) ?? const [])
              .map((e) =>
                  ScoutRoundBreakdown.fromJson(e as Map<String, dynamic>))
              .toList(),
      players: ((json['players'] as List<dynamic>?) ?? const [])
          .map((e) => ScoutPlayer.fromJson(e as Map<String, dynamic>))
          .toList(),
      lastAnnouncement: json['lastAnnouncement'] as String?,
      logs: ((json['logs'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      winnerIds: ((json['winnerIds'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      scoutAnimSeq: (json['scoutAnimSeq'] as num?)?.toInt() ?? 0,
      lastScoutedAssetPath: json['lastScoutedAssetPath'] as String?,
    );
  }
}
