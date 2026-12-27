import '../../../core/models/common_network_models.dart';

export '../../../core/models/common_network_models.dart';

enum RatsRelicsPhase {
  lobby,
  playerTurn,
  waitingChoice,
  gameOver,
}

enum RatKind {
  hermit,
  huntress,
  rogue,
  merchant,
  trapper,
  priest,
  jester,
  witch,
  king,
}

enum RelicType {
  trinket,
  weapon,
  arcane,
}

enum RelicKind {
  coin,
  key,
  crown,
  scepter,
  amulet,
  mirror,
  bow,
  sword,
  axe,
  dagger,
  scythe,
  scroll,
  lantern,
  bell,
  bone,
  lute,
}

enum RatsRelicsChoiceKind {
  chooseEffectOrder,
  killTarget,
  amuletTarget,
  luteSwap,
  keyPlayPair,
}

extension RelicTypeX on RelicType {
  String get shortCode {
    switch (this) {
      case RelicType.trinket:
        return 'T';
      case RelicType.weapon:
        return 'W';
      case RelicType.arcane:
        return 'A';
    }
  }

  String get labelPtBr {
    switch (this) {
      case RelicType.trinket:
        return 'Berloque (T)';
      case RelicType.weapon:
        return 'Arma (W)';
      case RelicType.arcane:
        return 'Arcana (A)';
    }
  }
}

class RatCard {
  final String id;
  final RatKind kind;
  final String namePtBr;
  final String playConditionPtBr;
  final String triggerPtBr;
  final String assetPath;

  const RatCard({
    required this.id,
    required this.kind,
    required this.namePtBr,
    required this.playConditionPtBr,
    required this.triggerPtBr,
    required this.assetPath,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'namePtBr': namePtBr,
        'playConditionPtBr': playConditionPtBr,
        'triggerPtBr': triggerPtBr,
        'assetPath': assetPath,
      };

  factory RatCard.fromJson(Map<String, dynamic> json) => RatCard(
        id: json['id'] as String,
        kind: RatKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => RatKind.hermit,
        ),
        namePtBr: json['namePtBr'] as String,
        playConditionPtBr: json['playConditionPtBr'] as String? ?? 'Nenhuma',
        triggerPtBr: json['triggerPtBr'] as String? ?? '',
        assetPath: json['assetPath'] as String,
      );
}

class RelicCard {
  final String id;
  final RelicKind kind;
  final RelicType type;
  final String namePtBr;
  final String effectPtBr;
  final String assetPath;

  const RelicCard({
    required this.id,
    required this.kind,
    required this.type,
    required this.namePtBr,
    required this.effectPtBr,
    required this.assetPath,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'type': type.name,
        'namePtBr': namePtBr,
        'effectPtBr': effectPtBr,
        'assetPath': assetPath,
      };

  factory RelicCard.fromJson(Map<String, dynamic> json) => RelicCard(
        id: json['id'] as String,
        kind: RelicKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => RelicKind.coin,
        ),
        type: RelicType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => RelicType.trinket,
        ),
        namePtBr: json['namePtBr'] as String,
        effectPtBr: json['effectPtBr'] as String? ?? '',
        assetPath: json['assetPath'] as String,
      );
}

class BoardPair {
  final String id;
  final RatCard rat;
  final RelicCard relic;
  final String ownerId;

  const BoardPair({
    required this.id,
    required this.rat,
    required this.relic,
    required this.ownerId,
  });

  BoardPair copyWith({String? ownerId}) => BoardPair(
        id: id,
        rat: rat,
        relic: relic,
        ownerId: ownerId ?? this.ownerId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'rat': rat.toJson(),
        'relic': relic.toJson(),
        'ownerId': ownerId,
      };

  factory BoardPair.fromJson(Map<String, dynamic> json) => BoardPair(
        id: json['id'] as String,
        rat: RatCard.fromJson(json['rat'] as Map<String, dynamic>),
        relic: RelicCard.fromJson(json['relic'] as Map<String, dynamic>),
        ownerId: json['ownerId'] as String,
      );
}

class PendingRelicEffect {
  final String id;
  final String sourcePairId;
  final String ownerId;
  final RatKind ratKind;
  final RelicKind relicKind;
  final String labelPtBr;
  final bool resolveEvenIfSourceGone;

  const PendingRelicEffect({
    required this.id,
    required this.sourcePairId,
    required this.ownerId,
    required this.ratKind,
    required this.relicKind,
    required this.labelPtBr,
    this.resolveEvenIfSourceGone = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourcePairId': sourcePairId,
        'ownerId': ownerId,
        'ratKind': ratKind.name,
        'relicKind': relicKind.name,
        'labelPtBr': labelPtBr,
        'resolveEvenIfSourceGone': resolveEvenIfSourceGone,
      };

  factory PendingRelicEffect.fromJson(Map<String, dynamic> json) =>
      PendingRelicEffect(
        id: json['id'] as String,
        sourcePairId: json['sourcePairId'] as String,
        ownerId: json['ownerId'] as String,
        ratKind: RatKind.values.firstWhere(
          (k) => k.name == json['ratKind'],
          orElse: () => RatKind.huntress,
        ),
        relicKind: RelicKind.values.firstWhere(
          (k) => k.name == json['relicKind'],
          orElse: () => RelicKind.coin,
        ),
        labelPtBr: json['labelPtBr'] as String? ?? '',
        resolveEvenIfSourceGone:
            json['resolveEvenIfSourceGone'] as bool? ?? false,
      );
}

class RatsRelicsChoice {
  final RatsRelicsChoiceKind kind;
  final String chooserPlayerId;
  final String promptPtBr;
  final bool optional;
  final int maxSelect;
  final List<String> eligiblePairIds;
  final List<String> eligibleEffectIds;
  final RelicKind? sourceRelicKind;

  const RatsRelicsChoice({
    required this.kind,
    required this.chooserPlayerId,
    required this.promptPtBr,
    this.optional = false,
    this.maxSelect = 1,
    this.eligiblePairIds = const [],
    this.eligibleEffectIds = const [],
    this.sourceRelicKind,
  });

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'chooserPlayerId': chooserPlayerId,
        'promptPtBr': promptPtBr,
        'optional': optional,
        'maxSelect': maxSelect,
        'eligiblePairIds': eligiblePairIds,
        'eligibleEffectIds': eligibleEffectIds,
        'sourceRelicKind': sourceRelicKind?.name,
      };

  factory RatsRelicsChoice.fromJson(Map<String, dynamic> json) =>
      RatsRelicsChoice(
        kind: RatsRelicsChoiceKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => RatsRelicsChoiceKind.killTarget,
        ),
        chooserPlayerId: json['chooserPlayerId'] as String,
        promptPtBr: json['promptPtBr'] as String? ?? '',
        optional: json['optional'] as bool? ?? false,
        maxSelect: (json['maxSelect'] as num?)?.toInt() ?? 1,
        eligiblePairIds: ((json['eligiblePairIds'] as List<dynamic>?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        eligibleEffectIds:
            ((json['eligibleEffectIds'] as List<dynamic>?) ?? const [])
                .map((e) => e.toString())
                .toList(),
        sourceRelicKind: json['sourceRelicKind'] == null
            ? null
            : RelicKind.values.firstWhere(
                (k) => k.name == json['sourceRelicKind'],
                orElse: () => RelicKind.coin,
              ),
      );
}

class RatsRelicsPlayer {
  final String id;
  final String name;
  final bool isHost;
  final bool isBot;
  final bool isConnected;
  final bool isMuted;
  final bool eliminated;
  final List<RatCard> handRats;
  final List<RelicCard> handRelics;
  final int handPairCount;
  final List<BoardPair> boardPairs;

  const RatsRelicsPlayer({
    required this.id,
    required this.name,
    this.isHost = false,
    this.isBot = false,
    this.isConnected = true,
    this.isMuted = false,
    this.eliminated = false,
    this.handRats = const [],
    this.handRelics = const [],
    this.handPairCount = 0,
    this.boardPairs = const [],
  });

  int get visibleHandPairs =>
      handRats.isNotEmpty ? handRats.length : handPairCount;
  int get totalHandCards =>
      handRats.isNotEmpty ? (handRats.length + handRelics.length) : handPairCount * 2;

  RatsRelicsPlayer copyWith({
    String? name,
    bool? isHost,
    bool? isBot,
    bool? isConnected,
    bool? isMuted,
    bool? eliminated,
    List<RatCard>? handRats,
    List<RelicCard>? handRelics,
    int? handPairCount,
    List<BoardPair>? boardPairs,
  }) {
    final nextRats = handRats ?? this.handRats;
    final nextRelics = handRelics ?? this.handRelics;
    return RatsRelicsPlayer(
      id: id,
      name: name ?? this.name,
      isHost: isHost ?? this.isHost,
      isBot: isBot ?? this.isBot,
      isConnected: isConnected ?? this.isConnected,
      isMuted: isMuted ?? this.isMuted,
      eliminated: eliminated ?? this.eliminated,
      handRats: nextRats,
      handRelics: nextRelics,
      handPairCount: handPairCount ??
          (handRats != null ? nextRats.length : this.handPairCount),
      boardPairs: boardPairs ?? this.boardPairs,
    );
  }

  RatsRelicsPlayer maskedForOthers() => RatsRelicsPlayer(
        id: id,
        name: name,
        isHost: isHost,
        isBot: isBot,
        isConnected: isConnected,
        isMuted: isMuted,
        eliminated: eliminated,
        handRats: const [],
        handRelics: const [],
        handPairCount: visibleHandPairs,
        boardPairs: boardPairs,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isHost': isHost,
        'isBot': isBot,
        'isConnected': isConnected,
        'isMuted': isMuted,
        'eliminated': eliminated,
        'handRats': handRats.map((c) => c.toJson()).toList(),
        'handRelics': handRelics.map((c) => c.toJson()).toList(),
        'handPairCount': visibleHandPairs,
        'boardPairs': boardPairs.map((p) => p.toJson()).toList(),
      };

  factory RatsRelicsPlayer.fromJson(Map<String, dynamic> json) {
    final rats = ((json['handRats'] as List<dynamic>?) ?? const [])
        .map((e) => RatCard.fromJson(e as Map<String, dynamic>))
        .toList();
    final relics = ((json['handRelics'] as List<dynamic>?) ?? const [])
        .map((e) => RelicCard.fromJson(e as Map<String, dynamic>))
        .toList();
    return RatsRelicsPlayer(
      id: json['id'] as String,
      name: json['name'] as String,
      isHost: json['isHost'] as bool? ?? false,
      isBot: json['isBot'] as bool? ?? false,
      isConnected: json['isConnected'] as bool? ?? true,
      isMuted: json['isMuted'] as bool? ?? false,
      eliminated: json['eliminated'] as bool? ?? false,
      handRats: rats,
      handRelics: relics,
      handPairCount: (json['handPairCount'] as num?)?.toInt() ?? rats.length,
      boardPairs: ((json['boardPairs'] as List<dynamic>?) ?? const [])
          .map((e) => BoardPair.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class RatsRelicsState {
  final String roomCode;
  final String roomName;
  final String hostIp;
  final int hostPort;
  final NetworkConnectionType connectionType;
  final int targetPlayerCount;

  final RatsRelicsPhase phase;
  final int activePlayerIndex;
  final int turnNumber;

  final List<RatCard> ratDeck;
  final List<RelicCard> relicDeck;
  final int ratDeckCount;
  final int relicDeckCount;
  final List<RatCard> ratDiscard;
  final List<RelicCard> relicDiscard;

  final List<RatsRelicsPlayer> players;
  final List<PendingRelicEffect> effectQueue;
  final RatsRelicsChoice? pendingChoice;
  final bool endOfTurnTriggered;
  final int chainDepth;

  final String? winnerId;
  final bool isDraw;
  final String? endReason;
  final String? lastAnnouncement;
  final List<String> logs;
  final int drawAnimSeq;
  final int nextSeq;

  const RatsRelicsState({
    required this.roomCode,
    required this.roomName,
    required this.hostIp,
    required this.hostPort,
    required this.connectionType,
    required this.targetPlayerCount,
    required this.phase,
    required this.activePlayerIndex,
    required this.turnNumber,
    required this.ratDeck,
    required this.relicDeck,
    required this.ratDeckCount,
    required this.relicDeckCount,
    required this.ratDiscard,
    required this.relicDiscard,
    required this.players,
    required this.effectQueue,
    this.pendingChoice,
    this.endOfTurnTriggered = false,
    this.chainDepth = 0,
    this.winnerId,
    this.isDraw = false,
    this.endReason,
    this.lastAnnouncement,
    required this.logs,
    this.drawAnimSeq = 0,
    this.nextSeq = 1,
  });

  bool get isThreePlayerMode => players.length == 3;
  int get visibleRatDeckCount => ratDeck.isNotEmpty ? ratDeck.length : ratDeckCount;
  int get visibleRelicDeckCount =>
      relicDeck.isNotEmpty ? relicDeck.length : relicDeckCount;

  RatsRelicsPlayer? get activePlayer =>
      (activePlayerIndex >= 0 && activePlayerIndex < players.length)
          ? players[activePlayerIndex]
          : null;

  RatsRelicsPlayer? playerById(String? id) {
    if (id == null) return null;
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<BoardPair> get allBoardPairs =>
      players.expand((p) => p.boardPairs).toList();

  BoardPair? pairById(String pairId) {
    for (final p in players) {
      for (final bp in p.boardPairs) {
        if (bp.id == pairId) return bp;
      }
    }
    return null;
  }

  RatsRelicsState copyWith({
    int? targetPlayerCount,
    RatsRelicsPhase? phase,
    int? activePlayerIndex,
    int? turnNumber,
    List<RatCard>? ratDeck,
    List<RelicCard>? relicDeck,
    int? ratDeckCount,
    int? relicDeckCount,
    List<RatCard>? ratDiscard,
    List<RelicCard>? relicDiscard,
    List<RatsRelicsPlayer>? players,
    List<PendingRelicEffect>? effectQueue,
    RatsRelicsChoice? pendingChoice,
    bool clearPendingChoice = false,
    bool? endOfTurnTriggered,
    int? chainDepth,
    String? winnerId,
    bool clearWinner = false,
    bool? isDraw,
    String? endReason,
    bool clearEndReason = false,
    String? lastAnnouncement,
    List<String>? logs,
    int? drawAnimSeq,
    int? nextSeq,
  }) {
    final nextRats = ratDeck ?? this.ratDeck;
    final nextRelics = relicDeck ?? this.relicDeck;
    return RatsRelicsState(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: targetPlayerCount ?? this.targetPlayerCount,
      phase: phase ?? this.phase,
      activePlayerIndex: activePlayerIndex ?? this.activePlayerIndex,
      turnNumber: turnNumber ?? this.turnNumber,
      ratDeck: nextRats,
      relicDeck: nextRelics,
      ratDeckCount:
          ratDeckCount ?? (ratDeck != null ? nextRats.length : this.ratDeckCount),
      relicDeckCount: relicDeckCount ??
          (relicDeck != null ? nextRelics.length : this.relicDeckCount),
      ratDiscard: ratDiscard ?? this.ratDiscard,
      relicDiscard: relicDiscard ?? this.relicDiscard,
      players: players ?? this.players,
      effectQueue: effectQueue ?? this.effectQueue,
      pendingChoice:
          clearPendingChoice ? null : (pendingChoice ?? this.pendingChoice),
      endOfTurnTriggered: endOfTurnTriggered ?? this.endOfTurnTriggered,
      chainDepth: chainDepth ?? this.chainDepth,
      winnerId: clearWinner ? null : (winnerId ?? this.winnerId),
      isDraw: isDraw ?? this.isDraw,
      endReason: clearEndReason ? null : (endReason ?? this.endReason),
      lastAnnouncement: lastAnnouncement ?? this.lastAnnouncement,
      logs: logs ?? this.logs,
      drawAnimSeq: drawAnimSeq ?? this.drawAnimSeq,
      nextSeq: nextSeq ?? this.nextSeq,
    );
  }

  /// Filtra o estado para um jogador: oculta a ordem dos baralhos e mãos alheias, mantendo descartes e mesa abertos!
  RatsRelicsState forViewer(String viewerId) {
    return RatsRelicsState(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: targetPlayerCount,
      phase: phase,
      activePlayerIndex: activePlayerIndex,
      turnNumber: turnNumber,
      ratDeck: const [],
      relicDeck: const [],
      ratDeckCount: visibleRatDeckCount,
      relicDeckCount: visibleRelicDeckCount,
      ratDiscard: ratDiscard,
      relicDiscard: relicDiscard,
      players: players
          .map((p) => p.id == viewerId ? p : p.maskedForOthers())
          .toList(),
      effectQueue: effectQueue,
      pendingChoice: pendingChoice,
      endOfTurnTriggered: endOfTurnTriggered,
      chainDepth: chainDepth,
      winnerId: winnerId,
      isDraw: isDraw,
      endReason: endReason,
      lastAnnouncement: lastAnnouncement,
      logs: logs,
      drawAnimSeq: drawAnimSeq,
      nextSeq: nextSeq,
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
        'activePlayerIndex': activePlayerIndex,
        'turnNumber': turnNumber,
        'ratDeck': ratDeck.map((c) => c.toJson()).toList(),
        'relicDeck': relicDeck.map((c) => c.toJson()).toList(),
        'ratDeckCount': visibleRatDeckCount,
        'relicDeckCount': visibleRelicDeckCount,
        'ratDiscard': ratDiscard.map((c) => c.toJson()).toList(),
        'relicDiscard': relicDiscard.map((c) => c.toJson()).toList(),
        'players': players.map((p) => p.toJson()).toList(),
        'effectQueue': effectQueue.map((e) => e.toJson()).toList(),
        'pendingChoice': pendingChoice?.toJson(),
        'endOfTurnTriggered': endOfTurnTriggered,
        'chainDepth': chainDepth,
        'winnerId': winnerId,
        'isDraw': isDraw,
        'endReason': endReason,
        'lastAnnouncement': lastAnnouncement,
        'logs': logs,
        'drawAnimSeq': drawAnimSeq,
        'nextSeq': nextSeq,
      };

  factory RatsRelicsState.fromJson(Map<String, dynamic> json) {
    final connName = json['connectionType'] as String? ?? 'wifi';
    final phaseName = json['phase'] as String? ?? 'lobby';
    final rDeck = ((json['ratDeck'] as List<dynamic>?) ?? const [])
        .map((e) => RatCard.fromJson(e as Map<String, dynamic>))
        .toList();
    final relDeck = ((json['relicDeck'] as List<dynamic>?) ?? const [])
        .map((e) => RelicCard.fromJson(e as Map<String, dynamic>))
        .toList();
    return RatsRelicsState(
      roomCode: json['roomCode'] as String? ?? '----',
      roomName: json['roomName'] as String? ?? 'Ruínas dos Ratos',
      hostIp: json['hostIp'] as String? ?? '127.0.0.1',
      hostPort: (json['hostPort'] as num?)?.toInt() ?? 4553,
      connectionType: NetworkConnectionType.values.firstWhere(
        (e) => e.name == connName,
        orElse: () => NetworkConnectionType.wifi,
      ),
      targetPlayerCount: (json['targetPlayerCount'] as num?)?.toInt() ?? 2,
      phase: RatsRelicsPhase.values.firstWhere(
        (e) => e.name == phaseName,
        orElse: () => RatsRelicsPhase.lobby,
      ),
      activePlayerIndex: (json['activePlayerIndex'] as num?)?.toInt() ?? 0,
      turnNumber: (json['turnNumber'] as num?)?.toInt() ?? 0,
      ratDeck: rDeck,
      relicDeck: relDeck,
      ratDeckCount: (json['ratDeckCount'] as num?)?.toInt() ?? rDeck.length,
      relicDeckCount:
          (json['relicDeckCount'] as num?)?.toInt() ?? relDeck.length,
      ratDiscard: ((json['ratDiscard'] as List<dynamic>?) ?? const [])
          .map((e) => RatCard.fromJson(e as Map<String, dynamic>))
          .toList(),
      relicDiscard: ((json['relicDiscard'] as List<dynamic>?) ?? const [])
          .map((e) => RelicCard.fromJson(e as Map<String, dynamic>))
          .toList(),
      players: ((json['players'] as List<dynamic>?) ?? const [])
          .map((e) => RatsRelicsPlayer.fromJson(e as Map<String, dynamic>))
          .toList(),
      effectQueue: ((json['effectQueue'] as List<dynamic>?) ?? const [])
          .map((e) => PendingRelicEffect.fromJson(e as Map<String, dynamic>))
          .toList(),
      pendingChoice: json['pendingChoice'] == null
          ? null
          : RatsRelicsChoice.fromJson(
              json['pendingChoice'] as Map<String, dynamic>,
            ),
      endOfTurnTriggered: json['endOfTurnTriggered'] as bool? ?? false,
      chainDepth: (json['chainDepth'] as num?)?.toInt() ?? 0,
      winnerId: json['winnerId'] as String?,
      isDraw: json['isDraw'] as bool? ?? false,
      endReason: json['endReason'] as String?,
      lastAnnouncement: json['lastAnnouncement'] as String?,
      logs: ((json['logs'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      drawAnimSeq: (json['drawAnimSeq'] as num?)?.toInt() ?? 0,
      nextSeq: (json['nextSeq'] as num?)?.toInt() ?? 1,
    );
  }
}
