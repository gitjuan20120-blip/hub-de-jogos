import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:detetive_forense/games/flip7/data/flip7_catalog.dart';
import 'package:detetive_forense/games/flip7/engine/flip7_engine.dart';
import 'package:detetive_forense/games/flip7/models/flip7_models.dart';
import 'package:detetive_forense/games/flip7/network/flip7_host_server.dart';
import 'package:detetive_forense/games/flip7/ui/screens/flip7_rules_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Flip7State _createFlip7Game(
  Flip7Engine engine,
  int playerCount, {
  int forceDealerIndex = 0,
}) {
  var state = engine.createLobby(
    roomCode: 'FLP7',
    roomName: 'Mesa Flip 7 Teste',
    hostIp: '192.168.0.10',
    hostPort: 4550,
    connectionType: NetworkConnectionType.wifi,
    targetPlayerCount: playerCount,
    hostId: 'p1',
    hostName: 'Jogador 1',
  );
  for (int i = 2; i <= playerCount; i++) {
    state = engine.addPlayer(state, playerId: 'p$i', name: 'Jogador $i').state;
  }
  return engine.startGame(state, forceDealerIndex: forceDealerIndex).state;
}

Flip7Card _num(int v, [String suffix = 'a']) => Flip7Card(
      id: 'n_${v}_$suffix',
      type: Flip7CardType.number,
      numberValue: v,
      assetPath: Flip7Catalog.numberAssetPath(v),
    );

Flip7Card _plus(int v) => Flip7Card(
      id: 'm_plus_$v',
      type: Flip7CardType.modifier,
      bonusValue: v,
      assetPath: 'assets/games/flip7/mais_$v.png',
    );

Flip7Card _x2() => const Flip7Card(
      id: 'm_x2',
      type: Flip7CardType.modifier,
      isDouble: true,
      assetPath: 'assets/games/flip7/vezes_2.png',
    );

Flip7Card _act(Flip7ActionKind kind, [String suffix = 'a']) {
  final file = kind == Flip7ActionKind.freeze
      ? 'freeze.png'
      : (kind == Flip7ActionKind.flipThree
          ? 'flip_three.png'
          : 'second_chance.png');
  return Flip7Card(
    id: 'a_${kind.name}_$suffix',
    type: Flip7CardType.action,
    actionKind: kind,
    assetPath: 'assets/games/flip7/$file',
  );
}

void main() {
  group('Flip 7 • Assets, Baralho Oficial de 94 Cartas e Livro de Regras PT-BR', () {
    test('Todos os 35 assets (cartas, verso, ícone e 11 páginas de regras) existem no disco', () {
      final paths = Flip7Catalog.allAssetPaths();
      expect(paths.length, 35);
      for (final path in paths) {
        expect(File(path).existsSync(), isTrue, reason: 'Arquivo ausente: $path');
      }
      expect(Flip7Catalog.translatedRulebook.length, 11);
    });

    test('Baralho oficial possui exatamente 94 cartas com distribuição oficial exata', () {
      final deck = Flip7Catalog.buildOfficial94Deck();
      expect(deck.length, 94);

      final numbers = deck.where((c) => c.type == Flip7CardType.number).toList();
      expect(numbers.length, 79);
      expect(numbers.where((c) => c.numberValue == 0).length, 1);
      for (int v = 1; v <= 12; v++) {
        expect(numbers.where((c) => c.numberValue == v).length, v,
            reason: 'Número $v deve ter $v cópias');
      }

      final mods = deck.where((c) => c.type == Flip7CardType.modifier).toList();
      expect(mods.length, 6);
      expect(mods.where((c) => c.isDouble).length, 1);
      for (final b in [2, 4, 6, 8, 10]) {
        expect(mods.where((c) => c.bonusValue == b).length, 1);
      }

      final acts = deck.where((c) => c.type == Flip7CardType.action).toList();
      expect(acts.length, 9);
      expect(acts.where((c) => c.actionKind == Flip7ActionKind.freeze).length, 3);
      expect(acts.where((c) => c.actionKind == Flip7ActionKind.flipThree).length, 3);
      expect(acts.where((c) => c.actionKind == Flip7ActionKind.secondChance).length, 3);
    });
  });

  group('Flip 7 • Regras de Distribuição, Ações, Bust, Flip 7 e Ordem de Pontuação', () {
    test('Ordem exata de pontuação: (soma números × 2) + modificadores + 15 Flip 7', () {
      final p = Flip7Player(
        id: 'p1',
        name: 'Ana',
        status: Flip7PlayerStatus.active,
        // 7 números únicos incluindo o 0! Soma = 0+3+11+5+7+10+4 = 40
        numberCards: [
          _num(0),
          _num(3),
          _num(11),
          _num(5),
          _num(7),
          _num(10),
          _num(4),
        ],
        // x2 dobra apenas os 40 (=80), depois +10 (=90), depois +15 Flip 7 (=105)!
        modifierCards: [_x2(), _plus(10)],
      );
      expect(p.computeRoundScore(), 105);

      // Jogador que estourou sempre marca 0!
      expect(p.copyWith(status: Flip7PlayerStatus.busted).computeRoundScore(), 0);
    });

    test('Distribuição inicial pausa em Freeze, retoma e aplica Second Chance + Bust', () {
      final engine = Flip7Engine(random: Random(1));
      var s = _createFlip7Game(engine, 3, forceDealerIndex: 0);
      // Ordem da distribuição inicial (esquerda do dealer p1): p2, p3, p1!
      expect(s.phase, Flip7Phase.initialDeal);
      expect(s.initialDealQueue, ['p2', 'p3', 'p1']);

      // Controla o topo do baralho:
      // 1) p2 tira Freeze -> pausa distribuição -> p2 congela p3 (p3 sai com 0 pts)!
      // 2) p3 está congelado -> pula p3 e vai para p1 -> p1 tira Número 8!
      // 3) Vai para PLAYER_TURN (p2 é o 1º ativo à esquerda do dealer, mas sem carta na mesa -> não pode Stay!)
      // 4) p2 tira Second Chance -> depois p1 tira 8 repetido (Bust!) -> p2 tira 5 -> p2 tira 5 repetido (Second Chance salva!)
      s = s.copyWith(
        deck: [
          _act(Flip7ActionKind.freeze),
          _num(8, '1'),
          _act(Flip7ActionKind.secondChance),
          _num(8, '2'),
          _num(5, '1'),
          _num(5, '2'),
        ],
        deckCount: 6,
      );

      // p2 vira Freeze -> pausa em resolveAction!
      s = engine.clickDeckToDraw(s, 'p2').state;
      expect(s.phase, Flip7Phase.resolveAction);
      s = engine
          .resolveActionTarget(s, playerId: 'p2', targetPlayerId: 'p3')
          .state;
      expect(s.playerById('p3')!.status, Flip7PlayerStatus.frozen);

      // Retoma distribuição inicial pulando p3 (congelado) direto para p1!
      expect(s.phase, Flip7Phase.initialDeal);
      expect(s.initialDealQueue, ['p1']);
      s = engine.clickDeckToDraw(s, 'p1').state;
      expect(s.phase, Flip7Phase.playerTurn);
      expect(s.currentPlayer!.id, 'p2');

      // p2 ainda não tem carta numérica nem modificador -> tentar Stay deve falhar!
      expect(engine.stay(s, 'p2').isOk, isFalse);

      // p2 compra Second Chance -> vez de p1
      s = engine.clickDeckToDraw(s, 'p2').state;
      expect(s.playerById('p2')!.hasSecondChance, isTrue);
      expect(s.currentPlayer!.id, 'p1');

      // p1 compra 8 repetido sem Second Chance -> BUST!
      s = engine.clickDeckToDraw(s, 'p1').state;
      expect(s.playerById('p1')!.status, Flip7PlayerStatus.busted);
      expect(s.currentPlayer!.id, 'p2');

      // p2 compra 5, depois compra 5 repetido -> Second Chance salva p2 e é descartada!
      s = engine.clickDeckToDraw(s, 'p2').state;
      expect(s.playerById('p2')!.numberCards.length, 1);
      s = engine.clickDeckToDraw(s, 'p2').state;
      expect(s.playerById('p2')!.status, Flip7PlayerStatus.active);
      expect(s.playerById('p2')!.hasSecondChance, isFalse);
      expect(s.playerById('p2')!.numberCards.length, 1);

      // p2 escolhe Stay -> fim da rodada com 5 pontos para p2!
      s = engine.stay(s, 'p2').state;
      expect(s.phase, Flip7Phase.roundSummary);
      expect(s.playerById('p2')!.totalScore, 5);
      expect(s.playerById('p1')!.totalScore, 0);
    });

    test('Flip Three vira 3 cartas uma por vez, enfileira Freeze e para imediatamente em Flip 7', () {
      final engine = Flip7Engine(random: Random(2));
      var s = _createFlip7Game(engine, 3, forceDealerIndex: 0);

      // Prepara estado direto em playerTurn de p1 com 5 números únicos já na mesa
      s = s.copyWith(
        phase: Flip7Phase.playerTurn,
        currentPlayerIndex: 0,
        initialDealQueue: const [],
        resumeToInitialDeal: false,
        players: [
          s.players[0].copyWith(
            numberCards: [_num(1), _num(2), _num(3), _num(4), _num(5)],
          ),
          s.players[1].copyWith(numberCards: [_num(9)]),
          s.players[2].copyWith(numberCards: [_num(10)]),
        ],
        // p1 tira Flip Three -> aplica em si mesmo -> vira 6, depois vira 7 -> FLIP 7 IMEDIATO!
        deck: [
          _act(Flip7ActionKind.flipThree),
          _num(6),
          _num(7),
          _num(12),
        ],
        deckCount: 4,
      );

      s = engine.clickDeckToDraw(s, 'p1').state;
      expect(s.phase, Flip7Phase.resolveAction);
      s = engine
          .resolveActionTarget(s, playerId: 'p1', targetPlayerId: 'p1')
          .state;
      expect(s.phase, Flip7Phase.flipThreeDraw);
      expect(s.playerById('p1')!.flipThreeRemaining, 3);

      // Carta 1 do Flip Three (número 6) -> ainda faltam 2
      s = engine.clickDeckToDraw(s, 'p1').state;
      expect(s.phase, Flip7Phase.flipThreeDraw);
      expect(s.playerById('p1')!.flipThreeRemaining, 2);

      // Carta 2 do Flip Three (número 7) -> completou 7 números únicos -> FLIP 7 IMEDIATO!
      s = engine.clickDeckToDraw(s, 'p1').state;
      expect(s.phase, Flip7Phase.roundSummary);
      expect(s.flip7WinnerPlayerId, 'p1');
      // 1+2+3+4+5+6+7 = 28 + 15 bônus Flip 7 = 43 pontos!
      expect(s.playerById('p1')!.totalScore, 43);
    });
  });

  group('Flip 7 • Bots (até 200 pts), Servidor Wi-Fi e Livro de Regras PT-BR', () {
    test('4 Bots jogam uma partida completa até alguém atingir 200+ pontos', () {
      final engine = Flip7Engine(random: Random(99));
      var state = engine.createLobby(
        roomCode: 'BOTS',
        roomName: 'Mesa Bots Flip 7',
        hostIp: '127.0.0.1',
        hostPort: 4550,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 4,
        hostId: 'b1',
        hostName: 'Bot 1',
      );
      state = state.copyWith(
        players: [state.players.first.copyWith(isBot: true)],
      );
      for (int i = 2; i <= 4; i++) {
        state = engine
            .addPlayer(state, playerId: 'b$i', name: 'Bot $i', isBot: true)
            .state;
      }
      state = engine.startGame(state).state;

      int steps = 0;
      while (state.phase != Flip7Phase.gameOver && steps < 2500) {
        final next = engine.stepBotIfNeeded(state);
        expect(next, isNotNull,
            reason: 'Bot travou na fase ${state.phase} rodada ${state.round} passo $steps');
        state = next!;
        steps++;
      }

      expect(state.phase, Flip7Phase.gameOver);
      expect(state.winnerIds, isNotEmpty);
      expect(
        state.players.any((p) => p.totalScore >= state.targetScore),
        isTrue,
      );
    });

    test('Servidor Wi-Fi oculta ordem do baralho e bloqueia eco WebRTC para si mesmo', () async {
      final server = Flip7HostServer();
      final info = await server.start(
        roomName: 'Flip 7 Wi-Fi Teste',
        hostId: 'h1',
        hostName: 'Anfitrião',
        targetPlayerCount: 3,
        port: 0,
      );

      final states = <String, Flip7State>{};
      final receivedSelfEcho = <String>[];
      final sockets = <String, WebSocket>{};

      Future<void> join(String id, String name) async {
        final ws = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
        sockets[id] = ws;
        ws.listen((raw) {
          final msg = jsonDecode(raw as String) as Map<String, dynamic>;
          if (msg['type'] == 'state') {
            states[id] =
                Flip7State.fromJson(msg['state'] as Map<String, dynamic>);
          } else if (msg['type'] == 'rtc_offer' && msg['from'] == id) {
            receivedSelfEcho.add(id);
          }
        });
        ws.add(jsonEncode({'type': 'join', 'playerId': id, 'name': name}));
      }

      await join('h1', 'Anfitrião');
      await join('p2', 'Clara');
      await join('p3', 'Rafael');
      await Future<void>.delayed(const Duration(milliseconds: 220));

      sockets['h1']!
          .add(jsonEncode({'type': 'rtc_offer', 'to': 'h1', 'sdp': 'x'}));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(receivedSelfEcho, isEmpty);

      sockets['h1']!.add(jsonEncode({'type': 'start_game'}));
      await Future<void>.delayed(const Duration(milliseconds: 220));

      final p2View = states['p2']!;
      expect(p2View.phase, Flip7Phase.initialDeal);
      expect(p2View.deck, isEmpty);
      expect(p2View.deckCount, 94);

      for (final ws in sockets.values) {
        await ws.close();
      }
      await server.stop();
    });

    testWidgets('Livro de Regras PT-BR do Flip 7 exibe páginas traduzidas e aba de originais',
        (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: Flip7RulesScreen()));
      await tester.pump();

      expect(find.text('Livro de Regras • Flip 7 (PT-BR)'), findsOneWidget);
      expect(find.text('Livro Traduzido (PT-BR)'), findsOneWidget);
      expect(find.text('Páginas Originais'), findsOneWidget);
      expect(find.text('Página 1 • Objetivo'), findsOneWidget);
    });
  });
}
