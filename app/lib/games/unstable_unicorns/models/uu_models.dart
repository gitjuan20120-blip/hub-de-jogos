import '../../../core/models/common_network_models.dart';

export '../../../core/models/common_network_models.dart';

enum UuCardType {
  babyUnicorn,
  basicUnicorn,
  magicalUnicorn,
  magic,
  upgrade,
  downgrade,
  instant,
}

extension UuCardTypeExt on UuCardType {
  bool get isUnicorn =>
      this == UuCardType.babyUnicorn ||
      this == UuCardType.basicUnicorn ||
      this == UuCardType.magicalUnicorn;

  String get label {
    switch (this) {
      case UuCardType.babyUnicorn:
        return 'Unicórnio Bebê';
      case UuCardType.basicUnicorn:
        return 'Unicórnio Básico';
      case UuCardType.magicalUnicorn:
        return 'Unicórnio Mágico';
      case UuCardType.magic:
        return 'Mágica';
      case UuCardType.upgrade:
        return 'Upgrade';
      case UuCardType.downgrade:
        return 'Downgrade';
      case UuCardType.instant:
        return 'Instantânea';
    }
  }
}

enum UuEffectId {
  none,
  // Instantâneas
  neigh,
  superNeigh,
  // Unicórnios Mágicos (23)
  americornio,
  espigaDeUnicornio,
  narvalAtraente,
  narvalCharmoso,
  oGrandeNarval,
  pontudoOUnicornio,
  rinocornio,
  shabbyONarval,
  torpedoNarval,
  tubaraoComChifre,
  unicao,
  unicornioAbelhaRainha,
  unicornioArcoIris,
  unicornioCavaleiroNegro,
  unicornioMagicoVoador,
  unicornioMajestosoVoador,
  unicornioMotosserra,
  unicornioObesidadeMorbida,
  unicornioRicoVoador,
  unicornioSedutor,
  unicornioSereia,
  unicornioVoadorAgil,
  unicornioVoadorIrritante,
  // Upgrades (8)
  auraArcoIris,
  bombaDeGlitter,
  caudaExtra,
  cordaDupla,
  crinaColorida,
  lacoDeUnicornio,
  ritualDeInvocacao,
  yay,
  // Downgrades (8)
  arameFarpado,
  babaEletronica,
  diminuindoAVelocidade,
  estabuloQuebrado,
  luzCegante,
  pandamonio,
  pequenoCurral,
  ritualSadista,
  // Mágicas (15)
  barganhaInjusta,
  bomNegocio,
  botaoDeReset,
  chacoalhaTudo,
  coice,
  diminuidorDeUnicornios,
  doisPorUm,
  miraPrecisa,
  mudancaDeAlvo,
  rouboEmFlagrante,
  tornadoDeGlitter,
  trevoDaSorte,
  trocaDeUnicornios,
  venenoDeUnicornio,
  vortexMistico,
}

class UuCard {
  final String id;
  final String templateId;
  final String name;
  final UuCardType type;
  final UuEffectId effectId;
  final String description;
  final String assetPath;

  const UuCard({
    required this.id,
    required this.templateId,
    required this.name,
    required this.type,
    required this.effectId,
    required this.description,
    required this.assetPath,
  });

  bool get isBaby => type == UuCardType.babyUnicorn;
  bool get isBasic => type == UuCardType.basicUnicorn;
  bool get isUnicorn => type.isUnicorn;
  bool get isNarwhal => name.toLowerCase().contains('narval');
  bool get isFlyingUnicorn =>
      effectId == UuEffectId.unicornioMagicoVoador ||
      effectId == UuEffectId.unicornioMajestosoVoador ||
      effectId == UuEffectId.unicornioRicoVoador ||
      effectId == UuEffectId.unicornioVoadorAgil ||
      effectId == UuEffectId.unicornioVoadorIrritante;

  bool get hasTurnStartEffect =>
      effectId == UuEffectId.rinocornio ||
      effectId == UuEffectId.bombaDeGlitter ||
      effectId == UuEffectId.caudaExtra ||
      effectId == UuEffectId.cordaDupla ||
      effectId == UuEffectId.crinaColorida ||
      effectId == UuEffectId.lacoDeUnicornio ||
      effectId == UuEffectId.ritualDeInvocacao ||
      effectId == UuEffectId.ritualSadista;

  Map<String, dynamic> toJson() => {
        'id': id,
        'templateId': templateId,
        'name': name,
        'type': type.name,
        'effectId': effectId.name,
        'description': description,
        'assetPath': assetPath,
      };

  factory UuCard.fromJson(Map<String, dynamic> json) => UuCard(
        id: json['id'] as String,
        templateId: json['templateId'] as String? ?? json['id'] as String,
        name: json['name'] as String,
        type: UuCardType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => UuCardType.basicUnicorn,
        ),
        effectId: UuEffectId.values.firstWhere(
          (e) => e.name == json['effectId'],
          orElse: () => UuEffectId.none,
        ),
        description: json['description'] as String? ?? '',
        assetPath: json['assetPath'] as String,
      );
}

enum UuPhase {
  lobby,
  beginningOfTurn,
  drawPhase,
  actionPhase,
  neighWindow,
  waitingChoice,
  endOfTurn,
  gameOver,
}

enum UuChoiceKind {
  chooseTurnStartTrigger,
  chooseStableCard,
  choosePlayer,
  chooseHandCardsToDiscard,
  chooseCardFromList,
  chooseBlackKnightSave,
}

class UuPendingChoice {
  final String id;
  final UuChoiceKind kind;
  final String chooserPlayerId;
  final String prompt;
  final String contextKey;
  final bool optional;
  final int requiredCount;
  final List<String> allowedPlayerIds;
  final List<String> allowedCardIds;
  final List<UuCard> selectableCards;
  final Map<String, dynamic> meta;

  const UuPendingChoice({
    required this.id,
    required this.kind,
    required this.chooserPlayerId,
    required this.prompt,
    required this.contextKey,
    this.optional = false,
    this.requiredCount = 1,
    this.allowedPlayerIds = const [],
    this.allowedCardIds = const [],
    this.selectableCards = const [],
    this.meta = const {},
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'chooserPlayerId': chooserPlayerId,
        'prompt': prompt,
        'contextKey': contextKey,
        'optional': optional,
        'requiredCount': requiredCount,
        'allowedPlayerIds': allowedPlayerIds,
        'allowedCardIds': allowedCardIds,
        'selectableCards': selectableCards.map((c) => c.toJson()).toList(),
        'meta': meta,
      };

  factory UuPendingChoice.fromJson(Map<String, dynamic> json) =>
      UuPendingChoice(
        id: json['id'] as String,
        kind: UuChoiceKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => UuChoiceKind.chooseStableCard,
        ),
        chooserPlayerId: json['chooserPlayerId'] as String,
        prompt: json['prompt'] as String? ?? '',
        contextKey: json['contextKey'] as String? ?? '',
        optional: json['optional'] as bool? ?? false,
        requiredCount: json['requiredCount'] as int? ?? 1,
        allowedPlayerIds: (json['allowedPlayerIds'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        allowedCardIds: (json['allowedCardIds'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        selectableCards: (json['selectableCards'] as List? ?? const [])
            .map((e) => UuCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        meta: Map<String, dynamic>.from(json['meta'] as Map? ?? const {}),
      );
}

class UuPendingPlay {
  final String playerId;
  final UuCard card;
  final String? targetPlayerId;

  const UuPendingPlay({
    required this.playerId,
    required this.card,
    this.targetPlayerId,
  });

  Map<String, dynamic> toJson() => {
        'playerId': playerId,
        'card': card.toJson(),
        'targetPlayerId': targetPlayerId,
      };

  factory UuPendingPlay.fromJson(Map<String, dynamic> json) => UuPendingPlay(
        playerId: json['playerId'] as String,
        card: UuCard.fromJson(json['card'] as Map<String, dynamic>),
        targetPlayerId: json['targetPlayerId'] as String?,
      );
}

class UuNeighEntry {
  final String playerId;
  final UuCard card;

  const UuNeighEntry({required this.playerId, required this.card});

  Map<String, dynamic> toJson() => {
        'playerId': playerId,
        'card': card.toJson(),
      };

  factory UuNeighEntry.fromJson(Map<String, dynamic> json) => UuNeighEntry(
        playerId: json['playerId'] as String,
        card: UuCard.fromJson(json['card'] as Map<String, dynamic>),
      );
}

class UuNeighStack {
  final UuPendingPlay pendingPlay;
  final List<UuNeighEntry> neighCards;
  final List<String> passedPlayerIds;

  const UuNeighStack({
    required this.pendingPlay,
    this.neighCards = const [],
    this.passedPlayerIds = const [],
  });

  String get lastActorId =>
      neighCards.isEmpty ? pendingPlay.playerId : neighCards.last.playerId;

  bool get wouldCancel => neighCards.length.isOdd;

  UuNeighStack copyWith({
    UuPendingPlay? pendingPlay,
    List<UuNeighEntry>? neighCards,
    List<String>? passedPlayerIds,
  }) =>
      UuNeighStack(
        pendingPlay: pendingPlay ?? this.pendingPlay,
        neighCards: neighCards ?? this.neighCards,
        passedPlayerIds: passedPlayerIds ?? this.passedPlayerIds,
      );

  Map<String, dynamic> toJson() => {
        'pendingPlay': pendingPlay.toJson(),
        'neighCards': neighCards.map((e) => e.toJson()).toList(),
        'passedPlayerIds': passedPlayerIds,
      };

  factory UuNeighStack.fromJson(Map<String, dynamic> json) => UuNeighStack(
        pendingPlay: UuPendingPlay.fromJson(
            json['pendingPlay'] as Map<String, dynamic>),
        neighCards: (json['neighCards'] as List? ?? const [])
            .map((e) => UuNeighEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        passedPlayerIds: (json['passedPlayerIds'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

/// Rastreia unicórnios emprestados/roubados por Laço de Unicórnio ou Unicórnio Sedutor.
class UuTetheredUnicorn {
  final String unicornCardId;
  final String originalOwnerId;
  final String sourceCardId;
  final bool returnAtEndOfTurn;

  const UuTetheredUnicorn({
    required this.unicornCardId,
    required this.originalOwnerId,
    required this.sourceCardId,
    required this.returnAtEndOfTurn,
  });

  Map<String, dynamic> toJson() => {
        'unicornCardId': unicornCardId,
        'originalOwnerId': originalOwnerId,
        'sourceCardId': sourceCardId,
        'returnAtEndOfTurn': returnAtEndOfTurn,
      };

  factory UuTetheredUnicorn.fromJson(Map<String, dynamic> json) =>
      UuTetheredUnicorn(
        unicornCardId: json['unicornCardId'] as String,
        originalOwnerId: json['originalOwnerId'] as String,
        sourceCardId: json['sourceCardId'] as String,
        returnAtEndOfTurn: json['returnAtEndOfTurn'] as bool? ?? false,
      );
}

/// Item na fila de continuação de efeitos encadeados.
class UuQueuedTask {
  final String type;
  final String playerId;
  final Map<String, dynamic> data;

  const UuQueuedTask({
    required this.type,
    required this.playerId,
    this.data = const {},
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'playerId': playerId,
        'data': data,
      };

  factory UuQueuedTask.fromJson(Map<String, dynamic> json) => UuQueuedTask(
        type: json['type'] as String,
        playerId: json['playerId'] as String,
        data: Map<String, dynamic>.from(json['data'] as Map? ?? const {}),
      );
}

class UuPlayer {
  final String id;
  final String name;
  final bool isHost;
  final bool isBot;
  final bool isConnected;
  final List<UuCard> hand;
  final int handCount;
  final List<UuCard> unicorns;
  final List<UuCard> upgrades;
  final List<UuCard> downgrades;

  const UuPlayer({
    required this.id,
    required this.name,
    this.isHost = false,
    this.isBot = false,
    this.isConnected = true,
    this.hand = const [],
    this.handCount = 0,
    this.unicorns = const [],
    this.upgrades = const [],
    this.downgrades = const [],
  });

  int get effectiveHandCount => hand.isNotEmpty ? hand.length : handCount;

  List<UuCard> get allStableCards => [...unicorns, ...upgrades, ...downgrades];

  bool hasUpgrade(UuEffectId eff) => upgrades.any((c) => c.effectId == eff);
  bool hasDowngrade(UuEffectId eff) => downgrades.any((c) => c.effectId == eff);
  bool hasUnicornEffect(UuEffectId eff) =>
      !hasBlindingLight &&
      !hasPandamonium &&
      unicorns.any((c) => c.effectId == eff);

  bool get hasRainbowAura => hasUpgrade(UuEffectId.auraArcoIris);
  bool get hasYay => hasUpgrade(UuEffectId.yay);
  bool get hasBarbedWire => hasDowngrade(UuEffectId.arameFarpado);
  bool get hasBabyMonitor => hasDowngrade(UuEffectId.babaEletronica);
  bool get hasSlowdown => hasDowngrade(UuEffectId.diminuindoAVelocidade);
  bool get hasBrokenStable => hasDowngrade(UuEffectId.estabuloQuebrado);
  bool get hasBlindingLight => hasDowngrade(UuEffectId.luzCegante);
  bool get hasPandamonium => hasDowngrade(UuEffectId.pandamonio);
  bool get hasTinyStable => hasDowngrade(UuEffectId.pequenoCurral);

  bool get canPlayInstants {
    if (hasSlowdown) return false;
    if (hasUnicornEffect(UuEffectId.unicornioObesidadeMorbida)) return false;
    return true;
  }

  bool get hasBasicUnicorn =>
      !hasPandamonium && unicorns.any((c) => c.type == UuCardType.basicUnicorn);

  /// Contagem oficial de Unicórnios para condição de vitória.
  int get unicornScore {
    if (hasPandamonium) return 0;
    int total = 0;
    for (final u in unicorns) {
      if (u.effectId == UuEffectId.unicornioObesidadeMorbida &&
          !hasBlindingLight) {
        total += 2;
      } else {
        total += 1;
      }
    }
    return total;
  }

  /// Desempate oficial do manual (soma das letras nos nomes dos unicórnios no estábulo).
  int get tiebreakerLetterCount {
    if (hasPandamonium) return 0;
    int letters = 0;
    for (final u in unicorns) {
      letters += u.name.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '').length;
    }
    return letters;
  }

  UuPlayer copyWith({
    String? name,
    bool? isHost,
    bool? isBot,
    bool? isConnected,
    List<UuCard>? hand,
    int? handCount,
    List<UuCard>? unicorns,
    List<UuCard>? upgrades,
    List<UuCard>? downgrades,
  }) =>
      UuPlayer(
        id: id,
        name: name ?? this.name,
        isHost: isHost ?? this.isHost,
        isBot: isBot ?? this.isBot,
        isConnected: isConnected ?? this.isConnected,
        hand: hand ?? this.hand,
        handCount: handCount ?? (hand != null ? hand.length : this.handCount),
        unicorns: unicorns ?? this.unicorns,
        upgrades: upgrades ?? this.upgrades,
        downgrades: downgrades ?? this.downgrades,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isHost': isHost,
        'isBot': isBot,
        'isConnected': isConnected,
        'hand': hand.map((c) => c.toJson()).toList(),
        'handCount': effectiveHandCount,
        'unicorns': unicorns.map((c) => c.toJson()).toList(),
        'upgrades': upgrades.map((c) => c.toJson()).toList(),
        'downgrades': downgrades.map((c) => c.toJson()).toList(),
      };

  factory UuPlayer.fromJson(Map<String, dynamic> json) => UuPlayer(
        id: json['id'] as String,
        name: json['name'] as String,
        isHost: json['isHost'] as bool? ?? false,
        isBot: json['isBot'] as bool? ?? false,
        isConnected: json['isConnected'] as bool? ?? true,
        hand: (json['hand'] as List? ?? const [])
            .map((e) => UuCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        handCount: json['handCount'] as int? ?? 0,
        unicorns: (json['unicorns'] as List? ?? const [])
            .map((e) => UuCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        upgrades: (json['upgrades'] as List? ?? const [])
            .map((e) => UuCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        downgrades: (json['downgrades'] as List? ?? const [])
            .map((e) => UuCard.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class UuState {
  final String roomCode;
  final String roomName;
  final String hostIp;
  final int hostPort;
  final NetworkConnectionType connectionType;
  final int targetPlayerCount;
  final bool twoPlayerOfficialVariant;

  final UuPhase phase;
  final UuPhase resumePhaseAfterChoice;
  final int targetUnicornsToWin;
  final int activePlayerIndex;
  final int turnNumber;
  final int actionsRemaining;
  final int extraTurnsRemaining;
  final bool skipToEndAfterBegin;
  final List<String> pendingTurnStartCardIds;

  final List<UuPlayer> players;
  final List<UuCard> nurseryDeck;
  final List<UuCard> drawDeck;
  final int drawDeckCount;
  final List<UuCard> discardPile;

  final UuNeighStack? neighStack;
  final UuPendingChoice? pendingChoice;
  final List<UuQueuedTask> queuedTasks;
  final List<UuTetheredUnicorn> tetheredUnicorns;

  final List<String> winnerIds;
  final String? winReason;
  final int lastDrawSeq;
  final String? lastDrawPlayerId;
  final String statusBanner;
  final List<String> log;

  const UuState({
    required this.roomCode,
    required this.roomName,
    required this.hostIp,
    required this.hostPort,
    required this.connectionType,
    required this.targetPlayerCount,
    this.twoPlayerOfficialVariant = false,
    required this.phase,
    this.resumePhaseAfterChoice = UuPhase.actionPhase,
    this.targetUnicornsToWin = 7,
    this.activePlayerIndex = 0,
    this.turnNumber = 1,
    this.actionsRemaining = 1,
    this.extraTurnsRemaining = 0,
    this.skipToEndAfterBegin = false,
    this.pendingTurnStartCardIds = const [],
    this.players = const [],
    this.nurseryDeck = const [],
    this.drawDeck = const [],
    this.drawDeckCount = 0,
    this.discardPile = const [],
    this.neighStack,
    this.pendingChoice,
    this.queuedTasks = const [],
    this.tetheredUnicorns = const [],
    this.winnerIds = const [],
    this.winReason,
    this.lastDrawSeq = 0,
    this.lastDrawPlayerId,
    this.statusBanner = '',
    this.log = const [],
  });

  int get effectiveDrawDeckCount =>
      drawDeck.isNotEmpty ? drawDeck.length : drawDeckCount;

  UuPlayer? get activePlayer =>
      players.isEmpty ? null : players[activePlayerIndex % players.length];

  UuPlayer? playerById(String id) {
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Versão segura do estado para enviar a um cliente específico (sem vazamento de mãos ocultas ou baralho).
  UuState forPlayer(String viewerId) {
    final safePlayers = players.map((p) {
      if (p.id == viewerId || p.hasBabyMonitor || phase == UuPhase.gameOver) {
        return p;
      }
      return p.copyWith(hand: const [], handCount: p.effectiveHandCount);
    }).toList();

    final safeChoice =
        pendingChoice != null && pendingChoice!.chooserPlayerId == viewerId
            ? pendingChoice
            : (pendingChoice == null
                ? null
                : UuPendingChoice(
                    id: pendingChoice!.id,
                    kind: pendingChoice!.kind,
                    chooserPlayerId: pendingChoice!.chooserPlayerId,
                    prompt: pendingChoice!.prompt,
                    contextKey: pendingChoice!.contextKey,
                    optional: pendingChoice!.optional,
                    requiredCount: pendingChoice!.requiredCount,
                  ));

    return copyWith(
      players: safePlayers,
      drawDeck: const [],
      drawDeckCount: effectiveDrawDeckCount,
      pendingChoice: safeChoice,
      clearPendingChoice: safeChoice == null,
      queuedTasks: const [],
    );
  }

  UuState copyWith({
    String? roomCode,
    String? roomName,
    String? hostIp,
    int? hostPort,
    NetworkConnectionType? connectionType,
    int? targetPlayerCount,
    bool? twoPlayerOfficialVariant,
    UuPhase? phase,
    UuPhase? resumePhaseAfterChoice,
    int? targetUnicornsToWin,
    int? activePlayerIndex,
    int? turnNumber,
    int? actionsRemaining,
    int? extraTurnsRemaining,
    bool? skipToEndAfterBegin,
    List<String>? pendingTurnStartCardIds,
    List<UuPlayer>? players,
    List<UuCard>? nurseryDeck,
    List<UuCard>? drawDeck,
    int? drawDeckCount,
    List<UuCard>? discardPile,
    UuNeighStack? neighStack,
    bool clearNeighStack = false,
    UuPendingChoice? pendingChoice,
    bool clearPendingChoice = false,
    List<UuQueuedTask>? queuedTasks,
    List<UuTetheredUnicorn>? tetheredUnicorns,
    List<String>? winnerIds,
    String? winReason,
    int? lastDrawSeq,
    String? lastDrawPlayerId,
    String? statusBanner,
    List<String>? log,
  }) =>
      UuState(
        roomCode: roomCode ?? this.roomCode,
        roomName: roomName ?? this.roomName,
        hostIp: hostIp ?? this.hostIp,
        hostPort: hostPort ?? this.hostPort,
        connectionType: connectionType ?? this.connectionType,
        targetPlayerCount: targetPlayerCount ?? this.targetPlayerCount,
        twoPlayerOfficialVariant:
            twoPlayerOfficialVariant ?? this.twoPlayerOfficialVariant,
        phase: phase ?? this.phase,
        resumePhaseAfterChoice:
            resumePhaseAfterChoice ?? this.resumePhaseAfterChoice,
        targetUnicornsToWin: targetUnicornsToWin ?? this.targetUnicornsToWin,
        activePlayerIndex: activePlayerIndex ?? this.activePlayerIndex,
        turnNumber: turnNumber ?? this.turnNumber,
        actionsRemaining: actionsRemaining ?? this.actionsRemaining,
        extraTurnsRemaining: extraTurnsRemaining ?? this.extraTurnsRemaining,
        skipToEndAfterBegin: skipToEndAfterBegin ?? this.skipToEndAfterBegin,
        pendingTurnStartCardIds:
            pendingTurnStartCardIds ?? this.pendingTurnStartCardIds,
        players: players ?? this.players,
        nurseryDeck: nurseryDeck ?? this.nurseryDeck,
        drawDeck: drawDeck ?? this.drawDeck,
        drawDeckCount: drawDeckCount ??
            (drawDeck != null ? drawDeck.length : this.drawDeckCount),
        discardPile: discardPile ?? this.discardPile,
        neighStack: clearNeighStack ? null : (neighStack ?? this.neighStack),
        pendingChoice:
            clearPendingChoice ? null : (pendingChoice ?? this.pendingChoice),
        queuedTasks: queuedTasks ?? this.queuedTasks,
        tetheredUnicorns: tetheredUnicorns ?? this.tetheredUnicorns,
        winnerIds: winnerIds ?? this.winnerIds,
        winReason: winReason ?? this.winReason,
        lastDrawSeq: lastDrawSeq ?? this.lastDrawSeq,
        lastDrawPlayerId: lastDrawPlayerId ?? this.lastDrawPlayerId,
        statusBanner: statusBanner ?? this.statusBanner,
        log: log ?? this.log,
      );

  Map<String, dynamic> toJson() => {
        'roomCode': roomCode,
        'roomName': roomName,
        'hostIp': hostIp,
        'hostPort': hostPort,
        'connectionType': connectionType.name,
        'targetPlayerCount': targetPlayerCount,
        'twoPlayerOfficialVariant': twoPlayerOfficialVariant,
        'phase': phase.name,
        'resumePhaseAfterChoice': resumePhaseAfterChoice.name,
        'targetUnicornsToWin': targetUnicornsToWin,
        'activePlayerIndex': activePlayerIndex,
        'turnNumber': turnNumber,
        'actionsRemaining': actionsRemaining,
        'extraTurnsRemaining': extraTurnsRemaining,
        'skipToEndAfterBegin': skipToEndAfterBegin,
        'pendingTurnStartCardIds': pendingTurnStartCardIds,
        'players': players.map((p) => p.toJson()).toList(),
        'nurseryDeck': nurseryDeck.map((c) => c.toJson()).toList(),
        'drawDeck': drawDeck.map((c) => c.toJson()).toList(),
        'drawDeckCount': effectiveDrawDeckCount,
        'discardPile': discardPile.map((c) => c.toJson()).toList(),
        'neighStack': neighStack?.toJson(),
        'pendingChoice': pendingChoice?.toJson(),
        'queuedTasks': queuedTasks.map((t) => t.toJson()).toList(),
        'tetheredUnicorns': tetheredUnicorns.map((t) => t.toJson()).toList(),
        'winnerIds': winnerIds,
        'winReason': winReason,
        'lastDrawSeq': lastDrawSeq,
        'lastDrawPlayerId': lastDrawPlayerId,
        'statusBanner': statusBanner,
        'log': log,
      };

  factory UuState.fromJson(Map<String, dynamic> json) => UuState(
        roomCode: json['roomCode'] as String? ?? '',
        roomName: json['roomName'] as String? ?? 'Mesa Unstable Unicorns',
        hostIp: json['hostIp'] as String? ?? '127.0.0.1',
        hostPort: json['hostPort'] as int? ?? 4553,
        connectionType: NetworkConnectionType.values.firstWhere(
          (e) => e.name == json['connectionType'],
          orElse: () => NetworkConnectionType.wifi,
        ),
        targetPlayerCount: json['targetPlayerCount'] as int? ?? 4,
        twoPlayerOfficialVariant:
            json['twoPlayerOfficialVariant'] as bool? ?? false,
        phase: UuPhase.values.firstWhere(
          (p) => p.name == json['phase'],
          orElse: () => UuPhase.lobby,
        ),
        resumePhaseAfterChoice: UuPhase.values.firstWhere(
          (p) => p.name == json['resumePhaseAfterChoice'],
          orElse: () => UuPhase.actionPhase,
        ),
        targetUnicornsToWin: json['targetUnicornsToWin'] as int? ?? 7,
        activePlayerIndex: json['activePlayerIndex'] as int? ?? 0,
        turnNumber: json['turnNumber'] as int? ?? 1,
        actionsRemaining: json['actionsRemaining'] as int? ?? 1,
        extraTurnsRemaining: json['extraTurnsRemaining'] as int? ?? 0,
        skipToEndAfterBegin: json['skipToEndAfterBegin'] as bool? ?? false,
        pendingTurnStartCardIds:
            (json['pendingTurnStartCardIds'] as List? ?? const [])
                .map((e) => e.toString())
                .toList(),
        players: (json['players'] as List? ?? const [])
            .map((e) => UuPlayer.fromJson(e as Map<String, dynamic>))
            .toList(),
        nurseryDeck: (json['nurseryDeck'] as List? ?? const [])
            .map((e) => UuCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        drawDeck: (json['drawDeck'] as List? ?? const [])
            .map((e) => UuCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        drawDeckCount: json['drawDeckCount'] as int? ?? 0,
        discardPile: (json['discardPile'] as List? ?? const [])
            .map((e) => UuCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        neighStack: json['neighStack'] == null
            ? null
            : UuNeighStack.fromJson(json['neighStack'] as Map<String, dynamic>),
        pendingChoice: json['pendingChoice'] == null
            ? null
            : UuPendingChoice.fromJson(
                json['pendingChoice'] as Map<String, dynamic>),
        queuedTasks: (json['queuedTasks'] as List? ?? const [])
            .map((e) => UuQueuedTask.fromJson(e as Map<String, dynamic>))
            .toList(),
        tetheredUnicorns: (json['tetheredUnicorns'] as List? ?? const [])
            .map((e) => UuTetheredUnicorn.fromJson(e as Map<String, dynamic>))
            .toList(),
        winnerIds: (json['winnerIds'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        winReason: json['winReason'] as String?,
        lastDrawSeq: json['lastDrawSeq'] as int? ?? 0,
        lastDrawPlayerId: json['lastDrawPlayerId'] as String?,
        statusBanner: json['statusBanner'] as String? ?? '',
        log: (json['log'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}
