import '../../../core/models/common_network_models.dart';

export '../../../core/models/common_network_models.dart';

enum CoupCharacter {
  duque,
  capitao,
  assassino,
  condessa,
  embaixador,
  inquisidor,
}

extension CoupCharacterX on CoupCharacter {
  String get id => name;

  String get displayName {
    switch (this) {
      case CoupCharacter.duque:
        return 'Duque';
      case CoupCharacter.capitao:
        return 'Capitão';
      case CoupCharacter.assassino:
        return 'Assassino';
      case CoupCharacter.condessa:
        return 'Condessa';
      case CoupCharacter.embaixador:
        return 'Embaixador';
      case CoupCharacter.inquisidor:
        return 'Inquisidor';
    }
  }

  String get assetPath {
    switch (this) {
      case CoupCharacter.duque:
        return 'assets/games/coup/characters/duque.png';
      case CoupCharacter.capitao:
        return 'assets/games/coup/characters/capitao.png';
      case CoupCharacter.assassino:
        return 'assets/games/coup/characters/assassino.png';
      case CoupCharacter.condessa:
        return 'assets/games/coup/characters/condessa.png';
      case CoupCharacter.embaixador:
        return 'assets/games/coup/characters/embaixador.png';
      case CoupCharacter.inquisidor:
        return 'assets/games/coup/characters/inquisidor.png';
    }
  }

  String get abilitySummary {
    switch (this) {
      case CoupCharacter.duque:
        return 'Taxas: receba 3 moedas. Também bloqueia Ajuda Externa.';
      case CoupCharacter.capitao:
        return 'Extorquir: pegue 2 moedas de outro jogador. Também bloqueia Extorquir.';
      case CoupCharacter.assassino:
        return 'Assassinar: pague 3 moedas e escolha um jogador para perder 1 influência.';
      case CoupCharacter.condessa:
        return 'Bloqueia o Assassino (não pode ser bloqueada).';
      case CoupCharacter.embaixador:
        return 'Trocar: compre 2 cartas e devolva 2 ao Baralho da Corte. Também bloqueia Extorquir.';
      case CoupCharacter.inquisidor:
        return 'Trocar (1 carta) ou Investigar (olhar 1 carta de outro jogador e forçar ou não a troca). Também bloqueia Extorquir.';
    }
  }

  static CoupCharacter fromId(String id) {
    return CoupCharacter.values.firstWhere(
      (c) => c.name == id,
      orElse: () => CoupCharacter.duque,
    );
  }
}

enum CoupDeckMode {
  allSix,
  classicAmbassador,
  reformationInquisitor,
}

extension CoupDeckModeX on CoupDeckMode {
  String get label {
    switch (this) {
      case CoupDeckMode.allSix:
        return 'Corte Completa (6 personagens)';
      case CoupDeckMode.classicAmbassador:
        return 'Clássico (5 com Embaixador)';
      case CoupDeckMode.reformationInquisitor:
        return 'Reforma (5 com Inquisidor)';
    }
  }

  List<CoupCharacter> get activeCharacters {
    switch (this) {
      case CoupDeckMode.allSix:
        return const [
          CoupCharacter.duque,
          CoupCharacter.capitao,
          CoupCharacter.assassino,
          CoupCharacter.condessa,
          CoupCharacter.embaixador,
          CoupCharacter.inquisidor,
        ];
      case CoupDeckMode.classicAmbassador:
        return const [
          CoupCharacter.duque,
          CoupCharacter.capitao,
          CoupCharacter.assassino,
          CoupCharacter.condessa,
          CoupCharacter.embaixador,
        ];
      case CoupDeckMode.reformationInquisitor:
        return const [
          CoupCharacter.duque,
          CoupCharacter.capitao,
          CoupCharacter.assassino,
          CoupCharacter.condessa,
          CoupCharacter.inquisidor,
        ];
    }
  }
}

enum CoupActionType {
  income,
  foreignAid,
  coup,
  tax,
  steal,
  assassinate,
  exchangeAmbassador,
  exchangeInquisitor,
  examineInquisitor,
}

extension CoupActionTypeX on CoupActionType {
  String get label {
    switch (this) {
      case CoupActionType.income:
        return 'Renda (+1 moeda)';
      case CoupActionType.foreignAid:
        return 'Ajuda Externa (+2 moedas)';
      case CoupActionType.coup:
        return 'Golpe de Estado (7 moedas)';
      case CoupActionType.tax:
        return 'Taxas • Duque (+3 moedas)';
      case CoupActionType.steal:
        return 'Extorquir • Capitão (+2 moedas)';
      case CoupActionType.assassinate:
        return 'Assassinar • Assassino (3 moedas)';
      case CoupActionType.exchangeAmbassador:
        return 'Trocar 2 • Embaixador';
      case CoupActionType.exchangeInquisitor:
        return 'Trocar 1 • Inquisidor';
      case CoupActionType.examineInquisitor:
        return 'Investigar • Inquisidor';
    }
  }

  CoupCharacter? get claimedCharacter {
    switch (this) {
      case CoupActionType.tax:
        return CoupCharacter.duque;
      case CoupActionType.steal:
        return CoupCharacter.capitao;
      case CoupActionType.assassinate:
        return CoupCharacter.assassino;
      case CoupActionType.exchangeAmbassador:
        return CoupCharacter.embaixador;
      case CoupActionType.exchangeInquisitor:
      case CoupActionType.examineInquisitor:
        return CoupCharacter.inquisidor;
      case CoupActionType.income:
      case CoupActionType.foreignAid:
      case CoupActionType.coup:
        return null;
    }
  }

  bool get needsTarget =>
      this == CoupActionType.coup ||
      this == CoupActionType.steal ||
      this == CoupActionType.assassinate ||
      this == CoupActionType.examineInquisitor;

  bool get isChallengeable => claimedCharacter != null;

  bool get isBlockable =>
      this == CoupActionType.foreignAid ||
      this == CoupActionType.steal ||
      this == CoupActionType.assassinate;

  List<CoupCharacter> validBlockers(CoupDeckMode deckMode) {
    final active = deckMode.activeCharacters;
    switch (this) {
      case CoupActionType.foreignAid:
        return [CoupCharacter.duque].where(active.contains).toList();
      case CoupActionType.steal:
        return [
          CoupCharacter.capitao,
          CoupCharacter.embaixador,
          CoupCharacter.inquisidor,
        ].where(active.contains).toList();
      case CoupActionType.assassinate:
        return [CoupCharacter.condessa].where(active.contains).toList();
      default:
        return const [];
    }
  }
}

enum CoupPhase {
  lobby,
  awaitingAction,
  awaitingActionResponse,
  awaitingBlockResponse,
  awaitingCourtDraw,
  awaitingInfluenceLoss,
  awaitingExchange,
  awaitingExamineTargetPick,
  awaitingExamineDecision,
  gameOver,
}

enum CoupDrawPurpose {
  exchangeAmbassador,
  exchangeInquisitor,
  challengeReplacement,
  inquisitorForcedSwap,
}

enum CoupLossReason {
  actionChallengeFailed,
  actionChallengeWonAgainstActor,
  blockChallengeFailed,
  blockChallengeWonAgainstBlocker,
  assassination,
}

class CoupInfluenceCard {
  final String id;
  final CoupCharacter? character; // Null quando oculta para outro jogador
  final bool isRevealed;

  const CoupInfluenceCard({
    required this.id,
    required this.character,
    this.isRevealed = false,
  });

  CoupInfluenceCard copyWith({
    String? id,
    CoupCharacter? character,
    bool clearCharacter = false,
    bool? isRevealed,
  }) {
    return CoupInfluenceCard(
      id: id ?? this.id,
      character: clearCharacter ? null : (character ?? this.character),
      isRevealed: isRevealed ?? this.isRevealed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'character': character?.id,
        'isRevealed': isRevealed,
      };

  factory CoupInfluenceCard.fromJson(Map<String, dynamic> json) =>
      CoupInfluenceCard(
        id: json['id'] as String,
        character: json['character'] != null
            ? CoupCharacterX.fromId(json['character'] as String)
            : null,
        isRevealed: json['isRevealed'] as bool? ?? false,
      );
}

class CoupPlayer {
  final String id;
  final String name;
  final bool isHost;
  final bool isBot;
  final bool isConnected;
  final bool isMuted;
  final int coins;
  final List<CoupInfluenceCard> cards;

  const CoupPlayer({
    required this.id,
    required this.name,
    this.isHost = false,
    this.isBot = false,
    this.isConnected = true,
    this.isMuted = false,
    this.coins = 2,
    this.cards = const [],
  });

  int get aliveInfluenceCount => cards.where((c) => !c.isRevealed).length;
  bool get isAlive => aliveInfluenceCount > 0;

  CoupPlayer copyWith({
    String? id,
    String? name,
    bool? isHost,
    bool? isBot,
    bool? isConnected,
    bool? isMuted,
    int? coins,
    List<CoupInfluenceCard>? cards,
  }) {
    return CoupPlayer(
      id: id ?? this.id,
      name: name ?? this.name,
      isHost: isHost ?? this.isHost,
      isBot: isBot ?? this.isBot,
      isConnected: isConnected ?? this.isConnected,
      isMuted: isMuted ?? this.isMuted,
      coins: coins ?? this.coins,
      cards: cards ?? this.cards,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isHost': isHost,
        'isBot': isBot,
        'isConnected': isConnected,
        'isMuted': isMuted,
        'coins': coins,
        'cards': cards.map((c) => c.toJson()).toList(),
      };

  factory CoupPlayer.fromJson(Map<String, dynamic> json) => CoupPlayer(
        id: json['id'] as String,
        name: json['name'] as String,
        isHost: json['isHost'] as bool? ?? false,
        isBot: json['isBot'] as bool? ?? false,
        isConnected: json['isConnected'] as bool? ?? true,
        isMuted: json['isMuted'] as bool? ?? false,
        coins: (json['coins'] as num?)?.toInt() ?? 0,
        cards: (json['cards'] as List<dynamic>? ?? const [])
            .map((e) => CoupInfluenceCard.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class CoupPendingAction {
  final CoupActionType type;
  final String actorId;
  final String? targetId;
  final CoupCharacter? guessedCharacter; // Para Golpe de Estado customizado
  final List<String> passedPlayerIds;

  final String? blockerId;
  final CoupCharacter? blockerCharacter;
  final List<String> blockPassedPlayerIds;

  /// Para perda de influência pendente.
  final String? influenceLossPlayerId;
  final CoupLossReason? lossReason;
  final bool resumeActionAfterLoss;
  final bool allowBlockAfterLoss;

  /// Para Embaixador (2 cartas) e Inquisidor Trocar (1 carta).
  final List<CoupInfluenceCard> exchangePoolCards;
  final int exchangeReturnCount;

  /// Para Inquisidor Investigar.
  final String? examinedCardId;
  final CoupCharacter? examinedCardCharacter;

  /// Para compra manual no Baralho da Corte (`CoupPhase.awaitingCourtDraw`).
  final String? drawPlayerId;
  final int drawCount;
  final CoupDrawPurpose? drawPurpose;
  final String? drawReplaceCardId;
  final String? drawAfterVictimId;
  final CoupLossReason? drawAfterLossReason;
  final bool drawAfterResumeAction;
  final bool drawAfterAllowBlock;

  const CoupPendingAction({
    required this.type,
    required this.actorId,
    this.targetId,
    this.guessedCharacter,
    this.passedPlayerIds = const [],
    this.blockerId,
    this.blockerCharacter,
    this.blockPassedPlayerIds = const [],
    this.influenceLossPlayerId,
    this.lossReason,
    this.resumeActionAfterLoss = false,
    this.allowBlockAfterLoss = false,
    this.exchangePoolCards = const [],
    this.exchangeReturnCount = 0,
    this.examinedCardId,
    this.examinedCardCharacter,
    this.drawPlayerId,
    this.drawCount = 0,
    this.drawPurpose,
    this.drawReplaceCardId,
    this.drawAfterVictimId,
    this.drawAfterLossReason,
    this.drawAfterResumeAction = false,
    this.drawAfterAllowBlock = false,
  });

  CoupPendingAction copyWith({
    CoupActionType? type,
    String? actorId,
    String? targetId,
    CoupCharacter? guessedCharacter,
    List<String>? passedPlayerIds,
    String? blockerId,
    bool clearBlocker = false,
    CoupCharacter? blockerCharacter,
    List<String>? blockPassedPlayerIds,
    String? influenceLossPlayerId,
    bool clearInfluenceLoss = false,
    CoupLossReason? lossReason,
    bool? resumeActionAfterLoss,
    bool? allowBlockAfterLoss,
    List<CoupInfluenceCard>? exchangePoolCards,
    int? exchangeReturnCount,
    String? examinedCardId,
    CoupCharacter? examinedCardCharacter,
    String? drawPlayerId,
    int? drawCount,
    CoupDrawPurpose? drawPurpose,
    String? drawReplaceCardId,
    String? drawAfterVictimId,
    CoupLossReason? drawAfterLossReason,
    bool? drawAfterResumeAction,
    bool? drawAfterAllowBlock,
    bool clearDraw = false,
  }) {
    return CoupPendingAction(
      type: type ?? this.type,
      actorId: actorId ?? this.actorId,
      targetId: targetId ?? this.targetId,
      guessedCharacter: guessedCharacter ?? this.guessedCharacter,
      passedPlayerIds: passedPlayerIds ?? this.passedPlayerIds,
      blockerId: clearBlocker ? null : (blockerId ?? this.blockerId),
      blockerCharacter:
          clearBlocker ? null : (blockerCharacter ?? this.blockerCharacter),
      blockPassedPlayerIds: blockPassedPlayerIds ?? this.blockPassedPlayerIds,
      influenceLossPlayerId: clearInfluenceLoss
          ? null
          : (influenceLossPlayerId ?? this.influenceLossPlayerId),
      lossReason: clearInfluenceLoss ? null : (lossReason ?? this.lossReason),
      resumeActionAfterLoss:
          resumeActionAfterLoss ?? this.resumeActionAfterLoss,
      allowBlockAfterLoss: allowBlockAfterLoss ?? this.allowBlockAfterLoss,
      exchangePoolCards: exchangePoolCards ?? this.exchangePoolCards,
      exchangeReturnCount: exchangeReturnCount ?? this.exchangeReturnCount,
      examinedCardId: examinedCardId ?? this.examinedCardId,
      examinedCardCharacter:
          examinedCardCharacter ?? this.examinedCardCharacter,
      drawPlayerId: clearDraw ? null : (drawPlayerId ?? this.drawPlayerId),
      drawCount: clearDraw ? 0 : (drawCount ?? this.drawCount),
      drawPurpose: clearDraw ? null : (drawPurpose ?? this.drawPurpose),
      drawReplaceCardId:
          clearDraw ? null : (drawReplaceCardId ?? this.drawReplaceCardId),
      drawAfterVictimId:
          clearDraw ? null : (drawAfterVictimId ?? this.drawAfterVictimId),
      drawAfterLossReason:
          clearDraw ? null : (drawAfterLossReason ?? this.drawAfterLossReason),
      drawAfterResumeAction: clearDraw
          ? false
          : (drawAfterResumeAction ?? this.drawAfterResumeAction),
      drawAfterAllowBlock: clearDraw
          ? false
          : (drawAfterAllowBlock ?? this.drawAfterAllowBlock),
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'actorId': actorId,
        'targetId': targetId,
        'guessedCharacter': guessedCharacter?.id,
        'passedPlayerIds': passedPlayerIds,
        'blockerId': blockerId,
        'blockerCharacter': blockerCharacter?.id,
        'blockPassedPlayerIds': blockPassedPlayerIds,
        'influenceLossPlayerId': influenceLossPlayerId,
        'lossReason': lossReason?.name,
        'resumeActionAfterLoss': resumeActionAfterLoss,
        'allowBlockAfterLoss': allowBlockAfterLoss,
        'exchangePoolCards': exchangePoolCards.map((c) => c.toJson()).toList(),
        'exchangeReturnCount': exchangeReturnCount,
        'examinedCardId': examinedCardId,
        'examinedCardCharacter': examinedCardCharacter?.id,
        'drawPlayerId': drawPlayerId,
        'drawCount': drawCount,
        'drawPurpose': drawPurpose?.name,
        'drawReplaceCardId': drawReplaceCardId,
        'drawAfterVictimId': drawAfterVictimId,
        'drawAfterLossReason': drawAfterLossReason?.name,
        'drawAfterResumeAction': drawAfterResumeAction,
        'drawAfterAllowBlock': drawAfterAllowBlock,
      };

  factory CoupPendingAction.fromJson(Map<String, dynamic> json) =>
      CoupPendingAction(
        type: CoupActionType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => CoupActionType.income,
        ),
        actorId: json['actorId'] as String,
        targetId: json['targetId'] as String?,
        guessedCharacter: json['guessedCharacter'] != null
            ? CoupCharacterX.fromId(json['guessedCharacter'] as String)
            : null,
        passedPlayerIds:
            (json['passedPlayerIds'] as List<dynamic>? ?? const [])
                .cast<String>(),
        blockerId: json['blockerId'] as String?,
        blockerCharacter: json['blockerCharacter'] != null
            ? CoupCharacterX.fromId(json['blockerCharacter'] as String)
            : null,
        blockPassedPlayerIds:
            (json['blockPassedPlayerIds'] as List<dynamic>? ?? const [])
                .cast<String>(),
        influenceLossPlayerId: json['influenceLossPlayerId'] as String?,
        lossReason: json['lossReason'] != null
            ? CoupLossReason.values.firstWhere(
                (e) => e.name == json['lossReason'],
                orElse: () => CoupLossReason.assassination,
              )
            : null,
        resumeActionAfterLoss: json['resumeActionAfterLoss'] as bool? ?? false,
        allowBlockAfterLoss: json['allowBlockAfterLoss'] as bool? ?? false,
        exchangePoolCards:
            (json['exchangePoolCards'] as List<dynamic>? ?? const [])
                .map((e) =>
                    CoupInfluenceCard.fromJson(e as Map<String, dynamic>))
                .toList(),
        exchangeReturnCount:
            (json['exchangeReturnCount'] as num?)?.toInt() ?? 0,
        examinedCardId: json['examinedCardId'] as String?,
        examinedCardCharacter: json['examinedCardCharacter'] != null
            ? CoupCharacterX.fromId(json['examinedCardCharacter'] as String)
            : null,
        drawPlayerId: json['drawPlayerId'] as String?,
        drawCount: (json['drawCount'] as num?)?.toInt() ?? 0,
        drawPurpose: json['drawPurpose'] != null
            ? CoupDrawPurpose.values.firstWhere(
                (e) => e.name == json['drawPurpose'],
                orElse: () => CoupDrawPurpose.exchangeAmbassador,
              )
            : null,
        drawReplaceCardId: json['drawReplaceCardId'] as String?,
        drawAfterVictimId: json['drawAfterVictimId'] as String?,
        drawAfterLossReason: json['drawAfterLossReason'] != null
            ? CoupLossReason.values.firstWhere(
                (e) => e.name == json['drawAfterLossReason'],
                orElse: () => CoupLossReason.actionChallengeFailed,
              )
            : null,
        drawAfterResumeAction:
            json['drawAfterResumeAction'] as bool? ?? false,
        drawAfterAllowBlock: json['drawAfterAllowBlock'] as bool? ?? false,
      );
}

class CoupLogEntry {
  final String id;
  final String text;
  final int timestampMs;

  const CoupLogEntry({
    required this.id,
    required this.text,
    required this.timestampMs,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'timestampMs': timestampMs,
      };

  factory CoupLogEntry.fromJson(Map<String, dynamic> json) => CoupLogEntry(
        id: json['id'] as String,
        text: json['text'] as String,
        timestampMs: (json['timestampMs'] as num).toInt(),
      );
}

class CoupState {
  final String roomCode;
  final String roomName;
  final String hostIp;
  final int hostPort;
  final NetworkConnectionType connectionType;
  final int targetPlayerCount;
  final CoupDeckMode deckMode;
  final CoupPhase phase;
  final int turnNumber;

  final List<CoupPlayer> players;
  final int currentTurnIndex;
  final int deckRemainingCount;
  final List<CoupCharacter> courtDeck; // Apenas autoritativo no servidor

  final CoupPendingAction? pendingAction;

  /// Vencedor da partida anterior (começa a próxima partida no sentido horário!).
  final String? lastWinnerId;
  final String? winnerId;
  final String? lastAnnouncement;
  final List<CoupLogEntry> logs;

  const CoupState({
    required this.roomCode,
    required this.roomName,
    required this.hostIp,
    required this.hostPort,
    required this.connectionType,
    required this.targetPlayerCount,
    this.deckMode = CoupDeckMode.allSix,
    this.phase = CoupPhase.lobby,
    this.turnNumber = 0,
    this.players = const [],
    this.currentTurnIndex = 0,
    this.deckRemainingCount = 0,
    this.courtDeck = const [],
    this.pendingAction,
    this.lastWinnerId,
    this.winnerId,
    this.lastAnnouncement,
    this.logs = const [],
  });

  CoupPlayer? get currentTurnPlayer {
    if (players.isEmpty ||
        currentTurnIndex < 0 ||
        currentTurnIndex >= players.length) {
      return null;
    }
    return players[currentTurnIndex];
  }

  CoupPlayer? playerById(String? id) {
    if (id == null) return null;
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<CoupPlayer> get alivePlayers =>
      players.where((p) => p.isAlive).toList();

  CoupState copyWith({
    String? roomCode,
    String? roomName,
    String? hostIp,
    int? hostPort,
    NetworkConnectionType? connectionType,
    int? targetPlayerCount,
    CoupDeckMode? deckMode,
    CoupPhase? phase,
    int? turnNumber,
    List<CoupPlayer>? players,
    int? currentTurnIndex,
    int? deckRemainingCount,
    List<CoupCharacter>? courtDeck,
    CoupPendingAction? pendingAction,
    bool clearPendingAction = false,
    String? lastWinnerId,
    String? winnerId,
    bool clearWinnerId = false,
    String? lastAnnouncement,
    List<CoupLogEntry>? logs,
  }) {
    return CoupState(
      roomCode: roomCode ?? this.roomCode,
      roomName: roomName ?? this.roomName,
      hostIp: hostIp ?? this.hostIp,
      hostPort: hostPort ?? this.hostPort,
      connectionType: connectionType ?? this.connectionType,
      targetPlayerCount: targetPlayerCount ?? this.targetPlayerCount,
      deckMode: deckMode ?? this.deckMode,
      phase: phase ?? this.phase,
      turnNumber: turnNumber ?? this.turnNumber,
      players: players ?? this.players,
      currentTurnIndex: currentTurnIndex ?? this.currentTurnIndex,
      deckRemainingCount: deckRemainingCount ?? this.deckRemainingCount,
      courtDeck: courtDeck ?? this.courtDeck,
      pendingAction:
          clearPendingAction ? null : (pendingAction ?? this.pendingAction),
      lastWinnerId: lastWinnerId ?? this.lastWinnerId,
      winnerId: clearWinnerId ? null : (winnerId ?? this.winnerId),
      lastAnnouncement: lastAnnouncement ?? this.lastAnnouncement,
      logs: logs ?? this.logs,
    );
  }

  /// Filtra segredos por jogador (ninguém vê cartas fechadas de outros jogadores,
  /// exceto o Inquisidor vendo a carta específica durante Investigar!).
  CoupState forPlayer(String viewerId) {
    final revealAll = phase == CoupPhase.gameOver;
    final filteredPlayers = players.map((p) {
      if (revealAll || p.id == viewerId) return p;
      return p.copyWith(
        cards: p.cards
            .map((c) => c.isRevealed ? c : c.copyWith(clearCharacter: true))
            .toList(),
      );
    }).toList();

    CoupPendingAction? filteredPending = pendingAction;
    if (filteredPending != null && !revealAll) {
      if (phase == CoupPhase.awaitingExchange &&
          filteredPending.actorId != viewerId) {
        filteredPending = filteredPending.copyWith(
          exchangePoolCards: const [],
        );
      }
      if (phase == CoupPhase.awaitingExamineDecision &&
          filteredPending.actorId != viewerId &&
          filteredPending.targetId != viewerId) {
        filteredPending = CoupPendingAction(
          type: filteredPending.type,
          actorId: filteredPending.actorId,
          targetId: filteredPending.targetId,
          passedPlayerIds: filteredPending.passedPlayerIds,
          examinedCardId: null,
          examinedCardCharacter: null,
        );
      }
    }

    return CoupState(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: targetPlayerCount,
      deckMode: deckMode,
      phase: phase,
      turnNumber: turnNumber,
      players: filteredPlayers,
      currentTurnIndex: currentTurnIndex,
      deckRemainingCount: courtDeck.isNotEmpty
          ? courtDeck.length
          : deckRemainingCount,
      courtDeck: const [], // Baralho fechado nunca sai do servidor
      pendingAction: filteredPending,
      lastWinnerId: lastWinnerId,
      winnerId: winnerId,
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
        'deckMode': deckMode.name,
        'phase': phase.name,
        'turnNumber': turnNumber,
        'players': players.map((p) => p.toJson()).toList(),
        'currentTurnIndex': currentTurnIndex,
        'deckRemainingCount': deckRemainingCount,
        'pendingAction': pendingAction?.toJson(),
        'lastWinnerId': lastWinnerId,
        'winnerId': winnerId,
        'lastAnnouncement': lastAnnouncement,
        'logs': logs.map((l) => l.toJson()).toList(),
      };

  factory CoupState.fromJson(Map<String, dynamic> json) => CoupState(
        roomCode: json['roomCode'] as String? ?? '----',
        roomName: json['roomName'] as String? ?? 'Corte de Coup',
        hostIp: json['hostIp'] as String? ?? '127.0.0.1',
        hostPort: (json['hostPort'] as num?)?.toInt() ?? 4547,
        connectionType: NetworkConnectionType.values.firstWhere(
          (e) => e.name == json['connectionType'],
          orElse: () => NetworkConnectionType.wifi,
        ),
        targetPlayerCount: (json['targetPlayerCount'] as num?)?.toInt() ?? 6,
        deckMode: CoupDeckMode.values.firstWhere(
          (e) => e.name == json['deckMode'],
          orElse: () => CoupDeckMode.allSix,
        ),
        phase: CoupPhase.values.firstWhere(
          (e) => e.name == json['phase'],
          orElse: () => CoupPhase.lobby,
        ),
        turnNumber: (json['turnNumber'] as num?)?.toInt() ?? 0,
        players: (json['players'] as List<dynamic>? ?? const [])
            .map((e) => CoupPlayer.fromJson(e as Map<String, dynamic>))
            .toList(),
        currentTurnIndex: (json['currentTurnIndex'] as num?)?.toInt() ?? 0,
        deckRemainingCount:
            (json['deckRemainingCount'] as num?)?.toInt() ?? 0,
        pendingAction: json['pendingAction'] != null
            ? CoupPendingAction.fromJson(
                json['pendingAction'] as Map<String, dynamic>)
            : null,
        lastWinnerId: json['lastWinnerId'] as String?,
        winnerId: json['winnerId'] as String?,
        lastAnnouncement: json['lastAnnouncement'] as String?,
        logs: (json['logs'] as List<dynamic>? ?? const [])
            .map((e) => CoupLogEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
