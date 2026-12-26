import 'dart:io';
import 'dart:math';

import 'package:detetive_forense/games/detetive_forense/data/card_catalog.dart';
import 'package:detetive_forense/games/detetive_forense/engine/game_engine.dart';
import 'package:detetive_forense/games/detetive_forense/models/card_models.dart';
import 'package:detetive_forense/games/detetive_forense/models/game_models.dart';
import 'package:flutter_test/flutter_test.dart';

GameState _setupLobbyWithPlayers(GameEngine engine, int count) {
  var state = engine.createLobby(
    roomCode: 'TEST',
    roomName: 'Mesa de Teste',
    hostIp: '192.168.0.10',
    hostPort: 4545,
    connectionType: NetworkConnectionType.wifi,
    targetPlayerCount: count,
    hostId: 'p1',
    hostName: 'Jogador 1',
  );
  for (int i = 2; i <= count; i++) {
    final res = engine.addPlayer(state, playerId: 'p$i', name: 'Jogador $i');
    expect(res.isOk, isTrue);
    state = res.state;
  }
  return state;
}

GameState _advanceToRound1(GameEngine engine, GameState lobby,
    {String? forceScientistId}) {
  var s = engine.startGame(lobby, forceScientistId: forceScientistId).state;
  for (final p in s.players) {
    s = engine.confirmRoleSeen(s, p.id).state;
  }
  expect(s.phase, GamePhase.nightKillerSelection);
  final murderer = s.playerById(s.murdererId)!;
  s = engine
      .murdererSelectCrime(
        s,
        playerId: murderer.id,
        weaponId: murderer.weaponIds.first,
        clueId: murderer.clueIds.first,
      )
      .state;

  if (s.witnessId != null) {
    expect(s.phase, GamePhase.nightWitnessReveal);
    s = engine.witnessConfirmSeen(s, s.witnessId!).state;
  }
  expect(s.phase, GamePhase.scientistSetupRound1);

  final sceneOpts = {for (final id in s.scientistSetupSceneIds) id: 2};
  s = engine
      .scientistSubmitRound1Setup(
        s,
        playerId: s.scientistId!,
        causeOptionIndex: 1,
        selectedLocationTileId: s.scientistSetupLocationIds.first,
        locationOptionIndex: 3,
        sceneOptionIndices: sceneOpts,
      )
      .state;
  expect(s.phase, GamePhase.discussionRound);
  expect(s.round, 1);
  return s;
}

void main() {
  group('Integridade de Assets (sem alterar imagens originais)', () {
    test('Todas as cartas, versos e itens referenciados existem no disco', () {
      expect(CardCatalog.weapons.length, 90);
      expect(CardCatalog.clues.length, 200);
      expect(CardCatalog.locationTiles.length, 4);
      expect(CardCatalog.sceneTiles.length, 16);
      expect(CardCatalog.eventTiles.length, 5);

      for (final w in CardCatalog.weapons) {
        expect(File(w.assetPath).existsSync(), isTrue, reason: w.assetPath);
      }
      expect(File(WeaponCard.backAssetPath).existsSync(), isTrue);

      for (final c in CardCatalog.clues) {
        expect(File(c.assetPath).existsSync(), isTrue, reason: c.assetPath);
      }
      expect(File(ClueCard.backAssetPath).existsSync(), isTrue);

      for (final r in RoleType.values) {
        expect(File(r.assetPath).existsSync(), isTrue, reason: r.assetPath);
      }
      expect(File(ItemAssets.roleBackPath).existsSync(), isTrue);
      expect(File(ItemAssets.bulletPath).existsSync(), isTrue);
      expect(File(ItemAssets.badgePath).existsSync(), isTrue);

      for (final t in CardCatalog.allScientistTiles) {
        expect(File(t.frontAssetPath).existsSync(), isTrue,
            reason: t.frontAssetPath);
        expect(File(t.backAssetPath).existsSync(), isTrue,
            reason: t.backAssetPath);
        if (!t.isEvent) {
          expect(t.options.length, 6, reason: '6 opções em ${t.id}');
        }
      }

      // Verifica a regra explícita do usuário sobre os versos da pasta pistas do cientista:
      expect(CardCatalog.causeOfDeathTile.backAssetPath,
          'assets/cards/scientist/causa_da_morte_verso.jpeg');
      for (final loc in CardCatalog.locationTiles) {
        expect(loc.backAssetPath,
            'assets/cards/scientist/verso_local_do_crime.jpg');
      }
      for (final sc in [...CardCatalog.sceneTiles, ...CardCatalog.eventTiles]) {
        expect(
            sc.backAssetPath, 'assets/cards/scientist/verso_pista_marrom.jpg');
      }
    });
  });

  group('Regras 1 e 2 - Distribuição de jogadores (4 a 12)', () {
    test('Distribuição exata: 4-5 jogadores sem Cúmplice/Testemunha; 6-12 com Cúmplice e Testemunha', () {
      for (int n = 4; n <= 12; n++) {
        final breakdown = GameEngine.roleBreakdown(n);
        expect(breakdown[RoleType.forensicScientist], 1, reason: 'n=$n');
        expect(breakdown[RoleType.murderer], 1, reason: 'n=$n');
        if (n <= 5) {
          expect(breakdown[RoleType.accomplice], isNull, reason: 'n=$n');
          expect(breakdown[RoleType.witness], isNull, reason: 'n=$n');
          expect(breakdown[RoleType.investigator], n - 2, reason: 'n=$n');
        } else {
          expect(breakdown[RoleType.accomplice], 1, reason: 'n=$n');
          expect(breakdown[RoleType.witness], 1, reason: 'n=$n');
          expect(breakdown[RoleType.investigator], n - 4, reason: 'n=$n');
        }
      }
      expect(() => GameEngine.buildRolesForPlayerCount(3), throwsArgumentError);
      expect(() => GameEngine.buildRolesForPlayerCount(13), throwsArgumentError);
    });
  });

  group('Regras 3 e 4 - Preparação, Sigilo, Balas e Sem Eventos na Rodada 1', () {
    test('Regra 3.1: 4 armas + 4 pistas sem repetição e sem cartas para o Cientista', () {
      final engine = GameEngine(random: Random(42));
      final lobby = _setupLobbyWithPlayers(engine, 12);
      final s = engine.startGame(lobby).state;

      final allWeapons = <String>{};
      final allClues = <String>{};
      for (final p in s.players) {
        if (p.id == s.scientistId) {
          expect(p.weaponIds, isEmpty);
          expect(p.clueIds, isEmpty);
          expect(p.hasBadge, isFalse);
        } else {
          expect(p.weaponIds.length, 4);
          expect(p.clueIds.length, 4);
          expect(p.hasBadge, isTrue);
          allWeapons.addAll(p.weaponIds);
          allClues.addAll(p.clueIds);
        }
      }
      // 11 não-cientistas x 4 cartas = 44 armas e 44 pistas únicas
      expect(allWeapons.length, 44);
      expect(allClues.length, 44);
    });

    test('Regra 3.3 e anti-vazamento: Testemunha vê suspeitos mas não sabe quem é Assassino/Cúmplice', () {
      final engine = GameEngine(random: Random(7));
      final lobby = _setupLobbyWithPlayers(engine, 6);
      final s = _advanceToRound1(engine, lobby);

      final witnessView = s.forPlayer(s.witnessId!);
      expect(witnessView.witnessSuspectIds.toSet(),
          {s.murdererId, s.accompliceId});
      expect(witnessView.murdererId, isNull);
      expect(witnessView.accompliceId, isNull);
      expect(witnessView.chosenWeaponId, isNull);
      expect(witnessView.chosenClueId, isNull);

      final inv = s.players.firstWhere((p) => p.role == RoleType.investigator);
      final invView = s.forPlayer(inv.id);
      expect(invView.murdererId, isNull);
      expect(invView.witnessId, isNull);
      expect(invView.witnessSuspectIds, isEmpty);
      expect(invView.chosenWeaponId, isNull);
      expect(invView.playerById(s.scientistId)?.role,
          RoleType.forensicScientist);
      expect(invView.playerById(s.murdererId)?.role, isNull);
    });

    test('Regra 4.1 - 4.4: 4 cartas na Rodada 1 sem evento; 6 cartas na Rodada 3 (sem eventos)', () {
      final engine = GameEngine(random: Random(10));
      final lobby = _setupLobbyWithPlayers(engine, 4);
      var s = _advanceToRound1(engine, lobby, forceScientistId: 'p1');

      expect(s.boardTiles.length, 4);
      for (final b in s.boardTiles) {
        expect(CardCatalog.scientistTileById(b.tileId).isEvent, isFalse);
      }
      // Ordem de fala (Regra 8.1): 1º à esquerda do Cientista ('p1') é 'p2'
      expect(s.speakingOrderIds, ['p2', 'p3', 'p4']);

      // Força o baralho restante a ter apenas pistas normais (sem eventos) para validar Regra 4.4 (6 cartas finais)
      s = s.copyWith(
        scientistDeckIds: s.scientistDeckIds
            .where((id) => !CardCatalog.scientistTileById(id).isEvent)
            .toList(),
      );

      // Termina fala de todos na Rodada 1 -> vira Rodada 2 (5 cartas)
      for (final pid in s.speakingOrderIds) {
        s = engine.finishSpeakingTurn(s, pid).state;
      }
      expect(s.phase, GamePhase.scientistNextRound);
      s = engine
          .scientistPlaceNextRoundTile(s,
              playerId: s.scientistId!, optionIndex: 0)
          .state;
      expect(s.round, 2);
      expect(s.boardTiles.length, 5);

      // Termina fala de todos na Rodada 2 -> vira Rodada 3 (6 cartas)
      for (final pid in s.speakingOrderIds) {
        s = engine.finishSpeakingTurn(s, pid).state;
      }
      expect(s.phase, GamePhase.scientistNextRound);
      s = engine
          .scientistPlaceNextRoundTile(s,
              playerId: s.scientistId!, optionIndex: 4)
          .state;
      expect(s.round, 3);
      expect(s.boardTiles.length, 6);

      // Regra 5.1: último jogador da 3ª rodada passa a vez -> Assassino vence!
      for (final pid in s.speakingOrderIds) {
        s = engine.finishSpeakingTurn(s, pid).state;
      }
      expect(s.phase, GamePhase.gameOver);
      expect(s.winnerTeam, WinnerTeam.murderers);
    });
  });

  group('Regras 5, 6 e 7 - Distintivo e Caçada à Testemunha', () {
    test('Palpite certo em 4 e 5 jogadores dá vitória imediata aos Investigadores (sem Testemunha)', () {
      for (final count in [4, 5]) {
        final engine = GameEngine(random: Random(15 + count));
        final lobby = _setupLobbyWithPlayers(engine, count);
        final s = _advanceToRound1(engine, lobby);
        expect(s.witnessId, isNull, reason: 'count=$count');
        expect(s.accompliceId, isNull, reason: 'count=$count');

        final inv = s.players.firstWhere((p) => p.role == RoleType.investigator);
        final res = engine.submitBadgeAccusation(
          s,
          accuserId: inv.id,
          targetPlayerId: s.murdererId!,
          weaponId: s.chosenWeaponId!,
          clueId: s.chosenClueId!,
        );
        expect(res.isOk, isTrue);
        expect(res.state.phase, GamePhase.gameOver);
        expect(res.state.winnerTeam, WinnerTeam.investigators);
      }
    });

    test('Palpite certo em 6 jogadores abre Caçada à Testemunha (acerto = Assassino vence, erro = Investigadores vencem)', () {
      final engine = GameEngine(random: Random(22));
      final lobby = _setupLobbyWithPlayers(engine, 6);
      final s = _advanceToRound1(engine, lobby);

      final inv = s.players.firstWhere((p) => p.role == RoleType.investigator);
      final afterCorrect = engine
          .submitBadgeAccusation(
            s,
            accuserId: inv.id,
            targetPlayerId: s.murdererId!,
            weaponId: s.chosenWeaponId!,
            clueId: s.chosenClueId!,
          )
          .state;

      expect(afterCorrect.phase, GamePhase.witnessHunt);

      // Caso A: Assassino acerta a Testemunha -> Assassino vence!
      final killerWins = engine
          .murdererGuessWitness(
            afterCorrect,
            playerId: afterCorrect.murdererId!,
            suspectedWitnessId: afterCorrect.witnessId!,
          )
          .state;
      expect(killerWins.phase, GamePhase.gameOver);
      expect(killerWins.winnerTeam, WinnerTeam.murderers);

      // Caso B: Assassino erra a Testemunha -> Investigadores vencem!
      final wrongTarget = afterCorrect.players.firstWhere((p) =>
          p.role == RoleType.investigator);
      final goodWins = engine
          .murdererGuessWitness(
            afterCorrect,
            playerId: afterCorrect.murdererId!,
            suspectedWitnessId: wrongTarget.id,
          )
          .state;
      expect(goodWins.phase, GamePhase.gameOver);
      expect(goodWins.winnerTeam, WinnerTeam.investigators);
    });
  });

  group('Todos os 5 Eventos Especiais do Baralho do Cientista', () {
    GameState forceNextEvent(GameEngine engine, GameState round1, String eventId) {
      final remainingScenes = round1.scientistDeckIds
          .where((id) => !CardCatalog.scientistTileById(id).isEvent)
          .toList();
      var s = round1.copyWith(scientistDeckIds: [eventId, ...remainingScenes]);
      for (final pid in s.speakingOrderIds) {
        s = engine.finishSpeakingTurn(s, pid).state;
      }
      return s;
    }

    test('Evento 1: Contagem Regressiva substitui 2 peças e encerra após próxima rodada', () {
      final engine = GameEngine(random: Random(30));
      final s1 = _advanceToRound1(engine, _setupLobbyWithPlayers(engine, 5));
      var s = forceNextEvent(engine, s1, 'evento_contagem_regressiva');

      expect(s.phase, GamePhase.eventResolution);
      expect(s.activeEvent?.eventType, EventType.countdown);
      expect(s.activeEvent?.candidateTileIds.length, 2);

      final replaceIds = [s.boardTiles[2].tileId, s.boardTiles[3].tileId];
      final newOpts = {
        for (final id in s.activeEvent!.candidateTileIds) id: 1,
      };
      s = engine
          .resolveCountdownEvent(
            s,
            playerId: s.scientistId!,
            replaceBoardTileIds: replaceIds,
            newTileOptionIndices: newOpts,
          )
          .state;

      expect(s.phase, GamePhase.discussionRound);
      expect(s.countdownEndsAfterRound, isTrue);

      // Após encerrar esta rodada (mesmo sendo rodada 2!), o jogo termina!
      for (final pid in s.speakingOrderIds) {
        s = engine.finishSpeakingTurn(s, pid).state;
      }
      expect(s.phase, GamePhase.gameOver);
      expect(s.winnerTeam, WinnerTeam.murderers);
    });

    test('Evento 2: Evidência Excluída (anti-horário) bloqueia Assassino de virar Evidência-chave', () {
      final engine = GameEngine(random: Random(31));
      final s1 = _advanceToRound1(engine, _setupLobbyWithPlayers(engine, 5),
          forceScientistId: 'p1');
      var s = forceNextEvent(engine, s1, 'evento_evidencia_excluida');

      expect(s.phase, GamePhase.eventResolution);
      // Sentido anti-horário a partir de p1 (índice 0): p5, p4, p3, p2
      expect(s.activeEvent!.pendingPlayerIds, ['p5', 'p4', 'p3', 'p2']);

      while (s.phase == GamePhase.eventResolution) {
        final pid = s.activeEvent!.pendingPlayerIds.first;
        final player = s.playerById(pid)!;
        if (pid == s.murdererId) {
          // Tentar virar a evidência-chave deve ser bloqueado!
          final blocked = engine.resolveExcludedEvidencePick(
            s,
            playerId: pid,
            clueId: s.chosenClueId!,
          );
          expect(blocked.isOk, isFalse);
          final safeClue =
              player.clueIds.firstWhere((c) => c != s.chosenClueId);
          s = engine
              .resolveExcludedEvidencePick(s, playerId: pid, clueId: safeClue)
              .state;
        } else {
          s = engine
              .resolveExcludedEvidencePick(s,
                  playerId: pid, clueId: player.clueIds.first)
              .state;
        }
      }
      expect(s.phase, GamePhase.discussionRound);
      expect(s.round, 2);
      for (final p in s.players.where((p) => p.id != s.scientistId)) {
        expect(p.excludedClueIds.length, 1);
      }
    });

    test('Evento 3: Pista Falsa move a bala para outra opção na mesma peça', () {
      final engine = GameEngine(random: Random(32));
      final s1 = _advanceToRound1(engine, _setupLobbyWithPlayers(engine, 5));
      var s = forceNextEvent(engine, s1, 'evento_pista_falsa');
      expect(s.activeEvent?.eventType, EventType.falseClue);

      final tile = s.boardTiles.first;
      final sameOpt = engine.resolveFalseClueEvent(
        s,
        playerId: s.scientistId!,
        boardTileId: tile.tileId,
        newOptionIndex: tile.selectedOptionIndex!,
      );
      expect(sameOpt.isOk, isFalse);

      final newOpt = (tile.selectedOptionIndex! + 1) % 6;
      s = engine
          .resolveFalseClueEvent(
            s,
            playerId: s.scientistId!,
            boardTileId: tile.tileId,
            newOptionIndex: newOpt,
          )
          .state;
      expect(s.phase, GamePhase.discussionRound);
      expect(s.boardTiles.first.selectedOptionIndex, newOpt);
    });

    test('Evento 4: Pista Valiosa compra 5 peças não-evento e substitui 1 peça', () {
      final engine = GameEngine(random: Random(33));
      final s1 = _advanceToRound1(engine, _setupLobbyWithPlayers(engine, 5));
      var s = forceNextEvent(engine, s1, 'evento_pista_valiosa');
      expect(s.activeEvent?.eventType, EventType.valuableClue);
      expect(s.activeEvent!.candidateTileIds.length, 5);
      for (final cid in s.activeEvent!.candidateTileIds) {
        expect(CardCatalog.scientistTileById(cid).isEvent, isFalse);
      }

      final chosenNew = s.activeEvent!.candidateTileIds[2];
      final oldTileId = s.boardTiles.last.tileId;
      s = engine
          .resolveValuableClueEvent(
            s,
            playerId: s.scientistId!,
            chosenNewTileId: chosenNew,
            replaceBoardTileId: oldTileId,
            newOptionIndex: 5,
          )
          .state;
      expect(s.phase, GamePhase.discussionRound);
      expect(s.boardTiles.last.tileId, chosenNew);
      expect(s.boardTiles.last.selectedOptionIndex, 5);
    });

    test('Evento 5: Testemunho Secreto (6+ jogadores) e descarte automático (4 e 5 jogadores)', () {
      final engine = GameEngine(random: Random(34));
      // 6 jogadores: Testemunha elimina 1 peça e Cientista marca substituta
      final s6 = _advanceToRound1(engine, _setupLobbyWithPlayers(engine, 6));
      var s = forceNextEvent(engine, s6, 'evento_testemunho_secreto');
      expect(s.activeEvent?.eventType, EventType.secretTestimony);
      expect(s.activeEvent?.waitingForWitness, isTrue);

      final targetTileId = s.boardTiles.last.tileId;
      s = engine
          .resolveSecretTestimonyWitnessPick(
            s,
            playerId: s.witnessId!,
            boardTileId: targetTileId,
          )
          .state;
      expect(s.activeEvent?.waitingForWitness, isFalse);
      expect(s.activeEvent?.replacementTileId, isNotNull);

      final repId = s.activeEvent!.replacementTileId!;
      s = engine
          .resolveSecretTestimonyScientistMark(
            s,
            playerId: s.scientistId!,
            optionIndex: 3,
          )
          .state;
      expect(s.phase, GamePhase.discussionRound);
      expect(s.boardTiles.any((b) => b.tileId == repId), isTrue);

      // 4 e 5 jogadores (sem Testemunha): descarta automaticamente e puxa pista normal!
      for (final count in [4, 5]) {
        final sSmall =
            _advanceToRound1(engine, _setupLobbyWithPlayers(engine, count));
        final after = forceNextEvent(engine, sSmall, 'evento_testemunho_secreto');
        expect(after.phase, GamePhase.scientistNextRound, reason: 'count=$count');
        expect(after.pendingScientistTileId, isNotNull, reason: 'count=$count');
      }
    });
  });
}
