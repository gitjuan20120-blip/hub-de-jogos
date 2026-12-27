import 'dart:math';

import '../data/rats_relics_catalog.dart';
import '../models/rats_relics_models.dart';

class RatsRelicsEngineResult {
  final RatsRelicsState state;
  final String? error;

  const RatsRelicsEngineResult(this.state, {this.error});
  bool get isOk => error == null;
}

class RatsRelicsEngine {
  static const int minPlayers = 2;
  static const int maxPlayers = 3;
  static const int maxHandPairs = 5; // 5 Ratos + 5 Relíquias = 10 cartas
  static const int maxChainDepth = 40;

  final Random _rng;

  RatsRelicsEngine({Random? random}) : _rng = random ?? Random();

  RatsRelicsState createLobby({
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
    return RatsRelicsState(
      roomCode: roomCode,
      roomName:
          roomName.trim().isEmpty ? 'Ruínas dos Ratos' : roomName.trim(),
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: clamped,
      phase: RatsRelicsPhase.lobby,
      activePlayerIndex: 0,
      turnNumber: 0,
      ratDeck: const [],
      relicDeck: const [],
      ratDeckCount: 30,
      relicDeckCount: 30,
      ratDiscard: const [],
      relicDiscard: const [],
      players: [
        RatsRelicsPlayer(
          id: hostId,
          name: hostName.trim().isEmpty ? 'Clã 1' : hostName.trim(),
          isHost: true,
        ),
      ],
      effectQueue: const [],
      lastAnnouncement:
          'Sala Rats & Relics criada! Aguardando $clamped jogadores.',
      logs: ['Sala Rats & Relics "$roomName" criada para $clamped jogadores.'],
    );
  }

  RatsRelicsEngineResult updateTargetPlayerCount(
      RatsRelicsState state, int count) {
    if (state.phase != RatsRelicsPhase.lobby) {
      return RatsRelicsEngineResult(state, error: 'A partida já começou.');
    }
    final clamped = count.clamp(minPlayers, maxPlayers);
    if (clamped < state.players.length) {
      return RatsRelicsEngineResult(
        state,
        error: 'Já existem ${state.players.length} jogadores na sala.',
      );
    }
    return RatsRelicsEngineResult(state.copyWith(targetPlayerCount: clamped));
  }

  RatsRelicsEngineResult addPlayer(
    RatsRelicsState state, {
    required String playerId,
    required String name,
    bool isBot = false,
  }) {
    if (state.phase != RatsRelicsPhase.lobby) {
      return RatsRelicsEngineResult(state,
          error: 'A partida já está em andamento.');
    }
    if (state.players.any((p) => p.id == playerId)) {
      return RatsRelicsEngineResult(state);
    }
    if (state.players.length >= state.targetPlayerCount) {
      return RatsRelicsEngineResult(
        state,
        error: 'Sala cheia (${state.targetPlayerCount} jogadores).',
      );
    }
    final clean = name.trim().isEmpty
        ? 'Clã ${state.players.length + 1}'
        : name.trim();
    return RatsRelicsEngineResult(
      state.copyWith(
        players: [
          ...state.players,
          RatsRelicsPlayer(id: playerId, name: clean, isBot: isBot),
        ],
        logs: _appendLog(state.logs, '$clean entrou nas ruínas.'),
      ),
    );
  }

  RatsRelicsEngineResult removePlayer(RatsRelicsState state, String playerId) {
    if (state.phase != RatsRelicsPhase.lobby) {
      return RatsRelicsEngineResult(state,
          error: 'Não é possível remover agora.');
    }
    final target = state.playerById(playerId);
    if (target == null || target.isHost) {
      return RatsRelicsEngineResult(state,
          error: 'Não é possível remover o host.');
    }
    return RatsRelicsEngineResult(
      state.copyWith(
        players: state.players.where((p) => p.id != playerId).toList(),
        logs: _appendLog(state.logs, '${target.name} saiu da sala.'),
      ),
    );
  }

  RatsRelicsEngineResult toggleMute(
      RatsRelicsState state, String playerId, bool muted) {
    return RatsRelicsEngineResult(
      state.copyWith(
        players: state.players
            .map((p) => p.id == playerId ? p.copyWith(isMuted: muted) : p)
            .toList(),
      ),
    );
  }

  RatsRelicsEngineResult resetToLobby(RatsRelicsState state) {
    return RatsRelicsEngineResult(
      state.copyWith(
        phase: RatsRelicsPhase.lobby,
        activePlayerIndex: 0,
        turnNumber: 0,
        ratDeck: const [],
        relicDeck: const [],
        ratDeckCount: 30,
        relicDeckCount: 30,
        ratDiscard: const [],
        relicDiscard: const [],
        effectQueue: const [],
        clearPendingChoice: true,
        endOfTurnTriggered: false,
        chainDepth: 0,
        clearWinner: true,
        isDraw: false,
        clearEndReason: true,
        players: state.players
            .map(
              (p) => p.copyWith(
                eliminated: false,
                handRats: const [],
                handRelics: const [],
                handPairCount: 0,
                boardPairs: const [],
              ),
            )
            .toList(),
        lastAnnouncement: 'Sala pronta para uma nova partida de Rats & Relics!',
        logs: _appendLog(state.logs, 'Sala reiniciada para o lobby.'),
      ),
    );
  }

  // ==================== CONDIÇÕES DE JOGADA ====================

  /// Verifica se `player` cumpre a condição de jogada de `rat` (sem contar o próprio rato!).
  static String? playConditionError(RatsRelicsPlayer player, RatCard rat) {
    switch (rat.kind) {
      case RatKind.hermit:
      case RatKind.huntress:
      case RatKind.rogue:
        return null;
      case RatKind.merchant:
        return player.boardPairs.isNotEmpty
            ? null
            : 'Mercador exige controlar ao menos 1 Aliado em jogo.';
      case RatKind.priest:
        return player.boardPairs.isNotEmpty
            ? null
            : 'Sacerdote exige sacrificar 1 Aliado em jogo.';
      case RatKind.jester:
        return player.boardPairs.length >= 2
            ? null
            : 'Bobo da Corte exige sacrificar 2 Aliados em jogo.';
      case RatKind.trapper:
        return (player.handRats.length >= 2 && player.handRelics.length >= 2)
            ? null
            : 'Armadilheiro exige descartar 1 outro Rato + 1 outra Relíquia da mão.';
      case RatKind.witch:
        final hasT =
            player.boardPairs.any((bp) => bp.relic.type == RelicType.trinket);
        final hasA =
            player.boardPairs.any((bp) => bp.relic.type == RelicType.arcane);
        return (hasT && hasA)
            ? null
            : 'Bruxa exige já controlar 1 Berloque (T) e 1 Arcana (A) em jogo.';
      case RatKind.king:
        final totalCards = player.handRats.length + player.handRelics.length;
        return totalCards >= 10
            ? null
            : 'Rei exige segurar 10 cartas na mão (5 Ratos + 5 Relíquias).';
    }
  }

  static bool canPlayRat(RatsRelicsPlayer player, RatCard rat) =>
      playConditionError(player, rat) == null;

  static int requiredSacrifices(RatKind kind) {
    if (kind == RatKind.priest) return 1;
    if (kind == RatKind.jester) return 2;
    return 0;
  }

  static bool requiresHandDiscard(RatKind kind) => kind == RatKind.trapper;

  // ==================== INÍCIO DA PARTIDA ====================

  RatsRelicsEngineResult startGame(RatsRelicsState state) {
    if (state.phase != RatsRelicsPhase.lobby) {
      return RatsRelicsEngineResult(state, error: 'A partida já começou.');
    }
    if (state.players.length < minPlayers ||
        state.players.length > maxPlayers) {
      return RatsRelicsEngineResult(
        state,
        error: 'Rats & Relics exige 2 ou 3 jogadores.',
      );
    }

    final is3P = state.players.length == 3;
    final ratDeck = RatsRelicsCatalog.buildOfficial30Rats()..shuffle(_rng);
    final relicDeck =
        RatsRelicsCatalog.buildOfficial30Relics(threePlayerMode: is3P)
          ..shuffle(_rng);

    final dealtPlayers = <RatsRelicsPlayer>[];
    for (final p in state.players) {
      final hRats = ratDeck.sublist(0, 3);
      ratDeck.removeRange(0, 3);
      final hRelics = relicDeck.sublist(0, 3);
      relicDeck.removeRange(0, 3);
      dealtPlayers.add(
        p.copyWith(
          eliminated: false,
          handRats: hRats,
          handRelics: hRelics,
          boardPairs: const [],
        ),
      );
    }

    final starter = dealtPlayers.first;
    final modeTxt = is3P
        ? 'Modo 3 Jogadores (Adaga e Cetro substituem Machado e Coroa).'
        : 'Modo 2 Jogadores (baralho base completo).';

    final started = state.copyWith(
      phase: RatsRelicsPhase.playerTurn,
      activePlayerIndex: 0,
      turnNumber: 1,
      ratDeck: ratDeck,
      relicDeck: relicDeck,
      ratDiscard: const [],
      relicDiscard: const [],
      players: dealtPlayers,
      effectQueue: const [],
      clearPendingChoice: true,
      endOfTurnTriggered: false,
      chainDepth: 0,
      clearWinner: true,
      isDraw: false,
      clearEndReason: true,
      drawAnimSeq: state.drawAnimSeq + 1,
      lastAnnouncement:
          'Partida iniciada! $modeTxt Vez de ${starter.name} jogar um par ou comprar.',
      logs: _appendLog(
        state.logs,
        'Partida iniciada (${dealtPlayers.length}J). $modeTxt 3 Ratos e 3 Relíquias distribuídos.',
      ),
    );

    return RatsRelicsEngineResult(_checkRareDrawAtTurnStart(started));
  }

  // ==================== AÇÕES DO TURNO ====================

  /// Permite declarar manualmente o empate raro quando tem 5 ratos na mão e nenhum pode ser jogado.
  RatsRelicsEngineResult declareUnplayableHandDraw(
      RatsRelicsState state, String playerId) {
    final active = state.activePlayer;
    if (state.phase != RatsRelicsPhase.playerTurn ||
        active == null ||
        active.id != playerId) {
      return RatsRelicsEngineResult(state, error: 'Não é a sua vez.');
    }
    final checked = _checkRareDrawAtTurnStart(state);
    if (checked.phase != RatsRelicsPhase.gameOver) {
      return RatsRelicsEngineResult(
        state,
        error: 'Você ainda possui cartas jogáveis ou pode comprar.',
      );
    }
    return RatsRelicsEngineResult(checked);
  }

  /// Ação 1 do turno: Comprar 1 Rato + 1 Relíquia (limite 5+5 = 10 cartas).
  RatsRelicsEngineResult drawPairAction(
      RatsRelicsState state, String playerId) {
    if (state.phase != RatsRelicsPhase.playerTurn) {
      return RatsRelicsEngineResult(state,
          error: 'Não é possível comprar agora.');
    }
    final active = state.activePlayer;
    if (active == null || active.id != playerId) {
      return RatsRelicsEngineResult(state, error: 'Não é a sua vez.');
    }
    if (active.handRats.length >= maxHandPairs ||
        active.handRelics.length >= maxHandPairs) {
      return RatsRelicsEngineResult(
        state,
        error: 'Limite de mão atingido (10 cartas: 5 Ratos e 5 Relíquias)! Jogue um par.',
      );
    }

    var s = state.copyWith(endOfTurnTriggered: false, chainDepth: 0);
    s = _performDrawPair(s, playerId, logPrefix: '${active.name} comprou');
    return RatsRelicsEngineResult(_advanceResolution(s));
  }

  /// Ação 2 do turno: Jogar 1 Rato + 1 Relíquia em par (com custos de condição de jogada).
  RatsRelicsEngineResult playPairAction(
    RatsRelicsState state,
    String playerId, {
    required String ratId,
    required String relicId,
    List<String> sacrificePairIds = const [],
    String? discardRatId,
    String? discardRelicId,
  }) {
    if (state.phase != RatsRelicsPhase.playerTurn) {
      return RatsRelicsEngineResult(state,
          error: 'Não é possível jogar um par agora.');
    }
    final active = state.activePlayer;
    if (active == null || active.id != playerId) {
      return RatsRelicsEngineResult(state, error: 'Não é a sua vez.');
    }

    final res = _executePlayPair(
      state.copyWith(endOfTurnTriggered: false, chainDepth: 0),
      playerId,
      ratId: ratId,
      relicId: relicId,
      sacrificePairIds: sacrificePairIds,
      discardRatId: discardRatId,
      discardRelicId: discardRelicId,
      fromKeyEffect: false,
    );
    if (!res.isOk) return res;
    return RatsRelicsEngineResult(_advanceResolution(res.state));
  }

  /// Resolve uma escolha pendente (`waitingChoice`) solicitada pela fila de efeitos.
  RatsRelicsEngineResult resolveChoice(
    RatsRelicsState state,
    String playerId, {
    bool skip = false,
    List<String> selectedPairIds = const [],
    String? selectedEffectId,
    String? playRatId,
    String? playRelicId,
    List<String> sacrificePairIds = const [],
    String? discardRatId,
    String? discardRelicId,
  }) {
    final choice = state.pendingChoice;
    if (state.phase != RatsRelicsPhase.waitingChoice || choice == null) {
      return RatsRelicsEngineResult(state, error: 'Não há escolha pendente.');
    }
    if (choice.chooserPlayerId != playerId) {
      return RatsRelicsEngineResult(
        state,
        error: 'Aguardando a escolha de outro jogador.',
      );
    }

    switch (choice.kind) {
      case RatsRelicsChoiceKind.chooseEffectOrder:
        final chosenId = selectedEffectId ??
            (choice.eligibleEffectIds.isNotEmpty
                ? choice.eligibleEffectIds.first
                : null);
        if (chosenId == null ||
            !state.effectQueue.any((e) => e.id == chosenId)) {
          return RatsRelicsEngineResult(state, error: 'Efeito inválido.');
        }
        final chosen = state.effectQueue.firstWhere((e) => e.id == chosenId);
        final rest = state.effectQueue.where((e) => e.id != chosenId).toList();
        var s = state.copyWith(
          effectQueue: [chosen, ...rest],
          clearPendingChoice: true,
        );
        s = _executeNextEffectNow(s);
        return RatsRelicsEngineResult(_advanceResolution(s));

      case RatsRelicsChoiceKind.killTarget:
        if (skip) {
          if (!choice.optional) {
            return RatsRelicsEngineResult(
              state,
              error: 'Este efeito é obrigatório — escolha o(s) alvo(s).',
            );
          }
          final s = state.copyWith(
            clearPendingChoice: true,
            lastAnnouncement:
                '${state.playerById(playerId)?.name} optou por não matar nenhum rato.',
          );
          return RatsRelicsEngineResult(_advanceResolution(s));
        }

        final needed = min(choice.maxSelect, choice.eligiblePairIds.length);
        final uniqueTargets = selectedPairIds.toSet().toList();
        if (uniqueTargets.length != needed ||
            !uniqueTargets.every((id) => choice.eligiblePairIds.contains(id))) {
          return RatsRelicsEngineResult(
            state,
            error: 'Selecione exatamente $needed alvo(s) válido(s).',
          );
        }

        var s = state.copyWith(clearPendingChoice: true);
        s = _killPairs(s, uniqueTargets, killerPlayerId: playerId);
        return RatsRelicsEngineResult(_advanceResolution(s));

      case RatsRelicsChoiceKind.amuletTarget:
        if (selectedPairIds.length != 1 ||
            !choice.eligiblePairIds.contains(selectedPairIds.first)) {
          return RatsRelicsEngineResult(
            state,
            error: 'Escolha 1 rato em jogo para o Amuleto.',
          );
        }
        final targetPair = state.pairById(selectedPairIds.first);
        if (targetPair == null) {
          return RatsRelicsEngineResult(
            _advanceResolution(state.copyWith(clearPendingChoice: true)),
          );
        }

        final updatedPlayers = state.players
            .map(
              (p) => p.copyWith(
                boardPairs: p.boardPairs
                    .where((bp) => bp.id != targetPair.id)
                    .toList(),
              ),
            )
            .toList();
        final msg =
            'Amuleto: ${targetPair.rat.namePtBr} com ${targetPair.relic.namePtBr} voltou para o topo dos baralhos!';
        final s = state.copyWith(
          clearPendingChoice: true,
          players: updatedPlayers,
          ratDeck: [targetPair.rat, ...state.ratDeck],
          relicDeck: [targetPair.relic, ...state.relicDeck],
          lastAnnouncement: msg,
          logs: _appendLog(state.logs, msg),
        );
        return RatsRelicsEngineResult(_advanceResolution(s));

      case RatsRelicsChoiceKind.luteSwap:
        if (selectedPairIds.length != 2) {
          return RatsRelicsEngineResult(
            state,
            error: 'Selecione 1 Aliado e 1 Inimigo para trocar com o Alaúde.',
          );
        }
        final pA = state.pairById(selectedPairIds[0]);
        final pB = state.pairById(selectedPairIds[1]);
        if (pA == null || pB == null) {
          return RatsRelicsEngineResult(state, error: 'Pares inválidos.');
        }
        final ally = pA.ownerId == playerId
            ? pA
            : (pB.ownerId == playerId ? pB : null);
        final enemy = pA.ownerId != playerId
            ? pA
            : (pB.ownerId != playerId ? pB : null);
        if (ally == null || enemy == null) {
          return RatsRelicsEngineResult(
            state,
            error: 'Escolha exatamente 1 Aliado seu e 1 Inimigo.',
          );
        }

        // Regra do Alaúde: troca donos SEM disparar gatilhos de entrada em jogo!
        final enemyOwnerId = enemy.ownerId;
        final updatedPlayers = state.players.map((p) {
          if (p.id == playerId) {
            return p.copyWith(
              boardPairs: [
                ...p.boardPairs.where((bp) => bp.id != ally.id),
                enemy.copyWith(ownerId: playerId),
              ],
            );
          }
          if (p.id == enemyOwnerId) {
            return p.copyWith(
              boardPairs: [
                ...p.boardPairs.where((bp) => bp.id != enemy.id),
                ally.copyWith(ownerId: enemyOwnerId),
              ],
            );
          }
          return p;
        }).toList();

        final msg =
            'Alaúde trocou ${ally.rat.namePtBr} (${state.playerById(playerId)?.name}) ↔ ${enemy.rat.namePtBr} (${state.playerById(enemyOwnerId)?.name})!';
        final s = state.copyWith(
          clearPendingChoice: true,
          players: updatedPlayers,
          lastAnnouncement: msg,
          logs: _appendLog(state.logs, msg),
        );
        return RatsRelicsEngineResult(_advanceResolution(s));

      case RatsRelicsChoiceKind.keyPlayPair:
        if (skip) {
          final s = state.copyWith(
            clearPendingChoice: true,
            lastAnnouncement:
                '${state.playerById(playerId)?.name} optou por não jogar carta extra com a Chave.',
          );
          return RatsRelicsEngineResult(_advanceResolution(s));
        }
        if (playRatId == null || playRelicId == null) {
          return RatsRelicsEngineResult(
            state,
            error: 'Escolha 1 Rato e 1 Relíquia da sua mão ou clique em Pular.',
          );
        }
        final playRes = _executePlayPair(
          state.copyWith(clearPendingChoice: true),
          playerId,
          ratId: playRatId,
          relicId: playRelicId,
          sacrificePairIds: sacrificePairIds,
          discardRatId: discardRatId,
          discardRelicId: discardRelicId,
          fromKeyEffect: true,
        );
        if (!playRes.isOk) return playRes;
        return RatsRelicsEngineResult(_advanceResolution(playRes.state));
    }
  }

  RatCard? _findRatById(List<RatCard> list, String id) {
    for (final c in list) {
      if (c.id == id) return c;
    }
    return null;
  }

  RelicCard? _findRelicById(List<RelicCard> list, String id) {
    for (final c in list) {
      if (c.id == id) return c;
    }
    return null;
  }

  // ==================== MOTOR INTERNO DE JOGADA & GATILHOS ====================

  RatsRelicsEngineResult _executePlayPair(
    RatsRelicsState state,
    String playerId, {
    required String ratId,
    required String relicId,
    required List<String> sacrificePairIds,
    String? discardRatId,
    String? discardRelicId,
    required bool fromKeyEffect,
  }) {
    final pIdx = state.players.indexWhere((p) => p.id == playerId);
    if (pIdx < 0 || state.players[pIdx].eliminated) {
      return RatsRelicsEngineResult(state, error: 'Jogador inválido.');
    }
    final player = state.players[pIdx];
    final rat = _findRatById(player.handRats, ratId);
    final relic = _findRelicById(player.handRelics, relicId);
    if (rat == null || relic == null) {
      return RatsRelicsEngineResult(
        state,
        error: 'Selecione 1 Rato e 1 Relíquia que estejam na sua mão.',
      );
    }

    final condErr = playConditionError(player, rat);
    if (condErr != null) {
      return RatsRelicsEngineResult(state, error: condErr);
    }

    // Valida sacrifícios obrigatórios (Sacerdote = 1, Bobo = 2)
    final sacCount = requiredSacrifices(rat.kind);
    final sacSet = sacrificePairIds.toSet().toList();
    if (sacCount > 0) {
      if (sacSet.length != sacCount ||
          !sacSet.every((id) => player.boardPairs.any((bp) => bp.id == id))) {
        return RatsRelicsEngineResult(
          state,
          error:
              '${rat.namePtBr} exige escolher exatamente $sacCount aliado(s) seu(s) em jogo para sacrificar.',
        );
      }
    }

    // Valida descarte obrigatório da mão (Armadilheiro = 1 outro Rato + 1 outra Relíquia)
    RatCard? discardedRat;
    RelicCard? discardedRelic;
    if (requiresHandDiscard(rat.kind)) {
      if (discardRatId == null ||
          discardRelicId == null ||
          discardRatId == ratId ||
          discardRelicId == relicId) {
        return RatsRelicsEngineResult(
          state,
          error:
              'Armadilheiro exige escolher 1 outro Rato e 1 outra Relíquia da mão para descartar.',
        );
      }
      discardedRat = _findRatById(player.handRats, discardRatId);
      discardedRelic = _findRelicById(player.handRelics, discardRelicId);
      if (discardedRat == null || discardedRelic == null) {
        return RatsRelicsEngineResult(
          state,
          error: 'Cartas de descarte inválidas.',
        );
      }
    }

    // Cria o novo par e atualiza a mão do jogador
    final pairId = 'pair_${state.nextSeq}';
    final newPair = BoardPair(
      id: pairId,
      rat: rat,
      relic: relic,
      ownerId: playerId,
    );

    final nextHandRats = player.handRats
        .where((c) => c.id != ratId && c.id != discardRatId)
        .toList();
    final nextHandRelics = player.handRelics
        .where((c) => c.id != relicId && c.id != discardRelicId)
        .toList();

    final updatedPlayers = List<RatsRelicsPlayer>.from(state.players);
    updatedPlayers[pIdx] = player.copyWith(
      handRats: nextHandRats,
      handRelics: nextHandRelics,
      boardPairs: [...player.boardPairs, newPair],
    );

    final keyPrefix = fromKeyEffect ? ' (via Chave)' : '';
    final playMsg =
        '${player.name} jogou ${rat.namePtBr} + ${relic.namePtBr}$keyPrefix!';
    var s = state.copyWith(
      players: updatedPlayers,
      nextSeq: state.nextSeq + 1,
      lastAnnouncement: playMsg,
      logs: _appendLog(state.logs, playMsg),
    );

    // 1) Condições ativas (sacrifício ou descarte) resolvem simultaneamente à entrada em jogo!
    if (sacSet.isNotEmpty) {
      s = _killPairs(s, sacSet, killerPlayerId: playerId);
    }
    if (discardedRat != null && discardedRelic != null) {
      s = _handleHandDiscardPair(s, playerId, discardedRat, discardedRelic);
    }

    // 2) Gatilhos de entrada em jogo do novo par
    s = _enqueueOnEnterPlay(s, newPair);

    return RatsRelicsEngineResult(s);
  }

  RatsRelicsState _performDrawPair(
    RatsRelicsState state,
    String drawerId, {
    required String logPrefix,
  }) {
    final idx = state.players.indexWhere((p) => p.id == drawerId);
    if (idx < 0 || state.players[idx].eliminated) return state;
    final drawer = state.players[idx];
    if (drawer.handRats.length >= maxHandPairs ||
        drawer.handRelics.length >= maxHandPairs) {
      return state;
    }

    var rDeck = List<RatCard>.from(state.ratDeck);
    var rDisc = List<RatCard>.from(state.ratDiscard);
    if (rDeck.isEmpty && rDisc.isNotEmpty) {
      rDeck = List<RatCard>.from(rDisc)..shuffle(_rng);
      rDisc = [];
    }

    var relDeck = List<RelicCard>.from(state.relicDeck);
    var relDisc = List<RelicCard>.from(state.relicDiscard);
    if (relDeck.isEmpty && relDisc.isNotEmpty) {
      relDeck = List<RelicCard>.from(relDisc)..shuffle(_rng);
      relDisc = [];
    }

    if (rDeck.isEmpty || relDeck.isEmpty) {
      return state;
    }

    final drawnRat = rDeck.removeAt(0);
    final drawnRelic = relDeck.removeAt(0);

    final updatedPlayers = List<RatsRelicsPlayer>.from(state.players);
    updatedPlayers[idx] = drawer.copyWith(
      handRats: [...drawer.handRats, drawnRat],
      handRelics: [...drawer.handRelics, drawnRelic],
    );

    final msg = '$logPrefix 1 Rato e 1 Relíquia.';
    var s = state.copyWith(
      ratDeck: rDeck,
      relicDeck: relDeck,
      ratDiscard: rDisc,
      relicDiscard: relDisc,
      players: updatedPlayers,
      drawAnimSeq: state.drawAnimSeq + 1,
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    );

    // Gatilhos de compra: Bruxa do próprio comprador + Sacerdote de oponentes!
    final triggered = <PendingRelicEffect>[];
    var seq = s.nextSeq;
    for (final p in _playersInPriorityOrder(s)) {
      if (p.eliminated) continue;
      for (final bp in p.boardPairs) {
        if (bp.rat.kind == RatKind.witch && p.id == drawerId) {
          triggered.add(PendingRelicEffect(
            id: 'eff_${seq++}',
            sourcePairId: bp.id,
            ownerId: p.id,
            ratKind: bp.rat.kind,
            relicKind: bp.relic.kind,
            labelPtBr: '${bp.rat.namePtBr} + ${bp.relic.namePtBr} (ao comprar)',
          ));
        } else if (bp.rat.kind == RatKind.priest && p.id != drawerId) {
          triggered.add(PendingRelicEffect(
            id: 'eff_${seq++}',
            sourcePairId: bp.id,
            ownerId: p.id,
            ratKind: bp.rat.kind,
            relicKind: bp.relic.kind,
            labelPtBr:
                '${bp.rat.namePtBr} + ${bp.relic.namePtBr} (oponente comprou)',
          ));
        }
      }
    }

    return _insertTriggeredEffects(s.copyWith(nextSeq: seq), triggered);
  }

  RatsRelicsState _handleHandDiscardPair(
    RatsRelicsState state,
    String discarderId,
    RatCard rat,
    RelicCard relic,
  ) {
    final msg =
        '${state.playerById(discarderId)?.name} descartou ${rat.namePtBr} + ${relic.namePtBr} da mão.';
    var s = state.copyWith(
      ratDiscard: [...state.ratDiscard, rat],
      relicDiscard: [...state.relicDiscard, relic],
      logs: _appendLog(state.logs, msg),
    );

    final triggered = <PendingRelicEffect>[];
    var seq = s.nextSeq;

    // 1) Se o rato descartado for Eremita, dispara seu efeito com a relíquia descartada junto!
    if (rat.kind == RatKind.hermit) {
      triggered.add(PendingRelicEffect(
        id: 'eff_${seq++}',
        sourcePairId: 'discarded_${rat.id}',
        ownerId: discarderId,
        ratKind: RatKind.hermit,
        relicKind: relic.kind,
        labelPtBr: 'Eremita descartado + ${relic.namePtBr}',
        resolveEvenIfSourceGone: true,
      ));
    }

    // 2) Armadilheiros (Trapper) dos oponentes disparam quando um rato inimigo é descartado!
    for (final p in _playersInPriorityOrder(s)) {
      if (p.eliminated || p.id == discarderId) continue;
      for (final bp in p.boardPairs) {
        if (bp.rat.kind == RatKind.trapper) {
          triggered.add(PendingRelicEffect(
            id: 'eff_${seq++}',
            sourcePairId: bp.id,
            ownerId: p.id,
            ratKind: RatKind.trapper,
            relicKind: bp.relic.kind,
            labelPtBr: 'Armadilheiro + ${bp.relic.namePtBr} (inimigo descartado)',
          ));
        }
      }
    }

    return _insertTriggeredEffects(s.copyWith(nextSeq: seq), triggered);
  }

  RatsRelicsState _killPairs(
    RatsRelicsState state,
    List<String> pairIds, {
    required String killerPlayerId,
    bool ignoreTrapperTrigger = false,
  }) {
    final deadPairs = <BoardPair>[];
    for (final id in pairIds) {
      final bp = state.pairById(id);
      if (bp != null) deadPairs.add(bp);
    }
    if (deadPairs.isEmpty) return state;

    final deadIds = deadPairs.map((e) => e.id).toSet();
    final updatedPlayers = state.players
        .map(
          (p) => p.copyWith(
            boardPairs:
                p.boardPairs.where((bp) => !deadIds.contains(bp.id)).toList(),
          ),
        )
        .toList();

    final newRatDiscard = [
      ...state.ratDiscard,
      ...deadPairs.map((bp) => bp.rat),
    ];
    final newRelicDiscard = [
      ...state.relicDiscard,
      ...deadPairs.map((bp) => bp.relic),
    ];

    final names = deadPairs
        .map((bp) =>
            '${bp.rat.namePtBr} (${state.playerById(bp.ownerId)?.name ?? "?"})')
        .join(', ');
    final msg = 'Morto(s): $names.';
    var s = state.copyWith(
      players: updatedPlayers,
      ratDiscard: newRatDiscard,
      relicDiscard: newRelicDiscard,
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    );

    // Gatilhos de morte: Eremita que morreu + Armadilheiros de oponentes do dono do rato morto!
    final triggered = <PendingRelicEffect>[];
    var seq = s.nextSeq;

    for (final p in _playersInPriorityOrder(s)) {
      if (p.eliminated) continue;
      // Eremitas pertencentes a `p` que morreram neste evento
      for (final dp in deadPairs) {
        if (dp.ownerId == p.id && dp.rat.kind == RatKind.hermit) {
          triggered.add(PendingRelicEffect(
            id: 'eff_${seq++}',
            sourcePairId: dp.id,
            ownerId: p.id,
            ratKind: RatKind.hermit,
            relicKind: dp.relic.kind,
            labelPtBr: 'Eremita morreu + ${dp.relic.namePtBr}',
            resolveEvenIfSourceGone: true,
          ));
        }
      }
      // Armadilheiros de `p` vivos em jogo para cada inimigo morto
      if (!ignoreTrapperTrigger) {
        for (final dp in deadPairs) {
          if (dp.ownerId == p.id) continue;
          for (final bp in p.boardPairs) {
            if (bp.rat.kind == RatKind.trapper) {
              triggered.add(PendingRelicEffect(
                id: 'eff_${seq++}',
                sourcePairId: bp.id,
                ownerId: p.id,
                ratKind: RatKind.trapper,
                relicKind: bp.relic.kind,
                labelPtBr: 'Armadilheiro + ${bp.relic.namePtBr} (inimigo morreu)',
              ));
            }
          }
        }
      }
    }

    return _insertTriggeredEffects(s.copyWith(nextSeq: seq), triggered);
  }

  RatsRelicsState _enqueueOnEnterPlay(
      RatsRelicsState state, BoardPair entered) {
    final triggered = <PendingRelicEffect>[];
    var seq = state.nextSeq;

    for (final p in _playersInPriorityOrder(state)) {
      if (p.eliminated) continue;

      // 1) Gatilho do próprio rato que entrou (Caçadora 1x, Rei 2x!)
      if (p.id == entered.ownerId) {
        if (entered.rat.kind == RatKind.huntress) {
          triggered.add(PendingRelicEffect(
            id: 'eff_${seq++}',
            sourcePairId: entered.id,
            ownerId: p.id,
            ratKind: RatKind.huntress,
            relicKind: entered.relic.kind,
            labelPtBr: 'Caçadora + ${entered.relic.namePtBr}',
          ));
        } else if (entered.rat.kind == RatKind.king) {
          // Regra do Rei: 2º efeito resolve mesmo que o Rei morra no 1º efeito!
          triggered.add(PendingRelicEffect(
            id: 'eff_${seq++}',
            sourcePairId: entered.id,
            ownerId: p.id,
            ratKind: RatKind.king,
            relicKind: entered.relic.kind,
            labelPtBr: 'Rei (1/2) + ${entered.relic.namePtBr}',
            resolveEvenIfSourceGone: true,
          ));
          triggered.add(PendingRelicEffect(
            id: 'eff_${seq++}',
            sourcePairId: entered.id,
            ownerId: p.id,
            ratKind: RatKind.king,
            relicKind: entered.relic.kind,
            labelPtBr: 'Rei (2/2) + ${entered.relic.namePtBr}',
            resolveEvenIfSourceGone: true,
          ));
        }
      }

      // 2) Outros ratos em jogo (Ladinos aliados & inimigos; Mercadores aliados se Berloque T)
      for (final bp in p.boardPairs) {
        if (bp.id == entered.id) continue;
        if (entered.rat.kind == RatKind.rogue && bp.rat.kind == RatKind.rogue) {
          triggered.add(PendingRelicEffect(
            id: 'eff_${seq++}',
            sourcePairId: bp.id,
            ownerId: p.id,
            ratKind: RatKind.rogue,
            relicKind: bp.relic.kind,
            labelPtBr: 'Ladino + ${bp.relic.namePtBr} (outro Ladino entrou)',
          ));
        }
        if (p.id == entered.ownerId &&
            entered.relic.type == RelicType.trinket &&
            bp.rat.kind == RatKind.merchant) {
          triggered.add(PendingRelicEffect(
            id: 'eff_${seq++}',
            sourcePairId: bp.id,
            ownerId: p.id,
            ratKind: RatKind.merchant,
            relicKind: bp.relic.kind,
            labelPtBr: 'Mercador + ${bp.relic.namePtBr} (Berloque entrou)',
          ));
        }
      }
    }

    return _insertTriggeredEffects(state.copyWith(nextSeq: seq), triggered);
  }

  /// Mantém prioridade do jogador ativo (e efeitos em cadeia do mesmo jogador antes de passar aos oponentes).
  RatsRelicsState _insertTriggeredEffects(
    RatsRelicsState state,
    List<PendingRelicEffect> newlyTriggered,
  ) {
    if (newlyTriggered.isEmpty) return state;
    final activeId = state.activePlayer?.id;
    final activeNew =
        newlyTriggered.where((e) => e.ownerId == activeId).toList();
    final otherNew =
        newlyTriggered.where((e) => e.ownerId != activeId).toList();

    final existingActive =
        state.effectQueue.where((e) => e.ownerId == activeId).toList();
    final existingOther =
        state.effectQueue.where((e) => e.ownerId != activeId).toList();

    // Regra 4.1 e 4.2: jogador ativo resolve todos os seus (incluindo cadeias) antes dos oponentes!
    return state.copyWith(
      effectQueue: [
        ...activeNew,
        ...existingActive,
        ...otherNew,
        ...existingOther,
      ],
    );
  }

  /// Avança a fila de efeitos até precisar de escolha humana, encerrar o jogo ou passar o turno.
  RatsRelicsState _advanceResolution(RatsRelicsState state) {
    var s = state;

    while (s.phase != RatsRelicsPhase.gameOver && s.pendingChoice == null) {
      if (s.chainDepth >= maxChainDepth) {
        s = s.copyWith(
          effectQueue: const [],
          logs: _appendLog(s.logs, 'Limite de cadeia atingido no turno.'),
        );
        break;
      }

      // Remove efeitos cujos donos foram eliminados ou cuja fonte morreu (quando não persiste)
      final validQueue = <PendingRelicEffect>[];
      for (final eff in s.effectQueue) {
        final owner = s.playerById(eff.ownerId);
        if (owner == null || owner.eliminated) continue;
        if (!eff.resolveEvenIfSourceGone &&
            !owner.boardPairs.any((bp) => bp.id == eff.sourcePairId)) {
          continue;
        }
        validQueue.add(eff);
      }
      s = s.copyWith(effectQueue: validQueue);

      if (s.effectQueue.isEmpty) {
        // Verifica gatilhos de FIM DE TURNO do Bobo da Corte (Jester) do jogador ativo!
        if (!s.endOfTurnTriggered) {
          final active = s.activePlayer;
          if (active != null && !active.eliminated) {
            final jesters = active.boardPairs
                .where((bp) => bp.rat.kind == RatKind.jester)
                .toList();
            if (jesters.isNotEmpty) {
              var seq = s.nextSeq;
              final jesterEffs = jesters
                  .map(
                    (bp) => PendingRelicEffect(
                      id: 'eff_${seq++}',
                      sourcePairId: bp.id,
                      ownerId: active.id,
                      ratKind: RatKind.jester,
                      relicKind: bp.relic.kind,
                      labelPtBr:
                          'Bobo da Corte + ${bp.relic.namePtBr} (fim do turno)',
                    ),
                  )
                  .toList();
              s = s.copyWith(
                endOfTurnTriggered: true,
                nextSeq: seq,
                effectQueue: jesterEffs,
              );
              continue;
            }
          }
          s = s.copyWith(endOfTurnTriggered: true);
        }

        // Tudo resolvido! Passa o turno em sentido horário para o próximo jogador vivo.
        return _passToNextTurn(s);
      }

      // Regra 4.4: se o mesmo jogador tem 2+ efeitos pendentes na frente (exceto Rei 1/2 e 2/2 idênticos), escolhe a ordem!
      final firstOwner = s.effectQueue.first.ownerId;
      final sameOwnerBlock = <PendingRelicEffect>[];
      for (final e in s.effectQueue) {
        if (e.ownerId == firstOwner) {
          sameOwnerBlock.add(e);
        } else {
          break;
        }
      }
      final distinctRelics =
          sameOwnerBlock.map((e) => '${e.sourcePairId}:${e.relicKind.name}').toSet();
      if (sameOwnerBlock.length > 1 && distinctRelics.length > 1) {
        return s.copyWith(
          phase: RatsRelicsPhase.waitingChoice,
          pendingChoice: RatsRelicsChoice(
            kind: RatsRelicsChoiceKind.chooseEffectOrder,
            chooserPlayerId: firstOwner,
            promptPtBr: 'Escolha qual efeito resolver primeiro:',
            eligibleEffectIds: sameOwnerBlock.map((e) => e.id).toList(),
          ),
        );
      }

      s = _executeNextEffectNow(s);
    }

    return s;
  }

  RatsRelicsState _executeNextEffectNow(RatsRelicsState state) {
    if (state.effectQueue.isEmpty) return state;
    final eff = state.effectQueue.first;
    final rest = state.effectQueue.sublist(1);
    var s = state.copyWith(
      effectQueue: rest,
      chainDepth: state.chainDepth + 1,
    );

    final owner = s.playerById(eff.ownerId);
    if (owner == null || owner.eliminated) return s;

    switch (eff.relicKind) {
      case RelicKind.coin:
        return s.copyWith(
          logs: _appendLog(s.logs, '${owner.name}: Moeda (nada acontece).'),
        );

      case RelicKind.crown:
        // Regra 6: verifica contagem APÓS resolução (7 ratos em 2P)
        if (owner.boardPairs.length >= 7) {
          return _declareWinner(
            s,
            owner.id,
            '${owner.name} ativou a COROA controlando ${owner.boardPairs.length} ratos!',
          );
        }
        return s.copyWith(
          logs: _appendLog(
            s.logs,
            '${owner.name} ativou Coroa (${owner.boardPairs.length}/7 ratos).',
          ),
        );

      case RelicKind.scepter:
        // Modo 3P: 6 ratos!
        if (owner.boardPairs.length >= 6) {
          return _declareWinner(
            s,
            owner.id,
            '${owner.name} ativou o CETRO controlando ${owner.boardPairs.length} ratos!',
          );
        }
        return s.copyWith(
          logs: _appendLog(
            s.logs,
            '${owner.name} ativou Cetro (${owner.boardPairs.length}/6 ratos).',
          ),
        );

      case RelicKind.scythe:
        final weaponCount = owner.boardPairs
            .where((bp) => bp.relic.type == RelicType.weapon)
            .length;
        if (weaponCount >= 4) {
          return _declareWinner(
            s,
            owner.id,
            '${owner.name} ativou a FOICE controlando $weaponCount Armas (W)!',
          );
        }
        return s.copyWith(
          logs: _appendLog(
            s.logs,
            '${owner.name} ativou Foice ($weaponCount/4 Armas).',
          ),
        );

      case RelicKind.lantern:
        final cards = owner.handRats.length + owner.handRelics.length;
        if (cards >= 10) {
          return _declareWinner(
            s,
            owner.id,
            '${owner.name} ativou a LANTERNA segurando 10 cartas na mão!',
          );
        }
        return s.copyWith(
          logs: _appendLog(
            s.logs,
            '${owner.name} ativou Lanterna ($cards/10 cartas na mão).',
          ),
        );

      case RelicKind.mirror:
        return _handleMirrorLoss(s, owner.id);

      case RelicKind.scroll:
        return _performDrawPair(
          s,
          owner.id,
          logPrefix: '${owner.name} (Pergaminho) comprou',
        );

      case RelicKind.bow:
        final targets = s.allBoardPairs
            .where((bp) => bp.relic.type == RelicType.trinket)
            .map((bp) => bp.id)
            .toList();
        if (targets.isEmpty) {
          return s.copyWith(
            logs: _appendLog(
                s.logs, '${owner.name} ativou Arco (sem alvos com Berloque).'),
          );
        }
        return s.copyWith(
          phase: RatsRelicsPhase.waitingChoice,
          pendingChoice: RatsRelicsChoice(
            kind: RatsRelicsChoiceKind.killTarget,
            chooserPlayerId: owner.id,
            promptPtBr: 'Arco: você pode matar 1 rato segurando Berloque (T).',
            optional: true,
            maxSelect: 1,
            eligiblePairIds: targets,
            sourceRelicKind: RelicKind.bow,
          ),
        );

      case RelicKind.sword:
        final targets = s.allBoardPairs
            .where((bp) => bp.relic.type == RelicType.weapon)
            .map((bp) => bp.id)
            .toList();
        if (targets.isEmpty) {
          return s.copyWith(
            logs: _appendLog(
                s.logs, '${owner.name} ativou Espada (sem alvos com Arma).'),
          );
        }
        return s.copyWith(
          phase: RatsRelicsPhase.waitingChoice,
          pendingChoice: RatsRelicsChoice(
            kind: RatsRelicsChoiceKind.killTarget,
            chooserPlayerId: owner.id,
            promptPtBr: 'Espada: você pode matar 1 rato segurando Arma (W).',
            optional: true,
            maxSelect: 1,
            eligiblePairIds: targets,
            sourceRelicKind: RelicKind.sword,
          ),
        );

      case RelicKind.dagger:
        final targets = s.allBoardPairs.map((bp) => bp.id).toList();
        if (targets.isEmpty) return s;
        return s.copyWith(
          phase: RatsRelicsPhase.waitingChoice,
          pendingChoice: RatsRelicsChoice(
            kind: RatsRelicsChoiceKind.killTarget,
            chooserPlayerId: owner.id,
            promptPtBr: 'Adaga (obrigatório): escolha 1 rato em jogo para matar.',
            optional: false,
            maxSelect: 1,
            eligiblePairIds: targets,
            sourceRelicKind: RelicKind.dagger,
          ),
        );

      case RelicKind.axe:
        final targets = s.allBoardPairs.map((bp) => bp.id).toList();
        if (targets.isEmpty) return s;
        final count = min(2, targets.length);
        return s.copyWith(
          phase: RatsRelicsPhase.waitingChoice,
          pendingChoice: RatsRelicsChoice(
            kind: RatsRelicsChoiceKind.killTarget,
            chooserPlayerId: owner.id,
            promptPtBr:
                'Machado (obrigatório): escolha $count rato(s) em jogo para matar.',
            optional: false,
            maxSelect: count,
            eligiblePairIds: targets,
            sourceRelicKind: RelicKind.axe,
          ),
        );

      case RelicKind.amulet:
        final targets = s.allBoardPairs.map((bp) => bp.id).toList();
        if (targets.isEmpty) return s;
        return s.copyWith(
          phase: RatsRelicsPhase.waitingChoice,
          pendingChoice: RatsRelicsChoice(
            kind: RatsRelicsChoiceKind.amuletTarget,
            chooserPlayerId: owner.id,
            promptPtBr:
                'Amuleto: escolha 1 rato em jogo para devolver ao topo dos baralhos.',
            optional: false,
            maxSelect: 1,
            eligiblePairIds: targets,
            sourceRelicKind: RelicKind.amulet,
          ),
        );

      case RelicKind.lute:
        final allies = owner.boardPairs;
        final enemies =
            s.allBoardPairs.where((bp) => bp.ownerId != owner.id).toList();
        if (allies.isEmpty || enemies.isEmpty) {
          return s.copyWith(
            logs: _appendLog(
                s.logs, '${owner.name} ativou Alaúde (sem aliado e inimigo para trocar).'),
          );
        }
        return s.copyWith(
          phase: RatsRelicsPhase.waitingChoice,
          pendingChoice: RatsRelicsChoice(
            kind: RatsRelicsChoiceKind.luteSwap,
            chooserPlayerId: owner.id,
            promptPtBr:
                'Alaúde: escolha 1 Aliado seu e 1 Inimigo para trocarem de lado.',
            optional: false,
            maxSelect: 2,
            eligiblePairIds: [
              ...allies.map((e) => e.id),
              ...enemies.map((e) => e.id),
            ],
            sourceRelicKind: RelicKind.lute,
          ),
        );

      case RelicKind.bell:
        return _putPairIntoPlayIgnoringCondition(s, owner.id, fromDiscard: false);

      case RelicKind.bone:
        return _putPairIntoPlayIgnoringCondition(s, owner.id, fromDiscard: true);

      case RelicKind.key:
        final playableRats =
            owner.handRats.where((r) => canPlayRat(owner, r)).toList();
        if (playableRats.isEmpty || owner.handRelics.isEmpty) {
          return s.copyWith(
            logs: _appendLog(
                s.logs, '${owner.name} ativou Chave (sem par jogável na mão).'),
          );
        }
        return s.copyWith(
          phase: RatsRelicsPhase.waitingChoice,
          pendingChoice: RatsRelicsChoice(
            kind: RatsRelicsChoiceKind.keyPlayPair,
            chooserPlayerId: owner.id,
            promptPtBr:
                'Chave: você pode jogar 1 par [Rato+Relíquia] da mão agora (ou pular).',
            optional: true,
            maxSelect: 1,
            sourceRelicKind: RelicKind.key,
          ),
        );
    }
  }

  /// Sino (topo dos baralhos) e Osso (topo dos descartes): entram em jogo ignorando condição, MAS ativam entrada em jogo!
  RatsRelicsState _putPairIntoPlayIgnoringCondition(
    RatsRelicsState state,
    String ownerId, {
    required bool fromDiscard,
  }) {
    final pIdx = state.players.indexWhere((p) => p.id == ownerId);
    if (pIdx < 0 || state.players[pIdx].eliminated) return state;

    var rDeck = List<RatCard>.from(state.ratDeck);
    var relDeck = List<RelicCard>.from(state.relicDeck);
    var rDisc = List<RatCard>.from(state.ratDiscard);
    var relDisc = List<RelicCard>.from(state.relicDiscard);

    RatCard? rat;
    RelicCard? relic;

    if (fromDiscard) {
      if (rDisc.isEmpty || relDisc.isEmpty) {
        return state.copyWith(
          logs: _appendLog(
            state.logs,
            '${state.players[pIdx].name} ativou Osso (descartes vazios).',
          ),
        );
      }
      rat = rDisc.removeLast();
      relic = relDisc.removeLast();
    } else {
      if (rDeck.isEmpty && rDisc.isNotEmpty) {
        rDeck = List<RatCard>.from(rDisc)..shuffle(_rng);
        rDisc = [];
      }
      if (relDeck.isEmpty && relDisc.isNotEmpty) {
        relDeck = List<RelicCard>.from(relDisc)..shuffle(_rng);
        relDisc = [];
      }
      if (rDeck.isEmpty || relDeck.isEmpty) return state;
      rat = rDeck.removeAt(0);
      relic = relDeck.removeAt(0);
    }

    final newPair = BoardPair(
      id: 'pair_${state.nextSeq}',
      rat: rat,
      relic: relic,
      ownerId: ownerId,
    );

    final updatedPlayers = List<RatsRelicsPlayer>.from(state.players);
    updatedPlayers[pIdx] = updatedPlayers[pIdx].copyWith(
      boardPairs: [...updatedPlayers[pIdx].boardPairs, newPair],
    );

    final srcName = fromDiscard ? 'Osso (descarte)' : 'Sino (topo do baralho)';
    final msg =
        '${updatedPlayers[pIdx].name} trouxe ${rat.namePtBr} + ${relic.namePtBr} direto para o jogo via $srcName!';
    final next = state.copyWith(
      ratDeck: rDeck,
      relicDeck: relDeck,
      ratDiscard: rDisc,
      relicDiscard: relDisc,
      players: updatedPlayers,
      nextSeq: state.nextSeq + 1,
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    );
    return _enqueueOnEnterPlay(next, newPair);
  }

  RatsRelicsState _handleMirrorLoss(RatsRelicsState state, String loserId) {
    final loser = state.playerById(loserId);
    if (loser == null) return state;

    final aliveOthers = state.players
        .where((p) => !p.eliminated && p.id != loserId)
        .toList();

    // Em 2P (ou só restou 1 vivo): o sobrevivente vence imediatamente!
    if (aliveOthers.length <= 1) {
      final winner = aliveOthers.isNotEmpty ? aliveOthers.first : null;
      return _declareWinner(
        state,
        winner?.id ?? '',
        '${loser.name} ativou o ESPELHO e perdeu! Vitória de ${winner?.name ?? "Oponente"}!',
      );
    }

    // Modo 3P: elimina o perdedor, descarta mão + tabuleiro SEM disparar Armadilheiro (Trapper), e o jogo continua!
    final discardedRats = [
      ...state.ratDiscard,
      ...loser.handRats,
      ...loser.boardPairs.map((bp) => bp.rat),
    ];
    final discardedRelics = [
      ...state.relicDiscard,
      ...loser.handRelics,
      ...loser.boardPairs.map((bp) => bp.relic),
    ];

    final updatedPlayers = state.players
        .map(
          (p) => p.id == loserId
              ? p.copyWith(
                  eliminated: true,
                  handRats: const [],
                  handRelics: const [],
                  boardPairs: const [],
                )
              : p,
        )
        .toList();

    final msg =
        '${loser.name} ativou o ESPELHO e foi eliminado! Suas cartas foram descartadas (sem ativar Armadilheiro). O duelo continua entre os sobreviventes!';
    return state.copyWith(
      players: updatedPlayers,
      ratDiscard: discardedRats,
      relicDiscard: discardedRelics,
      effectQueue:
          state.effectQueue.where((e) => e.ownerId != loserId).toList(),
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    );
  }

  RatsRelicsState _declareWinner(
      RatsRelicsState state, String winnerId, String reason) {
    return state.copyWith(
      phase: RatsRelicsPhase.gameOver,
      winnerId: winnerId,
      isDraw: false,
      endReason: reason,
      effectQueue: const [],
      clearPendingChoice: true,
      lastAnnouncement: 'VITÓRIA! $reason',
      logs: _appendLog(state.logs, 'FIM DE JOGO: $reason'),
    );
  }

  RatsRelicsState _passToNextTurn(RatsRelicsState state) {
    final alive = state.players.where((p) => !p.eliminated).toList();
    if (alive.length == 1) {
      return _declareWinner(
        state,
        alive.first.id,
        '${alive.first.name} é o último clã sobrevivente nas ruínas!',
      );
    }

    int nextIdx = state.activePlayerIndex;
    for (int step = 1; step <= state.players.length; step++) {
      final candidate = (state.activePlayerIndex + step) % state.players.length;
      if (!state.players[candidate].eliminated) {
        nextIdx = candidate;
        break;
      }
    }

    final nextState = state.copyWith(
      phase: RatsRelicsPhase.playerTurn,
      activePlayerIndex: nextIdx,
      turnNumber: state.turnNumber + 1,
      endOfTurnTriggered: false,
      chainDepth: 0,
      clearPendingChoice: true,
    );
    return _checkRareDrawAtTurnStart(nextState);
  }

  /// Regra de empate raro: 5 ratos na mão e NENHUM pode ser jogado -> empate imediato!
  RatsRelicsState _checkRareDrawAtTurnStart(RatsRelicsState state) {
    if (state.phase != RatsRelicsPhase.playerTurn) return state;
    final active = state.activePlayer;
    if (active == null || active.eliminated) return state;

    if (active.handRats.length >= maxHandPairs &&
        active.handRats.every((r) => !canPlayRat(active, r))) {
      final reason =
          'EMPATE RARO! ${active.name} ficou com 5 ratos injogáveis na mão (mão cheia) e revelou a mão.';
      return state.copyWith(
        phase: RatsRelicsPhase.gameOver,
        clearWinner: true,
        isDraw: true,
        endReason: reason,
        lastAnnouncement: reason,
        logs: _appendLog(state.logs, reason),
      );
    }
    return state;
  }

  List<RatsRelicsPlayer> _playersInPriorityOrder(RatsRelicsState state) {
    final list = <RatsRelicsPlayer>[];
    for (int i = 0; i < state.players.length; i++) {
      list.add(state.players[(state.activePlayerIndex + i) % state.players.length]);
    }
    return list;
  }

  // ==================== BOTS INTELIGENTES (2P E 3P) ====================

  RatsRelicsState? stepBotIfNeeded(RatsRelicsState state) {
    if (state.phase == RatsRelicsPhase.gameOver ||
        state.phase == RatsRelicsPhase.lobby) {
      return null;
    }

    // 1) Bot precisa responder a uma escolha pendente
    if (state.phase == RatsRelicsPhase.waitingChoice &&
        state.pendingChoice != null) {
      final choice = state.pendingChoice!;
      final bot = state.playerById(choice.chooserPlayerId);
      if (bot == null || !bot.isBot) return null;

      switch (choice.kind) {
        case RatsRelicsChoiceKind.chooseEffectOrder:
          return resolveChoice(
            state,
            bot.id,
            selectedEffectId: choice.eligibleEffectIds.first,
          ).state;

        case RatsRelicsChoiceKind.killTarget:
          final enemyIds = choice.eligiblePairIds
              .where((id) => state.pairById(id)?.ownerId != bot.id)
              .toList();
          final allyIds = choice.eligiblePairIds
              .where((id) => state.pairById(id)?.ownerId == bot.id)
              .toList();
          if (choice.optional && enemyIds.isEmpty) {
            return resolveChoice(state, bot.id, skip: true).state;
          }
          final needed = min(choice.maxSelect, choice.eligiblePairIds.length);
          final picked = [...enemyIds, ...allyIds].take(needed).toList();
          return resolveChoice(state, bot.id, selectedPairIds: picked).state;

        case RatsRelicsChoiceKind.amuletTarget:
          final enemyIds = choice.eligiblePairIds
              .where((id) => state.pairById(id)?.ownerId != bot.id)
              .toList();
          final pick =
              enemyIds.isNotEmpty ? enemyIds.first : choice.eligiblePairIds.first;
          return resolveChoice(state, bot.id, selectedPairIds: [pick]).state;

        case RatsRelicsChoiceKind.luteSwap:
          final myAllies = bot.boardPairs;
          final enemies =
              state.allBoardPairs.where((bp) => bp.ownerId != bot.id).toList();
          if (myAllies.isEmpty || enemies.isEmpty) return null;
          return resolveChoice(
            state,
            bot.id,
            selectedPairIds: [myAllies.first.id, enemies.first.id],
          ).state;

        case RatsRelicsChoiceKind.keyPlayPair:
          final move = _pickBestPairForBot(bot);
          if (move == null) {
            return resolveChoice(state, bot.id, skip: true).state;
          }
          return resolveChoice(
            state,
            bot.id,
            playRatId: move.ratId,
            playRelicId: move.relicId,
            sacrificePairIds: move.sacrificeIds,
            discardRatId: move.discardRatId,
            discardRelicId: move.discardRelicId,
          ).state;
      }
    }

    // 2) Turno normal de um Bot
    if (state.phase == RatsRelicsPhase.playerTurn) {
      final bot = state.activePlayer;
      if (bot == null || !bot.isBot) return null;

      final move = _pickBestPairForBot(bot);
      final canDraw = bot.handRats.length < maxHandPairs &&
          bot.handRelics.length < maxHandPairs;

      // Se tem bom par jogável (e não é só Mirror suicida), joga; se mão pequena, às vezes compra
      if (move != null && (!canDraw || bot.handRats.length >= 2)) {
        final res = playPairAction(
          state,
          bot.id,
          ratId: move.ratId,
          relicId: move.relicId,
          sacrificePairIds: move.sacrificeIds,
          discardRatId: move.discardRatId,
          discardRelicId: move.discardRelicId,
        );
        if (res.isOk) return res.state;
      }

      if (canDraw) {
        final res = drawPairAction(state, bot.id);
        if (res.isOk) return res.state;
      }

      if (move != null) {
        final res = playPairAction(
          state,
          bot.id,
          ratId: move.ratId,
          relicId: move.relicId,
          sacrificePairIds: move.sacrificeIds,
          discardRatId: move.discardRatId,
          discardRelicId: move.discardRelicId,
        );
        if (res.isOk) return res.state;
      }
    }

    return null;
  }

  _BotPlayMove? _pickBestPairForBot(RatsRelicsPlayer bot) {
    final playableRats = bot.handRats.where((r) => canPlayRat(bot, r)).toList();
    if (playableRats.isEmpty || bot.handRelics.isEmpty) return null;

    // Evita jogar Mirror com Huntress/King se houver outra relíquia
    final safeRelics =
        bot.handRelics.where((r) => r.kind != RelicKind.mirror).toList();
    final relicPool = safeRelics.isNotEmpty ? safeRelics : bot.handRelics;

    // Prefere jogar cartas sem sacrifício primeiro para crescer o tabuleiro
    playableRats.sort(
      (a, b) => requiredSacrifices(a.kind).compareTo(requiredSacrifices(b.kind)),
    );
    final chosenRat = playableRats.first;

    // Se for Mirror inevitável, tenta parear com Eremita/Ladino ao invés de Caçadora!
    RelicCard chosenRelic = relicPool.first;
    for (final rel in relicPool) {
      if (rel.kind == RelicKind.scroll ||
          rel.kind == RelicKind.key ||
          rel.kind == RelicKind.bow ||
          rel.kind == RelicKind.sword ||
          rel.kind == RelicKind.dagger ||
          rel.kind == RelicKind.axe ||
          rel.kind == RelicKind.bell) {
        chosenRelic = rel;
        break;
      }
    }

    final sacNeed = requiredSacrifices(chosenRat.kind);
    final sacIds = sacNeed > 0
        ? bot.boardPairs.take(sacNeed).map((bp) => bp.id).toList()
        : const <String>[];

    String? discRat;
    String? discRel;
    if (requiresHandDiscard(chosenRat.kind)) {
      final otherRats = bot.handRats.where((r) => r.id != chosenRat.id).toList();
      final otherRels =
          bot.handRelics.where((r) => r.id != chosenRelic.id).toList();
      if (otherRats.isEmpty || otherRels.isEmpty) return null;
      discRat = otherRats.first.id;
      discRel = otherRels.first.id;
    }

    return _BotPlayMove(
      ratId: chosenRat.id,
      relicId: chosenRelic.id,
      sacrificeIds: sacIds,
      discardRatId: discRat,
      discardRelicId: discRel,
    );
  }

  List<String> _appendLog(List<String> logs, String entry) {
    final next = [...logs, entry];
    if (next.length > 80) return next.sublist(next.length - 80);
    return next;
  }
}

class _BotPlayMove {
  final String ratId;
  final String relicId;
  final List<String> sacrificeIds;
  final String? discardRatId;
  final String? discardRelicId;

  const _BotPlayMove({
    required this.ratId,
    required this.relicId,
    required this.sacrificeIds,
    this.discardRatId,
    this.discardRelicId,
  });
}
