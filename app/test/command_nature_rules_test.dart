import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:detetive_forense/games/command_nature/data/cn_catalog.dart';
import 'package:detetive_forense/games/command_nature/engine/cn_engine.dart';
import 'package:detetive_forense/games/command_nature/models/cn_models.dart';
import 'package:detetive_forense/games/command_nature/network/cn_host_server.dart';
import 'package:detetive_forense/games/command_nature/network/cn_session_controller.dart';
import 'package:detetive_forense/games/command_nature/ui/screens/cn_game_screen.dart';
import 'package:detetive_forense/games/command_nature/ui/screens/cn_rules_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CnState _createStarted2P(
  CnEngine engine, {
  CnFaction f1 = CnFaction.droplet,
  CnFaction f2 = CnFaction.leaf,
  int forceStartTeam = 0,
}) {
  var state = engine.createLobby(
    roomCode: 'CN2P',
    roomName: 'Duelo 1x1',
    hostIp: '127.0.0.1',
    hostPort: CnHostServer.defaultPort,
    connectionType: NetworkConnectionType.wifi,
    isFourPlayer: false,
    hostId: 'p1',
    hostName: 'Torrent',
    hostFaction: f1,
  );
  state = engine
      .addPlayer(state, playerId: 'p2', name: 'Porella', preferredFaction: f2)
      .state;
  return engine.startGame(state, forceStartTeam: forceStartTeam).state;
}

CnState _createStarted4P(CnEngine engine, {int forceStartTeam = 0}) {
  var state = engine.createLobby(
    roomCode: 'CN4P',
    roomName: 'Duplas 2x2',
    hostIp: '127.0.0.1',
    hostPort: CnHostServer.defaultPort,
    connectionType: NetworkConnectionType.wifi,
    isFourPlayer: true,
    hostId: 'p1',
    hostName: 'P1',
    hostFaction: CnFaction.droplet,
  );
  state = engine
      .addPlayer(state,
          playerId: 'p2', name: 'P2', preferredFaction: CnFaction.leaf)
      .state;
  state = engine
      .addPlayer(state,
          playerId: 'p3', name: 'P3', preferredFaction: CnFaction.pebble)
      .state;
  state = engine
      .addPlayer(state,
          playerId: 'p4', name: 'P4', preferredFaction: CnFaction.twig)
      .state;
  return engine.startGame(state, forceStartTeam: forceStartTeam).state;
}

CnCard _findMarketCard(List<CnCard> deck, CnEffectId effectId) =>
    deck.firstWhere((c) => c.effectId == effectId);

void main() {
  group('Command of Nature • Catálogo e Integridade dos 154 Assets', () {
    test('Todos os 4 Pacotes de Sábio, Mercados (85 + 57) e 140 cartas únicas estão íntegros no disco',
        () {
      for (final f in CnFactionExt.playable) {
        final pack = CnCatalog.buildSagePack(f, 'test_${f.name}');
        expect(pack.allCards.length, 17, reason: 'Pacote de $f deve ter 17 cartas');
        expect(pack.sage.isSage, isTrue);
        expect(pack.sage.str, 3);
        expect(pack.sage.hp, 12);
        expect(pack.champions.keys.toSet(), {4, 6, 8});
        expect(pack.basics.length, 4);
        expect(pack.warriors.length, 3);
        expect(pack.commands.length, 6);
        expect(CnCatalog.factionActionsFor(f).length, 3);
      }

      final cmdDeck = CnCatalog.buildCommandMarketDeck();
      final elmDeck = CnCatalog.buildElementalMarketDeck();
      expect(cmdDeck.length, 85);
      expect(elmDeck.length, 57);

      final showcase = CnCatalog.uniqueCardShowcase();
      expect(showcase.length, 140);

      final allAssets = CnCatalog.allAssetPaths();
      expect(allAssets.length, greaterThanOrEqualTo(154));
      for (final path in allAssets) {
        expect(
          File(path).existsSync(),
          isTrue,
          reason: 'Asset faltando no disco: $path',
        );
      }
    });
  });

  group('Command of Nature • Preparação Oficial (2P e 4P) e Grafo Triangular', () {
    test('Setup 2P oficial: formação 1-2-3, 8 cartas iniciais -> 5 na mão, ouro 0 vs 3, 4 AP', () {
      final engine = CnEngine(random: Random(7));
      final state = _createStarted2P(engine, forceStartTeam: 0);

      expect(state.phase, CnPhase.phase1Daybreak);
      expect(state.apPerTurn, 4);
      expect(state.maxGold, 12);
      expect(state.teamGold, [0, 3]);
      expect(state.elementalMarketOpen.length, 3);
      expect(state.commandMarketOpen.length, 3);
      expect(state.elementalMarketDeck.length, 57 - 3);
      expect(state.commandMarketDeck.length, 85 - 3);

      for (int t = 0; t < 2; t++) {
        final f = state.formationForTeam(t);
        expect(f.row1.length, 1);
        expect(f.row2.length, 2);
        expect(f.row3.length, 3);
        expect(f.occupiedEntries.length, 6);
        expect(f.unitAt(const CnSlotCoord(1, 0))!.card.isBasic, isTrue);
        expect(f.unitAt(const CnSlotCoord(2, 0))!.card.isBasic, isTrue);
        expect(f.unitAt(const CnSlotCoord(2, 1))!.card.isBasic, isTrue);
        expect(f.unitAt(const CnSlotCoord(3, 0))!.card.kind,
            CnCardKind.warriorElemental);
        expect(f.unitAt(const CnSlotCoord(3, 1))!.card.isSage, isTrue);
        expect(f.unitAt(const CnSlotCoord(3, 2))!.card.kind,
            CnCardKind.warriorElemental);
      }

      for (final p in state.players) {
        expect(p.hand.length, 5);
        expect(p.deck.length, 3);
        expect(p.discard, isEmpty);
        expect(p.level, 1);
        expect(p.championsOnBoard.keys.toSet(), {4, 6, 8});
      }
    });

    test('Setup 4P oficial: formação 2-4-6, ouro 0 vs 4, limite 20, 6 AP e mão compartilhada entre colegas',
        () {
      final engine = CnEngine(random: Random(11));
      final state = _createStarted4P(engine, forceStartTeam: 0);

      expect(state.apPerTurn, 6);
      expect(state.maxGold, 20);
      expect(state.teamGold, [0, 4]);
      expect(state.formationForTeam(0).occupiedEntries.length, 12);
      expect(state.formationForTeam(1).occupiedEntries.length, 12);
      expect(state.formationForTeam(0).unitAt(const CnSlotCoord(3, 1))!.card.isSage,
          isTrue);
      expect(state.formationForTeam(0).unitAt(const CnSlotCoord(3, 4))!.card.isSage,
          isTrue);

      // P1 e P3 estão no Time 0; P2 e P4 estão no Time 1
      final p1View = state.forPlayer('p1');
      expect(p1View.playerById('p1')!.hand.length, 5);
      expect(p1View.playerById('p3')!.hand.length, 5); // colega visível!
      expect(p1View.playerById('p2')!.hand, isEmpty); // inimigo oculto!
      expect(p1View.playerById('p2')!.handCount, 5);
      expect(p1View.playerById('p4')!.hand, isEmpty); // inimigo oculto!
    });

    test('Grafo oficial de conectividade triangular em 2P e 4P', () {
      final f2 = CnFormation.empty(isFourPlayer: false);
      expect(f2.isConnected(const CnSlotCoord(1, 0), const CnSlotCoord(2, 0)),
          isTrue);
      expect(f2.isConnected(const CnSlotCoord(1, 0), const CnSlotCoord(2, 1)),
          isTrue);
      expect(f2.isConnected(const CnSlotCoord(1, 0), const CnSlotCoord(3, 1)),
          isFalse);
      expect(f2.isConnected(const CnSlotCoord(2, 0), const CnSlotCoord(2, 1)),
          isTrue);
      expect(f2.isConnected(const CnSlotCoord(2, 0), const CnSlotCoord(3, 0)),
          isTrue);
      expect(f2.isConnected(const CnSlotCoord(2, 0), const CnSlotCoord(3, 1)),
          isTrue);
      expect(f2.isConnected(const CnSlotCoord(2, 0), const CnSlotCoord(3, 2)),
          isFalse);
      expect(f2.isConnected(const CnSlotCoord(3, 0), const CnSlotCoord(3, 2)),
          isFalse);

      final f4 = CnFormation.empty(isFourPlayer: true);
      // Conexões horizontais entre os dois triângulos combinados
      expect(f4.isConnected(const CnSlotCoord(1, 0), const CnSlotCoord(1, 1)),
          isTrue);
      expect(f4.isConnected(const CnSlotCoord(2, 1), const CnSlotCoord(2, 2)),
          isTrue);
      expect(f4.isConnected(const CnSlotCoord(3, 2), const CnSlotCoord(3, 3)),
          isTrue);
      // Diagonais não atravessam entre metades separadas
      expect(f4.isConnected(const CnSlotCoord(1, 0), const CnSlotCoord(2, 2)),
          isFalse);
      expect(f4.isConnected(const CnSlotCoord(1, 1), const CnSlotCoord(2, 2)),
          isTrue);
    });
  });

  group('Command of Nature • Fases, Combate, Instantâneos, Shift, Level-Up e Mercados', () {
    test('Amanhecer do Sábio gera +3 ouro (1x por turno), Troca conectada e Invocação na fileira mais à frente',
        () {
      final engine = CnEngine(random: Random(1));
      var state = _createStarted2P(engine, forceStartTeam: 0);

      // Ativa Daybreak do Sábio (3,1) -> +3 ouro
      final dbRes = engine.activateDaybreak(state, 'p1', const CnSlotCoord(3, 1));
      expect(dbRes.isOk, isTrue);
      state = dbRes.state;
      expect(state.goldForTeam(0), 3);

      // Não pode ativar duas vezes no mesmo turno
      final dbAgain =
          engine.activateDaybreak(state, 'p1', const CnSlotCoord(3, 1));
      expect(dbAgain.isOk, isFalse);

      // Avança para Fase II (4 AP)
      state = engine.endPhase1(state, 'p1').state;
      expect(state.phase, CnPhase.phase2Actions);
      expect(state.apRemaining, 4);

      // Troca inválida (não conectados: (1,0) e (3,1))
      final badSwap = engine.swapUnits(
        state,
        playerId: 'p1',
        slotA: const CnSlotCoord(1, 0),
        slotB: const CnSlotCoord(3, 1),
      );
      expect(badSwap.isOk, isFalse);

      // Troca válida ((1,0) e (2,0)) gasta 1 AP
      final okSwap = engine.swapUnits(
        state,
        playerId: 'p1',
        slotA: const CnSlotCoord(1, 0),
        slotB: const CnSlotCoord(2, 0),
      );
      expect(okSwap.isOk, isTrue);
      state = okSwap.state;
      expect(state.apRemaining, 3);

      // Regra de Invocação: se Fileira I e Fileira II estiverem abertas, só pode invocar na Fileira I!
      final f0 = state.formationForTeam(0);
      final sparseF0 = f0
          .withUnitAt(const CnSlotCoord(1, 0), null)
          .withUnitAt(const CnSlotCoord(2, 0), null);
      final basicCard =
          CnCatalog.buildSagePack(CnFaction.droplet, 'extra').basics.first;
      final p1 = state.playerById('p1')!;
      state = state.copyWith(
        formations: [sparseF0, state.formationForTeam(1)],
        players: state.players
            .map((p) => p.id == 'p1' ? p.copyWith(hand: [...p.hand, basicCard]) : p)
            .toList(),
      );

      final wrongRowSummon = engine.summonElemental(
        state,
        playerId: 'p1',
        cardId: basicCard.id,
        targetSlot: const CnSlotCoord(2, 0),
      );
      expect(wrongRowSummon.isOk, isFalse);

      final rightRowSummon = engine.summonElemental(
        state,
        playerId: 'p1',
        cardId: basicCard.id,
        targetSlot: const CnSlotCoord(1, 0),
      );
      expect(rightRowSummon.isOk, isTrue);
      expect(rightRowSummon.state.apRemaining, 2);
      expect(
        rightRowSummon.state
            .formationForTeam(0)
            .unitAt(const CnSlotCoord(1, 0))!
            .card
            .id,
        basicCard.id,
      );
      expect(p1.hand.length, 5);
    });

    test('Combate completo: fórmula, Instantâneo 0 AP, Barreira Estática (escolha), Fragmento Nulo, remoção de Impulsos/Escudos e Shift em cascata',
        () {
      final engine = CnEngine(random: Random(3));
      var state = _createStarted2P(engine, forceStartTeam: 0);
      state = engine.endPhase1(state, 'p1').state;

      final cmdDeck = CnCatalog.buildCommandMarketDeck();
      final closeStrike =
          CnCatalog.buildSagePack(CnFaction.droplet, 'atk').commands.first;
      final nullShard = _findMarketCard(cmdDeck, CnEffectId.nullShard);
      final staticBarrier = _findMarketCard(cmdDeck, CnEffectId.staticBarrier);
      final fodder1 = _findMarketCard(cmdDeck, CnEffectId.divineDelight);
      final fodder2 = _findMarketCard(cmdDeck, CnEffectId.magicRemedy);

      // Dá +3 impulsos ao atacante na Fileira I (FOR 2 + 3 = 5) e 1 escudo ao defensor na Fileira I (HP 2)
      final f0 = state.formationForTeam(0);
      final f1 = state.formationForTeam(1);
      final attUnit = f0.unitAt(const CnSlotCoord(1, 0))!.copyWith(boosts: 3);
      final defUnit = f1.unitAt(const CnSlotCoord(1, 0))!.copyWith(shields: 1);

      state = state.copyWith(
        formations: [
          f0.withUnitAt(const CnSlotCoord(1, 0), attUnit),
          f1.withUnitAt(const CnSlotCoord(1, 0), defUnit),
        ],
        players: state.players.map((p) {
          if (p.id == 'p1') {
            return p.copyWith(hand: [closeStrike, nullShard], discard: const []);
          }
          return p.copyWith(
              hand: [staticBarrier, fodder1, fodder2], discard: const []);
        }).toList(),
      );

      // P1 ataca Fileira I inimiga -> abre Janela Instantânea para P2!
      final atkRes = engine.playCommand(
        state,
        playerId: 'p1',
        cardId: closeStrike.id,
        attackerSlot: const CnSlotCoord(1, 0),
        targetSlots: const [CnSlotCoord(1, 0)],
      );
      expect(atkRes.isOk, isTrue);
      state = atkRes.state;
      expect(state.phase, CnPhase.instantWindow);
      expect(state.pendingCombat!.rawIncomingBeforeShields, 5);

      // P2 joga Barreira Estática (-3 dano, exige escolher qual carta descartar entre fodder1 e fodder2!)
      final sbRes = engine.respondInstant(state,
          playerId: 'p2', instantCardId: staticBarrier.id);
      expect(sbRes.isOk, isTrue);
      state = sbRes.state;
      expect(state.phase, CnPhase.waitingChoice);
      expect(state.pendingChoice!.contextKey, 'static_barrier_discard');

      // P2 escolhe descartar fodder2 (decisão real do jogador!)
      final discRes = engine.submitChoice(state,
          playerId: 'p2', selectedCardIds: [fodder2.id]);
      expect(discRes.isOk, isTrue);
      state = discRes.state;

      // Agora abre reação de Fragmento Nulo (Null Shard) para P1!
      expect(state.phase, CnPhase.waitingChoice);
      expect(state.pendingChoice!.contextKey, 'null_shard_react');

      // P1 joga Fragmento Nulo (opção 0) -> remove Barreira Estática do jogo!
      final nsRes =
          engine.submitChoice(state, playerId: 'p1', selectedOptionIndex: 0);
      expect(nsRes.isOk, isTrue);
      state = nsRes.state;

      // Combate resolve: (2 + 3 - 3) = 2 bruto; defensor tem 1 escudo -> 2 - 1 = 1 de dano final;
      // TODOS os escudos do defensor são removidos e TODOS os impulsos do atacante são removidos!
      expect(state.phase, CnPhase.phase2Actions);
      final afterAtt =
          state.formationForTeam(0).unitAt(const CnSlotCoord(1, 0))!;
      final afterDef =
          state.formationForTeam(1).unitAt(const CnSlotCoord(1, 0))!;
      expect(afterAtt.boosts, 0);
      expect(afterAtt.attackedThisTurn, isTrue);
      expect(afterDef.shields, 0);
      expect(afterDef.damage, 1);

      // Barreira Estática foi removida do jogo (não está no descarte de P2!)
      expect(
        state.playerById('p2')!.discard.any((c) => c.id == staticBarrier.id),
        isFalse,
      );

      // Mesmo atacante não pode atacar segunda vez no mesmo turno
      final secondStrike =
          CnCatalog.buildSagePack(CnFaction.droplet, 'atk2').commands.first;
      state = state.copyWith(
        players: state.players
            .map((p) => p.id == 'p1' ? p.copyWith(hand: [secondStrike]) : p)
            .toList(),
      );
      final doubleAtk = engine.playCommand(
        state,
        playerId: 'p1',
        cardId: secondStrike.id,
        attackerSlot: const CnSlotCoord(1, 0),
        targetSlots: const [CnSlotCoord(1, 0)],
      );
      expect(doubleAtk.isOk, isFalse);
    });

    test('Rei Crustáceo (troca protetora), Leopardo da Calamidade (mantém impulsos), Level-Up Campeão no topo do descarte e Shift em cascata',
        () {
      final engine = CnEngine(random: Random(9));
      var state = _createStarted2P(engine,
          f1: CnFaction.twig, f2: CnFaction.droplet, forceStartTeam: 0);
      state = engine.endPhase1(state, 'p1').state;

      final twigPack = CnCatalog.buildSagePack(CnFaction.twig, 'tw');
      final dropPack = CnCatalog.buildSagePack(CnFaction.droplet, 'dr');
      final calamity = twigPack.champions[8]!; // FOR 3 / HP 8, mantém impulsos!
      final kingCrust = dropPack.champions[6]!; // FOR 3 / HP 7, troca com conectado!
      final closeStrike = twigPack.commands.first;

      // Coloca Leopardo da Calamidade (com +4 impulsos) na F1 de P1 (nível 3 -> ao derrotar vai para Nv 4!)
      // Coloca Rei Crustáceo na F2 (2,0) conectado à F1 (1,0) de P2!
      final f0 = state.formationForTeam(0).withUnitAt(
        const CnSlotCoord(1, 0),
        CnBoardUnit(instanceId: 'cal', card: calamity, ownerId: 'p1', boosts: 4),
      );
      final f1 = state.formationForTeam(1).withUnitAt(
        const CnSlotCoord(2, 0),
        CnBoardUnit(instanceId: 'king', card: kingCrust, ownerId: 'p2'),
      );

      state = state.copyWith(
        formations: [f0, f1],
        players: state.players.map((p) {
          if (p.id == 'p1') {
            return p.copyWith(level: 3, hand: [closeStrike]);
          }
          return p.copyWith(hand: const []); // sem instantâneos
        }).toList(),
      );

      // P1 ataca F1 de P2 (dano 3 + 4 = 7!) -> pergunta a P2 se deseja ativar Rei Crustáceo!
      final atk = engine.playCommand(
        state,
        playerId: 'p1',
        cardId: closeStrike.id,
        attackerSlot: const CnSlotCoord(1, 0),
        targetSlots: const [CnSlotCoord(1, 0)],
      );
      expect(atk.isOk, isTrue);
      state = atk.state;
      expect(state.phase, CnPhase.waitingChoice);
      expect(state.pendingChoice!.contextKey, 'damage_redirect_react');

      // P2 ativa Rei Crustáceo (opção 1): Rei Crustáceo troca para F1 e sofre os 7 de dano (morre no lugar!)
      final redir =
          engine.submitChoice(state, playerId: 'p2', selectedOptionIndex: 1);
      expect(redir.isOk, isTrue);
      state = redir.state;

      // Leopardo da Calamidade MANTEVE seus 4 impulsos!
      expect(
        state.formationForTeam(0).unitAt(const CnSlotCoord(1, 0))!.boosts,
        4,
      );

      // P1 subiu do Nível 3 para o Nível 4 e desbloqueou o Campeão Nv 4 no TOPO do descarte!
      final p1After = state.playerById('p1')!;
      expect(p1After.level, 4);
      expect(p1After.championsOnBoard.containsKey(4), isFalse);
      expect(p1After.discard.last.championLevel, 4);

      // Como F1 de P2 esvaziou, disparou Avanço Obrigatório (Shift) da Fileira II para Fileira I!
      expect(state.phase, CnPhase.mandatoryShift);
      expect(state.pendingChoice!.targetTeamId, 1);

      // P2 avança (2,0) para (1,0) -> abre vazio na Fileira II -> CASCATA Shift da Fileira III para Fileira II!
      final shift1 =
          engine.submitMandatoryShift(state, 'p2', const CnSlotCoord(2, 0));
      expect(shift1.isOk, isTrue);
      state = shift1.state;
      expect(state.phase, CnPhase.mandatoryShift);
      expect(state.pendingChoice!.allowedSlots.every((s) => s.row == 3), isTrue);

      // P2 avança (3,0) para (2,0) -> cascata concluída!
      final shift2 =
          engine.submitMandatoryShift(state, 'p2', const CnSlotCoord(3, 0));
      expect(shift2.isOk, isTrue);
      expect(shift2.state.phase, CnPhase.phase2Actions);
    });

    test('Ritual valida conexões de mesma facção e NÃO impede os participantes de atacar no mesmo turno',
        () {
      final engine = CnEngine(random: Random(15));
      var state = _createStarted2P(engine, forceStartTeam: 0);
      state = engine.endPhase1(state, 'p1').state;

      final cmdDeck = CnCatalog.buildCommandMarketDeck();
      final protectionRitual =
          _findMarketCard(cmdDeck, CnEffectId.protectionRitual);
      final grimBlade = _findMarketCard(cmdDeck, CnEffectId.grimBlade);

      state = state.copyWith(
        players: state.players.map((p) {
          if (p.id == 'p1') return p.copyWith(hand: [protectionRitual, grimBlade]);
          return p.copyWith(hand: const []);
        }).toList(),
      );

      // Todos os 6 Elementais de P1 são Droplet conectados -> Ritual de Proteção (3+) passa!
      final ritRes = engine.playCommand(state,
          playerId: 'p1', cardId: protectionRitual.id);
      expect(ritRes.isOk, isTrue);
      state = ritRes.state;
      final r1Unit = state.formationForTeam(0).unitAt(const CnSlotCoord(1, 0))!;
      expect(r1Unit.performedRitualThisTurn, isTrue);
      expect(r1Unit.shields, 1);
      expect(r1Unit.attackedThisTurn, isFalse);

      // Participante do Ritual AINDA PODE ATACAR com Lâmina Sombria (+2 dano por ter feito ritual!)
      final atkRes = engine.playCommand(
        state,
        playerId: 'p1',
        cardId: grimBlade.id,
        attackerSlot: const CnSlotCoord(1, 0),
        targetSlots: const [CnSlotCoord(1, 0)],
      );
      expect(atkRes.isOk, isTrue);
      // FOR 2 + 2 (Grim Blade) = 4 >= HP 2 -> derrota F1 inimiga e gera Mandatory Shift!
      expect(atkRes.state.phase, CnPhase.mandatoryShift);
    });

    test('Fase III Mercados (Compra com reposição imediata, Invocação Direta +2, Venda ★=1/ceil(custo/2), Atualizar 1g) e Fase IV Limpeza',
        () {
      final engine = CnEngine(random: Random(21));
      var state = _createStarted2P(engine, forceStartTeam: 0);
      state = engine.endPhase1(state, 'p1').state;
      state = engine.endPhase2(state, 'p1').state;
      expect(state.phase, CnPhase.phase3Markets);

      // Dá 10 ouro ao Time 0 e abre 1 espaço na F3 (sem disparar Shift) para testar Invocação Direta
      state = state.copyWith(
        teamGold: [10, 3],
        formations: [
          state.formationForTeam(0).withUnitAt(const CnSlotCoord(3, 0), null),
          state.formationForTeam(1),
        ],
      );

      // Compra 1 carta do Mercado de Comandos -> repõe imediatamente para 3!
      final boughtCmd = state.commandMarketOpen.first;
      final buyRes = engine.buyMarketCard(
        state,
        playerId: 'p1',
        isElementalMarket: false,
        openIndex: 0,
      );
      expect(buyRes.isOk, isTrue);
      state = buyRes.state;
      expect(state.commandMarketOpen.length, 3);
      expect(state.playerById('p1')!.discard.any((c) => c.id == boughtCmd.id),
          isTrue);
      expect(state.goldForTeam(0), 10 - boughtCmd.cost);

      // Invocação Direta (+2 ouro) coloca Elemental direto na fileira mais à frente aberta (F3)!
      state = state.copyWith(teamGold: [12, 3]);
      final directElm = state.elementalMarketOpen.first;
      final dirRes = engine.buyMarketCard(
        state,
        playerId: 'p1',
        isElementalMarket: true,
        openIndex: 0,
        directSummon: true,
      );
      expect(dirRes.isOk, isTrue);
      state = dirRes.state;
      expect(state.elementalMarketOpen.length, 3);
      expect(
        state.formationForTeam(0).unitAt(const CnSlotCoord(3, 0))!.card.id,
        directElm.id,
      );
      expect(state.goldForTeam(0), 12 - (directElm.cost + 2));

      // Venda de carta do Pacote de Sábio (★) = 1 ouro; Mercado custo 5 = ceil(5/2) = 3 ouro!
      final sageCard = state.playerById('p1')!.hand.first;
      expect(sageCard.sellValue, 1);
      final goldBeforeSell = state.goldForTeam(0);
      final sellRes = engine.sellHandCard(state, 'p1', sageCard.id);
      expect(sellRes.isOk, isTrue);
      state = sellRes.state;
      expect(state.goldForTeam(0), min(12, goldBeforeSell + 1));

      final cost5Card =
          _findMarketCard(CnCatalog.buildCommandMarketDeck(), CnEffectId.obliterate);
      expect(cost5Card.cost, 5);
      expect(cost5Card.sellValue, 3);

      // Atualizar Mercado gasta 1 ouro e renova as 3 cartas
      final beforeRefreshIds =
          state.commandMarketOpen.map((c) => c.id).toSet();
      final goldBeforeRef = state.goldForTeam(0);
      final refRes = engine.refreshMarket(state, 'p1', false);
      expect(refRes.isOk, isTrue);
      state = refRes.state;
      expect(state.goldForTeam(0), goldBeforeRef - 1);
      expect(state.commandMarketOpen.map((c) => c.id).toSet(),
          isNot(beforeRefreshIds));

      // Fase IV Limpeza: recompra até 5 e passa o turno para Time 2!
      state = engine.endPhase3(state, 'p1').state;
      expect(state.phase, CnPhase.phase4Cleanup);
      final cleanRes = engine.finishCleanup(state, playerId: 'p1');
      expect(cleanRes.isOk, isTrue);
      state = cleanRes.state;
      expect(state.playerById('p1')!.hand.length, 5);
      expect(state.activeTeamIndex, 1);
      expect(state.turnNumber, 2);
      expect(state.phase, CnPhase.phase1Daybreak);
    });

    test('Vitória 4P exige derrotar AMBOS os Sábios da equipe adversária', () {
      final engine = CnEngine(random: Random(33));
      var state = _createStarted4P(engine, forceStartTeam: 0);
      state = engine.endPhase1(state, 'p1').state;

      // Coloca os 2 Sábios inimigos com 1 HP restante na Fileira I inimiga
      final f1 = state.formationForTeam(1);
      final sage1 = f1.unitAt(const CnSlotCoord(3, 1))!.copyWith(damage: 11);
      final sage2 = f1.unitAt(const CnSlotCoord(3, 4))!.copyWith(damage: 11);
      final modF1 = f1
          .withUnitAt(const CnSlotCoord(1, 0), sage1)
          .withUnitAt(const CnSlotCoord(1, 1), sage2)
          .withUnitAt(const CnSlotCoord(3, 1), null)
          .withUnitAt(const CnSlotCoord(3, 4), null);

      final strike1 =
          CnCatalog.buildSagePack(CnFaction.droplet, 's1').commands[0];
      final strike2 =
          CnCatalog.buildSagePack(CnFaction.pebble, 's2').commands[0];

      state = state.copyWith(
        formations: [state.formationForTeam(0), modF1],
        players: state.players.map((p) {
          if (p.id == 'p1') return p.copyWith(hand: [strike1]);
          if (p.id == 'p3') return p.copyWith(hand: [strike2]);
          return p.copyWith(hand: const []);
        }).toList(),
      );

      // Derrota 1º Sábio inimigo -> jogo CONTINUA!
      state = engine
          .playCommand(
            state,
            playerId: 'p1',
            cardId: strike1.id,
            attackerSlot: const CnSlotCoord(1, 0),
            targetSlots: const [CnSlotCoord(1, 0)],
          )
          .state;
      expect(state.phase, isNot(CnPhase.gameOver));
      expect(state.playerById('p2')!.sageDefeated, isTrue);
      expect(state.playerById('p4')!.sageDefeated, isFalse);

      // Resolve Mandatory Shift gerado pela queda do 1º Sábio
      while (state.phase == CnPhase.mandatoryShift) {
        final c = state.pendingChoice!;
        state = engine
            .submitMandatoryShift(state, 'p4', c.allowedSlots.first)
            .state;
      }

      // Derrota 2º Sábio inimigo -> VITÓRIA DO TIME 1!
      state = engine
          .playCommand(
            state,
            playerId: 'p3',
            cardId: strike2.id,
            attackerSlot: const CnSlotCoord(1, 1),
            targetSlots: const [CnSlotCoord(1, 1)],
          )
          .state;
      expect(state.phase, CnPhase.gameOver);
      expect(state.winnerTeamId, 0);
    });
  });

  group('Command of Nature • Simulações Completas com Bots (10 seeds 2P e 4P sem travamento)', () {
    test('5 partidas 2P (seeds diversas) progridem sem deadlocks nem exceções', () {
      for (final seed in [42, 101, 202, 303, 404]) {
        final engine = CnEngine(random: Random(seed));
        var state = engine.createLobby(
          roomCode: 'BOT2',
          roomName: 'Sim 2P',
          hostIp: '127.0.0.1',
          hostPort: CnHostServer.defaultPort,
          connectionType: NetworkConnectionType.wifi,
          isFourPlayer: false,
          hostId: 'b1',
          hostName: 'Bot 1',
          hostFaction: CnFactionExt.playable[seed % 4],
        );
        state = state.copyWith(
          players: [state.players.first.copyWith(isBot: true)],
        );
        state = engine.fillWithBots(state).state;
        state = engine.startGame(state, forceStartTeam: seed % 2).state;

        int steps = 0;
        while (state.phase != CnPhase.gameOver && steps < 900) {
          final next = engine.stepBotIfNeeded(state);
          expect(next, isNotNull,
              reason: 'Bot 2P (seed $seed) travou na fase ${state.phase} no passo $steps');
          state = next!;
          steps++;
        }

        expect(state.turnNumber, greaterThanOrEqualTo(4));
        expect(state.log, isNotEmpty);
      }
    });

    test('5 partidas 4P (2x2 Bots, seeds diversas) progridem suavemente sem travamentos', () {
      for (final seed in [99, 111, 222, 333, 555]) {
        final engine = CnEngine(random: Random(seed));
        var state = engine.createLobby(
          roomCode: 'BOT4',
          roomName: 'Sim 4P',
          hostIp: '127.0.0.1',
          hostPort: CnHostServer.defaultPort,
          connectionType: NetworkConnectionType.wifi,
          isFourPlayer: true,
          hostId: 'b1',
          hostName: 'Bot 1',
          hostFaction: CnFactionExt.playable[seed % 4],
        );
        state = state.copyWith(
          players: [state.players.first.copyWith(isBot: true)],
        );
        state = engine.fillWithBots(state).state;
        state = engine.startGame(state, forceStartTeam: seed % 2).state;

        int steps = 0;
        while (state.phase != CnPhase.gameOver && steps < 900) {
          final next = engine.stepBotIfNeeded(state);
          expect(next, isNotNull,
              reason: 'Bot 4P (seed $seed) travou na fase ${state.phase} no passo $steps');
          state = next!;
          steps++;
        }

        expect(state.turnNumber, greaterThanOrEqualTo(3));
      }
    });
  });

  group('Command of Nature • Isolamento Wi-Fi e Voz sem Retorno', () {
    test('Servidor rejeita conexão de outro jogo, oculta mão inimiga e bloqueia auto-eco WebRTC',
        () async {
      final server = CnHostServer();
      final info = await server.start(
        roomName: 'Arena Wi-Fi Teste',
        hostId: 'host_cn',
        hostName: 'Anfitrião',
        isFourPlayer: false,
        port: 0,
      );

      // 1) Rejeição cruzada (Unstable Unicorns -> Command of Nature)
      final wrongWs = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final wrongReply = wrongWs.first;
      wrongWs.add(jsonEncode({
        'type': 'join',
        'gameId': 'unstable_unicorns',
        'playerId': 'intruder',
        'name': 'Intruso',
      }));
      final errMsg =
          jsonDecode((await wrongReply.timeout(const Duration(seconds: 4))) as String)
              as Map<String, dynamic>;
      expect(errMsg['type'], 'error');
      expect(errMsg['message'] as String, contains('Command of Nature'));
      await wrongWs.close();

      // 2) Dois jogadores legítimos conectam e iniciam a partida
      final ws1 = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final ws2 = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final msgs1 = <Map<String, dynamic>>[];
      final msgs2 = <Map<String, dynamic>>[];
      final sub1 = ws1.listen((d) => msgs1.add(jsonDecode(d as String)));
      final sub2 = ws2.listen((d) => msgs2.add(jsonDecode(d as String)));

      ws1.add(jsonEncode({
        'type': 'join',
        'gameId': 'command_nature',
        'playerId': 'host_cn',
        'name': 'Anfitrião',
      }));
      ws2.add(jsonEncode({
        'type': 'join',
        'gameId': 'command_nature',
        'playerId': 'p2_cn',
        'name': 'Desafiante',
      }));
      await Future<void>.delayed(const Duration(milliseconds: 250));

      // Testa bloqueio de auto-eco WebRTC (host_cn enviando rtc_offer para si mesmo NÃO retorna!)
      ws1.add(jsonEncode({
        'type': 'rtc_offer',
        'to': 'host_cn',
        'sdp': 'fake_self_sdp',
      }));
      // Envio legítimo para p2_cn é entregue!
      ws1.add(jsonEncode({
        'type': 'rtc_offer',
        'to': 'p2_cn',
        'sdp': 'fake_peer_sdp',
      }));
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(msgs1.any((m) => m['type'] == 'rtc_offer'), isFalse);
      expect(
        msgs2.any(
            (m) => m['type'] == 'rtc_offer' && m['from'] == 'host_cn'),
        isTrue,
      );

      // Inicia partida e valida anti-vazamento de mão
      ws1.add(jsonEncode({'type': 'start_game'}));
      await Future<void>.delayed(const Duration(milliseconds: 250));

      final lastStateP2 = msgs2.lastWhere((m) => m['type'] == 'state');
      final parsedP2 = CnState.fromJson(lastStateP2['state'] as Map<String, dynamic>);
      expect(parsedP2.phase, CnPhase.phase1Daybreak);
      expect(parsedP2.playerById('p2_cn')!.hand.length, 5);
      expect(parsedP2.playerById('host_cn')!.hand, isEmpty);
      expect(parsedP2.playerById('host_cn')!.handCount, 5);

      await sub1.cancel();
      await sub2.cancel();
      await ws1.close();
      await ws2.close();
      await server.stop();
    });
  });

  group('Command of Nature • Testes de Interface (Regras, Tabuleiros, 140 Cartas e Mesa)', () {
    testWidgets('Tela de Regras exibe as 3 abas (Regras, Sábios e 140 Cartas) sem overflow',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: CnRulesScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Regras • Command of Nature (PT-BR)'), findsOneWidget);
      expect(find.text('1. Objetivo do Jogo'), findsOneWidget);

      await tester.tap(find.text('Sábios'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Torrent'), findsWidgets);

      await tester.tap(find.text('140 Cartas'));
      await tester.pumpAndSettle();
      expect(find.textContaining('140'), findsWidgets);
    });

    testWidgets('CnGameScreen renderiza arena 2P e 4P em tela mobile sem overflow, com Mercados e Tabuleiro de Sábio',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 1) Arena 2P
      final controller2p = CnSessionController();
      final ok2 = await controller2p.createRoom(
        hostName: 'Tester',
        roomName: 'Mesa 2P',
        isFourPlayer: false,
        hostFaction: CnFaction.droplet,
        forceLocalMode: true,
      );
      expect(ok2, isTrue);
      controller2p.fillWithBots();
      controller2p.startGame();

      await tester.pumpWidget(MaterialApp(
        home: CnGameScreen(controller: controller2p),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.textContaining('SUA FORMAÇÃO'), findsOneWidget);
      expect(find.textContaining('FORMAÇÃO INIMIGA'), findsOneWidget);
      expect(find.textContaining('AÇÕES RESTANTES'), findsOneWidget);
      expect(find.textContaining('⚡ Ações: 4/4'), findsOneWidget);

      // Abre modal de Mercados e valida presença dos dois mercados
      await tester.tap(find.byIcon(Icons.storefront_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('Mercados Elementais'), findsOneWidget);
      expect(find.textContaining('Mercado de Elementais'), findsOneWidget);
      expect(find.textContaining('Mercado de Comandos'), findsOneWidget);
      Navigator.of(tester.element(find.text('Mercados Elementais'))).pop();
      await tester.pumpAndSettle();

      await controller2p.leaveSession(notify: false);
      controller2p.dispose();

      // 2) Arena 4P (2x2 com formação 2-4-6 e mão do colega visível!)
      final controller4p = CnSessionController();
      final ok4 = await controller4p.createRoom(
        hostName: 'Tester 4P',
        roomName: 'Mesa 4P',
        isFourPlayer: true,
        hostFaction: CnFaction.pebble,
        forceLocalMode: true,
      );
      expect(ok4, isTrue);
      controller4p.fillWithBots();
      controller4p.startGame();

      await tester.pumpWidget(MaterialApp(
        home: CnGameScreen(controller: controller4p),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.textContaining('SUA FORMAÇÃO'), findsOneWidget);
      expect(find.textContaining('Mão do Colega'), findsOneWidget);

      await controller4p.leaveSession(notify: false);
      controller4p.dispose();
    });
  });
}
