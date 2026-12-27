import 'dart:math';

import '../models/the_mind_models.dart';

class TheMindEngineResult {
  final TheMindState state;
  final String? error;

  const TheMindEngineResult(this.state, {this.error});
  bool get isOk => error == null;
}

class TheMindEngine {
  static const int minPlayers = 2;
  static const int maxPlayers = 12;

  final Random _rng;

  TheMindEngine({Random? random}) : _rng = random ?? Random();

  static ({int lives, int shurikens, int maxLevel}) setupConfigForPlayers(
    int playerCount,
  ) {
    if (playerCount <= 2) {
      return (lives: 2, shurikens: 1, maxLevel: 12);
    }
    if (playerCount == 3) {
      return (lives: 3, shurikens: 1, maxLevel: 10);
    }
    return (lives: 4, shurikens: 1, maxLevel: 8);
  }

  TheMindState createLobby({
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
    final cfg = setupConfigForPlayers(clamped);
    return TheMindState(
      roomCode: roomCode,
      roomName: roomName.trim().isEmpty ? 'Sala The Mind' : roomName.trim(),
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: clamped,
      phase: TheMindPhase.lobby,
      currentLevel: 0,
      maxLevel: cfg.maxLevel,
      lives: cfg.lives,
      shurikens: cfg.shurikens,
      tablePile: const [],
      discardPile: const [],
      players: [
        TheMindPlayer(
          id: hostId,
          name: hostName.trim().isEmpty ? 'Mente 1' : hostName.trim(),
          isHost: true,
        ),
      ],
      lastAnnouncement:
          'Sala The Mind criada! Aguardando $clamped mentes conectadas no Wi-Fi.',
      logs: ['Sala The Mind "$roomName" criada para $clamped jogadores.'],
    );
  }

  TheMindEngineResult updateTargetPlayerCount(TheMindState state, int count) {
    if (state.phase != TheMindPhase.lobby) {
      return TheMindEngineResult(state, error: 'A partida já começou.');
    }
    final clamped = count.clamp(minPlayers, maxPlayers);
    if (clamped < state.players.length) {
      return TheMindEngineResult(
        state,
        error: 'Já existem ${state.players.length} jogadores na sala.',
      );
    }
    final cfg = setupConfigForPlayers(clamped);
    return TheMindEngineResult(
      state.copyWith(
        targetPlayerCount: clamped,
        maxLevel: cfg.maxLevel,
        lives: cfg.lives,
        shurikens: cfg.shurikens,
      ),
    );
  }

  TheMindEngineResult addPlayer(
    TheMindState state, {
    required String playerId,
    required String name,
    bool isBot = false,
  }) {
    if (state.phase != TheMindPhase.lobby) {
      return TheMindEngineResult(state, error: 'A partida já está em andamento.');
    }
    if (state.players.any((p) => p.id == playerId)) {
      return TheMindEngineResult(state);
    }
    if (state.players.length >= state.targetPlayerCount) {
      return TheMindEngineResult(
        state,
        error: 'Sala cheia (${state.targetPlayerCount} jogadores).',
      );
    }
    final cleanName = name.trim().isEmpty
        ? 'Mente ${state.players.length + 1}'
        : name.trim();
    return TheMindEngineResult(
      state.copyWith(
        players: [
          ...state.players,
          TheMindPlayer(id: playerId, name: cleanName, isBot: isBot),
        ],
        logs: _appendLog(state.logs, '$cleanName conectou-se à equipe.'),
      ),
    );
  }

  TheMindEngineResult removePlayer(TheMindState state, String playerId) {
    if (state.phase != TheMindPhase.lobby) {
      return TheMindEngineResult(state, error: 'Não é possível remover agora.');
    }
    final target = state.playerById(playerId);
    if (target == null || target.isHost) {
      return TheMindEngineResult(state, error: 'Não é possível remover o host.');
    }
    return TheMindEngineResult(
      state.copyWith(
        players: state.players.where((p) => p.id != playerId).toList(),
        logs: _appendLog(state.logs, '${target.name} saiu da equipe.'),
      ),
    );
  }

  TheMindEngineResult toggleMute(
    TheMindState state,
    String playerId,
    bool muted,
  ) {
    return TheMindEngineResult(
      state.copyWith(
        players: state.players
            .map((p) => p.id == playerId ? p.copyWith(isMuted: muted) : p)
            .toList(),
      ),
    );
  }

  TheMindEngineResult resetToLobby(TheMindState state) {
    final cfg = setupConfigForPlayers(state.players.length);
    return TheMindEngineResult(
      state.copyWith(
        phase: TheMindPhase.lobby,
        currentLevel: 0,
        maxLevel: cfg.maxLevel,
        lives: cfg.lives,
        shurikens: cfg.shurikens,
        tablePile: const [],
        discardPile: const [],
        clearShurikenRequester: true,
        clearMistakeAlert: true,
        clearRewardMessage: true,
        players: state.players
            .map(
              (p) => p.copyWith(
                hand: const [],
                handCount: 0,
                isReady: false,
                clearShurikenVote: true,
              ),
            )
            .toList(),
        lastAnnouncement: 'Equipe pronta no lobby para tentar novamente!',
        logs: _appendLog(state.logs, 'Sala reiniciada para o lobby.'),
      ),
    );
  }

  // ==================== SETUP E DISTRIBUIÇÃO POR NÍVEL ====================

  TheMindEngineResult startGame(TheMindState state, {int? nowMs}) {
    if (state.phase != TheMindPhase.lobby) {
      return TheMindEngineResult(state, error: 'A partida já começou.');
    }
    if (state.players.length < minPlayers ||
        state.players.length > maxPlayers) {
      return TheMindEngineResult(
        state,
        error: 'The Mind exige entre $minPlayers e $maxPlayers jogadores.',
      );
    }

    final cfg = setupConfigForPlayers(state.players.length);
    final base = state.copyWith(
      currentLevel: 0,
      maxLevel: cfg.maxLevel,
      lives: cfg.lives,
      shurikens: cfg.shurikens,
      clearMistakeAlert: true,
      clearRewardMessage: true,
      clearShurikenRequester: true,
    );
    return TheMindEngineResult(_dealLevel(base, level: 1, nowMs: nowMs));
  }

  TheMindEngineResult advanceToNextLevel(TheMindState state, {int? nowMs}) {
    if (state.phase != TheMindPhase.levelClear) {
      return TheMindEngineResult(state, error: 'O nível atual ainda não acabou.');
    }
    if (state.currentLevel >= state.maxLevel) {
      return TheMindEngineResult(
        state.copyWith(
          phase: TheMindPhase.victory,
          lastAnnouncement:
              'VITÓRIA MENTAL! A equipe completou todos os ${state.maxLevel} níveis!',
        ),
      );
    }
    return TheMindEngineResult(
      _dealLevel(state, level: state.currentLevel + 1, nowMs: nowMs),
    );
  }

  TheMindState _dealLevel(
    TheMindState state, {
    required int level,
    int? nowMs,
  }) {
    final deck = List<int>.generate(100, (i) => i + 1)..shuffle(_rng);
    final dealtPlayers = <TheMindPlayer>[];
    int cursor = 0;

    for (final p in state.players) {
      final hand = deck.sublist(cursor, cursor + level)..sort();
      cursor += level;
      dealtPlayers.add(
        p.copyWith(
          hand: hand,
          handCount: hand.length,
          isReady: false,
          clearShurikenVote: true,
        ),
      );
    }

    return state.copyWith(
      phase: TheMindPhase.syncCheck,
      currentLevel: level,
      tablePile: const [],
      discardPile: const [],
      players: dealtPlayers,
      clearShurikenRequester: true,
      clearMistakeAlert: true,
      clearRewardMessage: true,
      dealAnimSeq: state.dealAnimSeq + 1,
      lastRealtimeEventMs: nowMs ?? DateTime.now().millisecondsSinceEpoch,
      lastAnnouncement:
          'Nível $level/${state.maxLevel}: $level carta(s) distribuída(s) cada! Toquem em "Pronto / Concentrar" para sincronizar.',
      logs: _appendLog(
        state.logs,
        'Nível $level/${state.maxLevel} iniciado ($level carta(s) por jogador).',
      ),
    );
  }

  // ==================== FASE: SYNC_CHECK (CONCENTRAÇÃO) ====================

  TheMindEngineResult setReady(
    TheMindState state,
    String playerId, {
    bool ready = true,
    int? nowMs,
  }) {
    if (state.phase != TheMindPhase.syncCheck) {
      return TheMindEngineResult(state, error: 'Não está na fase de concentração.');
    }
    final idx = state.players.indexWhere((p) => p.id == playerId);
    if (idx < 0) {
      return TheMindEngineResult(state, error: 'Jogador não encontrado.');
    }

    final updatedPlayers = List<TheMindPlayer>.from(state.players);
    updatedPlayers[idx] = updatedPlayers[idx].copyWith(isReady: ready);

    // Regra oficial: aguarda todos os jogadores que têm cartas na mão ficarem prontos
    final playersWithCards = updatedPlayers.where((p) => p.hand.isNotEmpty);
    final allReady = playersWithCards.isNotEmpty &&
        playersWithCards.every((p) => p.isReady);

    if (!allReady) {
      final waiting =
          playersWithCards.where((p) => !p.isReady).length;
      return TheMindEngineResult(
        state.copyWith(
          players: updatedPlayers,
          lastAnnouncement:
              'Sincronizando mentes... faltam $waiting jogador(es) clicarem em Pronto!',
        ),
      );
    }

    return TheMindEngineResult(
      state.copyWith(
        phase: TheMindPhase.realtimePlay,
        players: updatedPlayers,
        clearMistakeAlert: true,
        lastRealtimeEventMs: nowMs ?? DateTime.now().millisecondsSinceEpoch,
        lastAnnouncement:
            'SINCRONIZADOS! Joguem em tempo real do menor para o maior — SILÊNCIO TOTAL!',
        logs: _appendLog(
          state.logs,
          'Equipe sincronizada! Nível ${state.currentLevel} em tempo real.',
        ),
      ),
    );
  }

  // ==================== FASE: REALTIME_PLAY (SEM TURNOS) ====================

  /// Qualquer jogador pode jogar sua MENOR carta a qualquer momento!
  TheMindEngineResult playLowestCard(
    TheMindState state,
    String playerId, {
    int? nowMs,
  }) {
    if (state.phase != TheMindPhase.realtimePlay) {
      return TheMindEngineResult(
        state,
        error: 'Aguarde a equipe sincronizar antes de jogar cartas!',
      );
    }
    final idx = state.players.indexWhere((p) => p.id == playerId);
    if (idx < 0) {
      return TheMindEngineResult(state, error: 'Jogador não encontrado.');
    }
    final actor = state.players[idx];
    if (actor.hand.isEmpty) {
      return TheMindEngineResult(state, error: 'Você já jogou todas as suas cartas!');
    }

    // Sempre remove a MENOR carta da mão do jogador (mão sempre ordenada)
    final sortedActorHand = List<int>.from(actor.hand)..sort();
    final playedNumber = sortedActorHand.removeAt(0);

    final updatedPlayers = List<TheMindPlayer>.from(state.players);
    updatedPlayers[idx] = actor.copyWith(hand: sortedActorHand);

    final nextTablePile = [
      ...state.tablePile,
      TheMindPlayedCard(
        cardNumber: playedNumber,
        playerId: actor.id,
        playerName: actor.name,
      ),
    ];

    // Verificação IMEDIATA de erro: existe alguma carta < playedNumber em qualquer mão?
    final missedEntries = <TheMindDiscardedEntry>[];
    for (int i = 0; i < updatedPlayers.length; i++) {
      final p = updatedPlayers[i];
      final lower = p.hand.where((c) => c < playedNumber).toList();
      if (lower.isNotEmpty) {
        for (final missed in lower) {
          missedEntries.add(
            TheMindDiscardedEntry(
              cardNumber: missed,
              playerId: p.id,
              playerName: p.name,
              reason: 'mistake',
            ),
          );
        }
        final kept = p.hand.where((c) => c >= playedNumber).toList();
        updatedPlayers[i] = p.copyWith(hand: kept);
      }
    }

    final eventTime = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final nextDiscard = [...state.discardPile, ...missedEntries];

    if (missedEntries.isNotEmpty) {
      final nextLives = max(0, state.lives - 1);
      final missedDesc = missedEntries
          .map((e) => '${e.cardNumber} (${e.playerName})')
          .join(', ');
      final alertMsg =
          'ERRO! ${actor.name} jogou $playedNumber, mas havia carta(s) menor(es): $missedDesc. Equipe perdeu -1 Vida ($nextLives restante(s))!';

      // Derrota imediata se vidas == 0
      if (nextLives <= 0) {
        return TheMindEngineResult(
          state.copyWith(
            phase: TheMindPhase.defeat,
            lives: 0,
            tablePile: nextTablePile,
            discardPile: nextDiscard,
            players: updatedPlayers,
            playAnimSeq: state.playAnimSeq + 1,
            lastRealtimeEventMs: eventTime,
            lastMistakeAlert: alertMsg,
            lastAnnouncement: 'DERROTA! As vidas chegaram a 0 no Nível ${state.currentLevel}.',
            logs: _appendLog(state.logs, alertMsg),
          ),
        );
      }

      // Se após descartar todas as cartas menores não sobrou nenhuma carta nas mãos -> Nível concluído!
      final totalLeft =
          updatedPlayers.fold<int>(0, (sum, p) => sum + p.hand.length);
      if (totalLeft == 0) {
        return TheMindEngineResult(
          _completeLevel(
            state.copyWith(
              lives: nextLives,
              tablePile: nextTablePile,
              discardPile: nextDiscard,
              players: updatedPlayers,
              playAnimSeq: state.playAnimSeq + 1,
              lastRealtimeEventMs: eventTime,
              lastMistakeAlert: alertMsg,
              logs: _appendLog(state.logs, alertMsg),
            ),
          ),
        );
      }

      // Pausa e volta para SYNC_CHECK para reconcentração!
      final resetReadyPlayers =
          updatedPlayers.map((p) => p.copyWith(isReady: false)).toList();
      return TheMindEngineResult(
        state.copyWith(
          phase: TheMindPhase.syncCheck,
          lives: nextLives,
          tablePile: nextTablePile,
          discardPile: nextDiscard,
          players: resetReadyPlayers,
          playAnimSeq: state.playAnimSeq + 1,
          lastRealtimeEventMs: eventTime,
          lastMistakeAlert: alertMsg,
          lastAnnouncement:
              '$alertMsg Reconcentrem-se clicando em "Pronto" para continuar!',
          logs: _appendLog(state.logs, alertMsg),
        ),
      );
    }

    // Jogada perfeita (em ordem crescente)!
    final okLog = '${actor.name} jogou $playedNumber na mesa!';
    final nextState = state.copyWith(
      tablePile: nextTablePile,
      players: updatedPlayers,
      playAnimSeq: state.playAnimSeq + 1,
      lastRealtimeEventMs: eventTime,
      clearMistakeAlert: true,
      lastAnnouncement: okLog,
      logs: _appendLog(state.logs, okLog),
    );

    final totalLeft =
        updatedPlayers.fold<int>(0, (sum, p) => sum + p.hand.length);
    if (totalLeft == 0) {
      return TheMindEngineResult(_completeLevel(nextState));
    }

    return TheMindEngineResult(nextState);
  }

  // ==================== PODER ESPECIAL: ESTRELA NINJA (SHURIKEN) ====================

  TheMindEngineResult requestShuriken(TheMindState state, String playerId) {
    if (state.phase != TheMindPhase.realtimePlay) {
      return TheMindEngineResult(
        state,
        error: 'A Estrela Ninja só pode ser pedida durante o jogo em tempo real.',
      );
    }
    if (state.shurikens <= 0) {
      return TheMindEngineResult(
        state,
        error: 'A equipe não possui mais Estrelas Ninjas disponíveis!',
      );
    }
    final requester = state.playerById(playerId);
    if (requester == null) {
      return TheMindEngineResult(state, error: 'Jogador não encontrado.');
    }

    final votingPlayers = state.players
        .map(
          (p) => p.copyWith(
            shurikenVote: p.id == playerId ? true : null,
            clearShurikenVote: p.id != playerId,
          ),
        )
        .toList();

    return TheMindEngineResult(
      state.copyWith(
        phase: TheMindPhase.shurikenVote,
        shurikenRequesterId: playerId,
        players: votingPlayers,
        lastAnnouncement:
            '${requester.name} pediu uma ESTRELA NINJA! Todos precisam concordar (unanimidade).',
        logs: _appendLog(
          state.logs,
          '${requester.name} propôs usar Estrela Ninja (votação pausada).',
        ),
      ),
    );
  }

  TheMindEngineResult voteShuriken(
    TheMindState state,
    String playerId,
    bool agree,
  ) {
    if (state.phase != TheMindPhase.shurikenVote) {
      return TheMindEngineResult(state, error: 'Não há votação de Estrela Ninja.');
    }
    final idx = state.players.indexWhere((p) => p.id == playerId);
    if (idx < 0) {
      return TheMindEngineResult(state, error: 'Jogador não encontrado.');
    }

    // Regra de unanimidade: se UM jogador recusar, cancela e volta para SYNC_CHECK!
    if (!agree) {
      final voterName = state.players[idx].name;
      final resetPlayers = state.players
          .map((p) => p.copyWith(isReady: false, clearShurikenVote: true))
          .toList();
      final msg =
          '$voterName recusou a Estrela Ninja. A estrela foi preservada — reconcentrem-se!';
      return TheMindEngineResult(
        state.copyWith(
          phase: TheMindPhase.syncCheck,
          clearShurikenRequester: true,
          players: resetPlayers,
          lastAnnouncement: msg,
          logs: _appendLog(state.logs, msg),
        ),
      );
    }

    final updatedPlayers = List<TheMindPlayer>.from(state.players);
    updatedPlayers[idx] = updatedPlayers[idx].copyWith(shurikenVote: true);

    final allAgreed = updatedPlayers.every((p) => p.shurikenVote == true);
    if (!allAgreed) {
      final pending =
          updatedPlayers.where((p) => p.shurikenVote != true).length;
      return TheMindEngineResult(
        state.copyWith(
          players: updatedPlayers,
          lastAnnouncement:
              'Votação Estrela Ninja: faltam $pending voto(s) para unanimidade...',
        ),
      );
    }

    // UNANIMIDADE! Gasta 1 Estrela Ninja e descarta a menor carta de cada jogador com cartas!
    final discarded = <TheMindDiscardedEntry>[];
    final afterDiscardPlayers = <TheMindPlayer>[];

    for (final p in updatedPlayers) {
      if (p.hand.isNotEmpty) {
        final sorted = List<int>.from(p.hand)..sort();
        final lowest = sorted.removeAt(0);
        discarded.add(
          TheMindDiscardedEntry(
            cardNumber: lowest,
            playerId: p.id,
            playerName: p.name,
            reason: 'shuriken',
          ),
        );
        afterDiscardPlayers.add(
          p.copyWith(hand: sorted, isReady: false, clearShurikenVote: true),
        );
      } else {
        afterDiscardPlayers.add(
          p.copyWith(isReady: false, clearShurikenVote: true),
        );
      }
    }

    final nextShurikens = max(0, state.shurikens - 1);
    final nextDiscard = [...state.discardPile, ...discarded];
    final revealedDesc =
        discarded.map((e) => '${e.cardNumber} (${e.playerName})').join(', ');
    final msg =
        'ESTRELA NINJA USADA! Menores cartas descartadas visíveis: $revealedDesc.';

    final totalLeft =
        afterDiscardPlayers.fold<int>(0, (sum, p) => sum + p.hand.length);
    final updatedState = state.copyWith(
      shurikens: nextShurikens,
      discardPile: nextDiscard,
      clearShurikenRequester: true,
      players: afterDiscardPlayers,
      lastAnnouncement: msg,
      logs: _appendLog(state.logs, msg),
    );

    if (totalLeft == 0) {
      return TheMindEngineResult(_completeLevel(updatedState));
    }

    return TheMindEngineResult(
      updatedState.copyWith(
        phase: TheMindPhase.syncCheck,
        lastAnnouncement: '$msg Reconcentrem-se clicando em "Pronto"!',
      ),
    );
  }

  // ==================== FIM DE NÍVEL & RECOMPENSAS ====================

  TheMindState _completeLevel(TheMindState state) {
    final completedLevel = state.currentLevel;

    // Último nível vencido -> VITÓRIA!
    if (completedLevel >= state.maxLevel) {
      final winMsg =
          'VITÓRIA ABSOLUTA! A equipe completou todos os ${state.maxLevel} níveis do The Mind com ${state.lives} vida(s) restante(s)!';
      return state.copyWith(
        phase: TheMindPhase.victory,
        clearRewardMessage: true,
        lastAnnouncement: winMsg,
        logs: _appendLog(state.logs, winMsg),
      );
    }

    // Recompensas oficiais respeitando limites (máx. 5 vidas e 3 estrelas ninjas):
    // Níveis 2, 5, 8 -> +1 Estrela Ninja; Níveis 3, 6, 9 -> +1 Vida.
    int nextLives = state.lives;
    int nextShurikens = state.shurikens;
    String? rewardMsg;

    if (completedLevel == 2 || completedLevel == 5 || completedLevel == 8) {
      if (nextShurikens < TheMindState.maxShurikensCap) {
        nextShurikens++;
        rewardMsg = 'Recompensa do Nível $completedLevel: +1 Estrela Ninja!';
      } else {
        rewardMsg =
            'Nível $completedLevel concluído! (Estrelas Ninjas já no limite máximo de 3).';
      }
    } else if (completedLevel == 3 ||
        completedLevel == 6 ||
        completedLevel == 9) {
      if (nextLives < TheMindState.maxLivesCap) {
        nextLives++;
        rewardMsg = 'Recompensa do Nível $completedLevel: +1 Vida!';
      } else {
        rewardMsg =
            'Nível $completedLevel concluído! (Vidas já no limite máximo de 5).';
      }
    }

    final clearMsg = rewardMsg != null
        ? 'NÍVEL $completedLevel CONCLUÍDO! $rewardMsg'
        : 'NÍVEL $completedLevel CONCLUÍDO! Preparem-se para o Nível ${completedLevel + 1}.';

    return state.copyWith(
      phase: TheMindPhase.levelClear,
      lives: nextLives,
      shurikens: nextShurikens,
      lastRewardMessage: rewardMsg,
      lastAnnouncement: clearMsg,
      logs: _appendLog(state.logs, clearMsg),
    );
  }

  // ==================== BOTS COOPERATIVOS (RELÓGIO MENTAL) ====================

  /// Avança Bots de forma realista:
  /// - Em SYNC_CHECK: Bots confirmam "Pronto" rapidamente.
  /// - Em SHURIKEN_VOTE: Bots concordam automaticamente para o jogador testar a Estrela Ninja.
  /// - Em REALTIME_PLAY: cada Bot usa seu relógio interno baseado na distância `menorCarta - topoMesa`
  ///   (sem espiar a mão do humano!).
  TheMindState? stepBotIfNeeded(TheMindState state, {int? nowMs}) {
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;

    if (state.phase == TheMindPhase.syncCheck) {
      for (final p in state.players) {
        if (p.isBot && p.hand.isNotEmpty && !p.isReady) {
          return setReady(state, p.id, nowMs: now).state;
        }
      }
      return null;
    }

    if (state.phase == TheMindPhase.shurikenVote) {
      for (final p in state.players) {
        if (p.isBot && p.shurikenVote == null) {
          return voteShuriken(state, p.id, true).state;
        }
      }
      return null;
    }

    if (state.phase == TheMindPhase.realtimePlay) {
      final elapsedMs = max(0, now - state.lastRealtimeEventMs);
      final baseCard = state.topTableCard;

      // Encontra o bot cuja menor carta já "amadureceu" no relógio mental (~310ms por unidade de diferença)
      TheMindPlayer? chosenBot;
      int lowestCandidate = 999;

      for (final p in state.players) {
        if (!p.isBot || p.hand.isEmpty) continue;
        final lowest = p.hand.first;
        final gap = max(1, lowest - baseCard);
        // Relógio mental proporcional ao gap (entre 750ms e ~9s, ligeiramente variado por id/carta)
        final jitter = ((p.id.hashCode ^ lowest) & 0xFF) % 180;
        final waitMs = min(9000, 450 + gap * 300 + jitter);
        if (elapsedMs >= waitMs && lowest < lowestCandidate) {
          lowestCandidate = lowest;
          chosenBot = p;
        }
      }

      if (chosenBot != null) {
        return playLowestCard(state, chosenBot.id, nowMs: now).state;
      }
    }

    return null;
  }

  List<String> _appendLog(List<String> logs, String entry) {
    final next = [...logs, entry];
    if (next.length > 80) return next.sublist(next.length - 80);
    return next;
  }
}
