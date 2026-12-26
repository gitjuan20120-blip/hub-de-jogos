import 'dart:math';

import '../data/uno_catalog.dart';
import '../models/uno_models.dart';

class UnoEngineResult {
  final UnoState state;
  final String? error;

  const UnoEngineResult(this.state, {this.error});
  bool get isOk => error == null;
}

class UnoEngine {
  static const int minPlayers = 2;
  static const int maxPlayers = 10;
  static const int initialHandSize = 7;

  final Random _rng;

  UnoEngine({Random? random}) : _rng = random ?? Random();

  UnoState createLobby({
    required String roomCode,
    required String roomName,
    required String hostIp,
    required int hostPort,
    required NetworkConnectionType connectionType,
    required int targetPlayerCount,
    required bool allowStacking,
    required String hostId,
    required String hostName,
  }) {
    final clamped = targetPlayerCount.clamp(minPlayers, maxPlayers);
    return UnoState(
      roomCode: roomCode,
      roomName: roomName.trim().isEmpty ? 'UNO #$roomCode' : roomName.trim(),
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: clamped,
      allowStacking: allowStacking,
      phase: UnoPhase.lobby,
      players: [
        UnoPlayer(
          id: hostId,
          name: hostName.trim().isEmpty ? 'Anfitrião' : hostName.trim(),
          isHost: true,
        ),
      ],
      logs: [
        _log('Sala de UNO criada via ${connectionType.label} ($hostIp:$hostPort).'),
      ],
    );
  }

  UnoEngineResult addPlayer(
    UnoState state, {
    required String playerId,
    required String name,
    bool isBot = false,
  }) {
    if (state.phase != UnoPhase.lobby) {
      return UnoEngineResult(state, error: 'A partida já foi iniciada.');
    }
    if (state.players.any((p) => p.id == playerId)) {
      return UnoEngineResult(state);
    }
    if (state.players.length >= state.targetPlayerCount) {
      return UnoEngineResult(state,
          error: 'Sala cheia (${state.targetPlayerCount} jogadores).');
    }
    final clean = name.trim().isEmpty
        ? 'Jogador ${state.players.length + 1}'
        : name.trim();
    return UnoEngineResult(state.copyWith(
      players: [
        ...state.players,
        UnoPlayer(id: playerId, name: clean, isBot: isBot),
      ],
      logs: _appendLog(state.logs, '$clean entrou na mesa de UNO.'),
    ));
  }

  UnoEngineResult removePlayer(UnoState state, String playerId) {
    if (state.phase != UnoPhase.lobby) {
      return UnoEngineResult(state.copyWith(
        players: state.players
            .map((p) => p.id == playerId ? p.copyWith(isConnected: false) : p)
            .toList(),
      ));
    }
    final removed = state.playerById(playerId);
    if (removed == null || removed.isHost) return UnoEngineResult(state);
    return UnoEngineResult(state.copyWith(
      players: state.players.where((p) => p.id != playerId).toList(),
      logs: _appendLog(state.logs, '${removed.name} saiu da sala.'),
    ));
  }

  UnoEngineResult updateSettings(
    UnoState state, {
    int? targetPlayerCount,
    bool? allowStacking,
  }) {
    if (state.phase != UnoPhase.lobby) {
      return UnoEngineResult(state,
          error: 'Não é possível mudar configurações após iniciar.');
    }
    final count = targetPlayerCount ?? state.targetPlayerCount;
    if (count < minPlayers || count > maxPlayers) {
      return UnoEngineResult(state,
          error: 'Quantidade deve estar entre $minPlayers e $maxPlayers.');
    }
    if (count < state.players.length) {
      return UnoEngineResult(state,
          error: 'Já existem ${state.players.length} jogadores na sala.');
    }
    return UnoEngineResult(state.copyWith(
      targetPlayerCount: count,
      allowStacking: allowStacking ?? state.allowStacking,
    ));
  }

  UnoEngineResult toggleMute(UnoState state, String playerId, bool isMuted) {
    return UnoEngineResult(state.copyWith(
      players: state.players
          .map((p) => p.id == playerId ? p.copyWith(isMuted: isMuted) : p)
          .toList(),
    ));
  }

  /// Inicia uma partida oficial de UNO (108 cartas, 7 cartas para cada jogador).
  /// Começa pelo vencedor da última partida (se estiver na sala) ou por sorteio aleatório!
  UnoEngineResult startGame(UnoState state, {int? forceStartIndex}) {
    final count = state.players.length;
    if (count < minPlayers || count > maxPlayers) {
      return UnoEngineResult(
        state,
        error:
            'São necessários entre $minPlayers e $maxPlayers jogadores (atual: $count).',
      );
    }

    final deck = UnoCatalog.buildOfficial108Deck()..shuffle(_rng);
    final dealtPlayers = <UnoPlayer>[];
    for (final p in state.players) {
      final hand = deck.sublist(0, initialHandSize);
      deck.removeRange(0, initialHandSize);
      dealtPlayers.add(p.copyWith(
        hand: hand,
        handCount: hand.length,
        calledUno: false,
      ));
    }

    // Escolhe a 1ª carta da pilha de descarte sendo uma carta numérica colorida (início limpo oficial)
    int firstCardIdx = deck.indexWhere((c) => !c.value.isWild && c.value.isNumber);
    if (firstCardIdx < 0) firstCardIdx = 0;
    final firstDiscard = deck.removeAt(firstCardIdx);

    int startIdx;
    String startReason;
    if (forceStartIndex != null &&
        forceStartIndex >= 0 &&
        forceStartIndex < count) {
      startIdx = forceStartIndex;
      startReason = 'início definido';
    } else if (state.lastWinnerId != null) {
      final winIdx = dealtPlayers.indexWhere((p) => p.id == state.lastWinnerId);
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
    final msg =
        'UNO iniciado! Carta inicial: ${firstDiscard.displayName}. ${starter.name} começa ($startReason).';

    return UnoEngineResult(state.copyWith(
      phase: UnoPhase.playing,
      players: dealtPlayers,
      currentTurnIndex: startIdx,
      direction: 1,
      activeColor: firstDiscard.color,
      topDiscardCard: firstDiscard,
      discardPile: [firstDiscard],
      drawPile: deck,
      drawPileCount: deck.length,
      pendingDrawCount: 0,
      clearPendingDrawnCard: true,
      clearVulnerableUno: true,
      clearWinnerId: true,
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    ));
  }

  /// Verifica se uma carta pode ser jogada no estado atual.
  bool canPlayCard(UnoState state, UnoCard card) {
    final top = state.discardPile.isNotEmpty
        ? state.discardPile.last
        : state.topDiscardCard;
    if (top == null) return true;

    // Se houver compra acumulada (modo empilhar +2/+4 ativo)
    if (state.pendingDrawCount > 0) {
      if (!state.allowStacking) return false;
      if (top.value == UnoValue.mais2) {
        return card.value == UnoValue.mais2 ||
            card.value == UnoValue.coringaMais4;
      }
      if (top.value == UnoValue.coringaMais4) {
        return card.value == UnoValue.coringaMais4;
      }
      return false;
    }

    if (card.value.isWild) return true;
    if (card.color == state.activeColor) return true;
    if (card.value == top.value) return true;
    return false;
  }

  /// Joga uma carta da mão do jogador da vez.
  UnoEngineResult playCard(
    UnoState state, {
    required String playerId,
    required String cardId,
    UnoColor? chosenWildColor,
  }) {
    if (state.phase != UnoPhase.playing) {
      return UnoEngineResult(state, error: 'A partida não está em andamento.');
    }
    final actor = state.currentTurnPlayer;
    if (actor == null || actor.id != playerId) {
      return UnoEngineResult(state, error: 'Aguarde a sua vez de jogar!');
    }

    final cardIdx = actor.hand.indexWhere((c) => c.id == cardId);
    if (cardIdx < 0) {
      return UnoEngineResult(state, error: 'Carta não encontrada na sua mão.');
    }
    final card = actor.hand[cardIdx];

    if (!canPlayCard(state, card)) {
      return UnoEngineResult(
        state,
        error: state.pendingDrawCount > 0
            ? 'Empilhe outro +2/+4 ou compre as ${state.pendingDrawCount} cartas!'
            : 'Esta carta não combina com ${state.activeColor.displayName} nem com o topo da pilha.',
      );
    }

    UnoColor nextColor = card.color;
    if (card.value.isWild) {
      if (chosenWildColor == null ||
          !UnoColorX.playableColors.contains(chosenWildColor)) {
        return UnoEngineResult(state,
            error: 'Escolha a nova cor (Vermelho, Azul, Verde ou Amarelo).');
      }
      nextColor = chosenWildColor;
    }

    final remainingHand = [...actor.hand]..removeAt(cardIdx);
    final keptCalledUno = remainingHand.length == 1 ? actor.calledUno : false;
    final updatedActor = actor.copyWith(
      hand: remainingHand,
      handCount: remainingHand.length,
      calledUno: keptCalledUno,
    );

    var working = _replacePlayer(state, updatedActor).copyWith(
      discardPile: [...state.discardPile, card],
      topDiscardCard: card,
      activeColor: nextColor,
      clearPendingDrawnCard: true,
      // Qualquer nova jogada encerra a janela de punir o jogador anterior por esquecer UNO
      clearVulnerableUno: true,
    );

    // 1) VITÓRIA IMEDIATA (0 cartas restantes!)
    if (remainingHand.isEmpty) {
      final winMsg =
          'UNO! ${actor.name} jogou ${card.displayName} e VENCEU a partida!';
      return UnoEngineResult(working.copyWith(
        phase: UnoPhase.gameOver,
        winnerId: actor.id,
        lastWinnerId: actor.id,
        pendingDrawCount: 0,
        lastAnnouncement: winMsg,
        logs: _appendLog(working.logs, winMsg),
      ));
    }

    // Marca se o jogador ficou com 1 carta sem ter gritado "UNO!"
    String? newVulnerableId;
    if (remainingHand.length == 1 && !keptCalledUno) {
      newVulnerableId = actor.id;
    }

    int nextDirection = working.direction;
    int step = 1;
    int nextPendingDraw = working.pendingDrawCount;
    String effectMsg = '${actor.name} jogou ${card.displayName}';
    if (card.value.isWild) {
      effectMsg += ' → cor ${nextColor.displayName}';
    }

    // Aplica efeitos das cartas especiais!
    if (card.value == UnoValue.bloqueio) {
      final skipped = working.players[_nextIndex(working, 1, nextDirection)];
      step = 2;
      effectMsg += ' (pulou ${skipped.name}!)';
    } else if (card.value == UnoValue.reverter) {
      if (working.players.length == 2) {
        // Regra oficial do UNO para 2 jogadores: Reverter funciona como Bloqueio!
        step = 2;
        effectMsg += ' (2 jogadores: joga novamente!)';
      } else {
        nextDirection = -working.direction;
        step = 1;
        effectMsg += nextDirection == 1
            ? ' (sentido horário!)'
            : ' (sentido anti-horário!)';
      }
    } else if (card.value == UnoValue.mais2) {
      if (working.allowStacking) {
        nextPendingDraw += 2;
        step = 1;
        effectMsg += ' (+$nextPendingDraw acumulado!)';
      } else {
        // Regra base oficial: próximo jogador compra 2 cartas e perde a vez!
        final victimIdx = _nextIndex(working, 1, nextDirection);
        final drawRes = _giveCardsToPlayer(working, victimIdx, 2);
        working = drawRes;
        step = 2;
        effectMsg += ' (${working.players[victimIdx].name} comprou +2 e perdeu a vez!)';
      }
    } else if (card.value == UnoValue.coringaMais4) {
      if (working.allowStacking) {
        nextPendingDraw += 4;
        step = 1;
        effectMsg += ' (+$nextPendingDraw acumulado!)';
      } else {
        // Regra base oficial: próximo jogador compra 4 cartas e perde a vez!
        final victimIdx = _nextIndex(working, 1, nextDirection);
        final drawRes = _giveCardsToPlayer(working, victimIdx, 4);
        working = drawRes;
        step = 2;
        effectMsg += ' (${working.players[victimIdx].name} comprou +4 e perdeu a vez!)';
      }
    }

    final nextIdx = _nextIndex(working, step, nextDirection);
    final nextPlayer = working.players[nextIdx];
    final fullMsg = '$effectMsg • Vez de ${nextPlayer.name}.';

    return UnoEngineResult(working.copyWith(
      direction: nextDirection,
      currentTurnIndex: nextIdx,
      pendingDrawCount: nextPendingDraw,
      vulnerableUnoPlayerId: newVulnerableId,
      clearVulnerableUno: newVulnerableId == null,
      lastAnnouncement: fullMsg,
      logs: _appendLog(working.logs, effectMsg),
    ));
  }

  /// Compra carta do monte (1 carta normal, ou todas as cartas acumuladas se houver +2/+4).
  UnoEngineResult drawCard(UnoState state, String playerId) {
    if (state.phase != UnoPhase.playing) {
      return UnoEngineResult(state, error: 'A partida não está em andamento.');
    }
    final actor = state.currentTurnPlayer;
    if (actor == null || actor.id != playerId) {
      return UnoEngineResult(state, error: 'Aguarde a sua vez!');
    }
    if (state.pendingDrawnCardId != null) {
      return UnoEngineResult(
        state,
        error: 'Você já comprou uma carta neste turno. Jogue-a ou passe a vez.',
      );
    }

    // Caso 1: aceitando compra acumulada (+2/+4 no modo empilhamento)
    if (state.pendingDrawCount > 0) {
      final qty = state.pendingDrawCount;
      var updated = _giveCardsToPlayer(state, state.currentTurnIndex, qty);
      final nextIdx = _nextIndex(updated, 1, updated.direction);
      final msg =
          '${actor.name} comprou $qty cartas acumuladas! Vez de ${updated.players[nextIdx].name}.';
      return UnoEngineResult(updated.copyWith(
        currentTurnIndex: nextIdx,
        pendingDrawCount: 0,
        clearVulnerableUno: true,
        lastAnnouncement: msg,
        logs: _appendLog(updated.logs, '${actor.name} comprou $qty cartas.'),
      ));
    }

    // Caso 2: compra normal de 1 carta
    final prevCount = actor.hand.length;
    var updated = _giveCardsToPlayer(state, state.currentTurnIndex, 1);
    final updatedActor = updated.players[updated.currentTurnIndex];

    if (updatedActor.hand.length == prevCount) {
      // Baralho totalmente esgotado (raríssimo): passa a vez
      final nextIdx = _nextIndex(updated, 1, updated.direction);
      return UnoEngineResult(updated.copyWith(
        currentTurnIndex: nextIdx,
        clearVulnerableUno: true,
        lastAnnouncement:
            'Monte vazio! ${actor.name} passou a vez para ${updated.players[nextIdx].name}.',
      ));
    }

    final drawnCard = updatedActor.hand.last;
    // Verifica TODA a mão (cartas anteriores + carta recém-comprada):
    // só passa a vez automaticamente se não houver nenhuma carta jogável!
    final hasAnyPlayable =
        updatedActor.hand.any((c) => canPlayCard(updated, c));
    if (hasAnyPlayable) {
      final msg =
          '${actor.name} comprou 1 carta (jogue uma carta válida ou passe a vez).';
      return UnoEngineResult(updated.copyWith(
        pendingDrawnCardId: drawnCard.id,
        clearVulnerableUno: true,
        lastAnnouncement: msg,
        logs: _appendLog(updated.logs, '${actor.name} comprou 1 carta.'),
      ));
    }

    // Carta comprada não serve -> passa automaticamente para o próximo!
    final nextIdx = _nextIndex(updated, 1, updated.direction);
    final nextPlayer = updated.players[nextIdx];
    final msg =
        '${actor.name} comprou 1 carta e passou a vez para ${nextPlayer.name}.';
    return UnoEngineResult(updated.copyWith(
      currentTurnIndex: nextIdx,
      clearVulnerableUno: true,
      lastAnnouncement: msg,
      logs: _appendLog(updated.logs, '${actor.name} comprou 1 carta e passou.'),
    ));
  }

  /// Passa a vez após comprar 1 carta jogável (escolheu guardar a carta na mão).
  UnoEngineResult passAfterDraw(UnoState state, String playerId) {
    if (state.phase != UnoPhase.playing) {
      return UnoEngineResult(state, error: 'A partida não está em andamento.');
    }
    if (state.currentTurnPlayer?.id != playerId ||
        state.pendingDrawnCardId == null) {
      return UnoEngineResult(state, error: 'Não há compra pendente para passar.');
    }
    final actor = state.currentTurnPlayer!;
    final nextIdx = _nextIndex(state, 1, state.direction);
    final nextPlayer = state.players[nextIdx];
    final msg =
        '${actor.name} guardou a carta comprada. Vez de ${nextPlayer.name}.';
    return UnoEngineResult(state.copyWith(
      currentTurnIndex: nextIdx,
      clearPendingDrawnCard: true,
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, '${actor.name} passou a vez.'),
    ));
  }

  /// Grita "UNO!" quando tem 2 cartas (antes de jogar a penúltima) ou 1 carta!
  UnoEngineResult callUno(UnoState state, String playerId) {
    if (state.phase != UnoPhase.playing) return UnoEngineResult(state);
    final player = state.playerById(playerId);
    if (player == null) return UnoEngineResult(state);
    if (player.hand.length > 2) {
      return UnoEngineResult(state,
          error: 'Você só pode gritar UNO com 1 ou 2 cartas na mão!');
    }
    final updated = _replacePlayer(state, player.copyWith(calledUno: true));
    final clearedVuln = state.vulnerableUnoPlayerId == playerId;
    final msg = '${player.name} gritou UNO!!';
    return UnoEngineResult(updated.copyWith(
      clearVulnerableUno: clearedVuln,
      lastAnnouncement: msg,
      logs: _appendLog(updated.logs, msg),
    ));
  }

  /// Penaliza (+2 cartas) um jogador que ficou com 1 carta sem ter gritado "UNO!".
  UnoEngineResult catchMissedUno(UnoState state, String catcherId) {
    if (state.phase != UnoPhase.playing) return UnoEngineResult(state);
    final vulnId = state.vulnerableUnoPlayerId;
    if (vulnId == null || vulnId == catcherId) {
      return UnoEngineResult(state,
          error: 'Nenhum jogador vulnerável sem UNO no momento.');
    }
    final catcher = state.playerById(catcherId);
    final victimIdx = state.players.indexWhere((p) => p.id == vulnId);
    if (catcher == null || victimIdx < 0) return UnoEngineResult(state);

    final victim = state.players[victimIdx];
    final updated = _giveCardsToPlayer(state, victimIdx, 2);
    final msg =
        'PEGO SEM UNO! ${catcher.name} pegou ${victim.name} sem gritar UNO → ${victim.name} comprou +2 cartas!';
    return UnoEngineResult(updated.copyWith(
      clearVulnerableUno: true,
      lastAnnouncement: msg,
      logs: _appendLog(updated.logs, msg),
    ));
  }

  UnoState resetToLobby(UnoState state) {
    final resetPlayers = state.players
        .map((p) => p.copyWith(hand: const [], handCount: 0, calledUno: false))
        .toList();
    final winnerName = state.playerById(state.lastWinnerId)?.name;
    return UnoState(
      roomCode: state.roomCode,
      roomName: state.roomName,
      hostIp: state.hostIp,
      hostPort: state.hostPort,
      connectionType: state.connectionType,
      targetPlayerCount: state.targetPlayerCount,
      allowStacking: state.allowStacking,
      phase: UnoPhase.lobby,
      players: resetPlayers,
      lastWinnerId: state.lastWinnerId,
      logs: _appendLog(
        state.logs,
        winnerName != null
            ? 'Nova partida pronta! $winnerName (último vencedor) começará.'
            : 'Nova partida pronta!',
      ),
    );
  }

  // ==================== IA DE BOTS PARA TESTAR SOZINHO ====================

  UnoState? stepBotIfNeeded(UnoState state) {
    if (state.phase != UnoPhase.playing) return null;

    // Pequena chance de um bot pegar alguém que esqueceu de gritar UNO!
    if (state.vulnerableUnoPlayerId != null) {
      final catchers = state.players
          .where((p) => p.isBot && p.id != state.vulnerableUnoPlayerId)
          .toList();
      if (catchers.isNotEmpty && _rng.nextDouble() < 0.35) {
        return catchMissedUno(state, catchers.first.id).state;
      }
    }

    final actor = state.currentTurnPlayer;
    if (actor == null || !actor.isBot) return null;

    // Se comprou 1 carta neste turno e há alguma carta jogável na mão, joga imediatamente!
    if (state.pendingDrawnCardId != null) {
      final drawn = actor.hand.firstWhere(
        (c) => c.id == state.pendingDrawnCardId,
        orElse: () => actor.hand.last,
      );
      final playableAfterDraw =
          actor.hand.where((c) => canPlayCard(state, c)).toList();
      if (playableAfterDraw.isNotEmpty) {
        final pick = canPlayCard(state, drawn) ? drawn : playableAfterDraw.first;
        return playCard(
          state,
          playerId: actor.id,
          cardId: pick.id,
          chosenWildColor:
              pick.value.isWild ? _pickBestColorForBot(actor.hand) : null,
        ).state;
      }
      return passAfterDraw(state, actor.id).state;
    }

    // Se tiver 2 cartas e puder jogar, 80% de chance de gritar UNO antes (20% esquece para ser divertido!)
    var working = state;
    final playable = actor.hand.where((c) => canPlayCard(working, c)).toList();

    if (playable.isEmpty) {
      return drawCard(working, actor.id).state;
    }

    if (actor.hand.length == 2 && !actor.calledUno && _rng.nextDouble() < 0.8) {
      working = callUno(working, actor.id).state;
    }

    // Prioriza cartas coloridas antes de gastar Coringas
    final nonWilds = playable.where((c) => !c.value.isWild).toList();
    final chosen = nonWilds.isNotEmpty
        ? nonWilds[_rng.nextInt(nonWilds.length)]
        : playable[_rng.nextInt(playable.length)];

    final chosenColor = chosen.value.isWild
        ? _pickBestColorForBot(
            actor.hand.where((c) => c.id != chosen.id).toList(),
          )
        : null;

    return playCard(
      working,
      playerId: actor.id,
      cardId: chosen.id,
      chosenWildColor: chosenColor,
    ).state;
  }

  UnoColor _pickBestColorForBot(List<UnoCard> hand) {
    final counts = <UnoColor, int>{
      for (final c in UnoColorX.playableColors) c: 0,
    };
    for (final card in hand) {
      if (counts.containsKey(card.color)) {
        counts[card.color] = counts[card.color]! + 1;
      }
    }
    UnoColor best = UnoColorX.playableColors[_rng.nextInt(4)];
    int bestCount = -1;
    for (final e in counts.entries) {
      if (e.value > bestCount) {
        bestCount = e.value;
        best = e.key;
      }
    }
    return best;
  }

  // ==================== INTERNOS ====================

  UnoState _giveCardsToPlayer(UnoState state, int playerIdx, int count) {
    final draw = [...state.drawPile];
    final discard = [...state.discardPile];
    final player = state.players[playerIdx];
    final hand = [...player.hand];

    for (int i = 0; i < count; i++) {
      if (draw.isEmpty) {
        if (discard.length <= 1) break;
        final top = discard.removeLast();
        draw.addAll(discard);
        draw.shuffle(_rng);
        discard
          ..clear()
          ..add(top);
      }
      if (draw.isNotEmpty) {
        hand.add(draw.removeAt(0));
      }
    }

    final updatedPlayer = player.copyWith(
      hand: hand,
      handCount: hand.length,
      calledUno: hand.length == 1 ? player.calledUno : false,
    );
    return _replacePlayer(state, updatedPlayer).copyWith(
      drawPile: draw,
      drawPileCount: draw.length,
      discardPile: discard,
    );
  }

  int _nextIndex(UnoState state, int steps, int direction) {
    final n = state.players.length;
    return (state.currentTurnIndex + (steps * direction) % n + n * 4) % n;
  }

  UnoState _replacePlayer(UnoState state, UnoPlayer updated) {
    return state.copyWith(
      players: state.players
          .map((p) => p.id == updated.id ? updated : p)
          .toList(),
    );
  }

  UnoLogEntry _log(String text) => UnoLogEntry(
        id: 'ul_${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(99999)}',
        text: text,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      );

  List<UnoLogEntry> _appendLog(List<UnoLogEntry> logs, String text) {
    final next = [...logs, _log(text)];
    return next.length > 80 ? next.sublist(next.length - 80) : next;
  }
}
