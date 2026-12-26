import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:detetive_forense/core/theme/noir_theme.dart';
import 'package:detetive_forense/games/scout/data/scout_catalog.dart';
import 'package:detetive_forense/games/scout/engine/scout_engine.dart';
import 'package:detetive_forense/games/scout/models/scout_models.dart';
import 'package:detetive_forense/games/scout/network/scout_host_server.dart';
import 'package:detetive_forense/games/scout/ui/screens/scout_rules_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ScoutCard _c(int top, int bottom, {bool flipped = false, String? id}) =>
    ScoutCard(
      id: id ?? 'test_${top}_$bottom',
      characterName: 'Test',
      topValue: top,
      bottomValue: bottom,
      assetPath: 'assets/games/scout/anthony_2_1.png',
      isFlipped: flipped,
    );

void main() {
  group('Scout • Integridade dos 45 Assets, Baralho e Tradução PT-BR', () {
    test('Todas as 45 cartas, 7 fichas, capa Hub e 8 páginas de regras existem', () {
      expect(ScoutCatalog.all45Cards.length, 45);
      final pairSet = <String>{};
      for (final card in ScoutCatalog.all45Cards) {
        expect(File(card.assetPath).existsSync(), isTrue, reason: card.assetPath);
        final lo = min(card.topValue, card.bottomValue);
        final hi = max(card.topValue, card.bottomValue);
        expect(lo < hi, isTrue);
        expect(lo >= 1 && hi <= 10, isTrue);
        pairSet.add('$lo-$hi');
      }
      expect(pairSet.length, 45);

      expect(File(ScoutCatalog.hubIconPath).existsSync(), isTrue);
      expect(File(ScoutCatalog.scoutChipPath).existsSync(), isTrue);
      expect(File(ScoutCatalog.startingPlayerMarkerPath).existsSync(), isTrue);
      expect(File(ScoutCatalog.scoreChip1Path).existsSync(), isTrue);
      expect(File(ScoutCatalog.scoreChip2Path).existsSync(), isTrue);
      expect(File(ScoutCatalog.scoreChip5Path).existsSync(), isTrue);
      expect(File(ScoutCatalog.scoreChip10Path).existsSync(), isTrue);
      expect(File(ScoutCatalog.scoreChip20Path).existsSync(), isTrue);

      expect(ScoutCatalog.rulePages.length, 8);
      for (final p in ScoutCatalog.rulePages) {
        expect(File(p.originalAssetPath).existsSync(), isTrue,
            reason: p.originalAssetPath);
        expect(p.translatedTextPtBr.trim().length, greaterThan(40));
      }
    });

    test('Filtragem oficial do baralho para 2, 3, 4 e 5 jogadores', () {
      final d3 = ScoutCatalog.buildDeckForPlayers(3);
      expect(d3.length, 36);
      expect(d3.any((c) => c.hasValue(10)), isFalse);

      final d4 = ScoutCatalog.buildDeckForPlayers(4);
      expect(d4.length, 44);
      expect(d4.any((c) => c.isPair(9, 10)), isFalse);

      final d2 = ScoutCatalog.buildDeckForPlayers(2);
      expect(d2.length, 44);
      expect(d2.any((c) => c.isPair(9, 10)), isFalse);

      final d5 = ScoutCatalog.buildDeckForPlayers(5);
      expect(d5.length, 45);
    });
  });

  group('Scout • Motor de Regras (Mão Fixa, Hierarquia, Scout & Show, Pontuação)', () {
    test('Validação estrita de adjacência, Iguais, Sequência crescente/decrescente e hierarquia', () {
      final hand = [_c(4, 1), _c(3, 2), _c(5, 1), _c(6, 2), _c(6, 8), _c(2, 9)];

      // Não adjacentes (0 e 2) -> proibido!
      final nonAdj = ScoutEngine.evaluateHandSelection(hand, [0, 2], const []);
      expect(nonAdj.isValid, isFalse);

      // Descendente adjacente (4-3) -> válido!
      final runDesc = ScoutEngine.evaluateHandSelection(hand, [0, 1], const []);
      expect(runDesc.isValid, isTrue);
      expect(runDesc.type, ScoutSetType.run);

      // Ascendente adjacente (5-6) -> válido!
      final runAsc = ScoutEngine.evaluateHandSelection(hand, [2, 3], const []);
      expect(runAsc.isValid, isTrue);
      expect(runAsc.type, ScoutSetType.run);

      // Iguais adjacentes (6-6) -> válido!
      final samePair = ScoutEngine.evaluateHandSelection(hand, [3, 4], const []);
      expect(samePair.isValid, isTrue);
      expect(samePair.type, ScoutSetType.same);

      // Hierarquia: mais cartas vence menos (2-3-4 vence 8-8)
      final run3 = ScoutEngine.evaluateCards([_c(2, 1), _c(3, 1), _c(4, 1)]);
      expect(ScoutEngine.isStrongerThan(run3, [_c(8, 1), _c(8, 2)]), isTrue);

      // Hierarquia: Iguais vencem Sequência do mesmo tamanho (2-2 vence 4-5; 4-5 NÃO vence 2-2)
      final same22 = ScoutEngine.evaluateCards([_c(2, 1), _c(2, 3)]);
      final run45 = ScoutEngine.evaluateCards([_c(4, 1), _c(5, 1)]);
      expect(ScoutEngine.isStrongerThan(same22, [_c(4, 1), _c(5, 1)]), isTrue);
      expect(ScoutEngine.isStrongerThan(run45, [_c(2, 1), _c(2, 3)]), isFalse);

      // Hierarquia: mesmo tipo e tamanho -> maior valor vence; empate NÃO vence
      final run56 = ScoutEngine.evaluateCards([_c(5, 1), _c(6, 1)]);
      expect(ScoutEngine.isStrongerThan(run56, [_c(4, 1), _c(5, 1)]), isTrue);
      expect(ScoutEngine.isStrongerThan(run45, [_c(4, 2), _c(5, 3)]), isFalse);
    });

    test('Giro inicial 180° inverte ordem da mão e valores ativos', () {
      final engine = ScoutEngine(random: Random(7));
      var s = engine.createLobby(
        roomCode: 'ABCD',
        roomName: 'Mesa',
        hostIp: '127.0.0.1',
        hostPort: 4551,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 3,
        hostId: 'p1',
        hostName: 'Ana',
      );
      s = engine.addPlayer(s, playerId: 'p2', name: 'Bia').state;
      s = engine.addPlayer(s, playerId: 'p3', name: 'Caio').state;
      s = engine.startGame(s).state;

      expect(s.phase, ScoutPhase.chooseInitialOrientation);
      final before = s.playerById('p1')!.hand;
      expect(before.length, 12);

      s = engine.toggleInitialHandOrientation(s, 'p1').state;
      final after = s.playerById('p1')!.hand;
      expect(after.first.id, before.last.id);
      expect(after.first.activeValue, before.last.inactiveValue);
      expect(after.last.id, before.first.id);
      expect(after.last.activeValue, before.first.inactiveValue);

      s = engine.confirmInitialOrientation(s, 'p1').state;
      s = engine.confirmInitialOrientation(s, 'p2').state;
      expect(s.phase, ScoutPhase.chooseInitialOrientation);
      s = engine.confirmInitialOrientation(s, 'p3').state;
      expect(s.phase, ScoutPhase.playerTurn);
    });

    test('Scout dá +1 ficha ao dono, Scout & Show mantém turno e Condição (ii) protege mão do dono', () {
      final engine = ScoutEngine(random: Random(11));
      var s = ScoutState(
        roomCode: 'TEST',
        roomName: 'Teste',
        hostIp: '127.0.0.1',
        hostPort: 4551,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 3,
        phase: ScoutPhase.playerTurn,
        round: 1,
        maxRounds: 3,
        startingPlayerIndex: 0,
        currentPlayerIndex: 0,
        activeSet: const [],
        reserveDeck: const [],
        lastRoundBreakdowns: const [],
        players: [
          ScoutPlayer(
            id: 'p1',
            name: 'P1',
            isHost: true,
            hand: [_c(9, 1, id: 'a1'), _c(9, 2, id: 'a2'), _c(3, 4, id: 'a3'), _c(4, 5, id: 'a4')],
            orientationConfirmed: true,
          ),
          ScoutPlayer(
            id: 'p2',
            name: 'P2',
            hand: [_c(1, 5, id: 'b1'), _c(2, 6, id: 'b2')],
            orientationConfirmed: true,
          ),
          ScoutPlayer(
            id: 'p3',
            name: 'P3',
            hand: [_c(1, 7, id: 'c1'), _c(3, 8, id: 'c2')],
            orientationConfirmed: true,
          ),
        ],
        logs: const [],
        winnerIds: const [],
      );

      // P1 faz Show de 9-9 (2 Iguais)
      final showRes = engine.performShow(s, 'p1', [0, 1]);
      expect(showRes.isOk, isTrue);
      s = showRes.state;
      expect(s.activeSet.length, 2);
      expect(s.activeSetOwnerId, 'p1');
      expect(s.currentPlayer!.id, 'p2');

      // P2 faz Scout da ponta esquerda (9/1) girada (vira 1) inserida no índice 0
      final scoutP2 = engine.performScout(
        s,
        'p2',
        side: ScoutEndSide.left,
        flip: true,
        insertIndex: 0,
      );
      expect(scoutP2.isOk, isTrue);
      s = scoutP2.state;
      expect(s.playerById('p1')!.scoutTokens, 1);
      expect(s.playerById('p2')!.hand.first.activeValue, 1);
      expect(s.activeSet.length, 1);
      expect(s.currentPlayer!.id, 'p3');

      // P3 faz Scout da última carta restante (9/2) -> mesa esvazia? Aguarde: se P3 pegar a última, mesa fica 0!
      // Em vez disso, vamos testar Condição (ii) quando a mesa ainda tem >=1 carta:
      // Adicionamos 1 carta extra à mesa para simular que sobra 1 carta após P3 fazer Scout.
      s = s.copyWith(activeSet: [_c(9, 2, id: 'a2'), _c(9, 3, id: 'a9')]);
      final scoutP3 = engine.performScout(
        s,
        'p3',
        side: ScoutEndSide.right,
        flip: false,
        insertIndex: 1,
      );
      expect(scoutP3.isOk, isTrue);
      s = scoutP3.state;

      // Vez voltou para P1 (dono do Conjunto Ativo) -> Condição (ii) encerra a rodada protegendo P1!
      expect(s.phase, ScoutPhase.roundEnd);
      expect(s.protectedPlayerId, 'p1');
      // P1 teve 0 capturadas + 2 fichas Scout - 0 penalidade (tinha 2 cartas na mão, mas está protegido!) = +2
      expect(s.playerById('p1')!.totalScore, 2);
      // P2 teve 0 + 0 - 3 cartas na mão = -3
      expect(s.playerById('p2')!.totalScore, -3);
      // P3 teve 0 + 0 - 3 cartas na mão = -3
      expect(s.playerById('p3')!.totalScore, -3);
    });

    test('Regras oficiais de 2 jogadores (22 cartas reservadas, 3 fichas Scout, mantém turno após Scout)', () {
      final engine = ScoutEngine(random: Random(42));
      var s = engine.createLobby(
        roomCode: 'DUEL',
        roomName: 'Duelo',
        hostIp: '127.0.0.1',
        hostPort: 4551,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 2,
        hostId: 'p1',
        hostName: 'P1',
      );
      s = engine.addPlayer(s, playerId: 'p2', name: 'P2').state;
      s = engine.startGame(s).state;

      expect(s.isTwoPlayerMode, isTrue);
      expect(s.maxRounds, 2);
      expect(s.reserveDeck.length, 22);
      expect(s.playerById('p1')!.hand.length, 11);
      expect(s.playerById('p2')!.hand.length, 11);
      expect(s.playerById('p1')!.scoutTokens, 3);
      expect(s.playerById('p1')!.hasScoutAndShowToken, isFalse);

      s = engine.confirmInitialOrientation(s, 'p1').state;
      s = engine.confirmInitialOrientation(s, 'p2').state;

      final firstId = s.currentPlayer!.id;
      final secondId = firstId == 'p1' ? 'p2' : 'p1';

      // 1º jogador faz Show de 1 carta
      s = engine.performShow(s, firstId, [0]).state;
      expect(s.currentPlayer!.id, secondId);

      // 2º jogador faz Scout -> gasta 1 ficha (3->2) e CONTINUA jogando no mesmo turno!
      final scout2p = engine.performScout(
        s,
        secondId,
        side: ScoutEndSide.left,
        flip: false,
        insertIndex: 0,
      );
      expect(scout2p.isOk, isTrue);
      s = scout2p.state;
      expect(s.playerById(secondId)!.scoutTokens, 2);
      expect(s.playerById(firstId)!.scoutTokens, 3);
      expect(s.currentPlayer!.id, secondId);
    });

    test('Simulação completa com 4 Bots (4 rodadas) e 2 Bots (2 rodadas) até GAME_OVER', () {
      for (final count in [2, 4]) {
        final engine = ScoutEngine(random: Random(100 + count));
        var s = engine.createLobby(
          roomCode: 'SIM$count',
          roomName: 'Sim $count',
          hostIp: '127.0.0.1',
          hostPort: 4551,
          connectionType: NetworkConnectionType.wifi,
          targetPlayerCount: count,
          hostId: 'b1',
          hostName: 'Bot 1',
        );
        // Torna o host bot também na simulação
        s = s.copyWith(
          players: [s.players.first.copyWith(isBot: true)],
        );
        for (int i = 2; i <= count; i++) {
          s = engine.addPlayer(s, playerId: 'b$i', name: 'Bot $i', isBot: true).state;
        }
        s = engine.startGame(s).state;

        int steps = 0;
        while (s.phase != ScoutPhase.gameOver && steps < 1200) {
          if (s.phase == ScoutPhase.roundEnd) {
            s = engine.startNextRound(s).state;
          } else {
            final next = engine.stepBotIfNeeded(s);
            expect(next, isNotNull, reason: 'Bot travou no passo $steps (count=$count, phase=${s.phase})');
            s = next!;
          }
          steps++;
        }
        expect(s.phase, ScoutPhase.gameOver);
        expect(s.round, count);
        expect(s.winnerIds, isNotEmpty);
      }
    });
  });

  group('Scout • Servidor Wi-Fi (Isolamento, Sigilo de Mão) & Tela de Regras PT-BR', () {
    test('Servidor Wi-Fi rejeita cliente de outro jogo e oculta mãos dos adversários', () async {
      final server = ScoutHostServer();
      final info = await server.start(
        roomName: 'Circo Wi-Fi',
        hostId: 'h1',
        hostName: 'Host',
        targetPlayerCount: 3,
        port: 0,
      );

      // 1) Cliente de outro jogo é rejeitado
      final badWs = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final badReplyFuture = badWs.first;
      badWs.add(jsonEncode({
        'type': 'join',
        'gameId': 'uno',
        'playerId': 'bad',
        'name': 'Intruso',
      }));
      final badReply =
          jsonDecode((await badReplyFuture.timeout(const Duration(seconds: 4))) as String)
              as Map<String, dynamic>;
      expect(badReply['type'], 'error');
      expect((badReply['message'] as String), contains('Scout'));
      await badWs.close();

      // 2) Dois jogadores legítimos conectam e iniciam a partida
      final ws1 = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final ws2 = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final ws3 = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');

      final msgs2 = <Map<String, dynamic>>[];
      ws2.listen((raw) => msgs2.add(jsonDecode(raw as String) as Map<String, dynamic>));

      ws1.add(jsonEncode({'type': 'join', 'gameId': 'scout', 'playerId': 'h1', 'name': 'Host'}));
      ws2.add(jsonEncode({'type': 'join', 'gameId': 'scout', 'playerId': 'p2', 'name': 'P2'}));
      ws3.add(jsonEncode({'type': 'join', 'gameId': 'scout', 'playerId': 'p3', 'name': 'P3'}));

      await Future<void>.delayed(const Duration(milliseconds: 250));
      ws1.add(jsonEncode({'type': 'start_game'}));
      await Future<void>.delayed(const Duration(milliseconds: 250));

      final lastStateMsg = msgs2.lastWhere((m) => m['type'] == 'state');
      expect(lastStateMsg['gameId'], 'scout');
      final viewerState =
          ScoutState.fromJson(lastStateMsg['state'] as Map<String, dynamic>);
      expect(viewerState.playerById('p2')!.hand.length, 12);
      expect(viewerState.playerById('h1')!.hand, isEmpty);
      expect(viewerState.playerById('h1')!.handCount, 12);

      await ws1.close();
      await ws2.close();
      await ws3.close();
      await server.stop();
    });

    testWidgets('Tela de Regras do SCOUT exibe todas as 8 páginas traduzidas em PT-BR',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: NoirTheme.buildTheme(),
          home: const ScoutRulesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Regras do SCOUT (PT-BR)'), findsOneWidget);
      expect(find.textContaining('REGRA DE OURO'), findsWidgets);
      await tester.scrollUntilVisible(find.text('PÁG. 1/8'), 250);
      expect(find.text('PÁG. 1/8'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('PÁG. 8/8'), 350);
      expect(find.text('PÁG. 8/8'), findsOneWidget);
    });
  });
}
