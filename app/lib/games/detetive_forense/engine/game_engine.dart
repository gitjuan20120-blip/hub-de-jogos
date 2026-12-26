import 'dart:math';

import '../data/card_catalog.dart';
import '../models/card_models.dart';
import '../models/game_models.dart';

class EngineResult {
  final GameState state;
  final String? error;

  const EngineResult(this.state, {this.error});

  bool get isOk => error == null;
}

class GameEngine {
  static const int minPlayers = 4;
  static const int maxPlayers = 12;

  final Random _rng;

  GameEngine({Random? random}) : _rng = random ?? Random();

  /// Distribuição de cartas de jogador para 4 a 12 jogadores:
  /// - 4 jogadores: 1 Cientista Forense, 1 Assassino, 2 Investigadores.
  /// - 5 jogadores: 1 Cientista Forense, 1 Assassino, 3 Investigadores (sem Cúmplice e sem Testemunha).
  /// - 6 a 12 jogadores: 1 Cientista Forense, 1 Assassino, 1 Cúmplice, 1 Testemunha, (N - 4) Investigadores.
  static List<RoleType> buildRolesForPlayerCount(int count) {
    if (count < minPlayers || count > maxPlayers) {
      throw ArgumentError(
          'Quantidade de jogadores deve estar entre $minPlayers e $maxPlayers (recebido: $count).');
    }
    if (count <= 5) {
      return [
        RoleType.forensicScientist,
        RoleType.murderer,
        for (int i = 0; i < count - 2; i++) RoleType.investigator,
      ];
    }
    return [
      RoleType.forensicScientist,
      RoleType.murderer,
      RoleType.accomplice,
      RoleType.witness,
      for (int i = 0; i < count - 4; i++) RoleType.investigator,
    ];
  }

  static Map<RoleType, int> roleBreakdown(int count) {
    final roles = buildRolesForPlayerCount(count);
    final map = <RoleType, int>{};
    for (final r in roles) {
      map[r] = (map[r] ?? 0) + 1;
    }
    return map;
  }

  GameState createLobby({
    required String roomCode,
    required String roomName,
    required String hostIp,
    required int hostPort,
    required NetworkConnectionType connectionType,
    required int targetPlayerCount,
    required String hostId,
    required String hostName,
  }) {
    final clampedCount = targetPlayerCount.clamp(minPlayers, maxPlayers);
    return GameState(
      roomCode: roomCode,
      roomName: roomName.trim().isEmpty ? 'Caso #$roomCode' : roomName.trim(),
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: clampedCount,
      phase: GamePhase.lobby,
      players: [
        PlayerState(
          id: hostId,
          name: hostName.trim().isEmpty ? 'Anfitrião' : hostName.trim(),
          isHost: true,
          isConnected: true,
        ),
      ],
      messages: [
        _sysMsg(
            'Sala criada via ${connectionType.label} ($hostIp:$hostPort). Aguardando $clampedCount jogadores.'),
      ],
    );
  }

  EngineResult addPlayer(
    GameState state, {
    required String playerId,
    required String name,
    bool isBot = false,
  }) {
    if (state.phase != GamePhase.lobby) {
      return EngineResult(state, error: 'A partida já foi iniciada.');
    }
    if (state.players.any((p) => p.id == playerId)) {
      return EngineResult(state);
    }
    if (state.players.length >= state.targetPlayerCount) {
      return EngineResult(state,
          error: 'Sala cheia (${state.targetPlayerCount} jogadores).');
    }
    final cleanName = name.trim().isEmpty ? 'Detetive ${state.players.length + 1}' : name.trim();
    final updated = state.copyWith(
      players: [
        ...state.players,
        PlayerState(
          id: playerId,
          name: cleanName,
          isHost: false,
          isBot: isBot,
          isConnected: true,
        ),
      ],
      messages: [
        ...state.messages,
        _sysMsg('$cleanName entrou na sala.'),
      ],
    );
    return EngineResult(updated);
  }

  EngineResult removePlayer(GameState state, String playerId) {
    if (state.phase != GamePhase.lobby) {
      final updatedPlayers = state.players
          .map((p) => p.id == playerId ? p.copyWith(isConnected: false) : p)
          .toList();
      return EngineResult(state.copyWith(players: updatedPlayers));
    }
    final removed = state.playerById(playerId);
    if (removed == null || removed.isHost) {
      return EngineResult(state);
    }
    final updated = state.copyWith(
      players: state.players.where((p) => p.id != playerId).toList(),
      messages: [
        ...state.messages,
        _sysMsg('${removed.name} saiu da sala.'),
      ],
    );
    return EngineResult(updated);
  }

  EngineResult updateTargetPlayerCount(GameState state, int newCount) {
    if (state.phase != GamePhase.lobby) {
      return EngineResult(state, error: 'Não é possível mudar após iniciar.');
    }
    if (newCount < minPlayers || newCount > maxPlayers) {
      return EngineResult(state,
          error: 'A quantidade deve estar entre $minPlayers e $maxPlayers.');
    }
    if (newCount < state.players.length) {
      return EngineResult(state,
          error: 'Já existem ${state.players.length} jogadores na sala.');
    }
    return EngineResult(state.copyWith(
      targetPlayerCount: newCount,
      messages: [
        ...state.messages,
        _sysMsg('Limite da sala ajustado para $newCount jogadores.'),
      ],
    ));
  }

  EngineResult toggleMute(GameState state, String playerId, bool isMuted) {
    final updatedPlayers = state.players
        .map((p) => p.id == playerId ? p.copyWith(isMuted: isMuted) : p)
        .toList();
    return EngineResult(state.copyWith(players: updatedPlayers));
  }

  EngineResult addChatMessage(
    GameState state, {
    required String senderId,
    required String text,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return EngineResult(state);
    final sender = state.playerById(senderId);
    if (sender == null) return EngineResult(state);
    final msg = ChatMessage(
      id: 'm_${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(9999)}',
      senderId: senderId,
      senderName: sender.name,
      text: trimmed,
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
    final list = [...state.messages, msg];
    final bounded = list.length > 100 ? list.sublist(list.length - 100) : list;
    return EngineResult(state.copyWith(messages: bounded));
  }

  /// Inicia a partida: distribui papéis (Regras 1.2, 2.1-2.9) e 4 armas + 4 pistas (Regra 3.1).
  EngineResult startGame(GameState state, {String? forceScientistId}) {
    final count = state.players.length;
    if (count < minPlayers || count > maxPlayers) {
      return EngineResult(
        state,
        error:
            'São necessários entre $minPlayers e $maxPlayers jogadores (atual: $count).',
      );
    }

    final roles = buildRolesForPlayerCount(count)..shuffle(_rng);

    // Opcionalmente permite forçar o cientista (útil em testes unitários).
    if (forceScientistId != null) {
      final targetIdx = state.players.indexWhere((p) => p.id == forceScientistId);
      final sciIdx = roles.indexOf(RoleType.forensicScientist);
      if (targetIdx >= 0 && sciIdx >= 0 && targetIdx != sciIdx) {
        final tmp = roles[targetIdx];
        roles[targetIdx] = roles[sciIdx];
        roles[sciIdx] = tmp;
      }
    }

    final weaponPool = CardCatalog.weapons.map((w) => w.id).toList()
      ..shuffle(_rng);
    final cluePool = CardCatalog.clues.map((c) => c.id).toList()..shuffle(_rng);

    int wCursor = 0;
    int cCursor = 0;

    String? scientistId;
    String? murdererId;
    String? accompliceId;
    String? witnessId;

    final dealtPlayers = <PlayerState>[];
    for (int i = 0; i < count; i++) {
      final base = state.players[i];
      final role = roles[i];
      if (role == RoleType.forensicScientist) scientistId = base.id;
      if (role == RoleType.murderer) murdererId = base.id;
      if (role == RoleType.accomplice) accompliceId = base.id;
      if (role == RoleType.witness) witnessId = base.id;

      final isScientist = role == RoleType.forensicScientist;
      final playerWeapons = isScientist
          ? const <String>[]
          : weaponPool.sublist(wCursor, wCursor + 4);
      final playerClues = isScientist
          ? const <String>[]
          : cluePool.sublist(cCursor, cCursor + 4);
      if (!isScientist) {
        wCursor += 4;
        cCursor += 4;
      }

      dealtPlayers.add(base.copyWith(
        role: role,
        weaponIds: playerWeapons,
        clueIds: playerClues,
        excludedClueIds: const [],
        // Regras 5.1 e 7.1: todos exceto o Cientista Forense recebem 1 distintivo.
        hasBadge: !isScientist,
        isReady: base.isBot,
      ));
    }

    // Regra 3.3: Testemunha vê os 2 jogadores (Assassino e Cúmplice) sem saber qual é qual.
    final witnessSuspects = <String>[];
    if (witnessId != null && murdererId != null && accompliceId != null) {
      witnessSuspects.addAll([murdererId, accompliceId]);
      witnessSuspects.shuffle(_rng);
    }

    // Regra 4.1 e 4.3: na 1ª rodada, NUNCA comprar carta de evento.
    final allScenes = CardCatalog.sceneTiles.map((t) => t.id).toList()
      ..shuffle(_rng);
    final round1Scenes = allScenes.take(2).toList();
    final remainingScenes = allScenes.skip(2).toList();
    final allEvents = CardCatalog.eventTiles.map((t) => t.id).toList();
    final scientistDeck = [...remainingScenes, ...allEvents]..shuffle(_rng);

    // Ordem de fala (Regra 8.1): começa no 1º jogador à esquerda (índice seguinte) do Cientista Forense.
    final speakingOrder = _computeSpeakingOrder(dealtPlayers, scientistId!);

    final sciName =
        dealtPlayers.firstWhere((p) => p.id == scientistId).name;

    final started = state.copyWith(
      phase: GamePhase.roleReveal,
      round: 0,
      maxRounds: 3,
      countdownEndsAfterRound: false,
      players: dealtPlayers,
      scientistId: scientistId,
      murdererId: murdererId,
      accompliceId: accompliceId,
      clearAccompliceId: accompliceId == null,
      witnessId: witnessId,
      clearWitnessId: witnessId == null,
      witnessSuspectIds: witnessSuspects,
      clearChosenWeapon: true,
      clearChosenClue: true,
      clearAccompliceSuggestedWeapon: true,
      clearAccompliceSuggestedClue: true,
      clearAccompliceSuggestedWitness: true,
      scientistSetupLocationIds:
          CardCatalog.locationTiles.map((t) => t.id).toList(),
      scientistSetupSceneIds: round1Scenes,
      clearPendingScientistTile: true,
      boardTiles: const [],
      scientistDeckIds: scientistDeck,
      clearActiveEvent: true,
      speakingOrderIds: speakingOrder,
      currentSpeakerIndex: 0,
      accusations: const [],
      clearMurdererWitnessGuess: true,
      winnerTeam: WinnerTeam.none,
      clearWinReason: true,
      lastAnnouncement:
          '$sciName revelou-se como o Cientista Forense! Todos os demais receberam 4 Armas e 4 Pistas.',
      messages: [
        ...state.messages,
        _sysMsg(
            'Partida iniciada com $count jogadores! $sciName é o Cientista Forense.'),
      ],
    );

    return EngineResult(started);
  }

  /// Jogador confirma que viu sua carta de papel (Regra 3.1 -> 3.2).
  EngineResult confirmRoleSeen(GameState state, String playerId) {
    if (state.phase != GamePhase.roleReveal) {
      return EngineResult(state, error: 'Não está na fase de revelação de papéis.');
    }
    final updatedPlayers = state.players
        .map((p) => p.id == playerId ? p.copyWith(isReady: true) : p)
        .toList();
    final allReady = updatedPlayers.every((p) => p.isReady || p.isBot);

    if (!allReady) {
      return EngineResult(state.copyWith(players: updatedPlayers));
    }

    return EngineResult(state.copyWith(
      players: updatedPlayers.map((p) => p.copyWith(isReady: false)).toList(),
      phase: GamePhase.nightKillerSelection,
      lastAnnouncement:
          'Todos fechem os olhos! Apenas o Assassino${state.accompliceId != null ? ' e o Cúmplice' : ''} abrem os olhos para escolher a Arma e a Pista do crime.',
      messages: [
        ...state.messages,
        _sysMsg('Noite: o Assassino está escolhendo a Arma e a Pista do crime.'),
      ],
    ));
  }

  /// Regra 3.2: Cúmplice pode indicar sugestão para o Assassino.
  EngineResult accompliceSuggestCrime(
    GameState state, {
    required String playerId,
    required String weaponId,
    required String clueId,
  }) {
    if (state.phase != GamePhase.nightKillerSelection) {
      return EngineResult(state, error: 'Não está na fase de escolha do crime.');
    }
    if (playerId != state.accompliceId) {
      return EngineResult(state, error: 'Apenas o Cúmplice pode sugerir.');
    }
    final murderer = state.playerById(state.murdererId);
    if (murderer == null ||
        !murderer.weaponIds.contains(weaponId) ||
        !murderer.clueIds.contains(clueId)) {
      return EngineResult(state,
          error: 'Escolha uma Arma e uma Pista pertencentes ao Assassino.');
    }
    return EngineResult(state.copyWith(
      accompliceSuggestedWeaponId: weaponId,
      accompliceSuggestedClueId: clueId,
    ));
  }

  /// Regra 3.2 -> 3.3 / 3.4: Assassino confirma 1 Arma do Crime e 1 Pista do Crime dentre as suas cartas.
  EngineResult murdererSelectCrime(
    GameState state, {
    required String playerId,
    required String weaponId,
    required String clueId,
  }) {
    if (state.phase != GamePhase.nightKillerSelection) {
      return EngineResult(state, error: 'Não está na fase de escolha do crime.');
    }
    if (playerId != state.murdererId) {
      return EngineResult(state, error: 'Apenas o Assassino pode confirmar.');
    }
    final murderer = state.playerById(playerId);
    if (murderer == null ||
        !murderer.weaponIds.contains(weaponId) ||
        !murderer.clueIds.contains(clueId)) {
      return EngineResult(state,
          error: 'Você deve escolher 1 das suas Armas e 1 das suas Pistas.');
    }

    // Regra 3.3: se Testemunha está em jogo, ela abre os olhos agora.
    if (state.witnessId != null) {
      return EngineResult(state.copyWith(
        chosenWeaponId: weaponId,
        chosenClueId: clueId,
        phase: GamePhase.nightWitnessReveal,
        lastAnnouncement:
            'Assassino e Cúmplice fecham os olhos. Apenas a Testemunha abre os olhos para ver os suspeitos.',
        messages: [
          ...state.messages,
          _sysMsg('Noite: a Testemunha está visualizando os suspeitos.'),
        ],
      ));
    }

    // Sem testemunha (4 jogadores): todos abrem os olhos e Cientista prepara a Rodada 1.
    return EngineResult(state.copyWith(
      chosenWeaponId: weaponId,
      chosenClueId: clueId,
      phase: GamePhase.scientistSetupRound1,
      lastAnnouncement:
          'Todos podem abrir os olhos! O Cientista Forense está analisando a cena do crime.',
      messages: [
        ...state.messages,
        _sysMsg(
            'Dia: Cientista Forense selecionando Causa da Morte, Local e 2 Pistas iniciais.'),
      ],
    ));
  }

  /// Regra 3.3 -> 3.4: Testemunha confirma que visualizou os suspeitos (sem saber quem é assassino/cúmplice).
  EngineResult witnessConfirmSeen(GameState state, String playerId) {
    if (state.phase != GamePhase.nightWitnessReveal) {
      return EngineResult(state, error: 'Não está na fase da Testemunha.');
    }
    if (playerId != state.witnessId) {
      return EngineResult(state, error: 'Apenas a Testemunha pode confirmar.');
    }
    return EngineResult(state.copyWith(
      phase: GamePhase.scientistSetupRound1,
      lastAnnouncement:
          'A Testemunha fechou os olhos. Todos abram os olhos! O Cientista Forense está preparando as 4 pistas da Rodada 1.',
      messages: [
        ...state.messages,
        _sysMsg(
            'Todos abriram os olhos! Cientista Forense preparando Causa da Morte, Local e 2 Pistas.'),
      ],
    ));
  }

  /// Regras 4.1, 4.2, 4.3: Cientista escolhe 1 dos 4 Locais do Crime e marca as 4 balas
  /// (Causa da Morte, Local escolhido e 2 Pistas Marrons iniciais — nunca evento).
  EngineResult scientistSubmitRound1Setup(
    GameState state, {
    required String playerId,
    required int causeOptionIndex,
    required String selectedLocationTileId,
    required int locationOptionIndex,
    required Map<String, int> sceneOptionIndices,
  }) {
    if (state.phase != GamePhase.scientistSetupRound1) {
      return EngineResult(state,
          error: 'Não está na preparação da Rodada 1 do Cientista.');
    }
    if (playerId != state.scientistId) {
      return EngineResult(state,
          error: 'Apenas o Cientista Forense pode posicionar as balas.');
    }
    if (!state.scientistSetupLocationIds.contains(selectedLocationTileId)) {
      return EngineResult(state, error: 'Local do Crime inválido.');
    }
    if (!_validOption(causeOptionIndex) || !_validOption(locationOptionIndex)) {
      return EngineResult(state, error: 'Selecione uma opção válida (0 a 5).');
    }

    final placedScenes = <PlacedTile>[];
    for (final sceneId in state.scientistSetupSceneIds) {
      final opt = sceneOptionIndices[sceneId];
      if (opt == null || !_validOption(opt)) {
        return EngineResult(state,
            error: 'Marque uma opção com a bala em todas as cartas.');
      }
      placedScenes.add(PlacedTile(
        tileId: sceneId,
        selectedOptionIndex: opt,
        roundPlaced: 1,
      ));
    }

    final board = [
      PlacedTile(
        tileId: CardCatalog.causeOfDeathTile.id,
        selectedOptionIndex: causeOptionIndex,
        roundPlaced: 1,
      ),
      PlacedTile(
        tileId: selectedLocationTileId,
        selectedOptionIndex: locationOptionIndex,
        roundPlaced: 1,
      ),
      ...placedScenes,
    ];

    final firstSpeaker = state.playerById(state.speakingOrderIds.first);
    return EngineResult(state.copyWith(
      phase: GamePhase.discussionRound,
      round: 1,
      boardTiles: board,
      currentSpeakerIndex: 0,
      lastAnnouncement:
          'Rodada 1/3 iniciada! 4 pistas estão na mesa. Vez de ${firstSpeaker?.name ?? "primeiro investigador"} falar.',
      messages: [
        ...state.messages,
        _sysMsg(
            'Cientista Forense colocou as 4 pistas iniciais com as balas. Rodada 1 começou com ${firstSpeaker?.name}.'),
      ],
    ));
  }

  /// Regra 8.1: O jogador atual encerra sua exposição. Quando todos falarem, vira a rodada (Regra 8.2).
  EngineResult finishSpeakingTurn(GameState state, String playerId) {
    if (state.phase != GamePhase.discussionRound) {
      return EngineResult(state, error: 'Não está na fase de discussão.');
    }
    final currentSpeaker = state.currentSpeakerId;
    if (playerId != currentSpeaker && playerId != state.scientistId) {
      return EngineResult(state, error: 'Aguarde a sua vez de falar.');
    }

    final nextIdx = state.currentSpeakerIndex + 1;
    if (nextIdx < state.speakingOrderIds.length) {
      final nextPlayer = state.playerById(state.speakingOrderIds[nextIdx]);
      return EngineResult(state.copyWith(
        currentSpeakerIndex: nextIdx,
        lastAnnouncement:
            'Rodada ${state.round}/${state.maxRounds}: agora é a vez de ${nextPlayer?.name} investigar.',
      ));
    }

    // Todos falaram na rodada atual!
    // Regra 5.1 + Evento Contagem Regressiva: se era a última rodada (3ª ou Contagem Regressiva), Assassino vence!
    if (state.round >= state.maxRounds || state.countdownEndsAfterRound) {
      return EngineResult(state.copyWith(
        phase: GamePhase.gameOver,
        winnerTeam: WinnerTeam.murderers,
        winReason: state.countdownEndsAfterRound
            ? 'A Contagem Regressiva chegou ao fim e ninguém descobriu a Arma e a Pista do Assassino!'
            : 'Fim da 3ª rodada! O último jogador passou a vez e ninguém descobriu o crime.',
        lastAnnouncement:
            'VITÓRIA DO ASSASSINO${state.accompliceId != null ? ' E CÚMPLICE' : ''}! O crime ficou sem solução.',
        messages: [
          ...state.messages,
          _sysMsg(
              'Fim de jogo: Assassino${state.accompliceId != null ? ' e Cúmplice venceram' : ' venceu'}!'),
        ],
      ));
    }

    // Regra 4.4 e 8.2: Cientista puxa uma carta aleatória do baralho para a próxima rodada.
    return _drawNextRoundCard(state);
  }

  EngineResult _drawNextRoundCard(GameState state) {
    final deck = [...state.scientistDeckIds];
    if (deck.isEmpty) {
      return EngineResult(state.copyWith(
        phase: GamePhase.discussionRound,
        round: state.round + 1,
        currentSpeakerIndex: 0,
      ));
    }

    while (deck.isNotEmpty) {
      final drawnId = deck.removeAt(0);
      final tile = CardCatalog.scientistTileById(drawnId);

      if (!tile.isEvent) {
        return EngineResult(state.copyWith(
          scientistDeckIds: deck,
          phase: GamePhase.scientistNextRound,
          pendingScientistTileId: drawnId,
          lastAnnouncement:
              'Fim da Rodada ${state.round}! O Cientista Forense puxou "${tile.title}" e vai posicionar a bala.',
          messages: [
            ...state.messages,
            _sysMsg('Cientista Forense puxou uma nova pista: ${tile.title}.'),
          ],
        ));
      }

      // É uma Carta de Evento!
      final ev = tile.eventType!;

      // Testemunho Secreto em partida sem Testemunha (4 ou 5 jogadores) -> descarta e puxa a próxima!
      if (ev == EventType.secretTestimony && state.witnessId == null) {
        state = state.copyWith(
          messages: [
            ...state.messages,
            _sysMsg(
                'Evento "Testemunho Secreto" descartado automaticamente (não há Testemunha nesta partida).'),
          ],
        );
        continue;
      }

      if (ev == EventType.countdown) {
        final candidates = _drawNonEventTiles(deck, 2);
        return EngineResult(state.copyWith(
          scientistDeckIds: deck,
          phase: GamePhase.eventResolution,
          activeEvent: ActiveEventState(
            eventTileId: drawnId,
            eventType: EventType.countdown,
            candidateTileIds: candidates,
          ),
          lastAnnouncement:
              'EVENTO: CONTAGEM REGRESSIVA! O Cientista substituirá 2 peças na mesa e a próxima rodada será a última!',
          messages: [
            ...state.messages,
            _sysMsg('EVENTO ATIVADO: Contagem Regressiva!'),
          ],
        ));
      }

      if (ev == EventType.excludedEvidence) {
        final ccwOrder =
            _computeCounterClockwiseNonScientists(state.players, state.scientistId!);
        final firstPicker = state.playerById(ccwOrder.first);
        return EngineResult(state.copyWith(
          scientistDeckIds: deck,
          phase: GamePhase.eventResolution,
          activeEvent: ActiveEventState(
            eventTileId: drawnId,
            eventType: EventType.excludedEvidence,
            pendingPlayerIds: ccwOrder,
          ),
          lastAnnouncement:
              'EVENTO: EVIDÊNCIA EXCLUÍDA! Sem discussão, cada jogador vira 1 Carta de Pista (sentido anti-horário). Vez de ${firstPicker?.name}.',
          messages: [
            ...state.messages,
            _sysMsg('EVENTO ATIVADO: Evidência Excluída (sem discussão!).'),
          ],
        ));
      }

      if (ev == EventType.falseClue) {
        return EngineResult(state.copyWith(
          scientistDeckIds: deck,
          phase: GamePhase.eventResolution,
          activeEvent: ActiveEventState(
            eventTileId: drawnId,
            eventType: EventType.falseClue,
          ),
          lastAnnouncement:
              'EVENTO: PISTA FALSA! O Cientista Forense escolherá 1 peça em jogo para mover a bala para outra opção.',
          messages: [
            ...state.messages,
            _sysMsg('EVENTO ATIVADO: Pista Falsa!'),
          ],
        ));
      }

      if (ev == EventType.valuableClue) {
        final candidates = _drawNonEventTiles(deck, 5);
        return EngineResult(state.copyWith(
          scientistDeckIds: deck,
          phase: GamePhase.eventResolution,
          activeEvent: ActiveEventState(
            eventTileId: drawnId,
            eventType: EventType.valuableClue,
            candidateTileIds: candidates,
          ),
          lastAnnouncement:
              'EVENTO: PISTA VALIOSA! O Cientista comprou 5 peças e escolherá 1 para substituir uma peça da mesa.',
          messages: [
            ...state.messages,
            _sysMsg('EVENTO ATIVADO: Pista Valiosa!'),
          ],
        ));
      }

      if (ev == EventType.secretTestimony) {
        return EngineResult(state.copyWith(
          scientistDeckIds: deck,
          phase: GamePhase.eventResolution,
          activeEvent: ActiveEventState(
            eventTileId: drawnId,
            eventType: EventType.secretTestimony,
            waitingForWitness: true,
          ),
          lastAnnouncement:
              'EVENTO: TESTEMUNHO SECRETO! Todos fecham os olhos (exceto Cientista). A Testemunha aponta 1 peça para eliminar!',
          messages: [
            ...state.messages,
            _sysMsg('EVENTO ATIVADO: Testemunho Secreto!'),
          ],
        ));
      }
    }

    return EngineResult(state.copyWith(
      scientistDeckIds: deck,
      phase: GamePhase.discussionRound,
      round: state.round + 1,
      currentSpeakerIndex: 0,
    ));
  }

  /// Regra 4.4 / 8.2: Cientista posiciona a bala na nova carta de pista da rodada 2 ou 3.
  EngineResult scientistPlaceNextRoundTile(
    GameState state, {
    required String playerId,
    required int optionIndex,
  }) {
    if (state.phase != GamePhase.scientistNextRound ||
        state.pendingScientistTileId == null) {
      return EngineResult(state, error: 'Não há carta pendente do Cientista.');
    }
    if (playerId != state.scientistId) {
      return EngineResult(state, error: 'Apenas o Cientista Forense pode marcar.');
    }
    if (!_validOption(optionIndex)) {
      return EngineResult(state, error: 'Opção inválida (0 a 5).');
    }

    final nextRound = state.round + 1;
    final tileId = state.pendingScientistTileId!;
    final tile = CardCatalog.scientistTileById(tileId);
    final newBoard = [
      ...state.boardTiles,
      PlacedTile(
        tileId: tileId,
        selectedOptionIndex: optionIndex,
        roundPlaced: nextRound,
      ),
    ];

    final firstSpeaker = state.playerById(state.speakingOrderIds.first);
    return EngineResult(state.copyWith(
      phase: GamePhase.discussionRound,
      round: nextRound,
      boardTiles: newBoard,
      clearPendingScientistTile: true,
      currentSpeakerIndex: 0,
      lastAnnouncement:
          'Rodada $nextRound/${state.maxRounds}! Nova pista: ${tile.title} → "${tile.options[optionIndex]}". Vez de ${firstSpeaker?.name}.',
      messages: [
        ...state.messages,
        _sysMsg(
            'Rodada $nextRound iniciada! Nova pista: ${tile.title} (${tile.options[optionIndex]}).'),
      ],
    ));
  }

  // ==================== RESOLUÇÃO DOS 5 EVENTOS ====================

  /// Evento 1: Contagem Regressiva — substitui 2 peças em jogo pelas 2 novas e encerra o jogo após a próxima rodada.
  EngineResult resolveCountdownEvent(
    GameState state, {
    required String playerId,
    required List<String> replaceBoardTileIds,
    required Map<String, int> newTileOptionIndices,
  }) {
    final ev = state.activeEvent;
    if (state.phase != GamePhase.eventResolution ||
        ev == null ||
        ev.eventType != EventType.countdown) {
      return EngineResult(state, error: 'Evento Contagem Regressiva não ativo.');
    }
    if (playerId != state.scientistId) {
      return EngineResult(state, error: 'Apenas o Cientista Forense pode resolver.');
    }
    final expected = min(2, ev.candidateTileIds.length);
    if (replaceBoardTileIds.length != expected ||
        replaceBoardTileIds.toSet().length != expected) {
      return EngineResult(state,
          error: 'Selecione exatamente $expected peças diferentes na mesa para substituir.');
    }
    for (final id in replaceBoardTileIds) {
      if (!state.boardTiles.any((b) => b.tileId == id)) {
        return EngineResult(state, error: 'Peça escolhida não está na mesa.');
      }
    }
    for (final candId in ev.candidateTileIds.take(expected)) {
      final opt = newTileOptionIndices[candId];
      if (opt == null || !_validOption(opt)) {
        return EngineResult(state,
            error: 'Marque uma opção com a bala em cada nova peça.');
      }
    }

    final nextRound = state.round + 1;
    final newBoard = <PlacedTile>[];
    int replaceCursor = 0;
    for (final existing in state.boardTiles) {
      if (replaceBoardTileIds.contains(existing.tileId) &&
          replaceCursor < expected) {
        final candId = ev.candidateTileIds[replaceCursor++];
        newBoard.add(PlacedTile(
          tileId: candId,
          selectedOptionIndex: newTileOptionIndices[candId]!,
          roundPlaced: nextRound,
        ));
      } else {
        newBoard.add(existing);
      }
    }

    final firstSpeaker = state.playerById(state.speakingOrderIds.first);
    return EngineResult(state.copyWith(
      phase: GamePhase.discussionRound,
      round: nextRound,
      boardTiles: newBoard,
      countdownEndsAfterRound: true,
      clearActiveEvent: true,
      currentSpeakerIndex: 0,
      lastAnnouncement:
          'CONTAGEM REGRESSIVA! 2 peças foram substituídas. Esta é a ÚLTIMA rodada de exposição! Vez de ${firstSpeaker?.name}.',
      messages: [
        ...state.messages,
        _sysMsg(
            'Contagem Regressiva resolvida: 2 peças substituídas. O jogo terminará ao fim desta rodada!'),
      ],
    ));
  }

  /// Evento 2: Evidência Excluída — cada jogador (anti-horário) vira 1 Carta de Pista (Assassino não pode virar a chave!).
  EngineResult resolveExcludedEvidencePick(
    GameState state, {
    required String playerId,
    required String clueId,
  }) {
    final ev = state.activeEvent;
    if (state.phase != GamePhase.eventResolution ||
        ev == null ||
        ev.eventType != EventType.excludedEvidence) {
      return EngineResult(state, error: 'Evento Evidência Excluída não ativo.');
    }
    if (ev.pendingPlayerIds.isEmpty || ev.pendingPlayerIds.first != playerId) {
      return EngineResult(state, error: 'Aguarde sua vez (ordem anti-horária).');
    }
    final player = state.playerById(playerId);
    if (player == null || !player.clueIds.contains(clueId)) {
      return EngineResult(state, error: 'Esta carta de pista não pertence a você.');
    }
    if (player.excludedClueIds.contains(clueId)) {
      return EngineResult(state, error: 'Esta carta já foi virada anteriormente.');
    }
    if (playerId == state.murdererId && clueId == state.chosenClueId) {
      return EngineResult(state,
          error: 'O Assassino NÃO pode virar a Carta de Evidência-chave do crime!');
    }

    final updatedPlayers = state.players.map((p) {
      if (p.id != playerId) return p;
      return p.copyWith(excludedClueIds: [...p.excludedClueIds, clueId]);
    }).toList();

    final remaining = ev.pendingPlayerIds.skip(1).toList();
    if (remaining.isNotEmpty) {
      final nextP = updatedPlayers.firstWhere((p) => p.id == remaining.first);
      return EngineResult(state.copyWith(
        players: updatedPlayers,
        activeEvent: ev.copyWith(pendingPlayerIds: remaining),
        lastAnnouncement:
            '${player.name} virou uma carta de pista! Próximo (anti-horário): ${nextP.name}.',
      ));
    }

    final nextRound = state.round + 1;
    final firstSpeaker = state.playerById(state.speakingOrderIds.first);
    return EngineResult(state.copyWith(
      players: updatedPlayers,
      phase: GamePhase.discussionRound,
      round: nextRound,
      clearActiveEvent: true,
      currentSpeakerIndex: 0,
      lastAnnouncement:
          'Todos viraram 1 pista! Rodada $nextRound/${state.maxRounds} iniciada. Vez de ${firstSpeaker?.name}.',
      messages: [
        ...state.messages,
        _sysMsg('Evidência Excluída concluída. Rodada $nextRound iniciada!'),
      ],
    ));
  }

  /// Evento 3: Pista Falsa — Cientista escolhe 1 peça da mesa e move a bala para outra informação na mesma peça.
  EngineResult resolveFalseClueEvent(
    GameState state, {
    required String playerId,
    required String boardTileId,
    required int newOptionIndex,
  }) {
    final ev = state.activeEvent;
    if (state.phase != GamePhase.eventResolution ||
        ev == null ||
        ev.eventType != EventType.falseClue) {
      return EngineResult(state, error: 'Evento Pista Falsa não ativo.');
    }
    if (playerId != state.scientistId) {
      return EngineResult(state, error: 'Apenas o Cientista Forense pode mover a bala.');
    }
    if (!_validOption(newOptionIndex)) {
      return EngineResult(state, error: 'Opção inválida (0 a 5).');
    }
    final idx = state.boardTiles.indexWhere((b) => b.tileId == boardTileId);
    if (idx < 0) {
      return EngineResult(state, error: 'Peça não encontrada na mesa.');
    }
    if (state.boardTiles[idx].selectedOptionIndex == newOptionIndex) {
      return EngineResult(state,
          error: 'Mova a bala para uma informação diferente da atual.');
    }

    final updatedBoard = [...state.boardTiles];
    updatedBoard[idx] = updatedBoard[idx].copyWith(
      selectedOptionIndex: newOptionIndex,
    );
    final tile = CardCatalog.scientistTileById(boardTileId);
    final nextRound = state.round + 1;
    final firstSpeaker = state.playerById(state.speakingOrderIds.first);

    return EngineResult(state.copyWith(
      boardTiles: updatedBoard,
      phase: GamePhase.discussionRound,
      round: nextRound,
      clearActiveEvent: true,
      currentSpeakerIndex: 0,
      lastAnnouncement:
          'PISTA FALSA! Bala movida em "${tile.title}" → "${tile.options[newOptionIndex]}". Rodada $nextRound iniciada (vez de ${firstSpeaker?.name}).',
      messages: [
        ...state.messages,
        _sysMsg(
            'Pista Falsa: Cientista moveu a bala de ${tile.title} para "${tile.options[newOptionIndex]}".'),
      ],
    ));
  }

  /// Evento 4: Pista Valiosa — Cientista escolhe 1 dentre 5 peças novas para substituir qualquer peça da mesa.
  EngineResult resolveValuableClueEvent(
    GameState state, {
    required String playerId,
    required String chosenNewTileId,
    required String replaceBoardTileId,
    required int newOptionIndex,
  }) {
    final ev = state.activeEvent;
    if (state.phase != GamePhase.eventResolution ||
        ev == null ||
        ev.eventType != EventType.valuableClue) {
      return EngineResult(state, error: 'Evento Pista Valiosa não ativo.');
    }
    if (playerId != state.scientistId) {
      return EngineResult(state, error: 'Apenas o Cientista Forense pode resolver.');
    }
    if (!ev.candidateTileIds.contains(chosenNewTileId)) {
      return EngineResult(state, error: 'Escolha uma das 5 peças compradas.');
    }
    final replaceIdx =
        state.boardTiles.indexWhere((b) => b.tileId == replaceBoardTileId);
    if (replaceIdx < 0) {
      return EngineResult(state, error: 'Peça a substituir não está na mesa.');
    }
    if (!_validOption(newOptionIndex)) {
      return EngineResult(state, error: 'Opção inválida (0 a 5).');
    }

    final nextRound = state.round + 1;
    final updatedBoard = [...state.boardTiles];
    updatedBoard[replaceIdx] = PlacedTile(
      tileId: chosenNewTileId,
      selectedOptionIndex: newOptionIndex,
      roundPlaced: nextRound,
    );

    // Devolve as 4 peças não escolhidas para o fundo do baralho.
    final unused =
        ev.candidateTileIds.where((id) => id != chosenNewTileId).toList();
    final updatedDeck = [...state.scientistDeckIds, ...unused];
    final newTile = CardCatalog.scientistTileById(chosenNewTileId);
    final firstSpeaker = state.playerById(state.speakingOrderIds.first);

    return EngineResult(state.copyWith(
      boardTiles: updatedBoard,
      scientistDeckIds: updatedDeck,
      phase: GamePhase.discussionRound,
      round: nextRound,
      clearActiveEvent: true,
      currentSpeakerIndex: 0,
      lastAnnouncement:
          'PISTA VALIOSA! Nova peça "${newTile.title}" → "${newTile.options[newOptionIndex]}" substituiu uma peça na mesa! Rodada $nextRound (vez de ${firstSpeaker?.name}).',
      messages: [
        ...state.messages,
        _sysMsg(
            'Pista Valiosa: Cientista colocou ${newTile.title} (${newTile.options[newOptionIndex]}) na mesa.'),
      ],
    ));
  }

  /// Evento 5 (Parte A): Testemunho Secreto — Testemunha aponta 1 peça da mesa para eliminar.
  EngineResult resolveSecretTestimonyWitnessPick(
    GameState state, {
    required String playerId,
    required String boardTileId,
  }) {
    final ev = state.activeEvent;
    if (state.phase != GamePhase.eventResolution ||
        ev == null ||
        ev.eventType != EventType.secretTestimony ||
        !ev.waitingForWitness) {
      return EngineResult(state, error: 'Não está aguardando a Testemunha.');
    }
    if (playerId != state.witnessId) {
      return EngineResult(state, error: 'Apenas a Testemunha pode escolher.');
    }
    if (!state.boardTiles.any((b) => b.tileId == boardTileId)) {
      return EngineResult(state, error: 'Peça não encontrada na mesa.');
    }

    final deck = [...state.scientistDeckIds];
    final replacements = _drawNonEventTiles(deck, 1);
    if (replacements.isEmpty) {
      // Sem peças no baralho: remove e avança.
      final nextRound = state.round + 1;
      return EngineResult(state.copyWith(
        boardTiles:
            state.boardTiles.where((b) => b.tileId != boardTileId).toList(),
        phase: GamePhase.discussionRound,
        round: nextRound,
        clearActiveEvent: true,
        currentSpeakerIndex: 0,
      ));
    }

    final tileRemoved = CardCatalog.scientistTileById(boardTileId);
    final repTile = CardCatalog.scientistTileById(replacements.first);
    return EngineResult(state.copyWith(
      scientistDeckIds: deck,
      activeEvent: ev.copyWith(
        waitingForWitness: false,
        witnessChosenTileId: boardTileId,
        replacementTileId: replacements.first,
      ),
      lastAnnouncement:
          'Todos abram os olhos! A Testemunha eliminou "${tileRemoved.title}". O Cientista posicionará a bala em "${repTile.title}".',
      messages: [
        ...state.messages,
        _sysMsg(
            'Testemunho Secreto: "${tileRemoved.title}" foi eliminada e substituída por "${repTile.title}".'),
      ],
    ));
  }

  /// Evento 5 (Parte B): Testemunho Secreto — Cientista marca a bala na peça substituta sorteada ao acaso.
  EngineResult resolveSecretTestimonyScientistMark(
    GameState state, {
    required String playerId,
    required int optionIndex,
  }) {
    final ev = state.activeEvent;
    if (state.phase != GamePhase.eventResolution ||
        ev == null ||
        ev.eventType != EventType.secretTestimony ||
        ev.waitingForWitness ||
        ev.witnessChosenTileId == null ||
        ev.replacementTileId == null) {
      return EngineResult(state,
          error: 'Testemunho Secreto não está pronto para marcação.');
    }
    if (playerId != state.scientistId) {
      return EngineResult(state, error: 'Apenas o Cientista Forense pode marcar.');
    }
    if (!_validOption(optionIndex)) {
      return EngineResult(state, error: 'Opção inválida (0 a 5).');
    }

    final nextRound = state.round + 1;
    final updatedBoard = state.boardTiles.map((b) {
      if (b.tileId != ev.witnessChosenTileId) return b;
      return PlacedTile(
        tileId: ev.replacementTileId!,
        selectedOptionIndex: optionIndex,
        roundPlaced: nextRound,
      );
    }).toList();

    final repTile = CardCatalog.scientistTileById(ev.replacementTileId!);
    final firstSpeaker = state.playerById(state.speakingOrderIds.first);
    return EngineResult(state.copyWith(
      boardTiles: updatedBoard,
      phase: GamePhase.discussionRound,
      round: nextRound,
      clearActiveEvent: true,
      currentSpeakerIndex: 0,
      lastAnnouncement:
          'Nova peça "${repTile.title}" → "${repTile.options[optionIndex]}". Rodada $nextRound/${state.maxRounds} iniciada (vez de ${firstSpeaker?.name}).',
      messages: [
        ...state.messages,
        _sysMsg(
            'Cientista marcou "${repTile.options[optionIndex]}" em ${repTile.title}. Rodada $nextRound iniciada!'),
      ],
    ));
  }

  // ==================== PALPITE COM DISTINTIVO (REGRA 5.1) ====================

  /// Regra 5.1: Qualquer jogador não-cientista com distintivo pode dar um palpite
  /// A QUALQUER MOMENTO durante a investigação (mesmo fora do seu turno de fala).
  EngineResult submitBadgeAccusation(
    GameState state, {
    required String accuserId,
    required String targetPlayerId,
    required String weaponId,
    required String clueId,
  }) {
    if (state.phase != GamePhase.discussionRound) {
      return EngineResult(state,
          error: 'O distintivo só pode ser usado durante as rodadas de investigação.');
    }
    final accuser = state.playerById(accuserId);
    if (accuser == null || accuser.role == RoleType.forensicScientist) {
      return EngineResult(state,
          error: 'O Cientista Forense não possui distintivo para acusar.');
    }
    if (!accuser.hasBadge) {
      return EngineResult(state, error: 'Você já utilizou seu distintivo nesta partida.');
    }

    final target = state.playerById(targetPlayerId);
    if (target == null || target.role == RoleType.forensicScientist) {
      return EngineResult(state, error: 'Suspeito inválido.');
    }
    if (!target.weaponIds.contains(weaponId)) {
      return EngineResult(state,
          error: 'A arma escolhida não pertence ao suspeito acusado.');
    }
    if (!target.clueIds.contains(clueId)) {
      return EngineResult(state,
          error: 'A pista escolhida não pertence ao suspeito acusado.');
    }
    if (target.excludedClueIds.contains(clueId)) {
      return EngineResult(state,
          error: 'Esta carta de pista já foi excluída da partida.');
    }

    final isCorrect = targetPlayerId == state.murdererId &&
        weaponId == state.chosenWeaponId &&
        clueId == state.chosenClueId;

    final weaponName = CardCatalog.weaponById(weaponId).name;
    final clueName = CardCatalog.clueById(clueId).name;

    final record = AccusationRecord(
      accuserId: accuserId,
      accuserName: accuser.name,
      targetPlayerId: targetPlayerId,
      targetPlayerName: target.name,
      weaponId: weaponId,
      clueId: clueId,
      isCorrect: isCorrect,
      round: state.round,
    );

    final updatedPlayers = state.players
        .map((p) => p.id == accuserId ? p.copyWith(hasBadge: false) : p)
        .toList();

    if (isCorrect) {
      // Regras 6.1 e 7.1: se houver Testemunha em jogo, Assassino (e Cúmplice) podem tentar apontá-la!
      if (state.witnessId != null) {
        return EngineResult(state.copyWith(
          players: updatedPlayers,
          accusations: [...state.accusations, record],
          phase: GamePhase.witnessHunt,
          lastAnnouncement:
              'CRIME DESCOBERTO! ${accuser.name} acertou ${target.name} ($weaponName + $clueName)! Última chance: o Assassino pode apontar a Testemunha!',
          messages: [
            ...state.messages,
            _sysMsg(
                '${accuser.name} ACERTOU o crime: ${target.name} com $weaponName e $clueName! Agora o Assassino tenta descobrir a Testemunha.'),
          ],
        ));
      }

      // 4 jogadores (sem Testemunha): Investigadores vencem imediatamente!
      return EngineResult(state.copyWith(
        players: updatedPlayers,
        accusations: [...state.accusations, record],
        phase: GamePhase.gameOver,
        winnerTeam: WinnerTeam.investigators,
        winReason:
            '${accuser.name} descobriu o crime: ${target.name} usou $weaponName e deixou $clueName!',
        lastAnnouncement:
            'VITÓRIA DOS INVESTIGADORES! ${accuser.name} solucionou o caso!',
        messages: [
          ...state.messages,
          _sysMsg(
              'VITÓRIA DOS INVESTIGADORES! ${accuser.name} acertou $weaponName + $clueName de ${target.name}!'),
        ],
      ));
    }

    // Errou o palpite: perde o distintivo.
    // Verifica se ainda resta algum Investigador ou Testemunha com distintivo.
    final goodBadgesLeft = updatedPlayers.any((p) =>
        (p.role == RoleType.investigator || p.role == RoleType.witness) &&
        p.hasBadge);

    if (!goodBadgesLeft) {
      return EngineResult(state.copyWith(
        players: updatedPlayers,
        accusations: [...state.accusations, record],
        phase: GamePhase.gameOver,
        winnerTeam: WinnerTeam.murderers,
        winReason:
            '${accuser.name} errou o palpite ($weaponName + $clueName) e não restam mais distintivos entre os investigadores!',
        lastAnnouncement:
            'VITÓRIA DO ASSASSINO${state.accompliceId != null ? ' E CÚMPLICE' : ''}! Todos os distintivos dos investigadores foram gastos!',
        messages: [
          ...state.messages,
          _sysMsg(
              '${accuser.name} errou o palpite e perdeu seu distintivo. Nenhum investigador tem distintivo restante — vitória do Assassino!'),
        ],
      ));
    }

    return EngineResult(state.copyWith(
      players: updatedPlayers,
      accusations: [...state.accusations, record],
      lastAnnouncement:
          'PALPITE INCORRETO! ${accuser.name} acusou ${target.name} ($weaponName + $clueName) e perdeu seu distintivo.',
      messages: [
        ...state.messages,
        _sysMsg(
            '${accuser.name} usou o distintivo em ${target.name} ($weaponName + $clueName) — INCORRETO! Distintivo perdido.'),
      ],
    ));
  }

  // ==================== CAÇADA À TESTEMUNHA (REGRAS 6.1 E 7.1) ====================

  EngineResult accompliceSuggestWitness(
    GameState state, {
    required String playerId,
    required String suspectedWitnessId,
  }) {
    if (state.phase != GamePhase.witnessHunt) {
      return EngineResult(state, error: 'Não está na fase de caçada à Testemunha.');
    }
    if (playerId != state.accompliceId) {
      return EngineResult(state, error: 'Apenas o Cúmplice pode sugerir.');
    }
    if (suspectedWitnessId == state.scientistId ||
        suspectedWitnessId == state.murdererId ||
        suspectedWitnessId == state.accompliceId) {
      return EngineResult(state, error: 'Escolha um dos investigadores da mesa.');
    }
    return EngineResult(
        state.copyWith(accompliceSuggestedWitnessId: suspectedWitnessId));
  }

  EngineResult murdererGuessWitness(
    GameState state, {
    required String playerId,
    required String suspectedWitnessId,
  }) {
    if (state.phase != GamePhase.witnessHunt) {
      return EngineResult(state, error: 'Não está na fase de caçada à Testemunha.');
    }
    if (playerId != state.murdererId) {
      return EngineResult(state,
          error: 'Apenas o Assassino pode confirmar quem é a Testemunha.');
    }
    final target = state.playerById(suspectedWitnessId);
    if (target == null ||
        suspectedWitnessId == state.scientistId ||
        suspectedWitnessId == state.murdererId ||
        suspectedWitnessId == state.accompliceId) {
      return EngineResult(state, error: 'Selecione um dos investigadores.');
    }

    final hitWitness = suspectedWitnessId == state.witnessId;
    final actualWitness = state.playerById(state.witnessId);

    if (hitWitness) {
      return EngineResult(state.copyWith(
        phase: GamePhase.gameOver,
        murdererWitnessGuessId: suspectedWitnessId,
        winnerTeam: WinnerTeam.murderers,
        winReason:
            'O Assassino descobriu que ${target.name} era a Testemunha e a eliminou! Vitória do Assassino e Cúmplice!',
        lastAnnouncement:
            'VIRADA FATAL! O Assassino descobriu a Testemunha (${target.name}) e venceu o jogo!',
        messages: [
          ...state.messages,
          _sysMsg(
              'O Assassino acertou que ${target.name} era a Testemunha! Vitória do Assassino e Cúmplice!'),
        ],
      ));
    }

    return EngineResult(state.copyWith(
      phase: GamePhase.gameOver,
      murdererWitnessGuessId: suspectedWitnessId,
      winnerTeam: WinnerTeam.investigators,
      winReason:
          'O Assassino errou ao acusar ${target.name} (a verdadeira Testemunha era ${actualWitness?.name})! Vitória dos Investigadores e da Testemunha!',
      lastAnnouncement:
          'VITÓRIA DOS INVESTIGADORES! A Testemunha (${actualWitness?.name}) escapou ilesa!',
      messages: [
        ...state.messages,
        _sysMsg(
            'O Assassino errou o palpite da Testemunha (era ${actualWitness?.name}). Vitória dos Investigadores!'),
      ],
    ));
  }

  /// Reinicia a sala mantendo todos os jogadores conectados para uma nova rodada!
  GameState resetToLobby(GameState state) {
    final cleanedPlayers = state.players
        .map((p) => p.copyWith(
              clearRole: true,
              weaponIds: const [],
              clueIds: const [],
              excludedClueIds: const [],
              hasBadge: false,
              isReady: false,
            ))
        .toList();
    return GameState(
      roomCode: state.roomCode,
      roomName: state.roomName,
      hostIp: state.hostIp,
      hostPort: state.hostPort,
      connectionType: state.connectionType,
      targetPlayerCount: state.targetPlayerCount,
      phase: GamePhase.lobby,
      players: cleanedPlayers,
      messages: [
        ...state.messages,
        _sysMsg('Sala pronta para uma nova partida!'),
      ],
    );
  }

  // ==================== BOTS OPCIONAIS (PARA TESTE/DEMO LOCAL) ====================

  /// Avança um passo automático caso o agente responsável pela fase atual seja um Bot.
  /// Retorna `null` se nenhum bot tiver ação pendente.
  GameState? stepBotIfNeeded(GameState state) {
    switch (state.phase) {
      case GamePhase.roleReveal:
        final unreadyBot = state.players.where((p) => p.isBot && !p.isReady);
        if (unreadyBot.isNotEmpty) {
          return confirmRoleSeen(state, unreadyBot.first.id).state;
        }
        return null;

      case GamePhase.nightKillerSelection:
        final murderer = state.playerById(state.murdererId);
        if (murderer != null && murderer.isBot) {
          final w = murderer.weaponIds[_rng.nextInt(murderer.weaponIds.length)];
          final c = murderer.clueIds[_rng.nextInt(murderer.clueIds.length)];
          return murdererSelectCrime(
            state,
            playerId: murderer.id,
            weaponId: w,
            clueId: c,
          ).state;
        }
        return null;

      case GamePhase.nightWitnessReveal:
        final witness = state.playerById(state.witnessId);
        if (witness != null && witness.isBot) {
          return witnessConfirmSeen(state, witness.id).state;
        }
        return null;

      case GamePhase.scientistSetupRound1:
        final sci = state.playerById(state.scientistId);
        if (sci != null && sci.isBot) {
          final locId = state.scientistSetupLocationIds[
              _rng.nextInt(state.scientistSetupLocationIds.length)];
          final scenesMap = <String, int>{
            for (final id in state.scientistSetupSceneIds) id: _rng.nextInt(6),
          };
          return scientistSubmitRound1Setup(
            state,
            playerId: sci.id,
            causeOptionIndex: _rng.nextInt(6),
            selectedLocationTileId: locId,
            locationOptionIndex: _rng.nextInt(6),
            sceneOptionIndices: scenesMap,
          ).state;
        }
        return null;

      case GamePhase.discussionRound:
        final speaker = state.playerById(state.currentSpeakerId);
        if (speaker != null && speaker.isBot) {
          final botState = addChatMessage(
            state,
            senderId: speaker.id,
            text: _botInvestigationLine(state, speaker),
          ).state;
          return finishSpeakingTurn(botState, speaker.id).state;
        }
        return null;

      case GamePhase.scientistNextRound:
        final sci = state.playerById(state.scientistId);
        if (sci != null && sci.isBot) {
          return scientistPlaceNextRoundTile(
            state,
            playerId: sci.id,
            optionIndex: _rng.nextInt(6),
          ).state;
        }
        return null;

      case GamePhase.eventResolution:
        final ev = state.activeEvent;
        if (ev == null) return null;
        final sci = state.playerById(state.scientistId);
        switch (ev.eventType) {
          case EventType.countdown:
            if (sci != null && sci.isBot) {
              final replaceable = state.boardTiles
                  .where((b) => b.tileId != CardCatalog.causeOfDeathTile.id)
                  .take(min(2, ev.candidateTileIds.length))
                  .map((b) => b.tileId)
                  .toList();
              final opts = {
                for (final id in ev.candidateTileIds) id: _rng.nextInt(6),
              };
              return resolveCountdownEvent(
                state,
                playerId: sci.id,
                replaceBoardTileIds: replaceable,
                newTileOptionIndices: opts,
              ).state;
            }
            return null;
          case EventType.excludedEvidence:
            if (ev.pendingPlayerIds.isNotEmpty) {
              final p = state.playerById(ev.pendingPlayerIds.first);
              if (p != null && p.isBot) {
                final validClues = p.clueIds.where((c) {
                  if (p.excludedClueIds.contains(c)) return false;
                  if (p.id == state.murdererId && c == state.chosenClueId) {
                    return false;
                  }
                  return true;
                }).toList();
                if (validClues.isNotEmpty) {
                  return resolveExcludedEvidencePick(
                    state,
                    playerId: p.id,
                    clueId: validClues[_rng.nextInt(validClues.length)],
                  ).state;
                }
              }
            }
            return null;
          case EventType.falseClue:
            if (sci != null && sci.isBot && state.boardTiles.isNotEmpty) {
              final targetTile =
                  state.boardTiles[_rng.nextInt(state.boardTiles.length)];
              final newOpt = ((targetTile.selectedOptionIndex ?? 0) + 1) % 6;
              return resolveFalseClueEvent(
                state,
                playerId: sci.id,
                boardTileId: targetTile.tileId,
                newOptionIndex: newOpt,
              ).state;
            }
            return null;
          case EventType.valuableClue:
            if (sci != null &&
                sci.isBot &&
                ev.candidateTileIds.isNotEmpty &&
                state.boardTiles.isNotEmpty) {
              final chosenNew = ev.candidateTileIds.first;
              final replaceTarget = state.boardTiles
                  .firstWhere(
                    (b) => b.tileId != CardCatalog.causeOfDeathTile.id,
                    orElse: () => state.boardTiles.last,
                  )
                  .tileId;
              return resolveValuableClueEvent(
                state,
                playerId: sci.id,
                chosenNewTileId: chosenNew,
                replaceBoardTileId: replaceTarget,
                newOptionIndex: _rng.nextInt(6),
              ).state;
            }
            return null;
          case EventType.secretTestimony:
            if (ev.waitingForWitness) {
              final w = state.playerById(state.witnessId);
              if (w != null && w.isBot && state.boardTiles.isNotEmpty) {
                final pick = state.boardTiles
                    .firstWhere(
                      (b) => b.tileId != CardCatalog.causeOfDeathTile.id,
                      orElse: () => state.boardTiles.last,
                    )
                    .tileId;
                return resolveSecretTestimonyWitnessPick(
                  state,
                  playerId: w.id,
                  boardTileId: pick,
                ).state;
              }
            } else if (sci != null && sci.isBot) {
              return resolveSecretTestimonyScientistMark(
                state,
                playerId: sci.id,
                optionIndex: _rng.nextInt(6),
              ).state;
            }
            return null;
        }

      case GamePhase.witnessHunt:
        final murderer = state.playerById(state.murdererId);
        if (murderer != null && murderer.isBot) {
          final candidates = state.players
              .where((p) =>
                  p.id != state.scientistId &&
                  p.id != state.murdererId &&
                  p.id != state.accompliceId)
              .toList();
          if (candidates.isNotEmpty) {
            final pick = candidates[_rng.nextInt(candidates.length)];
            return murdererGuessWitness(
              state,
              playerId: murderer.id,
              suspectedWitnessId: pick.id,
            ).state;
          }
        }
        return null;

      case GamePhase.lobby:
      case GamePhase.gameOver:
        return null;
    }
  }

  String _botInvestigationLine(GameState state, PlayerState speaker) {
    final others = state.players
        .where((p) => p.id != state.scientistId && p.id != speaker.id)
        .toList();
    if (others.isEmpty) return 'Analisando as pistas do Cientista Forense...';
    final suspect = others[_rng.nextInt(others.length)];
    final wName = CardCatalog.weaponById(
            suspect.weaponIds[_rng.nextInt(suspect.weaponIds.length)])
        .name;
    final cName = CardCatalog.clueById(
            suspect.clueIds[_rng.nextInt(suspect.clueIds.length)])
        .name;
    return 'Pelas pistas na mesa, acho suspeito ${suspect.name} com $wName e $cName.';
  }

  List<String> _computeSpeakingOrder(
      List<PlayerState> players, String scientistId) {
    final sciIdx = players.indexWhere((p) => p.id == scientistId);
    final order = <String>[];
    for (int offset = 1; offset < players.length; offset++) {
      order.add(players[(sciIdx + offset) % players.length].id);
    }
    return order;
  }

  List<String> _computeCounterClockwiseNonScientists(
      List<PlayerState> players, String scientistId) {
    final sciIdx = players.indexWhere((p) => p.id == scientistId);
    final order = <String>[];
    for (int offset = 1; offset < players.length; offset++) {
      final idx = (sciIdx - offset + players.length) % players.length;
      order.add(players[idx].id);
    }
    return order;
  }

  List<String> _drawNonEventTiles(List<String> deck, int count) {
    final picked = <String>[];
    final skippedEvents = <String>[];
    while (deck.isNotEmpty && picked.length < count) {
      final id = deck.removeAt(0);
      if (CardCatalog.scientistTileById(id).isEvent) {
        skippedEvents.add(id);
      } else {
        picked.add(id);
      }
    }
    // Reinsere os eventos pulados no baralho e reembaralha.
    if (skippedEvents.isNotEmpty) {
      deck.addAll(skippedEvents);
      deck.shuffle(_rng);
    }
    return picked;
  }

  bool _validOption(int index) => index >= 0 && index < 6;

  ChatMessage _sysMsg(String text) => ChatMessage(
        id: 'sys_${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(99999)}',
        senderId: 'system',
        senderName: 'Mesa',
        text: text,
        isSystem: true,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      );
}
