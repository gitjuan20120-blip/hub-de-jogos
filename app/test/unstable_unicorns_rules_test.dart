import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:detetive_forense/games/unstable_unicorns/data/uu_catalog.dart';
import 'package:detetive_forense/games/unstable_unicorns/engine/uu_engine.dart';
import 'package:detetive_forense/games/unstable_unicorns/models/uu_models.dart';
import 'package:detetive_forense/games/unstable_unicorns/network/uu_host_server.dart';
import 'package:detetive_forense/games/unstable_unicorns/ui/screens/uu_rules_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

UuState _makeStartedGame(UuEngine engine, int playerCount,
    {bool twoPlayerVariant = false}) {
  var s = engine.createLobby(
    roomCode: 'UNIC',
    roomName: 'Mesa Unstable Teste',
    hostIp: '127.0.0.1',
    hostPort: 4553,
    connectionType: NetworkConnectionType.wifi,
    targetPlayerCount: playerCount,
    twoPlayerOfficialVariant: twoPlayerVariant,
    hostId: 'p1',
    hostName: 'Jogador 1',
  );
  for (int i = 2; i <= playerCount; i++) {
    s = engine.addPlayer(s, playerId: 'p$i', name: 'Jogador $i').state;
  }
  return engine.startGame(s, forceStartIndex: 0).state;
}

UuCard _cardById(String id) {
  final all = [...UuCatalog.buildNurseryDeck(), ...UuCatalog.buildMainDeck()];
  return all.firstWhere((c) => c.id == id);
}

void main() {
  group('Unstable Unicorns • Assets, Baralhos e Setup', () {
    test('Todos os 111+ assets de cartas, verso, referência e ícone existem no disco',
        () {
      for (final path in UuCatalog.allAssetPaths()) {
        expect(File(path).existsSync(), isTrue, reason: 'Ausente: $path');
      }
      expect(UuCatalog.buildNurseryDeck().length, 12);
      expect(UuCatalog.buildMainDeck().length, 107);
    });

    test('Setup entrega 1 Bebê + 5 cartas e meta varia (7 para 2-5p, 6 para 6-8p)',
        () {
      final engine = UuEngine(random: Random(1));
      final s4 = _makeStartedGame(engine, 4);
      expect(s4.targetUnicornsToWin, 7);
      expect(s4.phase, UuPhase.drawPhase);
      expect(s4.nurseryDeck.length, 8);
      for (final p in s4.players) {
        expect(p.unicorns.length, 1);
        expect(p.unicorns.first.isBaby, isTrue);
        expect(p.hand.length, 5);
      }

      final s6 = _makeStartedGame(engine, 6);
      expect(s6.targetUnicornsToWin, 6);
      expect(s6.nurseryDeck.length, 6);
    });
  });

  group('Unstable Unicorns • Pilha LIFO Neigh, Super Neigh, YAY e Bebê no Berçário',
      () {
    test('1 Neigh cancela (ímpar), 2 Neighs executam (par) e Super Neigh não pode ser negado',
        () {
      final engine = UuEngine(random: Random(2));
      var s = _makeStartedGame(engine, 3);
      s = engine.drawCardFromDeck(s, 'p1').state;
      expect(s.phase, UuPhase.actionPhase);

      // Caso 1: p1 joga Unicórnio Básico, p2 joga Neigh, p1 e p3 passam -> CANCELADA!
      final basic = _cardById('basico_01_a');
      final neighA = _cardById('neigh_01_a');
      final neighB = _cardById('neigh_02_a');
      final superN = _cardById('super_neigh');

      s = s.copyWith(
        players: [
          s.players[0].copyWith(hand: [basic, neighA]),
          s.players[1].copyWith(hand: [neighB]),
          s.players[2].copyWith(hand: [superN]),
        ],
      );

      s = engine.playCard(s, playerId: 'p1', cardId: basic.id).state;
      expect(s.phase, UuPhase.neighWindow);

      // p2 joga Neigh (pilha = 1, ímpar)
      s = engine.respondNeigh(s, playerId: 'p2', instantCardId: neighB.id).state;
      expect(s.phase, UuPhase.neighWindow);
      expect(s.neighStack!.wouldCancel, isTrue);

      // p1 joga Neigh sobre o Neigh! (pilha = 2, par -> carta voltaria a passar!)
      s = engine.respondNeigh(s, playerId: 'p1', instantCardId: neighA.id).state;
      expect(s.phase, UuPhase.neighWindow);
      expect(s.neighStack!.wouldCancel, isFalse);

      // p3 joga Super Neigh! (encerra imediatamente e cancela a carta original!)
      s = engine.respondNeigh(s, playerId: 'p3', instantCardId: superN.id).state;
      expect(s.phase, isNot(UuPhase.neighWindow));
      expect(s.playerById('p1')!.unicorns.any((u) => u.id == basic.id), isFalse);
      expect(s.discardPile.any((c) => c.id == basic.id), isTrue);
    });

    test('Upgrade YAY impede que cartas do dono sofram efeito de Neigh', () {
      final engine = UuEngine(random: Random(3));
      var s = _makeStartedGame(engine, 2);
      s = engine.drawCardFromDeck(s, 'p1').state;

      final basic = _cardById('basico_02_a');
      final yay = _cardById('yay_01');
      final neigh = _cardById('neigh_01_a');

      s = s.copyWith(
        players: [
          s.players[0].copyWith(hand: [basic], upgrades: [yay]),
          s.players[1].copyWith(hand: [neigh]),
        ],
      );

      s = engine.playCard(s, playerId: 'p1', cardId: basic.id).state;
      // Não abriu janela de Neigh; entrou direto no estábulo!
      expect(s.phase, isNot(UuPhase.neighWindow));
      expect(s.playerById('p1')!.unicorns.any((u) => u.id == basic.id), isTrue);
    });

    test('Regra Global do Unicórnio Bebê: destruído ou devolvido SEMPRE volta ao Berçário',
        () {
      final engine = UuEngine(random: Random(4));
      var s = _makeStartedGame(engine, 2);
      s = engine.drawCardFromDeck(s, 'p1').state;

      final poison = _cardById('veneno_a');
      final p2Baby = s.players[1].unicorns.first;
      final nurseryBefore = s.nurseryDeck.length;

      s = s.copyWith(
        players: [
          s.players[0].copyWith(hand: [poison]),
          s.players[1].copyWith(hand: const []),
        ],
      );

      s = engine.playCard(s, playerId: 'p1', cardId: poison.id).state;
      expect(s.phase, UuPhase.waitingChoice);
      s = engine
          .submitChoice(s, playerId: 'p1', selectedCardIds: [p2Baby.id])
          .state;

      expect(s.playerById('p2')!.unicorns, isEmpty);
      expect(s.nurseryDeck.length, nurseryBefore + 1);
      expect(s.nurseryDeck.any((c) => c.id == p2Baby.id), isTrue);
      expect(s.discardPile.any((c) => c.id == p2Baby.id), isFalse);
    });

    test('Obesidade Mórbida vale 2 Unicórnios, Pandamônio zera contagem e Babá Eletrônica revela mão',
        () {
      final engine = UuEngine(random: Random(5));
      var s = _makeStartedGame(engine, 2);

      final chonky = _cardById('unicornio_obesidade_morbida');
      final panda = _cardById('pandamonio');
      final monitor = _cardById('baba_eletronica');

      s = s.copyWith(
        players: [
          s.players[0].copyWith(
            unicorns: [s.players[0].unicorns.first, chonky],
          ),
          s.players[1].copyWith(
            downgrades: [panda, monitor],
          ),
        ],
      );

      // 1 Bebê + Obesidade Mórbida (vale 2) = 3 Unicórnios; não pode jogar Instantâneas
      expect(s.players[0].unicornScore, 3);
      expect(s.players[0].canPlayInstants, isFalse);

      // Pandamônio zera contagem de Unicórnios
      expect(s.players[1].unicornScore, 0);

      // Babá Eletrônica faz a mão de p2 ficar visível para p1!
      final p1View = s.forPlayer('p1');
      expect(p1View.playerById('p2')!.hand.length, 5);
    });

    test('Limite de mão (7 cartas) exige descarte no Fim do Turno', () {
      final engine = UuEngine(random: Random(6));
      var s = _makeStartedGame(engine, 2);
      s = engine.drawCardFromDeck(s, 'p1').state;

      // Dá 8 cartas para p1 e faz comprar 1 como Ação -> fica com 9 cartas -> precisa descartar 2!
      final extra = UuCatalog.buildMainDeck().take(8).toList();
      s = s.copyWith(
        players: [
          s.players[0].copyWith(hand: extra),
          s.players[1],
        ],
      );

      s = engine.drawCardFromDeck(s, 'p1').state;
      expect(s.phase, UuPhase.waitingChoice);
      expect(s.pendingChoice!.kind, UuChoiceKind.chooseHandCardsToDiscard);
      expect(s.pendingChoice!.requiredCount, 2);

      final toDiscard = s.playerById('p1')!.hand.take(2).map((c) => c.id).toList();
      s = engine.submitChoice(s, playerId: 'p1', selectedCardIds: toDiscard).state;

      expect(s.playerById('p1')!.hand.length, 7);
      expect(s.activePlayer!.id, 'p2');
      expect(s.phase, UuPhase.drawPhase);
    });
  });

  group('Unstable Unicorns • Simulação Bots, Rede Wi-Fi e Tela de Regras', () {
    test('4 Bots jogam partida completa até GAME_OVER sem travar', () {
      final engine = UuEngine(random: Random(42));
      var s = engine.createLobby(
        roomCode: 'BOTS',
        roomName: 'Bots Unstable',
        hostIp: '127.0.0.1',
        hostPort: 4553,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 4,
        hostId: 'b1',
        hostName: 'Bot 1',
      );
      s = s.copyWith(players: [s.players.first.copyWith(isBot: true)]);
      for (int i = 2; i <= 4; i++) {
        s = engine.addPlayer(s, playerId: 'b$i', name: 'Bot $i', isBot: true).state;
      }
      s = engine.startGame(s).state;

      int steps = 0;
      while (s.phase != UuPhase.gameOver && steps < 2500) {
        final next = engine.stepBotIfNeeded(s);
        expect(next, isNotNull,
            reason: 'Bot travou na fase ${s.phase} turno ${s.turnNumber}');
        s = next!;
        steps++;
      }

      expect(s.phase, UuPhase.gameOver);
      expect(s.winnerIds, isNotEmpty);
    });

    test('Servidor Wi-Fi isola jogo, protege mãos ocultas e bloqueia eco WebRTC',
        () async {
      final server = UuHostServer();
      final info = await server.start(
        roomName: 'Estábulo Wi-Fi Teste',
        hostId: 'h1',
        hostName: 'Anfitrião',
        targetPlayerCount: 3,
        port: 0,
      );

      // 1) Cliente de outro jogo é rejeitado
      final wrongWs = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final wrongReplyFuture = wrongWs.first;
      wrongWs.add(jsonEncode({
        'type': 'join',
        'gameId': 'uno',
        'playerId': 'intruso',
        'name': 'Intruso',
      }));
      final wrongReply =
          jsonDecode((await wrongReplyFuture.timeout(const Duration(seconds: 4))) as String)
              as Map<String, dynamic>;
      expect(wrongReply['type'], 'error');
      await wrongWs.close();

      // 2) Jogadores legítimos conectam, iniciam e não sofrem eco de voz
      final states = <String, UuState>{};
      final selfEchoes = <String>[];
      final sockets = <String, WebSocket>{};

      Future<void> join(String id, String name) async {
        final ws = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
        sockets[id] = ws;
        ws.listen((raw) {
          final msg = jsonDecode(raw as String) as Map<String, dynamic>;
          if (msg['type'] == 'state') {
            states[id] = UuState.fromJson(msg['state'] as Map<String, dynamic>);
          } else if (msg['type'] == 'rtc_offer' && msg['from'] == id) {
            selfEchoes.add(id);
          }
        });
        ws.add(jsonEncode({
          'type': 'join',
          'gameId': 'unstable_unicorns',
          'playerId': id,
          'name': name,
        }));
      }

      await join('h1', 'Anfitrião');
      await join('p2', 'Luna');
      await Future<void>.delayed(const Duration(milliseconds: 220));

      sockets['h1']!
          .add(jsonEncode({'type': 'rtc_offer', 'to': 'h1', 'sdp': 'abc'}));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(selfEchoes, isEmpty);

      sockets['h1']!.add(jsonEncode({'type': 'start_game'}));
      await Future<void>.delayed(const Duration(milliseconds: 220));

      final p2View = states['p2']!;
      expect(p2View.phase, UuPhase.drawPhase);
      expect(p2View.playerById('p2')!.hand.length, 5);
      expect(p2View.playerById('h1')!.hand, isEmpty);
      expect(p2View.playerById('h1')!.effectiveHandCount, 5);
      expect(p2View.drawDeck, isEmpty);
      expect(p2View.effectiveDrawDeckCount, greaterThan(90));

      for (final ws in sockets.values) {
        await ws.close();
      }
      await server.stop();
    });

    testWidgets('Tela de Regras PT-BR do Unstable Unicorns renderiza corretamente',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: UuRulesScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Regras • Unstable Unicorns (PT-BR)'), findsOneWidget);
      expect(find.text('1. Objetivo & Vitória'), findsOneWidget);
    });
  });
}
