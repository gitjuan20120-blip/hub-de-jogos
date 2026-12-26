import 'dart:math';

import '../data/scout_catalog.dart';
import '../models/scout_models.dart';

class ScoutEngineResult {
  final ScoutState state;
  final String? error;

  const ScoutEngineResult(this.state, {this.error});
  bool get isOk => error == null;
}

class ScoutEngine {
  static const int minPlayers = 2;
  static const int maxPlayers = 5;

  final Random _rng;

  ScoutEngine({Random? random}) : _rng = random ?? Random();

  ScoutState createLobby({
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
    return ScoutState(
      roomCode: roomCode,
      roomName: roomName.trim().isEmpty ? 'Mesa Scout' : roomName.trim(),
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: clamped,
      phase: ScoutPhase.lobby,
      round: 0,
      maxRounds: clamped,
      startingPlayerIndex: 0,
      currentPlayerIndex: 0,
      activeSet: const [],
      reserveDeck: const [],
      lastRoundBreakdowns: const [],
      players: [
        ScoutPlayer(
          id: hostId,
          name: hostName.trim().isEmpty ? 'Diretor' : hostName.trim(),
          isHost: true,
        ),
      ],
      lastAnnouncement:
          'Sala Scout criada! Aguardando $clamped jogadores no Wi-Fi.',
      logs: ['Sala Scout "$roomName" criada para $clamped jogadores.'],
      winnerIds: const [],
    );
  }

  ScoutEngineResult updateTargetPlayerCount(ScoutState state, int count) {
    if (state.phase != ScoutPhase.lobby) {
      return ScoutEngineResult(state, error: 'A partida já começou.');
    }
    final clamped = count.clamp(minPlayers, maxPlayers);
    if (clamped < state.players.length) {
      return ScoutEngineResult(
        state,
        error: 'Já existem ${state.players.length} jogadores na sala.',
      );
    }
    return ScoutEngineResult(
      state.copyWith(targetPlayerCount: clamped, maxRounds: clamped),
    );
  }

  ScoutEngineResult addPlayer(
    ScoutState state, {
    required String playerId,
    required String name,
    bool isBot = false,
  }) {
    if (state.phase != ScoutPhase.lobby) {
      return ScoutEngineResult(state, error: 'A partida já está em andamento.');
    }
    if (state.players.any((p) => p.id == playerId)) {
      return ScoutEngineResult(state);
    }
    if (state.players.length >= state.targetPlayerCount) {
      return ScoutEngineResult(
        state,
        error: 'Sala cheia (${state.targetPlayerCount} jogadores).',
      );
    }
    final cleanName = name.trim().isEmpty
        ? 'Artista ${state.players.length + 1}'
        : name.trim();
    final updated = [
      ...state.players,
      ScoutPlayer(id: playerId, name: cleanName, isBot: isBot),
    ];
    return ScoutEngineResult(
      state.copyWith(
        players: updated,
        logs: _appendLog(state.logs, '$cleanName entrou na trupe.'),
      ),
    );
  }

  ScoutEngineResult removePlayer(ScoutState state, String playerId) {
    if (state.phase != ScoutPhase.lobby) {
      return ScoutEngineResult(state, error: 'Não é possível remover agora.');
    }
    final target = state.playerById(playerId);
    if (target == null || target.isHost) {
      return ScoutEngineResult(state, error: 'Não é possível remover o host.');
    }
    return ScoutEngineResult(
      state.copyWith(
        players: state.players.where((p) => p.id != playerId).toList(),
        logs: _appendLog(state.logs, '${target.name} saiu da sala.'),
      ),
    );
  }

  ScoutEngineResult toggleMute(
      ScoutState state, String playerId, bool muted) {
    return ScoutEngineResult(
      state.copyWith(
        players: state.players
            .map((p) => p.id == playerId ? p.copyWith(isMuted: muted) : p)
            .toList(),
      ),
    );
  }

  ScoutEngineResult resetToLobby(ScoutState state) {
    final resetPlayers = state.players
        .map(
          (p) => p.copyWith(
            totalScore: 0,
            hand: const [],
            handCount: 0,
            capturedCount: 0,
            scoutTokens: 0,
            hasScoutAndShowToken: true,
            orientationConfirmed: false,
            hasFlippedInitialHand: false,
          ),
        )
        .toList();
    return ScoutEngineResult(
      state.copyWith(
        phase: ScoutPhase.lobby,
        round: 0,
        maxRounds: resetPlayers.length,
        startingPlayerIndex: 0,
        currentPlayerIndex: 0,
        activeSet: const [],
        clearActiveSetOwner: true,
        reserveDeck: const [],
        clearProtectedPlayer: true,
        clearRoundEndReason: true,
        lastRoundBreakdowns: const [],
        players: resetPlayers,
        winnerIds: const [],
        lastAnnouncement: 'Sala pronta para uma nova partida de Scout!',
        logs: _appendLog(state.logs, 'Sala reiniciada para o lobby.'),
      ),
    );
  }

  // ==================== VALIDAÇÃO DE CONJUNTOS (SHOW) ====================

  /// Avalia se uma lista de cartas (já na ordem da mão) forma uma combinação legal:
  /// - 1 carta: SINGLE
  /// - 2+ cartas iguais: SAME
  /// - 2+ cartas consecutivas em ordem crescente (+1) ou decrescente (-1): RUN
  static ScoutSetEvaluation evaluateCards(List<ScoutCard> cards) {
    if (cards.isEmpty) {
      return const ScoutSetEvaluation(
        isValid: false,
        error: 'Selecione ao menos 1 carta da sua mão.',
      );
    }
    final values = cards.map((c) => c.activeValue).toList();
    if (values.length == 1) {
      return ScoutSetEvaluation(
        isValid: true,
        type: ScoutSetType.single,
        values: values,
        minValue: values.first,
        maxValue: values.first,
      );
    }

    final allSame = values.every((v) => v == values.first);
    if (allSame) {
      return ScoutSetEvaluation(
        isValid: true,
        type: ScoutSetType.same,
        values: values,
        minValue: values.first,
        maxValue: values.first,
      );
    }

    bool ascending = true;
    bool descending = true;
    for (int i = 1; i < values.length; i++) {
      final diff = values[i] - values[i - 1];
      if (diff != 1) ascending = false;
      if (diff != -1) descending = false;
    }
    if (ascending || descending) {
      final minVal = values.reduce(min);
      final maxVal = values.reduce(max);
      return ScoutSetEvaluation(
        isValid: true,
        type: ScoutSetType.run,
        values: values,
        minValue: minVal,
        maxValue: maxVal,
      );
    }

    return const ScoutSetEvaluation(
      isValid: false,
      error:
          'Cartas precisam ser todas IGUAIS (ex: 4-4) ou SEQUÊNCIA consecutiva (ex: 5-6-7 ou 7-6-5).',
    );
  }

  /// Verifica se `candidate` vence o `activeSet` atual segundo a hierarquia oficial:
  /// 1) Quantidade maior sempre vence.
  /// 2) Mesma quantidade: Iguais (SAME) vencem Sequência (RUN).
  /// 3) Mesma quantidade e mesmo tipo: valor numérico maior vence (empate perde).
  static bool isStrongerThan(
    ScoutSetEvaluation candidate,
    List<ScoutCard> activeSet,
  ) {
    if (!candidate.isValid) return false;
    if (activeSet.isEmpty) return true;

    final tableEval = evaluateCards(activeSet);
    if (!tableEval.isValid) return true;

    if (candidate.length != tableEval.length) {
      return candidate.length > tableEval.length;
    }
    if (candidate.length == 1) {
      return candidate.maxValue > tableEval.maxValue;
    }
    if (candidate.type != tableEval.type) {
      return candidate.type == ScoutSetType.same &&
          tableEval.type == ScoutSetType.run;
    }
    return candidate.minValue > tableEval.minValue;
  }

  /// Valida índices selecionados na mão (adjacência + tipo + vencer a mesa).
  static ScoutSetEvaluation evaluateHandSelection(
    List<ScoutCard> hand,
    List<int> selectedIndices,
    List<ScoutCard> activeSet,
  ) {
    if (selectedIndices.isEmpty) {
      return const ScoutSetEvaluation(
        isValid: false,
        error: 'Selecione 1 ou mais cartas adjacentes da mão.',
      );
    }
    final sorted = selectedIndices.toSet().toList()..sort();
    if (sorted.length != selectedIndices.length ||
        sorted.first < 0 ||
        sorted.last >= hand.length) {
      return const ScoutSetEvaluation(
        isValid: false,
        error: 'Seleção de cartas inválida.',
      );
    }
    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i] != sorted[i - 1] + 1) {
        return const ScoutSetEvaluation(
          isValid: false,
          error: 'As cartas escolhidas devem estar lado a lado (adjacentes)!',
        );
      }
    }

    final cards = sorted.map((i) => hand[i]).toList();
    final eval = evaluateCards(cards);
    if (!eval.isValid) return eval;

    if (activeSet.isNotEmpty && !isStrongerThan(eval, activeSet)) {
      final tableEval = evaluateCards(activeSet);
      return ScoutSetEvaluation(
        isValid: false,
        type: eval.type,
        values: eval.values,
        minValue: eval.minValue,
        maxValue: eval.maxValue,
        error:
            '${eval.summaryPtBr} não vence a mesa (${tableEval.summaryPtBr}).',
      );
    }
    return eval;
  }

  /// Lista todas as combinações adjacentes legais da mão que vencem `activeSet`.
  static List<List<int>> findAllValidShows(
    List<ScoutCard> hand,
    List<ScoutCard> activeSet,
  ) {
    final results = <List<int>>[];
    for (int start = 0; start < hand.length; start++) {
      for (int end = start; end < hand.length; end++) {
        final slice = hand.sublist(start, end + 1);
        final eval = evaluateCards(slice);
        if (!eval.isValid) {
          // Otimização: se já quebrou sequência/igualdade ao crescer, não precisa estender este start
          if (end > start) break;
          continue;
        }
        if (isStrongerThan(eval, activeSet)) {
          results.add(List<int>.generate(end - start + 1, (k) => start + k));
        }
      }
    }
    return results;
  }

  /// Verifica se uma colocação de Scout deixa ao menos 1 Show válido (usado em Scout & Show).
  static bool canShowAfterScoutPlacement({
    required List<ScoutCard> hand,
    required List<ScoutCard> activeSet,
    required ScoutEndSide side,
    required bool flip,
    required int insertIndex,
  }) {
    if (activeSet.isEmpty) return false;
    final clampedIdx = insertIndex.clamp(0, hand.length);
    final takenIndex = side == ScoutEndSide.left ? 0 : activeSet.length - 1;
    final takenCard =
        flip ? activeSet[takenIndex].flipped() : activeSet[takenIndex];
    final remainingTable = List<ScoutCard>.from(activeSet)
      ..removeAt(takenIndex);
    final nextHand = List<ScoutCard>.from(hand)..insert(clampedIdx, takenCard);
    return findAllValidShows(nextHand, remainingTable).isNotEmpty;
  }

  /// Verifica se existe ALGUMA opção de Scout + posição/rotação que viabilize Scout & Show.
  static bool hasAnyLegalScoutAndShow(
    List<ScoutCard> hand,
    List<ScoutCard> activeSet,
  ) {
    if (activeSet.isEmpty) return false;
    final sides = activeSet.length == 1
        ? const [ScoutEndSide.left]
        : const [ScoutEndSide.left, ScoutEndSide.right];
    for (final side in sides) {
      for (final flip in const [false, true]) {
        for (int pos = 0; pos <= hand.length; pos++) {
          if (canShowAfterScoutPlacement(
            hand: hand,
            activeSet: activeSet,
            side: side,
            flip: flip,
            insertIndex: pos,
          )) {
            return true;
          }
        }
      }
    }
    return false;
  }

  // ==================== INÍCIO DE PARTIDA E RODADAS ====================

  ScoutEngineResult startGame(ScoutState state) {
    if (state.phase != ScoutPhase.lobby) {
      return ScoutEngineResult(state, error: 'A partida já foi iniciada.');
    }
    if (state.players.length < minPlayers ||
        state.players.length > maxPlayers) {
      return ScoutEngineResult(
        state,
        error: 'Scout exige entre $minPlayers e $maxPlayers jogadores.',
      );
    }

    final freshPlayers = state.players
        .map((p) => p.copyWith(totalScore: 0))
        .toList();
    final baseState = state.copyWith(
      players: freshPlayers,
      round: 0,
      maxRounds: freshPlayers.length,
      winnerIds: const [],
      lastRoundBreakdowns: const [],
    );

    return ScoutEngineResult(_dealRound(baseState, nextRound: 1));
  }

  ScoutEngineResult startNextRound(ScoutState state) {
    if (state.phase != ScoutPhase.roundEnd) {
      return ScoutEngineResult(state, error: 'Não está no fim de rodada.');
    }
    if (state.round >= state.maxRounds) {
      return ScoutEngineResult(_finalizeGameOver(state));
    }
    return ScoutEngineResult(_dealRound(state, nextRound: state.round + 1));
  }

  ScoutState _dealRound(ScoutState state, {required int nextRound}) {
    final n = state.players.length;
    final is2P = n == 2;

    List<ScoutCard> deck;
    List<ScoutCard> nextReserve = const [];

    if (is2P && nextRound == 2 && state.reserveDeck.length == 22) {
      // Regra oficial 2 jogadores (pág. 8): usa as 22 cartas reservadas da rodada 1!
      deck = List<ScoutCard>.from(state.reserveDeck);
    } else {
      deck = ScoutCatalog.buildDeckForPlayers(n)
          .map((c) => c.copyWith(isFlipped: _rng.nextBool()))
          .toList()
        ..shuffle(_rng);
      if (is2P) {
        nextReserve = deck.sublist(22);
        deck = deck.sublist(0, 22);
      }
    }

    final cardsPerPlayer = deck.length ~/ n;
    final dealtPlayers = <ScoutPlayer>[];
    int? holderOfOneTwo;

    for (int i = 0; i < n; i++) {
      final hand = deck.sublist(i * cardsPerPlayer, (i + 1) * cardsPerPlayer);
      if (hand.any((c) => c.isPair(1, 2))) {
        holderOfOneTwo = i;
      }
      dealtPlayers.add(
        state.players[i].copyWith(
          hand: hand,
          handCount: hand.length,
          capturedCount: 0,
          scoutTokens: is2P ? 3 : 0,
          hasScoutAndShowToken: !is2P,
          orientationConfirmed: false,
          hasFlippedInitialHand: false,
        ),
      );
    }

    final startIdx = nextRound == 1
        ? (holderOfOneTwo ?? _rng.nextInt(n))
        : (state.startingPlayerIndex + 1) % n;

    final startName = dealtPlayers[startIdx].name;
    final modeHint = is2P
        ? 'Modo 2 Jogadores: cada um começa com 3 Fichas de Scout (sem Scout & Show).'
        : 'Olhe sua mão: você pode girar a MÃO INTEIRA 180° agora antes de travar!';

    return state.copyWith(
      phase: ScoutPhase.chooseInitialOrientation,
      round: nextRound,
      maxRounds: n,
      startingPlayerIndex: startIdx,
      currentPlayerIndex: startIdx,
      activeSet: const [],
      clearActiveSetOwner: true,
      reserveDeck: nextReserve,
      clearProtectedPlayer: true,
      clearRoundEndReason: true,
      lastRoundBreakdowns: const [],
      players: dealtPlayers,
      lastAnnouncement:
          'Rodada $nextRound/$n! Primeiro jogador: $startName. $modeHint',
      logs: _appendLog(
        state.logs,
        'Rodada $nextRound/$n iniciada ($cardsPerPlayer cartas cada). 1º jogador: $startName.',
      ),
    );
  }

  // ==================== FASE 1: ORIENTAÇÃO INICIAL ====================

  /// Alterna a pré-visualização da mão inteira girada 180° (inverte ordem + gira cada carta).
  ScoutEngineResult toggleInitialHandOrientation(
    ScoutState state,
    String playerId,
  ) {
    if (state.phase != ScoutPhase.chooseInitialOrientation) {
      return ScoutEngineResult(
        state,
        error: 'A orientação inicial já está travada para esta rodada.',
      );
    }
    final idx = state.players.indexWhere((p) => p.id == playerId);
    if (idx < 0) {
      return ScoutEngineResult(state, error: 'Jogador não encontrado.');
    }
    final player = state.players[idx];
    if (player.orientationConfirmed) {
      return ScoutEngineResult(
        state,
        error: 'Você já confirmou a orientação da sua mão.',
      );
    }

    // Girar o leque físico em 180° inverte a ordem esquerda<->direita e vira todas as cartas!
    final rotatedHand = player.hand.reversed.map((c) => c.flipped()).toList();
    final updatedPlayers = List<ScoutPlayer>.from(state.players);
    updatedPlayers[idx] = player.copyWith(
      hand: rotatedHand,
      hasFlippedInitialHand: !player.hasFlippedInitialHand,
    );

    return ScoutEngineResult(state.copyWith(players: updatedPlayers));
  }

  ScoutEngineResult confirmInitialOrientation(
    ScoutState state,
    String playerId,
  ) {
    if (state.phase != ScoutPhase.chooseInitialOrientation) {
      return ScoutEngineResult(state, error: 'Não está na fase de orientação.');
    }
    final idx = state.players.indexWhere((p) => p.id == playerId);
    if (idx < 0) {
      return ScoutEngineResult(state, error: 'Jogador não encontrado.');
    }
    final player = state.players[idx];
    if (player.orientationConfirmed) {
      return ScoutEngineResult(state);
    }

    final updatedPlayers = List<ScoutPlayer>.from(state.players);
    updatedPlayers[idx] = player.copyWith(orientationConfirmed: true);

    final allReady = updatedPlayers.every((p) => p.orientationConfirmed);
    if (!allReady) {
      final waiting =
          updatedPlayers.where((p) => !p.orientationConfirmed).length;
      return ScoutEngineResult(
        state.copyWith(
          players: updatedPlayers,
          lastAnnouncement:
              '${player.name} travou sua mão. Aguardando $waiting jogador(es)...',
        ),
      );
    }

    final starter = updatedPlayers[state.startingPlayerIndex];
    return ScoutEngineResult(
      state.copyWith(
        phase: ScoutPhase.playerTurn,
        currentPlayerIndex: state.startingPlayerIndex,
        players: updatedPlayers,
        lastAnnouncement:
            'Mãos travadas! Vez de ${starter.name} abrir a rodada com um Show!',
        logs: _appendLog(
          state.logs,
          'Todas as mãos travadas. ${starter.name} começa a Rodada ${state.round}.',
        ),
      ),
    );
  }

  // ==================== FASE 2: SHOW / SCOUT / SCOUT & SHOW ====================

  ScoutEngineResult performShow(
    ScoutState state,
    String playerId,
    List<int> handIndices,
  ) {
    if (state.phase != ScoutPhase.playerTurn &&
        state.phase != ScoutPhase.scoutAndShowPendingShow) {
      return ScoutEngineResult(state, error: 'Não é hora de fazer Show.');
    }
    final current = state.currentPlayer;
    if (current == null || current.id != playerId) {
      return ScoutEngineResult(state, error: 'Não é a sua vez de jogar.');
    }

    final eval =
        evaluateHandSelection(current.hand, handIndices, state.activeSet);
    if (!eval.isValid) {
      return ScoutEngineResult(state, error: eval.error);
    }

    final sorted = handIndices.toSet().toList()..sort();
    final playedCards = sorted.map((i) => current.hand[i]).toList();
    final remainingHand = <ScoutCard>[];
    for (int i = 0; i < current.hand.length; i++) {
      if (!sorted.contains(i)) {
        remainingHand.add(current.hand[i]);
      }
    }

    final capturedFromTable = state.activeSet.length;
    final updatedPlayers = List<ScoutPlayer>.from(state.players);
    updatedPlayers[state.currentPlayerIndex] = current.copyWith(
      hand: remainingHand,
      capturedCount: current.capturedCount + capturedFromTable,
    );

    final captureTxt = capturedFromTable > 0
        ? ' e capturou +$capturedFromTable carta(s)!'
        : ' na mesa!';
    final logLine =
        '${current.name} fez SHOW: ${eval.summaryPtBr}$captureTxt';

    var nextState = state.copyWith(
      phase: ScoutPhase.playerTurn,
      activeSet: playedCards,
      activeSetOwnerId: current.id,
      players: updatedPlayers,
      lastAnnouncement: logLine,
      logs: _appendLog(state.logs, logLine),
    );

    // Condição (i): jogador ficou sem cartas na mão após o Show -> fim imediato da rodada!
    if (remainingHand.isEmpty) {
      return ScoutEngineResult(
        _finishRound(
          nextState,
          protectedPlayerId: null,
          reason: '${current.name} esvaziou a mão com um Show! (Condição i)',
        ),
      );
    }

    // Avança para o próximo jogador no sentido horário
    final nextIdx = (state.currentPlayerIndex + 1) % updatedPlayers.length;
    nextState = nextState.copyWith(currentPlayerIndex: nextIdx);

    // Regra oficial de 2 jogadores — Condição (ii): se o adversário não puder fazer Show nem Scout!
    if (nextState.isTwoPlayerMode) {
      final opponent = nextState.players[nextIdx];
      final oppCanShow =
          findAllValidShows(opponent.hand, nextState.activeSet).isNotEmpty;
      final oppCanScout = opponent.scoutTokens > 0;
      if (!oppCanShow && !oppCanScout) {
        return ScoutEngineResult(
          _finishRound(
            nextState,
            protectedPlayerId: current.id,
            reason:
                '${opponent.name} não pode fazer Show nem Scout! ${current.name} encerra protegido! (Condição ii)',
          ),
        );
      }
    }

    return ScoutEngineResult(nextState);
  }

  ScoutEngineResult performScout(
    ScoutState state,
    String playerId, {
    required ScoutEndSide side,
    required bool flip,
    required int insertIndex,
    bool useScoutAndShow = false,
  }) {
    if (state.phase != ScoutPhase.playerTurn) {
      return ScoutEngineResult(state, error: 'Não é possível fazer Scout agora.');
    }
    final current = state.currentPlayer;
    if (current == null || current.id != playerId) {
      return ScoutEngineResult(state, error: 'Não é a sua vez de jogar.');
    }
    if (state.activeSet.isEmpty) {
      return ScoutEngineResult(
        state,
        error: 'A mesa está vazia — você precisa fazer um Show!',
      );
    }

    if (state.isTwoPlayerMode) {
      if (useScoutAndShow) {
        return ScoutEngineResult(
          state,
          error: 'No modo de 2 jogadores, a ficha Scout & Show não é usada.',
        );
      }
      if (current.scoutTokens <= 0) {
        return ScoutEngineResult(
          state,
          error:
              'Você não tem mais Fichas de Scout nesta rodada! Precisa fazer Show.',
        );
      }
    } else if (useScoutAndShow) {
      if (!current.hasScoutAndShowToken) {
        return ScoutEngineResult(
          state,
          error: 'Você já gastou sua ficha Scout & Show nesta rodada.',
        );
      }
      if (!canShowAfterScoutPlacement(
        hand: current.hand,
        activeSet: state.activeSet,
        side: side,
        flip: flip,
        insertIndex: insertIndex,
      )) {
        return ScoutEngineResult(
          state,
          error:
              'Com essa posição/orientação você não teria um Show válido em seguida! Escolha outra posição ou lado.',
        );
      }
    }

    final clampedInsert = insertIndex.clamp(0, current.hand.length);
    final takeIdx =
        side == ScoutEndSide.left ? 0 : state.activeSet.length - 1;
    final originalCard = state.activeSet[takeIdx];
    final recruitedCard = flip ? originalCard.flipped() : originalCard;

    final remainingTable = List<ScoutCard>.from(state.activeSet)
      ..removeAt(takeIdx);
    final nextHand = List<ScoutCard>.from(current.hand)
      ..insert(clampedInsert, recruitedCard);

    final updatedPlayers = List<ScoutPlayer>.from(state.players);
    updatedPlayers[state.currentPlayerIndex] = current.copyWith(
      hand: nextHand,
      scoutTokens:
          state.isTwoPlayerMode ? current.scoutTokens - 1 : current.scoutTokens,
      hasScoutAndShowToken:
          useScoutAndShow ? false : current.hasScoutAndShowToken,
    );

    // Em 3–5 jogadores: dono do Conjunto Ativo recebe +1 Ficha de Scout!
    String ownerNote = '';
    if (!state.isTwoPlayerMode && state.activeSetOwnerId != null) {
      final ownerIdx =
          updatedPlayers.indexWhere((p) => p.id == state.activeSetOwnerId);
      if (ownerIdx >= 0 && ownerIdx != state.currentPlayerIndex) {
        final owner = updatedPlayers[ownerIdx];
        updatedPlayers[ownerIdx] =
            owner.copyWith(scoutTokens: owner.scoutTokens + 1);
        ownerNote = ' (${owner.name} ganhou +1 Ficha de Scout)';
      }
    } else if (state.isTwoPlayerMode) {
      ownerNote =
          ' (gastou 1 Ficha de Scout — restam ${current.scoutTokens - 1} e mantém a vez!)';
    }

    final sideLabel = side == ScoutEndSide.left ? 'esquerda' : 'direita';
    final flipLabel = flip ? ' (girada 180°)' : '';
    final actionTag = useScoutAndShow ? 'SCOUT & SHOW' : 'SCOUT';
    final logLine =
        '${current.name} fez $actionTag na ponta $sideLabel$flipLabel$ownerNote.';

    var nextState = state.copyWith(
      activeSet: remainingTable,
      clearActiveSetOwner: remainingTable.isEmpty,
      players: updatedPlayers,
      scoutAnimSeq: state.scoutAnimSeq + 1,
      lastScoutedAssetPath: recruitedCard.assetPath,
      lastAnnouncement: useScoutAndShow
          ? '${current.name} ativou SCOUT & SHOW! Agora escolha as cartas para fazer Show.'
          : logLine,
      logs: _appendLog(state.logs, logLine),
    );

    // Caso Scout & Show: mesmo jogador executa Show imediatamente!
    if (useScoutAndShow) {
      return ScoutEngineResult(
        nextState.copyWith(phase: ScoutPhase.scoutAndShowPendingShow),
      );
    }

    // Regra oficial 2 jogadores: após Scout, o mesmo jogador CONTINUA jogando!
    if (nextState.isTwoPlayerMode) {
      final updatedSelf = nextState.players[state.currentPlayerIndex];
      final canShowNow =
          findAllValidShows(updatedSelf.hand, nextState.activeSet).isNotEmpty;
      final canScoutAgain =
          nextState.activeSet.isNotEmpty && updatedSelf.scoutTokens > 0;
      if (!canShowNow && !canScoutAgain && nextState.activeSetOwnerId != null) {
        final ownerName =
            nextState.playerById(nextState.activeSetOwnerId)?.name ?? 'Oponente';
        return ScoutEngineResult(
          _finishRound(
            nextState,
            protectedPlayerId: nextState.activeSetOwnerId,
            reason:
                '${updatedSelf.name} ficou sem jogadas nem Fichas de Scout! $ownerName encerra protegido! (Condição ii)',
          ),
        );
      }
      return ScoutEngineResult(nextState);
    }

    // 3–5 jogadores: passa a vez no sentido horário
    final nextIdx = (state.currentPlayerIndex + 1) % updatedPlayers.length;
    nextState = nextState.copyWith(currentPlayerIndex: nextIdx);

    // Condição (ii): a vez voltou para o dono do Conjunto Ativo (ninguém bateu o Show dele!)
    if (nextState.activeSet.isNotEmpty &&
        nextState.activeSetOwnerId == updatedPlayers[nextIdx].id) {
      final owner = updatedPlayers[nextIdx];
      return ScoutEngineResult(
        _finishRound(
          nextState,
          protectedPlayerId: owner.id,
          reason:
              'Ninguém superou o Show de ${owner.name}! ${owner.name} não perde pontos pelas cartas na mão! (Condição ii)',
        ),
      );
    }

    return ScoutEngineResult(nextState);
  }

  // ==================== FIM DE RODADA & PONTUAÇÃO ====================

  ScoutState _finishRound(
    ScoutState state, {
    required String? protectedPlayerId,
    required String reason,
  }) {
    final breakdowns = <ScoutRoundBreakdown>[];
    final scoredPlayers = <ScoutPlayer>[];

    for (final p in state.players) {
      final isProtected = protectedPlayerId == p.id;
      final handPenalty = isProtected ? 0 : p.hand.length;
      final delta = p.capturedCount + p.scoutTokens - handPenalty;
      final newTotal = p.totalScore + delta;

      scoredPlayers.add(p.copyWith(totalScore: newTotal));
      breakdowns.add(
        ScoutRoundBreakdown(
          playerId: p.id,
          playerName: p.name,
          capturedPoints: p.capturedCount,
          scoutTokenPoints: p.scoutTokens,
          handCardsLeft: p.hand.length,
          protectedFromHandPenalty: isProtected,
          roundDelta: delta,
          totalAfterRound: newTotal,
        ),
      );
    }

    final finishedState = state.copyWith(
      phase: ScoutPhase.roundEnd,
      players: scoredPlayers,
      protectedPlayerId: protectedPlayerId,
      roundEndReason: reason,
      lastRoundBreakdowns: breakdowns,
      lastAnnouncement: 'Fim da Rodada ${state.round}/${state.maxRounds}: $reason',
      logs: _appendLog(
        state.logs,
        'Fim da Rodada ${state.round}/${state.maxRounds}: $reason',
      ),
    );

    if (state.round >= state.maxRounds) {
      return _finalizeGameOver(finishedState);
    }
    return finishedState;
  }

  ScoutState _finalizeGameOver(ScoutState state) {
    final bestScore =
        state.players.map((p) => p.totalScore).reduce(max);
    final winners = state.players
        .where((p) => p.totalScore == bestScore)
        .map((p) => p.id)
        .toList();
    final winnerNames = state.players
        .where((p) => winners.contains(p.id))
        .map((p) => p.name)
        .join(' & ');

    final msg = winners.length > 1
        ? 'EMPATE NA VITÓRIA! $winnerNames dividem o 1º lugar com $bestScore pts!'
        : 'FIM DE JOGO! $winnerNames venceu o SCOUT com $bestScore pts!';

    return state.copyWith(
      phase: ScoutPhase.gameOver,
      winnerIds: winners,
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    );
  }

  // ==================== BOTS INTELIGENTES (PARA TESTE SOLO) ====================

  ScoutState? stepBotIfNeeded(ScoutState state) {
    // Fase 1: qualquer Bot ainda não confirmado escolhe a melhor orientação automaticamente
    if (state.phase == ScoutPhase.chooseInitialOrientation) {
      for (final p in state.players) {
        if (p.isBot && !p.orientationConfirmed) {
          final keepScore = _heuristicHandScore(p.hand);
          final flippedHand = p.hand.reversed.map((c) => c.flipped()).toList();
          final flipScore = _heuristicHandScore(flippedHand);
          var working = state;
          if (flipScore > keepScore) {
            working = toggleInitialHandOrientation(working, p.id).state;
          }
          return confirmInitialOrientation(working, p.id).state;
        }
      }
      return null;
    }

    if (state.phase != ScoutPhase.playerTurn &&
        state.phase != ScoutPhase.scoutAndShowPendingShow) {
      return null;
    }

    final bot = state.currentPlayer;
    if (bot == null || !bot.isBot) return null;

    final validShows = findAllValidShows(bot.hand, state.activeSet);

    // Se precisa completar Show após Scout & Show, ou mesa vazia, ou tem um Show forte
    if (state.phase == ScoutPhase.scoutAndShowPendingShow ||
        state.activeSet.isEmpty) {
      if (validShows.isNotEmpty) {
        final bestShow = _pickBestShowForBot(bot.hand, validShows);
        return performShow(state, bot.id, bestShow).state;
      }
      return null;
    }

    // Decide entre Show, Scout ou Scout & Show
    if (validShows.isNotEmpty) {
      // Se consegue esvaziar a mão ou jogar 2+ cartas, sempre faz Show
      final finishing =
          validShows.where((s) => s.length == bot.hand.length).toList();
      if (finishing.isNotEmpty) {
        return performShow(state, bot.id, finishing.first).state;
      }
      final bestShow = _pickBestShowForBot(bot.hand, validShows);
      // Joga Show se tiver 2+ cartas, ou se estiver em 2P sem fichas, ou 70% das vezes
      if (bestShow.length >= 2 ||
          (state.isTwoPlayerMode && bot.scoutTokens == 0) ||
          _rng.nextDouble() < 0.72) {
        return performShow(state, bot.id, bestShow).state;
      }
    }

    // Tenta Scout (ou Scout & Show se disponível e formar boa jogada)
    final canScout =
        state.activeSet.isNotEmpty && (!state.isTwoPlayerMode || bot.scoutTokens > 0);
    if (canScout) {
      final bestScout = _pickBestScoutForBot(
        bot.hand,
        state.activeSet,
        allowScoutAndShow: !state.isTwoPlayerMode && bot.hasScoutAndShowToken,
      );
      if (bestScout != null) {
        final res = performScout(
          state,
          bot.id,
          side: bestScout.side,
          flip: bestScout.flip,
          insertIndex: bestScout.insertIndex,
          useScoutAndShow: bestScout.useScoutAndShow,
        );
        if (res.isOk) return res.state;
      }
    }

    // Fallback: se não pôde fazer Scout, faz Show se houver qualquer um
    if (validShows.isNotEmpty) {
      return performShow(state, bot.id, validShows.first).state;
    }

    return null;
  }

  int _heuristicHandScore(List<ScoutCard> hand) {
    int score = 0;
    for (int i = 0; i < hand.length; i++) {
      score += hand[i].activeValue;
      if (i > 0) {
        final diff = (hand[i].activeValue - hand[i - 1].activeValue).abs();
        if (diff == 0) score += 18;
        if (diff == 1) score += 12;
      }
    }
    return score;
  }

  List<int> _pickBestShowForBot(
    List<ScoutCard> hand,
    List<List<int>> validShows,
  ) {
    final sorted = List<List<int>>.from(validShows)
      ..sort((a, b) {
        // Prefere conjuntos maiores, e dentre iguais prefere gastar cartas de menor valor primeiro
        if (b.length != a.length) return b.length.compareTo(a.length);
        final evalA = evaluateCards(a.map((i) => hand[i]).toList());
        final evalB = evaluateCards(b.map((i) => hand[i]).toList());
        return evalA.minValue.compareTo(evalB.minValue);
      });
    return sorted.first;
  }

  _BotScoutChoice? _pickBestScoutForBot(
    List<ScoutCard> hand,
    List<ScoutCard> activeSet, {
    required bool allowScoutAndShow,
  }) {
    final sides = activeSet.length == 1
        ? const [ScoutEndSide.left]
        : const [ScoutEndSide.left, ScoutEndSide.right];

    _BotScoutChoice? best;
    int bestGain = -99999;

    for (final side in sides) {
      final takeIdx = side == ScoutEndSide.left ? 0 : activeSet.length - 1;
      for (final flip in const [false, true]) {
        final card = flip ? activeSet[takeIdx].flipped() : activeSet[takeIdx];
        final remTable = List<ScoutCard>.from(activeSet)..removeAt(takeIdx);

        for (int pos = 0; pos <= hand.length; pos++) {
          final nextHand = List<ScoutCard>.from(hand)..insert(pos, card);
          final score = _heuristicHandScore(nextHand);
          final canCombo = allowScoutAndShow &&
              findAllValidShows(nextHand, remTable).any((s) => s.length >= 2);
          final totalScore = score + (canCombo ? 25 : 0);
          if (totalScore > bestGain) {
            bestGain = totalScore;
            best = _BotScoutChoice(
              side: side,
              flip: flip,
              insertIndex: pos,
              useScoutAndShow: canCombo && _rng.nextDouble() < 0.45,
            );
          }
        }
      }
    }
    return best;
  }

  List<String> _appendLog(List<String> logs, String entry) {
    final next = [...logs, entry];
    if (next.length > 80) {
      return next.sublist(next.length - 80);
    }
    return next;
  }
}

class _BotScoutChoice {
  final ScoutEndSide side;
  final bool flip;
  final int insertIndex;
  final bool useScoutAndShow;

  const _BotScoutChoice({
    required this.side,
    required this.flip,
    required this.insertIndex,
    required this.useScoutAndShow,
  });
}
