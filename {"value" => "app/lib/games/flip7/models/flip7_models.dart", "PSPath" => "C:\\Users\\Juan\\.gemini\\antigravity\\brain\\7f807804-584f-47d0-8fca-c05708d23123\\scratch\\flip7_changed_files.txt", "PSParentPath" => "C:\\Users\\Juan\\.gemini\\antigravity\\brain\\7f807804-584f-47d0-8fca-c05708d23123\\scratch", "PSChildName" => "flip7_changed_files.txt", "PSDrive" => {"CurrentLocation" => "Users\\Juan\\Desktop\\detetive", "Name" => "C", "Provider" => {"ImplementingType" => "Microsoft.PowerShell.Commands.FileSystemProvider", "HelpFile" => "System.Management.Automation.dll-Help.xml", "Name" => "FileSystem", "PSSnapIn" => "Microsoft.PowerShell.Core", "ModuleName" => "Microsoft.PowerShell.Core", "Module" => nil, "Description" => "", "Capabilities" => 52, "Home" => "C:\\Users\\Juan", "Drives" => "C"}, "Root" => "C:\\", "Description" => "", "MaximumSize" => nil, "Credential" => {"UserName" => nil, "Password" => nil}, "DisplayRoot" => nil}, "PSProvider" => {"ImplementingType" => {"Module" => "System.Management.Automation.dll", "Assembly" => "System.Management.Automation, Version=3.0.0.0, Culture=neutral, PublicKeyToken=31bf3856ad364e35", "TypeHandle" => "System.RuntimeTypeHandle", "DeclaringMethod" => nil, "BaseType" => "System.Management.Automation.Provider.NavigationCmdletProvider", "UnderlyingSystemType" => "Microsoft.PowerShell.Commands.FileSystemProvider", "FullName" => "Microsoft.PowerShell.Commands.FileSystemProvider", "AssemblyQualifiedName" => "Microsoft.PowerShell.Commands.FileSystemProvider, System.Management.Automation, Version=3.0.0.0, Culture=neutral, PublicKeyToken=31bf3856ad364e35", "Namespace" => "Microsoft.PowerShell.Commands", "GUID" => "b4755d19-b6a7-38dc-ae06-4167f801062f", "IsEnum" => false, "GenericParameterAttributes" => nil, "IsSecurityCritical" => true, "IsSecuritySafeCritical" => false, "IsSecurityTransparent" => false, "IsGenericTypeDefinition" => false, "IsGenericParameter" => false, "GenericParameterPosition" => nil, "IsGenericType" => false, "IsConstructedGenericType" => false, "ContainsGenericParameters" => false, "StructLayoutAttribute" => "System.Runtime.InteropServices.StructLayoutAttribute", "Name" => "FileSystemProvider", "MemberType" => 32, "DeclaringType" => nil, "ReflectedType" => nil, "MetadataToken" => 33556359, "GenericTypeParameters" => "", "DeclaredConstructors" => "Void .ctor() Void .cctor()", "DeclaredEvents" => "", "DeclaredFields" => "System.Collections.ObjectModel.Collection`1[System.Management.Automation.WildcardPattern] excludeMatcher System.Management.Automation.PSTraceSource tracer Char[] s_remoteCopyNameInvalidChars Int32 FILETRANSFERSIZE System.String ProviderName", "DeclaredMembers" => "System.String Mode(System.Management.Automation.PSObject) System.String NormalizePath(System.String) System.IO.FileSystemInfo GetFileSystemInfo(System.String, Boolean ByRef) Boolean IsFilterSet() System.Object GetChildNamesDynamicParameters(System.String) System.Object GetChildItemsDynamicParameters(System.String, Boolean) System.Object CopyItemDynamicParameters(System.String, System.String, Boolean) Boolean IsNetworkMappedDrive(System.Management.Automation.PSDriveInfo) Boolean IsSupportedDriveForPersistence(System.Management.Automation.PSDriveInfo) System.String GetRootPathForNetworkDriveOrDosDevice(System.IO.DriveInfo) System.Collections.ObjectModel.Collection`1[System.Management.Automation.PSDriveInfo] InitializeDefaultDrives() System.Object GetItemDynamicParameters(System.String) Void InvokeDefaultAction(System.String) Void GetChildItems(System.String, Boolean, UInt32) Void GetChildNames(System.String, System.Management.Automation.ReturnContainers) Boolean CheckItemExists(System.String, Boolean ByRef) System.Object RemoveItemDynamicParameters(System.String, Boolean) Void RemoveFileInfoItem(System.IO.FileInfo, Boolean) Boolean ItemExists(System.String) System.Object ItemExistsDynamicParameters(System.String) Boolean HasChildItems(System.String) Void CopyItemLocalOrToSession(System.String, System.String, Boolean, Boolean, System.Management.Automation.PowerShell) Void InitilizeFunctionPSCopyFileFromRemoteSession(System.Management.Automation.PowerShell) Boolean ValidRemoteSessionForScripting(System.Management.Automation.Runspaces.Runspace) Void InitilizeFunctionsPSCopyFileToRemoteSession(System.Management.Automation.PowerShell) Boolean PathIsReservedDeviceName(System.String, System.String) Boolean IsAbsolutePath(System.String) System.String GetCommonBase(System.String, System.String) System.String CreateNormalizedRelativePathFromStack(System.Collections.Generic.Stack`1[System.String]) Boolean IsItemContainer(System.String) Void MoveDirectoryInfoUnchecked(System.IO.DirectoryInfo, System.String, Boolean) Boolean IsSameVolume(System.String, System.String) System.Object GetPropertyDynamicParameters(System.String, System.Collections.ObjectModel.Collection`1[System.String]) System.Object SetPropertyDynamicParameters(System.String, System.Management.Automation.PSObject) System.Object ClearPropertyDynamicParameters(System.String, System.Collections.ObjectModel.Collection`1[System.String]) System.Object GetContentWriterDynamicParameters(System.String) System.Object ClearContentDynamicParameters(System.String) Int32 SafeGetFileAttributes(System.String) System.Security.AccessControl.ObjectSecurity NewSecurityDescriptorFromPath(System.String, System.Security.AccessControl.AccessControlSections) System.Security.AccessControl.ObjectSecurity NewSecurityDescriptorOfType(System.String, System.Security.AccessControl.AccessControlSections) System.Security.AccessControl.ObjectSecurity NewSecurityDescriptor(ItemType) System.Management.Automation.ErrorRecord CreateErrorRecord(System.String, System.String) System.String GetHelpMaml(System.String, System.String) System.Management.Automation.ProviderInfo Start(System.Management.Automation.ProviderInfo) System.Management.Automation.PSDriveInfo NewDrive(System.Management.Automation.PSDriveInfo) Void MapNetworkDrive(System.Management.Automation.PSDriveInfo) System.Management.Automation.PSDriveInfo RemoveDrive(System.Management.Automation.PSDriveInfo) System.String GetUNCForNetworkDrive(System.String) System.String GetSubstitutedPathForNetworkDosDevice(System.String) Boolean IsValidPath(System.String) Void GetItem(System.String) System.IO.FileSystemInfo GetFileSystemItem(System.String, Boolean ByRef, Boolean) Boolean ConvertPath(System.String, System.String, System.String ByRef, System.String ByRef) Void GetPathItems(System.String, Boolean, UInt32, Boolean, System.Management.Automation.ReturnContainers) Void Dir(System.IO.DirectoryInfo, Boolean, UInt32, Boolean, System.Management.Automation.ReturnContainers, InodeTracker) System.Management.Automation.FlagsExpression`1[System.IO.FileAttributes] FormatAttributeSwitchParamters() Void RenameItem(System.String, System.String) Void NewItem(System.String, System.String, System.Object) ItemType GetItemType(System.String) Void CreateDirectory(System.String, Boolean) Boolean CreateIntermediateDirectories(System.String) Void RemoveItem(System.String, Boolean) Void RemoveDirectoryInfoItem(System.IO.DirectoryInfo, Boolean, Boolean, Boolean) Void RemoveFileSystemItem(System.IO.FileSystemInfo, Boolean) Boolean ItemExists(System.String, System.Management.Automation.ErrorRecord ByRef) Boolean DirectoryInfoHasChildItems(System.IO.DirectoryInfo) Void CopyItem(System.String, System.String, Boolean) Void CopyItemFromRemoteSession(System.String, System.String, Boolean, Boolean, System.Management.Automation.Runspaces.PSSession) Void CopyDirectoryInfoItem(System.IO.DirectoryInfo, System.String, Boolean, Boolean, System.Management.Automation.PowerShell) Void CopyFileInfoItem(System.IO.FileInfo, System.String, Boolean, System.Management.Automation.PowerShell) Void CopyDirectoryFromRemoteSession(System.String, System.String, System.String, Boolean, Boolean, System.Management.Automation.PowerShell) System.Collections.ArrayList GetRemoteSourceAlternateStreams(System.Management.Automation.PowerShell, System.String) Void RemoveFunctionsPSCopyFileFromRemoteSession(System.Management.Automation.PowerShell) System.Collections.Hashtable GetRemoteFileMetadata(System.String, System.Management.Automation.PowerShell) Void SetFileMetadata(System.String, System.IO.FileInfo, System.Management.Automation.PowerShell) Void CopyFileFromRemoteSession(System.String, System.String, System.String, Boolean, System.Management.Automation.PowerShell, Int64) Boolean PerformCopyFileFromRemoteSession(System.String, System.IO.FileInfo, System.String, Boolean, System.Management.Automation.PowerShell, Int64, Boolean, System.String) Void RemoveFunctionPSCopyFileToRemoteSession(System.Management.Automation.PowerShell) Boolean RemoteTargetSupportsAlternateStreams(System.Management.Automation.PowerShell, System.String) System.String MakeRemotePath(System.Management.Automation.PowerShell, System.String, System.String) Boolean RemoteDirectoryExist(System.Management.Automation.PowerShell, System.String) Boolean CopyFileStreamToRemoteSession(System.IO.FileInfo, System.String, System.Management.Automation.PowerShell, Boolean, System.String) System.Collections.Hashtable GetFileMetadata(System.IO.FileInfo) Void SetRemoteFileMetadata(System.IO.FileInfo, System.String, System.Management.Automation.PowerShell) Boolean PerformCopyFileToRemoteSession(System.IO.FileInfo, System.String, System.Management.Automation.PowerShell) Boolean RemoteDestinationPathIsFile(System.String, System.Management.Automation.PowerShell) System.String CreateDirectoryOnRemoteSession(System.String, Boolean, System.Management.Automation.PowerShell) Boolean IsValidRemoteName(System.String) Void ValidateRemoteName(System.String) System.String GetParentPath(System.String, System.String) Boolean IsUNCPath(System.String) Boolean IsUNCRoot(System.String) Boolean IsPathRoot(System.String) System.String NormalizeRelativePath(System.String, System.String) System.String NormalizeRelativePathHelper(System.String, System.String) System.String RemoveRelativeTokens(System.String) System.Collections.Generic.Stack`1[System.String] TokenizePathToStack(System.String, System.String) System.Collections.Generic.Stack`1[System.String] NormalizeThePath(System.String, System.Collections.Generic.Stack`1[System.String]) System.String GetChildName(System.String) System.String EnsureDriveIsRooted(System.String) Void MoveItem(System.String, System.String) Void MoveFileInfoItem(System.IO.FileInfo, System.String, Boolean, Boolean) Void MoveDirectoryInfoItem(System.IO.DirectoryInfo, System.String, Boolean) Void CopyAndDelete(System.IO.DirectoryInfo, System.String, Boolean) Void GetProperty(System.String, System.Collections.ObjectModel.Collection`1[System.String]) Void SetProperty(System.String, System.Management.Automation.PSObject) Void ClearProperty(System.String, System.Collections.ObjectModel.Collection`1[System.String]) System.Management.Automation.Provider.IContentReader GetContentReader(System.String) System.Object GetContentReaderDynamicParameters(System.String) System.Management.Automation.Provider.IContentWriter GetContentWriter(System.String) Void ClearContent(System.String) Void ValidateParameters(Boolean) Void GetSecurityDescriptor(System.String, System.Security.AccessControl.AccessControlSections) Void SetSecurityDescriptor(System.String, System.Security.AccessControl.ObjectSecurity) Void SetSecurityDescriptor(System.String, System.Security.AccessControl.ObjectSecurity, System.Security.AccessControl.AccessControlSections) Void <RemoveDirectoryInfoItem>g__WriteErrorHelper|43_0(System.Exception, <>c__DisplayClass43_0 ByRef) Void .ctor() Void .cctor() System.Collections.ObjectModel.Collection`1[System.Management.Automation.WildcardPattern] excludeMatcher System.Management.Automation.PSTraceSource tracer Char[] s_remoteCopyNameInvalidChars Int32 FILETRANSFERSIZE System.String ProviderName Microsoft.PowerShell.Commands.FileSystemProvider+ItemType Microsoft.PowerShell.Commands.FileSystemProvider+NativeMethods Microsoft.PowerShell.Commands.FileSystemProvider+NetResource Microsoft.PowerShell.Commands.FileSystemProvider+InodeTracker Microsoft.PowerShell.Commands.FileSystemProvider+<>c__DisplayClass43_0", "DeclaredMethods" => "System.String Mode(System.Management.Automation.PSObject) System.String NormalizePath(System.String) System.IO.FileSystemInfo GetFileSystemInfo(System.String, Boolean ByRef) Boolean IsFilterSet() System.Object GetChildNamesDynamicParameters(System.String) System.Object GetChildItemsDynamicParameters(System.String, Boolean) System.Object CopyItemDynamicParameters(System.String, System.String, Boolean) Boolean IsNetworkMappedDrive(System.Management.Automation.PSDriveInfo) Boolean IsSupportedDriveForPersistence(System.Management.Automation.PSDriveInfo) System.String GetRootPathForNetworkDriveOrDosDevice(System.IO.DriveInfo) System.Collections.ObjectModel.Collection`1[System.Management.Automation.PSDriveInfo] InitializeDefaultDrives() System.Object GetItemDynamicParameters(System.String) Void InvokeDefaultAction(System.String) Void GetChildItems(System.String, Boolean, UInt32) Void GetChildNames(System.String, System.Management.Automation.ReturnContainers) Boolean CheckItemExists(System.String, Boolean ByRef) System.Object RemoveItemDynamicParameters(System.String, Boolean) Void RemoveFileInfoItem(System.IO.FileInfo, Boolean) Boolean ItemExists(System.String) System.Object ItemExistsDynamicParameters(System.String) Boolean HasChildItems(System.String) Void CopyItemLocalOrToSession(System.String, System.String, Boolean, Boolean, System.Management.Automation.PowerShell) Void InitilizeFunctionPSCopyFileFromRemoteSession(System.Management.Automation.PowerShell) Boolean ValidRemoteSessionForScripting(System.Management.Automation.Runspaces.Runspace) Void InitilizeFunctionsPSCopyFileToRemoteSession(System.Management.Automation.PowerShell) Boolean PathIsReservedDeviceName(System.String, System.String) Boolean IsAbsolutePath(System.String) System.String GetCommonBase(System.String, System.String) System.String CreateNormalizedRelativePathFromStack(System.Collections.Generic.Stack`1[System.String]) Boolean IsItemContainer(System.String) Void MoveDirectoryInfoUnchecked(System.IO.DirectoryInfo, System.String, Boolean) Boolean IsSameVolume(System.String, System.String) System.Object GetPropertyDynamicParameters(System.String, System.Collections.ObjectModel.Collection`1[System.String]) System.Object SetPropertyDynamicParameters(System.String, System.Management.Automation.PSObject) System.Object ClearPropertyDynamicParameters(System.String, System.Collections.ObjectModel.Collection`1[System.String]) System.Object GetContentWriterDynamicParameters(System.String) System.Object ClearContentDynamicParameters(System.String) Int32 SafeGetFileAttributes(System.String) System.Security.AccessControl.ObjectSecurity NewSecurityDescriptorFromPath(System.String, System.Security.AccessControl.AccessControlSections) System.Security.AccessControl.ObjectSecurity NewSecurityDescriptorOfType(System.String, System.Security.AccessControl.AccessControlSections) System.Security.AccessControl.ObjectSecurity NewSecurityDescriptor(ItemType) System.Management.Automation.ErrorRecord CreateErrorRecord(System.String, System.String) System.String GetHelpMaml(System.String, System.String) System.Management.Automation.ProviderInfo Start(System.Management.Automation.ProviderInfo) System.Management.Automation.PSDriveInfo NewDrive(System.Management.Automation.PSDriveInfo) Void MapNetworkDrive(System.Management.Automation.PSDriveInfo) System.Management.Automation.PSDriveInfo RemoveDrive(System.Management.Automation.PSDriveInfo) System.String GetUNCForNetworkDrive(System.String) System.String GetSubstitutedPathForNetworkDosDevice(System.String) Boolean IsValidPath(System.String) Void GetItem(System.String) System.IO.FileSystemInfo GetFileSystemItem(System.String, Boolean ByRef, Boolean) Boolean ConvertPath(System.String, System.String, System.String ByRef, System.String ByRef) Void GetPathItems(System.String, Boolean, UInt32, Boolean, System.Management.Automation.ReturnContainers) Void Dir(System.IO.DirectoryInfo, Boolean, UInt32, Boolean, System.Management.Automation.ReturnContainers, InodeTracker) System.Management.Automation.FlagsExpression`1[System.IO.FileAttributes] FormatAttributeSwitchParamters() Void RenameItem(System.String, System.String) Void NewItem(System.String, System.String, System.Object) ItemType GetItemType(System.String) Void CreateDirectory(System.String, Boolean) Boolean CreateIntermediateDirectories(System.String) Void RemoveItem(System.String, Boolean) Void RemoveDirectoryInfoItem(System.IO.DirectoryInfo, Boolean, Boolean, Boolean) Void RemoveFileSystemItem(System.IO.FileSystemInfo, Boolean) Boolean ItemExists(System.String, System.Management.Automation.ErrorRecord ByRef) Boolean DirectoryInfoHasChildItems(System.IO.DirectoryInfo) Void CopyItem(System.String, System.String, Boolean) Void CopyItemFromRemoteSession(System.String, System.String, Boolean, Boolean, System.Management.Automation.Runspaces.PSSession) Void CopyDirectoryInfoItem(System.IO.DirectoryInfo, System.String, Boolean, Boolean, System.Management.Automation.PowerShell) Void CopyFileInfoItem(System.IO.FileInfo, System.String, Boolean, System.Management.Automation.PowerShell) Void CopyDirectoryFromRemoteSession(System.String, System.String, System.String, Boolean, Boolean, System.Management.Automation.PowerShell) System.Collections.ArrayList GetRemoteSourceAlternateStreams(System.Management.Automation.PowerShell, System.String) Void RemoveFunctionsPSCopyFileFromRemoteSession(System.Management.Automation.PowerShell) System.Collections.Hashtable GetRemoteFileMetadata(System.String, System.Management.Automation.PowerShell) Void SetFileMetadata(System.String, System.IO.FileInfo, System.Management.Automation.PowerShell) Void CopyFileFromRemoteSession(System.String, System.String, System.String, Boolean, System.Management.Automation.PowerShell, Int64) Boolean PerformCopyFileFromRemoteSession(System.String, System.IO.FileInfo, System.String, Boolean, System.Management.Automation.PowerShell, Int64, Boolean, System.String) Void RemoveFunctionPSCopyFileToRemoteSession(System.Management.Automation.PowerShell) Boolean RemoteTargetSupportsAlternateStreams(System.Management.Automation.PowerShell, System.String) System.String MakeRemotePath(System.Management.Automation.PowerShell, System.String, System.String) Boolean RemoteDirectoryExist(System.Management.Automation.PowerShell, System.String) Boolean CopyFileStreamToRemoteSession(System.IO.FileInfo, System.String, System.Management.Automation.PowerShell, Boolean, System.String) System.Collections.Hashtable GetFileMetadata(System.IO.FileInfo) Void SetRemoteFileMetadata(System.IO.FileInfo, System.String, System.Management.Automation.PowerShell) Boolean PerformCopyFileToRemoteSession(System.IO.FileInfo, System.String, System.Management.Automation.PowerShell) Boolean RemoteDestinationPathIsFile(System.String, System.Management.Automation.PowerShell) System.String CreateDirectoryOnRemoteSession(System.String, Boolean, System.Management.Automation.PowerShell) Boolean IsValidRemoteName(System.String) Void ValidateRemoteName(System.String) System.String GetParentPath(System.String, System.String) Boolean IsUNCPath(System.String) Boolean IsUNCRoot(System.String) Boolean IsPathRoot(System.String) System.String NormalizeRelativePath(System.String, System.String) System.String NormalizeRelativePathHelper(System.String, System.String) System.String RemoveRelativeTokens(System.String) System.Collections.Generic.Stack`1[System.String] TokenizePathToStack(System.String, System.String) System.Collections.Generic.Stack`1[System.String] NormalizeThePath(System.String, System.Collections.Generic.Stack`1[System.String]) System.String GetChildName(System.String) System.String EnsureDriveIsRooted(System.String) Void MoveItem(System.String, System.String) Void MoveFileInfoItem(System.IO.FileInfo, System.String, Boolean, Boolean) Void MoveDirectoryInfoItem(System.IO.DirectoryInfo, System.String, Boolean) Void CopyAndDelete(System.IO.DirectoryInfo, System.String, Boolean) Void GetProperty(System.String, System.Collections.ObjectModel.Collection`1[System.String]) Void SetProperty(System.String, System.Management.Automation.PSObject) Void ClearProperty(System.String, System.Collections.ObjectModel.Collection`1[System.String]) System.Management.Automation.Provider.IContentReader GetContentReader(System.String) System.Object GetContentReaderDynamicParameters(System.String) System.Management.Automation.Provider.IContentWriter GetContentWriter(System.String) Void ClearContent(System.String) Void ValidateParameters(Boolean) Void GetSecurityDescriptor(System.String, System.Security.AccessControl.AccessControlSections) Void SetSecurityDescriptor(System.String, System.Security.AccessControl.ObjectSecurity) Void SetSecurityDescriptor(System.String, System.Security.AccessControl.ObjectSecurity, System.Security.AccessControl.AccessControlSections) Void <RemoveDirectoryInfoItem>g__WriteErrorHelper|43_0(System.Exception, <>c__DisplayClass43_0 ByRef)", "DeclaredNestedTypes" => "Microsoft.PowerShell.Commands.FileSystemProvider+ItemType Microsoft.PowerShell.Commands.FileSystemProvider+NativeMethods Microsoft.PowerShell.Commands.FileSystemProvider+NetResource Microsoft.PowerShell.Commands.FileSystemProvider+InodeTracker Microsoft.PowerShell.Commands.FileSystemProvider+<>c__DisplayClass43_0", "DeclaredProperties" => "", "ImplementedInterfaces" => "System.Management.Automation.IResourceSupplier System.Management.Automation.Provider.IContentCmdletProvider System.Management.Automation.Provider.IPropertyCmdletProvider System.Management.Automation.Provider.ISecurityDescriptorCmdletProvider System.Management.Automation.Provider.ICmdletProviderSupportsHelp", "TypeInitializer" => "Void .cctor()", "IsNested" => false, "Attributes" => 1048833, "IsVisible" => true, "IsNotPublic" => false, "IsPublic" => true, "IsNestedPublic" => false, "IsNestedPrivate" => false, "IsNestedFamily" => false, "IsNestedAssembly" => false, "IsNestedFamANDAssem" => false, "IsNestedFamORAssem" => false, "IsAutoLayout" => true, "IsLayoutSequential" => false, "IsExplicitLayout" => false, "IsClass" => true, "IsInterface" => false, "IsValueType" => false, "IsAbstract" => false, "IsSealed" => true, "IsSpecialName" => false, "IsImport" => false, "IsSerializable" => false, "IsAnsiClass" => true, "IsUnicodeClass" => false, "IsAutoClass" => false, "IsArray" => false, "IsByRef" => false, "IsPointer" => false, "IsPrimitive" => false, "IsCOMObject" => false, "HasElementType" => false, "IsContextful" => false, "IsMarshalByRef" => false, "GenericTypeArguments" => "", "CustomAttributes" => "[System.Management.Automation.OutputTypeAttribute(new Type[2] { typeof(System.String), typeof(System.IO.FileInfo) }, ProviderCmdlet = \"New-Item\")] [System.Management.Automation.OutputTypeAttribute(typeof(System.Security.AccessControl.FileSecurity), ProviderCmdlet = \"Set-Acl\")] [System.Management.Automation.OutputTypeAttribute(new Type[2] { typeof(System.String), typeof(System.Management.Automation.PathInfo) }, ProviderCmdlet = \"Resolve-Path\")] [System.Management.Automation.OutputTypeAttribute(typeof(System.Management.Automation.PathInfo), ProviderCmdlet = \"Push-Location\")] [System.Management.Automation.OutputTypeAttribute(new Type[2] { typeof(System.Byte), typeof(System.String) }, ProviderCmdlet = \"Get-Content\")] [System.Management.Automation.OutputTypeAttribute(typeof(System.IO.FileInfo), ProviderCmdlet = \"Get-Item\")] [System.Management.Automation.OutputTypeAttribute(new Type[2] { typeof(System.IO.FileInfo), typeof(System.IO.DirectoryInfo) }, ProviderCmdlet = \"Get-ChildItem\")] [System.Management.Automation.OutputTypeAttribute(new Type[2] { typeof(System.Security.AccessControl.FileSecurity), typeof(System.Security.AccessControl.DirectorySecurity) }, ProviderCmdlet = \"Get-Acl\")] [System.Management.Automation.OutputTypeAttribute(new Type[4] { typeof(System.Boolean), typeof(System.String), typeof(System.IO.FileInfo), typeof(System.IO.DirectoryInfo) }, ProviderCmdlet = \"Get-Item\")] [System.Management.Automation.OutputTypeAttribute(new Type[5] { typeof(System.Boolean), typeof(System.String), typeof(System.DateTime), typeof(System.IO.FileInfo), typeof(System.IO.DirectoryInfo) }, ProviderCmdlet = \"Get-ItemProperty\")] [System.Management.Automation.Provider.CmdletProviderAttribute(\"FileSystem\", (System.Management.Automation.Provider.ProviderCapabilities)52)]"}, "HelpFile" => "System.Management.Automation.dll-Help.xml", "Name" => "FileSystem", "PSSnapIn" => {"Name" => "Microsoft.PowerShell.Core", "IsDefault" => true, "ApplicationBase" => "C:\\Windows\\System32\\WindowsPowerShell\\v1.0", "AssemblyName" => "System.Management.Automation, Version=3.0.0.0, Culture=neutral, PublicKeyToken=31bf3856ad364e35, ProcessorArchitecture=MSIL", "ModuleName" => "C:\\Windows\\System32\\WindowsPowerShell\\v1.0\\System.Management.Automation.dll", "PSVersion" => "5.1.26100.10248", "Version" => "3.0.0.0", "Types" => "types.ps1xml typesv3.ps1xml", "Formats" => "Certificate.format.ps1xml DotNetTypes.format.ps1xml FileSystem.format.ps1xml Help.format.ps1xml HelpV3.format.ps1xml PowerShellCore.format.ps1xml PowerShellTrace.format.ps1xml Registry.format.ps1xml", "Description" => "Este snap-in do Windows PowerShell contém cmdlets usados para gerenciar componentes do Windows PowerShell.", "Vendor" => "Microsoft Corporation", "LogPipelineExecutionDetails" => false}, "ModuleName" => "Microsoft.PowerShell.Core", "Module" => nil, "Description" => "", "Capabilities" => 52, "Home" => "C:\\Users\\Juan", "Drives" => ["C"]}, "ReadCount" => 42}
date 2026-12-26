import '../../../core/models/common_network_models.dart';

export '../../../core/models/common_network_models.dart';

enum Flip7CardType {
  number,
  modifier,
  action,
}

enum Flip7ActionKind {
  freeze,
  flipThree,
  secondChance,
}

extension Flip7ActionKindX on Flip7ActionKind {
  String get id => name;

  String get displayName {
    switch (this) {
      case Flip7ActionKind.freeze:
        return 'Freeze (Congelar)';
      case Flip7ActionKind.flipThree:
        return 'Flip Three (Virar 3)';
      case Flip7ActionKind.secondChance:
        return 'Second Chance (2ª Chance)';
    }
  }

  String get shortDescription {
    switch (this) {
      case Flip7ActionKind.freeze:
        return 'Escolha qualquer jogador ativo (ou você mesmo): ele trava seus pontos atuais e sai da rodada.';
      case Flip7ActionKind.flipThree:
        return 'Escolha qualquer jogador ativo (ou você mesmo): ele precisa virar as próximas 3 cartas uma de cada vez.';
      case Flip7ActionKind.secondChance:
        return 'Escudo contra 1 número repetido! Limite de 1 por jogador; se já tiver, entregue a outro jogador ativo sem escudo.';
    }
  }

  static Flip7ActionKind fromId(String id) {
    return Flip7ActionKind.values.firstWhere(
      (e) => e.name == id,
      orElse: () => Flip7ActionKind.freeze,
    );
  }
}

class Flip7Card {
  final String id;
  final Flip7CardType type;
  final int? numberValue; // 0..12
  final int? bonusValue; // 2, 4, 6, 8, 10
  final bool isDouble; // x2
  final Flip7ActionKind? actionKind;
  final String assetPath;

  const Flip7Card({
    required this.id,
    required this.type,
    this.numberValue,
    this.bonusValue,
    this.isDouble = false,
    this.actionKind,
    required this.assetPath,
  });

  String get displayName {
    switch (type) {
      case Flip7CardType.number:
        return 'Número $numberValue';
      case Flip7CardType.modifier:
        return isDouble ? 'Multiplicador ×2' : 'Bônus +$bonusValue';
      case Flip7CardType.action:
        return actionKind?.displayName ?? 'Ação';
    }
  }

  String get shortBadge {
    switch (type) {
      case Flip7CardType.number:
        return '$numberValue';
      case Flip7CardType.modifier:
        return isDouble ? '×2' : '+$bonusValue';
      case Flip7CardType.action:
        switch (actionKind) {
          case Flip7ActionKind.freeze:
            return 'FREEZE';
          case Flip7ActionKind.flipThree:
            return 'FLIP 3';
          case Flip7ActionKind.secondChance:
            return '2ª CHANCE';
          case null:
            return 'AÇÃO';
        }
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'numberValue': numberValue,
        'bonusValue': bonusValue,
        'isDouble': isDouble,
        'actionKind': actionKind?.id,
        'assetPath': assetPath,
      };

  factory Flip7Card.fromJson(Map<String, dynamic> json) => Flip7Card(
        id: json['id'] as String,
        type: Flip7CardType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => Flip7CardType.number,
        ),
        numberValue: (json['numberValue'] as num?)?.toInt(),
        bonusValue: (json['bonusValue'] as num?)?.toInt(),
        isDouble: json['isDouble'] as bool? ?? false,
        actionKind: json['actionKind'] != null
            ? Flip7ActionKindX.fromId(json['actionKind'] as String)
            : null,
        assetPath: json['assetPath'] as String,
      );
}

enum Flip7PlayerStatus {
  active,
  stayed,
  frozen,
  busted,
}

extension Flip7PlayerStatusX on Flip7PlayerStatus {
  String get label {
    switch (this) {
      case Flip7PlayerStatus.active:
        return 'Ativo';
      case Flip7PlayerStatus.stayed:
        return 'Parou';
      case Flip7PlayerStatus.frozen:
        return 'Congelado';
      case Flip7PlayerStatus.busted:
        return 'Estourou';
    }
  }
}

enum Flip7Phase {
  lobby,
  initialDeal,
  playerTurn,
  flipThreeDraw,
  resolveAction,
  roundSummary,
  gameOver,
}

class Flip7PendingAction {
  final Flip7Card card;
  final String ownerPlayerId;
  final Flip7ActionKind actionKind;

  const Flip7PendingAction({
    required this.card,
    required this.ownerPlayerId,
    required this.actionKind,
  });

  Map<String, dynamic> toJson() => {
        'card': card.toJson(),
        'ownerPlayerId': ownerPlayerId,
        'actionKind': actionKind.id,
      };

  factory Flip7PendingAction.fromJson(Map<String, dynamic> json) =>
      Flip7PendingAction(
        card: Flip7Card.fromJson(json['card'] as Map<String, dynamic>),
        ownerPlayerId: json['ownerPlayerId'] as String,
        actionKind: Flip7ActionKindX.fromId(json['actionKind'] as String),
      );
}

class Flip7Player {
  final String id;
  final String name;
  final bool isHost;
  final bool isBot;
  final bool isConnected;
  final bool isMuted;

  final int totalScore;
  final List<int> roundScores;
  final int lastRoundScore;
  final Flip7PlayerStatus status;

  final List<Flip7Card> numberCards;
  final List<Flip7Card> modifierCards;
  final Flip7Card? secondChanceCard;
  final List<Flip7Card> actionCards;
  final Flip7Card? bustedCard;
  final int flipThreeRemaining;

  const Flip7Player({
    required this.id,
    required this.name,
    this.isHost = false,
    this.isBot = false,
    this.isConnected = true,
    this.isMuted = false,
    this.totalScore = 0,
    this.roundScores = const [],
    this.lastRoundScore = 0,
    this.status = Flip7PlayerStatus.active,
    this.numberCards = const [],
    this.modifierCards = const [],
    this.secondChanceCard,
    this.actionCards = const [],
    this.bustedCard,
    this.flipThreeRemaining = 0,
  });

  bool get hasSecondChance => secondChanceCard != null;
  bool get isActive => status == Flip7PlayerStatus.active;
  bool get hasAnyTableCard =>
      numberCards.isNotEmpty || modifierCards.isNotEmpty;

  /// Ordem oficial de cálculo (Pág. 10 do Livro de Regras):
  /// 1) Soma dos Números -> 2) ×2 (se tiver) -> 3) Soma de +2..+10 -> 4) +15 (se 7 números únicos).
  int computeRoundScore() {
    if (status == Flip7PlayerStatus.busted) return 0;
    int sumNumbers = numberCards.fold(0, (s, c) => s + (c.numberValue ?? 0));
    if (modifierCards.any((c) => c.isDouble)) {
      sumNumbers *= 2;
    }
    final sumPlus = modifierCards
        .where((c) => !c.isDouble)
        .fold(0, (s, c) => s + (c.bonusValue ?? 0));
    final bonusFlip7 = numberCards.length >= 7 ? 15 : 0;
    return sumNumbers + sumPlus + bonusFlip7;
  }

  List<Flip7Card> get allTableCards => [
        ...numberCards,
        ...modifierCards,
        if (secondChanceCard != null) secondChanceCard!,
        ...actionCards,
        if (bustedCard != null) bustedCard!,
      ];

  Flip7Player copyWith({
    String? id,
    String? name,
    bool? isHost,
    bool? isBot,
    bool? isConnected,
    bool? isMuted,
    int? totalScore,
    List<int>? roundScores,
    int? lastRoundScore,
    Flip7PlayerStatus? status,
    List<Flip7Card>? numberCards,
    List<Flip7Card>? modifierCards,
    Flip7Card? secondChanceCard,
    bool clearSecondChance = false,
    List<Flip7Card>? actionCards,
    Flip7Card? bustedCard,
    bool clearBustedCard = false,
    int? flipThreeRemaining,
  }) {
    return Flip7Player(
      id: id ?? this.id,
      name: name ?? this.name,
      isHost: isHost ?? this.isHost,
      isBot: isBot ?? this.isBot,
      isConnected: isConnected ?? this.isConnected,
      isMuted: isMuted ?? this.isMuted,
      totalScore: totalScore ?? this.totalScore,
      roundScores: roundScores ?? this.roundScores,
      lastRoundScore: lastRoundScore ?? this.lastRoundScore,
      status: status ?? this.status,
      numberCards: numberCards ?? this.numberCards,
      modifierCards: modifierCards ?? this.modifierCards,
      secondChanceCard: clearSecondChance
          ? null
          : (secondChanceCard ?? this.secondChanceCard),
      actionCards: actionCards ?? this.actionCards,
      bustedCard: clearBustedCard ? null : (bustedCard ?? this.bustedCard),
      flipThreeRemaining: flipThreeRemaining ?? this.flipThreeRemaining,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isHost': isHost,
        'isBot': isBot,
        'isConnected': isConnected,
        'isMuted': isMuted,
        'totalScore': totalScore,
        'roundScores': roundScores,
        'lastRoundScore': lastRoundScore,
        'status': status.name,
        'numberCards': numberCards.map((c) => c.toJson()).toList(),
        'modifierCards': modifierCards.map((c) => c.toJson()).toList(),
        'secondChanceCard': secondChanceCard?.toJson(),
        'actionCards': actionCards.map((c) => c.toJson()).toList(),
        'bustedCard': bustedCard?.toJson(),
        'flipThreeRemaining': flipThreeRemaining,
      };

  factory Flip7Player.fromJson(Map<String, dynamic> json) => Flip7Player(
        id: json['id'] as String,
        name: json['name'] as String,
        isHost: json['isHost'] as bool? ?? false,
        isBot: json['isBot'] as bool? ?? false,
        isConnected: json['isConnected'] as bool? ?? true,
        isMuted: json['isMuted'] as bool? ?? false,
        totalScore: (json['totalScore'] as num?)?.toInt() ?? 0,
        roundScores: (json['roundScores'] as List<dynamic>? ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        lastRoundScore: (json['lastRoundScore'] as num?)?.toInt() ?? 0,
        status: Flip7PlayerStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => Flip7PlayerStatus.active,
        ),
        numberCards: (json['numberCards'] as List<dynamic>? ?? const [])
            .map((e) => Flip7Card.fromJson(e as Map<String, dynamic>))
            .toList(),
        modifierCards: (json['modifierCards'] as List<dynamic>? ?? const [])
            .map((e) => Flip7Card.fromJson(e as Map<String, dynamic>))
            .toList(),
        secondChanceCard: json['secondChanceCard'] != null
            ? Flip7Card.fromJson(
                json['secondChanceCard'] as Map<String, dynamic>)
            : null,
        actionCards: (json['actionCards'] as List<dynamic>? ?? const [])
            .map((e) => Flip7Card.fromJson(e as Map<String, dynamic>))
            .toList(),
        bustedCard: json['bustedCard'] != null
            ? Flip7Card.fromJson(json['bustedCard'] as Map<String, dynamic>)
            : null,
        flipThreeRemaining:
            (json['flipThreeRemaining'] as num?)?.toInt() ?? 0,
      );
}

class Flip7LogEntry {
  final String id;
  final String text;
  final int timestampMs;

  const Flip7LogEntry({
    required this.id,
    required this.text,
    required this.timestampMs,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'timestampMs': timestampMs,
      };

  factory Flip7LogEntry.fromJson(Map<String, dynamic> json) => Flip7LogEntry(
        id: json['id'] as String,
        text: json['text'] as String,
        timestampMs: (json['timestampMs'] as num).toInt(),
      );
}

class Flip7State {
  final String roomCode;
  final String roomName;
  final String hostIp;
  final int hostPort;
  final NetworkConnectionType connectionType;
  final int targetPlayerCount;

  final Flip7Phase phase;
  final int round;
  final int targetScore;
  final int dealerIndex;
  final int currentPlayerIndex;

  final List<String> initialDealQueue;
  final String? flipThreeTargetId;
  final bool resumeToInitialDeal;
  final int? returnTurnIndex;
  final List<Flip7PendingAction> pendingActionQueue;

  final List<Flip7Card> deck; // Completo apenas no servidor
  final int deckCount;
  final List<Flip7Card> discardPile; // Completo apenas no servidor
  final int discardCount;
  final Flip7Card? lastDrawnCard;

  final List<Flip7Player> players;
  final String? flip7WinnerPlayerId;
  final String? lastWinnerId;
  final List<String> winnerIds;
  final String? lastAnnouncement;
  final List<Flip7LogEntry> logs;

  const Flip7State({
    required this.roomCode,
    required this.roomName,
    required this.hostIp,
    required this.hostPort,
    required this.connectionType,
    required this.targetPlayerCount,
    this.phase = Flip7Phase.lobby,
    this.round = 1,
    this.targetScore = 200,
    this.dealerIndex = 0,
    this.currentPlayerIndex = 0,
    this.initialDealQueue = const [],
    this.flipThreeTargetId,
    this.resumeToInitialDeal = false,
    this.returnTurnIndex,
    this.pendingActionQueue = const [],
    this.deck = const [],
    this.deckCount = 0,
    this.discardPile = const [],
    this.discardCount = 0,
    this.lastDrawnCard,
    this.players = const [],
    this.flip7WinnerPlayerId,
    this.lastWinnerId,
    this.winnerIds = const [],
    this.lastAnnouncement,
    this.logs = const [],
  });

  Flip7Player? get currentPlayer {
    if (players.isEmpty ||
        currentPlayerIndex < 0 ||
        currentPlayerIndex >= players.length) {
      return null;
    }
    return players[currentPlayerIndex];
  }

  Flip7Player? get dealerPlayer {
    if (players.isEmpty || dealerIndex < 0 || dealerIndex >= players.length) {
      return null;
    }
    return players[dealerIndex];
  }

  Flip7Player? playerById(String? id) {
    if (id == null) return null;
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<Flip7Player> get activePlayers =>
      players.where((p) => p.isActive).toList();

  Flip7PendingAction? get activePendingAction =>
      pendingActionQueue.isNotEmpty ? pendingActionQueue.first : null;

  /// ID do jogador que atualmente precisa clicar no baralho para virar uma carta.
  String? get expectedDrawerPlayerId {
    switch (phase) {
      case Flip7Phase.initialDeal:
        return initialDealQueue.isNotEmpty ? initialDealQueue.first : null;
      case Flip7Phase.playerTurn:
        return currentPlayer?.id;
      case Flip7Phase.flipThreeDraw:
        return flipThreeTargetId;
      case Flip7Phase.lobby:
      case Flip7Phase.resolveAction:
      case Flip7Phase.roundSummary:
      case Flip7Phase.gameOver:
        return null;
    }
  }

  Flip7State copyWith({
    String? roomCode,
    String? roomName,
    String? hostIp,
    int? hostPort,
    NetworkConnectionType? connectionType,
    int? targetPlayerCount,
    Flip7Phase? phase,
    int? round,
    int? targetScore,
    int? dealerIndex,
    int? currentPlayerIndex,
    List<String>? initialDealQueue,
    String? flipThreeTargetId,
    bool clearFlipThreeTarget = false,
    bool? resumeToInitialDeal,
    int? returnTurnIndex,
    bool clearReturnTurnIndex = false,
    List<Flip7PendingAction>? pendingActionQueue,
    List<Flip7Card>? deck,
    int? deckCount,
    List<Flip7Card>? discardPile,
    int? discardCount,
    Flip7Card? lastDrawnCard,
    bool clearLastDrawnCard = false,
    List<Flip7Player>? players,
    String? flip7WinnerPlayerId,
    bool clearFlip7Winner = false,
    String? lastWinnerId,
    List<String>? winnerIds,
    String? lastAnnouncement,
    List<Flip7LogEntry>? logs,
  }) {
    final nextDeck = deck ?? this.deck;
    final nextDiscard = discardPile ?? this.discardPile;
    return Flip7State(
      roomCode: roomCode ?? this.roomCode,
      roomName: roomName ?? this.roomName,
      hostIp: hostIp ?? this.hostIp,
      hostPort: hostPort ?? this.hostPort,
      connectionType: connectionType ?? this.connectionType,
      targetPlayerCount: targetPlayerCount ?? this.targetPlayerCount,
      phase: phase ?? this.phase,
      round: round ?? this.round,
      targetScore: targetScore ?? this.targetScore,
      dealerIndex: dealerIndex ?? this.dealerIndex,
      currentPlayerIndex: currentPlayerIndex ?? this.currentPlayerIndex,
      initialDealQueue: initialDealQueue ?? this.initialDealQueue,
      flipThreeTargetId: clearFlipThreeTarget
          ? null
          : (flipThreeTargetId ?? this.flipThreeTargetId),
      resumeToInitialDeal: resumeToInitialDeal ?? this.resumeToInitialDeal,
      returnTurnIndex: clearReturnTurnIndex
          ? null
          : (returnTurnIndex ?? this.returnTurnIndex),
      pendingActionQueue: pendingActionQueue ?? this.pendingActionQueue,
      deck: nextDeck,
      deckCount: deckCount ?? nextDeck.length,
      discardPile: nextDiscard,
      discardCount: discardCount ?? nextDiscard.length,
      lastDrawnCard:
          clearLastDrawnCard ? null : (lastDrawnCard ?? this.lastDrawnCard),
      players: players ?? this.players,
      flip7WinnerPlayerId: clearFlip7Winner
          ? null
          : (flip7WinnerPlayerId ?? this.flip7WinnerPlayerId),
      lastWinnerId: lastWinnerId ?? this.lastWinnerId,
      winnerIds: winnerIds ?? this.winnerIds,
      lastAnnouncement: lastAnnouncement ?? this.lastAnnouncement,
      logs: logs ?? this.logs,
    );
  }

  /// No Flip 7 todas as cartas na mesa são abertas; apenas o monte e descarte são protegidos.
  Flip7State forPlayer(String viewerId) {
    return Flip7State(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: targetPlayerCount,
      phase: phase,
      round: round,
      targetScore: targetScore,
      dealerIndex: dealerIndex,
      currentPlayerIndex: currentPlayerIndex,
      initialDealQueue: initialDealQueue,
      flipThreeTargetId: flipThreeTargetId,
      resumeToInitialDeal: resumeToInitialDeal,
      returnTurnIndex: returnTurnIndex,
      pendingActionQueue: pendingActionQueue,
      deck: const [],
      deckCount: deck.isNotEmpty ? deck.length : deckCount,
      discardPile: const [],
      discardCount: discardPile.isNotEmpty ? discardPile.length : discardCount,
      lastDrawnCard: lastDrawnCard,
      players: players,
      flip7WinnerPlayerId: flip7WinnerPlayerId,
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
        'targetScore': targetScore,
        'dealerIndex': dealerIndex,
        'currentPlayerIndex': currentPlayerIndex,
        'initialDealQueue': initialDealQueue,
        'flipThreeTargetId': flipThreeTargetId,
        'resumeToInitialDeal': resumeToInitialDeal,
        'returnTurnIndex': returnTurnIndex,
        'pendingActionQueue':
            pendingActionQueue.map((a) => a.toJson()).toList(),
        'deckCount': deckCount,
        'discardCount': discardCount,
        'lastDrawnCard': lastDrawnCard?.toJson(),
        'players': players.map((p) => p.toJson()).toList(),
        'flip7WinnerPlayerId': flip7WinnerPlayerId,
        'lastWinnerId': lastWinnerId,
        'winnerIds': winnerIds,
        'lastAnnouncement': lastAnnouncement,
        'logs': logs.map((l) => l.toJson()).toList(),
      };

  factory Flip7State.fromJson(Map<String, dynamic> json) => Flip7State(
        roomCode: json['roomCode'] as String? ?? '----',
        roomName: json['roomName'] as String? ?? 'Mesa Flip 7',
        hostIp: json['hostIp'] as String? ?? '127.0.0.1',
        hostPort: (json['hostPort'] as num?)?.toInt() ?? 4550,
        connectionType: NetworkConnectionType.values.firstWhere(
          (e) => e.name == json['connectionType'],
          orElse: () => NetworkConnectionType.wifi,
        ),
        targetPlayerCount: (json['targetPlayerCount'] as num?)?.toInt() ?? 4,
        phase: Flip7Phase.values.firstWhere(
          (e) => e.name == json['phase'],
          orElse: () => Flip7Phase.lobby,
        ),
        round: (json['round'] as num?)?.toInt() ?? 1,
        targetScore: (json['targetScore'] as num?)?.toInt() ?? 200,
        dealerIndex: (json['dealerIndex'] as num?)?.toInt() ?? 0,
        currentPlayerIndex: (json['currentPlayerIndex'] as num?)?.toInt() ?? 0,
        initialDealQueue:
            (json['initialDealQueue'] as List<dynamic>? ?? const [])
                .map((e) => e as String)
                .toList(),
        flipThreeTargetId: json['flipThreeTargetId'] as String?,
        resumeToInitialDeal: json['resumeToInitialDeal'] as bool? ?? false,
        returnTurnIndex: (json['returnTurnIndex'] as num?)?.toInt(),
        pendingActionQueue:
            (json['pendingActionQueue'] as List<dynamic>? ?? const [])
                .map((e) =>
                    Flip7PendingAction.fromJson(e as Map<String, dynamic>))
                .toList(),
        deckCount: (json['deckCount'] as num?)?.toInt() ?? 0,
        discardCount: (json['discardCount'] as num?)?.toInt() ?? 0,
        lastDrawnCard: json['lastDrawnCard'] != null
            ? Flip7Card.fromJson(
                json['lastDrawnCard'] as Map<String, dynamic>)
            : null,
        players: (json['players'] as List<dynamic>? ?? const [])
            .map((e) => Flip7Player.fromJson(e as Map<String, dynamic>))
            .toList(),
        flip7WinnerPlayerId: json['flip7WinnerPlayerId'] as String?,
        lastWinnerId: json['lastWinnerId'] as String?,
        winnerIds: (json['winnerIds'] as List<dynamic>? ?? const [])
            .map((e) => e as String)
            .toList(),
        lastAnnouncement: json['lastAnnouncement'] as String?,
        logs: (json['logs'] as List<dynamic>? ?? const [])
            .map((e) => Flip7LogEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
