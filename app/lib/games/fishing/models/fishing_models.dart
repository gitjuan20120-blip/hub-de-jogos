import '../../../core/models/common_network_models.dart';

export '../../../core/models/common_network_models.dart';

enum FishingSuit {
  caranguejo, // Azul
  cavaloMarinho, // Amarelo
  gaivota, // Roxo
  polvo, // Vermelho
  peixe, // Verde (Trunfo)
  boia, // Boia (Especial)
}

extension FishingSuitX on FishingSuit {
  String get id => name;

  bool get isBaseColor =>
      this == FishingSuit.caranguejo ||
      this == FishingSuit.cavaloMarinho ||
      this == FishingSuit.gaivota ||
      this == FishingSuit.polvo;

  bool get isTrump => this == FishingSuit.peixe;

  bool get isBuoy => this == FishingSuit.boia;

  String get displayName {
    switch (this) {
      case FishingSuit.caranguejo:
        return 'Azul (Caranguejo)';
      case FishingSuit.cavaloMarinho:
        return 'Amarelo (Cavalo-Marinho)';
      case FishingSuit.gaivota:
        return 'Roxo (Gaivota)';
      case FishingSuit.polvo:
        return 'Vermelho (Polvo)';
      case FishingSuit.peixe:
        return 'Verde (Trunfo)';
      case FishingSuit.boia:
        return 'Boia';
    }
  }

  String get shortColorName {
    switch (this) {
      case FishingSuit.caranguejo:
        return 'Azul';
      case FishingSuit.cavaloMarinho:
        return 'Amarelo';
      case FishingSuit.gaivota:
        return 'Roxo';
      case FishingSuit.polvo:
        return 'Vermelho';
      case FishingSuit.peixe:
        return 'Verde (Trunfo)';
      case FishingSuit.boia:
        return 'Boia';
    }
  }

  String get filePrefix {
    switch (this) {
      case FishingSuit.caranguejo:
        return 'caranguejo';
      case FishingSuit.cavaloMarinho:
        return 'cavalo_marinho';
      case FishingSuit.gaivota:
        return 'gaivota';
      case FishingSuit.polvo:
        return 'polvo';
      case FishingSuit.peixe:
        return 'peixe';
      case FishingSuit.boia:
        return 'boia';
    }
  }

  static const List<FishingSuit> baseColors = [
    FishingSuit.caranguejo,
    FishingSuit.cavaloMarinho,
    FishingSuit.gaivota,
    FishingSuit.polvo,
  ];

  static const List<FishingSuit> callableColors = [
    FishingSuit.caranguejo,
    FishingSuit.cavaloMarinho,
    FishingSuit.gaivota,
    FishingSuit.polvo,
    FishingSuit.peixe,
  ];

  static FishingSuit fromId(String id) {
    return FishingSuit.values.firstWhere(
      (s) => s.name == id,
      orElse: () => FishingSuit.caranguejo,
    );
  }
}

enum FishingBuoyEffect {
  none,
  passCardLeft, // 2★: Todos passam 1 carta à esquerda
  playFirstNext, // 3★: Joga a 1ª carta da próxima vaza
  callColorNext, // 3★: Define a cor (ou trunfo) da próxima vaza
  minusThree, // 3★ (x2): -3 pontos imediatos ao capturar
  lowestWinsNext, // 4★: Menor carta vence a próxima vaza
  catchAllOther, // 5★: Captura todas as outras cartas da vaza
}

extension FishingBuoyEffectX on FishingBuoyEffect {
  String get id => name;

  String get title {
    switch (this) {
      case FishingBuoyEffect.none:
        return '';
      case FishingBuoyEffect.passCardLeft:
        return 'Passar 1 carta à esquerda';
      case FishingBuoyEffect.playFirstNext:
        return 'Jogar 1º na próxima vaza';
      case FishingBuoyEffect.callColorNext:
        return 'Escolher cor da próxima vaza';
      case FishingBuoyEffect.minusThree:
        return 'Boia -3 Pontos';
      case FishingBuoyEffect.lowestWinsNext:
        return 'Menor carta vence a próxima';
      case FishingBuoyEffect.catchAllOther:
        return 'Capturar todas as outras cartas';
    }
  }

  String get shortDescription {
    switch (this) {
      case FishingBuoyEffect.none:
        return '';
      case FishingBuoyEffect.passCardLeft:
        return 'Ao fim da vaza, todos escolhem simultaneamente 1 carta da mão e passam à esquerda.';
      case FishingBuoyEffect.playFirstNext:
        return 'Quem jogou esta Boia começa a próxima vaza no lugar do vencedor.';
      case FishingBuoyEffect.callColorNext:
        return 'Escolhe a cor (ou Trunfo Verde) que todos, inclusive o 1º a jogar, devem seguir na próxima vaza.';
      case FishingBuoyEffect.minusThree:
        return 'Quem capturar esta carta para o seu Pescador perde 3 pontos imediatamente (no fim da rodada ela ainda conta +1 carta).';
      case FishingBuoyEffect.lowestWinsNext:
        return 'Na próxima vaza, vence o menor valor do naipe (ou o menor Trunfo, se houver).';
      case FishingBuoyEffect.catchAllOther:
        return 'Ao fim da vaza, coloca todas as outras cartas da vaza no seu Pescador (um 0 jogado depois ainda captura esta Boia).';
    }
  }

  static FishingBuoyEffect fromId(String id) {
    return FishingBuoyEffect.values.firstWhere(
      (e) => e.name == id,
      orElse: () => FishingBuoyEffect.none,
    );
  }
}

class FishingCard {
  final String id;
  final FishingSuit suit;
  final int? value;
  final int stars;
  final FishingBuoyEffect buoyEffect;
  final String assetPath;

  const FishingCard({
    required this.id,
    required this.suit,
    required this.value,
    required this.stars,
    this.buoyEffect = FishingBuoyEffect.none,
    required this.assetPath,
  });

  bool get isBuoy => suit == FishingSuit.boia;
  bool get isZero => !isBuoy && value == 0;
  bool get isTrump => suit == FishingSuit.peixe;
  bool get isMinusThree => buoyEffect == FishingBuoyEffect.minusThree;

  String get displayName {
    if (isBuoy) return buoyEffect.title;
    if (isZero) return '0 ${suit.shortColorName} (Captura 1 carta)';
    return '$value ${suit.shortColorName}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'suit': suit.id,
        'value': value,
        'stars': stars,
        'buoyEffect': buoyEffect.id,
        'assetPath': assetPath,
      };

  factory FishingCard.fromJson(Map<String, dynamic> json) => FishingCard(
        id: json['id'] as String,
        suit: FishingSuitX.fromId(json['suit'] as String),
        value: (json['value'] as num?)?.toInt(),
        stars: (json['stars'] as num?)?.toInt() ?? 0,
        buoyEffect:
            FishingBuoyEffectX.fromId(json['buoyEffect'] as String? ?? 'none'),
        assetPath: json['assetPath'] as String,
      );
}

enum FishingPhase {
  lobby,
  trickPlay,
  waitingZeroChoice,
  waitingCallColor,
  passCardLeft,
  refillHands,
  gameOver,
}

class FishingPlay {
  final String playerId;
  final FishingCard card;

  const FishingPlay({
    required this.playerId,
    required this.card,
  });

  Map<String, dynamic> toJson() => {
        'playerId': playerId,
        'card': card.toJson(),
      };

  factory FishingPlay.fromJson(Map<String, dynamic> json) => FishingPlay(
        playerId: json['playerId'] as String,
        card: FishingCard.fromJson(json['card'] as Map<String, dynamic>),
      );
}

class FishingTrickModifiers {
  final bool lowestWins;
  final FishingSuit? forcedColor;
  final String? forcedColorCallerId;
  final String? overrideLeaderId;

  const FishingTrickModifiers({
    this.lowestWins = false,
    this.forcedColor,
    this.forcedColorCallerId,
    this.overrideLeaderId,
  });

  bool get hasAny =>
      lowestWins || forcedColor != null || overrideLeaderId != null;

  FishingTrickModifiers copyWith({
    bool? lowestWins,
    FishingSuit? forcedColor,
    bool clearForcedColor = false,
    String? forcedColorCallerId,
    bool clearForcedColorCaller = false,
    String? overrideLeaderId,
    bool clearOverrideLeader = false,
  }) {
    return FishingTrickModifiers(
      lowestWins: lowestWins ?? this.lowestWins,
      forcedColor: clearForcedColor ? null : (forcedColor ?? this.forcedColor),
      forcedColorCallerId: clearForcedColorCaller
          ? null
          : (forcedColorCallerId ?? this.forcedColorCallerId),
      overrideLeaderId: clearOverrideLeader
          ? null
          : (overrideLeaderId ?? this.overrideLeaderId),
    );
  }

  Map<String, dynamic> toJson() => {
        'lowestWins': lowestWins,
        'forcedColor': forcedColor?.id,
        'forcedColorCallerId': forcedColorCallerId,
        'overrideLeaderId': overrideLeaderId,
      };

  factory FishingTrickModifiers.fromJson(Map<String, dynamic> json) =>
      FishingTrickModifiers(
        lowestWins: json['lowestWins'] as bool? ?? false,
        forcedColor: json['forcedColor'] != null
            ? FishingSuitX.fromId(json['forcedColor'] as String)
            : null,
        forcedColorCallerId: json['forcedColorCallerId'] as String?,
        overrideLeaderId: json['overrideLeaderId'] as String?,
      );
}

class FishingTrick {
  final int trickNumber;
  final String leadPlayerId;
  final FishingSuit? ledColor;
  final List<FishingPlay> plays;
  final FishingTrickModifiers modifiersForThisTrick;
  final FishingTrickModifiers modifiersForNextTrick;

  // Estado intermediário da resolução da vaza (pausas para decisões humanas!)
  final String? resolvedWinnerId;
  final List<FishingCard> remainingCards;
  final List<FishingPlay> pendingCaptureSteps;
  final List<String> pendingCallColorPlayerIds;
  final bool pendingPassCardLeft;
  final Map<String, String> pendingPassChoices;

  const FishingTrick({
    required this.trickNumber,
    required this.leadPlayerId,
    this.ledColor,
    this.plays = const [],
    this.modifiersForThisTrick = const FishingTrickModifiers(),
    this.modifiersForNextTrick = const FishingTrickModifiers(),
    this.resolvedWinnerId,
    this.remainingCards = const [],
    this.pendingCaptureSteps = const [],
    this.pendingCallColorPlayerIds = const [],
    this.pendingPassCardLeft = false,
    this.pendingPassChoices = const {},
  });

  FishingSuit? get effectiveLedColor =>
      modifiersForThisTrick.forcedColor ?? ledColor;

  FishingPlay? get activeZeroChoicePlay {
    if (pendingCaptureSteps.isEmpty) return null;
    final first = pendingCaptureSteps.first;
    return first.card.isZero ? first : null;
  }

  String? get activeCallColorPlayerId =>
      pendingCallColorPlayerIds.isNotEmpty
          ? pendingCallColorPlayerIds.first
          : null;

  FishingTrick copyWith({
    int? trickNumber,
    String? leadPlayerId,
    FishingSuit? ledColor,
    bool clearLedColor = false,
    List<FishingPlay>? plays,
    FishingTrickModifiers? modifiersForThisTrick,
    FishingTrickModifiers? modifiersForNextTrick,
    String? resolvedWinnerId,
    bool clearResolvedWinner = false,
    List<FishingCard>? remainingCards,
    List<FishingPlay>? pendingCaptureSteps,
    List<String>? pendingCallColorPlayerIds,
    bool? pendingPassCardLeft,
    Map<String, String>? pendingPassChoices,
  }) {
    return FishingTrick(
      trickNumber: trickNumber ?? this.trickNumber,
      leadPlayerId: leadPlayerId ?? this.leadPlayerId,
      ledColor: clearLedColor ? null : (ledColor ?? this.ledColor),
      plays: plays ?? this.plays,
      modifiersForThisTrick:
          modifiersForThisTrick ?? this.modifiersForThisTrick,
      modifiersForNextTrick:
          modifiersForNextTrick ?? this.modifiersForNextTrick,
      resolvedWinnerId: clearResolvedWinner
          ? null
          : (resolvedWinnerId ?? this.resolvedWinnerId),
      remainingCards: remainingCards ?? this.remainingCards,
      pendingCaptureSteps: pendingCaptureSteps ?? this.pendingCaptureSteps,
      pendingCallColorPlayerIds:
          pendingCallColorPlayerIds ?? this.pendingCallColorPlayerIds,
      pendingPassCardLeft: pendingPassCardLeft ?? this.pendingPassCardLeft,
      pendingPassChoices: pendingPassChoices ?? this.pendingPassChoices,
    );
  }

  Map<String, dynamic> toJson() => {
        'trickNumber': trickNumber,
        'leadPlayerId': leadPlayerId,
        'ledColor': ledColor?.id,
        'plays': plays.map((p) => p.toJson()).toList(),
        'modifiersForThisTrick': modifiersForThisTrick.toJson(),
        'modifiersForNextTrick': modifiersForNextTrick.toJson(),
        'resolvedWinnerId': resolvedWinnerId,
        'remainingCards': remainingCards.map((c) => c.toJson()).toList(),
        'pendingCaptureSteps':
            pendingCaptureSteps.map((p) => p.toJson()).toList(),
        'pendingCallColorPlayerIds': pendingCallColorPlayerIds,
        'pendingPassCardLeft': pendingPassCardLeft,
        'pendingPassChoices': pendingPassChoices,
      };

  factory FishingTrick.fromJson(Map<String, dynamic> json) => FishingTrick(
        trickNumber: (json['trickNumber'] as num?)?.toInt() ?? 1,
        leadPlayerId: json['leadPlayerId'] as String? ?? '',
        ledColor: json['ledColor'] != null
            ? FishingSuitX.fromId(json['ledColor'] as String)
            : null,
        plays: (json['plays'] as List<dynamic>? ?? const [])
            .map((e) => FishingPlay.fromJson(e as Map<String, dynamic>))
            .toList(),
        modifiersForThisTrick: json['modifiersForThisTrick'] != null
            ? FishingTrickModifiers.fromJson(
                json['modifiersForThisTrick'] as Map<String, dynamic>)
            : const FishingTrickModifiers(),
        modifiersForNextTrick: json['modifiersForNextTrick'] != null
            ? FishingTrickModifiers.fromJson(
                json['modifiersForNextTrick'] as Map<String, dynamic>)
            : const FishingTrickModifiers(),
        resolvedWinnerId: json['resolvedWinnerId'] as String?,
        remainingCards: (json['remainingCards'] as List<dynamic>? ?? const [])
            .map((e) => FishingCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        pendingCaptureSteps:
            (json['pendingCaptureSteps'] as List<dynamic>? ?? const [])
                .map((e) => FishingPlay.fromJson(e as Map<String, dynamic>))
                .toList(),
        pendingCallColorPlayerIds:
            (json['pendingCallColorPlayerIds'] as List<dynamic>? ?? const [])
                .map((e) => e as String)
                .toList(),
        pendingPassCardLeft: json['pendingPassCardLeft'] as bool? ?? false,
        pendingPassChoices:
            (json['pendingPassChoices'] as Map<String, dynamic>? ?? const {})
                .map((k, v) => MapEntry(k, v as String)),
      );
}

class FishingPlayer {
  final String id;
  final String name;
  final bool isHost;
  final bool isBot;
  final bool isConnected;
  final bool isMuted;

  final int score;
  final List<int> roundScores; // Pontos líquidos de cada rodada concluída
  final int currentRoundPenalty; // Soma de -3 sofridos nesta rodada

  final List<FishingCard> hand;
  final int handCount;
  final List<FishingCard> fisherNet; // Cartas capturadas nesta rodada (viradas)
  final int fisherNetCount;
  final List<FishingCard> boatStock; // Estoque pessoal no Barco (virado)
  final int boatStockCount;

  const FishingPlayer({
    required this.id,
    required this.name,
    this.isHost = false,
    this.isBot = false,
    this.isConnected = true,
    this.isMuted = false,
    this.score = 0,
    this.roundScores = const [],
    this.currentRoundPenalty = 0,
    this.hand = const [],
    this.handCount = 0,
    this.fisherNet = const [],
    this.fisherNetCount = 0,
    this.boatStock = const [],
    this.boatStockCount = 0,
  });

  int get cardCount => hand.isNotEmpty ? hand.length : handCount;
  int get netCount => fisherNet.isNotEmpty ? fisherNet.length : fisherNetCount;
  int get stockCount =>
      boatStock.isNotEmpty ? boatStock.length : boatStockCount;

  FishingPlayer copyWith({
    String? id,
    String? name,
    bool? isHost,
    bool? isBot,
    bool? isConnected,
    bool? isMuted,
    int? score,
    List<int>? roundScores,
    int? currentRoundPenalty,
    List<FishingCard>? hand,
    int? handCount,
    List<FishingCard>? fisherNet,
    int? fisherNetCount,
    List<FishingCard>? boatStock,
    int? boatStockCount,
  }) {
    final nextHand = hand ?? this.hand;
    final nextNet = fisherNet ?? this.fisherNet;
    final nextStock = boatStock ?? this.boatStock;
    return FishingPlayer(
      id: id ?? this.id,
      name: name ?? this.name,
      isHost: isHost ?? this.isHost,
      isBot: isBot ?? this.isBot,
      isConnected: isConnected ?? this.isConnected,
      isMuted: isMuted ?? this.isMuted,
      score: score ?? this.score,
      roundScores: roundScores ?? this.roundScores,
      currentRoundPenalty: currentRoundPenalty ?? this.currentRoundPenalty,
      hand: nextHand,
      handCount: handCount ?? nextHand.length,
      fisherNet: nextNet,
      fisherNetCount: fisherNetCount ?? nextNet.length,
      boatStock: nextStock,
      boatStockCount: boatStockCount ?? nextStock.length,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isHost': isHost,
        'isBot': isBot,
        'isConnected': isConnected,
        'isMuted': isMuted,
        'score': score,
        'roundScores': roundScores,
        'currentRoundPenalty': currentRoundPenalty,
        'hand': hand.map((c) => c.toJson()).toList(),
        'handCount': cardCount,
        'fisherNetCount': netCount,
        'boatStockCount': stockCount,
      };

  factory FishingPlayer.fromJson(Map<String, dynamic> json) {
    final handList = (json['hand'] as List<dynamic>? ?? const [])
        .map((e) => FishingCard.fromJson(e as Map<String, dynamic>))
        .toList();
    return FishingPlayer(
      id: json['id'] as String,
      name: json['name'] as String,
      isHost: json['isHost'] as bool? ?? false,
      isBot: json['isBot'] as bool? ?? false,
      isConnected: json['isConnected'] as bool? ?? true,
      isMuted: json['isMuted'] as bool? ?? false,
      score: (json['score'] as num?)?.toInt() ?? 0,
      roundScores: (json['roundScores'] as List<dynamic>? ?? const [])
          .map((e) => (e as num).toInt())
          .toList(),
      currentRoundPenalty:
          (json['currentRoundPenalty'] as num?)?.toInt() ?? 0,
      hand: handList,
      handCount: (json['handCount'] as num?)?.toInt() ?? handList.length,
      fisherNetCount: (json['fisherNetCount'] as num?)?.toInt() ?? 0,
      boatStockCount: (json['boatStockCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class FishingLogEntry {
  final String id;
  final String text;
  final int timestampMs;

  const FishingLogEntry({
    required this.id,
    required this.text,
    required this.timestampMs,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'timestampMs': timestampMs,
      };

  factory FishingLogEntry.fromJson(Map<String, dynamic> json) =>
      FishingLogEntry(
        id: json['id'] as String,
        text: json['text'] as String,
        timestampMs: (json['timestampMs'] as num).toInt(),
      );
}

class FishingState {
  final String roomCode;
  final String roomName;
  final String hostIp;
  final int hostPort;
  final NetworkConnectionType connectionType;
  final int targetPlayerCount;

  final FishingPhase phase;
  final int round;
  final int maxRounds;
  final bool overfishingEnded;

  final List<FishingPlayer> players;
  final int currentTurnIndex;

  final List<FishingCard> oceanStack; // Completo apenas no servidor
  final int oceanStackCount;
  final int? nextOceanStarTier;

  /// Compras pendentes na transição de rodadas (fase `refillHands`).
  final Map<String, int> pendingRefillBoat;
  final Map<String, int> pendingRefillOcean;
  final List<String> oceanRefillQueue;

  final FishingTrick? currentTrick;
  final FishingTrick? lastCompletedTrick;
  final int completedTrickSeq;
  final String? lastCompletedTrickSummary;
  final List<String> lastTrickPlayOrder;
  final String? lastWinnerId;
  final List<String> winnerIds;
  final String? lastAnnouncement;
  final List<FishingLogEntry> logs;

  const FishingState({
    required this.roomCode,
    required this.roomName,
    required this.hostIp,
    required this.hostPort,
    required this.connectionType,
    required this.targetPlayerCount,
    this.phase = FishingPhase.lobby,
    this.round = 1,
    this.maxRounds = 8,
    this.overfishingEnded = false,
    this.players = const [],
    this.currentTurnIndex = 0,
    this.oceanStack = const [],
    this.oceanStackCount = 0,
    this.nextOceanStarTier,
    this.pendingRefillBoat = const {},
    this.pendingRefillOcean = const {},
    this.oceanRefillQueue = const [],
    this.currentTrick,
    this.lastCompletedTrick,
    this.completedTrickSeq = 0,
    this.lastCompletedTrickSummary,
    this.lastTrickPlayOrder = const [],
    this.lastWinnerId,
    this.winnerIds = const [],
    this.lastAnnouncement,
    this.logs = const [],
  });

  FishingPlayer? get currentTurnPlayer {
    if (players.isEmpty ||
        currentTurnIndex < 0 ||
        currentTurnIndex >= players.length) {
      return null;
    }
    return players[currentTurnIndex];
  }

  FishingPlayer? playerById(String? id) {
    if (id == null) return null;
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  int get handSizeForCurrentRound {
    final count = players.isEmpty ? targetPlayerCount : players.length;
    final base = 13 - count; // 3j->10, 4j->9, 5j->8
    return base + ((round - 1) ~/ 2);
  }

  String? get nextOceanDrawerId =>
      oceanRefillQueue.isNotEmpty ? oceanRefillQueue.first : null;

  int boatDrawNeededFor(String playerId) => pendingRefillBoat[playerId] ?? 0;

  int oceanDrawNeededFor(String playerId) => pendingRefillOcean[playerId] ?? 0;

  bool canPlayerDrawFromBoat(String playerId) =>
      phase == FishingPhase.refillHands && boatDrawNeededFor(playerId) > 0;

  bool canPlayerDrawFromOcean(String playerId) =>
      phase == FishingPhase.refillHands &&
      boatDrawNeededFor(playerId) == 0 &&
      nextOceanDrawerId == playerId &&
      oceanDrawNeededFor(playerId) > 0;

  FishingState copyWith({
    String? roomCode,
    String? roomName,
    String? hostIp,
    int? hostPort,
    NetworkConnectionType? connectionType,
    int? targetPlayerCount,
    FishingPhase? phase,
    int? round,
    int? maxRounds,
    bool? overfishingEnded,
    List<FishingPlayer>? players,
    int? currentTurnIndex,
    List<FishingCard>? oceanStack,
    int? oceanStackCount,
    int? nextOceanStarTier,
    bool clearNextOceanStarTier = false,
    Map<String, int>? pendingRefillBoat,
    Map<String, int>? pendingRefillOcean,
    List<String>? oceanRefillQueue,
    FishingTrick? currentTrick,
    bool clearCurrentTrick = false,
    FishingTrick? lastCompletedTrick,
    bool clearLastCompletedTrick = false,
    int? completedTrickSeq,
    String? lastCompletedTrickSummary,
    List<String>? lastTrickPlayOrder,
    String? lastWinnerId,
    List<String>? winnerIds,
    String? lastAnnouncement,
    List<FishingLogEntry>? logs,
  }) {
    final nextOcean = oceanStack ?? this.oceanStack;
    return FishingState(
      roomCode: roomCode ?? this.roomCode,
      roomName: roomName ?? this.roomName,
      hostIp: hostIp ?? this.hostIp,
      hostPort: hostPort ?? this.hostPort,
      connectionType: connectionType ?? this.connectionType,
      targetPlayerCount: targetPlayerCount ?? this.targetPlayerCount,
      phase: phase ?? this.phase,
      round: round ?? this.round,
      maxRounds: maxRounds ?? this.maxRounds,
      overfishingEnded: overfishingEnded ?? this.overfishingEnded,
      players: players ?? this.players,
      currentTurnIndex: currentTurnIndex ?? this.currentTurnIndex,
      oceanStack: nextOcean,
      oceanStackCount: oceanStackCount ?? nextOcean.length,
      nextOceanStarTier: clearNextOceanStarTier
          ? null
          : (nextOceanStarTier ??
              (nextOcean.isNotEmpty
                  ? nextOcean.first.stars
                  : this.nextOceanStarTier)),
      pendingRefillBoat: pendingRefillBoat ?? this.pendingRefillBoat,
      pendingRefillOcean: pendingRefillOcean ?? this.pendingRefillOcean,
      oceanRefillQueue: oceanRefillQueue ?? this.oceanRefillQueue,
      currentTrick:
          clearCurrentTrick ? null : (currentTrick ?? this.currentTrick),
      lastCompletedTrick: clearLastCompletedTrick
          ? null
          : (lastCompletedTrick ?? this.lastCompletedTrick),
      completedTrickSeq: completedTrickSeq ?? this.completedTrickSeq,
      lastCompletedTrickSummary: clearLastCompletedTrick
          ? null
          : (lastCompletedTrickSummary ?? this.lastCompletedTrickSummary),
      lastTrickPlayOrder: lastTrickPlayOrder ?? this.lastTrickPlayOrder,
      lastWinnerId: lastWinnerId ?? this.lastWinnerId,
      winnerIds: winnerIds ?? this.winnerIds,
      lastAnnouncement: lastAnnouncement ?? this.lastAnnouncement,
      logs: logs ?? this.logs,
    );
  }

  /// Filtra cartas privadas de outros jogadores e pilhas fechadas (anti-vazamento).
  FishingState forPlayer(String viewerId) {
    final filteredPlayers = players.map((p) {
      return FishingPlayer(
        id: p.id,
        name: p.name,
        isHost: p.isHost,
        isBot: p.isBot,
        isConnected: p.isConnected,
        isMuted: p.isMuted,
        score: p.score,
        roundScores: p.roundScores,
        currentRoundPenalty: p.currentRoundPenalty,
        hand: p.id == viewerId ? p.hand : const [],
        handCount: p.cardCount,
        fisherNet: const [],
        fisherNetCount: p.netCount,
        boatStock: const [],
        boatStockCount: p.stockCount,
      );
    }).toList();

    FishingTrick? filteredTrick = currentTrick;
    if (filteredTrick != null && filteredTrick.pendingPassChoices.isNotEmpty) {
      final masked = <String, String>{};
      for (final e in filteredTrick.pendingPassChoices.entries) {
        masked[e.key] = e.key == viewerId ? e.value : 'HIDDEN';
      }
      filteredTrick = filteredTrick.copyWith(pendingPassChoices: masked);
    }

    return FishingState(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: targetPlayerCount,
      phase: phase,
      round: round,
      maxRounds: maxRounds,
      overfishingEnded: overfishingEnded,
      players: filteredPlayers,
      currentTurnIndex: currentTurnIndex,
      oceanStack: const [],
      oceanStackCount:
          oceanStack.isNotEmpty ? oceanStack.length : oceanStackCount,
      nextOceanStarTier:
          oceanStack.isNotEmpty ? oceanStack.first.stars : nextOceanStarTier,
      pendingRefillBoat: pendingRefillBoat,
      pendingRefillOcean: pendingRefillOcean,
      oceanRefillQueue: oceanRefillQueue,
      currentTrick: filteredTrick,
      lastCompletedTrick: lastCompletedTrick,
      completedTrickSeq: completedTrickSeq,
      lastCompletedTrickSummary: lastCompletedTrickSummary,
      lastTrickPlayOrder: lastTrickPlayOrder,
      lastWinnerId: lastWinnerId,
      winnerIds: winnerIds,
      lastAnnouncement: lastAnnouncement,
      logs: logs,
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
        'overfishingEnded': overfishingEnded,
        'players': players.map((p) => p.toJson()).toList(),
        'currentTurnIndex': currentTurnIndex,
        'oceanStackCount': oceanStackCount,
        'nextOceanStarTier': nextOceanStarTier,
        'pendingRefillBoat': pendingRefillBoat,
        'pendingRefillOcean': pendingRefillOcean,
        'oceanRefillQueue': oceanRefillQueue,
        'currentTrick': currentTrick?.toJson(),
        'lastCompletedTrick': lastCompletedTrick?.toJson(),
        'completedTrickSeq': completedTrickSeq,
        'lastCompletedTrickSummary': lastCompletedTrickSummary,
        'lastTrickPlayOrder': lastTrickPlayOrder,
        'lastWinnerId': lastWinnerId,
        'winnerIds': winnerIds,
        'lastAnnouncement': lastAnnouncement,
        'logs': logs.map((l) => l.toJson()).toList(),
      };

  factory FishingState.fromJson(Map<String, dynamic> json) => FishingState(
        roomCode: json['roomCode'] as String? ?? '----',
        roomName: json['roomName'] as String? ?? 'Mesa Fishing',
        hostIp: json['hostIp'] as String? ?? '127.0.0.1',
        hostPort: (json['hostPort'] as num?)?.toInt() ?? 4549,
        connectionType: NetworkConnectionType.values.firstWhere(
          (e) => e.name == json['connectionType'],
          orElse: () => NetworkConnectionType.wifi,
        ),
        targetPlayerCount: (json['targetPlayerCount'] as num?)?.toInt() ?? 4,
        phase: FishingPhase.values.firstWhere(
          (e) => e.name == json['phase'],
          orElse: () => FishingPhase.lobby,
        ),
        round: (json['round'] as num?)?.toInt() ?? 1,
        maxRounds: (json['maxRounds'] as num?)?.toInt() ?? 8,
        overfishingEnded: json['overfishingEnded'] as bool? ?? false,
        players: (json['players'] as List<dynamic>? ?? const [])
            .map((e) => FishingPlayer.fromJson(e as Map<String, dynamic>))
            .toList(),
        currentTurnIndex: (json['currentTurnIndex'] as num?)?.toInt() ?? 0,
        oceanStackCount: (json['oceanStackCount'] as num?)?.toInt() ?? 0,
        nextOceanStarTier: (json['nextOceanStarTier'] as num?)?.toInt(),
        pendingRefillBoat:
            (json['pendingRefillBoat'] as Map<String, dynamic>? ?? const {})
                .map((k, v) => MapEntry(k, (v as num).toInt())),
        pendingRefillOcean:
            (json['pendingRefillOcean'] as Map<String, dynamic>? ?? const {})
                .map((k, v) => MapEntry(k, (v as num).toInt())),
        oceanRefillQueue:
            (json['oceanRefillQueue'] as List<dynamic>? ?? const [])
                .map((e) => e as String)
                .toList(),
        currentTrick: json['currentTrick'] != null
            ? FishingTrick.fromJson(
                json['currentTrick'] as Map<String, dynamic>)
            : null,
        lastCompletedTrick: json['lastCompletedTrick'] != null
            ? FishingTrick.fromJson(
                json['lastCompletedTrick'] as Map<String, dynamic>)
            : null,
        completedTrickSeq: (json['completedTrickSeq'] as num?)?.toInt() ?? 0,
        lastCompletedTrickSummary:
            json['lastCompletedTrickSummary'] as String?,
        lastTrickPlayOrder:
            (json['lastTrickPlayOrder'] as List<dynamic>? ?? const [])
                .map((e) => e as String)
                .toList(),
        lastWinnerId: json['lastWinnerId'] as String?,
        winnerIds: (json['winnerIds'] as List<dynamic>? ?? const [])
            .map((e) => e as String)
            .toList(),
        lastAnnouncement: json['lastAnnouncement'] as String?,
        logs: (json['logs'] as List<dynamic>? ?? const [])
            .map((e) => FishingLogEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
