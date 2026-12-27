import 'dart:math';

import '../data/cn_catalog.dart';
import '../models/cn_models.dart';

class CnActionResult {
  final CnState state;
  final String? error;

  const CnActionResult(this.state, {this.error});
  bool get isOk => error == null;
}

class CnEngine {
  static const int handRefillSize = 5;

  final Random _random;
  int _seq = 0;

  CnEngine({Random? random}) : _random = random ?? Random();

  String _nextId(String prefix) {
    _seq++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_seq';
  }

  // ==================== LOBBY & SETUP ====================

  CnState createLobby({
    required String roomCode,
    required String roomName,
    required String hostIp,
    required int hostPort,
    required NetworkConnectionType connectionType,
    required bool isFourPlayer,
    required String hostId,
    required String hostName,
    CnFaction hostFaction = CnFaction.droplet,
  }) {
    final cleanName = hostName.trim().isEmpty ? 'Sábio 1' : hostName.trim();
    return CnState(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      isFourPlayer: isFourPlayer,
      phase: CnPhase.lobby,
      maxGold: isFourPlayer ? 20 : 12,
      apPerTurn: isFourPlayer ? 6 : 4,
      apRemaining: isFourPlayer ? 6 : 4,
      teamGold: isFourPlayer ? const [0, 4] : const [0, 3],
      players: [
        CnPlayer(
          id: hostId,
          name: cleanName,
          teamId: 0,
          faction: hostFaction,
          isHost: true,
        ),
      ],
      formations: [
        CnFormation.empty(isFourPlayer: isFourPlayer),
        CnFormation.empty(isFourPlayer: isFourPlayer),
      ],
      statusBanner:
          'Aguardando jogadores (${isFourPlayer ? "4 jogadores 2x2" : "2 jogadores 1x1"})...',
      log: ['Sala Command of Nature criada por $cleanName.'],
    );
  }

  CnActionResult addPlayer(
    CnState state, {
    required String playerId,
    required String name,
    bool isBot = false,
    CnFaction? preferredFaction,
  }) {
    if (state.phase != CnPhase.lobby) {
      return CnActionResult(state, error: 'A partida já começou.');
    }
    if (state.players.any((p) => p.id == playerId)) {
      return CnActionResult(state);
    }
    if (state.players.length >= state.targetPlayerCount) {
      return CnActionResult(state,
          error: 'Sala cheia (${state.targetPlayerCount} jogadores).');
    }

    final usedFactions = state.players.map((p) => p.faction).toSet();
    final faction = (preferredFaction != null &&
            !usedFactions.contains(preferredFaction) &&
            preferredFaction != CnFaction.neutral)
        ? preferredFaction
        : CnFactionExt.playable.firstWhere(
            (f) => !usedFactions.contains(f),
            orElse: () => CnFaction.leaf,
          );

    // Equilibra times (0 e 1)
    final t0 = state.teamPlayers(0).length;
    final t1 = state.teamPlayers(1).length;
    final teamId = t0 <= t1 ? 0 : 1;

    final cleanName = name.trim().isEmpty ? 'Sábio' : name.trim();
    final updated = [
      ...state.players,
      CnPlayer(
        id: playerId,
        name: cleanName,
        teamId: teamId,
        faction: faction,
        isBot: isBot,
      ),
    ];
    return CnActionResult(state.copyWith(
      players: updated,
      log: _appendLog(
          state.log, '$cleanName entrou com ${faction.displayName} (Time ${teamId + 1}).'),
    ));
  }

  CnActionResult selectFaction(
      CnState state, String playerId, CnFaction faction) {
    if (state.phase != CnPhase.lobby) {
      return CnActionResult(state, error: 'Facção só pode ser trocada no lobby.');
    }
    if (faction == CnFaction.neutral) {
      return CnActionResult(state, error: 'Escolha uma facção jogável.');
    }
    if (state.players.any((p) => p.id != playerId && p.faction == faction)) {
      return CnActionResult(state,
          error: 'Esta facção já foi escolhida por outro jogador.');
    }
    return CnActionResult(state.copyWith(
      players: state.players
          .map((p) => p.id == playerId ? p.copyWith(faction: faction) : p)
          .toList(),
    ));
  }

  CnActionResult switchTeam(CnState state, String playerId) {
    if (state.phase != CnPhase.lobby || !state.isFourPlayer) {
      return CnActionResult(state, error: 'Troca de time disponível no lobby 4P.');
    }
    final p = state.playerById(playerId);
    if (p == null) return CnActionResult(state, error: 'Jogador inválido.');
    final targetTeam = 1 - p.teamId;
    if (state.teamPlayers(targetTeam).length >= 2) {
      return CnActionResult(state, error: 'O Time ${targetTeam + 1} já está cheio.');
    }
    return CnActionResult(state.copyWith(
      players: state.players
          .map((x) => x.id == playerId ? x.copyWith(teamId: targetTeam) : x)
          .toList(),
    ));
  }

  CnActionResult removePlayer(CnState state, String playerId) {
    if (state.phase != CnPhase.lobby) {
      return CnActionResult(state, error: 'Não é possível remover em jogo.');
    }
    final target = state.playerById(playerId);
    if (target == null || target.isHost) {
      return CnActionResult(state, error: 'Não é possível remover o anfitrião.');
    }
    return CnActionResult(state.copyWith(
      players: state.players.where((p) => p.id != playerId).toList(),
      log: _appendLog(state.log, '${target.name} saiu do lobby.'),
    ));
  }

  CnActionResult fillWithBots(CnState state) {
    if (state.phase != CnPhase.lobby) {
      return CnActionResult(state, error: 'A partida já começou.');
    }
    const botNames = ['Bot Torrent', 'Bot Porella', 'Bot Gravel', 'Bot Cedar'];
    var next = state;
    int idx = 0;
    while (next.players.length < next.targetPlayerCount && idx < botNames.length) {
      final candidate = botNames[idx++];
      if (next.players.any((p) => p.name == candidate)) continue;
      final res = addPlayer(
        next,
        playerId: 'cnbot_${next.players.length + 1}_${_random.nextInt(9999)}',
        name: candidate,
        isBot: true,
      );
      if (!res.isOk) break;
      next = res.state;
    }
    return CnActionResult(next);
  }

  CnActionResult startGame(CnState state, {int? forceStartTeam}) {
    final needed = state.targetPlayerCount;
    if (state.players.length != needed) {
      return CnActionResult(
        state,
        error: 'Command of Nature exige exatamente $needed jogadores neste modo.',
      );
    }
    final t0 = state.teamPlayers(0);
    final t1 = state.teamPlayers(1);
    final perTeam = state.isFourPlayer ? 2 : 1;
    if (t0.length != perTeam || t1.length != perTeam) {
      return CnActionResult(
        state,
        error: 'Os dois times precisam ter exatamente $perTeam jogador(es) cada.',
      );
    }

    final elmDeck = CnCatalog.buildElementalMarketDeck()..shuffle(_random);
    final cmdDeck = CnCatalog.buildCommandMarketDeck()..shuffle(_random);
    final elmOpen = <CnCard>[
      for (int i = 0; i < 3 && elmDeck.isNotEmpty; i++) elmDeck.removeAt(0),
    ];
    final cmdOpen = <CnCard>[
      for (int i = 0; i < 3 && cmdDeck.isNotEmpty; i++) cmdDeck.removeAt(0),
    ];

    var form0 = CnFormation.empty(isFourPlayer: state.isFourPlayer);
    var form1 = CnFormation.empty(isFourPlayer: state.isFourPlayer);
    final readyPlayers = <CnPlayer>[];

    void setupHalf(CnPlayer p, int halfIndex, bool isTeam0) {
      final pack = CnCatalog.buildSagePack(p.faction, p.id);
      var f = isTeam0 ? form0 : form1;

      CnBoardUnit makeUnit(CnCard card) => CnBoardUnit(
            instanceId: _nextId('u'),
            card: card,
            ownerId: p.id,
          );

      // Posicionamento oficial (pág. 8-11):
      // Row I: 1 Básico | Row II: 2 Básicos | Row III: Guerreiro, Sábio (centro), Guerreiro
      f = f.withUnitAt(CnSlotCoord(1, halfIndex), makeUnit(pack.basics[0]));
      f = f.withUnitAt(
          CnSlotCoord(2, halfIndex * 2 + 0), makeUnit(pack.basics[1]));
      f = f.withUnitAt(
          CnSlotCoord(2, halfIndex * 2 + 1), makeUnit(pack.basics[2]));
      f = f.withUnitAt(
          CnSlotCoord(3, halfIndex * 3 + 0), makeUnit(pack.warriors[0]));
      f = f.withUnitAt(CnSlotCoord(3, halfIndex * 3 + 1), makeUnit(pack.sage));
      f = f.withUnitAt(
          CnSlotCoord(3, halfIndex * 3 + 2), makeUnit(pack.warriors[1]));

      if (isTeam0) {
        form0 = f;
      } else {
        form1 = f;
      }

      // Baralho inicial de 8 cartas: 4º Básico + 3º Guerreiro + 6 Comandos -> compra 5
      final personalDeck = <CnCard>[
        pack.basics[3],
        pack.warriors[2],
        ...pack.commands,
      ]..shuffle(_random);
      final initialHand = <CnCard>[
        for (int i = 0; i < handRefillSize && personalDeck.isNotEmpty; i++)
          personalDeck.removeAt(0),
      ];

      readyPlayers.add(p.copyWith(
        sageDefeated: false,
        level: 1,
        deck: personalDeck,
        hand: initialHand,
        discard: const [],
        championsOnBoard: pack.champions,
      ));
    }

    for (int i = 0; i < t0.length; i++) {
      setupHalf(t0[i], i, true);
    }
    for (int i = 0; i < t1.length; i++) {
      setupHalf(t1[i], i, false);
    }

    final firstTeam = forceStartTeam ?? _random.nextInt(2);
    final secondGold = state.isFourPlayer ? 4 : 3;
    final initialGold = [
      firstTeam == 0 ? 0 : secondGold,
      firstTeam == 1 ? 0 : secondGold,
    ];

    final initialized = state.copyWith(
      players: readyPlayers,
      formations: [form0, form1],
      elementalMarketDeck: elmDeck,
      elementalMarketDeckCount: elmDeck.length,
      elementalMarketOpen: elmOpen,
      commandMarketDeck: cmdDeck,
      commandMarketDeckCount: cmdDeck.length,
      commandMarketOpen: cmdOpen,
      activeTeamIndex: firstTeam,
      turnNumber: 1,
      maxGold: state.isFourPlayer ? 20 : 12,
      apPerTurn: state.isFourPlayer ? 6 : 4,
      apRemaining: state.isFourPlayer ? 6 : 4,
      factionActionUsedThisTurn: false,
      teamGold: initialGold,
      clearPendingCombat: true,
      clearPendingChoice: true,
      queuedTasks: const [],
      cleanupDonePlayerIds: const [],
      clearWinner: true,
      lastDrawSeq: 0,
      lastDrawPlayerId: null,
      log: [
        'Partida iniciada (${state.isFourPlayer ? "4P Duplas 2x2" : "2P Duelo 1x1"})!',
        'Time ${firstTeam + 1} começa com 0 ouro; Time ${(1 - firstTeam) + 1} começa com $secondGold de ouro.',
      ],
    );

    return CnActionResult(_enterPhase1Daybreak(initialized));
  }

  // ==================== FASE I: AMANHECER (DAYBREAK) ====================

  CnState _enterPhase1Daybreak(CnState state) {
    final teamId = state.activeTeamIndex;
    final otherTeamId = 1 - teamId;
    final updatedForm = state.formationForTeam(teamId).mapUnits((coord, unit) {
      return unit.copyWith(
        attackedThisTurn: false,
        performedRitualThisTurn: false,
        daybreakUsedThisTurn: false,
        startedTurnOnActiveRow: unit.isEffectActiveAtRow(coord.row),
        clearLastUsedCommand: true,
      );
    });
    final clearedOther = state
        .formationForTeam(otherTeamId)
        .mapUnits((coord, unit) => unit.copyWith(clearLastUsedCommand: true));
    final nextForms = [...state.formations];
    nextForms[teamId] = updatedForm;
    nextForms[otherTeamId] = clearedOther;

    final next = state.copyWith(
      phase: CnPhase.phase1Daybreak,
      resumePhase: CnPhase.phase1Daybreak,
      formations: nextForms,
      apRemaining: state.apPerTurn,
      factionActionUsedThisTurn: false,
      cleanupDonePlayerIds: const [],
      turnCardPlays: const [],
      clearPendingCombat: true,
      clearPendingChoice: true,
      statusBanner:
          'FASE I • AMANHECER (Time ${teamId + 1}): ative os efeitos de Sol na ordem desejada ou avance para Ações.',
      log: _appendLog(
          state.log, '--- Turno ${state.turnNumber} • Time ${teamId + 1} (Amanhecer) ---'),
    );
    return next;
  }

  List<CnSlotCoord> availableDaybreakSlots(CnState state) {
    if (state.phase != CnPhase.phase1Daybreak) return const [];
    final form = state.formationForTeam(state.activeTeamIndex);
    final out = <CnSlotCoord>[];
    for (final entry in form.occupiedEntries) {
      final u = entry.unit;
      if (u.card.timing == CnEffectTiming.daybreak &&
          !u.daybreakUsedThisTurn &&
          u.startedTurnOnActiveRow &&
          u.isEffectActiveAtRow(entry.coord.row)) {
        out.add(entry.coord);
      }
    }
    return out;
  }

  CnActionResult activateDaybreak(
      CnState state, String playerId, CnSlotCoord slot) {
    if (state.phase != CnPhase.phase1Daybreak) {
      return CnActionResult(state,
          error: 'Efeitos de Amanhecer só podem ser ativados na Fase I.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    final form = state.formationForTeam(actor.teamId);
    final unit = form.unitAt(slot);
    if (unit == null) return CnActionResult(state, error: 'Espaço vazio.');
    if (unit.card.timing != CnEffectTiming.daybreak ||
        unit.daybreakUsedThisTurn ||
        !unit.startedTurnOnActiveRow ||
        !unit.isEffectActiveAtRow(slot.row)) {
      return CnActionResult(state,
          error: 'Este Elemental não tem efeito de Amanhecer disponível nesta fileira.');
    }

    // Marca como usado neste turno
    var next = _updateUnit(
        state, actor.teamId, slot, unit.copyWith(daybreakUsedThisTurn: true));
    final ownerId = unit.ownerId;

    switch (unit.card.effectId) {
      case CnEffectId.sageDaybreak3Gold:
        next = _addTeamGold(next, actor.teamId, 3,
            reason: '${unit.card.name} (Amanhecer)');
        return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));

      case CnEffectId.stoneDefender:
        if (unit.shields > 0) {
          next = _addTeamGold(next, actor.teamId, unit.shields,
              reason: '${unit.card.name} (Amanhecer)');
        }
        return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));

      case CnEffectId.graniteRampart:
        if (unit.shields >= 1) {
          next = _drawPersonalCards(next, ownerId, 1,
              reason: 'Muralha de Granito');
        }
        return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));

      case CnEffectId.vixVanguard:
        if (unit.boosts >= 1) {
          next = _drawPersonalCards(next, ownerId, 1, reason: 'Vanguarda Vix');
        }
        return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));

      case CnEffectId.pearlKeeper:
        final count = unit.shields >= 1 ? 2 : 1;
        next = _drawPersonalCards(next, ownerId, count,
            reason: 'Guardião da Pérola');
        return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));

      case CnEffectId.onyxBearer:
        final r1 = _occupiedInRows(next.formationForTeam(actor.teamId), [1]);
        if (r1.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        if (r1.length == 1) {
          next = _addShields(next, actor.teamId, r1.first, 1,
              reason: 'Portador de Ônix');
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Portador de Ônix: escolha qual Elemental da Fileira I recebe +1 escudo:',
          contextKey: 'add_shield_1',
          targetTeamId: actor.teamId,
          allowedSlots: r1,
          resumePhase: CnPhase.phase1Daybreak,
        ));

      case CnEffectId.slumberJack:
        final r1 = _occupiedInRows(next.formationForTeam(actor.teamId), [1]);
        if (r1.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        if (r1.length == 1) {
          next = _addBoosts(next, actor.teamId, r1.first, 1,
              reason: 'Lenhador Sonolento');
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Lenhador Sonolento: escolha qual Elemental da Fileira I recebe +1 impulso:',
          contextKey: 'add_boost_1',
          targetTeamId: actor.teamId,
          allowedSlots: r1,
          resumePhase: CnPhase.phase1Daybreak,
        ));

      case CnEffectId.thornFencer:
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase1Daybreak,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseOption,
            chooserPlayerId: playerId,
            prompt: 'Esgrimista de Espinhos: escolha +1 Impulso ou +1 Escudo:',
            contextKey: 'thorn_fencer_choice',
            options: const ['+1 Impulso', '+1 Escudo'],
            meta: {'teamId': actor.teamId, 'slot': slot.toJson()},
          ),
        ));

      case CnEffectId.riverRogue:
        final r2 = _occupiedInRows(next.formationForTeam(actor.teamId), [2]);
        final r3 = _occupiedInRows(next.formationForTeam(actor.teamId), [3]);
        if (r2.isEmpty || r3.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Ladino do Rio (1/2): escolha 1 Elemental da Fileira II para trocar com a Fileira III:',
          contextKey: 'swap_row_step1',
          targetTeamId: actor.teamId,
          allowedSlots: r2,
          resumePhase: CnPhase.phase1Daybreak,
          meta: {'secondRow': 3, 'targetTeamId': actor.teamId},
        ));

      case CnEffectId.whirlWhipper:
        final r1 = _occupiedInRows(next.formationForTeam(actor.teamId), [1]);
        final r2 = _occupiedInRows(next.formationForTeam(actor.teamId), [2]);
        if (r1.isEmpty || r2.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Chicote do Redemoinho (1/2): escolha 1 Elemental da Fileira I para trocar com a Fileira II:',
          contextKey: 'swap_row_step1',
          targetTeamId: actor.teamId,
          allowedSlots: r1,
          resumePhase: CnPhase.phase1Daybreak,
          meta: {'secondRow': 2, 'targetTeamId': actor.teamId},
        ));

      case CnEffectId.bogBlight:
        // Move Bog Blight para o descarte e causa 3 de dano a Fileira I ou II inimiga!
        next = _moveBoardUnitToDiscard(next, actor.teamId, slot);
        final enemyTeam = 1 - actor.teamId;
        final targets = _occupiedInRows(next.formationForTeam(enemyTeam), [1, 2]);
        if (targets.isNotEmpty) {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'direct_damage_pick',
            playerId: playerId,
            data: {
              'dmg': 3,
              'rows': [1, 2],
              'reason': 'Praga do Pântano',
            },
          ));
        }
        return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));

      case CnEffectId.coinHunter:
        final connected = next
            .formationForTeam(actor.teamId)
            .connectedUnits(slot)
            .where((e) => !e.unit.card.isSage)
            .map((e) => e.coord)
            .toList();
        if (connected.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Caçador de Moedas: escolha 1 Elemental conectado para enviar ao descarte e ganhar 4 de ouro:',
          contextKey: 'coin_hunter_discard_unit',
          targetTeamId: actor.teamId,
          allowedSlots: connected,
          optional: true,
          resumePhase: CnPhase.phase1Daybreak,
        ));

      case CnEffectId.camouChameleon:
        final r2 = _occupiedInRows(next.formationForTeam(actor.teamId), [2]);
        if (r2.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase1Daybreak,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseMultipleSlots,
            chooserPlayerId: playerId,
            prompt: 'Camaleão Camuflado: escolha até 2 Elementais na Fileira II (+1 impulso cada):',
            contextKey: 'multi_add_boost_1',
            minCount: 1,
            maxCount: min(2, r2.length),
            targetTeamId: actor.teamId,
            allowedSlots: r2,
          ),
        ));

      case CnEffectId.craneConjurer:
        final enemyTeam = 1 - actor.teamId;
        final dmg = unit.boosts >= 1 ? 3 : 2;
        final targets = _occupiedInRows(next.formationForTeam(enemyTeam), [1, 2, 3]);
        if (targets.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Conjurador Grou: escolha um Elemental inimigo para causar $dmg de dano:',
          contextKey: 'deal_direct_dmg',
          targetTeamId: enemyTeam,
          allowedSlots: targets,
          resumePhase: CnPhase.phase1Daybreak,
          meta: {'dmg': dmg, 'reason': 'Conjurador Grou'},
        ));

      case CnEffectId.forageThumper:
        final owner = next.playerById(ownerId)!;
        if (owner.hand.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase1Daybreak,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseHandCards,
            chooserPlayerId: ownerId,
            prompt: 'Batedor da Floresta: descarte até 3 cartas para causar o mesmo dano na Fileira I inimiga:',
            contextKey: 'forage_thumper_discard',
            optional: true,
            minCount: 1,
            maxCount: min(3, owner.hand.length),
            allowedCardIds: owner.hand.map((c) => c.id).toList(),
            selectableCards: owner.hand,
          ),
        ));

      case CnEffectId.bambooBerserker:
        final owner = next.playerById(ownerId)!;
        if (owner.discard.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase1Daybreak,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseDiscardCard,
            chooserPlayerId: ownerId,
            prompt: 'Berserker de Bambu: escolha até 3 cartas do descarte para voltar à mão:',
            contextKey: 'discard_to_hand_multi',
            optional: true,
            minCount: 1,
            maxCount: min(3, owner.discard.length),
            allowedCardIds: owner.discard.map((c) => c.id).toList(),
            selectableCards: owner.discard,
          ),
        ));

      case CnEffectId.currentCrusher:
        final owner = next.playerById(ownerId)!;
        if (owner.hand.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase1Daybreak,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseHandCards,
            chooserPlayerId: ownerId,
            prompt: 'Esmagador da Correnteza: descarte até 2 cartas para comprar a mesma quantidade:',
            contextKey: 'current_crusher_discard',
            optional: true,
            minCount: 1,
            maxCount: min(2, owner.hand.length),
            allowedCardIds: owner.hand.map((c) => c.id).toList(),
            selectableCards: owner.hand,
          ),
        ));

      case CnEffectId.twineFeline:
        final owner = next.playerById(ownerId)!;
        if (owner.hand.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase1Daybreak,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseHandCards,
            chooserPlayerId: ownerId,
            prompt: 'Felino de Barbante: descarte 1 carta para dar +2 impulsos a um Elemental seu:',
            contextKey: 'twine_feline_discard',
            optional: true,
            minCount: 1,
            maxCount: 1,
            allowedCardIds: owner.hand.map((c) => c.id).toList(),
            selectableCards: owner.hand,
          ),
        ));

      case CnEffectId.gatorGuard:
        final connected = next
            .formationForTeam(actor.teamId)
            .connectedUnits(slot)
            .where((e) => e.unit.damage > 0)
            .map((e) => e.coord)
            .toList();
        if (connected.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        final heal = unit.shields >= 1 ? 3 : 2;
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Guarda Jacaré: escolha um Elemental conectado para remover até $heal de dano:',
          contextKey: 'heal_unit',
          targetTeamId: actor.teamId,
          allowedSlots: connected,
          resumePhase: CnPhase.phase1Daybreak,
          meta: {'amount': heal, 'reason': 'Guarda Jacaré'},
        ));

      case CnEffectId.rubyGuardian:
        final owner = next.playerById(ownerId)!;
        if (owner.hand.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase1Daybreak,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseHandCards,
            chooserPlayerId: ownerId,
            prompt: 'Guardião Rubi: descarte até 2 cartas para dar 2 escudos por carta a um Elemental seu:',
            contextKey: 'ruby_guardian_discard',
            optional: true,
            minCount: 1,
            maxCount: min(2, owner.hand.length),
            allowedCardIds: owner.hand.map((c) => c.id).toList(),
            selectableCards: owner.hand,
          ),
        ));

      case CnEffectId.birchHare:
        final connected = next
            .formationForTeam(actor.teamId)
            .connectedUnits(slot)
            .map((e) => e.coord)
            .toList();
        if (connected.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        final amount = unit.boosts >= 1 ? 3 : 2;
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Lebre de Bétula: escolha 1 Elemental conectado para receber +$amount impulsos:',
          contextKey: 'add_boost_n',
          targetTeamId: actor.teamId,
          allowedSlots: connected,
          resumePhase: CnPhase.phase1Daybreak,
          meta: {'amount': amount, 'reason': 'Lebre de Bétula'},
        ));

      case CnEffectId.oakLumbertron:
        final owner = next.playerById(ownerId)!;
        if (owner.hand.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
        }
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase1Daybreak,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseHandCards,
            chooserPlayerId: ownerId,
            prompt: 'Lumbertron de Carvalho: descarte até 3 cartas para dar +1 impulso na Fileira I por carta:',
            contextKey: 'oak_lumbertron_discard',
            optional: true,
            minCount: 1,
            maxCount: min(3, owner.hand.length),
            allowedCardIds: owner.hand.map((c) => c.id).toList(),
            selectableCards: owner.hand,
          ),
        ));

      case CnEffectId.redstone:
        final ownSlots = _occupiedInRows(
            next.formationForTeam(actor.teamId), [1, 2, 3]);
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Pedra Vermelha: escolha 1 Elemental da sua formação para ganhar +1 impulso e +1 escudo:',
          contextKey: 'add_boost_and_shield_1',
          targetTeamId: actor.teamId,
          allowedSlots: ownSlots,
          resumePhase: CnPhase.phase1Daybreak,
        ));

      default:
        return CnActionResult(_continuePipeline(next, CnPhase.phase1Daybreak));
    }
  }

  CnActionResult endPhase1(CnState state, String playerId) {
    if (state.phase != CnPhase.phase1Daybreak) {
      return CnActionResult(state, error: 'Você não está na Fase I.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    return CnActionResult(state.copyWith(
      phase: CnPhase.phase2Actions,
      resumePhase: CnPhase.phase2Actions,
      apRemaining: state.apPerTurn,
      factionActionUsedThisTurn: false,
      statusBanner:
          'FASE II • AÇÕES (Time ${actor.teamId + 1}): ${state.apPerTurn} AP disponíveis (Invocar, Comando, Trocar, Comprar ou Facção).',
    ));
  }

  // ==================== FASE II: AÇÕES (4 AP / 6 AP) ====================

  CnActionResult summonElemental(
    CnState state, {
    required String playerId,
    required String cardId,
    required CnSlotCoord targetSlot,
  }) {
    if (state.phase != CnPhase.phase2Actions) {
      return CnActionResult(state, error: 'Invocação permitida apenas na Fase II.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    if (state.apRemaining < 1) {
      return CnActionResult(state, error: 'Sem Pontos de Ação (AP) restantes.');
    }
    final card = _findCard(actor.hand, cardId);
    if (card == null || !card.isElemental) {
      return CnActionResult(state, error: 'Escolha um Elemental da sua mão.');
    }
    final form = state.formationForTeam(actor.teamId);
    final openSlots = form.openSlotsInFrontMostRow;
    if (!openSlots.contains(targetSlot)) {
      return CnActionResult(
        state,
        error: openSlots.isEmpty
            ? 'Sua formação está cheia!'
            : 'Regra de Invocação: você deve invocar na fileira mais à frente com espaço vazio (Fileira ${openSlots.first.row}).',
      );
    }

    final newHand = actor.hand.where((c) => c.id != cardId).toList();
    var next = _replacePlayer(state, actor.copyWith(hand: newHand)).copyWith(
      apRemaining: state.apRemaining - 1,
    );
    next = _placeElementalInFormation(next, actor.teamId, actor.id, card, targetSlot);
    next = _recordCardPlay(
      next,
      playerId: actor.id,
      playerName: actor.name,
      card: card,
      destination: 'formation',
    );
    return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
  }

  CnActionResult swapUnits(
    CnState state, {
    required String playerId,
    required CnSlotCoord slotA,
    required CnSlotCoord slotB,
  }) {
    if (state.phase != CnPhase.phase2Actions) {
      return CnActionResult(state, error: 'Trocar só é permitido na Fase II.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    if (state.apRemaining < 1) {
      return CnActionResult(state, error: 'Sem Pontos de Ação (AP) restantes.');
    }
    final form = state.formationForTeam(actor.teamId);
    final uA = form.unitAt(slotA);
    final uB = form.unitAt(slotB);
    if (uA == null || uB == null) {
      return CnActionResult(state, error: 'Ambos os espaços precisam ter Elementais.');
    }
    if (!form.isConnected(slotA, slotB)) {
      return CnActionResult(state,
          error: 'Você só pode trocar 2 Elementais CONECTADOS na formação.');
    }

    var next = state.copyWith(apRemaining: state.apRemaining - 1);
    next = _performSwap(next, actor.teamId, slotA, slotB, reason: '${actor.name} trocou');
    return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
  }

  CnActionResult drawAction(CnState state, String playerId) {
    if (state.phase != CnPhase.phase2Actions) {
      return CnActionResult(state, error: 'Comprar com AP só é permitido na Fase II.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    if (state.apRemaining < 1) {
      return CnActionResult(state, error: 'Sem Pontos de Ação (AP) restantes.');
    }
    var next = state.copyWith(apRemaining: state.apRemaining - 1);
    next = _drawPersonalCards(next, playerId, 1, reason: 'Ação Comprar (1 AP)');
    return CnActionResult(next);
  }

  CnActionResult useFactionAction(
      CnState state, String playerId, int unlockLevel) {
    if (state.phase != CnPhase.phase2Actions) {
      return CnActionResult(state, error: 'Ações de Facção só na Fase II.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    if (state.apRemaining < 1) {
      return CnActionResult(state, error: 'Sem AP restantes.');
    }
    if (state.factionActionUsedThisTurn) {
      return CnActionResult(state,
          error: 'Limite de apenas 1 Ação de Facção por turno!');
    }
    if (actor.sageDefeated) {
      return CnActionResult(state,
          error: 'Seu Sábio foi derrotado — você não pode mais usar Ações de Facção.');
    }
    if (actor.level < unlockLevel) {
      return CnActionResult(state,
          error: 'Requer Nível $unlockLevel (seu nível atual é ${actor.level}).');
    }

    var next = state.copyWith(
      apRemaining: state.apRemaining - 1,
      factionActionUsedThisTurn: true,
      log: _appendLog(
          state.log, '${actor.name} usou Ação de Facção Nv. $unlockLevel (${actor.faction.shortName})!'),
    );

    final ownForm = next.formationForTeam(actor.teamId);
    final enemyTeam = 1 - actor.teamId;
    final enemySlots = _occupiedInRows(next.formationForTeam(enemyTeam), [1, 2, 3]);

    switch (actor.faction) {
      case CnFaction.droplet:
        if (unlockLevel == 4) {
          next = _drawPersonalCards(next, playerId, 2, reason: 'Torrent Nv. 4');
          return CnActionResult(next);
        }
        if (unlockLevel == 6) {
          final all = _occupiedInRows(ownForm, [1, 2, 3]);
          if (all.length < 2) {
            return CnActionResult(state,
                error: 'Você precisa de pelo menos 2 Elementais na formação para trocar.');
          }
          return CnActionResult(_askSlotChoice(
            next,
            chooserId: playerId,
            prompt: 'Torrent Nv. 6 (1/2): escolha o 1º Elemental da sua formação para trocar livremente:',
            contextKey: 'free_swap_step1',
            targetTeamId: actor.teamId,
            allowedSlots: all,
            resumePhase: CnPhase.phase2Actions,
          ));
        }
        // Level 8: Row I: 4 DMG; Row II: 3 DMG; Row III: 2 DMG
        final sageCoord = ownForm.findSageCoord(actor.id);
        final dmg = sageCoord == null
            ? 2
            : (sageCoord.row == 1 ? 4 : (sageCoord.row == 2 ? 3 : 2));
        if (enemySlots.isEmpty) {
          return CnActionResult(state, error: 'Nenhum alvo inimigo disponível.');
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Torrent Nv. 8: escolha um Elemental inimigo para causar $dmg de dano:',
          contextKey: 'deal_direct_dmg',
          targetTeamId: enemyTeam,
          allowedSlots: enemySlots,
          resumePhase: CnPhase.phase2Actions,
          meta: {'dmg': dmg, 'reason': 'Torrent Nv. 8'},
        ));

      case CnFaction.leaf:
        if (unlockLevel == 4) {
          final attacks = actor.discard
              .where((c) =>
                  c.kind.isAttack &&
                  validAttackPairs(state, playerId, c).isNotEmpty)
              .toList();
          if (attacks.isEmpty) {
            return CnActionResult(state,
                error: 'Nenhum Comando de Ataque jogável na pilha de descarte (verifique fileiras e atacantes disponíveis).');
          }
          return CnActionResult(next.copyWith(
            phase: CnPhase.waitingChoice,
            resumePhase: CnPhase.phase2Actions,
            pendingChoice: CnPendingChoice(
              id: _nextId('ch'),
              kind: CnChoiceKind.chooseDiscardCard,
              chooserPlayerId: playerId,
              prompt: 'Porella Nv. 4: escolha um Comando de Ataque do descarte para jogar agora:',
              contextKey: 'porella_play_discard_attack',
              allowedCardIds: attacks.map((c) => c.id).toList(),
              selectableCards: attacks,
            ),
          ));
        }
        if (unlockLevel == 6) {
          if (actor.discard.isEmpty) {
            return CnActionResult(state,
                error: 'Sua pilha de descarte está vazia.');
          }
          return CnActionResult(next.copyWith(
            phase: CnPhase.waitingChoice,
            resumePhase: CnPhase.phase2Actions,
            pendingChoice: CnPendingChoice(
              id: _nextId('ch'),
              kind: CnChoiceKind.chooseDiscardCard,
              chooserPlayerId: playerId,
              prompt: 'Porella Nv. 6: escolha 1 carta do descarte para colocar no topo do baralho:',
              contextKey: 'porella_discard_to_deck_top',
              allowedCardIds: actor.discard.map((c) => c.id).toList(),
              selectableCards: actor.discard,
            ),
          ));
        }
        // Level 8: Move connected Elemental to Sage -> discard, then deal 3 DMG
        final sageCoord = ownForm.findSageCoord(actor.id);
        if (sageCoord == null) return CnActionResult(next);
        final connected = ownForm
            .connectedUnits(sageCoord)
            .where((e) => !e.unit.card.isSage)
            .map((e) => e.coord)
            .toList();
        if (connected.isEmpty) {
          return CnActionResult(state,
              error: 'Nenhum Elemental não-Sábio conectado ao seu Sábio.');
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Porella Nv. 8: escolha 1 Elemental conectado ao Sábio para descartar e causar 3 de dano:',
          contextKey: 'porella_lvl8_sac',
          targetTeamId: actor.teamId,
          allowedSlots: connected,
          resumePhase: CnPhase.phase2Actions,
        ));

      case CnFaction.pebble:
        if (unlockLevel == 4) {
          final sageCoord = ownForm.findSageCoord(actor.id);
          if (sageCoord != null) {
            for (final nb in ownForm.connectedUnits(sageCoord)) {
              if (nb.unit.card.faction == CnFaction.pebble) {
                next = _addShields(next, actor.teamId, nb.coord, 1,
                    reason: 'Gravel Nv. 4');
              }
            }
          }
          return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
        }
        if (unlockLevel == 6) {
          // Valida se há pelo menos 1 escudo antes de consumir AP
          final existingShields = ownForm.occupiedEntries
              .fold<int>(0, (sum, e) => sum + e.unit.shields);
          if (existingShields <= 0) {
            return CnActionResult(state,
                error: 'Não há escudos na sua formação para redistribuir.');
          }
          // Remove todos os escudos da formação e redistribui em Elementais escolhidos
          int totalShields = 0;
          for (final entry in ownForm.occupiedEntries) {
            if (entry.unit.shields > 0) {
              totalShields += entry.unit.shields;
              next = _removeAllShields(next, actor.teamId, entry.coord,
                  triggerOnRemove: true);
            }
          }
          for (int i = 0; i < totalShields; i++) {
            next = _enqueueTask(next, CnQueuedTask(
              type: 'pick_own_shield',
              playerId: playerId,
              data: {
                'amount': 1,
                'reason': 'Gravel Nv. 6 (Escudo ${i + 1}/$totalShields)',
              },
            ));
          }
          return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
        }
        // Level 8: Remove 1 or 2 shields from Sage -> 2 or 4 DMG
        final sageCoord = ownForm.findSageCoord(actor.id);
        final sage = sageCoord == null ? null : ownForm.unitAt(sageCoord);
        if (sage == null || sage.shields < 1 || enemySlots.isEmpty) {
          return CnActionResult(state,
              error: 'Seu Sábio precisa ter pelo menos 1 escudo para usar Gravel Nv. 8.');
        }
        final opts = [
          'Remover 1 escudo (2 DANO)',
          if (sage.shields >= 2) 'Remover 2 escudos (4 DANO)',
        ];
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase2Actions,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseOption,
            chooserPlayerId: playerId,
            prompt: 'Gravel Nv. 8: quantos escudos remover do Sábio?',
            contextKey: 'gravel_lvl8_shields',
            options: opts,
            meta: {'sageSlot': sageCoord!.toJson()},
          ),
        ));

      case CnFaction.twig:
        if (unlockLevel == 4) {
          final r1 = _occupiedInRows(ownForm, [1]);
          if (r1.isEmpty) return CnActionResult(next);
          if (r1.length == 1) {
            next = _addBoosts(next, actor.teamId, r1.first, 2,
                reason: 'Cedar Nv. 4');
            return CnActionResult(next);
          }
          return CnActionResult(_askSlotChoice(
            next,
            chooserId: playerId,
            prompt: 'Cedar Nv. 4: escolha qual Elemental da Fileira I recebe +2 impulsos:',
            contextKey: 'add_boost_n',
            targetTeamId: actor.teamId,
            allowedSlots: r1,
            resumePhase: CnPhase.phase2Actions,
            meta: {'amount': 2, 'reason': 'Cedar Nv. 4'},
          ));
        }
        if (unlockLevel == 6) {
          final ownSlots = _occupiedInRows(ownForm, [1, 2, 3]);
          return CnActionResult(_askSlotChoice(
            next,
            chooserId: playerId,
            prompt: 'Cedar Nv. 6: escolha um Elemental para ganhar +1 impulso por Elemental de Galho conectado:',
            contextKey: 'cedar_lvl6_target',
            targetTeamId: actor.teamId,
            allowedSlots: ownSlots,
            resumePhase: CnPhase.phase2Actions,
          ));
        }
        // Level 8: Remove 1/2/3 boosts from an Elemental -> 1/3/5 DMG
        final boosted = ownForm.occupiedEntries
            .where((e) => e.unit.boosts >= 1)
            .map((e) => e.coord)
            .toList();
        if (boosted.isEmpty || enemySlots.isEmpty) {
          return CnActionResult(state,
              error: 'Você precisa ter pelo menos 1 Elemental com impulsos na formação.');
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Cedar Nv. 8: escolha de qual Elemental remover até 3 impulsos para causar dano:',
          contextKey: 'cedar_lvl8_pick_unit',
          targetTeamId: actor.teamId,
          allowedSlots: boosted,
          resumePhase: CnPhase.phase2Actions,
        ));

      case CnFaction.neutral:
        return CnActionResult(next);
    }
  }

  /// Retorna pares válidos `(atacante, alvos possíveis)` para um Comando de Ataque.
  Map<CnSlotCoord, List<CnSlotCoord>> validAttackPairs(
    CnState state,
    String playerId,
    CnCard command,
  ) {
    final actor = state.playerById(playerId);
    if (actor == null || !command.kind.isAttack) return const {};
    final ownForm = state.formationForTeam(actor.teamId);
    final enemyForm = state.formationForTeam(1 - actor.teamId);
    final requiresSage = command.effectId == CnEffectId.mysticManuscript ||
        command.effectId == CnEffectId.forbiddenTablet ||
        command.effectId == CnEffectId.arcaneBolt ||
        command.effectId == CnEffectId.smokingBoom;

    final result = <CnSlotCoord, List<CnSlotCoord>>{};

    for (final entry in ownForm.occupiedEntries) {
      final u = entry.unit;
      if (u.attackedThisTurn) continue;
      if (requiresSage && (!u.card.isSage || u.ownerId != playerId)) continue;
      if (!command.activeRows.contains(entry.coord.row)) continue;

      final targets = <CnSlotCoord>[];
      if (command.effectId == CnEffectId.magicEtherStrike) {
        targets.addAll(_occupiedInRows(enemyForm, [1, 2, 3]));
      } else if (command.effectId == CnEffectId.distantDoubleStrike) {
        targets.addAll(_occupiedInRows(enemyForm, [2]));
      } else if (command.effectId == CnEffectId.smokingBoom) {
        targets.addAll(_occupiedInRows(enemyForm, [1, 2]));
      } else if (command.kind == CnCardKind.attackMelee) {
        targets.addAll(_occupiedInRows(enemyForm, [1]));
      } else if (command.rangeDistance == 2) {
        final targetRow = 3 - entry.coord.row; // 1->2, 2->1
        if (targetRow >= 1 && targetRow <= 3) {
          targets.addAll(_occupiedInRows(enemyForm, [targetRow]));
        }
      } else if (command.rangeDistance == 3) {
        final targetRow = 4 - entry.coord.row; // 1->3, 2->2, 3->1
        if (targetRow >= 1 && targetRow <= 3) {
          targets.addAll(_occupiedInRows(enemyForm, [targetRow]));
        }
      }

      if (targets.isNotEmpty) {
        result[entry.coord] = targets;
      }
    }
    return result;
  }

  /// Jogar um Comando da mão (Ataque, Utilidade ou Ritual) durante a Fase II.
  CnActionResult playCommand(
    CnState state, {
    required String playerId,
    required String cardId,
    CnSlotCoord? attackerSlot,
    List<CnSlotCoord> targetSlots = const [],
  }) {
    if (state.phase != CnPhase.phase2Actions) {
      return CnActionResult(state, error: 'Comandos de turno só podem ser jogados na Fase II.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    if (state.apRemaining < 1) {
      return CnActionResult(state, error: 'Sem Pontos de Ação (AP) restantes.');
    }
    final card = _findCard(actor.hand, cardId);
    if (card == null || !card.isCommand) {
      return CnActionResult(state, error: 'Comando inválido.');
    }
    if (card.kind == CnCardKind.instantCommand) {
      return CnActionResult(state,
          error: 'Comandos Instantâneos são jogados sem AP durante o turno do oponente.');
    }

    if (card.kind.isAttack) {
      return _initiateAttackCommand(
        state,
        actor: actor,
        card: card,
        attackerSlot: attackerSlot,
        targetSlots: targetSlots,
        spendAp: true,
        fromDiscard: false,
      );
    }

    if (card.kind == CnCardKind.ritualCommand) {
      return _playRitualCommand(state, actor: actor, card: card);
    }

    // Utility Command
    return _playUtilityCommand(state, actor: actor, card: card);
  }

  CnActionResult _initiateAttackCommand(
    CnState state, {
    required CnPlayer actor,
    required CnCard card,
    CnSlotCoord? attackerSlot,
    List<CnSlotCoord> targetSlots = const [],
    required bool spendAp,
    required bool fromDiscard,
  }) {
    final pairs = validAttackPairs(state, actor.id, card);
    if (pairs.isEmpty) {
      return CnActionResult(state,
          error: 'Nenhum Elemental disponível na fileira/alcance exigido (ou já atacou neste turno).');
    }

    // Se o cliente ainda não escolheu atacante ou alvo, solicita via waitingChoice!
    if (attackerSlot == null || !pairs.containsKey(attackerSlot)) {
      if (pairs.length == 1) {
        attackerSlot = pairs.keys.first;
      } else {
        return CnActionResult(_askSlotChoice(
          state,
          chooserId: actor.id,
          prompt: '${card.name}: escolha qual Elemental da sua formação vai atacar:',
          contextKey: 'pick_attack_attacker',
          targetTeamId: actor.teamId,
          allowedSlots: pairs.keys.toList(),
          optional: true,
          resumePhase: CnPhase.phase2Actions,
          meta: {
            'cardId': card.id,
            'spendAp': spendAp,
            'fromDiscard': fromDiscard,
          },
        ));
      }
    }

    final validTargets = pairs[attackerSlot]!;
    final maxTargets = card.effectId == CnEffectId.smokingBoom
        ? 3
        : (card.effectId == CnEffectId.distantDoubleStrike ? 2 : 1);

    List<CnSlotCoord> chosenTargets =
        targetSlots.where((t) => validTargets.contains(t)).toList();

    if (chosenTargets.isEmpty) {
      if (validTargets.length == 1 && maxTargets == 1) {
        chosenTargets = [validTargets.first];
      } else if (maxTargets > 1) {
        return CnActionResult(state.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase2Actions,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseMultipleSlots,
            chooserPlayerId: actor.id,
            prompt:
                '${card.name}: escolha até ${min(maxTargets, validTargets.length)} alvo(s) inimigo(s):',
            contextKey: 'pick_attack_targets',
            optional: true,
            minCount: 1,
            maxCount: min(maxTargets, validTargets.length),
            targetTeamId: 1 - actor.teamId,
            allowedSlots: validTargets,
            meta: {
              'cardId': card.id,
              'attackerSlot': attackerSlot.toJson(),
              'spendAp': spendAp,
              'fromDiscard': fromDiscard,
            },
          ),
        ));
      } else {
        return CnActionResult(_askSlotChoice(
          state,
          chooserId: actor.id,
          prompt: '${card.name}: escolha o Elemental inimigo alvo:',
          contextKey: 'pick_attack_targets',
          targetTeamId: 1 - actor.teamId,
          allowedSlots: validTargets,
          optional: true,
          resumePhase: CnPhase.phase2Actions,
          meta: {
            'cardId': card.id,
            'attackerSlot': attackerSlot.toJson(),
            'spendAp': spendAp,
            'fromDiscard': fromDiscard,
          },
        ));
      }
    }

    // Consome a carta e o AP
    var next = state;
    if (fromDiscard) {
      // Carta jogada do descarte permanece no topo do descarte
      next = _replacePlayer(
        next,
        actor.copyWith(
          discard: [...actor.discard.where((c) => c.id != card.id), card],
        ),
      );
    } else {
      next = _replacePlayer(
        next,
        actor.copyWith(
          hand: actor.hand.where((c) => c.id != card.id).toList(),
          discard: [...actor.discard, card],
        ),
      );
    }
    if (spendAp) {
      next = next.copyWith(apRemaining: next.apRemaining - 1);
    }

    // Marca atacante como já atacou neste turno e registra qual carta de ataque este personagem utilizou até o fim do turno!
    final ownForm = next.formationForTeam(actor.teamId);
    var attacker = ownForm.unitAt(attackerSlot)!;
    attacker = attacker.copyWith(
      attackedThisTurn: true,
      lastUsedCommandName: card.name,
      lastUsedCommandAssetPath: card.assetPath,
      lastUsedByPlayerName: actor.name,
    );
    next = _updateUnit(next, actor.teamId, attackerSlot, attacker);
    next = _recordCardPlay(
      next,
      playerId: actor.id,
      playerName: actor.name,
      card: card,
      destination: 'attack',
      actorUnitName: attacker.card.name,
    );

    // Calcula Dano Base conforme o Comando de Ataque + gatilhos de ataque!
    int baseDmg = attacker.card.str;
    switch (card.effectId) {
      case CnEffectId.farsightFrenzy:
      case CnEffectId.magicEtherStrike:
      case CnEffectId.reinforcedImpact:
        baseDmg = max(0, attacker.card.str - 1);
        break;
      case CnEffectId.focusedFury:
        final removedShields = attacker.shields;
        baseDmg = max(0, attacker.card.str - 1) + removedShields;
        if (removedShields > 0) {
          next = _removeAllShields(next, actor.teamId, attackerSlot,
              triggerOnRemove: true);
        }
        break;
      case CnEffectId.crusaderStrike:
        final sameFactionOthers = ownForm.occupiedEntries
            .where((e) =>
                e.coord != attackerSlot &&
                e.unit.card.faction == attacker.card.faction)
            .length;
        baseDmg = attacker.card.str + sameFactionOthers;
        break;
      case CnEffectId.distantDoubleStrike:
        baseDmg = max(0, attacker.card.str - 2);
        break;
      case CnEffectId.primitiveStrike:
        baseDmg = attacker.card.str + (attacker.card.isBasic ? 1 : 0);
        break;
      case CnEffectId.naturesWrath:
        baseDmg = attacker.card.str + (attacker.card.isBasic ? 2 : 0);
        break;
      case CnEffectId.grimBlade:
        baseDmg =
            attacker.card.str + (attacker.performedRitualThisTurn ? 2 : 0);
        break;
      case CnEffectId.mysticManuscript:
        baseDmg = actor.level;
        break;
      case CnEffectId.arcaneBolt:
        baseDmg = attacker.card.str + 3;
        break;
      case CnEffectId.forbiddenTablet:
        baseDmg = attacker.card.str + 4;
        break;
      default:
        break;
    }

    // Gatilho: Mordedor de Pinheiro (Row II): +1 FOR por dano sobre ele quando Row I faz ataque corpo a corpo
    if (card.kind == CnCardKind.attackMelee && attackerSlot.row == 1) {
      for (final e in next.formationForTeam(actor.teamId).occupiedEntries) {
        if (e.unit.card.effectId == CnEffectId.pineSnapper &&
            e.unit.isEffectActiveAtRow(e.coord.row) &&
            e.unit.damage > 0) {
          baseDmg += e.unit.damage;
        }
      }
    }

    // Gatilho: Sentinela Balançante (Row I): remove até 3 impulsos de conectados (+1 FOR cada)
    if (attacker.card.effectId == CnEffectId.swingingSentinel &&
        attacker.isEffectActiveAtRow(attackerSlot.row)) {
      int pulled = 0;
      for (final nb in next
          .formationForTeam(actor.teamId)
          .connectedUnits(attackerSlot)) {
        if (pulled >= 3) break;
        if (nb.unit.boosts > 0) {
          final take = min(nb.unit.boosts, 3 - pulled);
          pulled += take;
          next = _updateUnit(next, actor.teamId, nb.coord,
              nb.unit.copyWith(boosts: nb.unit.boosts - take));
        }
      }
      if (pulled > 0) {
        baseDmg += pulled;
        next = next.copyWith(
          log: _appendLog(next.log,
              'Sentinela Balançante absorveu $pulled impulso(s) conectado(s) (+$pulled FOR)!'),
        );
      }
    }

    // Gatilho: Escudeiro Bolota (Row I/II): ao atacar, coleta ouro igual à FOR
    if (attacker.card.effectId == CnEffectId.acornSquire &&
        attacker.isEffectActiveAtRow(attackerSlot.row)) {
      next = _addTeamGold(next, actor.teamId, attacker.card.str,
          reason: 'Escudeiro Bolota');
    }

    // Gatilho: Espinho Dorsal (Row I): quando outro Twig faz ataque à distância, +1 impulso
    if (card.kind == CnCardKind.attackRanged &&
        attacker.card.faction == CnFaction.twig) {
      for (final e in next.formationForTeam(actor.teamId).occupiedEntries) {
        if (e.coord != attackerSlot &&
            e.unit.card.effectId == CnEffectId.quillThornback &&
            e.unit.isEffectActiveAtRow(e.coord.row)) {
          next = _addBoosts(next, actor.teamId, e.coord, 1,
              reason: 'Espinho Dorsal');
        }
      }
    }

    // Gatilho: Minerador da Terra (Row I/II): ao atacar, +3 escudos a um conectado
    if (attacker.card.effectId == CnEffectId.terraMiner &&
        attacker.isEffectActiveAtRow(attackerSlot.row)) {
      final nbs = next
          .formationForTeam(actor.teamId)
          .connectedUnits(attackerSlot)
          .map((e) => e.coord)
          .toList();
      if (nbs.isNotEmpty) {
        next = _enqueueTask(next, CnQueuedTask(
          type: 'pick_slot_shield',
          playerId: actor.id,
          data: {
            'slots': nbs.map((s) => s.toJson()).toList(),
            'amount': 3,
            'reason': 'Minerador da Terra',
          },
        ));
      }
    }

    // Gatilho: Garra de Madeira (Row I): quando ataque corpo a corpo, +1 dano a até 2 inimigos na Fileira II
    if (card.kind == CnCardKind.attackMelee &&
        attacker.card.effectId == CnEffectId.lumberClaw &&
        attacker.isEffectActiveAtRow(attackerSlot.row)) {
      final r2Enemies =
          _occupiedInRows(next.formationForTeam(1 - actor.teamId), [2]);
      if (r2Enemies.isNotEmpty) {
        next = _enqueueTask(next, CnQueuedTask(
          type: 'multi_direct_dmg',
          playerId: actor.id,
          data: {
            'rows': [2],
            'maxTargets': 2,
            'dmg': 1,
            'reason': 'Garra de Madeira',
          },
        ));
      }
    }

    // Gatilhos do Defensor ao ser atacado: Virador de Marés, Doninha Geo, Garra Gargalhante, Puma Rúnico
    final defTeam = 1 - actor.teamId;
    final defForm = next.formationForTeam(defTeam);
    int autoReduction = 0;
    bool autoZero = false;

    for (final tSlot in chosenTargets) {
      final defUnit = defForm.unitAt(tSlot);
      if (defUnit == null) continue;
      if (defUnit.card.effectId == CnEffectId.tideTurner &&
          defUnit.isEffectActiveAtRow(tSlot.row)) {
        next = _drawPersonalCards(next, defUnit.ownerId, 1,
            reason: 'Virador de Marés (atacado)');
      }
      for (final e in defForm.occupiedEntries) {
        if (e.unit.card.effectId == CnEffectId.geoWeasel &&
            e.unit.isEffectActiveAtRow(e.coord.row)) {
          final gain = defUnit.card.faction == CnFaction.pebble ? 2 : 1;
          next = _addTeamGold(next, defTeam, gain, reason: 'Doninha Geo');
        }
        if (card.kind == CnCardKind.attackRanged &&
            e.unit.card.effectId == CnEffectId.cackleRipclaw &&
            e.unit.isEffectActiveAtRow(e.coord.row)) {
          autoReduction += 2;
        }
        if (card.kind == CnCardKind.attackMelee &&
            tSlot.row == 1 &&
            e.unit.card.effectId == CnEffectId.runePuma &&
            e.unit.isEffectActiveAtRow(e.coord.row)) {
          autoZero = true;
        }
      }
    }

    final refreshedAttacker =
        next.formationForTeam(actor.teamId).unitAt(attackerSlot)!;
    final combat = CnPendingCombat(
      attackerTeamId: actor.teamId,
      attackerPlayerId: actor.id,
      commandCard: card,
      isMelee: card.kind == CnCardKind.attackMelee,
      attackerSlot: attackerSlot,
      targetSlots: chosenTargets,
      baseDamage: baseDmg,
      attackerBoosts: refreshedAttacker.boosts,
      instantReduction: autoReduction,
      damageReducedToZero: autoZero,
      playedFromDiscard: fromDiscard,
    );

    next = next.copyWith(
      pendingCombat: combat,
      log: _appendLog(
        next.log,
        '${actor.name} atacou com ${attacker.card.name} usando ${card.name} (Base $baseDmg + Impulsos ${refreshedAttacker.boosts})!',
      ),
    );

    return CnActionResult(_evaluateInstantWindow(next));
  }

  // ==================== JANELA DE INSTANTÂNEOS & COMBATE ====================

  List<CnCard> eligibleInstantsForCombat(
      CnState state, String playerId, CnPendingCombat combat) {
    final p = state.playerById(playerId);
    if (p == null || p.teamId != combat.defenderTeamId) return const [];
    final defForm = state.formationForTeam(combat.defenderTeamId);
    final targetFactions = combat.targetSlots
        .map((s) => defForm.unitAt(s)?.card.faction)
        .whereType<CnFaction>()
        .toSet();

    return p.hand.where((c) {
      if (c.kind != CnCardKind.instantCommand) return false;
      switch (c.effectId) {
        case CnEffectId.naturalRestoration:
        case CnEffectId.naturalDefense:
        case CnEffectId.factionFortitude:
        case CnEffectId.protectivePlush:
          return true;
        case CnEffectId.staticBarrier:
          return p.hand.length >= 2; // precisa ter outra carta para descartar
        case CnEffectId.meleeShield:
          return combat.isMelee;
        case CnEffectId.rangedBarrier:
          return !combat.isMelee;
        case CnEffectId.dropletCharm:
          return targetFactions.contains(CnFaction.droplet);
        case CnEffectId.leafCharm:
          return targetFactions.contains(CnFaction.leaf);
        case CnEffectId.pebbleCharm:
          return targetFactions.contains(CnFaction.pebble);
        case CnEffectId.twigCharm:
          return targetFactions.contains(CnFaction.twig);
        default:
          return false;
      }
    }).toList();
  }

  CnState _evaluateInstantWindow(CnState state) {
    final combat = state.pendingCombat;
    if (combat == null) return state;

    final defenders = state.teamPlayers(combat.defenderTeamId);
    final waiting = <String>[];
    for (final d in defenders) {
      if (combat.defenderPassedIds.contains(d.id)) continue;
      if (eligibleInstantsForCombat(state, d.id, combat).isNotEmpty) {
        waiting.add(d.id);
      }
    }

    if (waiting.isEmpty) {
      // Antes de aplicar o dano, verifica protetores Rei Crustáceo e Acrobata do Terreno!
      final redirectPrompt = _maybePromptDamageRedirect(state, combat);
      if (redirectPrompt != null) return redirectPrompt;
      return _resolveCombat(state);
    }

    final names = waiting
        .map((id) => state.playerById(id)?.name ?? '')
        .where((s) => s.isNotEmpty)
        .join(', ');
    return state.copyWith(
      phase: CnPhase.instantWindow,
      statusBanner:
          'JANELA INSTANTÂNEA (0 AP): $names pode responder ao ataque ${combat.commandCard.name} ou passar.',
    );
  }

  /// Verifica se o defensor tem Rei Crustáceo (conectado ao alvo) ou Acrobata do Terreno (Fileira II protegendo Fileira I).
  CnState? _maybePromptDamageRedirect(CnState state, CnPendingCombat combat) {
    if (combat.rawIncomingBeforeShields <= 0) return null;
    if (combat.defenderPassedIds.contains('__redirect_checked__')) return null;

    final defForm = state.formationForTeam(combat.defenderTeamId);
    final options = <String>[];
    final actions = <Map<String, dynamic>>[];

    for (int i = 0; i < combat.targetSlots.length; i++) {
      final tSlot = combat.targetSlots[i];
      final target = defForm.unitAt(tSlot);
      if (target == null) continue;

      // 1) Rei Crustáceo (Fileiras I/II): conectado ao alvo -> troca de posição e recebe o dano
      for (final nb in defForm.connectedUnits(tSlot)) {
        if (nb.unit.card.effectId == CnEffectId.kingCrustacean &&
            nb.unit.isEffectActiveAtRow(nb.coord.row) &&
            nb.coord != tSlot) {
          options.add(
              'Rei Crustáceo (F${nb.coord.row}): trocar com ${target.card.name} e absorver dano');
          actions.add({
            'kind': 'kingCrustacean',
            'targetIndex': i,
            'targetSlot': tSlot.toJson(),
            'protectorSlot': nb.coord.toJson(),
          });
        }
      }

      // 2) Acrobata do Terreno (Fileira II): quando Fileira I fosse sofrer dano -> absorve no lugar
      if (tSlot.row == 1) {
        for (final e in defForm.occupiedEntries) {
          if (e.unit.card.effectId == CnEffectId.terrainTumbler &&
              e.unit.isEffectActiveAtRow(e.coord.row)) {
            options.add(
                'Acrobata do Terreno (F${e.coord.row}): receber dano no lugar de ${target.card.name}');
            actions.add({
              'kind': 'terrainTumbler',
              'targetIndex': i,
              'targetSlot': tSlot.toJson(),
              'protectorSlot': e.coord.toJson(),
            });
          }
        }
      }
    }

    if (options.isEmpty) return null;

    final defPlayers = state.teamPlayers(combat.defenderTeamId);
    final chooser = defPlayers.firstWhere(
      (p) => !p.isBot,
      orElse: () => defPlayers.first,
    );
    final markedCombat = combat.copyWith(
      defenderPassedIds: [...combat.defenderPassedIds, '__redirect_checked__'],
    );
    return state.copyWith(
      phase: CnPhase.waitingChoice,
      resumePhase: CnPhase.instantWindow,
      pendingCombat: markedCombat,
      pendingChoice: CnPendingChoice(
        id: _nextId('redir'),
        kind: CnChoiceKind.chooseOption,
        chooserPlayerId: chooser.id,
        prompt:
            'Proteção de Dano (${combat.rawIncomingBeforeShields} de dano chegando): deseja redirecionar?',
        contextKey: 'damage_redirect_react',
        options: ['Não redirecionar (dano normal)', ...options],
        meta: {'actions': actions},
      ),
      statusBanner:
          'PROTEÇÃO: ${chooser.name} pode ativar Rei Crustáceo / Acrobata do Terreno!',
    );
  }

  CnActionResult respondInstant(
    CnState state, {
    required String playerId,
    String? instantCardId,
  }) {
    if (state.phase != CnPhase.instantWindow || state.pendingCombat == null) {
      return CnActionResult(state, error: 'Nenhuma janela instantânea aberta.');
    }
    final combat = state.pendingCombat!;
    final p = state.playerById(playerId);
    if (p == null || p.teamId != combat.defenderTeamId) {
      return CnActionResult(state, error: 'Apenas o time defensor pode responder.');
    }

    if (instantCardId == null || instantCardId.isEmpty) {
      final updated = combat.copyWith(
        defenderPassedIds: [...combat.defenderPassedIds, playerId],
      );
      return CnActionResult(
          _evaluateInstantWindow(state.copyWith(pendingCombat: updated)));
    }

    final eligible = eligibleInstantsForCombat(state, playerId, combat);
    final card = _findCard(eligible, instantCardId);
    if (card == null) {
      return CnActionResult(state, error: 'Instantâneo inválido para este ataque.');
    }

    // Remove da mão; Pelúcia Protetora sai do jogo (ou se o atacante tiver Fragmento Nulo)
    final removeFromGame = card.effectId == CnEffectId.protectivePlush;
    var next = _replacePlayer(
      state,
      p.copyWith(
        hand: p.hand.where((c) => c.id != card.id).toList(),
        discard: removeFromGame ? p.discard : [...p.discard, card],
      ),
    );

    int red = combat.instantReduction;
    bool zero = combat.damageReducedToZero;
    final dropletCharms = [...combat.dropletCharmPlayerIds];

    switch (card.effectId) {
      case CnEffectId.naturalRestoration:
      case CnEffectId.naturalDefense:
        red += 1;
        break;
      case CnEffectId.meleeShield:
      case CnEffectId.rangedBarrier:
        red += 2;
        break;
      case CnEffectId.staticBarrier:
        red += 3;
        final updatedP = next.playerById(playerId)!;
        if (updatedP.hand.length == 1) {
          final disc = updatedP.hand.first;
          next = _replacePlayer(
            next,
            updatedP.copyWith(
              hand: const [],
              discard: [...updatedP.discard, disc],
            ),
          );
        } else if (updatedP.hand.length > 1) {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'static_barrier_discard',
            playerId: playerId,
            data: {'reason': 'Barreira Estática'},
          ));
        }
        break;
      case CnEffectId.factionFortitude:
        red += next.formationForTeam(combat.defenderTeamId).distinctFactionCount;
        break;
      case CnEffectId.protectivePlush:
        zero = true;
        break;
      case CnEffectId.dropletCharm:
        next = _drawPersonalCards(next, playerId, 1, reason: 'Amuleto da Gota');
        dropletCharms.add(playerId);
        break;
      case CnEffectId.leafCharm:
        next = _applyDamageToUnit(
          next,
          targetTeamId: combat.attackerTeamId,
          targetSlot: combat.attackerSlot,
          rawDamage: 1,
          attackerPlayerId: playerId,
          reason: 'Amuleto da Folha',
        );
        break;
      case CnEffectId.pebbleCharm:
        final others = next
            .formationForTeam(combat.defenderTeamId)
            .occupiedEntries
            .where((e) => !combat.targetSlots.contains(e.coord))
            .map((e) => e.coord)
            .toList();
        if (others.length == 1) {
          next = _addShields(next, combat.defenderTeamId, others.first, 1,
              reason: 'Amuleto do Seixo');
        } else if (others.length > 1) {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'pick_slot_shield',
            playerId: playerId,
            data: {
              'slots': others.map((s) => s.toJson()).toList(),
              'amount': 1,
              'reason': 'Amuleto do Seixo',
            },
          ));
        }
        break;
      case CnEffectId.twigCharm:
        final others = next
            .formationForTeam(combat.defenderTeamId)
            .occupiedEntries
            .where((e) => !combat.targetSlots.contains(e.coord))
            .map((e) => e.coord)
            .toList();
        if (others.length == 1) {
          next = _addBoosts(next, combat.defenderTeamId, others.first, 1,
              reason: 'Amuleto de Galho');
        } else if (others.length > 1) {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'pick_slot_boost',
            playerId: playerId,
            data: {
              'slots': others.map((s) => s.toJson()).toList(),
              'amount': 1,
              'reason': 'Amuleto de Galho',
            },
          ));
        }
        break;
      default:
        break;
    }

    // Gatilho Fragmento Nulo (Null Shard): time atacante pode jogar 0 AP para remover este Instantâneo do jogo!
    if (!removeFromGame) {
      for (final attPlayer in next.teamPlayers(combat.attackerTeamId)) {
        final nullShard = attPlayer.hand
            .where((c) => c.effectId == CnEffectId.nullShard)
            .toList();
        if (nullShard.isNotEmpty) {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'null_shard_react',
            playerId: attPlayer.id,
            data: {
              'nullShardCardId': nullShard.first.id,
              'targetPlayerId': playerId,
              'targetInstantCardId': card.id,
              'targetInstantName': card.name,
            },
          ));
          break;
        }
      }
    }

    final updatedCombat = combat.copyWith(
      instantReduction: red,
      damageReducedToZero: zero,
      playedInstantNames: [...combat.playedInstantNames, card.name],
      dropletCharmPlayerIds: dropletCharms,
    );

    next = next.copyWith(
      pendingCombat: updatedCombat,
      log: _appendLog(
          next.log, '${p.name} respondeu com Instantâneo ${card.name} (0 AP)!'),
    );
    next = _recordCardPlay(
      next,
      playerId: p.id,
      playerName: p.name,
      card: card,
      destination: 'instant',
    );

    return CnActionResult(_continuePipeline(next, CnPhase.instantWindow));
  }

  CnState _resolveCombat(CnState state) {
    final combat = state.pendingCombat!;
    var next = state.copyWith(clearPendingCombat: true);
    final rawBeforeShields = combat.rawIncomingBeforeShields;

    // Remove todos os impulsos do atacante após atacar (EXCETO Leopardo da Calamidade!)
    final attUnit =
        next.formationForTeam(combat.attackerTeamId).unitAt(combat.attackerSlot);
    if (attUnit != null && attUnit.boosts > 0) {
      final keepBoosts =
          attUnit.card.effectId == CnEffectId.calamityLeopard &&
              attUnit.isEffectActiveAtRow(combat.attackerSlot.row);
      if (!keepBoosts) {
        next = _updateUnit(next, combat.attackerTeamId, combat.attackerSlot,
            attUnit.copyWith(boosts: 0));
      }
    }

    bool dealtAnyDamage = false;
    bool defeatedAny = false;
    bool defeatedRow1 = false;
    final meteorSplashFactions = <CnFaction>{};
    final meteorHitIds = <String>{};

    for (final tSlot in combat.targetSlots) {
      var target = next.formationForTeam(combat.defenderTeamId).unitAt(tSlot);
      if (target == null) continue;
      meteorHitIds.add(target.instanceId);
      meteorSplashFactions.add(target.card.faction);

      final actualSlot = tSlot;
      final wasDefeatedBefore = target.isDefeated;
      final beforeDmg = target.damage;
      next = _applyDamageToUnit(
        next,
        targetTeamId: combat.defenderTeamId,
        targetSlot: actualSlot,
        rawDamage: rawBeforeShields,
        attackerPlayerId: combat.attackerPlayerId,
        reason: combat.commandCard.name,
      );
      final afterTarget =
          next.formationForTeam(combat.defenderTeamId).unitAt(actualSlot);
      if (afterTarget == null) {
        dealtAnyDamage = true;
        if (!wasDefeatedBefore) {
          defeatedAny = true;
          if (actualSlot.row == 1) defeatedRow1 = true;
          for (final dcPid in combat.dropletCharmPlayerIds) {
            next = _drawPersonalCards(next, dcPid, 1,
                reason: 'Amuleto da Gota (bônus derrota)');
          }
        }
      } else if (afterTarget.damage > beforeDmg) {
        dealtAnyDamage = true;
      }
      if (next.phase == CnPhase.gameOver) return next;
    }

    // Efeitos pós-ataque dos Comandos
    if (combat.commandCard.effectId == CnEffectId.guardianShot) {
      if (next.formationForTeam(combat.attackerTeamId).unitAt(combat.attackerSlot) !=
          null) {
        next = _addShields(next, combat.attackerTeamId, combat.attackerSlot, 1,
            reason: 'Disparo Guardião');
      }
    } else if (combat.commandCard.effectId == CnEffectId.reinforcedImpact) {
      if (next.formationForTeam(combat.attackerTeamId).unitAt(combat.attackerSlot) !=
          null) {
        next = _addShields(next, combat.attackerTeamId, combat.attackerSlot, 2,
            reason: 'Impacto Reforçado');
      }
    } else if (combat.commandCard.effectId == CnEffectId.eclipseScythe) {
      final nbs = next
          .formationForTeam(combat.attackerTeamId)
          .connectedUnits(combat.attackerSlot)
          .map((e) => e.coord)
          .toList();
      if (nbs.isNotEmpty) {
        next = _enqueueTask(next, CnQueuedTask(
          type: 'pick_slot_boost',
          playerId: combat.attackerPlayerId,
          data: {
            'slots': nbs.map((s) => s.toJson()).toList(),
            'amount': 1,
            'reason': 'Foice do Eclipse',
          },
        ));
      }
    } else if (combat.commandCard.effectId == CnEffectId.meteorArrow &&
        combat.instantReduction == 0 &&
        !combat.damageReducedToZero) {
      // Se o dano não foi reduzido, causa 1 de dano a todos os outros inimigos da mesma facção
      for (final e
          in next.formationForTeam(combat.defenderTeamId).occupiedEntries) {
        if (!meteorHitIds.contains(e.unit.instanceId) &&
            meteorSplashFactions.contains(e.unit.card.faction)) {
          next = _applyDamageToUnit(
            next,
            targetTeamId: combat.defenderTeamId,
            targetSlot: e.coord,
            rawDamage: 1,
            attackerPlayerId: combat.attackerPlayerId,
            reason: 'Flecha Meteoro (impacto em área)',
          );
          if (next.phase == CnPhase.gameOver) return next;
        }
      }
    }

    // Gatilhos pós-dano / pós-derrota do Elemental atacante
    final freshAtt =
        next.formationForTeam(combat.attackerTeamId).unitAt(combat.attackerSlot);
    if (freshAtt != null && freshAtt.isEffectActiveAtRow(combat.attackerSlot.row)) {
      if (dealtAnyDamage) {
        if (freshAtt.card.effectId == CnEffectId.jadeTitan) {
          final sageC = next
              .formationForTeam(combat.attackerTeamId)
              .findSageCoord(freshAtt.ownerId);
          if (sageC != null) {
            next = _addShields(next, combat.attackerTeamId, sageC, 1,
                reason: 'Titã de Jade');
          }
        }
        if (freshAtt.card.effectId == CnEffectId.splinterStinger) {
          next = _addBoosts(next, combat.attackerTeamId, combat.attackerSlot, 1,
              reason: 'Ferrão de Lasca');
        }
        if (freshAtt.card.effectId == CnEffectId.roamingRazor) {
          final nbs = next
              .formationForTeam(combat.attackerTeamId)
              .connectedUnits(combat.attackerSlot)
              .map((e) => e.coord)
              .toList();
          if (nbs.isNotEmpty) {
            next = _enqueueTask(next, CnQueuedTask(
              type: 'swap_with_unit',
              playerId: combat.attackerPlayerId,
              data: {
                'origin': combat.attackerSlot.toJson(),
                'candidates': nbs.map((s) => s.toJson()).toList(),
                'optional': false,
                'reason': 'Lâmina Errante',
              },
            ));
          }
        }
      }
      if (defeatedAny) {
        if (freshAtt.card.effectId == CnEffectId.hornedHollow) {
          next = _updateUnit(next, combat.attackerTeamId, combat.attackerSlot,
              freshAtt.copyWith(damage: 0));
          next = next.copyWith(
            log: _appendLog(next.log,
                'Oco Chifrudo curou todo o seu dano após derrotar um inimigo!'),
          );
        }
        if (freshAtt.card.effectId == CnEffectId.solemnSwiper && defeatedRow1) {
          final r2 = _occupiedInRows(
              next.formationForTeam(combat.attackerTeamId), [2]);
          for (final s in r2.take(2)) {
            next = _addBoosts(next, combat.attackerTeamId, s, 1,
                reason: 'Gato Solene');
          }
        }
        if (freshAtt.card.effectId == CnEffectId.komodoKin) {
          final owner = next.playerById(freshAtt.ownerId)!;
          final discElms = owner.discard.where((c) => c.isElemental).toList();
          final openSlots =
              next.formationForTeam(combat.attackerTeamId).openSlotsInFrontMostRow;
          if (discElms.isNotEmpty && openSlots.isNotEmpty) {
            next = _enqueueTask(next, CnQueuedTask(
              type: 'revive_from_discard',
              playerId: freshAtt.ownerId,
              data: {'reason': 'Parente Komodo'},
            ));
          }
        }
      }
    }

    return _continuePipeline(next, CnPhase.phase2Actions);
  }

  // ==================== COMANDOS DE UTILIDADE & RITUAL ====================

  CnActionResult _playUtilityCommand(
    CnState state, {
    required CnPlayer actor,
    required CnCard card,
  }) {
    var next = _replacePlayer(
      state,
      actor.copyWith(
        hand: actor.hand.where((c) => c.id != card.id).toList(),
        discard: [...actor.discard, card],
      ),
    ).copyWith(
      apRemaining: state.apRemaining - 1,
      log: _appendLog(
          state.log, '${actor.name} jogou Comando de Utilidade ${card.name}!'),
    );
    next = _recordCardPlay(
      next,
      playerId: actor.id,
      playerName: actor.name,
      card: card,
      destination: 'utility',
    );

    final enemyTeam = 1 - actor.teamId;

    switch (card.effectId) {
      case CnEffectId.unityStrike:
        final dmg = next.formationForTeam(actor.teamId).distinctFactionCount;
        final targets = _occupiedInRows(next.formationForTeam(enemyTeam), [1]);
        if (targets.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
        }
        if (targets.length == 1) {
          next = _applyDamageToUnit(
            next,
            targetTeamId: enemyTeam,
            targetSlot: targets.first,
            rawDamage: dmg,
            attackerPlayerId: actor.id,
            reason: 'Golpe da Unidade ($dmg facções)',
          );
          return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: actor.id,
          prompt: 'Golpe da Unidade: escolha qual inimigo da Fileira I sofre $dmg de dano:',
          contextKey: 'deal_direct_dmg',
          targetTeamId: enemyTeam,
          allowedSlots: targets,
          resumePhase: CnPhase.phase2Actions,
          meta: {'dmg': dmg, 'reason': 'Golpe da Unidade'},
        ));

      case CnEffectId.obliterate:
        final targets =
            _occupiedInRows(next.formationForTeam(enemyTeam), [1, 2, 3]);
        if (targets.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: actor.id,
          prompt: 'Obliterar: escolha um Elemental inimigo (remove impulsos/escudos e causa 2 de dano):',
          contextKey: 'obliterate_target',
          targetTeamId: enemyTeam,
          allowedSlots: targets,
          resumePhase: CnPhase.phase2Actions,
        ));

      case CnEffectId.elementalIncantation:
        final fresh = next.playerById(actor.id)!;
        if (fresh.hand.length < 3) {
          return CnActionResult(state,
              error: 'Encantamento Elemental exige descartar 3 cartas da sua mão.');
        }
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase2Actions,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseHandCards,
            chooserPlayerId: actor.id,
            prompt: 'Encantamento Elemental: descarte exatamente 3 cartas para causar 1 de dano em até 6 inimigos:',
            contextKey: 'elemental_incantation_discard',
            minCount: 3,
            maxCount: 3,
            allowedCardIds: fresh.hand.map((c) => c.id).toList(),
            selectableCards: fresh.hand,
          ),
        ));

      case CnEffectId.exchangeOfNature:
        final r1 = _occupiedInRows(next.formationForTeam(actor.teamId), [1]);
        final r3 = _occupiedInRows(next.formationForTeam(actor.teamId), [3]);
        if (r1.isEmpty || r3.isEmpty) {
          return CnActionResult(state,
              error: 'É necessário ter Elementais na Fileira I e na Fileira III.');
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: actor.id,
          prompt: 'Troca da Natureza (1/2): escolha 1 Elemental da Fileira I para trocar com a Fileira III:',
          contextKey: 'swap_row_step1',
          targetTeamId: actor.teamId,
          allowedSlots: r1,
          resumePhase: CnPhase.phase2Actions,
          meta: {'secondRow': 3, 'targetTeamId': actor.teamId},
        ));

      case CnEffectId.elementalSwap:
        final r1 = _occupiedInRows(next.formationForTeam(enemyTeam), [1]);
        final r2 = _occupiedInRows(next.formationForTeam(enemyTeam), [2]);
        if (r1.isEmpty || r2.isEmpty) {
          return CnActionResult(state,
              error: 'O oponente precisa ter Elementais na Fileira I e II.');
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: actor.id,
          prompt: 'Troca Elemental (1/2): escolha 1 Elemental da Fileira I inimiga para trocar com a Fileira II:',
          contextKey: 'swap_row_step1',
          targetTeamId: enemyTeam,
          allowedSlots: r1,
          resumePhase: CnPhase.phase2Actions,
          meta: {'secondRow': 2, 'targetTeamId': enemyTeam},
        ));

      default:
        return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
    }
  }

  CnActionResult _playRitualCommand(
    CnState state, {
    required CnPlayer actor,
    required CnCard card,
    List<CnSlotCoord>? chosenGroup,
  }) {
    final minCount = card.ritualMinCount ?? 3;
    final form = state.formationForTeam(actor.teamId);
    final groups = form.connectedFactionGroups(minCount);
    if (groups.isEmpty) {
      return CnActionResult(
        state,
        error:
            'Ritual exige pelo menos $minCount Elementais CONECTADOS da mesma facção na sua formação!',
      );
    }

    if (chosenGroup == null && groups.length > 1) {
      final opts = <String>[];
      final serializedGroups = <List<Map<String, dynamic>>>[];
      for (final g in groups) {
        final f = form.unitAt(g.first)?.card.faction ?? CnFaction.neutral;
        opts.add('Grupo ${f.shortName} (${g.length} conectados)');
        serializedGroups.add(g.map((s) => s.toJson()).toList());
      }
      return CnActionResult(state.copyWith(
        phase: CnPhase.waitingChoice,
        resumePhase: CnPhase.phase2Actions,
        pendingChoice: CnPendingChoice(
          id: _nextId('ch'),
          kind: CnChoiceKind.chooseOption,
          chooserPlayerId: actor.id,
          prompt: '${card.name}: escolha qual grupo conectado realiza o Ritual:',
          contextKey: 'ritual_group_pick',
          optional: true,
          options: opts,
          meta: {'cardId': card.id, 'groups': serializedGroups},
        ),
      ));
    }

    // Usa o grupo conectado qualificado (marca participantes como performedRitualThisTurn = true)
    final ritualSlots = chosenGroup ?? groups.first;
    var next = _replacePlayer(
      state,
      actor.copyWith(
        hand: actor.hand.where((c) => c.id != card.id).toList(),
        discard: [...actor.discard, card],
      ),
    ).copyWith(
      apRemaining: state.apRemaining - 1,
      log: _appendLog(
          state.log, '${actor.name} realizou o Ritual ${card.name} ($minCount+ conectados)!'),
    );

    // Marca participantes (incluindo carta de ritual se ainda não atacaram) e ativa gatilhos de Ritual
    next = _recordCardPlay(
      next,
      playerId: actor.id,
      playerName: actor.name,
      card: card,
      destination: 'ritual',
    );
    for (final s in ritualSlots) {
      final u = next.formationForTeam(actor.teamId).unitAt(s);
      if (u == null) continue;
      next = _updateUnit(
          next,
          actor.teamId,
          s,
          u.copyWith(
            performedRitualThisTurn: true,
            lastUsedCommandName: u.lastUsedCommandName ?? card.name,
            lastUsedCommandAssetPath:
                u.lastUsedCommandAssetPath ?? card.assetPath,
            lastUsedByPlayerName: u.lastUsedByPlayerName ?? actor.name,
          ));
      if (u.card.effectId == CnEffectId.woodBeak &&
          u.isEffectActiveAtRow(s.row)) {
        next = _addBoosts(next, actor.teamId, s, 3, reason: 'Bico de Madeira');
      }
      if (u.card.effectId == CnEffectId.cobraKing &&
          u.isEffectActiveAtRow(s.row)) {
        next = _addBoosts(next, actor.teamId, s, 1, reason: 'Rei Cobra');
        next = _addShields(next, actor.teamId, s, 1, reason: 'Rei Cobra');
      }
      if (u.card.effectId == CnEffectId.stoneScoundrel &&
          u.isEffectActiveAtRow(s.row)) {
        for (final pSlot in ritualSlots) {
          next = _addShields(next, actor.teamId, pSlot, 1,
              reason: 'Patife de Pedra');
        }
      }
      if (u.card.effectId == CnEffectId.aquaAcrobat &&
          u.isEffectActiveAtRow(s.row)) {
        final nbs = next
            .formationForTeam(actor.teamId)
            .connectedUnits(s)
            .map((e) => e.coord)
            .toList();
        if (nbs.isNotEmpty) {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'swap_with_unit',
            playerId: actor.id,
            data: {
              'origin': s.toJson(),
              'candidates': nbs.map((x) => x.toJson()).toList(),
              'optional': true,
              'reason': 'Acrobata Aquático',
            },
          ));
        }
      }
    }
    for (final e in next.formationForTeam(actor.teamId).occupiedEntries) {
      if (e.unit.card.effectId == CnEffectId.wickerWeasel &&
          e.unit.isEffectActiveAtRow(e.coord.row)) {
        next = _addBoosts(next, actor.teamId, e.coord, 1,
            reason: 'Doninha de Vime');
      }
    }

    final hasTwoBasics =
        next.formationForTeam(actor.teamId).basicElementalCount >= 2;
    final enemyTeam = 1 - actor.teamId;

    switch (card.effectId) {
      case CnEffectId.dropletDivination:
        if (hasTwoBasics) {
          next = _drawPersonalCards(next, actor.id, 3,
              reason: 'Adivinhação da Gota');
        }
        return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));

      case CnEffectId.leafLullaby:
        final fresh = next.playerById(actor.id)!;
        if (hasTwoBasics && fresh.discard.isNotEmpty) {
          return CnActionResult(next.copyWith(
            phase: CnPhase.waitingChoice,
            resumePhase: CnPhase.phase2Actions,
            pendingChoice: CnPendingChoice(
              id: _nextId('ch'),
              kind: CnChoiceKind.chooseDiscardCard,
              chooserPlayerId: actor.id,
              prompt: 'Canção de Ninar da Folha: escolha até 2 cartas do descarte para sua mão:',
              contextKey: 'discard_to_hand_multi',
              optional: true,
              minCount: 1,
              maxCount: min(2, fresh.discard.length),
              allowedCardIds: fresh.discard.map((c) => c.id).toList(),
              selectableCards: fresh.discard,
            ),
          ));
        }
        return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));

      case CnEffectId.pebbleProtection:
        if (hasTwoBasics) {
          final r12 =
              _occupiedInRows(next.formationForTeam(actor.teamId), [1, 2]);
          if (r12.isNotEmpty) {
            return CnActionResult(_askSlotChoice(
              next,
              chooserId: actor.id,
              prompt: 'Proteção do Seixo: escolha 1 Elemental na Fileira I ou II (+2 escudos):',
              contextKey: 'add_shield_n',
              targetTeamId: actor.teamId,
              allowedSlots: r12,
              resumePhase: CnPhase.phase2Actions,
              meta: {'amount': 2, 'reason': 'Proteção do Seixo'},
            ));
          }
        }
        return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));

      case CnEffectId.twigTradition:
        if (hasTwoBasics) {
          final r1 = _occupiedInRows(next.formationForTeam(actor.teamId), [1]);
          if (r1.length == 1) {
            next = _addBoosts(next, actor.teamId, r1.first, 2,
                reason: 'Tradição do Galho');
          } else if (r1.length > 1) {
            next = _enqueueTask(next, CnQueuedTask(
              type: 'pick_slot_boost',
              playerId: actor.id,
              data: {
                'slots': r1.map((s) => s.toJson()).toList(),
                'amount': 2,
                'reason': 'Tradição do Galho',
              },
            ));
          }
        }
        return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));

      case CnEffectId.divineDelight:
        next = _addTeamGold(next, actor.teamId, 6, reason: 'Deleite Divino');
        return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));

      case CnEffectId.divineComet:
        final r3 = _occupiedInRows(next.formationForTeam(enemyTeam), [3]);
        if (r3.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: actor.id,
          prompt: 'Cometa Divino: escolha um Elemental na Fileira III inimiga (4 de dano):',
          contextKey: 'deal_direct_dmg',
          targetTeamId: enemyTeam,
          allowedSlots: r3,
          resumePhase: CnPhase.phase2Actions,
          meta: {'dmg': 4, 'reason': 'Cometa Divino'},
        ));

      case CnEffectId.astralStars:
        final enemies =
            _occupiedInRows(next.formationForTeam(enemyTeam), [1, 2, 3]);
        for (final s in enemies.take(6)) {
          next = _applyDamageToUnit(
            next,
            targetTeamId: enemyTeam,
            targetSlot: s,
            rawDamage: 1,
            attackerPlayerId: actor.id,
            reason: 'Estrelas Astrais',
          );
          if (next.phase == CnPhase.gameOver) return CnActionResult(next);
        }
        return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));

      case CnEffectId.empoweringEye:
        final usedForRitual = ritualSlots.length > minCount
            ? ritualSlots.take(minCount).toList()
            : ritualSlots;
        final nonParticipants = next
            .formationForTeam(actor.teamId)
            .occupiedEntries
            .where((e) => !usedForRitual.contains(e.coord))
            .map((e) => e.coord)
            .toList();
        if (nonParticipants.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: actor.id,
          prompt: 'Olho Fortalecedor: escolha um Elemental NÃO usado no ritual (+3 impulsos):',
          contextKey: 'add_boost_n',
          targetTeamId: actor.teamId,
          allowedSlots: nonParticipants,
          resumePhase: CnPhase.phase2Actions,
          meta: {'amount': 3, 'reason': 'Olho Fortalecedor'},
        ));

      case CnEffectId.unknownGateway:
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: CnPhase.phase2Actions,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseOption,
            chooserPlayerId: actor.id,
            prompt: 'Portal Desconhecido: de qual Mercado revelar e pegar o topo para sua mão?',
            contextKey: 'unknown_gateway_pick',
            options: const ['Mercado de Elementais', 'Mercado de Comandos'],
          ),
        ));

      case CnEffectId.magicRemedy:
        final damaged = next
            .formationForTeam(actor.teamId)
            .occupiedEntries
            .where((e) => e.unit.damage > 0)
            .map((e) => e.coord)
            .toList();
        if (damaged.isEmpty) {
          return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: actor.id,
          prompt: 'Remédio Mágico: escolha um Elemental para remover até 3 contadores de dano:',
          contextKey: 'heal_unit',
          targetTeamId: actor.teamId,
          allowedSlots: damaged,
          resumePhase: CnPhase.phase2Actions,
          meta: {'amount': 3, 'reason': 'Remédio Mágico'},
        ));

      case CnEffectId.powerRitual:
        for (final s in ritualSlots) {
          next = _addBoosts(next, actor.teamId, s, 1, reason: 'Ritual de Poder');
        }
        return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));

      case CnEffectId.protectionRitual:
        for (final s in ritualSlots) {
          next = _addShields(next, actor.teamId, s, 1,
              reason: 'Ritual de Proteção');
        }
        return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));

      default:
        return CnActionResult(_continuePipeline(next, CnPhase.phase2Actions));
    }
  }

  CnActionResult endPhase2(CnState state, String playerId) {
    if (state.phase != CnPhase.phase2Actions) {
      return CnActionResult(state, error: 'Você não está na Fase II.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    return CnActionResult(state.copyWith(
      phase: CnPhase.phase3Markets,
      resumePhase: CnPhase.phase3Markets,
      statusBanner:
          'FASE III • MERCADOS (Time ${actor.teamId + 1}): compre cartas, venda da mão ou atualize o mercado (1 ouro).',
    ));
  }

  // ==================== FASE III: MERCADOS (OURO) ====================

  CnActionResult buyMarketCard(
    CnState state, {
    required String playerId,
    required bool isElementalMarket,
    required int openIndex,
    bool directSummon = false,
    CnSlotCoord? summonSlot,
  }) {
    if (state.phase != CnPhase.phase3Markets) {
      return CnActionResult(state, error: 'Compras só são permitidas na Fase III.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    final openList = isElementalMarket
        ? state.elementalMarketOpen
        : state.commandMarketOpen;
    if (openIndex < 0 || openIndex >= openList.length) {
      return CnActionResult(state, error: 'Carta de mercado inválida.');
    }
    final card = openList[openIndex];
    if (directSummon && !isElementalMarket) {
      return CnActionResult(state,
          error: 'Invocação Direta (+2 ouro) só existe para Elementais.');
    }

    final totalCost = card.cost + (directSummon ? 2 : 0);
    final teamGold = state.goldForTeam(actor.teamId);
    if (teamGold < totalCost) {
      return CnActionResult(state,
          error: 'Ouro insuficiente (precisa de $totalCost, você tem $teamGold).');
    }

    CnSlotCoord? finalSummonSlot;
    if (directSummon) {
      final openSlots =
          state.formationForTeam(actor.teamId).openSlotsInFrontMostRow;
      if (openSlots.isEmpty) {
        return CnActionResult(state,
            error: 'Sem espaço vazio na formação para Invocação Direta.');
      }
      finalSummonSlot =
          summonSlot != null && openSlots.contains(summonSlot)
              ? summonSlot
              : openSlots.first;
    }

    // Deduz ouro e repõe o espaço do mercado IMEDIATAMENTE!
    final nextGold = [...state.teamGold];
    nextGold[actor.teamId] -= totalCost;

    final nextOpen = [...openList];
    final nextDeck = [
      ...(isElementalMarket
          ? state.elementalMarketDeck
          : state.commandMarketDeck),
    ];
    if (nextDeck.isNotEmpty) {
      nextOpen[openIndex] = nextDeck.removeAt(0);
    } else {
      nextOpen.removeAt(openIndex);
    }

    var next = state.copyWith(
      teamGold: nextGold,
      elementalMarketOpen:
          isElementalMarket ? nextOpen : state.elementalMarketOpen,
      elementalMarketDeck:
          isElementalMarket ? nextDeck : state.elementalMarketDeck,
      elementalMarketDeckCount: isElementalMarket
          ? nextDeck.length
          : state.effectiveElementalDeckCount,
      commandMarketOpen:
          isElementalMarket ? state.commandMarketOpen : nextOpen,
      commandMarketDeck:
          isElementalMarket ? state.commandMarketDeck : nextDeck,
      commandMarketDeckCount: isElementalMarket
          ? state.effectiveCommandDeckCount
          : nextDeck.length,
    );

    if (directSummon && finalSummonSlot != null) {
      next = _placeElementalInFormation(
          next, actor.teamId, actor.id, card, finalSummonSlot);
      next = next.copyWith(
        log: _appendLog(next.log,
            '${actor.name} comprou e invocou ${card.name} direto na Fileira ${finalSummonSlot.row} por $totalCost ouro!'),
      );
      next = _recordCardPlay(
        next,
        playerId: actor.id,
        playerName: actor.name,
        card: card,
        destination: 'formation',
      );
    } else {
      final fresh = next.playerById(actor.id)!;
      next = _replacePlayer(
        next,
        fresh.copyWith(discard: [...fresh.discard, card]),
      ).copyWith(
        log: _appendLog(next.log,
            '${actor.name} comprou ${card.name} por $totalCost ouro (enviada ao descarte).'),
      );
      next = _recordCardPlay(
        next,
        playerId: actor.id,
        playerName: actor.name,
        card: card,
        destination: 'buy',
      );
    }

    return CnActionResult(_continuePipeline(next, CnPhase.phase3Markets));
  }

  CnActionResult sellHandCard(
      CnState state, String playerId, String cardId) {
    if (state.phase != CnPhase.phase3Markets) {
      return CnActionResult(state, error: 'Venda permitida apenas na Fase III.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    final card = _findCard(actor.hand, cardId);
    if (card == null) {
      return CnActionResult(state, error: 'Carta não encontrada na sua mão.');
    }

    final gain = card.sellValue;
    var next = _replacePlayer(
      state,
      actor.copyWith(
          hand: actor.hand.where((c) => c.id != cardId).toList()),
    );
    next = _addTeamGold(next, actor.teamId, gain,
        reason: '${actor.name} vendeu ${card.name} (removida do jogo)');
    next = _recordCardPlay(
      next,
      playerId: actor.id,
      playerName: actor.name,
      card: card,
      destination: 'sell',
    );
    return CnActionResult(next);
  }

  CnActionResult refreshMarket(
      CnState state, String playerId, bool isElementalMarket) {
    if (state.phase != CnPhase.phase3Markets) {
      return CnActionResult(state, error: 'Atualizar mercado só na Fase III.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    if (state.goldForTeam(actor.teamId) < 1) {
      return CnActionResult(state,
          error: 'É necessário 1 de ouro para atualizar o mercado.');
    }

    final nextGold = [...state.teamGold];
    nextGold[actor.teamId] -= 1;

    final open = isElementalMarket
        ? [...state.elementalMarketOpen]
        : [...state.commandMarketOpen];
    final deck = isElementalMarket
        ? [...state.elementalMarketDeck, ...open]
        : [...state.commandMarketDeck, ...open];
    final newOpen = <CnCard>[
      for (int i = 0; i < 3 && deck.isNotEmpty; i++) deck.removeAt(0),
    ];

    return CnActionResult(state.copyWith(
      teamGold: nextGold,
      elementalMarketOpen:
          isElementalMarket ? newOpen : state.elementalMarketOpen,
      elementalMarketDeck:
          isElementalMarket ? deck : state.elementalMarketDeck,
      elementalMarketDeckCount: isElementalMarket
          ? deck.length
          : state.effectiveElementalDeckCount,
      commandMarketOpen: isElementalMarket ? state.commandMarketOpen : newOpen,
      commandMarketDeck: isElementalMarket ? state.commandMarketDeck : deck,
      commandMarketDeckCount: isElementalMarket
          ? state.effectiveCommandDeckCount
          : deck.length,
      log: _appendLog(
        state.log,
        '${actor.name} gastou 1 ouro para atualizar o Mercado de ${isElementalMarket ? "Elementais" : "Comandos"}.',
      ),
    ));
  }

  CnActionResult endPhase3(CnState state, String playerId) {
    if (state.phase != CnPhase.phase3Markets) {
      return CnActionResult(state, error: 'Você não está na Fase III.');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    return CnActionResult(state.copyWith(
      phase: CnPhase.phase4Cleanup,
      resumePhase: CnPhase.phase4Cleanup,
      cleanupDonePlayerIds: const [],
      statusBanner:
          'FASE IV • LIMPEZA: descarte as cartas desejadas (obrigatório até ≤5) e clique no Baralho para recomprar até 5.',
    ));
  }

  // ==================== FASE IV: LIMPEZA DE MÃO ====================

  CnActionResult finishCleanup(
    CnState state, {
    required String playerId,
    List<String> discardCardIds = const [],
  }) {
    if (state.phase != CnPhase.phase4Cleanup) {
      return CnActionResult(state, error: 'Você não está na Fase IV (Limpeza).');
    }
    final actor = state.playerById(playerId);
    if (actor == null || actor.teamId != state.activeTeamIndex) {
      return CnActionResult(state, error: 'Não é o turno do seu time.');
    }
    if (state.cleanupDonePlayerIds.contains(playerId)) {
      return CnActionResult(state);
    }

    final toDiscard =
        actor.hand.where((c) => discardCardIds.contains(c.id)).toList();
    final kept =
        actor.hand.where((c) => !discardCardIds.contains(c.id)).toList();
    if (kept.length > handRefillSize) {
      return CnActionResult(
        state,
        error:
            'Você está com ${kept.length} cartas. Descarte pelo menos ${kept.length - handRefillSize} carta(s) para ficar com no máximo 5!',
      );
    }

    var next = _replacePlayer(
      state,
      actor.copyWith(
        hand: kept,
        discard: [...actor.discard, ...toDiscard],
      ),
    );
    for (final dc in toDiscard) {
      next = _recordCardPlay(
        next,
        playerId: actor.id,
        playerName: actor.name,
        card: dc,
        destination: 'discard',
      );
    }
    final needDraw = handRefillSize - kept.length;
    if (needDraw > 0) {
      next = _drawPersonalCards(next, playerId, needDraw,
          reason: 'Fase IV Limpeza');
    }

    final done = [...next.cleanupDonePlayerIds, playerId];
    final teamIds = next.teamPlayers(next.activeTeamIndex).map((p) => p.id);
    if (teamIds.every((id) => done.contains(id))) {
      // Passa turno para o outro time!
      final nextTeam = 1 - next.activeTeamIndex;
      return CnActionResult(_enterPhase1Daybreak(next.copyWith(
        activeTeamIndex: nextTeam,
        turnNumber: next.turnNumber + 1,
        cleanupDonePlayerIds: const [],
      )));
    }

    return CnActionResult(next.copyWith(cleanupDonePlayerIds: done));
  }

  // ==================== AVANÇO OBRIGATÓRIO (MANDATORY SHIFT) ====================

  CnActionResult submitMandatoryShift(
      CnState state, String playerId, CnSlotCoord sourceSlot) {
    if (state.phase != CnPhase.mandatoryShift || state.pendingChoice == null) {
      return CnActionResult(state, error: 'Nenhum avanço obrigatório pendente.');
    }
    final choice = state.pendingChoice!;
    final p = state.playerById(playerId);
    final teamId = choice.targetTeamId ?? -1;
    if (p == null || p.teamId != teamId) {
      return CnActionResult(state, error: 'Aguardando avanço do outro time.');
    }
    if (!choice.allowedSlots.contains(sourceSlot)) {
      return CnActionResult(state, error: 'Escolha um Elemental da fileira traseira indicada.');
    }

    final emptySlot =
        CnSlotCoord.fromJson(choice.meta['emptySlot'] as Map<String, dynamic>);
    final form = state.formationForTeam(teamId);
    final unit = form.unitAt(sourceSlot);
    if (unit == null) return CnActionResult(state, error: 'Espaço inválido.');

    var next = _setFormation(
      state,
      teamId,
      form.withUnitAt(sourceSlot, null).withUnitAt(emptySlot, unit),
    ).copyWith(
      clearPendingChoice: true,
      log: _appendLog(nextLog(state),
          'Avanço obrigatório: ${unit.card.name} avançou da Fileira ${sourceSlot.row} para a Fileira ${emptySlot.row}.'),
    );

    // Gatilhos de entrada na Fileira I ou II!
    next = _triggerRowEntered(next, teamId, emptySlot, unit);
    return CnActionResult(_continuePipeline(next, state.resumePhase));
  }

  List<String> nextLog(CnState s) => s.log;

  // ==================== RESOLUÇÃO DE ESCOLHAS PENDENTES ====================

  CnActionResult submitChoice(
    CnState state, {
    required String playerId,
    bool skip = false,
    List<CnSlotCoord> selectedSlots = const [],
    List<String> selectedCardIds = const [],
    int? selectedOptionIndex,
  }) {
    if (state.phase == CnPhase.mandatoryShift && selectedSlots.isNotEmpty) {
      return submitMandatoryShift(state, playerId, selectedSlots.first);
    }
    if (state.phase != CnPhase.waitingChoice || state.pendingChoice == null) {
      return CnActionResult(state, error: 'Nenhuma escolha pendente.');
    }
    final choice = state.pendingChoice!;
    if (choice.chooserPlayerId != playerId) {
      return CnActionResult(state, error: 'Aguardando outro jogador.');
    }

    if (skip) {
      if (!choice.optional) {
        return CnActionResult(state, error: 'Esta escolha é obrigatória.');
      }
      return CnActionResult(
          _continuePipeline(state.copyWith(clearPendingChoice: true), state.resumePhase));
    }

    final actor = state.playerById(playerId)!;
    final resume = state.resumePhase;
    var next = state.copyWith(clearPendingChoice: true);

    switch (choice.contextKey) {
      case 'pick_attack_attacker':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha o atacante.');
        final cardId = choice.meta['cardId'] as String;
        final fromDisc = choice.meta['fromDiscard'] as bool? ?? false;
        final card = _findCard(fromDisc ? actor.discard : actor.hand, cardId);
        if (card == null) return CnActionResult(_continuePipeline(next, resume));
        return _initiateAttackCommand(
          next.copyWith(phase: CnPhase.phase2Actions),
          actor: actor,
          card: card,
          attackerSlot: selectedSlots.first,
          spendAp: choice.meta['spendAp'] as bool? ?? true,
          fromDiscard: fromDisc,
        );

      case 'pick_attack_targets':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha o alvo.');
        final cardId = choice.meta['cardId'] as String;
        final fromDisc = choice.meta['fromDiscard'] as bool? ?? false;
        final attSlot =
            CnSlotCoord.fromJson(choice.meta['attackerSlot'] as Map<String, dynamic>);
        final card = _findCard(fromDisc ? actor.discard : actor.hand, cardId);
        if (card == null) return CnActionResult(_continuePipeline(next, resume));
        return _initiateAttackCommand(
          next.copyWith(phase: CnPhase.phase2Actions),
          actor: actor,
          card: card,
          attackerSlot: attSlot,
          targetSlots: selectedSlots,
          spendAp: choice.meta['spendAp'] as bool? ?? true,
          fromDiscard: fromDisc,
        );

      case 'add_shield_1':
      case 'add_shield_n':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha um Elemental.');
        final amt = choice.meta['amount'] as int? ?? 1;
        next = _addShields(next, choice.targetTeamId ?? actor.teamId,
            selectedSlots.first, amt,
            reason: choice.meta['reason'] as String? ?? 'Escudo');
        return CnActionResult(_continuePipeline(next, resume));

      case 'add_boost_1':
      case 'add_boost_n':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha um Elemental.');
        final amt = choice.meta['amount'] as int? ?? 1;
        next = _addBoosts(next, choice.targetTeamId ?? actor.teamId,
            selectedSlots.first, amt,
            reason: choice.meta['reason'] as String? ?? 'Impulso');
        return CnActionResult(_continuePipeline(next, resume));

      case 'add_boost_and_shield_1':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha um Elemental.');
        final tId = choice.targetTeamId ?? actor.teamId;
        next = _addBoosts(next, tId, selectedSlots.first, 1, reason: 'Pedra Vermelha');
        next = _addShields(next, tId, selectedSlots.first, 1, reason: 'Pedra Vermelha');
        return CnActionResult(_continuePipeline(next, resume));

      case 'multi_add_boost_1':
        final tId = choice.targetTeamId ?? actor.teamId;
        for (final s in selectedSlots.take(choice.maxCount)) {
          next = _addBoosts(next, tId, s, 1, reason: 'Camaleão Camuflado');
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'thorn_fencer_choice':
        final tId = choice.meta['teamId'] as int;
        final slot = CnSlotCoord.fromJson(choice.meta['slot'] as Map<String, dynamic>);
        if (selectedOptionIndex == 1) {
          next = _addShields(next, tId, slot, 1, reason: 'Esgrimista de Espinhos');
        } else {
          next = _addBoosts(next, tId, slot, 1, reason: 'Esgrimista de Espinhos');
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'swap_row_step1':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha o 1º Elemental.');
        final secondRow = choice.meta['secondRow'] as int;
        final tId = choice.meta['targetTeamId'] as int;
        final secondCandidates =
            _occupiedInRows(next.formationForTeam(tId), [secondRow]);
        if (secondCandidates.isEmpty) {
          return CnActionResult(_continuePipeline(next, resume));
        }
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Escolha o 2º Elemental na Fileira $secondRow para completar a troca:',
          contextKey: 'swap_row_step2',
          targetTeamId: tId,
          allowedSlots: secondCandidates,
          resumePhase: resume,
          meta: {'firstSlot': selectedSlots.first.toJson(), 'targetTeamId': tId},
        ));

      case 'swap_row_step2':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha o 2º Elemental.');
        final first =
            CnSlotCoord.fromJson(choice.meta['firstSlot'] as Map<String, dynamic>);
        final tId = choice.meta['targetTeamId'] as int;
        next = _performSwap(next, tId, first, selectedSlots.first, reason: 'Troca de efeito');
        return CnActionResult(_continuePipeline(next, resume));

      case 'free_swap_step1':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha o 1º Elemental.');
        final others = _occupiedInRows(next.formationForTeam(actor.teamId), [1, 2, 3])
            .where((s) => s != selectedSlots.first)
            .toList();
        return CnActionResult(_askSlotChoice(
          next,
          chooserId: playerId,
          prompt: 'Torrent Nv. 6 (2/2): escolha o 2º Elemental para trocar:',
          contextKey: 'swap_row_step2',
          targetTeamId: actor.teamId,
          allowedSlots: others,
          resumePhase: resume,
          meta: {'firstSlot': selectedSlots.first.toJson(), 'targetTeamId': actor.teamId},
        ));

      case 'swap_with_unit_choice':
        if (selectedSlots.isEmpty) return CnActionResult(_continuePipeline(next, resume));
        final origin =
            CnSlotCoord.fromJson(choice.meta['origin'] as Map<String, dynamic>);
        next = _performSwap(next, actor.teamId, origin, selectedSlots.first,
            reason: choice.meta['reason'] as String? ?? 'Troca');
        return CnActionResult(_continuePipeline(next, resume));

      case 'deal_direct_dmg':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha um alvo.');
        final dmg = choice.meta['dmg'] as int? ?? 1;
        final reason = choice.meta['reason'] as String? ?? 'Dano direto';
        next = _applyDamageToUnit(
          next,
          targetTeamId: choice.targetTeamId ?? (1 - actor.teamId),
          targetSlot: selectedSlots.first,
          rawDamage: dmg,
          attackerPlayerId: actor.id,
          reason: reason,
        );
        return CnActionResult(_continuePipeline(next, resume));

      case 'multi_direct_dmg_choice':
        final dmg = choice.meta['dmg'] as int? ?? 1;
        final reason = choice.meta['reason'] as String? ?? 'Dano';
        final tTeam = choice.targetTeamId ?? (1 - actor.teamId);
        for (final s in selectedSlots.take(choice.maxCount)) {
          next = _applyDamageToUnit(
            next,
            targetTeamId: tTeam,
            targetSlot: s,
            rawDamage: dmg,
            attackerPlayerId: actor.id,
            reason: reason,
          );
          if (next.phase == CnPhase.gameOver) return CnActionResult(next);
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'obliterate_target':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha um alvo.');
        final enemyTeam = 1 - actor.teamId;
        final target = next.formationForTeam(enemyTeam).unitAt(selectedSlots.first);
        if (target != null) {
          if (target.shields > 0) {
            next = _removeAllShields(next, enemyTeam, selectedSlots.first,
                triggerOnRemove: true);
          }
          final freshT =
              next.formationForTeam(enemyTeam).unitAt(selectedSlots.first);
          if (freshT != null && freshT.boosts > 0) {
            next = _updateUnit(
                next, enemyTeam, selectedSlots.first, freshT.copyWith(boosts: 0));
          }
          next = _applyDamageToUnit(
            next,
            targetTeamId: enemyTeam,
            targetSlot: selectedSlots.first,
            rawDamage: 2,
            attackerPlayerId: actor.id,
            reason: 'Obliterar',
          );
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'heal_unit':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha um Elemental.');
        final amt = choice.meta['amount'] as int? ?? 2;
        final tId = choice.targetTeamId ?? actor.teamId;
        final u = next.formationForTeam(tId).unitAt(selectedSlots.first);
        if (u != null) {
          next = _updateUnit(next, tId, selectedSlots.first,
              u.copyWith(damage: max(0, u.damage - amt)));
          next = next.copyWith(
            log: _appendLog(next.log,
                '${choice.meta['reason'] ?? 'Cura'}: removeu até $amt de dano de ${u.card.name}.'),
          );
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'coin_hunter_discard_unit':
        if (selectedSlots.isEmpty) return CnActionResult(_continuePipeline(next, resume));
        next = _moveBoardUnitToDiscard(next, actor.teamId, selectedSlots.first);
        next = _addTeamGold(next, actor.teamId, 4, reason: 'Caçador de Moedas');
        return CnActionResult(_continuePipeline(next, resume));

      case 'porella_lvl8_sac':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha um Elemental.');
        next = _moveBoardUnitToDiscard(next, actor.teamId, selectedSlots.first);
        next = _enqueueTask(next, CnQueuedTask(
          type: 'direct_damage_pick',
          playerId: actor.id,
          data: {
            'dmg': 3,
            'rows': [1, 2, 3],
            'reason': 'Porella Nv. 8',
          },
        ));
        return CnActionResult(_continuePipeline(next, resume));

      case 'porella_play_discard_attack':
        if (selectedCardIds.isEmpty) return CnActionResult(state, error: 'Escolha um ataque.');
        final card = _findCard(actor.discard, selectedCardIds.first);
        if (card == null) return CnActionResult(_continuePipeline(next, resume));
        return _initiateAttackCommand(
          next.copyWith(phase: CnPhase.phase2Actions),
          actor: actor,
          card: card,
          spendAp: false,
          fromDiscard: true,
        );

      case 'porella_discard_to_deck_top':
        if (selectedCardIds.isEmpty) return CnActionResult(state, error: 'Escolha uma carta.');
        final card = _findCard(actor.discard, selectedCardIds.first);
        if (card != null) {
          next = _replacePlayer(
            next,
            actor.copyWith(
              discard: actor.discard.where((c) => c.id != card.id).toList(),
              deck: [card, ...actor.deck],
            ),
          ).copyWith(
            log: _appendLog(next.log,
                'Porella Nv. 6: ${card.name} movida do descarte para o topo do baralho!'),
          );
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'gravel_lvl8_shields':
        final removeCount = (selectedOptionIndex ?? 0) == 1 ? 2 : 1;
        final dmg = removeCount == 2 ? 4 : 2;
        final sageSlot =
            CnSlotCoord.fromJson(choice.meta['sageSlot'] as Map<String, dynamic>);
        final sage = next.formationForTeam(actor.teamId).unitAt(sageSlot);
        if (sage != null && sage.shields >= removeCount) {
          next = _updateUnit(next, actor.teamId, sageSlot,
              sage.copyWith(shields: sage.shields - removeCount));
          next = _triggerOnShieldRemoved(next, actor.teamId);
          next = _enqueueTask(next, CnQueuedTask(
            type: 'direct_damage_pick',
            playerId: actor.id,
            data: {
              'dmg': dmg,
              'rows': [1, 2, 3],
              'reason': 'Gravel Nv. 8',
            },
          ));
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'cedar_lvl6_target':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha um Elemental.');
        final twigNeighbors = next
            .formationForTeam(actor.teamId)
            .connectedUnits(selectedSlots.first)
            .where((e) => e.unit.card.faction == CnFaction.twig)
            .length;
        if (twigNeighbors > 0) {
          next = _addBoosts(next, actor.teamId, selectedSlots.first, twigNeighbors,
              reason: 'Cedar Nv. 6');
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'cedar_lvl8_pick_unit':
        if (selectedSlots.isEmpty) return CnActionResult(state, error: 'Escolha um Elemental.');
        final unit = next.formationForTeam(actor.teamId).unitAt(selectedSlots.first);
        if (unit == null || unit.boosts < 1) {
          return CnActionResult(_continuePipeline(next, resume));
        }
        final opts = [
          '1 impulso (1 DANO)',
          if (unit.boosts >= 2) '2 impulsos (3 DANO)',
          if (unit.boosts >= 3) '3 impulsos (5 DANO)',
        ];
        return CnActionResult(next.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: resume,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseOption,
            chooserPlayerId: actor.id,
            prompt: 'Cedar Nv. 8: quantos impulsos remover de ${unit.card.name}?',
            contextKey: 'cedar_lvl8_amount',
            options: opts,
            meta: {'slot': selectedSlots.first.toJson()},
          ),
        ));

      case 'cedar_lvl8_amount':
        final idx = selectedOptionIndex ?? 0;
        final rem = idx + 1;
        final dmg = rem == 1 ? 1 : (rem == 2 ? 3 : 5);
        final slot = CnSlotCoord.fromJson(choice.meta['slot'] as Map<String, dynamic>);
        final u = next.formationForTeam(actor.teamId).unitAt(slot);
        if (u != null && u.boosts >= rem) {
          next = _updateUnit(
              next, actor.teamId, slot, u.copyWith(boosts: u.boosts - rem));
          next = _enqueueTask(next, CnQueuedTask(
            type: 'direct_damage_pick',
            playerId: actor.id,
            data: {
              'dmg': dmg,
              'rows': [1, 2, 3],
              'reason': 'Cedar Nv. 8',
            },
          ));
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'discard_to_hand_multi':
        final picks = actor.discard
            .where((c) => selectedCardIds.contains(c.id))
            .take(choice.maxCount)
            .toList();
        next = _replacePlayer(
          next,
          actor.copyWith(
            discard: actor.discard
                .where((c) => !picks.any((p) => p.id == c.id))
                .toList(),
            hand: [...actor.hand, ...picks],
          ),
        );
        return CnActionResult(_continuePipeline(next, resume));

      case 'forage_thumper_discard':
      case 'current_crusher_discard':
      case 'twine_feline_discard':
      case 'ruby_guardian_discard':
      case 'oak_lumbertron_discard':
      case 'elemental_incantation_discard':
        final disc = actor.hand
            .where((c) => selectedCardIds.contains(c.id))
            .take(choice.maxCount)
            .toList();
        if (disc.length < choice.minCount) {
          return CnActionResult(state,
              error: 'Selecione pelo menos ${choice.minCount} carta(s).');
        }
        next = _replacePlayer(
          next,
          actor.copyWith(
            hand: actor.hand
                .where((c) => !disc.any((d) => d.id == c.id))
                .toList(),
            discard: [...actor.discard, ...disc],
          ),
        );
        final n = disc.length;
        if (choice.contextKey == 'forage_thumper_discard') {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'direct_damage_pick',
            playerId: actor.id,
            data: {'dmg': n, 'rows': [1], 'reason': 'Batedor da Floresta'},
          ));
        } else if (choice.contextKey == 'current_crusher_discard') {
          next = _drawPersonalCards(next, actor.id, n,
              reason: 'Esmagador da Correnteza');
        } else if (choice.contextKey == 'twine_feline_discard') {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'pick_own_boost',
            playerId: actor.id,
            data: {'amount': 2, 'reason': 'Felino de Barbante'},
          ));
        } else if (choice.contextKey == 'ruby_guardian_discard') {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'pick_own_shield',
            playerId: actor.id,
            data: {'amount': n * 2, 'reason': 'Guardião Rubi'},
          ));
        } else if (choice.contextKey == 'oak_lumbertron_discard') {
          final r1 = _occupiedInRows(next.formationForTeam(actor.teamId), [1]);
          if (r1.length == 1) {
            next = _addBoosts(next, actor.teamId, r1.first, n,
                reason: 'Lumbertron de Carvalho');
          } else if (r1.length > 1) {
            next = _enqueueTask(next, CnQueuedTask(
              type: 'pick_slot_boost',
              playerId: actor.id,
              data: {
                'slots': r1.map((s) => s.toJson()).toList(),
                'amount': n,
                'reason': 'Lumbertron de Carvalho',
              },
            ));
          }
        } else if (choice.contextKey == 'elemental_incantation_discard') {
          final enemyTeam = 1 - actor.teamId;
          for (final s in _occupiedInRows(
                  next.formationForTeam(enemyTeam), [1, 2, 3])
              .take(6)) {
            next = _applyDamageToUnit(
              next,
              targetTeamId: enemyTeam,
              targetSlot: s,
              rawDamage: 1,
              attackerPlayerId: actor.id,
              reason: 'Encantamento Elemental',
            );
            if (next.phase == CnPhase.gameOver) return CnActionResult(next);
          }
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'unknown_gateway_pick':
        final fromElm = (selectedOptionIndex ?? 0) == 0;
        final deck = fromElm
            ? [...next.elementalMarketDeck]
            : [...next.commandMarketDeck];
        if (deck.isNotEmpty) {
          final top = deck.removeAt(0);
          final fresh = next.playerById(actor.id)!;
          next = _replacePlayer(next, fresh.copyWith(hand: [...fresh.hand, top]))
              .copyWith(
            elementalMarketDeck: fromElm ? deck : next.elementalMarketDeck,
            elementalMarketDeckCount:
                fromElm ? deck.length : next.effectiveElementalDeckCount,
            commandMarketDeck: fromElm ? next.commandMarketDeck : deck,
            commandMarketDeckCount:
                fromElm ? next.effectiveCommandDeckCount : deck.length,
            log: _appendLog(next.log,
                'Portal Desconhecido: ${actor.name} pegou ${top.name} do topo do mercado!'),
          );
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'revive_from_discard_pick':
        if (selectedCardIds.isEmpty) return CnActionResult(_continuePipeline(next, resume));
        final card = _findCard(actor.discard, selectedCardIds.first);
        final openSlots =
            next.formationForTeam(actor.teamId).openSlotsInFrontMostRow;
        if (card != null && openSlots.isNotEmpty) {
          next = _replacePlayer(
            next,
            actor.copyWith(
                discard: actor.discard.where((c) => c.id != card.id).toList()),
          );
          next = _placeElementalInFormation(
              next, actor.teamId, actor.id, card, openSlots.first);
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'ritual_group_pick':
        final cardId = choice.meta['cardId'] as String? ?? '';
        final groupsRaw = (choice.meta['groups'] as List? ?? const []);
        final idx =
            (selectedOptionIndex ?? 0).clamp(0, max(0, groupsRaw.length - 1)).toInt();
        final card = _findCard(actor.hand, cardId);
        if (card == null || groupsRaw.isEmpty) {
          return CnActionResult(_continuePipeline(next, resume));
        }
        final chosenSlots = (groupsRaw[idx] as List)
            .map((e) => CnSlotCoord.fromJson(e as Map<String, dynamic>))
            .toList();
        return _playRitualCommand(
          next.copyWith(phase: CnPhase.phase2Actions),
          actor: actor,
          card: card,
          chosenGroup: chosenSlots,
        );

      case 'static_barrier_discard':
        final disc = actor.hand
            .where((c) => selectedCardIds.contains(c.id))
            .take(1)
            .toList();
        if (disc.isEmpty) {
          return CnActionResult(state,
              error: 'Escolha 1 carta da sua mão para descartar com a Barreira Estática.');
        }
        next = _replacePlayer(
          next,
          actor.copyWith(
            hand: actor.hand.where((c) => c.id != disc.first.id).toList(),
            discard: [...actor.discard, disc.first],
          ),
        ).copyWith(
          log: _appendLog(next.log,
              'Barreira Estática: ${actor.name} descartou ${disc.first.name}.'),
        );
        return CnActionResult(_continuePipeline(next, resume));

      case 'null_shard_react':
        if ((selectedOptionIndex ?? 1) == 0) {
          final nsId = choice.meta['nullShardCardId'] as String? ?? '';
          final tPid = choice.meta['targetPlayerId'] as String? ?? '';
          final tInstId = choice.meta['targetInstantCardId'] as String? ?? '';
          final tInstName = choice.meta['targetInstantName'] as String? ?? 'Instantâneo';
          final nsCard = _findCard(actor.hand, nsId);
          final targetP = next.playerById(tPid);
          if (nsCard != null && targetP != null) {
            next = _replacePlayer(
              next,
              actor.copyWith(
                hand: actor.hand.where((c) => c.id != nsCard.id).toList(),
                discard: [...actor.discard, nsCard],
              ),
            );
            final refreshedTarget = next.playerById(tPid)!;
            next = _replacePlayer(
              next,
              refreshedTarget.copyWith(
                discard: refreshedTarget.discard
                    .where((c) => c.id != tInstId)
                    .toList(),
              ),
            ).copyWith(
              log: _appendLog(next.log,
                  '${actor.name} jogou Fragmento Nulo (0 AP): $tInstName foi removido do jogo!'),
            );
          }
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'damage_redirect_react':
        final idx = selectedOptionIndex ?? 0;
        final combat = next.pendingCombat;
        if (idx > 0 && combat != null) {
          final actions = (choice.meta['actions'] as List? ?? const []);
          if (idx - 1 < actions.length) {
            final act = actions[idx - 1] as Map<String, dynamic>;
            final kind = act['kind'] as String? ?? '';
            final tIdx = act['targetIndex'] as int? ?? 0;
            final tSlot =
                CnSlotCoord.fromJson(act['targetSlot'] as Map<String, dynamic>);
            final pSlot = CnSlotCoord.fromJson(
                act['protectorSlot'] as Map<String, dynamic>);
            if (kind == 'kingCrustacean') {
              next = _performSwap(
                next,
                combat.defenderTeamId,
                tSlot,
                pSlot,
                reason: 'Rei Crustáceo (troca protetora)',
              );
            } else if (kind == 'terrainTumbler') {
              final updatedTargets = [...combat.targetSlots];
              if (tIdx >= 0 && tIdx < updatedTargets.length) {
                updatedTargets[tIdx] = pSlot;
              }
              next = next.copyWith(
                pendingCombat: combat.copyWith(targetSlots: updatedTargets),
                log: _appendLog(next.log,
                    'Acrobata do Terreno absorveu o dano no lugar da Fileira I!'),
              );
            }
          }
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'energy_elixir_react':
        if ((selectedOptionIndex ?? 1) == 0) {
          final cardId = choice.meta['cardId'] as String? ?? '';
          final tTeam = choice.meta['teamId'] as int? ?? actor.teamId;
          final slot =
              CnSlotCoord.fromJson(choice.meta['slot'] as Map<String, dynamic>);
          final elixir = _findCard(actor.hand, cardId);
          if (elixir != null && next.formationForTeam(tTeam).unitAt(slot) != null) {
            next = _replacePlayer(
              next,
              actor.copyWith(
                hand: actor.hand.where((c) => c.id != elixir.id).toList(),
                discard: [...actor.discard, elixir],
              ),
            );
            next = _addBoosts(next, tTeam, slot, 1, reason: 'Elixir de Energia');
            next = _addShields(next, tTeam, slot, 1, reason: 'Elixir de Energia');
          }
        }
        return CnActionResult(_continuePipeline(next, resume));

      case 'piercing_lash_react':
        final optIdx = selectedOptionIndex ?? 0;
        final optMap = (choice.meta['optionKinds'] as List? ?? const [])
            .map((e) => e.toString())
            .toList();
        if (optIdx >= 0 && optIdx < optMap.length && optMap[optIdx] != 'skip') {
          final kind = optMap[optIdx]; // 'boost' or 'shield'
          final lashId = choice.meta['cardId'] as String? ?? '';
          final enemyTeam = choice.meta['enemyTeam'] as int? ?? (1 - actor.teamId);
          final enemySlot =
              CnSlotCoord.fromJson(choice.meta['enemySlot'] as Map<String, dynamic>);
          final lash = _findCard(actor.hand, lashId);
          final enemyUnit = next.formationForTeam(enemyTeam).unitAt(enemySlot);
          final myR1 = _occupiedInRows(next.formationForTeam(actor.teamId), [1]);
          if (lash != null && enemyUnit != null && myR1.isNotEmpty) {
            next = _replacePlayer(
              next,
              actor.copyWith(
                hand: actor.hand.where((c) => c.id != lash.id).toList(),
                discard: [...actor.discard, lash],
              ),
            );
            if (kind == 'boost' && enemyUnit.boosts > 0) {
              next = _updateUnit(next, enemyTeam, enemySlot,
                  enemyUnit.copyWith(boosts: enemyUnit.boosts - 1));
              if (myR1.length == 1) {
                next = _addBoosts(next, actor.teamId, myR1.first, 1,
                    reason: 'Chicote Perfurante (roubado)');
              } else {
                next = _enqueueTask(next, CnQueuedTask(
                  type: 'pick_slot_boost',
                  playerId: actor.id,
                  data: {
                    'slots': myR1.map((s) => s.toJson()).toList(),
                    'amount': 1,
                    'reason': 'Chicote Perfurante (roubado)',
                  },
                ));
              }
            } else if (kind == 'shield' && enemyUnit.shields > 0) {
              next = _updateUnit(next, enemyTeam, enemySlot,
                  enemyUnit.copyWith(shields: enemyUnit.shields - 1));
              next = _triggerOnShieldRemoved(next, enemyTeam);
              if (myR1.length == 1) {
                next = _addShields(next, actor.teamId, myR1.first, 1,
                    reason: 'Chicote Perfurante (roubado)');
              } else {
                next = _enqueueTask(next, CnQueuedTask(
                  type: 'pick_slot_shield',
                  playerId: actor.id,
                  data: {
                    'slots': myR1.map((s) => s.toJson()).toList(),
                    'amount': 1,
                    'reason': 'Chicote Perfurante (roubado)',
                  },
                ));
              }
            }
          }
        }
        return CnActionResult(_continuePipeline(next, resume));

      default:
        return CnActionResult(_continuePipeline(next, resume));
    }
  }

  // ==================== MOTOR DE DANO, DERROTA, LEVEL-UP & SHIFT ====================

  CnState _applyDamageToUnit(
    CnState state, {
    required int targetTeamId,
    required CnSlotCoord targetSlot,
    required int rawDamage,
    required String attackerPlayerId,
    required String reason,
  }) {
    if (state.phase == CnPhase.gameOver) return state;
    final form = state.formationForTeam(targetTeamId);
    final unit = form.unitAt(targetSlot);
    if (unit == null) return state;

    var next = state;
    int finalDamage = rawDamage;

    // Regra de Escudos: se sofrer qualquer dano > 0 (mesmo reduzido a 0), remove TODOS os escudos!
    if (rawDamage > 0 && unit.shields > 0) {
      finalDamage = max(0, rawDamage - unit.shields);
      next = _removeAllShields(next, targetTeamId, targetSlot,
          triggerOnRemove: true);
    }

    final refreshed = next.formationForTeam(targetTeamId).unitAt(targetSlot);
    if (refreshed == null) return next;

    final newDamage = refreshed.damage + finalDamage;
    next = _updateUnit(
        next, targetTeamId, targetSlot, refreshed.copyWith(damage: newDamage));
    next = next.copyWith(
      log: _appendLog(
        next.log,
        '$reason causou $finalDamage de dano em ${refreshed.card.name} ($newDamage/${refreshed.card.hp} HP).',
      ),
    );

    if (newDamage >= refreshed.card.hp) {
      next = _defeatUnit(
        next,
        defeatedTeamId: targetTeamId,
        slot: targetSlot,
        defeatedByPlayerId: attackerPlayerId,
      );
    }
    return next;
  }

  CnState _defeatUnit(
    CnState state, {
    required int defeatedTeamId,
    required CnSlotCoord slot,
    required String defeatedByPlayerId,
  }) {
    final form = state.formationForTeam(defeatedTeamId);
    final unit = form.unitAt(slot);
    if (unit == null) return state;

    // Remove do tabuleiro
    var next = _setFormation(state, defeatedTeamId, form.withUnitAt(slot, null));

    // Destino: caixa (removido do jogo), EXCETO Víbora de Musgo (mão) e Recuador das Ondas (descarte)!
    final owner = next.playerById(unit.ownerId);
    String destMsg = 'removido do jogo';
    if (owner != null) {
      if (unit.card.effectId == CnEffectId.mossViper &&
          unit.isEffectActiveAtRow(slot.row)) {
        next = _replacePlayer(
            next, owner.copyWith(hand: [...owner.hand, unit.card]));
        destMsg = 'voltou para a mão de ${owner.name}';
      } else if (unit.card.effectId == CnEffectId.rippleRetreater &&
          unit.isEffectActiveAtRow(slot.row)) {
        next = _replacePlayer(
            next, owner.copyWith(discard: [...owner.discard, unit.card]));
        destMsg = 'foi para o descarte de ${owner.name}';
      }
    }

    next = next.copyWith(
      log: _appendLog(
          next.log, '${unit.card.name} foi derrotado ($destMsg)!'),
    );

    // Gatilhos "quando um Elemental sai da formação": Besouro do Arbusto, Atacante Ágil, Bufão da Selva
    next = _triggerUnitLeftFormation(next, defeatedTeamId, slot);

    // Subida de Nível do atacante (+1 até 8; Campeões 4, 6, 8 vão ao TOPO do descarte!)
    final killer = next.playerById(defeatedByPlayerId);
    if (killer != null &&
        killer.teamId != defeatedTeamId &&
        !killer.sageDefeated &&
        killer.level < 8) {
      final newLvl = killer.level + 1;
      final champs = Map<int, CnCard>.from(killer.championsOnBoard);
      final newDiscard = [...killer.discard];
      String champMsg = '';
      if (champs.containsKey(newLvl)) {
        final unlocked = champs.remove(newLvl)!;
        newDiscard.add(unlocked);
        champMsg =
            ' e desbloqueou o Campeão ${unlocked.name} (enviado ao topo do descarte) + Ação de Facção Nv. $newLvl!';
      }
      next = _replacePlayer(
        next,
        killer.copyWith(
          level: newLvl,
          championsOnBoard: champs,
          discard: newDiscard,
        ),
      ).copyWith(
        log: _appendLog(
            next.log, '${killer.name} subiu para o Nível $newLvl$champMsg'),
      );
    }

    // Sábio derrotado -> verificar vitória!
    if (unit.card.isSage && owner != null) {
      final updatedOwner = next.playerById(owner.id)!;
      next = _replacePlayer(next, updatedOwner.copyWith(sageDefeated: true));
      final allSagesDown =
          next.teamPlayers(defeatedTeamId).every((p) => p.sageDefeated);
      if (allSagesDown) {
        final winTeam = 1 - defeatedTeamId;
        final winners =
            next.teamPlayers(winTeam).map((p) => p.name).join(' & ');
        final title = next.isFourPlayer
            ? 'Mestres dos Elementos'
            : 'Mestre dos Elementos';
        return next.copyWith(
          phase: CnPhase.gameOver,
          clearPendingCombat: true,
          clearPendingChoice: true,
          queuedTasks: const [],
          winnerTeamId: winTeam,
          winReason:
              '$winners venceu e conquistou o título de $title!',
          statusBanner: 'VITÓRIA DO TIME ${winTeam + 1} ($winners)!',
          log: _appendLog(next.log,
              'FIM DE JOGO! $winners derrotou o(s) Sábio(s) adversário(s) e venceu!'),
        );
      } else {
        next = next.copyWith(
          log: _appendLog(next.log,
              'Sábio de ${owner.name} caiu! Em 4P ele continua jogando, mas sem Ações de Facção nem subir de nível.'),
        );
      }
    }

    return next;
  }

  CnState _placeElementalInFormation(
    CnState state,
    int teamId,
    String ownerId,
    CnCard card,
    CnSlotCoord slot,
  ) {
    final unit = CnBoardUnit(
      instanceId: _nextId('u'),
      card: card,
      ownerId: ownerId,
    );
    final form = state.formationForTeam(teamId);
    var next = _setFormation(state, teamId, form.withUnitAt(slot, unit)).copyWith(
      log: _appendLog(state.log,
          '${card.name} entrou na Fileira ${slot.row} do Time ${teamId + 1}!'),
    );

    // Gatilhos "quando um Elemental entra na sua formação":
    for (final e in next.formationForTeam(teamId).occupiedEntries) {
      if (e.coord == slot) continue;
      if (!e.unit.isEffectActiveAtRow(e.coord.row)) continue;
      if (e.unit.card.effectId == CnEffectId.botanicFangs) {
        final gain = card.faction == CnFaction.leaf ? 2 : 1;
        next = _addTeamGold(next, teamId, gain, reason: 'Presas Botânicas');
      } else if (e.unit.card.effectId == CnEffectId.agileAssailant) {
        next = _addBoosts(next, teamId, e.coord, 1, reason: 'Atacante Ágil');
      } else if (e.unit.card.effectId == CnEffectId.hummingHerald) {
        final r1 = _occupiedInRows(next.formationForTeam(teamId), [1]);
        if (r1.length == 1) {
          next = _addBoosts(next, teamId, r1.first, 1, reason: 'Arauto Zumbidor');
        } else if (r1.length > 1) {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'pick_slot_boost',
            playerId: e.unit.ownerId,
            data: {
              'slots': r1.map((s) => s.toJson()).toList(),
              'amount': 1,
              'reason': 'Arauto Zumbidor',
            },
          ));
        }
      } else if (e.unit.card.effectId == CnEffectId.iguanaGuard) {
        final r1 = _occupiedInRows(next.formationForTeam(teamId), [1]);
        if (r1.length == 1) {
          next = _addShields(next, teamId, r1.first, 1, reason: 'Guarda Iguana');
        } else if (r1.length > 1) {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'pick_slot_shield',
            playerId: e.unit.ownerId,
            data: {
              'slots': r1.map((s) => s.toJson()).toList(),
              'amount': 1,
              'reason': 'Guarda Iguana',
            },
          ));
        }
      }
    }

    // Gatilho Instantâneo: Elixir de Energia (0 AP) quando um Elemental entra na sua formação!
    for (final p in next.teamPlayers(teamId)) {
      final elixirs =
          p.hand.where((c) => c.effectId == CnEffectId.energyElixir).toList();
      if (elixirs.isNotEmpty) {
        next = _enqueueTask(next, CnQueuedTask(
          type: 'energy_elixir_react',
          playerId: p.id,
          data: {
            'cardId': elixirs.first.id,
            'teamId': teamId,
            'slot': slot.toJson(),
            'unitName': card.name,
          },
        ));
        break;
      }
    }

    // Gatilhos específicos de entrada na Fileira I ou II
    return _triggerRowEntered(next, teamId, slot, unit);
  }

  CnState _triggerRowEntered(
      CnState state, int teamId, CnSlotCoord slot, CnBoardUnit unit) {
    var next = state;

    // Quando ESTE Elemental entra na Fileira I
    if (slot.row == 1) {
      if (unit.card.effectId == CnEffectId.riptideTiger) {
        next = _drawPersonalCards(next, unit.ownerId, 1,
            reason: 'Tigre da Correnteza');
      } else if (unit.card.effectId == CnEffectId.frostfallEmperor) {
        next = _enqueueTask(next, CnQueuedTask(
          type: 'direct_damage_pick',
          playerId: unit.ownerId,
          data: {'dmg': 2, 'rows': [3], 'reason': 'Imperador da Geada'},
        ));
      } else if (unit.card.effectId == CnEffectId.typhoonFist) {
        next = _enqueueTask(next, CnQueuedTask(
          type: 'direct_damage_pick',
          playerId: unit.ownerId,
          data: {'dmg': 2, 'rows': [1], 'reason': 'Punho de Tufão'},
        ));
      }

      // Gatilho Instantâneo: Chicote Perfurante (0 AP) quando inimigo entra na Fileira I com impulso/escudo!
      final freshEntering = next.formationForTeam(teamId).unitAt(slot);
      if (freshEntering != null &&
          (freshEntering.boosts > 0 || freshEntering.shields > 0)) {
        final oppTeam = 1 - teamId;
        final oppR1 = _occupiedInRows(next.formationForTeam(oppTeam), [1]);
        if (oppR1.isNotEmpty) {
          for (final opp in next.teamPlayers(oppTeam)) {
            final lashes = opp.hand
                .where((c) => c.effectId == CnEffectId.piercingLash)
                .toList();
            if (lashes.isNotEmpty) {
              next = _enqueueTask(next, CnQueuedTask(
                type: 'piercing_lash_react',
                playerId: opp.id,
                data: {
                  'cardId': lashes.first.id,
                  'enemyTeam': teamId,
                  'enemySlot': slot.toJson(),
                },
              ));
              break;
            }
          }
        }
      }
    }

    // Quando ESTE ou OUTRO Elemental entra na Fileira II
    if (slot.row == 2) {
      if (unit.card.effectId == CnEffectId.petalMage) {
        final owner = next.playerById(unit.ownerId);
        if (owner != null && owner.discard.isNotEmpty) {
          next = _enqueueTask(next, CnQueuedTask(
            type: 'discard_to_hand_1',
            playerId: unit.ownerId,
            data: {'reason': 'Mago das Pétalas'},
          ));
        }
      }
      for (final e in next.formationForTeam(teamId).occupiedEntries) {
        if (e.coord == slot) continue;
        if (!e.unit.isEffectActiveAtRow(e.coord.row)) continue;
        if (e.unit.card.effectId == CnEffectId.coastalCoyote &&
            unit.card.faction == CnFaction.droplet) {
          next = _addTeamGold(next, teamId, 2, reason: 'Coiote Costeiro');
        } else if (e.unit.card.effectId == CnEffectId.splashBasilisk) {
          next = _addShields(next, teamId, slot, 1,
              reason: 'Basilisco Aquático');
        } else if (e.unit.card.effectId == CnEffectId.currentConjurer) {
          next = _addBoosts(next, teamId, slot, 1,
              reason: 'Conjurador da Correnteza');
        } else if (e.unit.card.effectId == CnEffectId.surgesphereMonk) {
          next = _addShields(next, teamId, slot, 1,
              reason: 'Monge da Esfera Marinha');
        }
      }
    }

    return next;
  }

  CnState _triggerUnitLeftFormation(
      CnState state, int teamId, CnSlotCoord leftSlot) {
    var next = state;
    final form = next.formationForTeam(teamId);
    for (final e in form.occupiedEntries) {
      if (!e.unit.isEffectActiveAtRow(e.coord.row)) continue;
      if (e.unit.card.effectId == CnEffectId.shrubBeetle) {
        next = _addBoosts(next, teamId, e.coord, 1, reason: 'Besouro do Arbusto');
        next = _addShields(next, teamId, e.coord, 1, reason: 'Besouro do Arbusto');
      } else if (e.unit.card.effectId == CnEffectId.agileAssailant) {
        next = _addShields(next, teamId, e.coord, 1, reason: 'Atacante Ágil');
      } else if (e.unit.card.effectId == CnEffectId.jungleJester &&
          form.isConnected(e.coord, leftSlot)) {
        next = _addBoosts(next, teamId, e.coord, 3, reason: 'Bufão da Selva');
      }
    }
    return next;
  }

  CnState _moveBoardUnitToDiscard(
      CnState state, int teamId, CnSlotCoord slot) {
    final form = state.formationForTeam(teamId);
    final unit = form.unitAt(slot);
    if (unit == null) return state;
    var next = _setFormation(state, teamId, form.withUnitAt(slot, null));
    final owner = next.playerById(unit.ownerId);
    if (owner != null) {
      next = _replacePlayer(
          next, owner.copyWith(discard: [...owner.discard, unit.card]));
    }
    next = _triggerUnitLeftFormation(next, teamId, slot);
    return next;
  }

  CnState _performSwap(
    CnState state,
    int teamId,
    CnSlotCoord a,
    CnSlotCoord b, {
    required String reason,
  }) {
    final form = state.formationForTeam(teamId);
    final uA = form.unitAt(a);
    final uB = form.unitAt(b);
    if (uA == null || uB == null) return state;
    var next = _setFormation(
      state,
      teamId,
      form.withUnitAt(a, uB).withUnitAt(b, uA),
    ).copyWith(
      log: _appendLog(
          state.log, '$reason: ${uA.card.name} (F${a.row}) ↔ ${uB.card.name} (F${b.row}).'),
    );
    if (b.row != a.row) {
      next = _triggerRowEntered(next, teamId, b, uA);
      next = _triggerRowEntered(next, teamId, a, uB);
    }
    return next;
  }

  // ==================== PIPELINE DE TAREFAS & SHIFT OBRIGATÓRIO ====================

  CnState _continuePipeline(CnState state, CnPhase fallbackPhase) {
    if (state.phase == CnPhase.gameOver) return state;

    // 1) Sempre verifica AVANÇO OBRIGATÓRIO DA FORMAÇÃO em ambos os times!
    for (final teamId in [1 - state.activeTeamIndex, state.activeTeamIndex]) {
      final req = state.formationForTeam(teamId).mandatoryShiftRequirement;
      if (req != null) {
        // Se só há 1 candidato na fileira de trás, ainda assim mostra ou move?
        // Pela regra de automação, quando há mais de 1 candidato exige escolha do dono;
        // se houver só 1 candidato (única opção legal), avança automaticamente para não travar!
        if (req.candidates.length == 1) {
          final src = req.candidates.first;
          final form = state.formationForTeam(teamId);
          final unit = form.unitAt(src)!;
          var autoNext = _setFormation(
            state,
            teamId,
            form.withUnitAt(src, null).withUnitAt(req.emptySlot, unit),
          ).copyWith(
            log: _appendLog(state.log,
                'Avanço obrigatório: ${unit.card.name} avançou para a Fileira ${req.emptySlot.row}.'),
          );
          autoNext = _triggerRowEntered(autoNext, teamId, req.emptySlot, unit);
          return _continuePipeline(autoNext, fallbackPhase);
        }

        final teamList = state.teamPlayers(teamId);
        final chooser = teamList
            .firstWhere((p) => !p.isBot, orElse: () => teamList.first)
            .id;
        return state.copyWith(
          phase: CnPhase.mandatoryShift,
          resumePhase: fallbackPhase,
          pendingChoice: CnPendingChoice(
            id: _nextId('shift'),
            kind: CnChoiceKind.chooseSlot,
            chooserPlayerId: chooser,
            prompt:
                'Avanço Obrigatório (Time ${teamId + 1}): escolha qual Elemental da Fileira ${req.sourceRow} avança para a Fileira ${req.emptySlot.row}:',
            contextKey: 'mandatory_shift',
            targetTeamId: teamId,
            allowedSlots: req.candidates,
            meta: {'emptySlot': req.emptySlot.toJson()},
          ),
          statusBanner:
              'AVANÇO OBRIGATÓRIO (Time ${teamId + 1}): escolha quem avança para a Fileira ${req.emptySlot.row}!',
        );
      }
    }

    // 2) Executa próxima tarefa encadeada (limpa fase transitória antes de rodar tarefas síncronas!)
    var next = state.copyWith(
      phase: fallbackPhase,
      clearPendingChoice: true,
    );
    while (next.queuedTasks.isNotEmpty) {
      final task = next.queuedTasks.first;
      next = next.copyWith(queuedTasks: next.queuedTasks.sublist(1));
      final handled = _runTask(next, task, fallbackPhase);
      if (handled.phase == CnPhase.waitingChoice ||
          handled.phase == CnPhase.mandatoryShift ||
          handled.phase == CnPhase.gameOver) {
        return handled;
      }
      next = handled;
      // Checa shift de novo caso a tarefa tenha derrotado/removido alguém
      for (final tid in [0, 1]) {
        if (next.formationForTeam(tid).mandatoryShiftRequirement != null) {
          return _continuePipeline(next, fallbackPhase);
        }
      }
    }

    if (fallbackPhase == CnPhase.instantWindow && next.pendingCombat != null) {
      return _evaluateInstantWindow(next.copyWith(clearPendingChoice: true));
    }

    return next.copyWith(
      phase: fallbackPhase,
      clearPendingChoice: true,
    );
  }

  CnState _runTask(CnState state, CnQueuedTask task, CnPhase fallbackPhase) {
    final actor = state.playerById(task.playerId);
    if (actor == null) return state;

    switch (task.type) {
      case 'direct_damage_pick':
        final enemyTeam = 1 - actor.teamId;
        final rows = (task.data['rows'] as List? ?? const [1, 2, 3])
            .map((e) => (e as num).toInt())
            .toList();
        final dmg = task.data['dmg'] as int? ?? 1;
        final reason = task.data['reason'] as String? ?? 'Dano';
        final targets = _occupiedInRows(state.formationForTeam(enemyTeam), rows);
        if (targets.isEmpty) return state;
        if (targets.length == 1) {
          return _applyDamageToUnit(
            state,
            targetTeamId: enemyTeam,
            targetSlot: targets.first,
            rawDamage: dmg,
            attackerPlayerId: actor.id,
            reason: reason,
          );
        }
        return _askSlotChoice(
          state,
          chooserId: actor.id,
          prompt: '$reason: escolha um Elemental inimigo para causar $dmg de dano:',
          contextKey: 'deal_direct_dmg',
          targetTeamId: enemyTeam,
          allowedSlots: targets,
          resumePhase: fallbackPhase,
          meta: {'dmg': dmg, 'reason': reason},
        );

      case 'multi_direct_dmg':
        final enemyTeam = 1 - actor.teamId;
        final rows = (task.data['rows'] as List? ?? const [2])
            .map((e) => (e as num).toInt())
            .toList();
        final maxT = task.data['maxTargets'] as int? ?? 2;
        final dmg = task.data['dmg'] as int? ?? 1;
        final reason = task.data['reason'] as String? ?? 'Dano';
        final targets = _occupiedInRows(state.formationForTeam(enemyTeam), rows);
        if (targets.isEmpty) return state;
        return state.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: fallbackPhase,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseMultipleSlots,
            chooserPlayerId: actor.id,
            prompt: '$reason: escolha até ${min(maxT, targets.length)} inimigo(s) ($dmg dano cada):',
            contextKey: 'multi_direct_dmg_choice',
            minCount: 1,
            maxCount: min(maxT, targets.length),
            targetTeamId: enemyTeam,
            allowedSlots: targets,
            meta: {'dmg': dmg, 'reason': reason},
          ),
        );

      case 'pick_own_shield':
      case 'pick_slot_shield':
        final slots = task.data.containsKey('slots')
            ? (task.data['slots'] as List)
                .map((e) => CnSlotCoord.fromJson(e as Map<String, dynamic>))
                .toList()
            : _occupiedInRows(state.formationForTeam(actor.teamId), [1, 2, 3]);
        if (slots.isEmpty) return state;
        final amt = task.data['amount'] as int? ?? 1;
        final reason = task.data['reason'] as String? ?? 'Escudo';
        return _askSlotChoice(
          state,
          chooserId: actor.id,
          prompt: '$reason: escolha um Elemental para receber +$amt escudo(s):',
          contextKey: 'add_shield_n',
          targetTeamId: actor.teamId,
          allowedSlots: slots,
          resumePhase: fallbackPhase,
          meta: {'amount': amt, 'reason': reason},
        );

      case 'pick_own_boost':
      case 'pick_slot_boost':
        final slots = task.data.containsKey('slots')
            ? (task.data['slots'] as List)
                .map((e) => CnSlotCoord.fromJson(e as Map<String, dynamic>))
                .toList()
            : _occupiedInRows(state.formationForTeam(actor.teamId), [1, 2, 3]);
        if (slots.isEmpty) return state;
        final amt = task.data['amount'] as int? ?? 1;
        final reason = task.data['reason'] as String? ?? 'Impulso';
        return _askSlotChoice(
          state,
          chooserId: actor.id,
          prompt: '$reason: escolha um Elemental para receber +$amt impulso(s):',
          contextKey: 'add_boost_n',
          targetTeamId: actor.teamId,
          allowedSlots: slots,
          resumePhase: fallbackPhase,
          meta: {'amount': amt, 'reason': reason},
        );

      case 'swap_with_unit':
        final origin =
            CnSlotCoord.fromJson(task.data['origin'] as Map<String, dynamic>);
        final cands = (task.data['candidates'] as List)
            .map((e) => CnSlotCoord.fromJson(e as Map<String, dynamic>))
            .where((s) => state.formationForTeam(actor.teamId).unitAt(s) != null)
            .toList();
        if (cands.isEmpty ||
            state.formationForTeam(actor.teamId).unitAt(origin) == null) {
          return state;
        }
        return _askSlotChoice(
          state,
          chooserId: actor.id,
          prompt:
              '${task.data['reason'] ?? 'Troca'}: escolha um Elemental conectado para trocar de posição:',
          contextKey: 'swap_with_unit_choice',
          targetTeamId: actor.teamId,
          allowedSlots: cands,
          optional: task.data['optional'] as bool? ?? false,
          resumePhase: fallbackPhase,
          meta: {'origin': origin.toJson(), 'reason': task.data['reason']},
        );

      case 'discard_to_hand_1':
        if (actor.discard.isEmpty) return state;
        return state.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: fallbackPhase,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseDiscardCard,
            chooserPlayerId: actor.id,
            prompt:
                '${task.data['reason'] ?? 'Descarte'}: escolha 1 carta do descarte para voltar à mão:',
            contextKey: 'discard_to_hand_multi',
            minCount: 1,
            maxCount: 1,
            allowedCardIds: actor.discard.map((c) => c.id).toList(),
            selectableCards: actor.discard,
          ),
        );

      case 'revive_from_discard':
        final elms = actor.discard.where((c) => c.isElemental).toList();
        if (elms.isEmpty ||
            state.formationForTeam(actor.teamId).openSlotsInFrontMostRow.isEmpty) {
          return state;
        }
        return state.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: fallbackPhase,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseDiscardCard,
            chooserPlayerId: actor.id,
            prompt:
                '${task.data['reason'] ?? 'Invocar'}: escolha 1 Elemental do descarte para colocar na formação:',
            contextKey: 'revive_from_discard_pick',
            optional: true,
            minCount: 1,
            maxCount: 1,
            allowedCardIds: elms.map((c) => c.id).toList(),
            selectableCards: elms,
          ),
        );

      case 'static_barrier_discard':
        if (actor.hand.isEmpty) return state;
        return state.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: fallbackPhase,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseHandCards,
            chooserPlayerId: actor.id,
            prompt:
                'Barreira Estática: escolha 1 carta da sua mão para descartar (reduz 3 de dano):',
            contextKey: 'static_barrier_discard',
            minCount: 1,
            maxCount: 1,
            allowedCardIds: actor.hand.map((c) => c.id).toList(),
            selectableCards: actor.hand,
          ),
        );

      case 'null_shard_react':
        final nsId = task.data['nullShardCardId'] as String? ?? '';
        if (_findCard(actor.hand, nsId) == null) return state;
        final instName = task.data['targetInstantName'] as String? ?? 'Instantâneo';
        return state.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: fallbackPhase,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseOption,
            chooserPlayerId: actor.id,
            prompt:
                'Fragmento Nulo (0 AP): deseja remover "$instName" do jogo após este uso?',
            contextKey: 'null_shard_react',
            options: [
              'Jogar Fragmento Nulo (remover $instName do jogo)',
              'Não jogar',
            ],
            meta: task.data,
          ),
        );

      case 'energy_elixir_react':
        final cardId = task.data['cardId'] as String? ?? '';
        if (_findCard(actor.hand, cardId) == null) return state;
        final unitName = task.data['unitName'] as String? ?? 'Elemental';
        return state.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: fallbackPhase,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseOption,
            chooserPlayerId: actor.id,
            prompt:
                'Elixir de Energia (0 AP): adicionar +1 Impulso e +1 Escudo em $unitName?',
            contextKey: 'energy_elixir_react',
            options: ['Jogar Elixir de Energia', 'Não jogar'],
            meta: task.data,
          ),
        );

      case 'piercing_lash_react':
        final cardId = task.data['cardId'] as String? ?? '';
        if (_findCard(actor.hand, cardId) == null) return state;
        final enemyTeam = task.data['enemyTeam'] as int? ?? (1 - actor.teamId);
        final enemySlot =
            CnSlotCoord.fromJson(task.data['enemySlot'] as Map<String, dynamic>);
        final enemyUnit = state.formationForTeam(enemyTeam).unitAt(enemySlot);
        if (enemyUnit == null ||
            (enemyUnit.boosts <= 0 && enemyUnit.shields <= 0)) {
          return state;
        }
        final opts = <String>[];
        final kinds = <String>[];
        if (enemyUnit.boosts > 0) {
          opts.add('Roubar 1 Impulso de ${enemyUnit.card.name}');
          kinds.add('boost');
        }
        if (enemyUnit.shields > 0) {
          opts.add('Roubar 1 Escudo de ${enemyUnit.card.name}');
          kinds.add('shield');
        }
        opts.add('Não jogar');
        kinds.add('skip');
        return state.copyWith(
          phase: CnPhase.waitingChoice,
          resumePhase: fallbackPhase,
          pendingChoice: CnPendingChoice(
            id: _nextId('ch'),
            kind: CnChoiceKind.chooseOption,
            chooserPlayerId: actor.id,
            prompt:
                'Chicote Perfurante (0 AP): ${enemyUnit.card.name} entrou na Fileira I inimiga!',
            contextKey: 'piercing_lash_react',
            options: opts,
            meta: {...task.data, 'optionKinds': kinds},
          ),
        );

      default:
        return state;
    }
  }

  // ==================== IA DE BOTS (APENAS PARA JOGADORES BOT) ====================

  CnState? stepBotIfNeeded(CnState state) {
    if (state.phase == CnPhase.lobby || state.phase == CnPhase.gameOver) {
      return null;
    }

    // 1) Bot em Mandatory Shift ou Waiting Choice
    if ((state.phase == CnPhase.mandatoryShift ||
            state.phase == CnPhase.waitingChoice) &&
        state.pendingChoice != null) {
      final choice = state.pendingChoice!;
      final bot = state.playerById(choice.chooserPlayerId);
      if (bot == null || !bot.isBot) return null;

      if (state.phase == CnPhase.mandatoryShift) {
        // Evita avançar o Sábio se houver outro Elemental disponível
        final form = state.formationForTeam(bot.teamId);
        final nonSage = choice.allowedSlots
            .where((s) => !(form.unitAt(s)?.card.isSage ?? false))
            .toList();
        final pick =
            nonSage.isNotEmpty ? nonSage.first : choice.allowedSlots.first;
        return submitMandatoryShift(state, bot.id, pick).state;
      }

      switch (choice.kind) {
        case CnChoiceKind.chooseSlot:
          if (choice.allowedSlots.isEmpty) {
            return submitChoice(state, playerId: bot.id, skip: true).state;
          }
          // Se estiver atacando inimigos, prefere Sábio ou menor HP restante
          final tTeam = choice.targetTeamId ?? bot.teamId;
          final form = state.formationForTeam(tTeam);
          final sorted = [...choice.allowedSlots];
          if (tTeam != bot.teamId) {
            sorted.sort((a, b) {
              final ua = form.unitAt(a);
              final ub = form.unitAt(b);
              if (ua != null && ua.card.isSage) return -1;
              if (ub != null && ub.card.isSage) return 1;
              return (ua?.remainingHp ?? 99).compareTo(ub?.remainingHp ?? 99);
            });
          }
          return submitChoice(state,
                  playerId: bot.id, selectedSlots: [sorted.first])
              .state;

        case CnChoiceKind.chooseMultipleSlots:
          final picks = choice.allowedSlots.take(choice.maxCount).toList();
          if (picks.isEmpty) {
            return submitChoice(state, playerId: bot.id, skip: true).state;
          }
          return submitChoice(state, playerId: bot.id, selectedSlots: picks)
              .state;

        case CnChoiceKind.chooseHandCards:
        case CnChoiceKind.chooseDiscardCard:
          final picks = choice.allowedCardIds.take(choice.minCount).toList();
          if (picks.length < choice.minCount && choice.optional) {
            return submitChoice(state, playerId: bot.id, skip: true).state;
          }
          return submitChoice(state, playerId: bot.id, selectedCardIds: picks)
              .state;

        case CnChoiceKind.chooseOption:
          int opt = 0;
          if (choice.contextKey == 'damage_redirect_react') {
            final actions = (choice.meta['actions'] as List? ?? const []);
            final combat = state.pendingCombat;
            if (combat != null && actions.isNotEmpty) {
              final defForm = state.formationForTeam(combat.defenderTeamId);
              final tSlot = CnSlotCoord.fromJson(
                  (actions.first as Map<String, dynamic>)['targetSlot']
                      as Map<String, dynamic>);
              final target = defForm.unitAt(tSlot);
              // Bot redireciona se o alvo for o Sábio ou estiver prestes a morrer
              if (target != null &&
                  (target.card.isSage ||
                      combat.rawIncomingBeforeShields >= target.remainingHp)) {
                opt = 1;
              }
            }
          }
          return submitChoice(state,
                  playerId: bot.id, selectedOptionIndex: opt)
              .state;
      }
    }

    // 2) Bot em Janela Instantânea
    if (state.phase == CnPhase.instantWindow && state.pendingCombat != null) {
      final combat = state.pendingCombat!;
      for (final d in state.teamPlayers(combat.defenderTeamId)) {
        if (!d.isBot || combat.defenderPassedIds.contains(d.id)) continue;
        final eligible = eligibleInstantsForCombat(state, d.id, combat);
        if (eligible.isNotEmpty && combat.rawIncomingBeforeShields > 0) {
          return respondInstant(state,
                  playerId: d.id, instantCardId: eligible.first.id)
              .state;
        }
        return respondInstant(state, playerId: d.id).state;
      }
      return null;
    }

    // 3) Turno do Time Ativo (só age se TODOS os jogadores do time ativo forem Bots ou se o único pendente for Bot)
    final activePlayers = state.teamPlayers(state.activeTeamIndex);
    final botActor = activePlayers.where((p) => p.isBot).toList();
    if (botActor.isEmpty) return null;

    // Em 4P com 1 Humano + 1 Bot no mesmo time, o Bot faz limpeza própria na Fase IV,
    // mas deixa o Humano conduzir Fases I, II e III para não atrapalhar o humano!
    final hasHumanInTeam = activePlayers.any((p) => !p.isBot);
    if (hasHumanInTeam) {
      if (state.phase == CnPhase.phase4Cleanup) {
        for (final b in botActor) {
          if (!state.cleanupDonePlayerIds.contains(b.id)) {
            final excess = max(0, b.hand.length - handRefillSize);
            final disc = b.hand.take(excess).map((c) => c.id).toList();
            return finishCleanup(state, playerId: b.id, discardCardIds: disc)
                .state;
          }
        }
      }
      return null;
    }

    final actor = botActor.first;

    // Fase I: ativa todos os Daybreaks disponíveis (Sábio +3 ouro etc.) e avança
    if (state.phase == CnPhase.phase1Daybreak) {
      final dbSlots = availableDaybreakSlots(state);
      if (dbSlots.isNotEmpty) {
        return activateDaybreak(state, actor.id, dbSlots.first).state;
      }
      return endPhase1(state, actor.id).state;
    }

    // Fase II: joga ataques, invoca se houver espaço, usa rituais/utilidades, depois vai para Fase III
    if (state.phase == CnPhase.phase2Actions) {
      if (state.apRemaining <= 0) {
        return endPhase2(state, actor.id).state;
      }
      for (final b in botActor) {
        // Prioridade 1: Invocar Elemental se houver espaço
        final openSlots =
            state.formationForTeam(b.teamId).openSlotsInFrontMostRow;
        if (openSlots.isNotEmpty) {
          final elm = b.hand.where((c) => c.isElemental).toList();
          if (elm.isNotEmpty) {
            return summonElemental(
              state,
              playerId: b.id,
              cardId: elm.first.id,
              targetSlot: openSlots.first,
            ).state;
          }
        }
        // Prioridade 2: Atacar!
        for (final cmd in b.hand.where((c) => c.kind.isAttack)) {
          final pairs = validAttackPairs(state, b.id, cmd);
          if (pairs.isNotEmpty) {
            final attSlot = pairs.keys.first;
            final tSlot = pairs[attSlot]!.first;
            final res = playCommand(
              state,
              playerId: b.id,
              cardId: cmd.id,
              attackerSlot: attSlot,
              targetSlots: [tSlot],
            );
            if (res.isOk) return res.state;
          }
        }
        // Prioridade 3: Ritual ou Utilidade
        for (final cmd in b.hand.where((c) =>
            c.kind == CnCardKind.ritualCommand ||
            c.kind == CnCardKind.utilityCommand)) {
          final res = playCommand(state, playerId: b.id, cardId: cmd.id);
          if (res.isOk) return res.state;
        }
        // Prioridade 4: Comprar carta se ainda tem AP e mão < 6
        if (b.hand.length < 6 &&
            (b.deck.isNotEmpty || b.discard.isNotEmpty)) {
          return drawAction(state, b.id).state;
        }
      }
      return endPhase2(state, actor.id).state;
    }

    // Fase III: compra uma carta acessível no mercado e avança para Fase IV
    if (state.phase == CnPhase.phase3Markets) {
      final gold = state.goldForTeam(actor.teamId);
      for (int i = 0; i < state.elementalMarketOpen.length; i++) {
        final c = state.elementalMarketOpen[i];
        if (c.cost <= gold) {
          final canDirect = gold >= c.cost + 2 &&
              state
                  .formationForTeam(actor.teamId)
                  .openSlotsInFrontMostRow
                  .isNotEmpty;
          return buyMarketCard(
            state,
            playerId: actor.id,
            isElementalMarket: true,
            openIndex: i,
            directSummon: canDirect,
          ).state;
        }
      }
      for (int i = 0; i < state.commandMarketOpen.length; i++) {
        final c = state.commandMarketOpen[i];
        if (c.cost <= gold) {
          return buyMarketCard(
            state,
            playerId: actor.id,
            isElementalMarket: false,
            openIndex: i,
          ).state;
        }
      }
      return endPhase3(state, actor.id).state;
    }

    // Fase IV: descarta excesso e recompra até 5
    if (state.phase == CnPhase.phase4Cleanup) {
      for (final b in botActor) {
        if (!state.cleanupDonePlayerIds.contains(b.id)) {
          final excess = max(0, b.hand.length - handRefillSize);
          final disc = b.hand.take(excess).map((c) => c.id).toList();
          return finishCleanup(state, playerId: b.id, discardCardIds: disc)
              .state;
        }
      }
    }

    return null;
  }

  // ==================== AUXILIARES INTERNOS ====================

  CnState _addTeamGold(CnState state, int teamId, int amount,
      {required String reason}) {
    if (amount <= 0) return state;
    final nextGold = [...state.teamGold];
    final before = nextGold[teamId];
    nextGold[teamId] = min(state.maxGold, before + amount);
    final gained = nextGold[teamId] - before;
    return state.copyWith(
      teamGold: nextGold,
      log: _appendLog(state.log,
          '$reason: Time ${teamId + 1} ganhou +$gained ouro (Total: ${nextGold[teamId]}/${state.maxGold}).'),
    );
  }

  CnState _addBoosts(
      CnState state, int teamId, CnSlotCoord slot, int amount,
      {required String reason}) {
    final u = state.formationForTeam(teamId).unitAt(slot);
    if (u == null || amount <= 0) return state;
    return _updateUnit(state, teamId, slot, u.copyWith(boosts: u.boosts + amount))
        .copyWith(
      log: _appendLog(
          state.log, '$reason: +$amount impulso(s) em ${u.card.name}.'),
    );
  }

  CnState _addShields(
      CnState state, int teamId, CnSlotCoord slot, int amount,
      {required String reason}) {
    final u = state.formationForTeam(teamId).unitAt(slot);
    if (u == null || amount <= 0) return state;
    var next =
        _updateUnit(state, teamId, slot, u.copyWith(shields: u.shields + amount))
            .copyWith(
      log: _appendLog(
          state.log, '$reason: +$amount escudo(s) em ${u.card.name}.'),
    );
    // Gatilho: Bruto Couraça de Pedra -> ao ganhar escudos, ganha +1 impulso!
    if (u.card.effectId == CnEffectId.boulderhideBrute &&
        u.isEffectActiveAtRow(slot.row)) {
      next = _addBoosts(next, teamId, slot, 1,
          reason: 'Bruto Couraça de Pedra');
    }
    return next;
  }

  CnState _removeAllShields(CnState state, int teamId, CnSlotCoord slot,
      {required bool triggerOnRemove}) {
    final u = state.formationForTeam(teamId).unitAt(slot);
    if (u == null || u.shields <= 0) return state;
    var next = _updateUnit(state, teamId, slot, u.copyWith(shields: 0));
    if (triggerOnRemove) {
      next = _triggerOnShieldRemoved(next, teamId);
    }
    return next;
  }

  CnState _triggerOnShieldRemoved(CnState state, int teamId) {
    var next = state;
    final form = next.formationForTeam(teamId);
    for (final e in form.occupiedEntries) {
      if (!e.unit.isEffectActiveAtRow(e.coord.row)) continue;
      if (e.unit.card.effectId == CnEffectId.oxenAvenger) {
        next = _enqueueTask(next, CnQueuedTask(
          type: 'direct_damage_pick',
          playerId: e.unit.ownerId,
          data: {'dmg': 1, 'rows': [1, 2, 3], 'reason': 'Boi Vingador'},
        ));
      } else if (e.unit.card.effectId == CnEffectId.rockBuck) {
        next = _drawPersonalCards(next, e.unit.ownerId, 1,
            reason: 'Cervo de Rocha');
      }
    }
    return next;
  }

  CnState _drawPersonalCards(CnState state, String playerId, int count,
      {required String reason}) {
    final p = state.playerById(playerId);
    if (p == null || count <= 0) return state;
    var deck = [...p.deck];
    var discard = [...p.discard];
    final hand = [...p.hand];
    int drawn = 0;
    for (int i = 0; i < count; i++) {
      if (deck.isEmpty && discard.isNotEmpty) {
        deck = [...discard]..shuffle(_random);
        discard = [];
      }
      if (deck.isEmpty) break;
      hand.add(deck.removeAt(0));
      drawn++;
    }
    return _replacePlayer(
      state,
      p.copyWith(deck: deck, discard: discard, hand: hand),
    ).copyWith(
      lastDrawSeq: drawn > 0 ? state.lastDrawSeq + 1 : state.lastDrawSeq,
      lastDrawPlayerId: drawn > 0 ? playerId : state.lastDrawPlayerId,
      log: _appendLog(state.log, '$reason: ${p.name} comprou $drawn carta(s).'),
    );
  }

  CnState _askSlotChoice(
    CnState state, {
    required String chooserId,
    required String prompt,
    required String contextKey,
    required int targetTeamId,
    required List<CnSlotCoord> allowedSlots,
    required CnPhase resumePhase,
    bool optional = false,
    Map<String, dynamic> meta = const {},
  }) =>
      state.copyWith(
        phase: CnPhase.waitingChoice,
        resumePhase: resumePhase,
        pendingChoice: CnPendingChoice(
          id: _nextId('ch'),
          kind: CnChoiceKind.chooseSlot,
          chooserPlayerId: chooserId,
          prompt: prompt,
          contextKey: contextKey,
          optional: optional,
          targetTeamId: targetTeamId,
          allowedSlots: allowedSlots,
          meta: meta,
        ),
        statusBanner: prompt,
      );

  CnState _enqueueTask(CnState state, CnQueuedTask task) =>
      state.copyWith(queuedTasks: [...state.queuedTasks, task]);

  List<CnSlotCoord> _occupiedInRows(CnFormation form, List<int> rows) => form
      .occupiedEntries
      .where((e) => rows.contains(e.coord.row))
      .map((e) => e.coord)
      .toList();

  CnState _setFormation(CnState state, int teamId, CnFormation form) {
    final forms = [...state.formations];
    forms[teamId] = form;
    return state.copyWith(formations: forms);
  }

  CnState _updateUnit(
      CnState state, int teamId, CnSlotCoord slot, CnBoardUnit unit) {
    return _setFormation(
        state, teamId, state.formationForTeam(teamId).withUnitAt(slot, unit));
  }

  CnState _replacePlayer(CnState state, CnPlayer updated) => state.copyWith(
        players: state.players
            .map((p) => p.id == updated.id ? updated : p)
            .toList(),
      );

  CnCard? _findCard(List<CnCard> list, String id) {
    for (final c in list) {
      if (c.id == id) return c;
    }
    return null;
  }

  CnState _recordCardPlay(
    CnState state, {
    required String playerId,
    required String playerName,
    required CnCard card,
    required String destination,
    String? actorUnitName,
  }) {
    final nextSeq = state.lastPlaySeq + 1;
    final play = CnTurnCardPlay(
      seq: nextSeq,
      playerId: playerId,
      playerName: playerName,
      cardName: card.name,
      cardAssetPath: card.assetPath,
      destination: destination,
      actorUnitName: actorUnitName,
    );
    final updated = [...state.turnCardPlays, play];
    return state.copyWith(
      lastPlaySeq: nextSeq,
      turnCardPlays: updated.length > 12
          ? updated.sublist(updated.length - 12)
          : updated,
    );
  }

  List<String> _appendLog(List<String> current, String msg) {
    final next = [...current, msg];
    if (next.length > 80) return next.sublist(next.length - 80);
    return next;
  }
}
