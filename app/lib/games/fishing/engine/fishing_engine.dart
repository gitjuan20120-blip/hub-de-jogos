import 'dart:math';

import '../data/fishing_catalog.dart';
import '../models/fishing_models.dart';

class FishingEngineResult {
  final FishingState state;
  final String? error;

  const FishingEngineResult(this.state, {this.error});
  bool get isOk => error == null;
}

/// Motor oficial de regras do Fishing (Friedemann Friese).
/// Atua estritamente como validador de jogadas e máquina de estados:
/// nunca toma decisões estratégicas por jogadores humanos.
class FishingEngine {
  static const int minPlayers = 3;
  static const int maxPlayers = 5;
  static const int totalRounds = 8;

  final Random _rng;

  FishingEngine({Random? random}) : _rng = random ?? Random();

  FishingState createLobby({
    required String roomCode,
    required String roomName,
    required String hostIp,
    required int hostPort,
    required NetworkConnectionType connectionType,
    required int targetPlayerCount,
    required String hostId,
    required String hostName,
  }) {
    final clamped = targetPlayerCount.clamp(minPlayers, maxPlayers);
    return FishingState(
      roomCode: roomCode,
      roomName:
          roomName.trim().isEmpty ? 'Fishing #$roomCode' : roomName.trim(),
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: clamped,
      phase: FishingPhase.lobby,
      players: [
        FishingPlayer(
          id: hostId,
          name: hostName.trim().isEmpty ? 'Anfitrião' : hostName.trim(),
          isHost: true,
        ),
      ],
      logs: [
        _log(
            'Sala de Fishing criada via ${connectionType.label} ($hostIp:$hostPort).'),
      ],
    );
  }

  FishingEngineResult addPlayer(
    FishingState state, {
    required String playerId,
    required String name,
    bool isBot = false,
  }) {
    if (state.phase != FishingPhase.lobby) {
      return FishingEngineResult(state, error: 'A partida já foi iniciada.');
    }
    if (state.players.any((p) => p.id == playerId)) {
      return FishingEngineResult(state);
    }
    if (state.players.length >= state.targetPlayerCount) {
      return FishingEngineResult(state,
          error: 'Sala cheia (${state.targetPlayerCount} jogadores).');
    }
    final clean = name.trim().isEmpty
        ? 'Pescador ${state.players.length + 1}'
        : name.trim();
    return FishingEngineResult(state.copyWith(
      players: [
        ...state.players,
        FishingPlayer(id: playerId, name: clean, isBot: isBot),
      ],
      logs: _appendLog(state.logs, '$clean entrou na mesa de Fishing.'),
    ));
  }

  FishingEngineResult removePlayer(FishingState state, String playerId) {
    if (state.phase != FishingPhase.lobby) {
      return FishingEngineResult(state.copyWith(
        players: state.players
            .map((p) => p.id == playerId ? p.copyWith(isConnected: false) : p)
            .toList(),
      ));
    }
    final removed = state.playerById(playerId);
    if (removed == null || removed.isHost) return FishingEngineResult(state);
    return FishingEngineResult(state.copyWith(
      players: state.players.where((p) => p.id != playerId).toList(),
      logs: _appendLog(state.logs, '${removed.name} saiu da sala.'),
    ));
  }

  FishingEngineResult updateSettings(
    FishingState state, {
    int? targetPlayerCount,
  }) {
    if (state.phase != FishingPhase.lobby) {
      return FishingEngineResult(state,
          error: 'Não é possível mudar configurações após iniciar.');
    }
    final count = targetPlayerCount ?? state.targetPlayerCount;
    if (count < minPlayers || count > maxPlayers) {
      return FishingEngineResult(state,
          error: 'Fishing aceita entre $minPlayers e $maxPlayers jogadores.');
    }
    if (count < state.players.length) {
      return FishingEngineResult(state,
          error: 'Já existem ${state.players.length} jogadores na sala.');
    }
    return FishingEngineResult(state.copyWith(targetPlayerCount: count));
  }

  FishingEngineResult toggleMute(
      FishingState state, String playerId, bool isMuted) {
    return FishingEngineResult(state.copyWith(
      players: state.players
          .map((p) => p.id == playerId ? p.copyWith(isMuted: isMuted) : p)
          .toList(),
    ));
  }

  static int handSizeForRound(int playerCount, int round) {
    final base = 13 - playerCount; // 3j->10, 4j->9, 5j->8
    return base + ((round - 1) ~/ 2);
  }

  /// Fase 1: SETUP — filtra baralho inicial, monta Ocean Stack 1★..5★ e inicia Rodada 1.
  FishingEngineResult startGame(FishingState state, {int? forceStartIndex}) {
    final count = state.players.length;
    if (count < minPlayers || count > maxPlayers) {
      return FishingEngineResult(
        state,
        error:
            'Fishing requer entre $minPlayers e $maxPlayers jogadores (atual: $count).',
      );
    }

    final startingDeck = FishingCatalog.buildStartingDeck(count)..shuffle(_rng);
    final oceanStack = FishingCatalog.buildTieredOceanStack(_rng);
    final handSize = handSizeForRound(count, 1);

    final dealtPlayers = <FishingPlayer>[];
    for (final p in state.players) {
      final hand = startingDeck.sublist(0, handSize);
      startingDeck.removeRange(0, handSize);
      dealtPlayers.add(p.copyWith(
        score: 0,
        roundScores: const [],
        currentRoundPenalty: 0,
        hand: hand,
        handCount: hand.length,
        fisherNet: const [],
        fisherNetCount: 0,
        boatStock: const [],
        boatStockCount: 0,
      ));
    }

    int startIdx;
    if (forceStartIndex != null &&
        forceStartIndex >= 0 &&
        forceStartIndex < count) {
      startIdx = forceStartIndex;
    } else if (state.lastWinnerId != null) {
      final winIdx = dealtPlayers.indexWhere((p) => p.id == state.lastWinnerId);
      startIdx = winIdx >= 0 ? winIdx : _rng.nextInt(count);
    } else {
      startIdx = _rng.nextInt(count);
    }

    final starter = dealtPlayers[startIdx];
    final trick = FishingTrick(
      trickNumber: 1,
      leadPlayerId: starter.id,
    );

    final msg =
        'Rodada 1/$totalRounds iniciada ($handSize cartas cada)! ${starter.name} abre a 1ª vaza.';

    return FishingEngineResult(state.copyWith(
      phase: FishingPhase.trickPlay,
      round: 1,
      maxRounds: totalRounds,
      overfishingEnded: false,
      players: dealtPlayers,
      currentTurnIndex: startIdx,
      oceanStack: oceanStack,
      oceanStackCount: oceanStack.length,
      currentTrick: trick,
      clearLastCompletedTrick: true,
      completedTrickSeq: 0,
      lastTrickPlayOrder: const [],
      winnerIds: const [],
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    ));
  }

  /// Calcula as cartas legalmente jogáveis na mão do jogador da vez (Fase TRICK_PLAY).
  List<FishingCard> legalCardsForPlayer(FishingState state, String playerId) {
    if (state.phase != FishingPhase.trickPlay) return const [];
    final actor = state.currentTurnPlayer;
    if (actor == null || actor.id != playerId) return const [];
    final trick = state.currentTrick;
    if (trick == null) return const [];

    final hand = actor.hand;
    if (hand.isEmpty) return const [];

    // Cor obrigatória definida pela Boia "Call the color" (exigida inclusive do 1º jogador!)
    final requiredSuit = trick.effectiveLedColor;
    if (requiredSuit == null) {
      return List<FishingCard>.from(hand);
    }

    final hasRequired = hand.any((c) => !c.isBuoy && c.suit == requiredSuit);
    if (!hasRequired) {
      return List<FishingCard>.from(hand);
    }

    // Pode jogar qualquer carta da cor exigida OU qualquer Boia!
    return hand
        .where((c) => c.isBuoy || c.suit == requiredSuit)
        .toList(growable: false);
  }

  bool canPlayCard(FishingState state, String playerId, String cardId) {
    return legalCardsForPlayer(state, playerId).any((c) => c.id == cardId);
  }

  /// Fase 2: TRICK_PLAY — valida e registra a carta jogada pelo jogador da vez.
  FishingEngineResult playCard(
    FishingState state, {
    required String playerId,
    required String cardId,
  }) {
    if (state.phase != FishingPhase.trickPlay) {
      return FishingEngineResult(state, error: 'Não é momento de jogar carta.');
    }
    final actor = state.currentTurnPlayer;
    if (actor == null || actor.id != playerId) {
      return FishingEngineResult(state, error: 'Aguarde a sua vez de jogar!');
    }
    final trick = state.currentTrick;
    if (trick == null) {
      return FishingEngineResult(state, error: 'Vaza inválida.');
    }
    final cardIdx = actor.hand.indexWhere((c) => c.id == cardId);
    if (cardIdx < 0) {
      return FishingEngineResult(state, error: 'Carta não encontrada na mão.');
    }
    final card = actor.hand[cardIdx];

    if (!canPlayCard(state, playerId, cardId)) {
      final req = trick.effectiveLedColor;
      return FishingEngineResult(
        state,
        error: req != null
            ? 'Você deve seguir o naipe ${req.displayName} (ou jogar uma Boia)!'
            : 'Jogada inválida.',
      );
    }

    final remainingHand = [...actor.hand]..removeAt(cardIdx);
    final updatedActor = actor.copyWith(
      hand: remainingHand,
      handCount: remainingHand.length,
    );

    // Se ainda não há ledColor (ex.: abriu com Boia), a 1ª carta não-Boia define o naipe puxado!
    final nextLedColor =
        trick.ledColor ?? (card.isBuoy ? null : card.suit);

    final updatedPlays = [
      ...trick.plays,
      FishingPlay(playerId: playerId, card: card),
    ];

    final updatedTrick = trick.copyWith(
      ledColor: nextLedColor,
      plays: updatedPlays,
    );

    var working = _replacePlayer(state, updatedActor).copyWith(
      currentTrick: updatedTrick,
      logs: _appendLog(
        state.logs,
        '${actor.name} jogou ${card.displayName}.',
      ),
    );

    // Todos jogaram nesta vaza? Iniciar TRICK_RESOLUTION!
    if (updatedPlays.length >= working.players.length) {
      return FishingEngineResult(_beginTrickResolution(working));
    }

    // Próximo jogador em sentido horário
    final nextIdx = (working.currentTurnIndex + 1) % working.players.length;
    final nextPlayer = working.players[nextIdx];
    final announce =
        '${actor.name} jogou ${card.displayName} • Vez de ${nextPlayer.name}.';
    return FishingEngineResult(working.copyWith(
      currentTurnIndex: nextIdx,
      lastAnnouncement: announce,
    ));
  }

  /// Fase 3 (Decisão humana do 0): jogador que jogou uma carta "0" escolhe 1 outra carta da vaza.
  FishingEngineResult chooseZeroCapture(
    FishingState state, {
    required String playerId,
    required String cardId,
  }) {
    if (state.phase != FishingPhase.waitingZeroChoice) {
      return FishingEngineResult(state,
          error: 'Nenhuma escolha de carta 0 pendente.');
    }
    final trick = state.currentTrick;
    final activeZero = trick?.activeZeroChoicePlay;
    if (trick == null || activeZero == null || activeZero.playerId != playerId) {
      return FishingEngineResult(state,
          error: 'Aguarde o jogador da carta 0 fazer sua escolha.');
    }

    final choices = trick.remainingCards
        .where((c) => c.id != activeZero.card.id)
        .toList();
    final pickedIdx = choices.indexWhere((c) => c.id == cardId);
    if (pickedIdx < 0) {
      return FishingEngineResult(state,
          error: 'Escolha uma outra carta disponível na vaza.');
    }
    final picked = choices[pickedIdx];

    var working = _addCardsToFisherNet(state, playerId, [picked]);
    final nextRemaining =
        trick.remainingCards.where((c) => c.id != picked.id).toList();
    final nextSteps = trick.pendingCaptureSteps.sublist(1);

    final chooserName = working.playerById(playerId)?.name ?? playerId;
    final msg = '$chooserName (carta 0) capturou ${picked.displayName}!';
    working = working.copyWith(
      currentTrick: trick.copyWith(
        remainingCards: nextRemaining,
        pendingCaptureSteps: nextSteps,
      ),
      lastAnnouncement: msg,
      logs: _appendLog(working.logs, msg),
    );

    return FishingEngineResult(_continueTrickResolution(working));
  }

  /// Fase 3 (Decisão humana da Boia "Definir cor"): escolhe a cor ou Trunfo Verde para a próxima vaza.
  FishingEngineResult chooseNextTrickColor(
    FishingState state, {
    required String playerId,
    required FishingSuit color,
  }) {
    if (state.phase != FishingPhase.waitingCallColor) {
      return FishingEngineResult(state,
          error: 'Nenhuma escolha de cor pendente.');
    }
    final trick = state.currentTrick;
    if (trick == null || trick.activeCallColorPlayerId != playerId) {
      return FishingEngineResult(state,
          error: 'Aguarde o dono da Boia definir a cor.');
    }
    if (!FishingSuitX.callableColors.contains(color)) {
      return FishingEngineResult(state,
          error: 'Escolha Azul, Amarelo, Roxo, Vermelho ou Verde (Trunfo).');
    }

    final nextMods = trick.modifiersForNextTrick.copyWith(
      forcedColor: color,
      forcedColorCallerId: playerId,
    );
    final remainingCallers = trick.pendingCallColorPlayerIds.sublist(1);
    final callerName = state.playerById(playerId)?.name ?? playerId;
    final msg =
        '$callerName definiu ${color.displayName} como cor obrigatória da próxima vaza!';

    final working = state.copyWith(
      currentTrick: trick.copyWith(
        modifiersForNextTrick: nextMods,
        pendingCallColorPlayerIds: remainingCallers,
      ),
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    );

    return FishingEngineResult(_continuePostCaptureEffects(working));
  }

  /// Fase 3 (Decisão simultânea da Boia "Passar 1 carta à esquerda").
  FishingEngineResult submitPassCardLeft(
    FishingState state, {
    required String playerId,
    required String cardId,
  }) {
    if (state.phase != FishingPhase.passCardLeft) {
      return FishingEngineResult(state,
          error: 'Não está na fase de passar carta à esquerda.');
    }
    final trick = state.currentTrick;
    final player = state.playerById(playerId);
    if (trick == null || player == null) {
      return FishingEngineResult(state, error: 'Jogador inválido.');
    }
    if (trick.pendingPassChoices.containsKey(playerId)) {
      return FishingEngineResult(state,
          error: 'Você já escolheu sua carta. Aguarde os demais.');
    }
    if (!player.hand.any((c) => c.id == cardId)) {
      return FishingEngineResult(state,
          error: 'Carta não encontrada na sua mão.');
    }

    final updatedChoices = {
      ...trick.pendingPassChoices,
      playerId: cardId,
    };

    var working = state.copyWith(
      currentTrick: trick.copyWith(pendingPassChoices: updatedChoices),
    );

    // Se ainda falta algum jogador escolher, aguarda!
    if (updatedChoices.length < working.players.length) {
      final pendingCount = working.players.length - updatedChoices.length;
      return FishingEngineResult(working.copyWith(
        lastAnnouncement:
            'Passar 1 carta à esquerda: aguardando $pendingCount jogador(es)...',
      ));
    }

    // Todos escolheram! Executa a troca simultânea à esquerda (próximo índice no sentido horário).
    final n = working.players.length;
    final passedCards = <int, FishingCard>{};
    final handsAfterRemoval = <int, List<FishingCard>>{};

    for (int i = 0; i < n; i++) {
      final p = working.players[i];
      final chosenId = updatedChoices[p.id]!;
      final card = p.hand.firstWhere((c) => c.id == chosenId);
      passedCards[i] = card;
      handsAfterRemoval[i] = p.hand.where((c) => c.id != chosenId).toList();
    }

    final updatedPlayers = <FishingPlayer>[];
    for (int i = 0; i < n; i++) {
      final fromIdx = (i - 1 + n) % n; // Recebe de quem está à sua direita (que passou à esquerda)
      final nextHand = [...handsAfterRemoval[i]!, passedCards[fromIdx]!];
      updatedPlayers.add(working.players[i].copyWith(
        hand: nextHand,
        handCount: nextHand.length,
      ));
    }

    const msg = 'Todos passaram 1 carta para o jogador à esquerda!';
    working = working.copyWith(
      players: updatedPlayers,
      currentTrick: working.currentTrick!.copyWith(
        pendingPassCardLeft: false,
        pendingPassChoices: const {},
      ),
      lastAnnouncement: msg,
      logs: _appendLog(working.logs, msg),
    );

    return FishingEngineResult(_startNextTrick(working));
  }

  /// Fase 5 (Manual): Jogador clica no seu Baralho do Barco para comprar suas cartas da nova rodada.
  FishingEngineResult drawFromBoat(FishingState state, String playerId) {
    if (state.phase != FishingPhase.refillHands) {
      return FishingEngineResult(state,
          error: 'Não está na fase de compra de cartas.');
    }
    final need = state.boatDrawNeededFor(playerId);
    if (need <= 0) {
      return FishingEngineResult(state,
          error: 'Você não tem cartas pendentes para comprar do Barco.');
    }
    final player = state.playerById(playerId);
    if (player == null) {
      return FishingEngineResult(state, error: 'Jogador inválido.');
    }

    final stock = [...player.boatStock];
    final take = min(need, stock.length);
    final drawn = stock.sublist(0, take);
    stock.removeRange(0, take);

    final updatedPlayer = player.copyWith(
      hand: [...player.hand, ...drawn],
      handCount: player.hand.length + drawn.length,
      boatStock: stock,
      boatStockCount: stock.length,
    );

    final nextBoatMap = Map<String, int>.from(state.pendingRefillBoat)
      ..remove(playerId);

    var working = _replacePlayer(state, updatedPlayer).copyWith(
      pendingRefillBoat: nextBoatMap,
      logs: _appendLog(
        state.logs,
        '${player.name} comprou $take carta(s) do seu Barco.',
      ),
    );

    return FishingEngineResult(_checkRefillComplete(working));
  }

  /// Fase 5 (Manual): Jogador clica no Baralho do Oceano (respeitando ordem de maior déficit!).
  FishingEngineResult drawFromOcean(FishingState state, String playerId) {
    if (state.phase != FishingPhase.refillHands) {
      return FishingEngineResult(state,
          error: 'Não está na fase de compra de cartas.');
    }
    if (state.boatDrawNeededFor(playerId) > 0) {
      return FishingEngineResult(state,
          error:
              'Primeiro clique no seu Baralho do Barco para comprar suas cartas!');
    }
    final nextDrawer = state.nextOceanDrawerId;
    if (nextDrawer != playerId) {
      final who = state.playerById(nextDrawer)?.name ?? 'outro jogador';
      return FishingEngineResult(state,
          error:
              'Aguarde $who comprar do Baralho do Oceano primeiro (maior necessidade).');
    }
    final need = state.oceanDrawNeededFor(playerId);
    if (need <= 0) {
      return FishingEngineResult(state,
          error: 'Você não precisa comprar cartas do Oceano.');
    }
    final player = state.playerById(playerId);
    if (player == null) {
      return FishingEngineResult(state, error: 'Jogador inválido.');
    }

    final ocean = [...state.oceanStack];
    final take = min(need, ocean.length);
    final drawn = ocean.sublist(0, take);
    ocean.removeRange(0, take);

    final updatedPlayer = player.copyWith(
      hand: [...player.hand, ...drawn],
      handCount: player.hand.length + drawn.length,
    );

    final nextOceanMap = Map<String, int>.from(state.pendingRefillOcean)
      ..remove(playerId);
    final nextQueue =
        state.oceanRefillQueue.where((id) => id != playerId).toList();

    var working = _replacePlayer(state, updatedPlayer).copyWith(
      oceanStack: ocean,
      oceanStackCount: ocean.length,
      clearNextOceanStarTier: ocean.isEmpty,
      pendingRefillOcean: nextOceanMap,
      oceanRefillQueue: nextQueue,
      logs: _appendLog(
        state.logs,
        '${player.name} comprou $take carta(s) do Baralho do Oceano.',
      ),
    );

    return FishingEngineResult(_checkRefillComplete(working));
  }

  FishingState resetToLobby(FishingState state) {
    final resetPlayers = state.players
        .map((p) => p.copyWith(
              score: 0,
              roundScores: const [],
              currentRoundPenalty: 0,
              hand: const [],
              handCount: 0,
              fisherNet: const [],
              fisherNetCount: 0,
              boatStock: const [],
              boatStockCount: 0,
            ))
        .toList();
    return FishingState(
      roomCode: state.roomCode,
      roomName: state.roomName,
      hostIp: state.hostIp,
      hostPort: state.hostPort,
      connectionType: state.connectionType,
      targetPlayerCount: state.targetPlayerCount,
      phase: FishingPhase.lobby,
      players: resetPlayers,
      lastWinnerId: state.lastWinnerId,
      logs: _appendLog(state.logs, 'Nova partida de Fishing pronta no lobby!'),
    );
  }

  // ==================== RESOLUÇÃO DA VAZA & FIM DE RODADA ====================

  FishingState _beginTrickResolution(FishingState state) {
    final trick = state.currentTrick!;
    final plays = trick.plays;

    // 1) Define quem vence a vaza (para captura restante e liderança da próxima vaza)
    final winnerId = _determineTrickWinnerId(trick);

    // 2) Coleta cartas especiais de captura (0 e Boia 5★ "Capturar todas") na ORDEM em que foram jogadas
    final captureSteps = plays
        .where((p) =>
            p.card.isZero ||
            p.card.buoyEffect == FishingBuoyEffect.catchAllOther)
        .toList();

    // 3) Coleta efeitos de Boia pós-captura (apenas se NÃO for a última vaza da rodada!)
    final hasMoreTricksInRound = state.players.any((p) => p.hand.isNotEmpty);
    var nextMods = const FishingTrickModifiers();
    final callColorPlayers = <String>[];
    bool passLeft = false;

    if (hasMoreTricksInRound) {
      for (final p in plays) {
        switch (p.card.buoyEffect) {
          case FishingBuoyEffect.playFirstNext:
            nextMods = nextMods.copyWith(overrideLeaderId: p.playerId);
            break;
          case FishingBuoyEffect.lowestWinsNext:
            nextMods = nextMods.copyWith(lowestWins: true);
            break;
          case FishingBuoyEffect.callColorNext:
            callColorPlayers.add(p.playerId);
            break;
          case FishingBuoyEffect.passCardLeft:
            passLeft = true;
            break;
          case FishingBuoyEffect.none:
          case FishingBuoyEffect.minusThree:
          case FishingBuoyEffect.catchAllOther:
            break;
        }
      }
    }

    final working = state.copyWith(
      lastTrickPlayOrder: plays.map((p) => p.playerId).toList(),
      currentTrick: trick.copyWith(
        resolvedWinnerId: winnerId,
        remainingCards: plays.map((p) => p.card).toList(),
        pendingCaptureSteps: captureSteps,
        modifiersForNextTrick: nextMods,
        pendingCallColorPlayerIds: callColorPlayers,
        pendingPassCardLeft: passLeft,
        pendingPassChoices: const {},
      ),
    );

    return _continueTrickResolution(working);
  }

  FishingState _continueTrickResolution(FishingState state) {
    var working = state;
    var trick = working.currentTrick!;

    // Processa em ordem todas as cartas "0" e Boia 5★ "Capturar todas"
    while (trick.pendingCaptureSteps.isNotEmpty) {
      final step = trick.pendingCaptureSteps.first;
      final available =
          trick.remainingCards.where((c) => c.id != step.card.id).toList();

      if (step.card.buoyEffect == FishingBuoyEffect.catchAllOther) {
        // Determinístico: captura todas as OUTRAS cartas da vaza para o Pescador!
        if (available.isNotEmpty) {
          working = _addCardsToFisherNet(working, step.playerId, available);
          final ownerName = working.playerById(step.playerId)?.name ?? '';
          final msg =
              'Boia 5★! $ownerName capturou ${available.length} carta(s) da vaza!';
          working = working.copyWith(
            lastAnnouncement: msg,
            logs: _appendLog(working.logs, msg),
          );
        }
        // Apenas a própria Boia 5★ (se ainda presente) permanece em remainingCards
        final leftOver =
            trick.remainingCards.where((c) => c.id == step.card.id).toList();
        trick = trick.copyWith(
          remainingCards: leftOver,
          pendingCaptureSteps: trick.pendingCaptureSteps.sublist(1),
        );
        working = working.copyWith(currentTrick: trick);
        continue;
      }

      if (step.card.isZero) {
        if (available.isEmpty) {
          // Sem outras cartas restantes (ex.: 2º zero após Boia 5★) -> não pega nada
          trick = trick.copyWith(
            pendingCaptureSteps: trick.pendingCaptureSteps.sublist(1),
          );
          working = working.copyWith(currentTrick: trick);
          continue;
        }
        // Pausa em WAITING_PLAYER_CHOICE para o dono do 0 escolher 1 carta da vaza!
        final ownerName = working.playerById(step.playerId)?.name ?? '';
        final ownerIdx =
            working.players.indexWhere((p) => p.id == step.playerId);
        return working.copyWith(
          phase: FishingPhase.waitingZeroChoice,
          currentTurnIndex: ownerIdx >= 0 ? ownerIdx : working.currentTurnIndex,
          currentTrick: trick,
          lastAnnouncement:
              '$ownerName jogou 0! Escolha 1 outra carta da vaza para o seu Pescador.',
        );
      }

      // Fallback defensivo
      trick = trick.copyWith(
        pendingCaptureSteps: trick.pendingCaptureSteps.sublist(1),
      );
      working = working.copyWith(currentTrick: trick);
    }

    // Todas as capturas especiais concluídas -> vencedor leva o restante!
    final winnerId = trick.resolvedWinnerId!;
    final winnerName = working.playerById(winnerId)?.name ?? '';
    final leftover = trick.remainingCards;
    if (leftover.isNotEmpty) {
      working = _addCardsToFisherNet(working, winnerId, leftover);
    }
    final winMsg = leftover.isNotEmpty
        ? '$winnerName venceu a vaza #${trick.trickNumber} e capturou ${leftover.length} carta(s).'
        : '$winnerName venceu a vaza #${trick.trickNumber} (sem cartas restantes para capturar).';

    working = working.copyWith(
      currentTrick: trick.copyWith(remainingCards: const []),
      lastCompletedTrick: trick,
      completedTrickSeq: working.completedTrickSeq + 1,
      lastCompletedTrickSummary: winMsg,
      lastAnnouncement: winMsg,
      logs: _appendLog(working.logs, winMsg),
    );

    // Se todas as mãos estão vazias, encerrar a rodada (ROUND_END)!
    final allHandsEmpty = working.players.every((p) => p.hand.isEmpty);
    if (allHandsEmpty) {
      return _finishRound(working);
    }

    return _continuePostCaptureEffects(working);
  }

  FishingState _continuePostCaptureEffects(FishingState state) {
    final trick = state.currentTrick!;

    // 1) Se alguma Boia "Definir cor" foi jogada, pausa para o dono escolher a cor!
    if (trick.pendingCallColorPlayerIds.isNotEmpty) {
      final callerId = trick.pendingCallColorPlayerIds.first;
      final callerName = state.playerById(callerId)?.name ?? '';
      final callerIdx = state.players.indexWhere((p) => p.id == callerId);
      return state.copyWith(
        phase: FishingPhase.waitingCallColor,
        currentTurnIndex: callerIdx >= 0 ? callerIdx : state.currentTurnIndex,
        lastAnnouncement:
            'Boia de Cor! $callerName deve escolher a cor (ou Trunfo) da próxima vaza.',
      );
    }

    // 2) Se a Boia "Passar 1 carta à esquerda" foi jogada, pausa em PASS_CARD_PHASE!
    if (trick.pendingPassCardLeft) {
      return state.copyWith(
        phase: FishingPhase.passCardLeft,
        lastAnnouncement:
            'Boia de Troca! Todos escolhem simultaneamente 1 carta para passar à esquerda.',
      );
    }

    return _startNextTrick(state);
  }

  FishingState _startNextTrick(FishingState state) {
    final prev = state.currentTrick!;
    final nextMods = prev.modifiersForNextTrick;
    final nextLeaderId = nextMods.overrideLeaderId ?? prev.resolvedWinnerId!;
    final leaderIdx = state.players.indexWhere((p) => p.id == nextLeaderId);
    final leaderName = state.playerById(nextLeaderId)?.name ?? '';

    final extraInfo = <String>[];
    if (nextMods.forcedColor != null) {
      extraInfo.add('Cor obrigatória: ${nextMods.forcedColor!.shortColorName}');
    }
    if (nextMods.lowestWins) {
      extraInfo.add('MENOR carta vence');
    }
    if (nextMods.overrideLeaderId != null) {
      extraInfo.add('$leaderName inicia por Boia');
    }

    final suffix = extraInfo.isEmpty ? '' : ' (${extraInfo.join(" • ")})';
    final msg = 'Vaza #${prev.trickNumber + 1}: $leaderName começa$suffix.';

    return state.copyWith(
      phase: FishingPhase.trickPlay,
      currentTurnIndex: leaderIdx >= 0 ? leaderIdx : 0,
      currentTrick: FishingTrick(
        trickNumber: prev.trickNumber + 1,
        leadPlayerId: nextLeaderId,
        modifiersForThisTrick: nextMods,
      ),
      lastAnnouncement: msg,
    );
  }

  /// Fase 4 & 5: ROUND_END + REFILL_HANDS (ou GAME_OVER após 8ª rodada / Overfishing).
  FishingState _finishRound(FishingState state) {
    final completedRound = state.round;
    final roundLines = <String>[];

    // 1) Pontuação (+1 por carta no Pescador) & transferência para baixo do Barco!
    final updatedPlayers = <FishingPlayer>[];
    for (final p in state.players) {
      final caughtCount = p.fisherNet.length;
      final netRoundScore = caughtCount + p.currentRoundPenalty;
      final newTotal = p.score + caughtCount;

      final shuffledCaught = [...p.fisherNet]..shuffle(_rng);
      // Regra oficial: cartas recém-capturadas vão ABAIXO das cartas antigas do Barco!
      final newBoatStock = [...p.boatStock, ...shuffledCaught];

      roundLines.add('${p.name}: +$caughtCount cartas (total $newTotal pts)');
      updatedPlayers.add(p.copyWith(
        score: newTotal,
        roundScores: [...p.roundScores, netRoundScore],
        currentRoundPenalty: 0,
        fisherNet: const [],
        fisherNetCount: 0,
        boatStock: newBoatStock,
        boatStockCount: newBoatStock.length,
      ));
    }

    var working = state.copyWith(
      players: updatedPlayers,
      logs: _appendLog(
        state.logs,
        'Fim da Rodada $completedRound: ${roundLines.join(" | ")}',
      ),
    );

    // 2) Se terminou a 8ª rodada -> GAME_OVER!
    if (completedRound >= working.maxRounds) {
      return _finalizeGameOver(working, overfishing: false);
    }

    // 3) REFILL_HANDS para a próxima rodada (com clique manual no Barco e no Oceano)!
    final nextRound = completedRound + 1;
    final targetHand = handSizeForRound(working.players.length, nextRound);

    final boatNeeds = <String, int>{};
    final oceanNeeds = <String, int>{};
    int totalDeficit = 0;

    for (final p in working.players) {
      final takeFromBoat = min(targetHand, p.boatStock.length);
      final missing = targetHand - takeFromBoat;
      if (takeFromBoat > 0) {
        boatNeeds[p.id] = takeFromBoat;
      }
      if (missing > 0) {
        oceanNeeds[p.id] = missing;
        totalDeficit += missing;
      }
    }

    // Exceção oficial (Pesca Predatória / Overfishing):
    // Se o Ocean Stack não tem cartas suficientes para todos completarem suas mãos -> GAME_OVER!
    if (totalDeficit > working.oceanStack.length) {
      return _finalizeGameOver(working, overfishing: true);
    }

    // Ordem oficial de compra do Oceano (`regras4.png`):
    // 1º quem precisa de MAIS cartas; empate -> quem jogou mais cedo na última vaza!
    final oceanQueue = oceanNeeds.keys.toList()
      ..sort((a, b) {
        final cmp = oceanNeeds[b]!.compareTo(oceanNeeds[a]!);
        if (cmp != 0) return cmp;
        return _earlierInLastTrick(working.lastTrickPlayOrder, a, b);
      });

    final msg =
        'Rodada $nextRound/${working.maxRounds} ($targetHand cartas)! Clique no Baralho do Barco ou no Oceano para comprar suas novas cartas.';

    return working.copyWith(
      phase: FishingPhase.refillHands,
      round: nextRound,
      clearCurrentTrick: true,
      pendingRefillBoat: boatNeeds,
      pendingRefillOcean: oceanNeeds,
      oceanRefillQueue: oceanQueue,
      lastAnnouncement: msg,
      logs: _appendLog(working.logs, msg),
    );
  }

  FishingState _checkRefillComplete(FishingState state) {
    if (state.pendingRefillBoat.isNotEmpty ||
        state.oceanRefillQueue.isNotEmpty) {
      final nextOcean = state.nextOceanDrawerId;
      if (nextOcean != null) {
        final who = state.playerById(nextOcean)?.name ?? '';
        final qty = state.oceanDrawNeededFor(nextOcean);
        return state.copyWith(
          lastAnnouncement:
              'Compra de cartas (Rodada ${state.round}/${state.maxRounds}): vez de $who comprar $qty carta(s) do Oceano.',
        );
      }
      return state;
    }

    // Todos completaram suas mãos -> inicia a 1ª vaza da nova rodada!
    // Quem abre: menor pontuação total; empate -> quem jogou mais cedo na última vaza!
    final sortedForStart = [...state.players]
      ..sort((a, b) {
        final cmp = a.score.compareTo(b.score);
        if (cmp != 0) return cmp;
        return _earlierInLastTrick(state.lastTrickPlayOrder, a.id, b.id);
      });
    final starter = sortedForStart.first;
    final starterIdx = state.players.indexWhere((p) => p.id == starter.id);
    final targetHand = handSizeForRound(state.players.length, state.round);

    final msg =
        'Rodada ${state.round}/${state.maxRounds} pronta ($targetHand cartas • Oceano: ${state.oceanStack.length})! ${starter.name} (menor placar: ${starter.score} pts) começa.';

    return state.copyWith(
      phase: FishingPhase.trickPlay,
      currentTurnIndex: starterIdx >= 0 ? starterIdx : 0,
      currentTrick: FishingTrick(
        trickNumber: 1,
        leadPlayerId: starter.id,
      ),
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    );
  }

  FishingState _finalizeGameOver(FishingState state,
      {required bool overfishing}) {
    final maxScore = state.players.map((p) => p.score).reduce(max);
    final winners =
        state.players.where((p) => p.score == maxScore).toList();
    final winnerIds = winners.map((p) => p.id).toList();
    final winnerNames = winners.map((p) => p.name).join(' e ');

    final reason = overfishing
        ? 'Pesca Predatória (Oceano insuficiente para completar as mãos)!'
        : 'Fim da ${state.maxRounds}ª rodada!';
    final msg = winners.length > 1
        ? '$reason Empate na liderança: $winnerNames venceram com $maxScore pts!'
        : '$reason $winnerNames venceu o Fishing com $maxScore pts!';

    return state.copyWith(
      phase: FishingPhase.gameOver,
      overfishingEnded: overfishing,
      clearCurrentTrick: true,
      winnerIds: winnerIds,
      lastWinnerId: winnerIds.first,
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    );
  }

  String _determineTrickWinnerId(FishingTrick trick) {
    final plays = trick.plays;
    final lowestWins = trick.modifiersForThisTrick.lowestWins;
    final effectiveLed = trick.effectiveLedColor;

    // 1) Trunfos Verdes com valor > 0 (ignora carta 0)
    final trumps = plays
        .where((p) => !p.card.isBuoy && p.card.isTrump && (p.card.value ?? 0) > 0)
        .toList();
    if (trumps.isNotEmpty) {
      trumps.sort((a, b) => lowestWins
          ? a.card.value!.compareTo(b.card.value!)
          : b.card.value!.compareTo(a.card.value!));
      return trumps.first.playerId;
    }

    // 2) Cartas do naipe puxado (ou cor forçada) com valor > 0 (ignora carta 0)
    if (effectiveLed != null) {
      final matching = plays
          .where((p) =>
              !p.card.isBuoy &&
              p.card.suit == effectiveLed &&
              (p.card.value ?? 0) > 0)
          .toList();
      if (matching.isNotEmpty) {
        matching.sort((a, b) => lowestWins
            ? a.card.value!.compareTo(b.card.value!)
            : b.card.value!.compareTo(a.card.value!));
        return matching.first.playerId;
      }
    }

    // 3) Se ninguém seguiu nem trunfou uma cor forçada -> quem chamou a cor vence! (`regras6.png`)
    if (trick.modifiersForThisTrick.forcedColor != null &&
        trick.modifiersForThisTrick.forcedColorCallerId != null) {
      return trick.modifiersForThisTrick.forcedColorCallerId!;
    }

    // 4) Apenas Boias (ou 0s + Boias) na vaza -> 1ª Boia jogada vence (`regras5.png`), ou 1º jogador!
    final firstBuoy = plays.where((p) => p.card.isBuoy).toList();
    if (firstBuoy.isNotEmpty) {
      return firstBuoy.first.playerId;
    }
    return plays.first.playerId;
  }

  FishingState _addCardsToFisherNet(
    FishingState state,
    String playerId,
    List<FishingCard> captured,
  ) {
    final player = state.playerById(playerId);
    if (player == null || captured.isEmpty) return state;

    int minusThreeHits = 0;
    for (final c in captured) {
      if (c.isMinusThree) minusThreeHits++;
    }
    final penalty = minusThreeHits * -3;
    final nextNet = [...player.fisherNet, ...captured];
    final updatedPlayer = player.copyWith(
      fisherNet: nextNet,
      fisherNetCount: nextNet.length,
      score: player.score + penalty,
      currentRoundPenalty: player.currentRoundPenalty + penalty,
    );

    var working = _replacePlayer(state, updatedPlayer);
    if (penalty < 0) {
      working = working.copyWith(
        logs: _appendLog(
          working.logs,
          '${player.name} capturou Boia -3 → $penalty pontos imediatos!',
        ),
      );
    }
    return working;
  }

  // ==================== BOTS OPCIONAIS APENAS PARA TESTAR SOZINHO ====================
  // Nota: NUNCA executa ações por jogadores humanos (`!player.isBot`).

  FishingState? stepBotIfNeeded(FishingState state) {
    if (state.phase == FishingPhase.lobby ||
        state.phase == FishingPhase.gameOver) {
      return null;
    }

    if (state.phase == FishingPhase.trickPlay) {
      final actor = state.currentTurnPlayer;
      if (actor == null || !actor.isBot) return null;
      final legal = legalCardsForPlayer(state, actor.id);
      if (legal.isEmpty) return null;
      final pick = legal[_rng.nextInt(legal.length)];
      return playCard(state, playerId: actor.id, cardId: pick.id).state;
    }

    if (state.phase == FishingPhase.waitingZeroChoice) {
      final activeZero = state.currentTrick?.activeZeroChoicePlay;
      if (activeZero == null) return null;
      final actor = state.playerById(activeZero.playerId);
      if (actor == null || !actor.isBot) return null;
      final available = state.currentTrick!.remainingCards
          .where((c) => c.id != activeZero.card.id)
          .toList();
      if (available.isEmpty) return null;
      // Bot evita pegar -3 se houver outra opção
      final safe = available.where((c) => !c.isMinusThree).toList();
      final pool = safe.isNotEmpty ? safe : available;
      pool.sort((a, b) => (b.value ?? 5).compareTo(a.value ?? 5));
      return chooseZeroCapture(state, playerId: actor.id, cardId: pool.first.id)
          .state;
    }

    if (state.phase == FishingPhase.waitingCallColor) {
      final callerId = state.currentTrick?.activeCallColorPlayerId;
      if (callerId == null) return null;
      final actor = state.playerById(callerId);
      if (actor == null || !actor.isBot) return null;
      // Escolhe a cor com mais cartas na mão
      final counts = <FishingSuit, int>{
        for (final s in FishingSuitX.callableColors) s: 0,
      };
      for (final c in actor.hand) {
        if (counts.containsKey(c.suit)) {
          counts[c.suit] = counts[c.suit]! + 1;
        }
      }
      var bestSuit = FishingSuit.caranguejo;
      int bestCount = -1;
      for (final e in counts.entries) {
        if (e.value > bestCount) {
          bestCount = e.value;
          bestSuit = e.key;
        }
      }
      return chooseNextTrickColor(state, playerId: actor.id, color: bestSuit)
          .state;
    }

    if (state.phase == FishingPhase.refillHands) {
      // Bots compram primeiro do Barco e depois (na sua vez da fila) do Oceano
      for (final p in state.players) {
        if (p.isBot && state.canPlayerDrawFromBoat(p.id)) {
          return drawFromBoat(state, p.id).state;
        }
      }
      final nextOceanId = state.nextOceanDrawerId;
      if (nextOceanId != null) {
        final nextP = state.playerById(nextOceanId);
        if (nextP != null &&
            nextP.isBot &&
            state.canPlayerDrawFromOcean(nextP.id)) {
          return drawFromOcean(state, nextP.id).state;
        }
      }
      return null;
    }

    if (state.phase == FishingPhase.passCardLeft) {
      final trick = state.currentTrick;
      if (trick == null) return null;
      for (final p in state.players) {
        if (p.isBot && !trick.pendingPassChoices.containsKey(p.id)) {
          if (p.hand.isEmpty) continue;
          // Bot passa sua carta mais fraca (ou -3 se tiver)
          final sorted = [...p.hand]..sort((a, b) {
              if (a.isMinusThree && !b.isMinusThree) return -1;
              if (!a.isMinusThree && b.isMinusThree) return 1;
              return (a.value ?? 99).compareTo(b.value ?? 99);
            });
          return submitPassCardLeft(state,
                  playerId: p.id, cardId: sorted.first.id)
              .state;
        }
      }
      return null;
    }

    return null;
  }

  // ==================== UTILITÁRIOS INTERNOS ====================

  int _earlierInLastTrick(List<String> order, String a, String b) {
    final ia = order.indexOf(a);
    final ib = order.indexOf(b);
    final ra = ia < 0 ? 999 : ia;
    final rb = ib < 0 ? 999 : ib;
    return ra.compareTo(rb);
  }

  FishingState _replacePlayer(FishingState state, FishingPlayer updated) {
    return state.copyWith(
      players: state.players
          .map((p) => p.id == updated.id ? updated : p)
          .toList(),
    );
  }

  FishingLogEntry _log(String text) => FishingLogEntry(
        id: 'fl_${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(99999)}',
        text: text,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      );

  List<FishingLogEntry> _appendLog(List<FishingLogEntry> logs, String text) {
    final next = [...logs, _log(text)];
    return next.length > 100 ? next.sublist(next.length - 100) : next;
  }
}
