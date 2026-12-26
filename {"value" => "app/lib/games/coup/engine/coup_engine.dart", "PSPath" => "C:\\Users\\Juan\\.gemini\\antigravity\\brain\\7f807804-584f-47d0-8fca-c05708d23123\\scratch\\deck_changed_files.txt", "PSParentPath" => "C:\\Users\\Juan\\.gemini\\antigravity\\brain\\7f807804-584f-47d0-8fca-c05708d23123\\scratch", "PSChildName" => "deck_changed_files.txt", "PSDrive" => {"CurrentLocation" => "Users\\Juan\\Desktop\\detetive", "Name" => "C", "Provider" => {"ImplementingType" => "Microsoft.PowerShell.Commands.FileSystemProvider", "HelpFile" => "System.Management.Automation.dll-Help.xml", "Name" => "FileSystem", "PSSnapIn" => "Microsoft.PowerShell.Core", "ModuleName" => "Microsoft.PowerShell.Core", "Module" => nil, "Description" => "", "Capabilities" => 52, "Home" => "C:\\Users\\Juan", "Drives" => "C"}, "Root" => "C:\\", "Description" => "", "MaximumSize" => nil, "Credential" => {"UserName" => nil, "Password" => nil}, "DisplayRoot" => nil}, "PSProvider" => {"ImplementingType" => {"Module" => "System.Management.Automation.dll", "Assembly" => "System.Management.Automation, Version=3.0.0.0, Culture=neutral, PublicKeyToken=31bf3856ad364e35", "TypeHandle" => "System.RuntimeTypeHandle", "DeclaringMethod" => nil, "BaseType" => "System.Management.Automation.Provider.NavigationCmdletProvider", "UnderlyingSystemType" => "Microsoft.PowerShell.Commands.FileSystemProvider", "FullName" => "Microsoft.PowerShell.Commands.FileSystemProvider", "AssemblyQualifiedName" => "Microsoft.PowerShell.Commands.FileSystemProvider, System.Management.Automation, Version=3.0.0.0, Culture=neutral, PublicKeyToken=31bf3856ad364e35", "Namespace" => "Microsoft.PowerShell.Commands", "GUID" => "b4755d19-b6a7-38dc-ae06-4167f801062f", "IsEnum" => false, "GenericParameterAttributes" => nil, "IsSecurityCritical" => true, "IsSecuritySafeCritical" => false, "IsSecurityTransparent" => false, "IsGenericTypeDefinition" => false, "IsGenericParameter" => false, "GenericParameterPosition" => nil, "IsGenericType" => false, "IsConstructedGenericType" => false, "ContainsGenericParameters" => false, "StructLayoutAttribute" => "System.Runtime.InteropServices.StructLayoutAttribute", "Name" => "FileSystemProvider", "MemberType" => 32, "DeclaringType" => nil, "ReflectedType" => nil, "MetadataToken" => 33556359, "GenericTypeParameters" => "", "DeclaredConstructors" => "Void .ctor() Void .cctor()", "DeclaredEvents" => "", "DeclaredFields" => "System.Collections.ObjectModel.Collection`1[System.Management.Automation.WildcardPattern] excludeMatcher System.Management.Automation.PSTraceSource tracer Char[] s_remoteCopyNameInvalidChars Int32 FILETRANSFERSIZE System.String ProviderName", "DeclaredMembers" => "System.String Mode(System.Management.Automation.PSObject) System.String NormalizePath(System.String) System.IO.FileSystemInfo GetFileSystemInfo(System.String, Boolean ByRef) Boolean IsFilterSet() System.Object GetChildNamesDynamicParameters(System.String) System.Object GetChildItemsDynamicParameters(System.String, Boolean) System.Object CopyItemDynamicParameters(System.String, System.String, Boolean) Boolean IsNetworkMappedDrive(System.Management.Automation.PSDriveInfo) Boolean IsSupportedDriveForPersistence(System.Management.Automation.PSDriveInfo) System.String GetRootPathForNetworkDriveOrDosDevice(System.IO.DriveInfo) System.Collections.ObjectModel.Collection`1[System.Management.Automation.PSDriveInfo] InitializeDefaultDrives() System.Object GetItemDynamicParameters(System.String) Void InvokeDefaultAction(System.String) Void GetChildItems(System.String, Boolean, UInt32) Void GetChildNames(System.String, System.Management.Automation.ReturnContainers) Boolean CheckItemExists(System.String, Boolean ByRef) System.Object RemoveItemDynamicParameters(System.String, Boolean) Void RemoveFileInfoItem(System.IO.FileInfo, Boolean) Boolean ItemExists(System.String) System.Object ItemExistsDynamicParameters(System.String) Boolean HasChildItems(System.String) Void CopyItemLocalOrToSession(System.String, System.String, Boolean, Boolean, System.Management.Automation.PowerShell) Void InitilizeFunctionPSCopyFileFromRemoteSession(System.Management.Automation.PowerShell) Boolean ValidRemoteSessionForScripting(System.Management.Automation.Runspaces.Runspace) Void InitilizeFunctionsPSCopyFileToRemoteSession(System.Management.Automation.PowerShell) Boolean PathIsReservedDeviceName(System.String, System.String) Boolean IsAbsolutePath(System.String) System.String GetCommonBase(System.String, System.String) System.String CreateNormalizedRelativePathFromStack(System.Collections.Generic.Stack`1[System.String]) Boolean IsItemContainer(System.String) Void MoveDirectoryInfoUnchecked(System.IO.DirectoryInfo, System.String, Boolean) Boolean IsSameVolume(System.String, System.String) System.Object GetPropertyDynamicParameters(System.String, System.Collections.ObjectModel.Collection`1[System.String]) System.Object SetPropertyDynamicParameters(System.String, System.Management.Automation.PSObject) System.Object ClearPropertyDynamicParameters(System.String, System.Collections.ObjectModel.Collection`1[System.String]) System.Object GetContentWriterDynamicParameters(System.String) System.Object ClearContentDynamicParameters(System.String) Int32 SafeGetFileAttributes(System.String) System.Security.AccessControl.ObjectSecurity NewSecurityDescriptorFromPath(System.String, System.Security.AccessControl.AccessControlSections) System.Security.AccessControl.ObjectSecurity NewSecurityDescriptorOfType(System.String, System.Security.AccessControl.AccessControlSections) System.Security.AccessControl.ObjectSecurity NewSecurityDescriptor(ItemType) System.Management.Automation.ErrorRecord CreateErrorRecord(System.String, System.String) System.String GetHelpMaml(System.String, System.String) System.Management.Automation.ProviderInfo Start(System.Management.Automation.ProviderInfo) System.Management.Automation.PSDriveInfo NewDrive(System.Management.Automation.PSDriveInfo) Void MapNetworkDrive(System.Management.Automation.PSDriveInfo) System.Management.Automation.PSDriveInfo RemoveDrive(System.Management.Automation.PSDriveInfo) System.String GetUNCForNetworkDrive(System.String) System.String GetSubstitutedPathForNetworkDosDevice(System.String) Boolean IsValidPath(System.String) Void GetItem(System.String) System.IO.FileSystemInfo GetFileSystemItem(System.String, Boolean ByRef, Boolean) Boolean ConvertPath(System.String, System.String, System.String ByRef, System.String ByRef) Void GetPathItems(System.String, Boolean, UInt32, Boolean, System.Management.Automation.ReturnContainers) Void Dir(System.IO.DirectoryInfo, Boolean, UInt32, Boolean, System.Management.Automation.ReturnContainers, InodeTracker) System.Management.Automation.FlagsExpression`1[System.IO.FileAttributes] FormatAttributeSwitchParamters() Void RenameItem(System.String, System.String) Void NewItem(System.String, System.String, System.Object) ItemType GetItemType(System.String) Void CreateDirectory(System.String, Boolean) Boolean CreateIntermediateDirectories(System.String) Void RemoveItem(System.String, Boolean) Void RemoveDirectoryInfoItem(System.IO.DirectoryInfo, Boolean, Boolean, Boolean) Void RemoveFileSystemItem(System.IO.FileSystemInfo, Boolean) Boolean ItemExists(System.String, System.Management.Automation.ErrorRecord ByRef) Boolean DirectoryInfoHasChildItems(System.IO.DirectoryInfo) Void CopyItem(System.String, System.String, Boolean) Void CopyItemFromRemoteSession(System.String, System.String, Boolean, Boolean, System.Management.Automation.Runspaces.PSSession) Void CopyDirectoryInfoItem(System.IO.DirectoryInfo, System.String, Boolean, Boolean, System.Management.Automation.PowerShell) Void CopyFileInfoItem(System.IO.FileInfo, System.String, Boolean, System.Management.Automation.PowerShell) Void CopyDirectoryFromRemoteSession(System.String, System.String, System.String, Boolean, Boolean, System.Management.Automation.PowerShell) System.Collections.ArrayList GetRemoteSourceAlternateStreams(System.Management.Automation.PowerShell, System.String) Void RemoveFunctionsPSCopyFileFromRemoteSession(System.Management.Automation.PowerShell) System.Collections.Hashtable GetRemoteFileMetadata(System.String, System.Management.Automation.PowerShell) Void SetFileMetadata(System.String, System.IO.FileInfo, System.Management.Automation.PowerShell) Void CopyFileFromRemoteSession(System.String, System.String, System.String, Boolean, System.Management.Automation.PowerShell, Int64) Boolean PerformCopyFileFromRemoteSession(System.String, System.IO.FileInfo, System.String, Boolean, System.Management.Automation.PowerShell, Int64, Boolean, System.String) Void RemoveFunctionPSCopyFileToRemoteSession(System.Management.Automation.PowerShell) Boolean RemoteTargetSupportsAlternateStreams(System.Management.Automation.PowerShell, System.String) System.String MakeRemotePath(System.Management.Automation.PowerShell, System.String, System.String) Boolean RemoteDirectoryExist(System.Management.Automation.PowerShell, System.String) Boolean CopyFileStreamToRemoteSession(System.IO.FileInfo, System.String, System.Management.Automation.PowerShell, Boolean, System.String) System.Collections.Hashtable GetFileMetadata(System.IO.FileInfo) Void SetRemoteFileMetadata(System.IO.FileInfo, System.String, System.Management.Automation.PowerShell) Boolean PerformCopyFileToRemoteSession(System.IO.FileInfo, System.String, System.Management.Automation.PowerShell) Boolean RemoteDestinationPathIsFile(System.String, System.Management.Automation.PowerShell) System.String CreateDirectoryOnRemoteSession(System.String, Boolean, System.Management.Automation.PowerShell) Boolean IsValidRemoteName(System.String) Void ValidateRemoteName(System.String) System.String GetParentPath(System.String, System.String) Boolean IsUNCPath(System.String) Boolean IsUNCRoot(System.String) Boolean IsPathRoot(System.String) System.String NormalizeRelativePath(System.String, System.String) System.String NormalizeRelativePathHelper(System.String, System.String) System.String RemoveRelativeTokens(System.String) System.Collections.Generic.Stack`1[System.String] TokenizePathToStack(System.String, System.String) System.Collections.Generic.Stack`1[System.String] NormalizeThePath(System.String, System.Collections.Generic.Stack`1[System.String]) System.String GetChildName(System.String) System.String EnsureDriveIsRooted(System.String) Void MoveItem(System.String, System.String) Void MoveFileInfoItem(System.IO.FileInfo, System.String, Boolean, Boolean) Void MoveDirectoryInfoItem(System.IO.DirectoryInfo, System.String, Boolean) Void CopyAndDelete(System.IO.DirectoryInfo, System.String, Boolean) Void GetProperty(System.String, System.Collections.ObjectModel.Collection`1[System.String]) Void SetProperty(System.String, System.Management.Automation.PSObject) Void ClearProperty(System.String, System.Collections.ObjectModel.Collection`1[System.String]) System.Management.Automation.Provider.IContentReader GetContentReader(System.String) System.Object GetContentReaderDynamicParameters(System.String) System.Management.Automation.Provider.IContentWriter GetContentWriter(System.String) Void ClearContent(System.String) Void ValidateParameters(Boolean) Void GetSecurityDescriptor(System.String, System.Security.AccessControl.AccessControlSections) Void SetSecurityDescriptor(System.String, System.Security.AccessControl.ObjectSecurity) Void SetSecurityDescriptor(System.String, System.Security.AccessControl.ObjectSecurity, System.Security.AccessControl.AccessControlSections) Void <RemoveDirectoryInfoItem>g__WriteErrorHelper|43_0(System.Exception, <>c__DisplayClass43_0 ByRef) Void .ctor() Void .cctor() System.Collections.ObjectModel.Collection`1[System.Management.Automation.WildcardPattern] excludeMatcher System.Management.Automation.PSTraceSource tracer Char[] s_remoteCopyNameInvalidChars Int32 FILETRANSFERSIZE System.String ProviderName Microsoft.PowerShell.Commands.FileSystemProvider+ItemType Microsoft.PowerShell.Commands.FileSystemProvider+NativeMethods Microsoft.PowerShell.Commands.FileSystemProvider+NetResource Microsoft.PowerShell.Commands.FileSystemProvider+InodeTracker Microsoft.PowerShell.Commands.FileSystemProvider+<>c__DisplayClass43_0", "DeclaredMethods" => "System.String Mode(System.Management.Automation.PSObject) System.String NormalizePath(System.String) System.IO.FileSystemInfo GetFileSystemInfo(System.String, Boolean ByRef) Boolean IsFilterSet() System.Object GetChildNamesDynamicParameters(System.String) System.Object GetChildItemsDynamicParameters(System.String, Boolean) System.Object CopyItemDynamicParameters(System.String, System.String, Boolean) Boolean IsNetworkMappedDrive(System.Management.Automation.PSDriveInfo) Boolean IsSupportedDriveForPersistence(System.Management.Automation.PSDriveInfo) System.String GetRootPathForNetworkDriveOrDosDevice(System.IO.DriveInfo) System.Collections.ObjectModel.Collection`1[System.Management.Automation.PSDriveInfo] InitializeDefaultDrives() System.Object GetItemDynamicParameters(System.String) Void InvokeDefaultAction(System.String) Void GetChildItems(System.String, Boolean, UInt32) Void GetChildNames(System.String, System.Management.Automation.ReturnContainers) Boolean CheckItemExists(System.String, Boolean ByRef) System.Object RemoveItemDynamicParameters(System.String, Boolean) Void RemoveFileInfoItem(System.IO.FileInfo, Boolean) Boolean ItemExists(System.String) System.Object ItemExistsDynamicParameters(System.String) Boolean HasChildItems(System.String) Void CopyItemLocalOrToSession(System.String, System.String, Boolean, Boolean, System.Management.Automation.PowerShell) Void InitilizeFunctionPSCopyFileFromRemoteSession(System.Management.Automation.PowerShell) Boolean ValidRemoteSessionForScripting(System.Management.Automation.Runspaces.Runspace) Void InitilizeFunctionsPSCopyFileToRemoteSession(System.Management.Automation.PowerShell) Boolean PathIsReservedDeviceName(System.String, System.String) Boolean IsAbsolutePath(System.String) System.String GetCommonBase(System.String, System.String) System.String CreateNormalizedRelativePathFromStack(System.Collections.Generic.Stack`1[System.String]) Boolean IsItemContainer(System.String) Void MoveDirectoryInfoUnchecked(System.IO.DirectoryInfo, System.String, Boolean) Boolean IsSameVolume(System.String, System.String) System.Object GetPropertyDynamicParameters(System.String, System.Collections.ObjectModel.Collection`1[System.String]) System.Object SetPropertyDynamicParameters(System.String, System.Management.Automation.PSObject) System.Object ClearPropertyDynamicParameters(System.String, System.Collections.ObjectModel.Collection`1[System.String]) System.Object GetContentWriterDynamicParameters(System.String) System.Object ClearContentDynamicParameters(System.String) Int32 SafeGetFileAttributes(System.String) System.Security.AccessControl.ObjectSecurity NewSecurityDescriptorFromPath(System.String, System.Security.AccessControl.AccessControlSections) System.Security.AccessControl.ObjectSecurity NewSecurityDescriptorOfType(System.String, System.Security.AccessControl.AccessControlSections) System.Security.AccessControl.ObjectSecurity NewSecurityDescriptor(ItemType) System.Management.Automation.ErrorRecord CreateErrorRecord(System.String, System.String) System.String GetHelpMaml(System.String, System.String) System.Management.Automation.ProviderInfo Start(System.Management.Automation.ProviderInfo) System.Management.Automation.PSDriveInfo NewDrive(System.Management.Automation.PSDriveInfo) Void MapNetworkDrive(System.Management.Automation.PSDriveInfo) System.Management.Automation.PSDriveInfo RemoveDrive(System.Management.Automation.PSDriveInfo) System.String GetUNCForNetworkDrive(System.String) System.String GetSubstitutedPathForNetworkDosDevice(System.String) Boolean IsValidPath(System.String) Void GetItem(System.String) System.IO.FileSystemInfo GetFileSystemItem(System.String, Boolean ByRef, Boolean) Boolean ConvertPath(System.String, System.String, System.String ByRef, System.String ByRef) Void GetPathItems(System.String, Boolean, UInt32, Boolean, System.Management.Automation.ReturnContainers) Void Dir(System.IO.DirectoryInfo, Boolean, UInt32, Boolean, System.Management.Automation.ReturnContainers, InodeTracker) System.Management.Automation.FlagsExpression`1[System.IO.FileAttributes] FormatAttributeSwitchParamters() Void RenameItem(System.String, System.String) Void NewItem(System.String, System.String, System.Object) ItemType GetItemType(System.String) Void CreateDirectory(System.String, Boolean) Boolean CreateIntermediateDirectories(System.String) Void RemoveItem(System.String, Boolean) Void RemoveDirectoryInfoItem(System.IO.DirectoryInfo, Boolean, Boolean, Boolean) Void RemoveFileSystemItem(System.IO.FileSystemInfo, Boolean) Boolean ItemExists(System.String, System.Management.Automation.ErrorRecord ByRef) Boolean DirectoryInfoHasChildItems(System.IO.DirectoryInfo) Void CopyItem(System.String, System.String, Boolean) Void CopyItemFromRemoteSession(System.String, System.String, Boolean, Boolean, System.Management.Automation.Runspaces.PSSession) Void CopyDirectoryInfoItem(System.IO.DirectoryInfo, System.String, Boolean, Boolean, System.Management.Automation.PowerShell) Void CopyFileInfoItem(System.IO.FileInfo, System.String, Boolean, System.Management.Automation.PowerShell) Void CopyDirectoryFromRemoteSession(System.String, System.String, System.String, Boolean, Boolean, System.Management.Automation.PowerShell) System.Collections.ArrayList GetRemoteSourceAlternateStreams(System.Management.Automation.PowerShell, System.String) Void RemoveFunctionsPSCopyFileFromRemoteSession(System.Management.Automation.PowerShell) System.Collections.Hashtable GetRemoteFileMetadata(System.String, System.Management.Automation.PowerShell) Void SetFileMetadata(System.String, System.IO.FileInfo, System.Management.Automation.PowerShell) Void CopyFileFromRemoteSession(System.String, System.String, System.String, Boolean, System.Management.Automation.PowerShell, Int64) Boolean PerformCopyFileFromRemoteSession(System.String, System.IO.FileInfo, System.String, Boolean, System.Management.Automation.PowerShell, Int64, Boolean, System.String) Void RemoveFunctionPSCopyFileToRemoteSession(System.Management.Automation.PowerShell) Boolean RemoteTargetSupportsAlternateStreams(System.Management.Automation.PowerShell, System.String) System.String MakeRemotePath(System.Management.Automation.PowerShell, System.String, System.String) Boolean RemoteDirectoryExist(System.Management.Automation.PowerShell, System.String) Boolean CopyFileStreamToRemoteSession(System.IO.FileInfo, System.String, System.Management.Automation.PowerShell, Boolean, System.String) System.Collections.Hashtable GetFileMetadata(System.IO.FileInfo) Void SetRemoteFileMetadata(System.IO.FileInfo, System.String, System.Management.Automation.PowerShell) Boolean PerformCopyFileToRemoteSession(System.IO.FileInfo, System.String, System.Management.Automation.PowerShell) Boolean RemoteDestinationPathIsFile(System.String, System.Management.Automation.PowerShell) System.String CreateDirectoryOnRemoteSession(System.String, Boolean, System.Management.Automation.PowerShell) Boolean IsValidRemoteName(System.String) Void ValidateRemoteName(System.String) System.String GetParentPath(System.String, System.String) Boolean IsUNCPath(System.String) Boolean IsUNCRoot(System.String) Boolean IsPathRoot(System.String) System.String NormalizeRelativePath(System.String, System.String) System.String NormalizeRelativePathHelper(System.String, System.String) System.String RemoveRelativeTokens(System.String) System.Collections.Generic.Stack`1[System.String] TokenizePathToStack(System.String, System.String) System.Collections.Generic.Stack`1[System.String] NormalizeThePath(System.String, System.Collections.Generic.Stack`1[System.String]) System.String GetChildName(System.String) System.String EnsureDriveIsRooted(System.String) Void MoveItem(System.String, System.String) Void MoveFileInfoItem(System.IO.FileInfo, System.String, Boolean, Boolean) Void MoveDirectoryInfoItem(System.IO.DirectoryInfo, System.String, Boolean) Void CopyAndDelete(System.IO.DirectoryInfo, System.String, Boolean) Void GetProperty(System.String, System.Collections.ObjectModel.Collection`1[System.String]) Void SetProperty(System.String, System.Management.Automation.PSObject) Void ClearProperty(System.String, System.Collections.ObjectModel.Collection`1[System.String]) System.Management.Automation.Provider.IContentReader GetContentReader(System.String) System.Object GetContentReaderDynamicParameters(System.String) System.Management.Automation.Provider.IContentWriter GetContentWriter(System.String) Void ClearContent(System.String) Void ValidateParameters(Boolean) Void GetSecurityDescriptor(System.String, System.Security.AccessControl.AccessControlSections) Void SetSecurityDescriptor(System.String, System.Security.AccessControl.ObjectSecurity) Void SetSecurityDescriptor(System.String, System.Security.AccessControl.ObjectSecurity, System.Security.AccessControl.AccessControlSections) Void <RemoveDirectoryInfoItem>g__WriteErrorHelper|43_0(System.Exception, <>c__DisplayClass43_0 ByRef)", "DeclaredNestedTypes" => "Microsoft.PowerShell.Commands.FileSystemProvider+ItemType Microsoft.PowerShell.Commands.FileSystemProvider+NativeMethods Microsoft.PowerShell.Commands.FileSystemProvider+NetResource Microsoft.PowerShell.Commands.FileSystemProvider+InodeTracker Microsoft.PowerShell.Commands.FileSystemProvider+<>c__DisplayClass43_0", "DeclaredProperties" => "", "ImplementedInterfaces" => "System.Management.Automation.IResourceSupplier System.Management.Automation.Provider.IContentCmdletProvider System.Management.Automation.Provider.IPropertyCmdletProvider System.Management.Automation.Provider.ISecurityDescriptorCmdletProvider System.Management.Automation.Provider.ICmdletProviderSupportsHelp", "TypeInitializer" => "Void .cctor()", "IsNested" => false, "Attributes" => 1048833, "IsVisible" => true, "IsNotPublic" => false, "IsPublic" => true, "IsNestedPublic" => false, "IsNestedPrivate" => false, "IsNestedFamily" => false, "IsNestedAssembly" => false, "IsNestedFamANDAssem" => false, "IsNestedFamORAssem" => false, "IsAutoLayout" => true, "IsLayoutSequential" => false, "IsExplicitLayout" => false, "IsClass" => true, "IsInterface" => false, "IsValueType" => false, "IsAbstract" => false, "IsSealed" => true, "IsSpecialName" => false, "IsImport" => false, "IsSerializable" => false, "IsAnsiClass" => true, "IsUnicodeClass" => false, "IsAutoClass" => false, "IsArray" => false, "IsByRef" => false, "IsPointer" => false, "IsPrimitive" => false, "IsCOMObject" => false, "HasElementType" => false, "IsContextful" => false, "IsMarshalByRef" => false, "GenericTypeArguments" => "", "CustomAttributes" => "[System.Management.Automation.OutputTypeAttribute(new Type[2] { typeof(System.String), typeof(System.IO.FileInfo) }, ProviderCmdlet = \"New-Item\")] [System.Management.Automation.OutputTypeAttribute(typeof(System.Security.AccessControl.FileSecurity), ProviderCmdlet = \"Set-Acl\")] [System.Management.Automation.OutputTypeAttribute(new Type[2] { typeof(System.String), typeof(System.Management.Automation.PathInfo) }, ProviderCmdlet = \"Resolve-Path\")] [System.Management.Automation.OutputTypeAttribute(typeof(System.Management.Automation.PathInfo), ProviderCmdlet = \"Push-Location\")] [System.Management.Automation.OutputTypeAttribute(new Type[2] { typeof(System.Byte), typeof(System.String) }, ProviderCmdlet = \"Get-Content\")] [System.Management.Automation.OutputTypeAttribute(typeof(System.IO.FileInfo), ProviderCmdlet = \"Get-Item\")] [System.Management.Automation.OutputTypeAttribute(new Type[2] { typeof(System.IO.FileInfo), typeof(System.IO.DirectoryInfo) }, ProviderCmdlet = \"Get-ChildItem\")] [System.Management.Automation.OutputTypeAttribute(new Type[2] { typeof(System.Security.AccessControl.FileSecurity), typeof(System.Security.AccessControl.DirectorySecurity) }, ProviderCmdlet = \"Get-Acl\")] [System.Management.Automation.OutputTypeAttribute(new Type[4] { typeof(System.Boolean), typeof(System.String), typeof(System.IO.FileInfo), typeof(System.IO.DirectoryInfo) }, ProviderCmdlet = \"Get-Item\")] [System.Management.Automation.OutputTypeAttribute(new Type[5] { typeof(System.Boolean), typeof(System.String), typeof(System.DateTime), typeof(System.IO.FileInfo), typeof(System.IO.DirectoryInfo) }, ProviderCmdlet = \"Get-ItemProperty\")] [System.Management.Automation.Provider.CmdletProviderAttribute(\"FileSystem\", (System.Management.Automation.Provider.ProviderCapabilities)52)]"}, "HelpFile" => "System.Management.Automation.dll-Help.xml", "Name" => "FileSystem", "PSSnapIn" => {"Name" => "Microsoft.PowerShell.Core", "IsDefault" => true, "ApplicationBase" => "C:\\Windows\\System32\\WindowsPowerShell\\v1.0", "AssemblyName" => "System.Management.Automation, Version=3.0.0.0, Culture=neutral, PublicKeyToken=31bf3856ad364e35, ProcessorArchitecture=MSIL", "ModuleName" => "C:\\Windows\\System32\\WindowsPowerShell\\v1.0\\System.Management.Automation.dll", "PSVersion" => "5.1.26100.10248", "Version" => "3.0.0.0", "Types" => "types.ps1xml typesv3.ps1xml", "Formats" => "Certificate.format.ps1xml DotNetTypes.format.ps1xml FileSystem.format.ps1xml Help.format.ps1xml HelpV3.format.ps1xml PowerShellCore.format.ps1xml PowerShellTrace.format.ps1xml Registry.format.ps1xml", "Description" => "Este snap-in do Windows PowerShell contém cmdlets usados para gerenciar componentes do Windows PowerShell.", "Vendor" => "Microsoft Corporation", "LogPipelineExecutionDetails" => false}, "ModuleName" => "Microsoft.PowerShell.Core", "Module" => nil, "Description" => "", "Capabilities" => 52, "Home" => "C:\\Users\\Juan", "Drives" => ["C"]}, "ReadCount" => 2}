import 'dart:math';

import '../data/coup_catalog.dart';
import '../models/coup_models.dart';

class CoupEngineResult {
  final CoupState state;
  final String? error;

  const CoupEngineResult(this.state, {this.error});
  bool get isOk => error == null;
}

class CoupEngine {
  static const int minPlayers = 3;
  static const int maxPlayers = 10;
  static const int mandatoryCoupCoins = 10;
  static const int coupCost = 7;
  static const int assassinateCost = 3;

  final Random _rng;
  int _cardCounter = 0;

  CoupEngine({Random? random}) : _rng = random ?? Random();

  CoupState createLobby({
    required String roomCode,
    required String roomName,
    required String hostIp,
    required int hostPort,
    required NetworkConnectionType connectionType,
    required int targetPlayerCount,
    required CoupDeckMode deckMode,
    required String hostId,
    required String hostName,
  }) {
    final clamped = targetPlayerCount.clamp(minPlayers, maxPlayers);
    return CoupState(
      roomCode: roomCode,
      roomName: roomName.trim().isEmpty ? 'Corte #$roomCode' : roomName.trim(),
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: clamped,
      deckMode: deckMode,
      phase: CoupPhase.lobby,
      players: [
        CoupPlayer(
          id: hostId,
          name: hostName.trim().isEmpty ? 'Anfitrião' : hostName.trim(),
          isHost: true,
        ),
      ],
      logs: [
        _log('Sala de Coup criada via ${connectionType.label} ($hostIp:$hostPort).'),
      ],
    );
  }

  CoupEngineResult addPlayer(
    CoupState state, {
    required String playerId,
    required String name,
    bool isBot = false,
  }) {
    if (state.phase != CoupPhase.lobby) {
      return CoupEngineResult(state, error: 'A partida já está em andamento.');
    }
    if (state.players.any((p) => p.id == playerId)) {
      return CoupEngineResult(state);
    }
    if (state.players.length >= state.targetPlayerCount) {
      return CoupEngineResult(state,
          error: 'Sala cheia (${state.targetPlayerCount} jogadores).');
    }
    final clean = name.trim().isEmpty
        ? 'Nobre ${state.players.length + 1}'
        : name.trim();
    return CoupEngineResult(state.copyWith(
      players: [
        ...state.players,
        CoupPlayer(id: playerId, name: clean, isBot: isBot),
      ],
      logs: _appendLog(state.logs, '$clean entrou na Corte.'),
    ));
  }

  CoupEngineResult removePlayer(CoupState state, String playerId) {
    if (state.phase != CoupPhase.lobby) {
      return CoupEngineResult(state.copyWith(
        players: state.players
            .map((p) => p.id == playerId ? p.copyWith(isConnected: false) : p)
            .toList(),
      ));
    }
    final removed = state.playerById(playerId);
    if (removed == null || removed.isHost) return CoupEngineResult(state);
    return CoupEngineResult(state.copyWith(
      players: state.players.where((p) => p.id != playerId).toList(),
      logs: _appendLog(state.logs, '${removed.name} saiu da sala.'),
    ));
  }

  CoupEngineResult updateSettings(
    CoupState state, {
    int? targetPlayerCount,
    CoupDeckMode? deckMode,
  }) {
    if (state.phase != CoupPhase.lobby) {
      return CoupEngineResult(state,
          error: 'Não é possível alterar configurações durante a partida.');
    }
    final count = targetPlayerCount ?? state.targetPlayerCount;
    if (count < minPlayers || count > maxPlayers) {
      return CoupEngineResult(state,
          error: 'Quantidade deve estar entre $minPlayers e $maxPlayers jogadores.');
    }
    if (count < state.players.length) {
      return CoupEngineResult(state,
          error: 'Já existem ${state.players.length} jogadores na sala.');
    }
    return CoupEngineResult(state.copyWith(
      targetPlayerCount: count,
      deckMode: deckMode ?? state.deckMode,
    ));
  }

  CoupEngineResult toggleMute(CoupState state, String playerId, bool isMuted) {
    return CoupEngineResult(state.copyWith(
      players: state.players
          .map((p) => p.id == playerId ? p.copyWith(isMuted: isMuted) : p)
          .toList(),
    ));
  }

  /// Inicia uma partida de Coup:
  /// - Monta o Baralho da Corte com 3/4/5 cópias de cada personagem conforme a quantidade de jogadores.
  /// - Distribui 2 cartas de influência fechadas e 2 moedas para cada jogador.
  /// - Começa pelo vencedor da última partida (se estiver na sala); caso contrário, sorteia aleatoriamente!
  /// - Ordem de jogo sempre no sentido horário.
  CoupEngineResult startGame(CoupState state, {int? forceStartIndex}) {
    final count = state.players.length;
    if (count < minPlayers || count > maxPlayers) {
      return CoupEngineResult(
        state,
        error:
            'São necessários entre $minPlayers e $maxPlayers jogadores (atual: $count).',
      );
    }

    final copies = CoupCatalog.copiesPerCharacter(count);
    final deck = <CoupCharacter>[];
    for (final ch in state.deckMode.activeCharacters) {
      for (int i = 0; i < copies; i++) {
        deck.add(ch);
      }
    }
    deck.shuffle(_rng);

    final dealtPlayers = <CoupPlayer>[];
    for (final p in state.players) {
      final c1 = _newCard(deck.removeAt(0));
      final c2 = _newCard(deck.removeAt(0));
      dealtPlayers.add(p.copyWith(
        coins: 2,
        cards: [c1, c2],
      ));
    }

    int startIdx;
    String startReason;
    if (forceStartIndex != null &&
        forceStartIndex >= 0 &&
        forceStartIndex < count) {
      startIdx = forceStartIndex;
      startReason = 'início definido';
    } else if (state.lastWinnerId != null) {
      final winIdx =
          dealtPlayers.indexWhere((p) => p.id == state.lastWinnerId);
      if (winIdx >= 0) {
        startIdx = winIdx;
        startReason = 'vencedor da última partida';
      } else {
        startIdx = _rng.nextInt(count);
        startReason = 'sorteio aleatório';
      }
    } else {
      startIdx = _rng.nextInt(count);
      startReason = 'sorteio aleatório';
    }

    final starter = dealtPlayers[startIdx];
    return CoupEngineResult(state.copyWith(
      phase: CoupPhase.awaitingAction,
      turnNumber: 1,
      players: dealtPlayers,
      currentTurnIndex: startIdx,
      courtDeck: deck,
      deckRemainingCount: deck.length,
      clearPendingAction: true,
      clearWinnerId: true,
      lastAnnouncement:
          'Partida iniciada! ${starter.name} começa ($startReason) em sentido horário.',
      logs: _appendLog(
        state.logs,
        'Nova partida (${dealtPlayers.length} jogadores, ${state.deckMode.label}). ${starter.name} inicia ($startReason).',
      ),
    ));
  }

  /// Declara a ação do jogador da vez.
  CoupEngineResult declareAction(
    CoupState state, {
    required String playerId,
    required CoupActionType action,
    String? targetPlayerId,
    CoupCharacter? guessedCharacter,
  }) {
    if (state.phase != CoupPhase.awaitingAction) {
      return CoupEngineResult(state, error: 'Não é o momento de escolher ação.');
    }
    final actor = state.currentTurnPlayer;
    if (actor == null || actor.id != playerId || !actor.isAlive) {
      return CoupEngineResult(state, error: 'Aguarde o seu turno!');
    }

    // Regra oficial (frente regras.png): com 10+ moedas, OBRIGATÓRIO dar Golpe de Estado.
    if (actor.coins >= mandatoryCoupCoins && action != CoupActionType.coup) {
      return CoupEngineResult(
        state,
        error: 'Com 10 ou mais moedas, você é obrigado a dar um Golpe de Estado!',
      );
    }

    // Valida se o personagem da ação existe no modo de baralho escolhido.
    final claimed = action.claimedCharacter;
    if (claimed != null && !state.deckMode.activeCharacters.contains(claimed)) {
      return CoupEngineResult(
        state,
        error: '${claimed.displayName} não faz parte do baralho desta sala.',
      );
    }

    // Valida alvo quando necessário.
    CoupPlayer? target;
    if (action.needsTarget) {
      target = state.playerById(targetPlayerId);
      if (target == null || !target.isAlive || target.id == actor.id) {
        return CoupEngineResult(state,
            error: 'Escolha um outro jogador vivo como alvo.');
      }
    }

    // 1) RENDA (+1 moeda, imediato, sem bloqueio nem contestação)
    if (action == CoupActionType.income) {
      final updated = _updatePlayerCoins(state, actor.id, actor.coins + 1);
      return _advanceTurn(
        updated,
        announcement: '${actor.name} pegou Renda (+1 moeda).',
      );
    }

    // 2) GOLPE DE ESTADO CUSTOMIZADO (README_COUP.txt):
    // Paga 7 moedas, escolhe um jogador alvo E declara qual carta ele possui!
    // Se acertar uma das cartas vivas do alvo -> alvo perde aquela carta.
    // Se errar -> alvo não perde nada e o atacante apenas perde as 7 moedas!
    if (action == CoupActionType.coup) {
      if (actor.coins < coupCost) {
        return CoupEngineResult(state,
            error: 'Você precisa de pelo menos $coupCost moedas para dar Golpe de Estado.');
      }
      if (guessedCharacter == null ||
          !state.deckMode.activeCharacters.contains(guessedCharacter)) {
        return CoupEngineResult(state,
            error:
                'Escolha qual personagem você acha que ${target!.name} possui para o Golpe de Estado.');
      }

      var updated = _updatePlayerCoins(state, actor.id, actor.coins - coupCost);
      final targetPlayer = updated.playerById(target!.id)!;
      final hitIndex = targetPlayer.cards.indexWhere(
        (c) => !c.isRevealed && c.character == guessedCharacter,
      );

      if (hitIndex >= 0) {
        final newCards = [...targetPlayer.cards];
        newCards[hitIndex] = newCards[hitIndex].copyWith(isRevealed: true);
        updated = _replacePlayer(updated, targetPlayer.copyWith(cards: newCards));
        final eliminated = updated.playerById(target.id)!.aliveInfluenceCount == 0;
        final msg =
            'GOLPE DE ESTADO CERTEIRO! ${actor.name} acertou ${guessedCharacter.displayName} de ${target.name}!'
            '${eliminated ? ' ${target.name} foi eliminado da Corte!' : ''}';
        updated = updated.copyWith(
          logs: _appendLog(updated.logs, msg),
          lastAnnouncement: msg,
        );
        return _checkWinnerOrAdvanceTurn(updated, announcement: msg);
      } else {
        final msg =
            'GOLPE DE ESTADO FRACASSADO! ${actor.name} tentou ${guessedCharacter.displayName} em ${target.name}, mas errou e perdeu as 7 moedas!';
        updated = updated.copyWith(
          logs: _appendLog(updated.logs, msg),
          lastAnnouncement: msg,
        );
        return _advanceTurn(updated, announcement: msg);
      }
    }

    // 3) ASSASSINAR (custa 3 moedas imediatamente)
    var workingState = state;
    if (action == CoupActionType.assassinate) {
      if (actor.coins < assassinateCost) {
        return CoupEngineResult(state,
            error: 'Você precisa de pelo menos $assassinateCost moedas para Assassinar.');
      }
      workingState = _updatePlayerCoins(
        workingState,
        actor.id,
        actor.coins - assassinateCost,
      );
    }

    // Todas as demais ações (Ajuda Externa, Taxas, Extorquir, Assassinar, Trocar, Investigar)
    // abrem janela de resposta (Contestar e/ou Bloquear).
    final targetText = target != null ? ' contra ${target.name}' : '';
    final msg = '${actor.name} declarou ${action.label}$targetText.';

    return CoupEngineResult(workingState.copyWith(
      phase: CoupPhase.awaitingActionResponse,
      pendingAction: CoupPendingAction(
        type: action,
        actorId: actor.id,
        targetId: target?.id,
        passedPlayerIds: [actor.id],
      ),
      lastAnnouncement: msg,
      logs: _appendLog(workingState.logs, msg),
    ));
  }

  /// Um outro jogador vivo aceita/permite a ação atual sem contestar nem bloquear.
  CoupEngineResult passOnAction(CoupState state, String playerId) {
    final pending = state.pendingAction;
    if (state.phase != CoupPhase.awaitingActionResponse || pending == null) {
      return CoupEngineResult(state, error: 'Nenhuma ação aguardando resposta.');
    }
    final player = state.playerById(playerId);
    if (player == null || !player.isAlive) {
      return CoupEngineResult(state, error: 'Apenas jogadores vivos respondem.');
    }
    if (pending.passedPlayerIds.contains(playerId)) {
      return CoupEngineResult(state);
    }

    final passed = [...pending.passedPlayerIds, playerId];
    final everyonePassed =
        state.alivePlayers.every((p) => passed.contains(p.id));

    if (!everyonePassed) {
      return CoupEngineResult(state.copyWith(
        pendingAction: pending.copyWith(passedPlayerIds: passed),
      ));
    }

    return _executeAction(
      state.copyWith(pendingAction: pending.copyWith(passedPlayerIds: passed)),
    );
  }

  /// Qualquer outro jogador vivo contesta (duvida) de uma Ação de Personagem.
  CoupEngineResult challengeAction(CoupState state, String challengerId) {
    final pending = state.pendingAction;
    if (state.phase != CoupPhase.awaitingActionResponse || pending == null) {
      return CoupEngineResult(state, error: 'Nenhuma ação para contestar.');
    }
    if (!pending.type.isChallengeable) {
      return CoupEngineResult(state, error: 'Esta ação não pode ser contestada.');
    }
    final challenger = state.playerById(challengerId);
    if (challenger == null ||
        !challenger.isAlive ||
        challengerId == pending.actorId) {
      return CoupEngineResult(state, error: 'Contestação inválida.');
    }

    final actor = state.playerById(pending.actorId)!;
    final claimed = pending.type.claimedCharacter!;
    final matchingIdx = actor.cards.indexWhere(
      (c) => !c.isRevealed && c.character == claimed,
    );

    if (matchingIdx >= 0) {
      // Ator FALOU A VERDADE! Devolve a carta provada ao Baralho da Corte embaralhado
      // e aguarda o ator clicar no baralho para comprar 1 carta substituta!
      final matchingCard = actor.cards[matchingIdx];
      final deck = [...state.courtDeck, claimed]..shuffle(_rng);
      final msg =
          'CONTESTAÇÃO FALHOU! ${actor.name} provou ter ${claimed.displayName} e devolveu a carta ao baralho. ${actor.name}, clique no Baralho da Corte para comprar 1 nova carta!';

      return CoupEngineResult(state.copyWith(
        phase: CoupPhase.awaitingCourtDraw,
        courtDeck: deck,
        deckRemainingCount: deck.length,
        pendingAction: pending.copyWith(
          drawPlayerId: actor.id,
          drawCount: 1,
          drawPurpose: CoupDrawPurpose.challengeReplacement,
          drawReplaceCardId: matchingCard.id,
          drawAfterVictimId: challengerId,
          drawAfterLossReason: CoupLossReason.actionChallengeFailed,
          drawAfterResumeAction: true,
          drawAfterAllowBlock: pending.type.isBlockable,
        ),
        lastAnnouncement: msg,
        logs: _appendLog(state.logs, msg),
      ));
    } else {
      // Ator ESTAVA BLEFANDO! Ação é cancelada (se Assassinar, devolve as 3 moedas)
      // e o ator perde 1 influência!
      var updated = state;
      if (pending.type == CoupActionType.assassinate) {
        updated = _updatePlayerCoins(
          updated,
          actor.id,
          actor.coins + assassinateCost,
        );
      }
      final msg =
          'BLEFE DESCOBERTO! ${challenger.name} contestou e ${actor.name} NÃO tinha ${claimed.displayName}! Ação cancelada e ${actor.name} perde 1 influência!';
      updated = updated.copyWith(
        lastAnnouncement: msg,
        logs: _appendLog(updated.logs, msg),
      );

      return _triggerInfluenceLoss(
        updated,
        victimId: actor.id,
        reason: CoupLossReason.actionChallengeWonAgainstActor,
        resumeActionAfterLoss: false,
        allowBlockAfterLoss: false,
      );
    }
  }

  /// Bloqueia uma ação bloqueável (Ajuda Externa -> Duque; Extorquir -> Capitão/Embaixador/Inquisidor; Assassinar -> Condessa).
  CoupEngineResult blockAction(
    CoupState state, {
    required String blockerId,
    required CoupCharacter character,
  }) {
    final pending = state.pendingAction;
    if (state.phase != CoupPhase.awaitingActionResponse || pending == null) {
      return CoupEngineResult(state, error: 'Nenhuma ação para bloquear.');
    }
    if (!pending.type.isBlockable) {
      return CoupEngineResult(state, error: 'Esta ação não pode ser bloqueada.');
    }
    final validBlockers = pending.type.validBlockers(state.deckMode);
    if (!validBlockers.contains(character)) {
      return CoupEngineResult(state,
          error: '${character.displayName} não pode bloquear esta ação.');
    }

    final blocker = state.playerById(blockerId);
    if (blocker == null || !blocker.isAlive || blockerId == pending.actorId) {
      return CoupEngineResult(state, error: 'Bloqueio inválido.');
    }
    // Extorquir e Assassinar só podem ser bloqueados pelo alvo da ação.
    if (pending.type != CoupActionType.foreignAid &&
        blockerId != pending.targetId) {
      return CoupEngineResult(state,
          error: 'Apenas o alvo da ação pode bloqueá-la.');
    }

    final msg =
        '${blocker.name} declarou BLOQUEIO com ${character.displayName}! Alguém contesta?';
    return CoupEngineResult(state.copyWith(
      phase: CoupPhase.awaitingBlockResponse,
      pendingAction: pending.copyWith(
        blockerId: blockerId,
        blockerCharacter: character,
        blockPassedPlayerIds: [blockerId],
      ),
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    ));
  }

  /// Aceita o bloqueio declarado (sem contestar). Se todos aceitarem, a ação original é cancelada.
  CoupEngineResult passOnBlock(CoupState state, String playerId) {
    final pending = state.pendingAction;
    if (state.phase != CoupPhase.awaitingBlockResponse || pending == null) {
      return CoupEngineResult(state, error: 'Nenhum bloqueio aguardando resposta.');
    }
    final player = state.playerById(playerId);
    if (player == null || !player.isAlive) {
      return CoupEngineResult(state, error: 'Apenas jogadores vivos respondem.');
    }
    if (pending.blockPassedPlayerIds.contains(playerId)) {
      return CoupEngineResult(state);
    }

    final passed = [...pending.blockPassedPlayerIds, playerId];
    final everyonePassed =
        state.alivePlayers.every((p) => passed.contains(p.id));
    if (!everyonePassed) {
      return CoupEngineResult(state.copyWith(
        pendingAction: pending.copyWith(blockPassedPlayerIds: passed),
      ));
    }

    final blocker = state.playerById(pending.blockerId);
    final msg =
        'Bloqueio de ${blocker?.name} (${pending.blockerCharacter?.displayName}) aceito! A ação foi impedida.';
    return _advanceTurn(
      state.copyWith(
        logs: _appendLog(state.logs, msg),
        lastAnnouncement: msg,
      ),
      announcement: msg,
    );
  }

  /// Contesta o bloqueio declarado!
  CoupEngineResult challengeBlock(CoupState state, String challengerId) {
    final pending = state.pendingAction;
    if (state.phase != CoupPhase.awaitingBlockResponse ||
        pending == null ||
        pending.blockerId == null ||
        pending.blockerCharacter == null) {
      return CoupEngineResult(state, error: 'Nenhum bloqueio para contestar.');
    }
    final challenger = state.playerById(challengerId);
    if (challenger == null ||
        !challenger.isAlive ||
        challengerId == pending.blockerId) {
      return CoupEngineResult(state, error: 'Contestação inválida.');
    }

    final blocker = state.playerById(pending.blockerId)!;
    final claimed = pending.blockerCharacter!;
    final matchingIdx = blocker.cards.indexWhere(
      (c) => !c.isRevealed && c.character == claimed,
    );

    if (matchingIdx >= 0) {
      // Bloqueador provou que tinha a carta! Devolve ao Baralho da Corte e aguarda
      // o bloqueador clicar no baralho para comprar 1 nova carta!
      final matchingCard = blocker.cards[matchingIdx];
      final deck = [...state.courtDeck, claimed]..shuffle(_rng);
      final msg =
          'BLOQUEIO CONFIRMADO! ${blocker.name} provou ter ${claimed.displayName}. ${blocker.name}, clique no Baralho da Corte para comprar 1 nova carta!';

      return CoupEngineResult(state.copyWith(
        phase: CoupPhase.awaitingCourtDraw,
        courtDeck: deck,
        deckRemainingCount: deck.length,
        pendingAction: pending.copyWith(
          drawPlayerId: blocker.id,
          drawCount: 1,
          drawPurpose: CoupDrawPurpose.challengeReplacement,
          drawReplaceCardId: matchingCard.id,
          drawAfterVictimId: challengerId,
          drawAfterLossReason: CoupLossReason.blockChallengeFailed,
          drawAfterResumeAction: false,
          drawAfterAllowBlock: false,
        ),
        lastAnnouncement: msg,
        logs: _appendLog(state.logs, msg),
      ));
    } else {
      // Bloqueador blefou! Bloqueador perde 1 influência E a ação original é executada!
      final msg =
          'BLOQUEIO FALSO! ${blocker.name} NÃO tinha ${claimed.displayName}! Perde 1 influência e a ação acontece!';
      final updated = state.copyWith(
        lastAnnouncement: msg,
        logs: _appendLog(state.logs, msg),
      );

      return _triggerInfluenceLoss(
        updated,
        victimId: blocker.id,
        reason: CoupLossReason.blockChallengeWonAgainstBlocker,
        resumeActionAfterLoss: true,
        allowBlockAfterLoss: false,
      );
    }
  }

  /// Jogador escolhe qual de suas cartas vivas vai perder (virar para cima).
  CoupEngineResult chooseInfluenceToLose(
    CoupState state, {
    required String playerId,
    required String cardId,
  }) {
    final pending = state.pendingAction;
    if (state.phase != CoupPhase.awaitingInfluenceLoss ||
        pending == null ||
        pending.influenceLossPlayerId != playerId) {
      return CoupEngineResult(state,
          error: 'Não está aguardando sua escolha de perda de influência.');
    }
    final victim = state.playerById(playerId);
    if (victim == null) {
      return CoupEngineResult(state, error: 'Jogador não encontrado.');
    }
    final cardIdx =
        victim.cards.indexWhere((c) => c.id == cardId && !c.isRevealed);
    if (cardIdx < 0) {
      return CoupEngineResult(state, error: 'Escolha uma de suas cartas vivas.');
    }

    return _applyInfluenceLossAtIndex(state, victim, cardIdx);
  }

  /// Embaixador (devolve 2 cartas) ou Inquisidor Trocar (devolve 1 carta).
  CoupEngineResult confirmExchangeReturn(
    CoupState state, {
    required String playerId,
    required List<String> returnCardIds,
  }) {
    final pending = state.pendingAction;
    if (state.phase != CoupPhase.awaitingExchange ||
        pending == null ||
        pending.actorId != playerId) {
      return CoupEngineResult(state, error: 'Não está na sua fase de troca.');
    }
    if (returnCardIds.length != pending.exchangeReturnCount ||
        returnCardIds.toSet().length != pending.exchangeReturnCount) {
      return CoupEngineResult(
        state,
        error:
            'Escolha exatamente ${pending.exchangeReturnCount} carta(s) para devolver ao Baralho da Corte.',
      );
    }

    final pool = pending.exchangePoolCards;
    for (final id in returnCardIds) {
      if (!pool.any((c) => c.id == id)) {
        return CoupEngineResult(state, error: 'Carta selecionada inválida.');
      }
    }

    final returnedChars = pool
        .where((c) => returnCardIds.contains(c.id))
        .map((c) => c.character!)
        .toList();
    final keptAliveCards =
        pool.where((c) => !returnCardIds.contains(c.id)).toList();

    final actor = state.playerById(playerId)!;
    final revealedCards = actor.cards.where((c) => c.isRevealed).toList();
    final updatedPlayer =
        actor.copyWith(cards: [...keptAliveCards, ...revealedCards]);

    final deck = [...state.courtDeck, ...returnedChars]..shuffle(_rng);
    final updated = _replacePlayer(state, updatedPlayer)
        .copyWith(courtDeck: deck, deckRemainingCount: deck.length);

    final msg =
        '${actor.name} concluiu a Troca e devolveu ${pending.exchangeReturnCount} carta(s) ao Baralho da Corte.';
    return _advanceTurn(
      updated.copyWith(logs: _appendLog(updated.logs, msg)),
      announcement: msg,
    );
  }

  /// Inquisidor Investigar (Parte A): Alvo escolhe qual carta viva mostrar em segredo ao Inquisidor.
  CoupEngineResult targetChooseCardToExamine(
    CoupState state, {
    required String playerId,
    required String cardId,
  }) {
    final pending = state.pendingAction;
    if (state.phase != CoupPhase.awaitingExamineTargetPick ||
        pending == null ||
        pending.targetId != playerId) {
      return CoupEngineResult(state,
          error: 'Não está aguardando sua escolha para o Inquisidor.');
    }
    final target = state.playerById(playerId)!;
    final card = target.cards.firstWhere(
      (c) => c.id == cardId && !c.isRevealed,
      orElse: () => const CoupInfluenceCard(id: '', character: null),
    );
    if (card.id.isEmpty || card.character == null) {
      return CoupEngineResult(state, error: 'Escolha uma carta viva válida.');
    }

    final actor = state.playerById(pending.actorId)!;
    final msg =
        '${target.name} mostrou 1 carta em segredo para o Inquisidor (${actor.name}). Aguardando decisão...';
    return CoupEngineResult(state.copyWith(
      phase: CoupPhase.awaitingExamineDecision,
      pendingAction: pending.copyWith(
        examinedCardId: card.id,
        examinedCardCharacter: card.character,
      ),
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    ));
  }

  /// Inquisidor Investigar (Parte B): Inquisidor decide manter a carta ou forçar a troca!
  CoupEngineResult inquisitorDecideExamine(
    CoupState state, {
    required String playerId,
    required bool forceSwap,
  }) {
    final pending = state.pendingAction;
    if (state.phase != CoupPhase.awaitingExamineDecision ||
        pending == null ||
        pending.actorId != playerId ||
        pending.targetId == null ||
        pending.examinedCardId == null ||
        pending.examinedCardCharacter == null) {
      return CoupEngineResult(state,
          error: 'Não está aguardando a decisão do Inquisidor.');
    }

    final actor = state.playerById(playerId)!;
    final target = state.playerById(pending.targetId)!;

    if (!forceSwap) {
      final msg =
          'Inquisidor ${actor.name} devolveu a carta para ${target.name} (manteve a carta).';
      return _advanceTurn(
        state.copyWith(logs: _appendLog(state.logs, msg)),
        announcement: msg,
      );
    }

    // Força a troca: devolve a carta examinada ao Baralho da Corte e aguarda o alvo
    // clicar no Baralho da Corte para comprar 1 nova carta!
    final deck = [...state.courtDeck, pending.examinedCardCharacter!]
      ..shuffle(_rng);
    final msg =
        'Inquisidor ${actor.name} FORÇOU A TROCA! ${target.name}, clique no Baralho da Corte para comprar 1 nova carta!';

    return CoupEngineResult(state.copyWith(
      phase: CoupPhase.awaitingCourtDraw,
      courtDeck: deck,
      deckRemainingCount: deck.length,
      pendingAction: pending.copyWith(
        drawPlayerId: target.id,
        drawCount: 1,
        drawPurpose: CoupDrawPurpose.inquisitorForcedSwap,
        drawReplaceCardId: pending.examinedCardId,
      ),
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    ));
  }

  /// Compra manual de carta(s) do Baralho da Corte quando o jogador clica no baralho.
  CoupEngineResult drawFromCourtDeck(CoupState state, String playerId) {
    final pending = state.pendingAction;
    if (state.phase != CoupPhase.awaitingCourtDraw ||
        pending == null ||
        pending.drawPlayerId != playerId ||
        pending.drawPurpose == null) {
      return CoupEngineResult(state,
          error: 'Não há compra pendente no Baralho da Corte para você.');
    }

    final drawer = state.playerById(playerId);
    if (drawer == null) {
      return CoupEngineResult(state, error: 'Jogador não encontrado.');
    }

    final deck = [...state.courtDeck];
    final purpose = pending.drawPurpose!;

    if (purpose == CoupDrawPurpose.exchangeAmbassador ||
        purpose == CoupDrawPurpose.exchangeInquisitor) {
      final actualDraw = min(pending.drawCount, deck.length);
      final drawnCards = <CoupInfluenceCard>[];
      for (int i = 0; i < actualDraw; i++) {
        drawnCards.add(_newCard(deck.removeAt(0)));
      }
      final aliveHand = drawer.cards.where((c) => !c.isRevealed).toList();
      final pool = [...aliveHand, ...drawnCards];
      final msg =
          '${drawer.name} comprou $actualDraw carta(s) da Corte e está escolhendo $actualDraw para devolver.';

      return CoupEngineResult(state.copyWith(
        phase: CoupPhase.awaitingExchange,
        courtDeck: deck,
        deckRemainingCount: deck.length,
        pendingAction: pending.copyWith(
          clearDraw: true,
          exchangePoolCards: pool,
          exchangeReturnCount: actualDraw,
        ),
        lastAnnouncement: msg,
        logs: _appendLog(state.logs, msg),
      ));
    }

    // Substituição de 1 carta (troca forçada do Inquisidor ou após vencer contestação)
    final drawn = deck.isNotEmpty ? deck.removeAt(0) : null;
    var updated = state.copyWith(
      courtDeck: deck,
      deckRemainingCount: deck.length,
    );
    if (drawn != null && pending.drawReplaceCardId != null) {
      final newCards = drawer.cards.map((c) {
        if (c.id == pending.drawReplaceCardId) return _newCard(drawn);
        return c;
      }).toList();
      updated = _replacePlayer(updated, drawer.copyWith(cards: newCards));
    }

    if (purpose == CoupDrawPurpose.inquisitorForcedSwap) {
      final msg =
          '${drawer.name} comprou 1 nova carta do Baralho da Corte após a investigação do Inquisidor.';
      return _advanceTurn(
        updated.copyWith(logs: _appendLog(updated.logs, msg)),
        announcement: msg,
      );
    }

    // challengeReplacement -> agora aplica a perda de influência no contestador!
    final victimId = pending.drawAfterVictimId!;
    final reason = pending.drawAfterLossReason ??
        CoupLossReason.actionChallengeFailed;
    final resume = pending.drawAfterResumeAction;
    final allowBlock = pending.drawAfterAllowBlock;
    final victimName = updated.playerById(victimId)?.name ?? '';
    final msg =
        '${drawer.name} comprou 1 nova carta do Baralho da Corte. $victimName perde 1 influência!';

    updated = updated.copyWith(
      pendingAction: pending.copyWith(clearDraw: true),
      lastAnnouncement: msg,
      logs: _appendLog(updated.logs, msg),
    );

    return _triggerInfluenceLoss(
      updated,
      victimId: victimId,
      reason: reason,
      resumeActionAfterLoss: resume,
      allowBlockAfterLoss: allowBlock,
    );
  }

  /// Volta ao lobby mantendo `lastWinnerId` para o vencedor começar a próxima partida!
  CoupState resetToLobby(CoupState state) {
    final resetPlayers = state.players
        .map((p) => p.copyWith(coins: 2, cards: const []))
        .toList();
    final winnerName = state.playerById(state.lastWinnerId)?.name;
    return CoupState(
      roomCode: state.roomCode,
      roomName: state.roomName,
      hostIp: state.hostIp,
      hostPort: state.hostPort,
      connectionType: state.connectionType,
      targetPlayerCount: state.targetPlayerCount,
      deckMode: state.deckMode,
      phase: CoupPhase.lobby,
      players: resetPlayers,
      lastWinnerId: state.lastWinnerId,
      logs: _appendLog(
        state.logs,
        winnerName != null
            ? 'Nova rodada pronta! $winnerName (último vencedor) começará jogando.'
            : 'Nova rodada pronta!',
      ),
    );
  }

  // ==================== INTERNOS ====================

  CoupEngineResult _triggerInfluenceLoss(
    CoupState state, {
    required String victimId,
    required CoupLossReason reason,
    required bool resumeActionAfterLoss,
    required bool allowBlockAfterLoss,
  }) {
    final victim = state.playerById(victimId);
    if (victim == null || !victim.isAlive) {
      if (resumeActionAfterLoss) return _executeAction(state);
      return _checkWinnerOrAdvanceTurn(state);
    }

    final pending = state.pendingAction!.copyWith(
      influenceLossPlayerId: victimId,
      lossReason: reason,
      resumeActionAfterLoss: resumeActionAfterLoss,
      allowBlockAfterLoss: allowBlockAfterLoss,
    );

    final aliveIndices = <int>[];
    for (int i = 0; i < victim.cards.length; i++) {
      if (!victim.cards[i].isRevealed) aliveIndices.add(i);
    }

    // Se a vítima só tem 1 carta viva restante, perde-a automaticamente!
    if (aliveIndices.length == 1) {
      return _applyInfluenceLossAtIndex(
        state.copyWith(
          phase: CoupPhase.awaitingInfluenceLoss,
          pendingAction: pending,
        ),
        victim,
        aliveIndices.first,
      );
    }

    return CoupEngineResult(state.copyWith(
      phase: CoupPhase.awaitingInfluenceLoss,
      pendingAction: pending,
    ));
  }

  CoupEngineResult _applyInfluenceLossAtIndex(
    CoupState state,
    CoupPlayer victim,
    int cardIdx,
  ) {
    final pending = state.pendingAction!;
    final lostChar = victim.cards[cardIdx].character;
    final newCards = [...victim.cards];
    newCards[cardIdx] = newCards[cardIdx].copyWith(isRevealed: true);

    var updated = _replacePlayer(state, victim.copyWith(cards: newCards));
    final eliminated = updated.playerById(victim.id)!.aliveInfluenceCount == 0;
    final lostMsg =
        '${victim.name} perdeu ${lostChar?.displayName ?? "1 influência"}!'
        '${eliminated ? ' ${victim.name} foi eliminado da Corte!' : ''}';
    updated = updated.copyWith(
      lastAnnouncement: lostMsg,
      logs: _appendLog(updated.logs, lostMsg),
    );

    // Se já restou só 1 jogador vivo -> vitória imediata!
    if (updated.alivePlayers.length <= 1) {
      return _checkWinnerOrAdvanceTurn(updated, announcement: lostMsg);
    }

    // Verifica se a ação original deve continuar (ex.: contestação da ação falhou ou bloqueio era falso)
    if (pending.resumeActionAfterLoss) {
      final targetStillAlive = pending.targetId == null ||
          (updated.playerById(pending.targetId)?.isAlive ?? false);
      if (!targetStillAlive) {
        return _advanceTurn(updated, announcement: lostMsg);
      }

      if (pending.allowBlockAfterLoss && pending.type.isBlockable) {
        // Caso o alvo sobreviveu à contestação e ainda queira bloquear (ex.: Condessa contra Assassino)
        final target = updated.playerById(pending.targetId);
        if (target != null && target.isAlive) {
          final othersPassed = updated.alivePlayers
              .where((p) => p.id != target.id)
              .map((p) => p.id)
              .toList();
          return CoupEngineResult(updated.copyWith(
            phase: CoupPhase.awaitingActionResponse,
            pendingAction: pending.copyWith(
              clearInfluenceLoss: true,
              clearBlocker: true,
              passedPlayerIds: othersPassed,
              resumeActionAfterLoss: false,
              allowBlockAfterLoss: false,
            ),
            lastAnnouncement:
                '$lostMsg ${target.name} ainda pode bloquear ou aceitar a ação.',
          ));
        }
      }

      return _executeAction(updated.copyWith(
        pendingAction: pending.copyWith(
          clearInfluenceLoss: true,
          resumeActionAfterLoss: false,
          allowBlockAfterLoss: false,
        ),
      ));
    }

    return _checkWinnerOrAdvanceTurn(updated, announcement: lostMsg);
  }

  CoupEngineResult _executeAction(CoupState state) {
    final pending = state.pendingAction;
    if (pending == null) return _advanceTurn(state);

    final actor = state.playerById(pending.actorId);
    if (actor == null || !actor.isAlive) return _advanceTurn(state);

    switch (pending.type) {
      case CoupActionType.foreignAid:
        final updated = _updatePlayerCoins(state, actor.id, actor.coins + 2);
        final msg = '${actor.name} recebeu Ajuda Externa (+2 moedas).';
        return _advanceTurn(
          updated.copyWith(logs: _appendLog(updated.logs, msg)),
          announcement: msg,
        );

      case CoupActionType.tax:
        final updated = _updatePlayerCoins(state, actor.id, actor.coins + 3);
        final msg = '${actor.name} cobrou Taxas como Duque (+3 moedas).';
        return _advanceTurn(
          updated.copyWith(logs: _appendLog(updated.logs, msg)),
          announcement: msg,
        );

      case CoupActionType.steal:
        final target = state.playerById(pending.targetId);
        if (target == null || !target.isAlive) return _advanceTurn(state);
        final stolen = min(2, target.coins);
        var updated = _updatePlayerCoins(state, target.id, target.coins - stolen);
        updated = _updatePlayerCoins(updated, actor.id, actor.coins + stolen);
        final msg =
            '${actor.name} extorquiu $stolen moeda(s) de ${target.name} (Capitão).';
        return _advanceTurn(
          updated.copyWith(logs: _appendLog(updated.logs, msg)),
          announcement: msg,
        );

      case CoupActionType.assassinate:
        final target = state.playerById(pending.targetId);
        if (target == null || !target.isAlive) return _advanceTurn(state);
        final msg =
            'Assassinato de ${actor.name} concluído! ${target.name} deve perder 1 influência.';
        return _triggerInfluenceLoss(
          state.copyWith(
            lastAnnouncement: msg,
            logs: _appendLog(state.logs, msg),
          ),
          victimId: target.id,
          reason: CoupLossReason.assassination,
          resumeActionAfterLoss: false,
          allowBlockAfterLoss: false,
        );

      case CoupActionType.exchangeAmbassador:
        return _startExchange(state, actor, drawCount: 2);

      case CoupActionType.exchangeInquisitor:
        return _startExchange(state, actor, drawCount: 1);

      case CoupActionType.examineInquisitor:
        final target = state.playerById(pending.targetId);
        if (target == null || !target.isAlive) return _advanceTurn(state);
        final aliveCards = target.cards.where((c) => !c.isRevealed).toList();
        if (aliveCards.length == 1) {
          final onlyCard = aliveCards.first;
          final msg =
              '${target.name} mostrou sua única carta ao Inquisidor (${actor.name}). Aguardando decisão...';
          return CoupEngineResult(state.copyWith(
            phase: CoupPhase.awaitingExamineDecision,
            pendingAction: pending.copyWith(
              examinedCardId: onlyCard.id,
              examinedCardCharacter: onlyCard.character,
            ),
            lastAnnouncement: msg,
            logs: _appendLog(state.logs, msg),
          ));
        }
        final msg =
            'Inquisidor ${actor.name} está investigando ${target.name}! ${target.name}, escolha 1 carta para mostrar.';
        return CoupEngineResult(state.copyWith(
          phase: CoupPhase.awaitingExamineTargetPick,
          lastAnnouncement: msg,
          logs: _appendLog(state.logs, msg),
        ));

      case CoupActionType.income:
      case CoupActionType.coup:
        return _advanceTurn(state);
    }
  }

  CoupEngineResult _startExchange(
    CoupState state,
    CoupPlayer actor, {
    required int drawCount,
  }) {
    final actualDraw = min(drawCount, state.courtDeck.length);
    final purpose = drawCount >= 2
        ? CoupDrawPurpose.exchangeAmbassador
        : CoupDrawPurpose.exchangeInquisitor;
    final roleLabel = drawCount >= 2 ? 'Embaixador' : 'Inquisidor';
    final msg =
        '$roleLabel (${actor.name}): clique no Baralho da Corte ao lado para comprar $actualDraw carta(s)!';

    return CoupEngineResult(state.copyWith(
      phase: CoupPhase.awaitingCourtDraw,
      pendingAction: state.pendingAction!.copyWith(
        drawPlayerId: actor.id,
        drawCount: actualDraw,
        drawPurpose: purpose,
      ),
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    ));
  }

  CoupEngineResult _checkWinnerOrAdvanceTurn(
    CoupState state, {
    String? announcement,
  }) {
    final alive = state.alivePlayers;
    if (alive.length == 1) {
      final winner = alive.first;
      final winMsg =
          'FIM DE JOGO! ${winner.name} conquistou a Corte e venceu o Coup! (${winner.name} começará a próxima partida).';
      return CoupEngineResult(state.copyWith(
        phase: CoupPhase.gameOver,
        winnerId: winner.id,
        lastWinnerId: winner.id,
        clearPendingAction: true,
        lastAnnouncement: winMsg,
        logs: _appendLog(state.logs, winMsg),
      ));
    }
    return _advanceTurn(state, announcement: announcement);
  }

  /// Avança sempre no SENTIDO HORÁRIO para o próximo jogador vivo.
  CoupEngineResult _advanceTurn(CoupState state, {String? announcement}) {
    final alive = state.alivePlayers;
    if (alive.length <= 1) {
      return _checkWinnerOrAdvanceTurn(state, announcement: announcement);
    }

    final n = state.players.length;
    int nextIdx = state.currentTurnIndex;
    for (int step = 1; step <= n; step++) {
      final candidate = (state.currentTurnIndex + step) % n;
      if (state.players[candidate].isAlive) {
        nextIdx = candidate;
        break;
      }
    }

    final nextPlayer = state.players[nextIdx];
    final turnMsg = announcement != null
        ? '$announcement • Vez de ${nextPlayer.name}.'
        : 'Vez de ${nextPlayer.name} (sentido horário).';

    return CoupEngineResult(state.copyWith(
      phase: CoupPhase.awaitingAction,
      turnNumber: state.turnNumber + 1,
      currentTurnIndex: nextIdx,
      clearPendingAction: true,
      lastAnnouncement: turnMsg,
    ));
  }

  CoupInfluenceCard _newCard(CoupCharacter ch) {
    _cardCounter++;
    return CoupInfluenceCard(
      id: 'c_${_cardCounter}_${_rng.nextInt(99999)}',
      character: ch,
      isRevealed: false,
    );
  }

  CoupState _updatePlayerCoins(CoupState state, String playerId, int coins) {
    return state.copyWith(
      players: state.players
          .map((p) => p.id == playerId ? p.copyWith(coins: max(0, coins)) : p)
          .toList(),
    );
  }

  CoupState _replacePlayer(CoupState state, CoupPlayer updated) {
    return state.copyWith(
      players: state.players
          .map((p) => p.id == updated.id ? updated : p)
          .toList(),
    );
  }

  /// Avança um passo automático quando o jogador pendente da fase atual for um Bot.
  /// Retorna `null` se nenhum bot tiver ação pendente.
  CoupState? stepBotIfNeeded(CoupState state) {
    switch (state.phase) {
      case CoupPhase.lobby:
      case CoupPhase.gameOver:
        return null;

      case CoupPhase.awaitingAction:
        final actor = state.currentTurnPlayer;
        if (actor == null || !actor.isBot || !actor.isAlive) return null;
        return _botTakeAction(state, actor);

      case CoupPhase.awaitingActionResponse:
        final pending = state.pendingAction;
        if (pending == null) return null;
        final waitingBots = state.alivePlayers.where((p) =>
            p.isBot &&
            p.id != pending.actorId &&
            !pending.passedPlayerIds.contains(p.id));
        if (waitingBots.isEmpty) return null;
        return _botRespondToAction(state, waitingBots.first, pending);

      case CoupPhase.awaitingBlockResponse:
        final pending = state.pendingAction;
        if (pending == null) return null;
        final waitingBots = state.alivePlayers.where((p) =>
            p.isBot &&
            p.id != pending.blockerId &&
            !pending.blockPassedPlayerIds.contains(p.id));
        if (waitingBots.isEmpty) return null;
        final bot = waitingBots.first;
        // 15% de chance de contestar o bloqueio, senão aceita.
        if (_rng.nextDouble() < 0.15) {
          return challengeBlock(state, bot.id).state;
        }
        return passOnBlock(state, bot.id).state;

      case CoupPhase.awaitingCourtDraw:
        final pending = state.pendingAction;
        if (pending == null) return null;
        final drawer = state.playerById(pending.drawPlayerId);
        if (drawer == null || !drawer.isBot) return null;
        return drawFromCourtDeck(state, drawer.id).state;

      case CoupPhase.awaitingInfluenceLoss:
        final pending = state.pendingAction;
        if (pending == null) return null;
        final victim = state.playerById(pending.influenceLossPlayerId);
        if (victim == null || !victim.isBot) return null;
        final aliveCards = victim.cards.where((c) => !c.isRevealed).toList();
        if (aliveCards.isEmpty) return null;
        final pick = aliveCards[_rng.nextInt(aliveCards.length)];
        return chooseInfluenceToLose(state,
                playerId: victim.id, cardId: pick.id)
            .state;

      case CoupPhase.awaitingExchange:
        final pending = state.pendingAction;
        if (pending == null) return null;
        final actor = state.playerById(pending.actorId);
        if (actor == null || !actor.isBot) return null;
        final pool = [...pending.exchangePoolCards]..shuffle(_rng);
        final toReturn =
            pool.take(pending.exchangeReturnCount).map((c) => c.id).toList();
        return confirmExchangeReturn(state,
                playerId: actor.id, returnCardIds: toReturn)
            .state;

      case CoupPhase.awaitingExamineTargetPick:
        final pending = state.pendingAction;
        if (pending == null) return null;
        final target = state.playerById(pending.targetId);
        if (target == null || !target.isBot) return null;
        final aliveCards = target.cards.where((c) => !c.isRevealed).toList();
        if (aliveCards.isEmpty) return null;
        final pick = aliveCards[_rng.nextInt(aliveCards.length)];
        return targetChooseCardToExamine(state,
                playerId: target.id, cardId: pick.id)
            .state;

      case CoupPhase.awaitingExamineDecision:
        final pending = state.pendingAction;
        if (pending == null) return null;
        final actor = state.playerById(pending.actorId);
        if (actor == null || !actor.isBot) return null;
        final c = pending.examinedCardCharacter;
        final forceSwap = c == CoupCharacter.duque ||
            c == CoupCharacter.assassino ||
            c == CoupCharacter.capitao;
        return inquisitorDecideExamine(state,
                playerId: actor.id, forceSwap: forceSwap)
            .state;
    }
  }

  CoupState _botTakeAction(CoupState state, CoupPlayer bot) {
    final targets =
        state.alivePlayers.where((p) => p.id != bot.id).toList();
    if (targets.isEmpty) return state;

    final aliveChars = bot.cards
        .where((c) => !c.isRevealed && c.character != null)
        .map((c) => c.character!)
        .toSet();
    final activeDeckChars = state.deckMode.activeCharacters;

    // 1) Obrigatório com 10+ moedas ou opção com 7+ moedas -> Golpe de Estado customizado!
    if (bot.coins >= mandatoryCoupCoins ||
        (bot.coins >= coupCost && _rng.nextDouble() < 0.7)) {
      final target = targets[_rng.nextInt(targets.length)];
      final guess = activeDeckChars[_rng.nextInt(activeDeckChars.length)];
      return declareAction(
        state,
        playerId: bot.id,
        action: CoupActionType.coup,
        targetPlayerId: target.id,
        guessedCharacter: guess,
      ).state;
    }

    // 2) Assassinar se tiver 3+ moedas e (tem Assassino ou pequeno blefe)
    if (bot.coins >= assassinateCost &&
        activeDeckChars.contains(CoupCharacter.assassino) &&
        (aliveChars.contains(CoupCharacter.assassino) ||
            _rng.nextDouble() < 0.18)) {
      final target = targets[_rng.nextInt(targets.length)];
      return declareAction(
        state,
        playerId: bot.id,
        action: CoupActionType.assassinate,
        targetPlayerId: target.id,
      ).state;
    }

    // 3) Duque (Taxas +3)
    if (activeDeckChars.contains(CoupCharacter.duque) &&
        (aliveChars.contains(CoupCharacter.duque) ||
            _rng.nextDouble() < 0.22)) {
      return declareAction(state, playerId: bot.id, action: CoupActionType.tax)
          .state;
    }

    // 4) Capitão (Extorquir) se houver alvo com moedas
    final richTargets = targets.where((p) => p.coins > 0).toList();
    if (richTargets.isNotEmpty &&
        activeDeckChars.contains(CoupCharacter.capitao) &&
        (aliveChars.contains(CoupCharacter.capitao) ||
            _rng.nextDouble() < 0.2)) {
      final target = richTargets[_rng.nextInt(richTargets.length)];
      return declareAction(
        state,
        playerId: bot.id,
        action: CoupActionType.steal,
        targetPlayerId: target.id,
      ).state;
    }

    // 5) Inquisidor (Investigar ou Trocar)
    if (activeDeckChars.contains(CoupCharacter.inquisidor) &&
        aliveChars.contains(CoupCharacter.inquisidor) &&
        _rng.nextDouble() < 0.45) {
      if (_rng.nextBool()) {
        final target = targets[_rng.nextInt(targets.length)];
        return declareAction(
          state,
          playerId: bot.id,
          action: CoupActionType.examineInquisitor,
          targetPlayerId: target.id,
        ).state;
      }
      return declareAction(
        state,
        playerId: bot.id,
        action: CoupActionType.exchangeInquisitor,
      ).state;
    }

    // 6) Embaixador (Trocar 2)
    if (activeDeckChars.contains(CoupCharacter.embaixador) &&
        aliveChars.contains(CoupCharacter.embaixador) &&
        _rng.nextDouble() < 0.35) {
      return declareAction(
        state,
        playerId: bot.id,
        action: CoupActionType.exchangeAmbassador,
      ).state;
    }

    // 7) Ajuda Externa (+2) ou Renda (+1)
    final action =
        _rng.nextBool() ? CoupActionType.foreignAid : CoupActionType.income;
    return declareAction(state, playerId: bot.id, action: action).state;
  }

  CoupState _botRespondToAction(
    CoupState state,
    CoupPlayer bot,
    CoupPendingAction pending,
  ) {
    final aliveChars = bot.cards
        .where((c) => !c.isRevealed && c.character != null)
        .map((c) => c.character!)
        .toSet();
    final blockers = pending.type.validBlockers(state.deckMode);

    // Se pode bloquear e possui o personagem bloqueador real, bloqueia!
    final canBlock = pending.type.isBlockable &&
        (pending.type == CoupActionType.foreignAid ||
            bot.id == pending.targetId);
    if (canBlock) {
      for (final b in blockers) {
        if (aliveChars.contains(b)) {
          // Bloqueia sempre ataques contra si, e 50% das vezes Ajuda Externa com Duque
          if (pending.type != CoupActionType.foreignAid || _rng.nextBool()) {
            return blockAction(state, blockerId: bot.id, character: b).state;
          }
        }
      }
      // Se é alvo de Assassinar e só tem 1 carta, blefa Condessa às vezes para tentar sobreviver!
      if (pending.type == CoupActionType.assassinate &&
          bot.aliveInfluenceCount == 1 &&
          blockers.contains(CoupCharacter.condessa) &&
          _rng.nextDouble() < 0.45) {
        return blockAction(state,
                blockerId: bot.id, character: CoupCharacter.condessa)
            .state;
      }
    }

    // Pequena chance (14%) de contestar ações de personagem
    if (pending.type.isChallengeable && _rng.nextDouble() < 0.14) {
      return challengeAction(state, bot.id).state;
    }

    return passOnAction(state, bot.id).state;
  }

  CoupLogEntry _log(String text) => CoupLogEntry(
        id: 'l_${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(99999)}',
        text: text,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      );

  List<CoupLogEntry> _appendLog(List<CoupLogEntry> logs, String text) {
    final next = [...logs, _log(text)];
    return next.length > 80 ? next.sublist(next.length - 80) : next;
  }
}
