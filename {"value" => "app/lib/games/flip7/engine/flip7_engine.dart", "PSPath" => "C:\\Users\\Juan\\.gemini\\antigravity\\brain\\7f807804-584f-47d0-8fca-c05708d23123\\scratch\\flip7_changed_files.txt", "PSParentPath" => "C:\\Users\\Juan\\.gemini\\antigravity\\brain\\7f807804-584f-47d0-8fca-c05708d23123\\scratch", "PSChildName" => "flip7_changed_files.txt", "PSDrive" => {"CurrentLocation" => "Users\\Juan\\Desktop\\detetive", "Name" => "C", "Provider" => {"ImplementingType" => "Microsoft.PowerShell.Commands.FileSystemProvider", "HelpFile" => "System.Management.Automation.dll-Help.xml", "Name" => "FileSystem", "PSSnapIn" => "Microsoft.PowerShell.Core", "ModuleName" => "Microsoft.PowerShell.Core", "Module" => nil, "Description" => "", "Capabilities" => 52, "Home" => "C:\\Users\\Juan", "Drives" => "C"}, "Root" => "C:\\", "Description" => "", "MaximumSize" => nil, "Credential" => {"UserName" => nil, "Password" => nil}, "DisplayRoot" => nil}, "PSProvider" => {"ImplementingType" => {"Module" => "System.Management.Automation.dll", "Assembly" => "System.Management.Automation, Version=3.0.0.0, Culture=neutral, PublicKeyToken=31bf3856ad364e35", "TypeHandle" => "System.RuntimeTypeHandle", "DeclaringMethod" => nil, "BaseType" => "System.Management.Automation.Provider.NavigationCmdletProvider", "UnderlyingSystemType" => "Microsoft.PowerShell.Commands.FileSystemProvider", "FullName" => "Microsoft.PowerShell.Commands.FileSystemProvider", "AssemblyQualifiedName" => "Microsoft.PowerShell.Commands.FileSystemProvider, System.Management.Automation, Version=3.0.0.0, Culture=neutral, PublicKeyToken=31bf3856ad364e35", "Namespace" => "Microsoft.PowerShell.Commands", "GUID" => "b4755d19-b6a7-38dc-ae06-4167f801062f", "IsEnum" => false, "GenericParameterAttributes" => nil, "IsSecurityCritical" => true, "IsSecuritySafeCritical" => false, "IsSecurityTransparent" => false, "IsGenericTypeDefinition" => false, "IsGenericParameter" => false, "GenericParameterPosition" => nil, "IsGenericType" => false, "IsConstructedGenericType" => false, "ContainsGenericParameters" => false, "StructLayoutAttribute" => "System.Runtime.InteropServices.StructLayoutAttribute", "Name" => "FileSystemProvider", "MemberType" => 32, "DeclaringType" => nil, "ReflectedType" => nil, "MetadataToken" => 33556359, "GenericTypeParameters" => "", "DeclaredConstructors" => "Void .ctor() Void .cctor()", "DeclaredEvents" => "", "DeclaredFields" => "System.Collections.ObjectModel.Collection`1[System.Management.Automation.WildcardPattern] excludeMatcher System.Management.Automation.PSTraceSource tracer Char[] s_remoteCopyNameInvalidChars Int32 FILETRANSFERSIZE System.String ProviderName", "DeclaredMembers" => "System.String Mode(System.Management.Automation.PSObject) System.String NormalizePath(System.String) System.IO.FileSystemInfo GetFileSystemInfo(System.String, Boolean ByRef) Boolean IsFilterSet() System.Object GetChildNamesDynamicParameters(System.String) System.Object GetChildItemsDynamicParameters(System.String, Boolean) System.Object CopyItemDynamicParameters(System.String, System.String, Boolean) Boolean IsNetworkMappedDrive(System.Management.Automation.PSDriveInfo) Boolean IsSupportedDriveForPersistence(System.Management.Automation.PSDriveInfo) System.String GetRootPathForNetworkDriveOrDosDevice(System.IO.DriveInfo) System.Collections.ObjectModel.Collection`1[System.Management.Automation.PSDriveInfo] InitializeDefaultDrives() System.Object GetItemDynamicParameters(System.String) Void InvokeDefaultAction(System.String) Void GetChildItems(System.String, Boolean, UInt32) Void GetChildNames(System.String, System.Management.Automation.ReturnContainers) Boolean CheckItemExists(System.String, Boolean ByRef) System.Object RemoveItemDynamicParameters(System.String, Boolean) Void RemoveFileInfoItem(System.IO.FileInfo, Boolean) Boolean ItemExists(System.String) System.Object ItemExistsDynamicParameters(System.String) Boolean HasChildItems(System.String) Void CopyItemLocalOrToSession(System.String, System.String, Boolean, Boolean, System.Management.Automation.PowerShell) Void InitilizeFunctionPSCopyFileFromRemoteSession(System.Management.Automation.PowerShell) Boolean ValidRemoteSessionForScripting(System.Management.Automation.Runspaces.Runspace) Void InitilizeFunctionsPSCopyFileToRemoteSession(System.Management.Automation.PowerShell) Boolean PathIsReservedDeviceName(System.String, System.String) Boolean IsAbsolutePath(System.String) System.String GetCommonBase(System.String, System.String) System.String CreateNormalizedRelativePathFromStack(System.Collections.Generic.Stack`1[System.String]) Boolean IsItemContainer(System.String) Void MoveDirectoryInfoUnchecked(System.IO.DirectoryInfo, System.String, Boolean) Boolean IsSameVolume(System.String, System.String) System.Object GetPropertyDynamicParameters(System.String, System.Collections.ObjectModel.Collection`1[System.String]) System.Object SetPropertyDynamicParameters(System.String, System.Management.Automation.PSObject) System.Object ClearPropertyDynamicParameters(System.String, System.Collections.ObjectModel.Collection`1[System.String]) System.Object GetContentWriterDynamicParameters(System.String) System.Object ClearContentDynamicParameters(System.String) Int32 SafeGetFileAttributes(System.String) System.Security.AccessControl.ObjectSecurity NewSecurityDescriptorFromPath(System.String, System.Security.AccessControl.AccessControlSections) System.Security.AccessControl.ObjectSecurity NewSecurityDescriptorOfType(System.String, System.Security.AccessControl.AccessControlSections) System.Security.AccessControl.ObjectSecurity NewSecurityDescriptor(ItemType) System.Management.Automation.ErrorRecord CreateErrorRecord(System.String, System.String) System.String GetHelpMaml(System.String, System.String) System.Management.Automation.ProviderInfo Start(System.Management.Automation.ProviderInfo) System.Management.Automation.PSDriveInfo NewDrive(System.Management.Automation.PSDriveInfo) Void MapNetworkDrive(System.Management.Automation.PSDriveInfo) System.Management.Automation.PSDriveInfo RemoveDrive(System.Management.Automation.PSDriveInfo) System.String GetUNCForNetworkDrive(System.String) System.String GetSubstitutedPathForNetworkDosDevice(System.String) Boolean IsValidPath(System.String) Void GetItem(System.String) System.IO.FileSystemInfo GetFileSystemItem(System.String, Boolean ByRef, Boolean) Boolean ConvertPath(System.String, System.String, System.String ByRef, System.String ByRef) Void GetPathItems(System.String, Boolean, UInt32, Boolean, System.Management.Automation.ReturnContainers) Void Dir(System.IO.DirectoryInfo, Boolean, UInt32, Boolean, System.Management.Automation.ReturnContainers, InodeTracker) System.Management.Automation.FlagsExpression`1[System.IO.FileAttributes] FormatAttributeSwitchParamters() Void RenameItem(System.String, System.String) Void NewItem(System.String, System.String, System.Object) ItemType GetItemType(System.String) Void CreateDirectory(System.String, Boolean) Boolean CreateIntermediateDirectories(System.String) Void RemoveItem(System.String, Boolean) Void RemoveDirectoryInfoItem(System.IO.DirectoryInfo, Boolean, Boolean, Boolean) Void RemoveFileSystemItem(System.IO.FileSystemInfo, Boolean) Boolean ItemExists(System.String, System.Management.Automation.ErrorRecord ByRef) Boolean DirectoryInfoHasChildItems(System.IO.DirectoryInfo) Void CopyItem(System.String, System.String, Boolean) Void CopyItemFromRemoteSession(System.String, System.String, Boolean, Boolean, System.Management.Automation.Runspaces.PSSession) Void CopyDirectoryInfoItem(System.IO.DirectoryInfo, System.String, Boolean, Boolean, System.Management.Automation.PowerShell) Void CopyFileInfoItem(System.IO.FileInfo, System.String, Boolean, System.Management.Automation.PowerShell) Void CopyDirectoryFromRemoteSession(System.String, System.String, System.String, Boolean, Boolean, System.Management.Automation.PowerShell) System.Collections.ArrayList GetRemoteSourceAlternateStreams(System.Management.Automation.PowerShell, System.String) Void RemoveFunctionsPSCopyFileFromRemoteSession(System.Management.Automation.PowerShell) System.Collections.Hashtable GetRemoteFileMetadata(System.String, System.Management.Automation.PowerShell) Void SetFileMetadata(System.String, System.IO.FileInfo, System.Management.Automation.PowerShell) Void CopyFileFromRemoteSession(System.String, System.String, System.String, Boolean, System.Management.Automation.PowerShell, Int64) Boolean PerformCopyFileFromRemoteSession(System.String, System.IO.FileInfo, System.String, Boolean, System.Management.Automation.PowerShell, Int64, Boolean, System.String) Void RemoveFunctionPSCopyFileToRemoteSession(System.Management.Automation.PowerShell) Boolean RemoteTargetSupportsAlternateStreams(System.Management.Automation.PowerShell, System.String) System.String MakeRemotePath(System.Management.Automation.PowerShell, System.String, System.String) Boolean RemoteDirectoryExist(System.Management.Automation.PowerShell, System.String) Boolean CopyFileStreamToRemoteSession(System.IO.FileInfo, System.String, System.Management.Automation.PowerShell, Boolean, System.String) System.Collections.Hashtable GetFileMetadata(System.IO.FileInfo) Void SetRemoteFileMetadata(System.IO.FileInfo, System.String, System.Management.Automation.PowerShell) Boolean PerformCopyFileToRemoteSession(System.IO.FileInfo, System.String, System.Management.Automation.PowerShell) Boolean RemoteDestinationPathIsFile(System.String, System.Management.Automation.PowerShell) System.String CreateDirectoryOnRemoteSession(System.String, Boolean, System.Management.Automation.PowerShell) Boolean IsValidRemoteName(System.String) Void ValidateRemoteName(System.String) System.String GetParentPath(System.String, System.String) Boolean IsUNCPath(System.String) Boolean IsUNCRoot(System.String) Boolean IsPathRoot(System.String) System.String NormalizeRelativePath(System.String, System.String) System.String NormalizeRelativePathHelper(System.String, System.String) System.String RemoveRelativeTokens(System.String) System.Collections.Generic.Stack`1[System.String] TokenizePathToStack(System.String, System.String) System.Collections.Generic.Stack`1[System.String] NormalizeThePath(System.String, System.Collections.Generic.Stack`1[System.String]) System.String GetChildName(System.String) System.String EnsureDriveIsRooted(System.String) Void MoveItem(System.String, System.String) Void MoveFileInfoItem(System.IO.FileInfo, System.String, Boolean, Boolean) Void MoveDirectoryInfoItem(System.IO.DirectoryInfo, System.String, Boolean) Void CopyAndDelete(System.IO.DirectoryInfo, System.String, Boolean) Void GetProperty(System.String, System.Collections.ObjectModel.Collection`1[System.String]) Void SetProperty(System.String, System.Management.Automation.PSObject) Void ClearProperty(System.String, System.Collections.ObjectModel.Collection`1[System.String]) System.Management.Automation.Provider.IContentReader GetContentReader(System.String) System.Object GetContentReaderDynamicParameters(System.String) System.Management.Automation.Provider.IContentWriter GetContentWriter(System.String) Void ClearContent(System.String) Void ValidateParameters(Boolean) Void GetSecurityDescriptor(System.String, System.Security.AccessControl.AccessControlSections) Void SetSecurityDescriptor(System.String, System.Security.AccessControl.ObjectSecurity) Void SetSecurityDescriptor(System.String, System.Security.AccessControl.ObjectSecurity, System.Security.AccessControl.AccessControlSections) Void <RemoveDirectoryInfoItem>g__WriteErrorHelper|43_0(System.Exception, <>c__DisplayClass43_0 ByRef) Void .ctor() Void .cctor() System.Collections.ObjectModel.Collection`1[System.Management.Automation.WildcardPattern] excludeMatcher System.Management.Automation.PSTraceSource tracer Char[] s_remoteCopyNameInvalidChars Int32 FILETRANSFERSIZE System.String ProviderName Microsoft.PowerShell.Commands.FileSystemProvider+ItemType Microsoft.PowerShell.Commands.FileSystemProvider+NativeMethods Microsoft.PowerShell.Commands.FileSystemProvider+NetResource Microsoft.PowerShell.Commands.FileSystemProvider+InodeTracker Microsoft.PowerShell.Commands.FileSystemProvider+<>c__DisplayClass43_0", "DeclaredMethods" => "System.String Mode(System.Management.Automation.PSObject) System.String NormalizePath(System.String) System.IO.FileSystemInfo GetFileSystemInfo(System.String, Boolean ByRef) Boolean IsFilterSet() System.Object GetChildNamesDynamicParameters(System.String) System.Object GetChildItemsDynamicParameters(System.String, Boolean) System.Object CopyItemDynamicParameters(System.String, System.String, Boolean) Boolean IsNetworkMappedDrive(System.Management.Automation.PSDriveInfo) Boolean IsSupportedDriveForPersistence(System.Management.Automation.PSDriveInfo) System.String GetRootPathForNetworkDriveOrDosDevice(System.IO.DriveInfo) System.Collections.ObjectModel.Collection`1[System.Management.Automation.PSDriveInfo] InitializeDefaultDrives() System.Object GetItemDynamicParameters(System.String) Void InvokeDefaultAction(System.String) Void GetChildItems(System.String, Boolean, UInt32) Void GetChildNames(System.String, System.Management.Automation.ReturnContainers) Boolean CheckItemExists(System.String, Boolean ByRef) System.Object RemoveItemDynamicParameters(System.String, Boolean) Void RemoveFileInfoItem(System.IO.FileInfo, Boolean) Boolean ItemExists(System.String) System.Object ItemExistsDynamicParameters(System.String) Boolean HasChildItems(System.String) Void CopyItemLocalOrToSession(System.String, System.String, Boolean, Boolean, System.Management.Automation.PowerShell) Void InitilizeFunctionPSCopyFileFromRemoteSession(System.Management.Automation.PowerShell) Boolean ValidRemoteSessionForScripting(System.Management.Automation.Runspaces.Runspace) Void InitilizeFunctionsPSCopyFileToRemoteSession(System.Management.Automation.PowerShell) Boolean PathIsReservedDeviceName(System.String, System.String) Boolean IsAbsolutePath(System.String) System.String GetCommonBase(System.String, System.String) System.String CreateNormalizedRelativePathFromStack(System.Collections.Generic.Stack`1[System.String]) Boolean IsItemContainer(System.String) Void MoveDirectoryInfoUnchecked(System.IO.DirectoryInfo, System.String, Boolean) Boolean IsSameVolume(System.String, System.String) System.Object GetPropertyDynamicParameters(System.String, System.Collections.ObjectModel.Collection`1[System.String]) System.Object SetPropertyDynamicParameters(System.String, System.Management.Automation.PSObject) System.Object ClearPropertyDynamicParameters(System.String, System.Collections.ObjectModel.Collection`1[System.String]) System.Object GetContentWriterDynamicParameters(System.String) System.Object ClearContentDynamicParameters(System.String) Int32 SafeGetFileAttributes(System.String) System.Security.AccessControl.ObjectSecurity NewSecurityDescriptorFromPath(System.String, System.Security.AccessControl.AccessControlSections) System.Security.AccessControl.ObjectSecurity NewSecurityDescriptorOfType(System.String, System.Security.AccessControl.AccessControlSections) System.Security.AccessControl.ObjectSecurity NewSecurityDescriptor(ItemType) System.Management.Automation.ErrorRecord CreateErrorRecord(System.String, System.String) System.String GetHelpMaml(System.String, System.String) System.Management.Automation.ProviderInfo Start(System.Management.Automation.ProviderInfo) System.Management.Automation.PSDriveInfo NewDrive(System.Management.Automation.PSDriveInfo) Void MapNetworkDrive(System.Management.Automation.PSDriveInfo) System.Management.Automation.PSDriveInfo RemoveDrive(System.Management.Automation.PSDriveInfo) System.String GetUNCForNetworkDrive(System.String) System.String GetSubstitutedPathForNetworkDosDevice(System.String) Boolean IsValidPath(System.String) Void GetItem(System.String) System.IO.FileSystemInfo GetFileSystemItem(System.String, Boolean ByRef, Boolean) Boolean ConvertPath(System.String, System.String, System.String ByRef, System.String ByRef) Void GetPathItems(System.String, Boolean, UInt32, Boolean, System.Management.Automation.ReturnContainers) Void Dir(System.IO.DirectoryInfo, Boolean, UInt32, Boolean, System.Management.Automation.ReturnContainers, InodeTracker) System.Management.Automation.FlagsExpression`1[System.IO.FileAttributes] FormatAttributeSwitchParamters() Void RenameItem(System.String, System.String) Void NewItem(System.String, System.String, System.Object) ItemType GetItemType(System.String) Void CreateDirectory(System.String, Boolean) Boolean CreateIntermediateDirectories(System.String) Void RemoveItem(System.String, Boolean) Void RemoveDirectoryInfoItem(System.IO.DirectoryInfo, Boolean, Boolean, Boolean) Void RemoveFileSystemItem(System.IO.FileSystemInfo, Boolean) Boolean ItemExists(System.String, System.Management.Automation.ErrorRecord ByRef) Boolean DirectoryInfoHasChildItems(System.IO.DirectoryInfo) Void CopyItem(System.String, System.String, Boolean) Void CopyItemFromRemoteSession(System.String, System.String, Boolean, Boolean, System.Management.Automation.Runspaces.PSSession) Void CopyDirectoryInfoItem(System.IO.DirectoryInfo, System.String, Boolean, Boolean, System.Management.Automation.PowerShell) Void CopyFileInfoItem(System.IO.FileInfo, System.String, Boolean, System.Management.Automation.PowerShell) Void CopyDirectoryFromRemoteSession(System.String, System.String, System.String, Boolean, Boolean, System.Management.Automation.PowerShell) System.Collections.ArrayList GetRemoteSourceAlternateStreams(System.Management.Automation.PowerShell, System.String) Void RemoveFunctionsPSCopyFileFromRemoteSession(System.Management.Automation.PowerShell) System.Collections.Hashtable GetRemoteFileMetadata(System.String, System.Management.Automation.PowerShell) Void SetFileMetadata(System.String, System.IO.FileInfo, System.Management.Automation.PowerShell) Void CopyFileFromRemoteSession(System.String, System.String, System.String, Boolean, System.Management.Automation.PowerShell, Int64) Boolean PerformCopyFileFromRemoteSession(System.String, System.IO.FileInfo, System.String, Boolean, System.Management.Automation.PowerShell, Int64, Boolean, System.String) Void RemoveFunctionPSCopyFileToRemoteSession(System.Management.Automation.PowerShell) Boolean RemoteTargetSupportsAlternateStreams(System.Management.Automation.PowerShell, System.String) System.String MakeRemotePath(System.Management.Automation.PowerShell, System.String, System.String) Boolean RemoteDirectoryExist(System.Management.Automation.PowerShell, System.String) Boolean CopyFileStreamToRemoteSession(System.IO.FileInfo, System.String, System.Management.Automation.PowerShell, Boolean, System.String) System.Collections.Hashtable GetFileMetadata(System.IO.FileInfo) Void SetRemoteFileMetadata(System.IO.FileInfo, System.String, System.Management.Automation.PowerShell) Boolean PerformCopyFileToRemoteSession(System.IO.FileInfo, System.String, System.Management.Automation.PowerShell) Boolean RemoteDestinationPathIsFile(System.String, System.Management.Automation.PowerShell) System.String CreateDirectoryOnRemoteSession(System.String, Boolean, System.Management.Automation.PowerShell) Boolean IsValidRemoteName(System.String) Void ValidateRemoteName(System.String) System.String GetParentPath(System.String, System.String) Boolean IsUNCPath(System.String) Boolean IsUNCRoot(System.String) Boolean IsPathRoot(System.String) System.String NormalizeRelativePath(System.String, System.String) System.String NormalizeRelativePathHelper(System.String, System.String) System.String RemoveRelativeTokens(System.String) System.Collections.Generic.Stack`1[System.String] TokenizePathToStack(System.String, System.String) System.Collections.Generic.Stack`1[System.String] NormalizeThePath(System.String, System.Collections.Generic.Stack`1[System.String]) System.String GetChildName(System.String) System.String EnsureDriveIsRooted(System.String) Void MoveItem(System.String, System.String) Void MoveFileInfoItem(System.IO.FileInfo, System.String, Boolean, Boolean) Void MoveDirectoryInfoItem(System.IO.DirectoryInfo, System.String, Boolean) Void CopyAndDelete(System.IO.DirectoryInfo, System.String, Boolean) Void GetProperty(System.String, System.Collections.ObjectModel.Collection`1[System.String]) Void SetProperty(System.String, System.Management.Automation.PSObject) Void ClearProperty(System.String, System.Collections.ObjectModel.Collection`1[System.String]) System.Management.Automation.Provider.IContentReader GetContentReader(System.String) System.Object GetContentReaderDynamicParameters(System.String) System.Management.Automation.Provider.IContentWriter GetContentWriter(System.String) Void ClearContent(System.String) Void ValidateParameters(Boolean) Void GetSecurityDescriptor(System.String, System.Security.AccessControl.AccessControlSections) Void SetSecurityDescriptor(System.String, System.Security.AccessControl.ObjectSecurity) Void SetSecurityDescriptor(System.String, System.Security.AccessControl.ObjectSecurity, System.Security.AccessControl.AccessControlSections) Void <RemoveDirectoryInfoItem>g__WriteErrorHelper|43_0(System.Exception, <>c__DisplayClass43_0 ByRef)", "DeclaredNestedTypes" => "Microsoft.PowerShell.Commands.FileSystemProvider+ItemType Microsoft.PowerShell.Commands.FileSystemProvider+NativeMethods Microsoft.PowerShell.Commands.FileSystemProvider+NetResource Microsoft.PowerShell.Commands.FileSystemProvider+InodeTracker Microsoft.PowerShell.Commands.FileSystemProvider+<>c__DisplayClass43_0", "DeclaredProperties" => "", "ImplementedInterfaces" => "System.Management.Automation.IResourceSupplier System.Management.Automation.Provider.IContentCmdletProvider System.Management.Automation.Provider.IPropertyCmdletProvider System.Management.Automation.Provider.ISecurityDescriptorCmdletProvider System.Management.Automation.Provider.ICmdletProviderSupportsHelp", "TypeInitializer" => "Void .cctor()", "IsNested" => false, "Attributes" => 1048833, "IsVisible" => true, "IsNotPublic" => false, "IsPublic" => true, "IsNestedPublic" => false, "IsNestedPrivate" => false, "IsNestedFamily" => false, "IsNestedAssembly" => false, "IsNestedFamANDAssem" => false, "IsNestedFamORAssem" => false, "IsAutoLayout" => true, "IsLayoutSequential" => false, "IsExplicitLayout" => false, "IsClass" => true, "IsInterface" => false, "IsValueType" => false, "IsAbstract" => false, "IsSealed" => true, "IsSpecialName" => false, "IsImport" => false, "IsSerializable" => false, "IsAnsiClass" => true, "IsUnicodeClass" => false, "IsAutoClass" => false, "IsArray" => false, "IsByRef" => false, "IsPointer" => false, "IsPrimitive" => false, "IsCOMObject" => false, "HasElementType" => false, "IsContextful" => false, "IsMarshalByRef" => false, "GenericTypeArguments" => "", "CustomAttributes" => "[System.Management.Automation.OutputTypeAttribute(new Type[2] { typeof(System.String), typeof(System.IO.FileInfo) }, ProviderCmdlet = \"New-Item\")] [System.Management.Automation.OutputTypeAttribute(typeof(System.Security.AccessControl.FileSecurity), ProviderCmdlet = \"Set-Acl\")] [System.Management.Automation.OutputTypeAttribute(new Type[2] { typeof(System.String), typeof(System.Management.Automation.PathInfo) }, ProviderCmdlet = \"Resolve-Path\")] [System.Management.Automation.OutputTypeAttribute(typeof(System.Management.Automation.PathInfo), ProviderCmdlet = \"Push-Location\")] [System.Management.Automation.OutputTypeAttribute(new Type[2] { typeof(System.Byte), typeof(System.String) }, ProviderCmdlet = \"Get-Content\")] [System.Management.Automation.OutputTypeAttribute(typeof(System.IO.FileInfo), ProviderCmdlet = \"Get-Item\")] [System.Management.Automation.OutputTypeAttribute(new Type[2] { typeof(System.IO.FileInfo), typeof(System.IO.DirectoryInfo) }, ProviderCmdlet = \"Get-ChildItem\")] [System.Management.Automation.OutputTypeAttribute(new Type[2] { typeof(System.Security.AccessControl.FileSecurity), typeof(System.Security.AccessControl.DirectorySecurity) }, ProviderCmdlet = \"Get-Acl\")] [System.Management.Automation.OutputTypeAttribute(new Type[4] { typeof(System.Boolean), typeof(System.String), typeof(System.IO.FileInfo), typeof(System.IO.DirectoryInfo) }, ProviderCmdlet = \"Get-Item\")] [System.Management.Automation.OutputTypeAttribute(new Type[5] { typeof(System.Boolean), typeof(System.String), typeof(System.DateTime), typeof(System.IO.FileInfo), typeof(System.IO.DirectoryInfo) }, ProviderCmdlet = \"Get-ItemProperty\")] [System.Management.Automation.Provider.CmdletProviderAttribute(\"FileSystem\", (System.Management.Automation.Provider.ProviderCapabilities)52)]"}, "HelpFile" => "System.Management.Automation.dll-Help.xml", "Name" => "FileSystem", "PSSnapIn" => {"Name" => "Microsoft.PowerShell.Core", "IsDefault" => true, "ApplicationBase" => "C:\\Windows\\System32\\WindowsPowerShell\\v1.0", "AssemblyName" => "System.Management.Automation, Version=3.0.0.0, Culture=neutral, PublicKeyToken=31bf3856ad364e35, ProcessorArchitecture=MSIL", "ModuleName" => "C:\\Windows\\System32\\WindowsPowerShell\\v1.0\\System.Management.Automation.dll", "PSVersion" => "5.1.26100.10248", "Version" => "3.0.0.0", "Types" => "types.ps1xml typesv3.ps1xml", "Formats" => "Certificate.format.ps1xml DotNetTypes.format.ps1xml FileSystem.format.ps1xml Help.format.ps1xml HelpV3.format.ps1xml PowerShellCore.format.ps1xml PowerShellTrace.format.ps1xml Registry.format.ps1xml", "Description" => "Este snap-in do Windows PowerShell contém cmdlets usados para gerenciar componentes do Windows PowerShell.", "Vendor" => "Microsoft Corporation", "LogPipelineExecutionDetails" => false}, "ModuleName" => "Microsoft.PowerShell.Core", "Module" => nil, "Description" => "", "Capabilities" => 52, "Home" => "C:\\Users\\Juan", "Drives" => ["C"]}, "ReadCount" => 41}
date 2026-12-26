import 'dart:math';

import '../data/flip7_catalog.dart';
import '../models/flip7_models.dart';

class Flip7EngineResult {
  final Flip7State state;
  final String? error;

  const Flip7EngineResult(this.state, {this.error});
  bool get isOk => error == null;
}

/// Motor oficial de regras do Flip 7 (Eric Olsen).
/// Gerencia exclusivamente o baralho de 94 cartas, distribuição inicial,
/// compra manual no baralho, detecção de estouro (Bust), ações (Freeze,
/// Flip Three, Second Chance), bônus Flip 7 (+15) e pontuação (meta 200 pts).
class Flip7Engine {
  static const int minPlayers = 3;
  static const int maxPlayers = 18;
  static const int defaultTargetScore = 200;

  final Random _rng;

  Flip7Engine({Random? random}) : _rng = random ?? Random();

  Flip7State createLobby({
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
    return Flip7State(
      roomCode: roomCode,
      roomName:
          roomName.trim().isEmpty ? 'Flip 7 #$roomCode' : roomName.trim(),
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: clamped,
      phase: Flip7Phase.lobby,
      players: [
        Flip7Player(
          id: hostId,
          name: hostName.trim().isEmpty ? 'Anfitrião' : hostName.trim(),
          isHost: true,
        ),
      ],
      logs: [
        _log(
            'Sala de Flip 7 criada via ${connectionType.label} ($hostIp:$hostPort).'),
      ],
    );
  }

  Flip7EngineResult addPlayer(
    Flip7State state, {
    required String playerId,
    required String name,
    bool isBot = false,
  }) {
    if (state.phase != Flip7Phase.lobby) {
      return Flip7EngineResult(state, error: 'A partida já foi iniciada.');
    }
    if (state.players.any((p) => p.id == playerId)) {
      return Flip7EngineResult(state);
    }
    if (state.players.length >= state.targetPlayerCount) {
      return Flip7EngineResult(state,
          error: 'Sala cheia (${state.targetPlayerCount} jogadores).');
    }
    final clean = name.trim().isEmpty
        ? 'Jogador ${state.players.length + 1}'
        : name.trim();
    return Flip7EngineResult(state.copyWith(
      players: [
        ...state.players,
        Flip7Player(id: playerId, name: clean, isBot: isBot),
      ],
      logs: _appendLog(state.logs, '$clean entrou na mesa de Flip 7.'),
    ));
  }

  Flip7EngineResult removePlayer(Flip7State state, String playerId) {
    if (state.phase != Flip7Phase.lobby) {
      return Flip7EngineResult(state.copyWith(
        players: state.players
            .map((p) => p.id == playerId ? p.copyWith(isConnected: false) : p)
            .toList(),
      ));
    }
    final removed = state.playerById(playerId);
    if (removed == null || removed.isHost) return Flip7EngineResult(state);
    return Flip7EngineResult(state.copyWith(
      players: state.players.where((p) => p.id != playerId).toList(),
      logs: _appendLog(state.logs, '${removed.name} saiu da sala.'),
    ));
  }

  Flip7EngineResult updateSettings(
    Flip7State state, {
    int? targetPlayerCount,
  }) {
    if (state.phase != Flip7Phase.lobby) {
      return Flip7EngineResult(state,
          error: 'Não é possível mudar configurações após iniciar.');
    }
    final count = targetPlayerCount ?? state.targetPlayerCount;
    if (count < minPlayers || count > maxPlayers) {
      return Flip7EngineResult(state,
          error: 'Flip 7 aceita entre $minPlayers e $maxPlayers jogadores.');
    }
    if (count < state.players.length) {
      return Flip7EngineResult(state,
          error: 'Já existem ${state.players.length} jogadores na sala.');
    }
    return Flip7EngineResult(state.copyWith(targetPlayerCount: count));
  }

  Flip7EngineResult toggleMute(
      Flip7State state, String playerId, bool isMuted) {
    return Flip7EngineResult(state.copyWith(
      players: state.players
          .map((p) => p.id == playerId ? p.copyWith(isMuted: isMuted) : p)
          .toList(),
    ));
  }

  /// Fase 1: SETUP — gera e embaralha as 94 cartas oficiais e inicia Rodada 1 em INITIAL_DEAL.
  Flip7EngineResult startGame(Flip7State state, {int? forceDealerIndex}) {
    final count = state.players.length;
    if (count < minPlayers || count > maxPlayers) {
      return Flip7EngineResult(
        state,
        error:
            'Flip 7 requer entre $minPlayers e $maxPlayers jogadores (atual: $count).',
      );
    }

    final deck = Flip7Catalog.buildOfficial94Deck()..shuffle(_rng);
    final dealerIdx = (forceDealerIndex != null &&
            forceDealerIndex >= 0 &&
            forceDealerIndex < count)
        ? forceDealerIndex
        : 0;

    final resetPlayers = state.players
        .map((p) => p.copyWith(
              totalScore: 0,
              roundScores: const [],
              lastRoundScore: 0,
              status: Flip7PlayerStatus.active,
              numberCards: const [],
              modifierCards: const [],
              clearSecondChance: true,
              actionCards: const [],
              clearBustedCard: true,
              flipThreeRemaining: 0,
            ))
        .toList();

    final baseState = state.copyWith(
      round: 1,
      targetScore: defaultTargetScore,
      dealerIndex: dealerIdx,
      deck: deck,
      deckCount: deck.length,
      discardPile: const [],
      discardCount: 0,
      clearLastDrawnCard: true,
      players: resetPlayers,
      clearFlip7Winner: true,
      winnerIds: const [],
    );

    return Flip7EngineResult(_beginInitialDeal(baseState));
  }

  /// Ação unificada de clicar no baralho para virar 1 carta (Initial Deal, Hit ou Flip Three!).
  Flip7EngineResult clickDeckToDraw(Flip7State state, String playerId) {
    if (state.phase == Flip7Phase.initialDeal) {
      if (state.initialDealQueue.isEmpty ||
          state.initialDealQueue.first != playerId) {
        final who = state.playerById(state.expectedDrawerPlayerId)?.name ?? '';
        return Flip7EngineResult(state,
            error: 'Aguarde $who virar a carta inicial.');
      }
      final nextQueue = state.initialDealQueue.sublist(1);
      final working = state.copyWith(
        initialDealQueue: nextQueue,
        resumeToInitialDeal: true,
      );
      return Flip7EngineResult(_drawOneCardForPlayer(working, playerId));
    }

    if (state.phase == Flip7Phase.playerTurn) {
      final actor = state.currentPlayer;
      if (actor == null || actor.id != playerId || !actor.isActive) {
        return Flip7EngineResult(state, error: 'Aguarde a sua vez de jogar!');
      }
      final working = state.copyWith(
        resumeToInitialDeal: false,
        returnTurnIndex: state.currentPlayerIndex,
      );
      return Flip7EngineResult(_drawOneCardForPlayer(working, playerId));
    }

    if (state.phase == Flip7Phase.flipThreeDraw) {
      if (state.flipThreeTargetId != playerId) {
        final who = state.playerById(state.flipThreeTargetId)?.name ?? '';
        return Flip7EngineResult(state,
            error: 'Aguarde $who virar as cartas do Flip Three!');
      }
      final target = state.playerById(playerId);
      if (target == null || !target.isActive || target.flipThreeRemaining <= 0) {
        return Flip7EngineResult(_afterFlipThreeOrAction(state));
      }
      final decremented = _replacePlayer(
        state,
        target.copyWith(flipThreeRemaining: target.flipThreeRemaining - 1),
      );
      return Flip7EngineResult(_drawOneCardForPlayer(decremented, playerId));
    }

    return Flip7EngineResult(state,
        error: 'Não é momento de comprar carta no baralho.');
  }

  /// Jogador ativo escolhe STAY (Parar e travar seus pontos na rodada).
  Flip7EngineResult stay(Flip7State state, String playerId) {
    if (state.phase != Flip7Phase.playerTurn) {
      return Flip7EngineResult(state, error: 'Não é momento de parar.');
    }
    final actor = state.currentPlayer;
    if (actor == null || actor.id != playerId || !actor.isActive) {
      return Flip7EngineResult(state, error: 'Aguarde a sua vez!');
    }
    // Regra oficial (Pág. 4): só pode escolher Stay se já tiver pelo menos 1 carta à sua frente.
    if (!actor.hasAnyTableCard) {
      return Flip7EngineResult(
        state,
        error:
            'Você precisa ter pelo menos 1 carta à sua frente antes de poder Parar (Stay). Clique no baralho!',
      );
    }

    final pts = actor.computeRoundScore();
    final updated = _replacePlayer(
      state,
      actor.copyWith(status: Flip7PlayerStatus.stayed),
    );
    final msg = '${actor.name} escolheu PARAR (Stay) garantindo $pts pts!';
    return Flip7EngineResult(_advanceToNextTurn(
      updated.copyWith(
        lastAnnouncement: msg,
        logs: _appendLog(updated.logs, msg),
      ),
      fromIndex: state.currentPlayerIndex,
    ));
  }

  /// Alvos elegíveis para a Carta de Ação em `pendingActionQueue.first`.
  List<Flip7Player> eligibleTargetsForActiveAction(Flip7State state) {
    final action = state.activePendingAction;
    if (state.phase != Flip7Phase.resolveAction || action == null) {
      return const [];
    }
    if (action.actionKind == Flip7ActionKind.secondChance) {
      return state.players
          .where((p) =>
              p.isActive &&
              p.id != action.ownerPlayerId &&
              !p.hasSecondChance)
          .toList();
    }
    // Freeze e Flip Three podem mirar QUALQUER jogador ativo (inclusive a si mesmo!)
    return state.activePlayers;
  }

  /// Fase 5: RESOLVE_ACTION — dono da carta de ação escolhe o alvo.
  Flip7EngineResult resolveActionTarget(
    Flip7State state, {
    required String playerId,
    required String targetPlayerId,
  }) {
    if (state.phase != Flip7Phase.resolveAction) {
      return Flip7EngineResult(state, error: 'Nenhuma ação aguardando alvo.');
    }
    final action = state.activePendingAction;
    if (action == null || action.ownerPlayerId != playerId) {
      return Flip7EngineResult(state,
          error: 'Aguarde o dono da carta de Ação escolher o alvo.');
    }
    final eligible = eligibleTargetsForActiveAction(state);
    if (!eligible.any((p) => p.id == targetPlayerId)) {
      return Flip7EngineResult(state, error: 'Alvo inválido para esta ação.');
    }

    final target = state.playerById(targetPlayerId)!;
    final owner = state.playerById(playerId)!;
    final remainingQueue = state.pendingActionQueue.sublist(1);

    if (action.actionKind == Flip7ActionKind.freeze) {
      final frozenPts = target.computeRoundScore();
      final updatedTarget = target.copyWith(
        status: Flip7PlayerStatus.frozen,
        actionCards: [...target.actionCards, action.card],
      );
      final msg =
          'FREEZE! ${owner.name} congelou ${target.name} (garantiu $frozenPts pts e saiu da rodada)!';
      final working = _replacePlayer(state, updatedTarget).copyWith(
        pendingActionQueue: remainingQueue,
        lastAnnouncement: msg,
        logs: _appendLog(state.logs, msg),
      );
      return Flip7EngineResult(_afterActionResolved(working));
    }

    if (action.actionKind == Flip7ActionKind.secondChance) {
      final updatedTarget = target.copyWith(secondChanceCard: action.card);
      final msg =
          '2ª CHANCE! ${owner.name} entregou a Second Chance para ${target.name}!';
      final working = _replacePlayer(state, updatedTarget).copyWith(
        pendingActionQueue: remainingQueue,
        lastAnnouncement: msg,
        logs: _appendLog(state.logs, msg),
      );
      return Flip7EngineResult(_afterActionResolved(working));
    }

    // Flip Three! Alvo precisa virar 3 cartas uma de cada vez clicando no baralho!
    final updatedTarget = target.copyWith(
      flipThreeRemaining: target.flipThreeRemaining + 3,
      actionCards: [...target.actionCards, action.card],
    );
    final msg =
        'FLIP THREE! ${owner.name} jogou Flip Three em ${target.name} — ${target.name}, clique no baralho para virar 3 cartas!';
    final working = _replacePlayer(state, updatedTarget).copyWith(
      phase: Flip7Phase.flipThreeDraw,
      flipThreeTargetId: target.id,
      pendingActionQueue: remainingQueue,
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    );
    return Flip7EngineResult(working);
  }

  /// Avança da tela de resumo de fim de rodada para a próxima rodada (novo Dealer à esquerda).
  Flip7EngineResult startNextRound(Flip7State state, String playerId) {
    if (state.phase != Flip7Phase.roundSummary) {
      return Flip7EngineResult(state,
          error: 'Não está aguardando início da próxima rodada.');
    }
    final requester = state.playerById(playerId);
    if (requester == null || (!requester.isHost && !requester.isBot)) {
      return Flip7EngineResult(state,
          error: 'Apenas o Anfitrião pode iniciar a próxima rodada.');
    }

    // Move todas as cartas da mesa para o descarte (NÃO embaralha no monte, conforme pág. 11!)
    final collectedDiscard = <Flip7Card>[...state.discardPile];
    final cleanedPlayers = <Flip7Player>[];
    for (final p in state.players) {
      collectedDiscard.addAll(p.allTableCards);
      cleanedPlayers.add(p.copyWith(
        status: Flip7PlayerStatus.active,
        numberCards: const [],
        modifierCards: const [],
        clearSecondChance: true,
        actionCards: const [],
        clearBustedCard: true,
        flipThreeRemaining: 0,
      ));
    }

    final nextDealerIdx = (state.dealerIndex + 1) % state.players.length;
    final nextState = state.copyWith(
      round: state.round + 1,
      dealerIndex: nextDealerIdx,
      discardPile: collectedDiscard,
      discardCount: collectedDiscard.length,
      clearLastDrawnCard: true,
      clearFlip7Winner: true,
      players: cleanedPlayers,
    );

    return Flip7EngineResult(_beginInitialDeal(nextState));
  }

  Flip7State resetToLobby(Flip7State state) {
    final resetPlayers = state.players
        .map((p) => p.copyWith(
              totalScore: 0,
              roundScores: const [],
              lastRoundScore: 0,
              status: Flip7PlayerStatus.active,
              numberCards: const [],
              modifierCards: const [],
              clearSecondChance: true,
              actionCards: const [],
              clearBustedCard: true,
              flipThreeRemaining: 0,
            ))
        .toList();
    return Flip7State(
      roomCode: state.roomCode,
      roomName: state.roomName,
      hostIp: state.hostIp,
      hostPort: state.hostPort,
      connectionType: state.connectionType,
      targetPlayerCount: state.targetPlayerCount,
      phase: Flip7Phase.lobby,
      players: resetPlayers,
      lastWinnerId: state.lastWinnerId,
      logs: _appendLog(state.logs, 'Nova partida de Flip 7 pronta no lobby!'),
    );
  }

  // ==================== MOTOR INTERNO (DRAW / BUST / FLIP 7 / ROUND END) ====================

  Flip7State _beginInitialDeal(Flip7State state) {
    final n = state.players.length;
    // Ordem horária começando à esquerda do Dealer, terminando no próprio Dealer
    final queue = <String>[];
    for (int offset = 1; offset <= n; offset++) {
      queue.add(state.players[(state.dealerIndex + offset) % n].id);
    }
    final firstName = state.playerById(queue.first)?.name ?? '';
    final dealerName = state.dealerPlayer?.name ?? '';
    final msg =
        'Rodada ${state.round} (Dealer: $dealerName) • Distribuição inicial: $firstName, clique no baralho para virar sua 1ª carta!';

    return state.copyWith(
      phase: Flip7Phase.initialDeal,
      initialDealQueue: queue,
      clearFlipThreeTarget: true,
      resumeToInitialDeal: true,
      clearReturnTurnIndex: true,
      pendingActionQueue: const [],
      currentPlayerIndex: (state.dealerIndex + 1) % n,
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, '--- Rodada ${state.round} iniciada (Dealer: $dealerName) ---'),
    );
  }

  Flip7State _drawOneCardForPlayer(Flip7State state, String playerId) {
    var working = _ensureDeckNotEmpty(state);
    if (working.deck.isEmpty) {
      // Caso extremo: todas as 94 cartas estão na mesa simultaneamente -> encerra rodada
      return _finishRound(working, flip7PlayerId: null);
    }

    final deck = [...working.deck];
    final drawn = deck.removeAt(0);
    working = working.copyWith(
      deck: deck,
      deckCount: deck.length,
      lastDrawnCard: drawn,
    );

    final player = working.playerById(playerId)!;
    final inFlipThree = working.phase == Flip7Phase.flipThreeDraw &&
        working.flipThreeTargetId == playerId;

    // 1) MODIFIER
    if (drawn.type == Flip7CardType.modifier) {
      final updatedPlayer = player.copyWith(
        modifierCards: [...player.modifierCards, drawn],
      );
      final msg = '${player.name} virou ${drawn.displayName}!';
      working = _replacePlayer(working, updatedPlayer).copyWith(
        lastAnnouncement: msg,
        logs: _appendLog(working.logs, msg),
      );
      return _afterCardDrawContinue(working, playerId, inFlipThree: inFlipThree);
    }

    // 2) NUMBER
    if (drawn.type == Flip7CardType.number) {
      final isDuplicate =
          player.numberCards.any((c) => c.numberValue == drawn.numberValue);

      if (isDuplicate) {
        if (player.hasSecondChance) {
          // SECOND CHANCE SALVA! Descarta a Second Chance + carta repetida e continua ativo!
          final scCard = player.secondChanceCard!;
          final updatedPlayer = player.copyWith(clearSecondChance: true);
          final nextDiscard = [...working.discardPile, scCard, drawn];
          final msg =
              '2ª CHANCE SALVOU! ${player.name} virou ${drawn.numberValue} repetido, descartou a Second Chance e continua na rodada!';
          working = _replacePlayer(working, updatedPlayer).copyWith(
            discardPile: nextDiscard,
            discardCount: nextDiscard.length,
            lastAnnouncement: msg,
            logs: _appendLog(working.logs, msg),
          );
          return _afterCardDrawContinue(working, playerId,
              inFlipThree: inFlipThree);
        } else {
          // BUST (ESTOUROU)! Marca 0 pts, para Flip Three e limpa ações enfileiradas deste jogador!
          final updatedPlayer = player.copyWith(
            status: Flip7PlayerStatus.busted,
            bustedCard: drawn,
            flipThreeRemaining: 0,
          );
          final msg =
              'ESTOUROU (BUST)! ${player.name} tirou ${drawn.numberValue} repetido e saiu da rodada com 0 pontos!';

          // Conforme regra oficial (Pág. 7): ações tiradas durante Flip Three só são resolvidas
          // se o jogador NÃO tiver estourado!
          final keptActions = inFlipThree
              ? working.pendingActionQueue
                  .where((a) => a.ownerPlayerId != playerId)
                  .toList()
              : working.pendingActionQueue;
          final droppedCards = inFlipThree
              ? working.pendingActionQueue
                  .where((a) => a.ownerPlayerId == playerId)
                  .map((a) => a.card)
                  .toList()
              : const <Flip7Card>[];

          working = _replacePlayer(working, updatedPlayer).copyWith(
            clearFlipThreeTarget: inFlipThree,
            pendingActionQueue: keptActions,
            discardPile: [...working.discardPile, ...droppedCards],
            discardCount: working.discardPile.length + droppedCards.length,
            lastAnnouncement: msg,
            logs: _appendLog(working.logs, msg),
          );
          return _afterFlipThreeOrAction(working);
        }
      }

      // Número inédito!
      final nextNumbers = [...player.numberCards, drawn];
      final updatedPlayer = player.copyWith(numberCards: nextNumbers);
      final msg =
          '${player.name} virou ${drawn.displayName} (${nextNumbers.length}/7 números únicos).';
      working = _replacePlayer(working, updatedPlayer).copyWith(
        lastAnnouncement: msg,
        logs: _appendLog(working.logs, msg),
      );

      // FLIP 7!! 7 números únicos encerram a rodada IMEDIATAMENTE com +15 pts de bônus!
      if (nextNumbers.length >= 7) {
        return _finishRound(working, flip7PlayerId: player.id);
      }

      return _afterCardDrawContinue(working, playerId, inFlipThree: inFlipThree);
    }

    // 3) ACTION (Freeze, Flip Three ou Second Chance)
    final kind = drawn.actionKind!;
    if (kind == Flip7ActionKind.secondChance) {
      if (!player.hasSecondChance) {
        // Recebe e guarda imediatamente (inclusive no meio do Flip Three!)
        final updatedPlayer = player.copyWith(secondChanceCard: drawn);
        final msg =
            '${player.name} recebeu SECOND CHANCE (escudo contra 1 número repetido)!';
        working = _replacePlayer(working, updatedPlayer).copyWith(
          lastAnnouncement: msg,
          logs: _appendLog(working.logs, msg),
        );
        return _afterCardDrawContinue(working, playerId,
            inFlipThree: inFlipThree);
      }

      // Já possui Second Chance -> precisa dar a outro jogador ativo sem escudo, ou descartar!
      final eligible = working.players
          .where((p) => p.isActive && p.id != playerId && !p.hasSecondChance)
          .toList();
      if (eligible.isEmpty) {
        final nextDiscard = [...working.discardPile, drawn];
        final msg =
            '${player.name} virou outra Second Chance, mas ninguém pode recebê-la — carta descartada!';
        working = working.copyWith(
          discardPile: nextDiscard,
          discardCount: nextDiscard.length,
          lastAnnouncement: msg,
          logs: _appendLog(working.logs, msg),
        );
        return _afterCardDrawContinue(working, playerId,
            inFlipThree: inFlipThree);
      }

      // Pausa em resolveAction para o jogador escolher para quem entregar a 2ª Chance extra!
      final pending = Flip7PendingAction(
        card: drawn,
        ownerPlayerId: playerId,
        actionKind: Flip7ActionKind.secondChance,
      );
      final msg =
          '${player.name} já tem Second Chance! Escolha outro jogador ativo para recebê-la.';
      return working.copyWith(
        phase: Flip7Phase.resolveAction,
        pendingActionQueue: [pending, ...working.pendingActionQueue],
        lastAnnouncement: msg,
        logs: _appendLog(working.logs, msg),
      );
    }

    // Freeze ou Flip Three!
    final pending = Flip7PendingAction(
      card: drawn,
      ownerPlayerId: playerId,
      actionKind: kind,
    );

    if (inFlipThree && player.flipThreeRemaining > 0) {
      // Regra oficial (Pág. 7): se saiu Freeze ou Flip Three no meio das 3 cartas,
      // fica em espera até terminar as 3 cartas (e só resolve se não estourar)!
      final msg =
          '${player.name} virou ${drawn.displayName} durante o Flip Three (em espera até concluir as 3 cartas)!';
      return working.copyWith(
        pendingActionQueue: [...working.pendingActionQueue, pending],
        lastAnnouncement: msg,
        logs: _appendLog(working.logs, msg),
      );
    }

    // Fora do Flip Three (ou na 3ª e última carta do Flip Three) -> resolve agora!
    final msg =
        '${player.name} virou ${drawn.displayName}! Escolha um jogador ativo como alvo.';
    return working.copyWith(
      phase: Flip7Phase.resolveAction,
      clearFlipThreeTarget: inFlipThree,
      pendingActionQueue: [pending, ...working.pendingActionQueue],
      lastAnnouncement: msg,
      logs: _appendLog(working.logs, msg),
    );
  }

  Flip7State _afterCardDrawContinue(
    Flip7State state,
    String playerId, {
    required bool inFlipThree,
  }) {
    if (inFlipThree) {
      final target = state.playerById(playerId);
      if (target != null && target.isActive && target.flipThreeRemaining > 0) {
        final msg =
            '${state.lastAnnouncement ?? ""} • ${target.name}, clique no baralho (faltam ${target.flipThreeRemaining} carta(s) do Flip Three)!';
        return state.copyWith(
          phase: Flip7Phase.flipThreeDraw,
          flipThreeTargetId: playerId,
          lastAnnouncement: msg,
        );
      }
      // Terminou as 3 cartas do Flip Three sem estourar!
      return _afterFlipThreeOrAction(state.copyWith(clearFlipThreeTarget: true));
    }

    return _afterFlipThreeOrAction(state);
  }

  Flip7State _afterActionResolved(Flip7State state) {
    // Se ainda estava no meio de um Flip Three (ex.: pausou para dar Second Chance extra)
    if (state.flipThreeTargetId != null) {
      final target = state.playerById(state.flipThreeTargetId);
      if (target != null && target.isActive && target.flipThreeRemaining > 0) {
        return state.copyWith(
          phase: Flip7Phase.flipThreeDraw,
          lastAnnouncement:
              '${state.lastAnnouncement ?? ""} • ${target.name}, continue o Flip Three (faltam ${target.flipThreeRemaining})!',
        );
      }
      state = state.copyWith(clearFlipThreeTarget: true);
    }
    return _afterFlipThreeOrAction(state);
  }

  Flip7State _afterFlipThreeOrAction(Flip7State state) {
    // Se não há mais nenhum jogador ATIVO -> fim da rodada!
    if (state.activePlayers.isEmpty) {
      return _finishRound(state, flip7PlayerId: null);
    }

    // Se ainda há ações pendentes na fila (ex.: Freeze/Flip Three virados durante um Flip Three)
    if (state.pendingActionQueue.isNotEmpty) {
      // Descarta ações de secondChance sem alvos elegíveis se ninguém puder receber
      var queue = [...state.pendingActionQueue];
      var discard = [...state.discardPile];
      while (queue.isNotEmpty) {
        final next = queue.first;
        if (next.actionKind == Flip7ActionKind.secondChance) {
          final hasTarget = state.players.any((p) =>
              p.isActive &&
              p.id != next.ownerPlayerId &&
              !p.hasSecondChance);
          if (!hasTarget) {
            discard.add(next.card);
            queue.removeAt(0);
            continue;
          }
        }
        break;
      }
      if (queue.isNotEmpty) {
        final next = queue.first;
        final ownerName = state.playerById(next.ownerPlayerId)?.name ?? '';
        return state.copyWith(
          phase: Flip7Phase.resolveAction,
          pendingActionQueue: queue,
          discardPile: discard,
          discardCount: discard.length,
          lastAnnouncement:
              '$ownerName precisa escolher o alvo de ${next.card.displayName}!',
        );
      }
      state = state.copyWith(
        pendingActionQueue: const [],
        discardPile: discard,
        discardCount: discard.length,
      );
    }

    // Se ainda estamos na distribuição inicial (INITIAL_DEAL)
    if (state.resumeToInitialDeal) {
      // Remove da fila inicial jogadores que já foram congelados ou estouraram
      final remainingDeal = state.initialDealQueue
          .where((id) => state.playerById(id)?.isActive == true)
          .toList();
      if (remainingDeal.isNotEmpty) {
        final nextName = state.playerById(remainingDeal.first)?.name ?? '';
        return state.copyWith(
          phase: Flip7Phase.initialDeal,
          initialDealQueue: remainingDeal,
          lastAnnouncement:
              '${state.lastAnnouncement ?? ""} • $nextName, clique no baralho para virar sua carta inicial!',
        );
      }
      // Distribuição inicial concluída! Começa PLAYER_TURN à esquerda do Dealer!
      return _advanceToNextTurn(
        state.copyWith(
          resumeToInitialDeal: false,
          initialDealQueue: const [],
        ),
        fromIndex: state.dealerIndex,
      );
    }

    // Avança para o próximo jogador ativo no sentido horário!
    final fromIdx = state.returnTurnIndex ?? state.currentPlayerIndex;
    return _advanceToNextTurn(state, fromIndex: fromIdx);
  }

  Flip7State _advanceToNextTurn(Flip7State state, {required int fromIndex}) {
    if (state.activePlayers.isEmpty) {
      return _finishRound(state, flip7PlayerId: null);
    }
    final n = state.players.length;
    int nextIdx = fromIndex;
    for (int step = 1; step <= n; step++) {
      final candidate = (fromIndex + step) % n;
      if (state.players[candidate].isActive) {
        nextIdx = candidate;
        break;
      }
    }
    final nextPlayer = state.players[nextIdx];
    final prevText = state.lastAnnouncement;
    final msg = prevText != null && prevText.isNotEmpty
        ? '$prevText • Vez de ${nextPlayer.name} (Hit ou Stay).'
        : 'Vez de ${nextPlayer.name} (Hit ou Stay).';

    return state.copyWith(
      phase: Flip7Phase.playerTurn,
      currentPlayerIndex: nextIdx,
      clearFlipThreeTarget: true,
      clearReturnTurnIndex: true,
      lastAnnouncement: msg,
    );
  }

  /// Fase 6: ROUND_END — calcula pontuação na ordem oficial e verifica meta >= 200 pts!
  Flip7State _finishRound(Flip7State state, {required String? flip7PlayerId}) {
    final scoredPlayers = <Flip7Player>[];
    final summaryParts = <String>[];

    for (final p in state.players) {
      final pts = p.computeRoundScore();
      final newTotal = p.totalScore + pts;
      scoredPlayers.add(p.copyWith(
        totalScore: newTotal,
        lastRoundScore: pts,
        roundScores: [...p.roundScores, pts],
        flipThreeRemaining: 0,
      ));
      summaryParts.add('${p.name}: +$pts (total $newTotal)');
    }

    // Qualquer carta em pendingActionQueue volta ao descarte
    final extraDiscard = [
      ...state.discardPile,
      ...state.pendingActionQueue.map((a) => a.card),
    ];

    final flip7Name =
        flip7PlayerId != null ? state.playerById(flip7PlayerId)?.name : null;
    final header = flip7Name != null
        ? 'FLIP 7!! $flip7Name completou 7 números únicos (+15 bônus) e encerrou a Rodada ${state.round}!'
        : 'Fim da Rodada ${state.round}!';

    var working = state.copyWith(
      players: scoredPlayers,
      discardPile: extraDiscard,
      discardCount: extraDiscard.length,
      pendingActionQueue: const [],
      initialDealQueue: const [],
      clearFlipThreeTarget: true,
      resumeToInitialDeal: false,
      flip7WinnerPlayerId: flip7PlayerId,
      logs: _appendLog(state.logs, '$header ${summaryParts.join(" | ")}'),
    );

    // Verifica condição de vitória (>= 200 pontos)
    final reachedTarget =
        scoredPlayers.any((p) => p.totalScore >= state.targetScore);
    if (reachedTarget) {
      final maxScore = scoredPlayers.map((p) => p.totalScore).reduce(max);
      final winners =
          scoredPlayers.where((p) => p.totalScore == maxScore).toList();
      final winnerIds = winners.map((p) => p.id).toList();
      final winnerNames = winners.map((p) => p.name).join(' e ');
      final winMsg = winners.length > 1
          ? '$header FIM DE JOGO! Empate na liderança: $winnerNames venceram com $maxScore pts!'
          : '$header FIM DE JOGO! $winnerNames venceu o Flip 7 com $maxScore pts!';

      return working.copyWith(
        phase: Flip7Phase.gameOver,
        winnerIds: winnerIds,
        lastWinnerId: winnerIds.first,
        lastAnnouncement: winMsg,
        logs: _appendLog(working.logs, winMsg),
      );
    }

    return working.copyWith(
      phase: Flip7Phase.roundSummary,
      lastAnnouncement: '$header ${summaryParts.join(" • ")}',
    );
  }

  Flip7State _ensureDeckNotEmpty(Flip7State state) {
    if (state.deck.isNotEmpty) return state;
    if (state.discardPile.isEmpty) return state;
    final reshuffled = [...state.discardPile]..shuffle(_rng);
    return state.copyWith(
      deck: reshuffled,
      deckCount: reshuffled.length,
      discardPile: const [],
      discardCount: 0,
      logs: _appendLog(
        state.logs,
        'Monte esgotado! ${reshuffled.length} cartas do descarte foram reembaralhadas.',
      ),
    );
  }

  // ==================== BOTS OPCIONAIS APENAS PARA TESTAR SOZINHO ====================

  Flip7State? stepBotIfNeeded(Flip7State state) {
    switch (state.phase) {
      case Flip7Phase.lobby:
      case Flip7Phase.gameOver:
        return null;

      case Flip7Phase.initialDeal:
        final nextId = state.expectedDrawerPlayerId;
        final bot = state.playerById(nextId);
        if (bot == null || !bot.isBot) return null;
        return clickDeckToDraw(state, bot.id).state;

      case Flip7Phase.flipThreeDraw:
        final target = state.playerById(state.flipThreeTargetId);
        if (target == null || !target.isBot) return null;
        return clickDeckToDraw(state, target.id).state;

      case Flip7Phase.resolveAction:
        final action = state.activePendingAction;
        if (action == null) return null;
        final owner = state.playerById(action.ownerPlayerId);
        if (owner == null || !owner.isBot) return null;
        final eligible = eligibleTargetsForActiveAction(state);
        if (eligible.isEmpty) return null;

        Flip7Player target;
        if (action.actionKind == Flip7ActionKind.secondChance) {
          target = eligible[_rng.nextInt(eligible.length)];
        } else {
          // Freeze ou Flip Three: prefere mirar outro jogador ativo com mais cartas/pontos
          final others =
              eligible.where((p) => p.id != owner.id).toList();
          if (others.isNotEmpty) {
            others.sort((a, b) =>
                b.computeRoundScore().compareTo(a.computeRoundScore()));
            target = others.first;
          } else {
            target = eligible.first;
          }
        }
        return resolveActionTarget(state,
                playerId: owner.id, targetPlayerId: target.id)
            .state;

      case Flip7Phase.playerTurn:
        final bot = state.currentPlayer;
        if (bot == null || !bot.isBot || !bot.isActive) return null;
        if (!bot.hasAnyTableCard) {
          return clickDeckToDraw(state, bot.id).state;
        }
        // Heurística divertida de push-your-luck para Bots:
        // Se tem Second Chance ou <= 3 números, quase sempre arrisca Hit!
        // Com 4+ números e >= 28 pts sem Second Chance, tende a Parar (Stay).
        final uniqueCount = bot.numberCards.length;
        final currentPts = bot.computeRoundScore();
        final shouldStay = !bot.hasSecondChance &&
            ((uniqueCount >= 5 && _rng.nextDouble() < 0.72) ||
                (uniqueCount >= 4 &&
                    currentPts >= 28 &&
                    _rng.nextDouble() < 0.55) ||
                (bot.totalScore + currentPts >= state.targetScore));
        if (shouldStay) {
          return stay(state, bot.id).state;
        }
        return clickDeckToDraw(state, bot.id).state;

      case Flip7Phase.roundSummary:
        final host = state.players.firstWhere(
          (p) => p.isHost,
          orElse: () => state.players.first,
        );
        if (!host.isBot) return null;
        return startNextRound(state, host.id).state;
    }
  }

  Flip7State _replacePlayer(Flip7State state, Flip7Player updated) {
    return state.copyWith(
      players: state.players
          .map((p) => p.id == updated.id ? updated : p)
          .toList(),
    );
  }

  Flip7LogEntry _log(String text) => Flip7LogEntry(
        id: 'f7l_${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(99999)}',
        text: text,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      );

  List<Flip7LogEntry> _appendLog(List<Flip7LogEntry> logs, String text) {
    final next = [...logs, _log(text)];
    return next.length > 100 ? next.sublist(next.length - 100) : next;
  }
}
