import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:detetive_forense/games/rats_relics/data/rats_relics_catalog.dart';
import 'package:detetive_forense/games/rats_relics/engine/rats_relics_engine.dart';
import 'package:detetive_forense/games/rats_relics/models/rats_relics_models.dart';
import 'package:detetive_forense/games/rats_relics/network/rats_relics_host_server.dart';
import 'package:detetive_forense/games/rats_relics/ui/screens/rats_relics_rules_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

RatCard _mkRat(String id, RatKind kind) {
  final base =
      RatsRelicsCatalog.buildOfficial30Rats().firstWhere((r) => r.kind == kind);
  return RatCard(
    id: id,
    kind: base.kind,
    namePtBr: base.namePtBr,
    assetPath: base.assetPath,
    playConditionPtBr: base.playConditionPtBr,
    triggerPtBr: base.triggerPtBr,
  );
}

RelicCard _mkRelic(String id, RelicKind kind) {
  final all = [
    ...RatsRelicsCatalog.buildOfficial30Relics(threePlayerMode: false),
    ...RatsRelicsCatalog.buildOfficial30Relics(threePlayerMode: true),
  ];
  final base = all.firstWhere((c) => c.kind == kind);
  return RelicCard(
    id: id,
    kind: base.kind,
    type: base.type,
    namePtBr: base.namePtBr,
    assetPath: base.assetPath,
    effectPtBr: base.effectPtBr,
  );
}

RatsRelicsState _baseState({
  required List<RatsRelicsPlayer> players,
  int activeIdx = 0,
  List<RatCard>? ratDeck,
  List<RelicCard>? relicDeck,
  List<RatCard>? ratDiscard,
  List<RelicCard>? relicDiscard,
}) {
  final rDeck = ratDeck ??
      [
        _mkRat('rd1', RatKind.hermit),
        _mkRat('rd2', RatKind.huntress),
        _mkRat('rd3', RatKind.rogue),
      ];
  final cDeck = relicDeck ??
      [
        _mkRelic('cd1', RelicKind.coin),
        _mkRelic('cd2', RelicKind.scroll),
        _mkRelic('cd3', RelicKind.bow),
      ];
  return RatsRelicsState(
    roomCode: 'TEST',
    roomName: 'Teste R&R',
    hostIp: '127.0.0.1',
    hostPort: 4553,
    connectionType: NetworkConnectionType.wifi,
    targetPlayerCount: players.length,
    phase: RatsRelicsPhase.playerTurn,
    players: players,
    activePlayerIndex: activeIdx,
    turnNumber: 1,
    ratDeck: rDeck,
    relicDeck: cDeck,
    ratDeckCount: rDeck.length,
    relicDeckCount: cDeck.length,
    ratDiscard: ratDiscard ?? const [],
    relicDiscard: relicDiscard ?? const [],
    effectQueue: const [],
    logs: const [],
    nextSeq: 100,
  );
}

void main() {
  group('Rats & Relics — Assets e Baralhos Oficiais', () {
    test(
        'Todos os 65 assets de cartas, versos, ícone e páginas de regras existem',
        () {
      final rats = RatsRelicsCatalog.buildOfficial30Rats();
      final relics2p =
          RatsRelicsCatalog.buildOfficial30Relics(threePlayerMode: false);
      final relics3p =
          RatsRelicsCatalog.buildOfficial30Relics(threePlayerMode: true);

      expect(rats.length, 30);
      expect(relics2p.length, 30);
      expect(relics3p.length, 30);

      // 2P tem 3 Coroas + 2 Machados, 0 Cetros, 0 Adagas
      expect(relics2p.where((c) => c.kind == RelicKind.crown).length, 3);
      expect(relics2p.where((c) => c.kind == RelicKind.axe).length, 2);
      expect(relics2p.where((c) => c.kind == RelicKind.scepter).length, 0);
      expect(relics2p.where((c) => c.kind == RelicKind.dagger).length, 0);

      // 3P substitui Coroas por Cetros e Machados por Adagas
      expect(relics3p.where((c) => c.kind == RelicKind.crown).length, 0);
      expect(relics3p.where((c) => c.kind == RelicKind.axe).length, 0);
      expect(relics3p.where((c) => c.kind == RelicKind.scepter).length, 3);
      expect(relics3p.where((c) => c.kind == RelicKind.dagger).length, 2);

      for (final r in rats) {
        expect(File(r.assetPath).existsSync(), isTrue, reason: r.assetPath);
      }
      for (final c in [...relics2p, ...relics3p]) {
        expect(File(c.assetPath).existsSync(), isTrue, reason: c.assetPath);
      }
      expect(File(RatsRelicsCatalog.hubIconPath).existsSync(), isTrue);
      expect(File(RatsRelicsCatalog.ratBackPath).existsSync(), isTrue);
      expect(File(RatsRelicsCatalog.relicBackPath).existsSync(), isTrue);
      expect(File(RatsRelicsCatalog.ruleSheet1Path).existsSync(), isTrue);
      expect(File(RatsRelicsCatalog.ruleSheet2Path).existsSync(), isTrue);
    });

    test(
        'Setup distribui 3 Ratos + 3 Relíquias para cada jogador e oculta mãos de oponentes',
        () {
      final engine = RatsRelicsEngine(random: Random(7));
      var s = engine.createLobby(
        roomCode: 'RR01',
        roomName: 'Mesa',
        hostIp: '127.0.0.1',
        hostPort: 4553,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 3,
        hostId: 'p1',
        hostName: 'Clã A',
      );
      s = engine.addPlayer(s, playerId: 'p2', name: 'Clã B').state;
      s = engine.addPlayer(s, playerId: 'p3', name: 'Clã C').state;
      s = engine.startGame(s).state;

      expect(s.phase, RatsRelicsPhase.playerTurn);
      for (final p in s.players) {
        expect(p.handRats.length, 3);
        expect(p.handRelics.length, 3);
      }
      expect(s.ratDeck.length, 21);
      expect(s.relicDeck.length, 21);

      // Visão do p1 oculta cartas da mão de p2 e p3
      final viewP1 = s.forViewer('p1');
      expect(viewP1.playerById('p1')!.handRats.length, 3);
      expect(viewP1.playerById('p2')!.handRats, isEmpty);
      expect(viewP1.playerById('p2')!.handPairCount, 3);
    });
  });

  group('Rats & Relics — Regras de Condição, Gatilhos e Vitória', () {
    test(
        'Condições de jogo impedem autossatisfação (Mercador, Sacerdote, Bobo, Bruxa, Rei)',
        () {
      final p1 = RatsRelicsPlayer(
        id: 'p1',
        name: 'A',
        isHost: true,
        handRats: [
          _mkRat('r_m', RatKind.merchant),
          _mkRat('r_p', RatKind.priest),
          _mkRat('r_j', RatKind.jester),
          _mkRat('r_w', RatKind.witch),
          _mkRat('r_k', RatKind.king),
        ],
        handRelics: [
          _mkRelic('c1', RelicKind.coin),
          _mkRelic('c2', RelicKind.scroll),
          _mkRelic('c3', RelicKind.bow),
          _mkRelic('c4', RelicKind.coin),
          _mkRelic('c5', RelicKind.scroll),
        ],
      );
      expect(RatsRelicsEngine.playConditionError(p1, p1.handRats[0]),
          isNotNull); // Mercador precisa aliado
      expect(RatsRelicsEngine.playConditionError(p1, p1.handRats[1]),
          isNotNull); // Sacerdote precisa 1 aliado
      expect(RatsRelicsEngine.playConditionError(p1, p1.handRats[2]),
          isNotNull); // Bobo precisa 2 aliados
      expect(RatsRelicsEngine.playConditionError(p1, p1.handRats[3]),
          isNotNull); // Bruxa precisa T e A em jogo
      expect(RatsRelicsEngine.playConditionError(p1, p1.handRats[4]),
          isNull); // Rei: 10 cartas (5+5)!
    });

    test('Caçadora + Coroa com 7 ratos vence imediatamente', () {
      final engine = RatsRelicsEngine(random: Random(2));
      final sixPairs = List.generate(
        6,
        (i) => BoardPair(
          id: 'bp_$i',
          rat: _mkRat('br_$i', RatKind.hermit),
          relic: _mkRelic('bc_$i', RelicKind.coin),
          ownerId: 'p1',
        ),
      );
      final p1 = RatsRelicsPlayer(
        id: 'p1',
        name: 'A',
        isHost: true,
        boardPairs: sixPairs,
        handRats: [_mkRat('hr', RatKind.huntress)],
        handRelics: [_mkRelic('hc', RelicKind.crown)],
      );
      const p2 = RatsRelicsPlayer(id: 'p2', name: 'B');
      final s0 = _baseState(players: [p1, p2]);

      final res = engine.playPairAction(s0, 'p1', ratId: 'hr', relicId: 'hc');
      expect(res.isOk, isTrue);
      expect(res.state.phase, RatsRelicsPhase.gameOver);
      expect(res.state.winnerId, 'p1');
    });

    test(
        'Modo 3 jogadores: Cetro vence com 6 ratos; Espelho elimina perdedor sem disparar Armadilheiro',
        () {
      final engine = RatsRelicsEngine(random: Random(3));
      // 1) Cetro com 6 ratos em 3P
      final fivePairs = List.generate(
        5,
        (i) => BoardPair(
          id: 'bp_$i',
          rat: _mkRat('br_$i', RatKind.hermit),
          relic: _mkRelic('bc_$i', RelicKind.coin),
          ownerId: 'p1',
        ),
      );
      final sScepter = _baseState(players: [
        RatsRelicsPlayer(
          id: 'p1',
          name: 'A',
          isHost: true,
          boardPairs: fivePairs,
          handRats: [_mkRat('hr', RatKind.huntress)],
          handRelics: [_mkRelic('hs', RelicKind.scepter)],
        ),
        const RatsRelicsPlayer(id: 'p2', name: 'B'),
        const RatsRelicsPlayer(id: 'p3', name: 'C'),
      ]);
      final winScepter =
          engine.playPairAction(sScepter, 'p1', ratId: 'hr', relicId: 'hs');
      expect(winScepter.state.phase, RatsRelicsPhase.gameOver);
      expect(winScepter.state.winnerId, 'p1');

      // 2) Espelho em 3P elimina p1, descarta tudo e NÃO dispara Armadilheiro de p2!
      final sMirror = _baseState(players: [
        RatsRelicsPlayer(
          id: 'p1',
          name: 'A',
          isHost: true,
          boardPairs: [
            BoardPair(
              id: 'a1',
              rat: _mkRat('ar1', RatKind.rogue),
              relic: _mkRelic('ac1', RelicKind.coin),
              ownerId: 'p1',
            ),
          ],
          handRats: [_mkRat('hr', RatKind.huntress)],
          handRelics: [_mkRelic('hm', RelicKind.mirror)],
        ),
        RatsRelicsPlayer(
          id: 'p2',
          name: 'B',
          boardPairs: [
            BoardPair(
              id: 't2',
              rat: _mkRat('tr2', RatKind.trapper),
              relic: _mkRelic('tc2', RelicKind.scroll),
              ownerId: 'p2',
            ),
          ],
        ),
        const RatsRelicsPlayer(id: 'p3', name: 'C'),
      ]);

      final resMirror =
          engine.playPairAction(sMirror, 'p1', ratId: 'hr', relicId: 'hm');
      expect(resMirror.state.phase, RatsRelicsPhase.playerTurn);
      expect(resMirror.state.playerById('p1')!.eliminated, isTrue);
      expect(resMirror.state.playerById('p1')!.boardPairs, isEmpty);
      expect(resMirror.state.playerById('p2')!.handRats, isEmpty);
    });

    test(
        'Rei dispara 2x; Eremita descartado pelo Armadilheiro dispara',
        () {
      final engine = RatsRelicsEngine(random: Random(4));
      final p1 = RatsRelicsPlayer(
        id: 'p1',
        name: 'A',
        isHost: true,
        handRats: [
          _mkRat('rk', RatKind.king),
          _mkRat('r2', RatKind.hermit),
          _mkRat('r3', RatKind.hermit),
          _mkRat('r4', RatKind.hermit),
          _mkRat('r5', RatKind.hermit),
        ],
        handRelics: [
          _mkRelic('cs', RelicKind.scroll),
          _mkRelic('c2', RelicKind.coin),
          _mkRelic('c3', RelicKind.coin),
          _mkRelic('c4', RelicKind.coin),
          _mkRelic('c5', RelicKind.coin),
        ],
      );
      final sKing = _baseState(
        players: [p1, const RatsRelicsPlayer(id: 'p2', name: 'B')],
      );
      final resKing =
          engine.playPairAction(sKing, 'p1', ratId: 'rk', relicId: 'cs');
      expect(resKing.isOk, isTrue);
      expect(resKing.state.playerById('p1')!.handRats.length, 5);

      // Armadilheiro descartando Eremita + Pergaminho dispara o Eremita descartado!
      final pTrapper = RatsRelicsPlayer(
        id: 'p1',
        name: 'A',
        isHost: true,
        handRats: [
          _mkRat('rt', RatKind.trapper),
          _mkRat('rh', RatKind.hermit),
        ],
        handRelics: [
          _mkRelic('c1', RelicKind.coin),
          _mkRelic('c2', RelicKind.scroll),
        ],
      );
      final sTrap = _baseState(
        players: [pTrapper, const RatsRelicsPlayer(id: 'p2', name: 'B')],
      );
      final resTrap = engine.playPairAction(
        sTrap,
        'p1',
        ratId: 'rt',
        relicId: 'c1',
        discardRatId: 'rh',
        discardRelicId: 'c2',
      );
      expect(resTrap.isOk, isTrue);
      expect(resTrap.state.playerById('p1')!.handRats.length, 1);
    });

    test('Alaúde troca aliado por inimigo SEM disparar entrada em jogo', () {
      final engine = RatsRelicsEngine(random: Random(5));
      final sLute = _baseState(players: [
        RatsRelicsPlayer(
          id: 'p1',
          name: 'A',
          isHost: true,
          boardPairs: [
            BoardPair(
              id: 'ally_1',
              rat: _mkRat('ar', RatKind.hermit),
              relic: _mkRelic('ac', RelicKind.coin),
              ownerId: 'p1',
            ),
          ],
          handRats: [_mkRat('h_lute', RatKind.huntress)],
          handRelics: [_mkRelic('c_lute', RelicKind.lute)],
        ),
        RatsRelicsPlayer(
          id: 'p2',
          name: 'B',
          boardPairs: [
            BoardPair(
              id: 'enemy_1',
              rat: _mkRat('er', RatKind.huntress),
              relic: _mkRelic('ec', RelicKind.scroll),
              ownerId: 'p2',
            ),
          ],
        ),
      ]);
      final r1 = engine.playPairAction(sLute, 'p1',
          ratId: 'h_lute', relicId: 'c_lute');
      expect(r1.state.phase, RatsRelicsPhase.waitingChoice);
      expect(r1.state.pendingChoice!.kind, RatsRelicsChoiceKind.luteSwap);

      final r2 = engine.resolveChoice(
        r1.state,
        'p1',
        selectedPairIds: ['ally_1', 'enemy_1'],
      );
      expect(r2.isOk, isTrue);
      expect(
          r2.state.playerById('p1')!.boardPairs.any((bp) => bp.id == 'enemy_1'),
          isTrue);
      expect(r2.state.playerById('p1')!.handRats, isEmpty);
    });

    test(
        'Simulação completa com Bots em 2P e 3P progride sem erros ou travamentos',
        () {
      for (final count in [2, 3]) {
        final engine = RatsRelicsEngine(random: Random(40 + count));
        var s = engine.createLobby(
          roomCode: 'B$count',
          roomName: 'Bots $count',
          hostIp: '127.0.0.1',
          hostPort: 4553,
          connectionType: NetworkConnectionType.wifi,
          targetPlayerCount: count,
          hostId: 'b1',
          hostName: 'Bot 1',
        );
        s = s.copyWith(
          players: [s.players.first.copyWith(isBot: true)],
        );
        for (int i = 2; i <= count; i++) {
          s = engine
              .addPlayer(s, playerId: 'b$i', name: 'Bot $i', isBot: true)
              .state;
        }
        s = engine.startGame(s).state;

        int steps = 0;
        while (s.phase != RatsRelicsPhase.gameOver && steps < 180) {
          final next = engine.stepBotIfNeeded(s);
          expect(next, isNotNull,
              reason: 'Bot travou no passo $steps ($count P)');
          s = next!;
          steps++;
        }
        expect(steps, greaterThan(2));
      }
    });

    test(
        'Servidor Wi-Fi Rats & Relics rejeita cliente de outro jogo e aceita rats_relics',
        () async {
      final server = RatsRelicsHostServer();
      final info = await server.start(
        roomName: 'Ruínas Isoladas',
        hostId: 'host_rr',
        hostName: 'Líder',
        targetPlayerCount: 2,
        port: 0,
      );

      final wrongWs = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final wrongReplyF = wrongWs.first;
      wrongWs.add(jsonEncode({
        'type': 'join',
        'gameId': 'uno',
        'playerId': 'intruder',
        'name': 'Intruso',
      }));
      final wrongReply = jsonDecode(
              (await wrongReplyF.timeout(const Duration(seconds: 4))) as String)
          as Map<String, dynamic>;
      expect(wrongReply['type'], 'error');
      await wrongWs.close();

      final rightWs = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final rightReplyF = rightWs.first;
      rightWs.add(jsonEncode({
        'type': 'join',
        'gameId': 'rats_relics',
        'playerId': 'guest_rr',
        'name': 'Clã Convidado',
      }));
      final rightReply = jsonDecode(
              (await rightReplyF.timeout(const Duration(seconds: 4))) as String)
          as Map<String, dynamic>;
      expect(rightReply['type'], 'state');
      expect(rightReply['gameId'], 'rats_relics');

      await rightWs.close();
      await server.stop();
    });
  });

  testWidgets('Tela de Regras PT-BR do Rats & Relics renderiza sem erros',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RatsRelicsRulesScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Regras • Rats & Relics (PT-BR)'), findsOneWidget);
    expect(find.text('Manual PT-BR'), findsOneWidget);
    expect(find.text('Cartas (9+16)'), findsOneWidget);
  });
}
