import 'dart:math';

import '../data/uu_catalog.dart';
import '../models/uu_models.dart';

class UuActionResult {
  final UuState state;
  final String? error;

  const UuActionResult(this.state, {this.error});
  bool get isOk => error == null;
}

class UuEngine {
  static const int minPlayers = 2;
  static const int maxPlayers = 8;
  static const int maxHandLimit = 7;
  static const int startingHandSize = 5;

  final Random _random;
  int _choiceSeq = 0;

  UuEngine({Random? random}) : _random = random ?? Random();

  String _nextChoiceId() {
    _choiceSeq++;
    return 'uuc_${DateTime.now().microsecondsSinceEpoch}_$_choiceSeq';
  }

  static int targetUnicornsForPlayers(int playerCount) =>
      playerCount >= 6 ? 6 : 7;

  UuState createLobby({
    required String roomCode,
    required String roomName,
    required String hostIp,
    required int hostPort,
    required NetworkConnectionType connectionType,
    required int targetPlayerCount,
    bool twoPlayerOfficialVariant = false,
    required String hostId,
    required String hostName,
  }) {
    final clamped = targetPlayerCount.clamp(minPlayers, maxPlayers);
    return UuState(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: clamped,
      twoPlayerOfficialVariant: clamped == 2 && twoPlayerOfficialVariant,
      phase: UuPhase.lobby,
      targetUnicornsToWin: targetUnicornsForPlayers(clamped),
      players: [
        UuPlayer(
          id: hostId,
          name: hostName.trim().isEmpty ? 'Anfitrião' : hostName.trim(),
          isHost: true,
        ),
      ],
      statusBanner: 'Aguardando jogadores no lobby (2 a 8 jogadores)...',
      log: ['Sala Unstable Unicorns criada por $hostName.'],
    );
  }

  UuActionResult addPlayer(
    UuState state, {
    required String playerId,
    required String name,
    bool isBot = false,
  }) {
    if (state.phase != UuPhase.lobby) {
      return UuActionResult(state, error: 'A partida já foi iniciada.');
    }
    if (state.players.any((p) => p.id == playerId)) {
      return UuActionResult(state);
    }
    if (state.players.length >= maxPlayers) {
      return UuActionResult(state,
          error: 'A sala já atingiu o limite máximo de 8 jogadores.');
    }
    final cleanName = name.trim().isEmpty ? 'Unicórnio' : name.trim();
    final updated = [
      ...state.players,
      UuPlayer(id: playerId, name: cleanName, isBot: isBot),
    ];
    final target =
        updated.length > state.targetPlayerCount ? updated.length : state.targetPlayerCount;
    return UuActionResult(state.copyWith(
      players: updated,
      targetPlayerCount: target.clamp(minPlayers, maxPlayers),
      targetUnicornsToWin: targetUnicornsForPlayers(updated.length),
      log: _appendLog(state.log, '$cleanName entrou no estábulo.'),
    ));
  }

  UuActionResult removePlayer(UuState state, String playerId) {
    if (state.phase != UuPhase.lobby) {
      return UuActionResult(state, error: 'Não é possível remover em jogo.');
    }
    final target = state.playerById(playerId);
    if (target == null || target.isHost) {
      return UuActionResult(state, error: 'Não é possível remover o anfitrião.');
    }
    final updated = state.players.where((p) => p.id != playerId).toList();
    return UuActionResult(state.copyWith(
      players: updated,
      targetUnicornsToWin: targetUnicornsForPlayers(updated.length),
      log: _appendLog(state.log, '${target.name} saiu do lobby.'),
    ));
  }

  UuActionResult fillWithBots(UuState state) {
    if (state.phase != UuPhase.lobby) {
      return UuActionResult(state, error: 'A partida já começou.');
    }
    const botNames = [
      'Bot Arco-íris',
      'Bot Narval',
      'Bot Glitter',
      'Bot Pandinha',
      'Bot Relincho',
      'Bot Chifre',
      'Bot Estábulo',
    ];
    var next = state;
    int idx = 0;
    while (next.players.length < next.targetPlayerCount && idx < botNames.length) {
      final candidate = botNames[idx++];
      if (next.players.any((p) => p.name == candidate)) continue;
      final res = addPlayer(
        next,
        playerId: 'bot_${next.players.length + 1}_${_random.nextInt(9999)}',
        name: candidate,
        isBot: true,
      );
      if (!res.isOk) break;
      next = res.state;
    }
    return UuActionResult(next);
  }

  UuActionResult startGame(UuState state, {int? forceStartIndex}) {
    if (state.players.length < minPlayers || state.players.length > maxPlayers) {
      return UuActionResult(
        state,
        error: 'Unstable Unicorns requer de 2 a 8 jogadores.',
      );
    }

    final nursery = UuCatalog.buildNurseryDeck()..shuffle(_random);
    final use2p =
        state.players.length == 2 && state.twoPlayerOfficialVariant;
    final deck = UuCatalog.buildMainDeck(twoPlayerOfficialVariant: use2p)
      ..shuffle(_random);

    final targetWins = targetUnicornsForPlayers(state.players.length);
    final dealtPlayers = <UuPlayer>[];

    for (final p in state.players) {
      final baby = nursery.removeAt(0);
      final hand = <UuCard>[];
      for (int i = 0; i < startingHandSize && deck.isNotEmpty; i++) {
        hand.add(deck.removeAt(0));
      }
      dealtPlayers.add(p.copyWith(
        hand: hand,
        unicorns: [baby],
        upgrades: const [],
        downgrades: const [],
      ));
    }

    final startIdx = forceStartIndex != null
        ? forceStartIndex % dealtPlayers.length
        : _random.nextInt(dealtPlayers.length);

    final initial = state.copyWith(
      players: dealtPlayers,
      nurseryDeck: nursery,
      drawDeck: deck,
      drawDeckCount: deck.length,
      discardPile: const [],
      targetUnicornsToWin: targetWins,
      activePlayerIndex: startIdx,
      turnNumber: 1,
      actionsRemaining: 1,
      extraTurnsRemaining: 0,
      skipToEndAfterBegin: false,
      pendingTurnStartCardIds: const [],
      clearNeighStack: true,
      clearPendingChoice: true,
      queuedTasks: const [],
      tetheredUnicorns: const [],
      winnerIds: const [],
      winReason: null,
      lastDrawSeq: 0,
      lastDrawPlayerId: null,
      log: [
        'Partida iniciada! Meta: $targetWins Unicórnios no Estábulo (${dealtPlayers.length} jogadores).',
        'Cada jogador começou com 1 Unicórnio Bebê e 5 cartas na mão.',
        'Turno de ${dealtPlayers[startIdx].name}!',
      ],
    );

    return UuActionResult(_beginTurn(initial));
  }

  /// Verifica se um jogador pode jogar determinada carta na Fase de Ação.
  String? validatePlayCard(UuState state, String playerId, String cardId,
      {String? targetPlayerId}) {
    if (state.phase != UuPhase.actionPhase) {
      return 'Só é possível jogar cartas na Fase de Ação.';
    }
    if (state.activePlayer?.id != playerId) {
      return 'Não é o seu turno.';
    }
    if (state.actionsRemaining <= 0) {
      return 'Você não tem mais ações neste turno.';
    }
    final player = state.playerById(playerId);
    if (player == null) return 'Jogador inválido.';
    final card = _findCardInList(player.hand, cardId);
    if (card == null) return 'Carta não encontrada na sua mão.';

    if (card.type == UuCardType.instant) {
      return 'Cartas Instantâneas (Neigh) só são jogadas para cancelar outra carta.';
    }
    if (card.type == UuCardType.upgrade && player.hasBrokenStable) {
      return 'Estábulo Quebrado impede você de jogar cartas de Upgrade!';
    }
    if (card.type == UuCardType.basicUnicorn) {
      final queenOwner = state.players.where((p) =>
          p.id != playerId &&
          p.hasUnicornEffect(UuEffectId.unicornioAbelhaRainha));
      if (queenOwner.isNotEmpty) {
        return 'Unicórnio Abelha Rainha de ${queenOwner.first.name} impede você de jogar Unicórnios Básicos!';
      }
    }
    if (card.isUnicorn &&
        player.hasTinyStable &&
        !player.hasPandamonium &&
        player.unicorns.length >= 5) {
      return 'Pequeno Curral limita seu Estábulo a no máximo 5 Unicórnios!';
    }
    if (card.type == UuCardType.downgrade) {
      final dest = targetPlayerId != null
          ? state.playerById(targetPlayerId)
          : null;
      if (dest == null) {
        return 'Escolha em qual Estábulo jogar esta Desvantagem.';
      }
    }
    if (card.type == UuCardType.upgrade && targetPlayerId != null) {
      if (state.playerById(targetPlayerId) == null) {
        return 'Estábulo de destino inválido.';
      }
    }
    // Restrições mínimas de cartas mágicas obrigatórias
    if (card.effectId == UuEffectId.doisPorUm &&
        _sacrificeableCards(player).isEmpty) {
      return 'Dois por Um exige sacrificar 1 carta do seu Estábulo.';
    }
    if (card.effectId == UuEffectId.trocaDeUnicornios) {
      final myU = player.hasPandamonium ? const <UuCard>[] : player.unicorns;
      final otherU = _otherStableUnicorns(state, playerId);
      if (myU.isEmpty || otherU.isEmpty) {
        return 'Troca de Unicórnios exige pelo menos 1 Unicórnio no seu Estábulo e 1 em outro.';
      }
    }
    return null;
  }

  /// Fase 2 (Compra obrigatória) ou Fase 3 (Ação: comprar 1 carta adicional).
  UuActionResult drawCardFromDeck(UuState state, String playerId) {
    if (state.activePlayer?.id != playerId) {
      return UuActionResult(state, error: 'Não é o seu turno.');
    }
    if (state.phase != UuPhase.drawPhase && state.phase != UuPhase.actionPhase) {
      return UuActionResult(state, error: 'Não é momento de comprar do baralho.');
    }

    if (state.drawDeck.isEmpty) {
      return UuActionResult(_finishByEmptyDeck(state));
    }

    final drawn = state.drawDeck.first;
    final remDeck = state.drawDeck.sublist(1);
    final player = state.playerById(playerId)!;
    final updatedPlayer = player.copyWith(hand: [...player.hand, drawn]);
    var next = _replacePlayer(state, updatedPlayer).copyWith(
      drawDeck: remDeck,
      drawDeckCount: remDeck.length,
      lastDrawSeq: state.lastDrawSeq + 1,
      lastDrawPlayerId: playerId,
    );

    if (state.phase == UuPhase.drawPhase) {
      next = next.copyWith(
        phase: UuPhase.actionPhase,
        statusBanner:
            'Fase de Ação de ${player.name}: jogue 1 carta (ou toque no Baralho para comprar).',
        log: _appendLog(next.log, '${player.name} comprou 1 carta na Fase de Compra.'),
      );
      if (next.drawDeck.isEmpty) {
        return UuActionResult(_finishByEmptyDeck(next));
      }
      return UuActionResult(next);
    } else {
      // Ação = Comprar 1 carta encerra a Fase de Ação
      next = next.copyWith(
        actionsRemaining: 0,
        log: _appendLog(next.log,
            '${player.name} usou sua Ação para comprar 1 carta adicional.'),
      );
      if (next.drawDeck.isEmpty) {
        return UuActionResult(_finishByEmptyDeck(next));
      }
      return UuActionResult(_proceedAfterActionOrTasks(next));
    }
  }

  /// Fase 3: Jogar 1 carta da mão -> abre Janela de Relinchar (Neigh).
  UuActionResult playCard(
    UuState state, {
    required String playerId,
    required String cardId,
    String? targetPlayerId,
  }) {
    final err = validatePlayCard(state, playerId, cardId,
        targetPlayerId: targetPlayerId);
    if (err != null) return UuActionResult(state, error: err);

    final player = state.playerById(playerId)!;
    final card = _findCardInList(player.hand, cardId)!;
    final newHand = player.hand.where((c) => c.id != cardId).toList();
    final destId = card.type == UuCardType.downgrade
        ? targetPlayerId!
        : (card.type == UuCardType.upgrade
            ? (targetPlayerId ?? playerId)
            : playerId);

    var next = _replacePlayer(state, player.copyWith(hand: newHand)).copyWith(
      actionsRemaining: (state.actionsRemaining - 1).clamp(0, 5),
      log: _appendLog(
        state.log,
        card.type == UuCardType.downgrade
            ? '${player.name} tentou jogar ${card.name} no Estábulo de ${state.playerById(destId)?.name ?? ""}.'
            : '${player.name} tentou jogar ${card.name}.',
      ),
    );

    final pending = UuPendingPlay(
      playerId: playerId,
      card: card,
      targetPlayerId: destId,
    );

    // Upgrade YAY: cartas do jogador não podem sofrer efeito de Neigh!
    if (player.hasYay) {
      next = next.copyWith(
        log: _appendLog(
          next.log,
          'YAY protege ${card.name} de ${player.name} contra Neigh!',
        ),
      );
      return UuActionResult(_executePlayedCard(next, pending));
    }

    // Abre a Janela de Relinchar (Neigh) apenas se existir algum oponente elegível com Instantânea
    final stack = UuNeighStack(pendingPlay: pending);
    next = next.copyWith(
      phase: UuPhase.neighWindow,
      neighStack: stack,
    );
    return UuActionResult(_evaluateNeighWindow(next));
  }

  /// Responder na Janela de Relinchar (Neigh): jogar Neigh/Super Neigh ou Passar.
  UuActionResult respondNeigh(
    UuState state, {
    required String playerId,
    String? instantCardId,
  }) {
    if (state.phase != UuPhase.neighWindow || state.neighStack == null) {
      return UuActionResult(state, error: 'Não há janela de Neigh aberta.');
    }
    final stack = state.neighStack!;
    final player = state.playerById(playerId);
    if (player == null) return UuActionResult(state, error: 'Jogador inválido.');

    if (instantCardId == null || instantCardId.isEmpty) {
      if (stack.passedPlayerIds.contains(playerId)) {
        return UuActionResult(state);
      }
      final updatedStack = stack.copyWith(
        passedPlayerIds: [...stack.passedPlayerIds, playerId],
      );
      return UuActionResult(
          _evaluateNeighWindow(state.copyWith(neighStack: updatedStack)));
    }

    // Jogando Neigh ou Super Neigh!
    if (stack.lastActorId == playerId) {
      return UuActionResult(state,
          error: 'Você não pode usar Neigh sobre a sua própria carta.');
    }
    if (!player.canPlayInstants) {
      return UuActionResult(state,
          error: 'Você está impedido de jogar cartas Instantâneas.');
    }
    final card = _findCardInList(player.hand, instantCardId);
    if (card == null || card.type != UuCardType.instant) {
      return UuActionResult(state, error: 'Carta Instantânea inválida.');
    }

    final updatedPlayer = player.copyWith(
      hand: player.hand.where((c) => c.id != card.id).toList(),
    );
    final newEntries = [...stack.neighCards, UuNeighEntry(playerId: playerId, card: card)];
    final nextStack = UuNeighStack(
      pendingPlay: stack.pendingPlay,
      neighCards: newEntries,
      passedPlayerIds: const [],
    );

    var next = _replacePlayer(state, updatedPlayer).copyWith(
      neighStack: nextStack,
      log: _appendLog(
        state.log,
        card.effectId == UuEffectId.superNeigh
            ? '${player.name} jogou SUPER NEIGH! Impossível cancelar!'
            : '${player.name} jogou NEIGH! (Pilha: ${newEntries.length})',
      ),
    );

    // Super Neigh encerra a pilha imediatamente!
    if (card.effectId == UuEffectId.superNeigh) {
      return UuActionResult(_resolveNeighStack(next));
    }

    return UuActionResult(_evaluateNeighWindow(next));
  }

  /// Responder a uma escolha pendente (`UuPhase.waitingChoice`).
  UuActionResult submitChoice(
    UuState state, {
    required String playerId,
    bool skip = false,
    String? selectedPlayerId,
    List<String> selectedCardIds = const [],
  }) {
    if (state.phase != UuPhase.waitingChoice || state.pendingChoice == null) {
      return UuActionResult(state, error: 'Nenhuma escolha pendente.');
    }
    final choice = state.pendingChoice!;
    if (choice.chooserPlayerId != playerId) {
      return UuActionResult(state, error: 'Aguardando escolha de outro jogador.');
    }

    if (skip) {
      if (!choice.optional) {
        return UuActionResult(state, error: 'Esta escolha é obrigatória.');
      }
      return UuActionResult(_handleChoiceSkipped(state, choice));
    }

    switch (choice.kind) {
      case UuChoiceKind.chooseTurnStartTrigger:
        if (selectedCardIds.isEmpty ||
            !choice.allowedCardIds.contains(selectedCardIds.first)) {
          return UuActionResult(state, error: 'Selecione um efeito válido.');
        }
        return UuActionResult(
            _resolveTurnStartChoice(state, choice, selectedCardIds.first));

      case UuChoiceKind.choosePlayer:
        if (selectedPlayerId == null ||
            !choice.allowedPlayerIds.contains(selectedPlayerId)) {
          return UuActionResult(state, error: 'Selecione um jogador válido.');
        }
        return UuActionResult(
            _resolvePlayerChoice(state, choice, selectedPlayerId));

      case UuChoiceKind.chooseStableCard:
        if (selectedCardIds.isEmpty ||
            !choice.allowedCardIds.contains(selectedCardIds.first)) {
          return UuActionResult(state, error: 'Selecione uma carta válida.');
        }
        return UuActionResult(
            _resolveStableCardChoice(state, choice, selectedCardIds.first));

      case UuChoiceKind.chooseHandCardsToDiscard:
        final unique = selectedCardIds.toSet().toList();
        if (unique.length != choice.requiredCount ||
            !unique.every((id) => choice.allowedCardIds.contains(id))) {
          return UuActionResult(
            state,
            error: 'Selecione exatamente ${choice.requiredCount} carta(s) para descartar.',
          );
        }
        return UuActionResult(_resolveDiscardChoice(state, choice, unique));

      case UuChoiceKind.chooseCardFromList:
        if (selectedCardIds.isEmpty ||
            !choice.allowedCardIds.contains(selectedCardIds.first)) {
          return UuActionResult(state, error: 'Selecione uma carta da lista.');
        }
        return UuActionResult(
            _resolveListCardChoice(state, choice, selectedCardIds.first));

      case UuChoiceKind.chooseBlackKnightSave:
        // selectedCardIds não vazio = sacrificar Cavaleiro Negro; skip = não sacrificar
        return UuActionResult(_resolveBlackKnightChoice(
          state,
          choice,
          sacrificeKnight: selectedCardIds.isNotEmpty,
        ));
    }
  }

  /// Passo automático de IA para Bots (jamais toma decisões por jogadores humanos!).
  UuState? stepBotIfNeeded(UuState state) {
    if (state.phase == UuPhase.lobby || state.phase == UuPhase.gameOver) {
      return null;
    }

    // 1) Bot na Janela de Neigh
    if (state.phase == UuPhase.neighWindow && state.neighStack != null) {
      final eligible = _eligibleNeighResponders(state, state.neighStack!);
      for (final pid in eligible) {
        final bot = state.playerById(pid);
        if (bot == null || !bot.isBot) continue;
        final stack = state.neighStack!;
        final wantsToCancel = stack.wouldCancel
            ? (stack.pendingPlay.playerId == bot.id)
            : (stack.pendingPlay.playerId != bot.id &&
                (stack.pendingPlay.card.isUnicorn ||
                    stack.pendingPlay.card.type == UuCardType.magic ||
                    stack.pendingPlay.targetPlayerId == bot.id));
        final instants =
            bot.hand.where((c) => c.type == UuCardType.instant).toList();
        if (wantsToCancel && instants.isNotEmpty && _random.nextDouble() < 0.45) {
          final chosen = instants.first;
          return respondNeigh(state, playerId: bot.id, instantCardId: chosen.id)
              .state;
        }
        return respondNeigh(state, playerId: bot.id).state;
      }
      return null;
    }

    // 2) Bot em escolha pendente
    if (state.phase == UuPhase.waitingChoice && state.pendingChoice != null) {
      final choice = state.pendingChoice!;
      final bot = state.playerById(choice.chooserPlayerId);
      if (bot == null || !bot.isBot) return null;

      switch (choice.kind) {
        case UuChoiceKind.chooseTurnStartTrigger:
          if (choice.allowedCardIds.isNotEmpty) {
            return submitChoice(
              state,
              playerId: bot.id,
              selectedCardIds: [choice.allowedCardIds.first],
            ).state;
          }
          return submitChoice(state, playerId: bot.id, skip: true).state;

        case UuChoiceKind.choosePlayer:
          if (choice.allowedPlayerIds.isEmpty) {
            return submitChoice(state, playerId: bot.id, skip: true).state;
          }
          // Escolhe o oponente líder em unicórnios
          final sorted = [...choice.allowedPlayerIds]..sort((a, b) {
              final pa = state.playerById(a);
              final pb = state.playerById(b);
              return (pb?.unicornScore ?? 0).compareTo(pa?.unicornScore ?? 0);
            });
          return submitChoice(
            state,
            playerId: bot.id,
            selectedPlayerId: sorted.first,
          ).state;

        case UuChoiceKind.chooseStableCard:
          if (choice.allowedCardIds.isEmpty) {
            return submitChoice(state, playerId: bot.id, skip: true).state;
          }
          // Evita destruir o próprio unicórnio quando opcional
          final oppCards = choice.allowedCardIds.where((cid) {
            final owner = _ownerOfStableCard(state, cid);
            return owner != null && owner.id != bot.id;
          }).toList();
          if (choice.contextKey.contains('destroy') ||
              choice.contextKey.contains('steal') ||
              choice.contextKey.contains('return') ||
              choice.contextKey.contains('swap_other')) {
            if (oppCards.isNotEmpty) {
              return submitChoice(state,
                      playerId: bot.id, selectedCardIds: [oppCards.first])
                  .state;
            }
            if (choice.optional) {
              return submitChoice(state, playerId: bot.id, skip: true).state;
            }
          }
          return submitChoice(
            state,
            playerId: bot.id,
            selectedCardIds: [choice.allowedCardIds.first],
          ).state;

        case UuChoiceKind.chooseHandCardsToDiscard:
          final pick = choice.allowedCardIds.take(choice.requiredCount).toList();
          return submitChoice(state, playerId: bot.id, selectedCardIds: pick)
              .state;

        case UuChoiceKind.chooseCardFromList:
          if (choice.allowedCardIds.isEmpty) {
            return submitChoice(state, playerId: bot.id, skip: true).state;
          }
          return submitChoice(
            state,
            playerId: bot.id,
            selectedCardIds: [choice.allowedCardIds.first],
          ).state;

        case UuChoiceKind.chooseBlackKnightSave:
          return submitChoice(state, playerId: bot.id, skip: true).state;
      }
    }

    // 3) Turno do Bot (Compra / Ação)
    final active = state.activePlayer;
    if (active == null || !active.isBot) return null;

    if (state.phase == UuPhase.drawPhase) {
      return drawCardFromDeck(state, active.id).state;
    }

    if (state.phase == UuPhase.actionPhase) {
      final opps = state.players.where((p) => p.id != active.id).toList()
        ..sort((a, b) => b.unicornScore.compareTo(a.unicornScore));
      final leaderId = opps.isEmpty ? active.id : opps.first.id;

      // Prioridade: Unicórnio Mágico > Unicórnio Básico > Upgrade > Downgrade > Mágica
      final ordered = [...active.hand]..sort((a, b) {
          int rank(UuCard c) {
            switch (c.type) {
              case UuCardType.magicalUnicorn:
                return 0;
              case UuCardType.basicUnicorn:
                return 1;
              case UuCardType.upgrade:
                return 2;
              case UuCardType.downgrade:
                return 3;
              case UuCardType.magic:
                return 4;
              case UuCardType.babyUnicorn:
                return 1;
              case UuCardType.instant:
                return 9;
            }
          }

          return rank(a).compareTo(rank(b));
        });

      for (final card in ordered) {
        final target = card.type == UuCardType.downgrade ? leaderId : active.id;
        if (validatePlayCard(state, active.id, card.id, targetPlayerId: target) ==
            null) {
          return playCard(
            state,
            playerId: active.id,
            cardId: card.id,
            targetPlayerId: target,
          ).state;
        }
      }
      return drawCardFromDeck(state, active.id).state;
    }

    return null;
  }

  // ==================== FLUXO INTERNO DAS 4 FASES ====================

  UuState _beginTurn(UuState state) {
    final active = state.activePlayer;
    if (active == null) return state;

    // Coleta todas as cartas com gatilho de Início de Turno elegíveis no Estábulo do jogador ativo
    final triggers = <UuCard>[];
    for (final c in active.allStableCards) {
      if (!c.hasTurnStartEffect) continue;
      if (c.isUnicorn && (active.hasBlindingLight || active.hasPandamonium)) {
        continue;
      }
      if (c.effectId == UuEffectId.caudaExtra && !active.hasBasicUnicorn) {
        continue;
      }
      if (c.effectId == UuEffectId.crinaColorida &&
          (!active.hasBasicUnicorn ||
              !active.hand.any((h) => h.type == UuCardType.basicUnicorn))) {
        continue;
      }
      if (c.effectId == UuEffectId.ritualDeInvocacao &&
          (active.hand.where((h) => h.isUnicorn).length < 2 ||
              !state.discardPile.any((d) => d.isUnicorn))) {
        continue;
      }
      if (c.effectId == UuEffectId.bombaDeGlitter &&
          _sacrificeableCards(active).isEmpty) {
        continue;
      }
      if (c.effectId == UuEffectId.ritualSadista &&
          _sacrificeableUnicorns(active).isEmpty) {
        continue;
      }
      if (c.effectId == UuEffectId.lacoDeUnicornio &&
          _otherStableUnicorns(state, active.id).isEmpty) {
        continue;
      }
      if (c.effectId == UuEffectId.rinocornio &&
          _destroyableUnicorns(state).isEmpty) {
        continue;
      }
      triggers.add(c);
    }

    // Corda Dupla ativa automaticamente 2 ações se estiver no estábulo no início do turno
    int actions = 1;
    final interactiveTriggers = <UuCard>[];
    var log = state.log;
    for (final t in triggers) {
      if (t.effectId == UuEffectId.cordaDupla) {
        actions = 2;
        log = _appendLog(
            log, 'Corda Dupla ativa: ${active.name} pode jogar 2 cartas neste turno!');
      } else {
        interactiveTriggers.add(t);
      }
    }

    var next = state.copyWith(
      phase: UuPhase.beginningOfTurn,
      actionsRemaining: actions,
      skipToEndAfterBegin: false,
      pendingTurnStartCardIds: interactiveTriggers.map((c) => c.id).toList(),
      log: log,
    );

    return _processNextTurnStartTrigger(next);
  }

  UuState _processNextTurnStartTrigger(UuState state) {
    final winCheck = _checkVictory(state);
    if (winCheck != null) return winCheck;

    final active = state.activePlayer!;
    // Filtra apenas cartas ainda presentes no estábulo
    final remaining = state.pendingTurnStartCardIds
        .where((id) => active.allStableCards.any((c) => c.id == id))
        .toList();

    if (remaining.isEmpty) {
      if (state.skipToEndAfterBegin) {
        return _enterEndOfTurn(state.copyWith(
          pendingTurnStartCardIds: const [],
          skipToEndAfterBegin: false,
        ));
      }
      // Entra na Fase 2: Fase de Compra (exige clique no Baralho Principal!)
      if (state.drawDeck.isEmpty) {
        return _finishByEmptyDeck(state);
      }
      return state.copyWith(
        phase: UuPhase.drawPhase,
        pendingTurnStartCardIds: const [],
        statusBanner:
            'FASE DE COMPRA • ${active.name}: clique no Baralho Principal para comprar 1 carta!',
      );
    }

    final cards = remaining
        .map((id) => active.allStableCards.firstWhere((c) => c.id == id))
        .toList();

    final hasMandatory =
        cards.any((c) => c.effectId == UuEffectId.ritualSadista);

    return state.copyWith(
      phase: UuPhase.waitingChoice,
      resumePhaseAfterChoice: UuPhase.beginningOfTurn,
      pendingTurnStartCardIds: remaining,
      pendingChoice: UuPendingChoice(
        id: _nextChoiceId(),
        kind: UuChoiceKind.chooseTurnStartTrigger,
        chooserPlayerId: active.id,
        prompt: cards.length == 1
            ? 'Início de Turno: ativar efeito de ${cards.first.name}?'
            : 'Início de Turno: escolha qual efeito resolver primeiro:',
        contextKey: 'turn_start_trigger',
        optional: !hasMandatory,
        allowedCardIds: remaining,
        selectableCards: cards,
      ),
      statusBanner:
          'Início de Turno de ${active.name}: escolha o efeito de início de turno.',
    );
  }

  UuState _resolveTurnStartChoice(
      UuState state, UuPendingChoice choice, String cardId) {
    final active = state.activePlayer!;
    final card = _findCardInList(active.allStableCards, cardId);
    final rest =
        state.pendingTurnStartCardIds.where((id) => id != cardId).toList();
    var next = state.copyWith(
      clearPendingChoice: true,
      pendingTurnStartCardIds: rest,
    );
    if (card == null) return _processNextTurnStartTrigger(next);

    switch (card.effectId) {
      case UuEffectId.caudaExtra:
        next = _drawN(next, active.id, 1, reason: 'Cauda Extra');
        return _continuePipeline(next, UuPhase.beginningOfTurn);

      case UuEffectId.crinaColorida:
        final basics = active.hand
            .where((c) => c.type == UuCardType.basicUnicorn)
            .toList();
        if (basics.isEmpty) return _continuePipeline(next, UuPhase.beginningOfTurn);
        return next.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: UuPhase.beginningOfTurn,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseCardFromList,
            chooserPlayerId: active.id,
            prompt: 'Crina Colorida: escolha 1 Unicórnio Básico da mão para trazer ao Estábulo:',
            contextKey: 'bring_basic_from_hand',
            optional: true,
            allowedCardIds: basics.map((c) => c.id).toList(),
            selectableCards: basics,
          ),
        );

      case UuEffectId.bombaDeGlitter:
        final sac = _sacrificeableCards(active);
        if (sac.isEmpty) return _continuePipeline(next, UuPhase.beginningOfTurn);
        return next.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: UuPhase.beginningOfTurn,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: active.id,
            prompt: 'Bomba de Glitter: escolha 1 carta do seu Estábulo para SACRIFICAR:',
            contextKey: 'glitter_bomb_sacrifice',
            optional: true,
            allowedCardIds: sac.map((c) => c.id).toList(),
            selectableCards: sac,
          ),
        );

      case UuEffectId.lacoDeUnicornio:
        final targets = _otherStableUnicorns(next, active.id);
        if (targets.isEmpty) {
          return _continuePipeline(next, UuPhase.beginningOfTurn);
        }
        return next.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: UuPhase.beginningOfTurn,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: active.id,
            prompt: 'Laço de Unicórnio: escolha 1 Unicórnio adversário para puxar até o fim do turno:',
            contextKey: 'lasso_steal',
            optional: true,
            allowedCardIds: targets.map((c) => c.id).toList(),
            selectableCards: targets,
            meta: {'sourceCardId': card.id},
          ),
        );

      case UuEffectId.ritualDeInvocacao:
        final handUnicorns = active.hand.where((c) => c.isUnicorn).toList();
        final discardUnicorns =
            next.discardPile.where((c) => c.isUnicorn).toList();
        if (handUnicorns.length < 2 || discardUnicorns.isEmpty) {
          return _continuePipeline(next, UuPhase.beginningOfTurn);
        }
        return next.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: UuPhase.beginningOfTurn,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseHandCardsToDiscard,
            chooserPlayerId: active.id,
            prompt: 'Ritual de Invocação: descarte 2 Unicórnios da mão:',
            contextKey: 'summoning_ritual_discard',
            optional: true,
            requiredCount: 2,
            allowedCardIds: handUnicorns.map((c) => c.id).toList(),
            selectableCards: handUnicorns,
          ),
        );

      case UuEffectId.ritualSadista:
        final sac = _sacrificeableUnicorns(active);
        if (sac.isEmpty) {
          next = _drawN(next, active.id, 1, reason: 'Ritual Sadista');
          return _continuePipeline(next, UuPhase.beginningOfTurn);
        }
        return next.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: UuPhase.beginningOfTurn,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: active.id,
            prompt: 'Ritual Sadista (obrigatório): SACRIFIQUE 1 Unicórnio e depois compre 1 carta.',
            contextKey: 'sadistic_ritual_sacrifice',
            optional: false,
            allowedCardIds: sac.map((c) => c.id).toList(),
            selectableCards: sac,
          ),
        );

      case UuEffectId.rinocornio:
        final targets = _destroyableUnicorns(next);
        if (targets.isEmpty) {
          return _continuePipeline(next, UuPhase.beginningOfTurn);
        }
        return next.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: UuPhase.beginningOfTurn,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: active.id,
            prompt: 'Rinocórnio: DESTRUA 1 Unicórnio (seu turno terminará imediatamente após)!',
            contextKey: 'rhinocorn_destroy',
            optional: true,
            allowedCardIds: targets.map((c) => c.id).toList(),
            selectableCards: targets,
          ),
        );

      default:
        return _continuePipeline(next, UuPhase.beginningOfTurn);
    }
  }

  // ==================== PILHA DE RELINCHAR (NEIGH LIFO) ====================

  List<String> _eligibleNeighResponders(UuState state, UuNeighStack stack) {
    final out = <String>[];
    for (final p in state.players) {
      if (p.id == stack.lastActorId) continue;
      if (stack.passedPlayerIds.contains(p.id)) continue;
      if (!p.canPlayInstants) continue;
      if (!p.hand.any((c) => c.type == UuCardType.instant)) continue;
      out.add(p.id);
    }
    return out;
  }

  UuState _evaluateNeighWindow(UuState state) {
    final stack = state.neighStack;
    if (stack == null) return state;
    final eligible = _eligibleNeighResponders(state, stack);
    if (eligible.isEmpty) {
      return _resolveNeighStack(state);
    }
    final names = eligible
        .map((id) => state.playerById(id)?.name ?? '')
        .where((n) => n.isNotEmpty)
        .join(', ');
    return state.copyWith(
      phase: UuPhase.neighWindow,
      statusBanner:
          'Janela de NEIGH sobre ${stack.pendingPlay.card.name} • Aguardando: $names',
    );
  }

  UuState _resolveNeighStack(UuState state) {
    final stack = state.neighStack!;
    final isCanceled = stack.wouldCancel;
    final discardedNeighs = stack.neighCards.map((e) => e.card).toList();

    var next = state.copyWith(
      clearNeighStack: true,
      discardPile: [...state.discardPile, ...discardedNeighs],
    );

    if (isCanceled) {
      next = next.copyWith(
        discardPile: [...next.discardPile, stack.pendingPlay.card],
        log: _appendLog(
          next.log,
          '${stack.pendingPlay.card.name} foi NEGADA pela pilha de Neigh (${stack.neighCards.length}) e foi para o Descarte!',
        ),
      );
      return _proceedAfterActionOrTasks(next);
    }

    return _executePlayedCard(next, stack.pendingPlay);
  }

  // ==================== EXECUÇÃO DA CARTA JOGADA ====================

  UuState _executePlayedCard(UuState state, UuPendingPlay play) {
    final card = play.card;
    final actor = state.playerById(play.playerId)!;
    final destId = play.targetPlayerId ?? play.playerId;

    if (card.isUnicorn) {
      var next = _enterUnicornIntoStable(state, destId, card,
          triggerEnterEffect: true);
      return _continuePipeline(next, UuPhase.actionPhase);
    }

    if (card.type == UuCardType.upgrade) {
      final dest = state.playerById(destId)!;
      var next = _replacePlayer(
        state,
        dest.copyWith(upgrades: [...dest.upgrades, card]),
      ).copyWith(
        log: _appendLog(
            state.log, '${actor.name} colocou o Upgrade ${card.name} no Estábulo de ${dest.name}.'),
      );
      return _continuePipeline(next, UuPhase.actionPhase);
    }

    if (card.type == UuCardType.downgrade) {
      final dest = state.playerById(destId)!;
      var next = _replacePlayer(
        state,
        dest.copyWith(downgrades: [...dest.downgrades, card]),
      ).copyWith(
        log: _appendLog(
            state.log, '${actor.name} aplicou a Desvantagem ${card.name} em ${dest.name}!'),
      );
      // Se Pequeno Curral foi jogado em alguém com >5 unicórnios, exige sacrifício!
      if (card.effectId == UuEffectId.pequenoCurral) {
        next = _enforceTinyStableTask(next, dest.id);
      }
      return _continuePipeline(next, UuPhase.actionPhase);
    }

    // Mágica (vai para o Descarte exceto Chacoalha Tudo que volta pro deck!)
    var next = state;
    if (card.effectId != UuEffectId.chacoalhaTudo) {
      next = next.copyWith(discardPile: [...next.discardPile, card]);
    }
    next = next.copyWith(
      log: _appendLog(next.log, '${actor.name} resolveu a Mágica ${card.name}!'),
    );
    next = _resolveMagicCard(next, actor.id, card);
    return _continuePipeline(next, UuPhase.actionPhase);
  }

  UuState _resolveMagicCard(UuState state, String actorId, UuCard card) {
    final actor = state.playerById(actorId)!;
    switch (card.effectId) {
      case UuEffectId.bomNegocio:
        var next = _drawN(state, actorId, 3, reason: 'Bom Negócio');
        return _enqueueTask(next, UuQueuedTask(
          type: 'force_discard',
          playerId: actorId,
          data: {'count': 1, 'reason': 'Bom Negócio'},
        ));

      case UuEffectId.trevoDaSorte:
        var next = _drawN(state, actorId, 2, reason: 'Trevo da Sorte');
        next = next.copyWith(
          extraTurnsRemaining: next.extraTurnsRemaining + 1,
          log: _appendLog(next.log,
              '${actor.name} ganhou +1 turno extra graças ao Trevo da Sorte!'),
        );
        return _enqueueTask(next, UuQueuedTask(
          type: 'force_discard',
          playerId: actorId,
          data: {'count': 3, 'reason': 'Trevo da Sorte'},
        ));

      case UuEffectId.botaoDeReset:
        var next = state;
        final removed = <UuCard>[];
        for (final p in next.players) {
          removed.addAll(p.upgrades);
          removed.addAll(p.downgrades);
          next = _replacePlayer(
            next,
            p.copyWith(upgrades: const [], downgrades: const []),
          );
        }
        final combinedDeck = [...next.drawDeck, ...next.discardPile, ...removed]
          ..shuffle(_random);
        return next.copyWith(
          drawDeck: combinedDeck,
          drawDeckCount: combinedDeck.length,
          discardPile: const [],
          log: _appendLog(next.log,
              'Botão de Reset: todos Upgrades/Downgrades sacrificados e Descarte embaralhado no deck!'),
        );

      case UuEffectId.chacoalhaTudo:
        final p = state.playerById(actorId)!;
        final combinedDeck = [
          ...state.drawDeck,
          ...state.discardPile,
          ...p.hand,
          card,
        ]..shuffle(_random);
        var next = _replacePlayer(state, p.copyWith(hand: const [])).copyWith(
          drawDeck: combinedDeck,
          drawDeckCount: combinedDeck.length,
          discardPile: const [],
          log: _appendLog(state.log,
              'Chacoalha Tudo: ${p.name} embaralhou mão e descarte no deck e compra 5 cartas!'),
        );
        return _drawN(next, actorId, 5, reason: 'Chacoalha Tudo');

      case UuEffectId.barganhaInjusta:
        final others =
            state.players.where((p) => p.id != actorId).map((p) => p.id).toList();
        if (others.isEmpty) return state;
        return _enqueueTask(state, UuQueuedTask(
          type: 'choose_player_effect',
          playerId: actorId,
          data: {'effect': 'unfair_bargain', 'allowed': others},
        ));

      case UuEffectId.rouboEmFlagrante:
        final others = state.players
            .where((p) => p.id != actorId && p.hand.isNotEmpty)
            .map((p) => p.id)
            .toList();
        if (others.isEmpty) return state;
        return _enqueueTask(state, UuQueuedTask(
          type: 'choose_player_effect',
          playerId: actorId,
          data: {'effect': 'blatant_thievery_pick_player', 'allowed': others},
        ));

      case UuEffectId.diminuidorDeUnicornios:
        final targets = state.players
            .where((p) => !p.hasPandamonium && p.unicorns.isNotEmpty)
            .map((p) => p.id)
            .toList();
        if (targets.isEmpty) return state;
        return _enqueueTask(state, UuQueuedTask(
          type: 'choose_player_effect',
          playerId: actorId,
          data: {'effect': 'unicorn_shrinkray', 'allowed': targets},
        ));

      case UuEffectId.venenoDeUnicornio:
        return _enqueueTask(state, UuQueuedTask(
          type: 'destroy_unicorn',
          playerId: actorId,
          data: {'optional': false, 'reason': 'Veneno de Unicórnio'},
        ));

      case UuEffectId.doisPorUm:
        var next = _enqueueTask(state, UuQueuedTask(
          type: 'sacrifice_any',
          playerId: actorId,
          data: {'optional': false, 'reason': 'Dois por Um'},
        ));
        next = _enqueueTask(next, UuQueuedTask(
          type: 'destroy_any',
          playerId: actorId,
          data: {'optional': false, 'reason': 'Dois por Um (1ª destruição)'},
        ));
        return _enqueueTask(next, UuQueuedTask(
          type: 'destroy_any',
          playerId: actorId,
          data: {'optional': false, 'reason': 'Dois por Um (2ª destruição)'},
        ));

      case UuEffectId.miraPrecisa:
        return _enqueueTask(state, UuQueuedTask(
          type: 'sac_or_destroy_mod',
          playerId: actorId,
          data: {'optional': false, 'reason': 'Mira Precisa'},
        ));

      case UuEffectId.mudancaDeAlvo:
        return _enqueueTask(state, UuQueuedTask(
          type: 'move_mod_step1',
          playerId: actorId,
          data: {'reason': 'Mudança de Alvo'},
        ));

      case UuEffectId.coice:
        return _enqueueTask(state, UuQueuedTask(
          type: 'return_any_and_discard',
          playerId: actorId,
          data: {'reason': 'Coice'},
        ));

      case UuEffectId.tornadoDeGlitter:
        var next = state;
        for (final p in state.players) {
          if (p.allStableCards.isNotEmpty) {
            next = _enqueueTask(next, UuQueuedTask(
              type: 'return_own_card',
              playerId: p.id,
              data: {'reason': 'Tornado de Glitter'},
            ));
          }
        }
        return next;

      case UuEffectId.trocaDeUnicornios:
        return _enqueueTask(state, UuQueuedTask(
          type: 'swap_unicorn_step1',
          playerId: actorId,
          data: {'reason': 'Troca de Unicórnios'},
        ));

      case UuEffectId.vortexMistico:
        var next = state;
        for (final p in state.players) {
          if (p.hand.isNotEmpty) {
            next = _enqueueTask(next, UuQueuedTask(
              type: 'force_discard',
              playerId: p.id,
              data: {'count': 1, 'reason': 'Vórtex Místico'},
            ));
          }
        }
        return _enqueueTask(next, UuQueuedTask(
          type: 'shuffle_discard_into_deck',
          playerId: actorId,
          data: {'reason': 'Vórtex Místico'},
        ));

      default:
        return state;
    }
  }

  // ==================== MOVIMENTAÇÃO DE UNICÓRNIOS & GATILHOS ====================

  UuState _enterUnicornIntoStable(
    UuState state,
    String ownerId,
    UuCard unicorn, {
    required bool triggerEnterEffect,
  }) {
    final owner = state.playerById(ownerId)!;
    var next = _replacePlayer(
      state,
      owner.copyWith(unicorns: [...owner.unicorns, unicorn]),
    ).copyWith(
      log: _appendLog(
          state.log, '${unicorn.name} entrou no Estábulo de ${owner.name}!'),
    );

    // Arame Farpado: descarta 1 sempre que um Unicórnio entra no seu estábulo!
    final refreshed = next.playerById(ownerId)!;
    if (refreshed.hasBarbedWire && !refreshed.hasPandamonium) {
      next = _enqueueTask(next, UuQueuedTask(
        type: 'force_discard',
        playerId: ownerId,
        data: {'count': 1, 'reason': 'Arame Farpado (unicórnio entrou)'},
      ));
    }

    // Pequeno Curral: se exceder 5 unicórnios, sacrifica excesso
    next = _enforceTinyStableTask(next, ownerId);

    // Efeitos "Quando esta carta entra no seu Estábulo" (bloqueados por Luz Cegante ou Pandamônio)
    if (triggerEnterEffect &&
        !refreshed.hasBlindingLight &&
        !refreshed.hasPandamonium) {
      next = _triggerUnicornOnEnter(next, ownerId, unicorn);
    }

    return next;
  }

  UuState _triggerUnicornOnEnter(UuState state, String ownerId, UuCard card) {
    switch (card.effectId) {
      case UuEffectId.americornio:
        final opps = state.players
            .where((p) => p.id != ownerId && p.hand.isNotEmpty)
            .map((p) => p.id)
            .toList();
        if (opps.isEmpty) return state;
        return _enqueueTask(state, UuQueuedTask(
          type: 'choose_player_effect',
          playerId: ownerId,
          data: {
            'effect': 'americorn_steal_random',
            'allowed': opps,
            'optional': true,
          },
        ));

      case UuEffectId.espigaDeUnicornio:
        var next = _drawN(state, ownerId, 2, reason: 'Espiga de Unicórnio');
        return _enqueueTask(next, UuQueuedTask(
          type: 'force_discard',
          playerId: ownerId,
          data: {'count': 1, 'reason': 'Espiga de Unicórnio'},
        ));

      case UuEffectId.narvalAtraente:
        return _enqueueTask(state, UuQueuedTask(
          type: 'steal_upgrade',
          playerId: ownerId,
          data: {'optional': true, 'reason': 'Narval Atraente'},
        ));

      case UuEffectId.narvalCharmoso:
        return _enqueueTask(state, UuQueuedTask(
          type: 'search_deck',
          playerId: ownerId,
          data: {'filter': 'upgrade', 'reason': 'Narval Charmoso'},
        ));

      case UuEffectId.oGrandeNarval:
        return _enqueueTask(state, UuQueuedTask(
          type: 'search_deck',
          playerId: ownerId,
          data: {'filter': 'narval', 'reason': 'O Grande Narval'},
        ));

      case UuEffectId.shabbyONarval:
        return _enqueueTask(state, UuQueuedTask(
          type: 'search_deck',
          playerId: ownerId,
          data: {'filter': 'downgrade', 'reason': 'Shabby, o Narval'},
        ));

      case UuEffectId.torpedoNarval:
        final p = state.playerById(ownerId)!;
        if (p.downgrades.isEmpty) return state;
        final removed = [...p.downgrades];
        return _replacePlayer(state, p.copyWith(downgrades: const [])).copyWith(
          discardPile: [...state.discardPile, ...removed],
          log: _appendLog(state.log,
              'Torpedo Narval sacrificou todos os ${removed.length} Downgrade(s) de ${p.name}!'),
        );

      case UuEffectId.tubaraoComChifre:
        return _enqueueTask(state, UuQueuedTask(
          type: 'shark_destroy',
          playerId: ownerId,
          data: {'sharkCardId': card.id},
        ));

      case UuEffectId.unicornioArcoIris:
        return _enqueueTask(state, UuQueuedTask(
          type: 'bring_basic_from_hand_task',
          playerId: ownerId,
          data: {'reason': 'Unicórnio Arco-íris'},
        ));

      case UuEffectId.unicornioMagicoVoador:
        return _enqueueTask(state, UuQueuedTask(
          type: 'pick_from_discard',
          playerId: ownerId,
          data: {'filter': 'magic', 'reason': 'Unicórnio Mágico Voador'},
        ));

      case UuEffectId.unicornioMajestosoVoador:
        return _enqueueTask(state, UuQueuedTask(
          type: 'pick_from_discard',
          playerId: ownerId,
          data: {'filter': 'unicorn', 'reason': 'Unicórnio Majestoso Voador'},
        ));

      case UuEffectId.unicornioVoadorAgil:
        return _enqueueTask(state, UuQueuedTask(
          type: 'pick_from_discard',
          playerId: ownerId,
          data: {'filter': 'instant', 'reason': 'Unicórnio Voador Ágil'},
        ));

      case UuEffectId.unicornioRicoVoador:
        return _drawN(state, ownerId, 1, reason: 'Unicórnio Rico Voador');

      case UuEffectId.unicornioVoadorIrritante:
        final playersWithCards = state.players
            .where((p) => p.hand.isNotEmpty)
            .map((p) => p.id)
            .toList();
        if (playersWithCards.isEmpty) return state;
        return _enqueueTask(state, UuQueuedTask(
          type: 'choose_player_effect',
          playerId: ownerId,
          data: {
            'effect': 'annoying_flying_discard',
            'allowed': playersWithCards,
          },
        ));

      case UuEffectId.unicornioMotosserra:
        return _enqueueTask(state, UuQueuedTask(
          type: 'sac_or_destroy_mod',
          playerId: ownerId,
          data: {'optional': true, 'reason': 'Unicórnio Motosserra'},
        ));

      case UuEffectId.unicornioSedutor:
        return _enqueueTask(state, UuQueuedTask(
          type: 'seductive_steal',
          playerId: ownerId,
          data: {'sourceCardId': card.id},
        ));

      case UuEffectId.unicornioSereia:
        return _enqueueTask(state, UuQueuedTask(
          type: 'mermaid_return',
          playerId: ownerId,
          data: {'reason': 'Unicórnio Sereia'},
        ));

      default:
        return state;
    }
  }

  /// Remove uma carta de um Estábulo respeitando REGRA GLOBAL DE UNICÓRNIO BEBÊ,
  /// Unicórnios Voadores, Pontudo, Sedutor, UniCão, Aura Arco-íris e Arame Farpado!
  UuState _removeStableCard(
    UuState state, {
    required String ownerId,
    required String cardId,
    required String mode, // 'sacrifice' | 'destroy' | 'return'
    bool skipBlackKnightCheck = false,
  }) {
    final owner = state.playerById(ownerId);
    if (owner == null) return state;

    final card = _findCardInList(owner.allStableCards, cardId);
    if (card == null) return state;

    // UniCão nunca pode ser sacrificado ou destruído!
    if (card.effectId == UuEffectId.unicao &&
        (mode == 'sacrifice' || mode == 'destroy')) {
      return state.copyWith(
        log: _appendLog(state.log, 'UniCão não pode ser sacrificado ou destruído!'),
      );
    }

    // Aura Arco-íris protege contra destruição de Unicórnios!
    if (card.isUnicorn && mode == 'destroy' && owner.hasRainbowAura) {
      return state.copyWith(
        log: _appendLog(
            state.log, 'Aura Arco-íris protegeu ${card.name} de ${owner.name}!'),
      );
    }

    // Unicórnio Cavaleiro Negro: dono pode sacrificar Cavaleiro Negro ao invés de destruir outro unicórnio!
    if (!skipBlackKnightCheck &&
        mode == 'destroy' &&
        card.isUnicorn &&
        card.effectId != UuEffectId.unicornioCavaleiroNegro &&
        owner.hasUnicornEffect(UuEffectId.unicornioCavaleiroNegro)) {
      final knight = owner.unicorns.firstWhere(
          (u) => u.effectId == UuEffectId.unicornioCavaleiroNegro);
      return _enqueueTask(state, UuQueuedTask(
        type: 'black_knight_prompt',
        playerId: ownerId,
        data: {
          'targetCardId': card.id,
          'targetCardName': card.name,
          'knightCardId': knight.id,
        },
      ));
    }

    // Remove do estábulo
    final newUnicorns = owner.unicorns.where((c) => c.id != cardId).toList();
    final newUpgrades = owner.upgrades.where((c) => c.id != cardId).toList();
    final newDowngrades = owner.downgrades.where((c) => c.id != cardId).toList();
    var nextOwner = owner.copyWith(
      unicorns: newUnicorns,
      upgrades: newUpgrades,
      downgrades: newDowngrades,
    );

    var nextNursery = [...state.nurseryDeck];
    var nextDiscard = [...state.discardPile];
    String destMsg;

    // 1) REGRA GLOBAL DE UNICÓRNIO BEBÊ: sempre volta ao Berçário!
    if (card.isBaby) {
      nextNursery.add(card);
      destMsg = 'voltou para o Berçário';
    } else if (mode == 'return') {
      nextOwner = nextOwner.copyWith(hand: [...nextOwner.hand, card]);
      destMsg = 'voltou para a mão de ${owner.name}';
    } else if (card.isFlyingUnicorn &&
        !owner.hasBlindingLight &&
        !owner.hasPandamonium &&
        (mode == 'sacrifice' || mode == 'destroy')) {
      // Unicórnios Voadores retornam para a mão quando sacrificados ou destruídos!
      nextOwner = nextOwner.copyWith(hand: [...nextOwner.hand, card]);
      destMsg = 'voou de volta para a mão de ${owner.name}';
    } else {
      nextDiscard.add(card);
      destMsg = 'foi para o Descarte';
    }

    var next = _replacePlayer(state, nextOwner).copyWith(
      nurseryDeck: nextNursery,
      discardPile: nextDiscard,
      log: _appendLog(
        state.log,
        '${card.name} de ${owner.name} (${mode == 'sacrifice' ? 'sacrificada' : mode == 'destroy' ? 'destruída' : 'retornada'}) $destMsg.',
      ),
    );

    // Se Unicórnio Sedutor saiu do estábulo, devolve o unicórnio roubado ao dono original!
    next = _releaseTethersForSource(next, card.id);

    // Pontudo, o Unicórnio: se sacrificado ou destruído, dono pode destruir 1 Unicórnio!
    if (card.effectId == UuEffectId.pontudoOUnicornio &&
        !owner.hasBlindingLight &&
        !owner.hasPandamonium &&
        (mode == 'sacrifice' || mode == 'destroy')) {
      next = _enqueueTask(next, UuQueuedTask(
        type: 'destroy_unicorn',
        playerId: ownerId,
        data: {'optional': true, 'reason': 'Pontudo, o Unicórnio'},
      ));
    }

    // Arame Farpado: descarta 1 sempre que um Unicórnio sai do estábulo!
    if (card.isUnicorn &&
        nextOwner.hasBarbedWire &&
        !nextOwner.hasPandamonium &&
        nextOwner.hand.isNotEmpty) {
      next = _enqueueTask(next, UuQueuedTask(
        type: 'force_discard',
        playerId: ownerId,
        data: {'count': 1, 'reason': 'Arame Farpado (unicórnio saiu)'},
      ));
    }

    return next;
  }

  UuState _releaseTethersForSource(UuState state, String sourceCardId) {
    final matching = state.tetheredUnicorns
        .where((t) => t.sourceCardId == sourceCardId)
        .toList();
    if (matching.isEmpty) return state;

    var next = state.copyWith(
      tetheredUnicorns: state.tetheredUnicorns
          .where((t) => t.sourceCardId != sourceCardId)
          .toList(),
    );
    for (final tether in matching) {
      final currentOwner = _ownerOfStableCard(next, tether.unicornCardId);
      final originalOwner = next.playerById(tether.originalOwnerId);
      if (currentOwner != null &&
          originalOwner != null &&
          currentOwner.id != originalOwner.id) {
        final u = _findCardInList(currentOwner.unicorns, tether.unicornCardId);
        if (u != null) {
          next = _replacePlayer(
            next,
            currentOwner.copyWith(
              unicorns:
                  currentOwner.unicorns.where((c) => c.id != u.id).toList(),
            ),
          );
          next = _enterUnicornIntoStable(next, originalOwner.id, u,
              triggerEnterEffect: false);
          next = next.copyWith(
            log: _appendLog(next.log,
                '${u.name} voltou para o Estábulo de ${originalOwner.name}.'),
          );
        }
      }
    }
    return next;
  }

  // ==================== FILA DE TAREFAS & CONTINUAÇÃO ====================

  UuState _enqueueTask(UuState state, UuQueuedTask task) =>
      state.copyWith(queuedTasks: [...state.queuedTasks, task]);

  UuState _continuePipeline(UuState state, UuPhase fallbackPhase) {
    final winCheck = _checkVictory(state);
    if (winCheck != null) return winCheck;

    var next = state;
    while (next.queuedTasks.isNotEmpty) {
      final task = next.queuedTasks.first;
      next = next.copyWith(queuedTasks: next.queuedTasks.sublist(1));
      final handled = _runQueuedTask(next, task, fallbackPhase);
      if (handled.phase == UuPhase.waitingChoice ||
          handled.phase == UuPhase.gameOver) {
        return handled;
      }
      next = handled;
      final win = _checkVictory(next);
      if (win != null) return win;
    }

    if (fallbackPhase == UuPhase.beginningOfTurn) {
      return _processNextTurnStartTrigger(next);
    }
    if (fallbackPhase == UuPhase.endOfTurn) {
      return _finalizeEndOfTurn(next);
    }
    return _proceedAfterActionOrTasks(next);
  }

  UuState _proceedAfterActionOrTasks(UuState state) {
    final winCheck = _checkVictory(state);
    if (winCheck != null) return winCheck;

    if (state.actionsRemaining > 0) {
      final active = state.activePlayer!;
      return state.copyWith(
        phase: UuPhase.actionPhase,
        clearPendingChoice: true,
        statusBanner:
            'Corda Dupla! ${active.name} ainda pode jogar mais 1 carta neste turno.',
      );
    }
    return _enterEndOfTurn(state);
  }

  UuState _runQueuedTask(
      UuState state, UuQueuedTask task, UuPhase fallbackPhase) {
    final actor = state.playerById(task.playerId);
    if (actor == null) return state;

    switch (task.type) {
      case 'force_discard':
        final requested = task.data['count'] as int? ?? 1;
        final reason = task.data['reason'] as String? ?? 'Efeito';
        final count = min(requested, actor.hand.length);
        if (count <= 0) return state;
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseHandCardsToDiscard,
            chooserPlayerId: actor.id,
            prompt: '$reason: escolha $count carta(s) da sua mão para DESCARTAR:',
            contextKey: 'generic_discard',
            optional: false,
            requiredCount: count,
            allowedCardIds: actor.hand.map((c) => c.id).toList(),
            selectableCards: actor.hand,
          ),
        );

      case 'shuffle_discard_into_deck':
        final combined = [...state.drawDeck, ...state.discardPile]
          ..shuffle(_random);
        return state.copyWith(
          drawDeck: combined,
          drawDeckCount: combined.length,
          discardPile: const [],
          log: _appendLog(
              state.log, 'A pilha de Descarte foi embaralhada de volta no deck!'),
        );

      case 'choose_player_effect':
        final effect = task.data['effect'] as String? ?? '';
        final allowed = (task.data['allowed'] as List? ?? const [])
            .map((e) => e.toString())
            .where((id) => state.playerById(id) != null)
            .toList();
        if (allowed.isEmpty) return state;
        final optional = task.data['optional'] as bool? ?? false;
        String prompt = 'Escolha um jogador alvo:';
        if (effect == 'unfair_bargain') {
          prompt = 'Barganha Injusta: escolha com qual jogador trocar de mãos:';
        } else if (effect == 'blatant_thievery_pick_player') {
          prompt = 'Roubo em Flagrante: escolha de qual jogador olhar a mão e roubar 1 carta:';
        } else if (effect == 'unicorn_shrinkray') {
          prompt = 'Diminuidor de Unicórnios: escolha o jogador que terá os Unicórnios substituídos por Bebês:';
        } else if (effect == 'americorn_steal_random') {
          prompt = 'Americórnio: escolha um jogador para roubar 1 carta aleatória da mão:';
        } else if (effect == 'annoying_flying_discard') {
          prompt = 'Unicórnio Voador Irritante: escolha um jogador para descartar 1 carta:';
        }
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.choosePlayer,
            chooserPlayerId: actor.id,
            prompt: prompt,
            contextKey: effect,
            optional: optional,
            allowedPlayerIds: allowed,
          ),
        );

      case 'destroy_unicorn':
        final targets = _destroyableUnicorns(state);
        if (targets.isEmpty) return state;
        final optional = task.data['optional'] as bool? ?? false;
        final reason = task.data['reason'] as String? ?? 'Destruir';
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: '$reason: escolha 1 Unicórnio para DESTRUIR:',
            contextKey: 'destroy_card',
            optional: optional,
            allowedCardIds: targets.map((c) => c.id).toList(),
            selectableCards: targets,
          ),
        );

      case 'destroy_any':
        final targets = _destroyableAnyCards(state);
        if (targets.isEmpty) return state;
        final optional = task.data['optional'] as bool? ?? false;
        final reason = task.data['reason'] as String? ?? 'Destruir';
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: '$reason: escolha qualquer carta em jogo para DESTRUIR:',
            contextKey: 'destroy_card',
            optional: optional,
            allowedCardIds: targets.map((c) => c.id).toList(),
            selectableCards: targets,
          ),
        );

      case 'sacrifice_any':
        final sac = _sacrificeableCards(actor);
        if (sac.isEmpty) return state;
        final optional = task.data['optional'] as bool? ?? false;
        final reason = task.data['reason'] as String? ?? 'Sacrificar';
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: '$reason: escolha 1 carta do seu Estábulo para SACRIFICAR:',
            contextKey: 'sacrifice_card',
            optional: optional,
            allowedCardIds: sac.map((c) => c.id).toList(),
            selectableCards: sac,
          ),
        );

      case 'sacrifice_unicorn':
        final sac = _sacrificeableUnicorns(actor);
        if (sac.isEmpty) return state;
        final reason = task.data['reason'] as String? ?? 'Pequeno Curral';
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: '$reason: SACRIFIQUE 1 Unicórnio excedente do seu Estábulo:',
            contextKey: 'sacrifice_card',
            optional: false,
            allowedCardIds: sac.map((c) => c.id).toList(),
            selectableCards: sac,
          ),
        );

      case 'sac_or_destroy_mod':
        final mods = <UuCard>[];
        for (final p in state.players) {
          mods.addAll(p.upgrades);
          mods.addAll(p.downgrades);
        }
        if (mods.isEmpty) return state;
        final optional = task.data['optional'] as bool? ?? false;
        final reason = task.data['reason'] as String? ?? 'Remover Modificador';
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: '$reason: escolha 1 Upgrade ou Downgrade em jogo para remover:',
            contextKey: 'sac_or_destroy_mod',
            optional: optional,
            allowedCardIds: mods.map((c) => c.id).toList(),
            selectableCards: mods,
          ),
        );

      case 'move_mod_step1':
        final mods = <UuCard>[];
        for (final p in state.players) {
          mods.addAll(p.upgrades);
          mods.addAll(p.downgrades);
        }
        if (mods.isEmpty) return state;
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: 'Mudança de Alvo: escolha qual Upgrade ou Downgrade mover:',
            contextKey: 'move_mod_pick_card',
            optional: false,
            allowedCardIds: mods.map((c) => c.id).toList(),
            selectableCards: mods,
          ),
        );

      case 'return_any_and_discard':
        final cards = [for (final p in state.players) ...p.allStableCards];
        if (cards.isEmpty) return state;
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: 'Coice: escolha 1 carta de qualquer Estábulo para devolver à mão (e o dono descarta 1):',
            contextKey: 'back_kick_return',
            optional: false,
            allowedCardIds: cards.map((c) => c.id).toList(),
            selectableCards: cards,
          ),
        );

      case 'return_own_card':
        if (actor.allStableCards.isEmpty) return state;
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: 'Tornado de Glitter: escolha 1 carta do seu Estábulo para devolver à mão:',
            contextKey: 'return_card_only',
            optional: false,
            allowedCardIds: actor.allStableCards.map((c) => c.id).toList(),
            selectableCards: actor.allStableCards,
          ),
        );

      case 'mermaid_return':
        final cards = [for (final p in state.players) ...p.allStableCards];
        if (cards.isEmpty) return state;
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: 'Unicórnio Sereia: escolha 1 carta de qualquer Estábulo para devolver à mão:',
            contextKey: 'return_card_only',
            optional: true,
            allowedCardIds: cards.map((c) => c.id).toList(),
            selectableCards: cards,
          ),
        );

      case 'swap_unicorn_step1':
        final myU = actor.hasPandamonium ? const <UuCard>[] : actor.unicorns;
        final otherU = _otherStableUnicorns(state, actor.id);
        if (myU.isEmpty || otherU.isEmpty) return state;
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: 'Troca de Unicórnios (1/2): escolha 1 Unicórnio do SEU Estábulo para trocar:',
            contextKey: 'swap_unicorn_own',
            optional: false,
            allowedCardIds: myU.map((c) => c.id).toList(),
            selectableCards: myU,
          ),
        );

      case 'steal_upgrade':
        final oppUpgrades = <UuCard>[];
        for (final p in state.players) {
          if (p.id == actor.id) continue;
          oppUpgrades.addAll(p.upgrades);
        }
        if (oppUpgrades.isEmpty) return state;
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: 'Narval Atraente: escolha 1 Upgrade de outro Estábulo para mover ao seu:',
            contextKey: 'steal_upgrade_card',
            optional: true,
            allowedCardIds: oppUpgrades.map((c) => c.id).toList(),
            selectableCards: oppUpgrades,
          ),
        );

      case 'search_deck':
        final filter = task.data['filter'] as String? ?? '';
        final reason = task.data['reason'] as String? ?? 'Procurar no deck';
        final matches = state.drawDeck.where((c) {
          if (filter == 'upgrade') return c.type == UuCardType.upgrade;
          if (filter == 'downgrade') return c.type == UuCardType.downgrade;
          if (filter == 'narval') return c.isNarwhal;
          return false;
        }).toList();
        if (matches.isEmpty) {
          final shuffled = [...state.drawDeck]..shuffle(_random);
          return state.copyWith(
            drawDeck: shuffled,
            log: _appendLog(state.log,
                '$reason: nenhuma carta correspondente encontrada no deck.'),
          );
        }
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseCardFromList,
            chooserPlayerId: actor.id,
            prompt: '$reason: escolha 1 carta do deck para adicionar à sua mão:',
            contextKey: 'deck_search_pick',
            optional: true,
            allowedCardIds: matches.map((c) => c.id).toList(),
            selectableCards: matches,
          ),
        );

      case 'pick_from_discard':
        final filter = task.data['filter'] as String? ?? '';
        final reason = task.data['reason'] as String? ?? 'Descarte';
        final matches = state.discardPile.where((c) {
          if (filter == 'magic') return c.type == UuCardType.magic;
          if (filter == 'unicorn') return c.isUnicorn;
          if (filter == 'instant') return c.type == UuCardType.instant;
          return false;
        }).toList();
        if (matches.isEmpty) return state;
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseCardFromList,
            chooserPlayerId: actor.id,
            prompt: '$reason: escolha 1 carta da pilha de Descarte para sua mão:',
            contextKey: 'discard_to_hand',
            optional: true,
            allowedCardIds: matches.map((c) => c.id).toList(),
            selectableCards: matches,
          ),
        );

      case 'bring_basic_from_hand_task':
        final basics = actor.hand
            .where((c) => c.type == UuCardType.basicUnicorn)
            .toList();
        if (basics.isEmpty) return state;
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseCardFromList,
            chooserPlayerId: actor.id,
            prompt: 'Unicórnio Arco-íris: escolha 1 Unicórnio Básico da mão para trazer ao Estábulo:',
            contextKey: 'bring_basic_from_hand',
            optional: true,
            allowedCardIds: basics.map((c) => c.id).toList(),
            selectableCards: basics,
          ),
        );

      case 'shark_destroy':
        final targets = _destroyableUnicorns(state);
        if (targets.isEmpty) return state;
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: 'Tubarão com Chifre: DESTRUA 1 Unicórnio (e sacrifique o Tubarão) ou pule:',
            contextKey: 'shark_destroy_choice',
            optional: true,
            allowedCardIds: targets.map((c) => c.id).toList(),
            selectableCards: targets,
            meta: {'sharkCardId': task.data['sharkCardId']},
          ),
        );

      case 'seductive_steal':
        final targets = _otherStableUnicorns(state, actor.id);
        if (targets.isEmpty) return state;
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: 'Unicórnio Sedutor: escolha 1 Unicórnio adversário para roubar:',
            contextKey: 'seductive_steal_choice',
            optional: true,
            allowedCardIds: targets.map((c) => c.id).toList(),
            selectableCards: targets,
            meta: {'sourceCardId': task.data['sourceCardId']},
          ),
        );

      case 'black_knight_prompt':
        final targetCardId = task.data['targetCardId'] as String? ?? '';
        final targetCardName = task.data['targetCardName'] as String? ?? 'Unicórnio';
        final knightCardId = task.data['knightCardId'] as String? ?? '';
        return state.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: fallbackPhase,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseBlackKnightSave,
            chooserPlayerId: actor.id,
            prompt:
                '$targetCardName seria destruído! Deseja SACRIFICAR o Unicórnio Cavaleiro Negro ao invés?',
            contextKey: 'black_knight_save',
            optional: true,
            allowedCardIds: [knightCardId],
            meta: {
              'targetCardId': targetCardId,
              'knightCardId': knightCardId,
            },
          ),
        );

      default:
        return state;
    }
  }

  // ==================== RESOLUÇÃO DAS ESCOLHAS ====================

  UuState _handleChoiceSkipped(UuState state, UuPendingChoice choice) {
    final resume = state.resumePhaseAfterChoice;
    var next = state.copyWith(clearPendingChoice: true);

    if (choice.kind == UuChoiceKind.chooseTurnStartTrigger) {
      return _processNextTurnStartTrigger(
        next.copyWith(pendingTurnStartCardIds: const []),
      );
    }
    if (choice.kind == UuChoiceKind.chooseBlackKnightSave) {
      return _resolveBlackKnightChoice(state, choice, sacrificeKnight: false);
    }
    if (choice.contextKey == 'deck_search_pick') {
      final shuffled = [...next.drawDeck]..shuffle(_random);
      next = next.copyWith(drawDeck: shuffled);
    }
    return _continuePipeline(next, resume);
  }

  UuState _resolveBlackKnightChoice(
    UuState state,
    UuPendingChoice choice, {
    required bool sacrificeKnight,
  }) {
    final resume = state.resumePhaseAfterChoice;
    final ownerId = choice.chooserPlayerId;
    final targetId = choice.meta['targetCardId'] as String? ?? '';
    final knightId = choice.meta['knightCardId'] as String? ?? '';
    var next = state.copyWith(clearPendingChoice: true);

    if (sacrificeKnight) {
      next = _removeStableCard(
        next,
        ownerId: ownerId,
        cardId: knightId,
        mode: 'sacrifice',
        skipBlackKnightCheck: true,
      );
      next = next.copyWith(
        log: _appendLog(next.log,
            'Unicórnio Cavaleiro Negro se sacrificou para salvar o Unicórnio!'),
      );
    } else {
      next = _removeStableCard(
        next,
        ownerId: ownerId,
        cardId: targetId,
        mode: 'destroy',
        skipBlackKnightCheck: true,
      );
    }
    return _continuePipeline(next, resume);
  }

  UuState _resolvePlayerChoice(
      UuState state, UuPendingChoice choice, String targetPlayerId) {
    final resume = state.resumePhaseAfterChoice;
    final actor = state.playerById(choice.chooserPlayerId)!;
    final target = state.playerById(targetPlayerId)!;
    var next = state.copyWith(clearPendingChoice: true);

    switch (choice.contextKey) {
      case 'unfair_bargain':
        final aHand = [...actor.hand];
        final tHand = [...target.hand];
        next = _replacePlayer(next, actor.copyWith(hand: tHand));
        next = _replacePlayer(next, target.copyWith(hand: aHand));
        next = next.copyWith(
          log: _appendLog(next.log,
              'Barganha Injusta: ${actor.name} e ${target.name} trocaram de mãos!'),
        );
        return _continuePipeline(next, resume);

      case 'americorn_steal_random':
        if (target.hand.isNotEmpty) {
          final idx = _random.nextInt(target.hand.length);
          final stolen = target.hand[idx];
          final newTHand = [...target.hand]..removeAt(idx);
          next = _replacePlayer(next, target.copyWith(hand: newTHand));
          next = _replacePlayer(
              next, actor.copyWith(hand: [...actor.hand, stolen]));
          next = next.copyWith(
            log: _appendLog(next.log,
                'Americórnio: ${actor.name} pegou 1 carta aleatória da mão de ${target.name}!'),
          );
        }
        return _continuePipeline(next, resume);

      case 'annoying_flying_discard':
        next = _enqueueTask(next, UuQueuedTask(
          type: 'force_discard',
          playerId: target.id,
          data: {'count': 1, 'reason': 'Unicórnio Voador Irritante'},
        ));
        return _continuePipeline(next, resume);

      case 'blatant_thievery_pick_player':
        if (target.hand.isEmpty) return _continuePipeline(next, resume);
        return next.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: resume,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseCardFromList,
            chooserPlayerId: actor.id,
            prompt:
                'Roubo em Flagrante: escolha 1 carta da mão de ${target.name} para roubar:',
            contextKey: 'blatant_thievery_pick_card',
            optional: false,
            allowedCardIds: target.hand.map((c) => c.id).toList(),
            selectableCards: target.hand,
            meta: {'victimId': target.id},
          ),
        );

      case 'unicorn_shrinkray':
        final existing = [...target.unicorns];
        final newNursery = [...next.nurseryDeck];
        final newDiscard = [...next.discardPile];
        final replacementBabies = <UuCard>[];

        for (final u in existing) {
          if (u.isBaby) {
            newNursery.add(u);
          } else {
            newDiscard.add(u);
          }
          next = _releaseTethersForSource(next, u.id);
        }
        for (int i = 0; i < existing.length && newNursery.isNotEmpty; i++) {
          replacementBabies.add(newNursery.removeAt(0));
        }
        final updatedTarget = next.playerById(target.id)!;
        next = _replacePlayer(
          next,
          updatedTarget.copyWith(unicorns: replacementBabies),
        ).copyWith(
          nurseryDeck: newNursery,
          discardPile: newDiscard,
          log: _appendLog(next.log,
              'Diminuidor de Unicórnios: todos os ${existing.length} Unicórnios de ${target.name} viraram Bebês!'),
        );
        return _continuePipeline(next, resume);

      case 'move_mod_pick_dest':
        final cardId = choice.meta['cardId'] as String? ?? '';
        final fromPlayerId = choice.meta['fromPlayerId'] as String? ?? '';
        final from = next.playerById(fromPlayerId);
        if (from == null) return _continuePipeline(next, resume);
        final card = _findCardInList([...from.upgrades, ...from.downgrades], cardId);
        if (card == null) return _continuePipeline(next, resume);

        next = _replacePlayer(
          next,
          from.copyWith(
            upgrades: from.upgrades.where((c) => c.id != cardId).toList(),
            downgrades: from.downgrades.where((c) => c.id != cardId).toList(),
          ),
        );
        final freshDest = next.playerById(targetPlayerId)!;
        next = _replacePlayer(
          next,
          card.type == UuCardType.upgrade
              ? freshDest.copyWith(upgrades: [...freshDest.upgrades, card])
              : freshDest.copyWith(downgrades: [...freshDest.downgrades, card]),
        ).copyWith(
          log: _appendLog(next.log,
              'Mudança de Alvo: ${card.name} movido de ${from.name} para ${freshDest.name}!'),
        );
        if (card.effectId == UuEffectId.pequenoCurral) {
          next = _enforceTinyStableTask(next, freshDest.id);
        }
        return _continuePipeline(next, resume);

      default:
        return _continuePipeline(next, resume);
    }
  }

  UuState _resolveStableCardChoice(
      UuState state, UuPendingChoice choice, String cardId) {
    final resume = state.resumePhaseAfterChoice;
    final actor = state.playerById(choice.chooserPlayerId)!;
    final owner = _ownerOfStableCard(state, cardId);
    var next = state.copyWith(clearPendingChoice: true);
    if (owner == null) return _continuePipeline(next, resume);

    switch (choice.contextKey) {
      case 'destroy_card':
        next = _removeStableCard(next,
            ownerId: owner.id, cardId: cardId, mode: 'destroy');
        return _continuePipeline(next, resume);

      case 'sacrifice_card':
        next = _removeStableCard(next,
            ownerId: owner.id, cardId: cardId, mode: 'sacrifice');
        return _continuePipeline(next, resume);

      case 'sac_or_destroy_mod':
        next = _removeStableCard(
          next,
          ownerId: owner.id,
          cardId: cardId,
          mode: owner.id == actor.id ? 'sacrifice' : 'destroy',
        );
        return _continuePipeline(next, resume);

      case 'glitter_bomb_sacrifice':
        next = _removeStableCard(next,
            ownerId: actor.id, cardId: cardId, mode: 'sacrifice');
        next = _enqueueTask(next, UuQueuedTask(
          type: 'destroy_any',
          playerId: actor.id,
          data: {'optional': false, 'reason': 'Bomba de Glitter'},
        ));
        return _continuePipeline(next, resume);

      case 'sadistic_ritual_sacrifice':
        next = _removeStableCard(next,
            ownerId: actor.id, cardId: cardId, mode: 'sacrifice');
        next = _drawN(next, actor.id, 1, reason: 'Ritual Sadista');
        return _continuePipeline(next, resume);

      case 'rhinocorn_destroy':
        next = _removeStableCard(next,
            ownerId: owner.id, cardId: cardId, mode: 'destroy');
        next = next.copyWith(
          skipToEndAfterBegin: true,
          log: _appendLog(next.log,
              'Rinocórnio encerrou o turno de ${actor.name} imediatamente!'),
        );
        return _continuePipeline(next, resume);

      case 'shark_destroy_choice':
        next = _removeStableCard(next,
            ownerId: owner.id, cardId: cardId, mode: 'destroy');
        final sharkId = choice.meta['sharkCardId'] as String? ?? '';
        if (sharkId.isNotEmpty) {
          next = _removeStableCard(next,
              ownerId: actor.id, cardId: sharkId, mode: 'sacrifice');
        }
        return _continuePipeline(next, resume);

      case 'lasso_steal':
      case 'seductive_steal_choice':
        final u = _findCardInList(owner.unicorns, cardId);
        if (u != null && owner.id != actor.id) {
          next = _replacePlayer(
            next,
            owner.copyWith(
                unicorns: owner.unicorns.where((c) => c.id != cardId).toList()),
          );
          next = _enterUnicornIntoStable(next, actor.id, u,
              triggerEnterEffect: false);
          next = next.copyWith(
            tetheredUnicorns: [
              ...next.tetheredUnicorns,
              UuTetheredUnicorn(
                unicornCardId: u.id,
                originalOwnerId: owner.id,
                sourceCardId: choice.meta['sourceCardId'] as String? ?? '',
                returnAtEndOfTurn: choice.contextKey == 'lasso_steal',
              ),
            ],
            log: _appendLog(next.log,
                '${actor.name} puxou ${u.name} do Estábulo de ${owner.name}!'),
          );
        }
        return _continuePipeline(next, resume);

      case 'steal_upgrade_card':
        final upg = _findCardInList(owner.upgrades, cardId);
        if (upg != null && owner.id != actor.id) {
          next = _replacePlayer(
            next,
            owner.copyWith(
                upgrades: owner.upgrades.where((c) => c.id != cardId).toList()),
          );
          final freshActor = next.playerById(actor.id)!;
          next = _replacePlayer(
            next,
            freshActor.copyWith(upgrades: [...freshActor.upgrades, upg]),
          ).copyWith(
            log: _appendLog(next.log,
                'Narval Atraente: ${actor.name} moveu ${upg.name} de ${owner.name} para o seu Estábulo!'),
          );
        }
        return _continuePipeline(next, resume);

      case 'return_card_only':
        next = _removeStableCard(next,
            ownerId: owner.id, cardId: cardId, mode: 'return');
        return _continuePipeline(next, resume);

      case 'back_kick_return':
        next = _removeStableCard(next,
            ownerId: owner.id, cardId: cardId, mode: 'return');
        next = _enqueueTask(next, UuQueuedTask(
          type: 'force_discard',
          playerId: owner.id,
          data: {'count': 1, 'reason': 'Coice'},
        ));
        return _continuePipeline(next, resume);

      case 'move_mod_pick_card':
        final dests = next.players
            .where((p) => p.id != owner.id)
            .map((p) => p.id)
            .toList();
        if (dests.isEmpty) return _continuePipeline(next, resume);
        return next.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: resume,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.choosePlayer,
            chooserPlayerId: actor.id,
            prompt: 'Mudança de Alvo: escolha para qual Estábulo mover esta carta:',
            contextKey: 'move_mod_pick_dest',
            optional: false,
            allowedPlayerIds: dests,
            meta: {'cardId': cardId, 'fromPlayerId': owner.id},
          ),
        );

      case 'swap_unicorn_own':
        final otherU = _otherStableUnicorns(next, actor.id);
        if (otherU.isEmpty) return _continuePipeline(next, resume);
        return next.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: resume,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseStableCard,
            chooserPlayerId: actor.id,
            prompt: 'Troca de Unicórnios (2/2): escolha o Unicórnio adversário para receber:',
            contextKey: 'swap_unicorn_other',
            optional: false,
            allowedCardIds: otherU.map((c) => c.id).toList(),
            selectableCards: otherU,
            meta: {'ownCardId': cardId},
          ),
        );

      case 'swap_unicorn_other':
        final ownCardId = choice.meta['ownCardId'] as String? ?? '';
        final myCard = _findCardInList(actor.unicorns, ownCardId);
        final theirCard = _findCardInList(owner.unicorns, cardId);
        if (myCard != null && theirCard != null && owner.id != actor.id) {
          next = _replacePlayer(
            next,
            actor.copyWith(
              unicorns: [
                ...actor.unicorns.where((c) => c.id != ownCardId),
                theirCard,
              ],
            ),
          );
          next = _replacePlayer(
            next,
            owner.copyWith(
              unicorns: [
                ...owner.unicorns.where((c) => c.id != cardId),
                myCard,
              ],
            ),
          );
          next = next.copyWith(
            log: _appendLog(next.log,
                'Troca de Unicórnios: ${actor.name} trocou ${myCard.name} por ${theirCard.name} de ${owner.name}!'),
          );
        }
        return _continuePipeline(next, resume);

      default:
        return _continuePipeline(next, resume);
    }
  }

  UuState _resolveDiscardChoice(
      UuState state, UuPendingChoice choice, List<String> cardIds) {
    final resume = state.resumePhaseAfterChoice;
    final actor = state.playerById(choice.chooserPlayerId)!;
    final discarded =
        actor.hand.where((c) => cardIds.contains(c.id)).toList();
    final remaining =
        actor.hand.where((c) => !cardIds.contains(c.id)).toList();

    var next = _replacePlayer(state, actor.copyWith(hand: remaining)).copyWith(
      clearPendingChoice: true,
      discardPile: [...state.discardPile, ...discarded],
      log: _appendLog(
        state.log,
        '${actor.name} descartou ${discarded.map((c) => c.name).join(", ")}.',
      ),
    );

    if (choice.contextKey == 'summoning_ritual_discard') {
      final discardUnicorns =
          next.discardPile.where((c) => c.isUnicorn).toList();
      if (discardUnicorns.isNotEmpty) {
        return next.copyWith(
          phase: UuPhase.waitingChoice,
          resumePhaseAfterChoice: resume,
          pendingChoice: UuPendingChoice(
            id: _nextChoiceId(),
            kind: UuChoiceKind.chooseCardFromList,
            chooserPlayerId: actor.id,
            prompt:
                'Ritual de Invocação: escolha 1 Unicórnio do Descarte para trazer direto ao Estábulo:',
            contextKey: 'summoning_ritual_bring',
            optional: false,
            allowedCardIds: discardUnicorns.map((c) => c.id).toList(),
            selectableCards: discardUnicorns,
          ),
        );
      }
    }

    return _continuePipeline(next, resume);
  }

  UuState _resolveListCardChoice(
      UuState state, UuPendingChoice choice, String cardId) {
    final resume = state.resumePhaseAfterChoice;
    final actor = state.playerById(choice.chooserPlayerId)!;
    var next = state.copyWith(clearPendingChoice: true);

    switch (choice.contextKey) {
      case 'bring_basic_from_hand':
        final card = _findCardInList(actor.hand, cardId);
        if (card != null) {
          next = _replacePlayer(
            next,
            actor.copyWith(
                hand: actor.hand.where((c) => c.id != cardId).toList()),
          );
          next = _enterUnicornIntoStable(next, actor.id, card,
              triggerEnterEffect: false);
        }
        return _continuePipeline(next, resume);

      case 'deck_search_pick':
        final card = _findCardInList(next.drawDeck, cardId);
        final remDeck = next.drawDeck.where((c) => c.id != cardId).toList()
          ..shuffle(_random);
        if (card != null) {
          next = _replacePlayer(next, actor.copyWith(hand: [...actor.hand, card]))
              .copyWith(
            drawDeck: remDeck,
            drawDeckCount: remDeck.length,
            log: _appendLog(next.log,
                '${actor.name} encontrou ${card.name} no deck e embaralhou o baralho!'),
          );
        }
        return _continuePipeline(next, resume);

      case 'discard_to_hand':
        final card = _findCardInList(next.discardPile, cardId);
        if (card != null) {
          next = _replacePlayer(next, actor.copyWith(hand: [...actor.hand, card]))
              .copyWith(
            discardPile:
                next.discardPile.where((c) => c.id != cardId).toList(),
            log: _appendLog(next.log,
                '${actor.name} recuperou ${card.name} da pilha de Descarte!'),
          );
        }
        return _continuePipeline(next, resume);

      case 'summoning_ritual_bring':
        final card = _findCardInList(next.discardPile, cardId);
        if (card != null) {
          next = next.copyWith(
            discardPile:
                next.discardPile.where((c) => c.id != cardId).toList(),
          );
          next = _enterUnicornIntoStable(next, actor.id, card,
              triggerEnterEffect: true);
        }
        return _continuePipeline(next, resume);

      case 'blatant_thievery_pick_card':
        final victimId = choice.meta['victimId'] as String? ?? '';
        final victim = next.playerById(victimId);
        final card = victim == null ? null : _findCardInList(victim.hand, cardId);
        if (victim != null && card != null) {
          next = _replacePlayer(
            next,
            victim.copyWith(
                hand: victim.hand.where((c) => c.id != cardId).toList()),
          );
          next = _replacePlayer(
              next, actor.copyWith(hand: [...actor.hand, card]));
          next = next.copyWith(
            log: _appendLog(next.log,
                'Roubo em Flagrante: ${actor.name} roubou 1 carta da mão de ${victim.name}!'),
          );
        }
        return _continuePipeline(next, resume);

      default:
        return _continuePipeline(next, resume);
    }
  }

  // ==================== FASE 4: FIM DO TURNO ====================

  UuState _enterEndOfTurn(UuState state) {
    final winCheck = _checkVictory(state);
    if (winCheck != null) return winCheck;

    var next = state.copyWith(phase: UuPhase.endOfTurn);
    final active = next.activePlayer!;

    // 1) Devolve unicórnios emprestados por Laço de Unicórnio
    final lassoTethers =
        next.tetheredUnicorns.where((t) => t.returnAtEndOfTurn).toList();
    if (lassoTethers.isNotEmpty) {
      next = next.copyWith(
        tetheredUnicorns:
            next.tetheredUnicorns.where((t) => !t.returnAtEndOfTurn).toList(),
      );
      for (final t in lassoTethers) {
        final curOwner = _ownerOfStableCard(next, t.unicornCardId);
        final origOwner = next.playerById(t.originalOwnerId);
        if (curOwner != null && origOwner != null && curOwner.id != origOwner.id) {
          final u = _findCardInList(curOwner.unicorns, t.unicornCardId);
          if (u != null) {
            next = _replacePlayer(
              next,
              curOwner.copyWith(
                unicorns:
                    curOwner.unicorns.where((c) => c.id != u.id).toList(),
              ),
            );
            next = _enterUnicornIntoStable(next, origOwner.id, u,
                triggerEnterEffect: false);
            next = next.copyWith(
              log: _appendLog(next.log,
                  'Fim do turno: ${u.name} retornou para o Estábulo de ${origOwner.name} (Laço de Unicórnio).'),
            );
          }
        }
      }
    }

    // 2) UniCão: ao fim do seu turno, move para o estábulo do jogador à esquerda!
    final freshActive = next.playerById(active.id)!;
    if (freshActive.hasUnicornEffect(UuEffectId.unicao) &&
        next.players.length >= 2) {
      final unicao = freshActive.unicorns
          .firstWhere((u) => u.effectId == UuEffectId.unicao);
      final leftIdx = (next.activePlayerIndex + 1) % next.players.length;
      final leftPlayer = next.players[leftIdx];
      next = _replacePlayer(
        next,
        freshActive.copyWith(
            unicorns:
                freshActive.unicorns.where((c) => c.id != unicao.id).toList()),
      );
      next = _enterUnicornIntoStable(next, leftPlayer.id, unicao,
          triggerEnterEffect: false);
      next = next.copyWith(
        log: _appendLog(next.log,
            'UniCão pulou para o Estábulo de ${leftPlayer.name} no fim do turno!'),
      );
    }

    // 3) Limite de mão (7 cartas)
    final afterMoves = next.playerById(active.id)!;
    if (afterMoves.hand.length > maxHandLimit) {
      final excess = afterMoves.hand.length - maxHandLimit;
      next = _enqueueTask(next, UuQueuedTask(
        type: 'force_discard',
        playerId: afterMoves.id,
        data: {
          'count': excess,
          'reason': 'Limite de Mão (máx. $maxHandLimit cartas)',
        },
      ));
    }

    return _continuePipeline(next, UuPhase.endOfTurn);
  }

  UuState _finalizeEndOfTurn(UuState state) {
    final winCheck = _checkVictory(state);
    if (winCheck != null) return winCheck;

    // Ainda acima do limite de mão?
    final active = state.activePlayer!;
    if (active.hand.length > maxHandLimit) {
      return _enterEndOfTurn(state);
    }

    // Turno extra (Trevo da Sorte)?
    if (state.extraTurnsRemaining > 0) {
      final next = state.copyWith(
        extraTurnsRemaining: state.extraTurnsRemaining - 1,
        turnNumber: state.turnNumber + 1,
        log: _appendLog(
            state.log, '${active.name} inicia seu turno extra (Trevo da Sorte)!'),
      );
      return _beginTurn(next);
    }

    final nextIdx = (state.activePlayerIndex + 1) % state.players.length;
    final nextPlayer = state.players[nextIdx];
    final next = state.copyWith(
      activePlayerIndex: nextIdx,
      turnNumber: state.turnNumber + 1,
      log: _appendLog(state.log, '--- Turno de ${nextPlayer.name} ---'),
    );
    return _beginTurn(next);
  }

  // ==================== VITÓRIA & AUXILIARES ====================

  UuState? _checkVictory(UuState state) {
    if (state.phase == UuPhase.gameOver) return state;
    final winners = state.players
        .where((p) => p.unicornScore >= state.targetUnicornsToWin)
        .toList();
    if (winners.isEmpty) return null;

    final names = winners.map((p) => p.name).join(' & ');
    return state.copyWith(
      phase: UuPhase.gameOver,
      clearNeighStack: true,
      clearPendingChoice: true,
      queuedTasks: const [],
      winnerIds: winners.map((p) => p.id).toList(),
      winReason:
          '$names completou ${state.targetUnicornsToWin} Unicórnios no Estábulo!',
      statusBanner: 'VITÓRIA DE $names!',
      log: _appendLog(
        state.log,
        'VITÓRIA! $names atingiu ${state.targetUnicornsToWin} Unicórnios no Estábulo!',
      ),
    );
  }

  UuState _finishByEmptyDeck(UuState state) {
    int bestUnicorns = -1;
    for (final p in state.players) {
      if (p.unicornScore > bestUnicorns) bestUnicorns = p.unicornScore;
    }
    var tied =
        state.players.where((p) => p.unicornScore == bestUnicorns).toList();
    if (tied.length > 1) {
      int bestLetters = -1;
      for (final p in tied) {
        if (p.tiebreakerLetterCount > bestLetters) {
          bestLetters = p.tiebreakerLetterCount;
        }
      }
      tied = tied
          .where((p) => p.tiebreakerLetterCount == bestLetters)
          .toList();
    }
    final names = tied.map((p) => p.name).join(' & ');
    return state.copyWith(
      phase: UuPhase.gameOver,
      clearNeighStack: true,
      clearPendingChoice: true,
      queuedTasks: const [],
      winnerIds: tied.map((p) => p.id).toList(),
      winReason:
          'Baralho Principal esgotado! $names venceu com $bestUnicorns Unicórnio(s).',
      statusBanner: 'FIM DE JOGO • VITÓRIA DE $names!',
      log: _appendLog(
        state.log,
        'Baralho Principal esgotado! $names venceu com $bestUnicorns Unicórnio(s)!',
      ),
    );
  }

  UuState _drawN(UuState state, String playerId, int count,
      {required String reason}) {
    var next = state;
    final drawnCards = <UuCard>[];
    for (int i = 0; i < count; i++) {
      if (next.drawDeck.isEmpty) {
        return _finishByEmptyDeck(next);
      }
      drawnCards.add(next.drawDeck.first);
      final rem = next.drawDeck.sublist(1);
      final p = next.playerById(playerId)!;
      next = _replacePlayer(next, p.copyWith(hand: [...p.hand, drawnCards.last]))
          .copyWith(
        drawDeck: rem,
        drawDeckCount: rem.length,
        lastDrawSeq: next.lastDrawSeq + 1,
        lastDrawPlayerId: playerId,
      );
    }
    final name = next.playerById(playerId)?.name ?? '';
    return next.copyWith(
      log: _appendLog(
          next.log, '$reason: $name comprou ${drawnCards.length} carta(s).'),
    );
  }

  UuState _enforceTinyStableTask(UuState state, String playerId) {
    final p = state.playerById(playerId);
    if (p == null || !p.hasTinyStable || p.hasPandamonium) return state;
    final excess = p.unicorns.length - 5;
    if (excess <= 0) return state;
    var next = state;
    for (int i = 0; i < excess; i++) {
      next = _enqueueTask(next, UuQueuedTask(
        type: 'sacrifice_unicorn',
        playerId: playerId,
        data: {'reason': 'Pequeno Curral (máx. 5 Unicórnios)'},
      ));
    }
    return next;
  }

  List<UuCard> _sacrificeableCards(UuPlayer p) =>
      p.allStableCards.where((c) => c.effectId != UuEffectId.unicao).toList();

  List<UuCard> _sacrificeableUnicorns(UuPlayer p) => p.hasPandamonium
      ? const []
      : p.unicorns.where((c) => c.effectId != UuEffectId.unicao).toList();

  List<UuCard> _destroyableUnicorns(UuState state) {
    final out = <UuCard>[];
    for (final p in state.players) {
      if (p.hasPandamonium || p.hasRainbowAura) continue;
      for (final u in p.unicorns) {
        if (u.effectId == UuEffectId.unicao) continue;
        out.add(u);
      }
    }
    return out;
  }

  List<UuCard> _destroyableAnyCards(UuState state) {
    final out = <UuCard>[];
    for (final p in state.players) {
      if (!p.hasRainbowAura) {
        for (final u in p.unicorns) {
          if (u.effectId != UuEffectId.unicao) out.add(u);
        }
      }
      out.addAll(p.upgrades);
      out.addAll(p.downgrades);
    }
    return out;
  }

  List<UuCard> _otherStableUnicorns(UuState state, String excludePlayerId) {
    final out = <UuCard>[];
    for (final p in state.players) {
      if (p.id == excludePlayerId || p.hasPandamonium) continue;
      out.addAll(p.unicorns);
    }
    return out;
  }

  UuPlayer? _ownerOfStableCard(UuState state, String cardId) {
    for (final p in state.players) {
      if (p.allStableCards.any((c) => c.id == cardId)) return p;
    }
    return null;
  }

  UuCard? _findCardInList(List<UuCard> list, String id) {
    for (final c in list) {
      if (c.id == id) return c;
    }
    return null;
  }

  UuState _replacePlayer(UuState state, UuPlayer updated) => state.copyWith(
        players: state.players
            .map((p) => p.id == updated.id ? updated : p)
            .toList(),
      );

  List<String> _appendLog(List<String> current, String msg) {
    final next = [...current, msg];
    if (next.length > 60) return next.sublist(next.length - 60);
    return next;
  }
}
