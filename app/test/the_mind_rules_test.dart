import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:detetive_forense/core/theme/noir_theme.dart';
import 'package:detetive_forense/core/voice/voice_chat_service.dart';
import 'package:detetive_forense/games/the_mind/data/the_mind_catalog.dart';
import 'package:detetive_forense/games/the_mind/engine/the_mind_engine.dart';
import 'package:detetive_forense/games/the_mind/models/the_mind_models.dart';
import 'package:detetive_forense/games/the_mind/network/the_mind_host_server.dart';
import 'package:detetive_forense/games/the_mind/ui/screens/the_mind_rules_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('The Mind • Assets, Setup (2 a 12 jogadores) e Regras Oficiais', () {
    test('Todas as 100 cartas numéricas, 12 cartas de nível, verso, vida, estrela e ícone existem', () {
      for (int i = 1; i <= 100; i++) {
        expect(
          File(TheMindCatalog.numberCardPath(i)).existsSync(),
          isTrue,
          reason: 'Carta $i ausente',
        );
      }
      for (int lvl = 1; lvl <= 12; lvl++) {
        expect(
          File(TheMindCatalog.levelCardPath(lvl)).existsSync(),
          isTrue,
          reason: 'Nível $lvl ausente',
        );
      }
      expect(File(TheMindCatalog.cardBackPath).existsSync(), isTrue);
      expect(File(TheMindCatalog.lifeCardPath).existsSync(), isTrue);
      expect(File(TheMindCatalog.shurikenCardPath).existsSync(), isTrue);
      expect(File(TheMindCatalog.hubIconPath).existsSync(), isTrue);
    });

    test('Setup oficial para 2, 3, 4 e 12 jogadores (sem cartas repetidas até Nível 8 com 12J)', () {
      final cfg2 = TheMindEngine.setupConfigForPlayers(2);
      expect(cfg2.lives, 2);
      expect(cfg2.shurikens, 1);
      expect(cfg2.maxLevel, 12);

      final cfg3 = TheMindEngine.setupConfigForPlayers(3);
      expect(cfg3.lives, 3);
      expect(cfg3.shurikens, 1);
      expect(cfg3.maxLevel, 10);

      final cfg4 = TheMindEngine.setupConfigForPlayers(4);
      expect(cfg4.lives, 4);
      expect(cfg4.shurikens, 1);
      expect(cfg4.maxLevel, 8);

      // 12 jogadores no Nível 8 -> 96 cartas únicas <= 100
      final engine = TheMindEngine(random: Random(9));
      var s = engine.createLobby(
        roomCode: 'MIND',
        roomName: '12 Mentes',
        hostIp: '127.0.0.1',
        hostPort: 4552,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 12,
        hostId: 'p1',
        hostName: 'P1',
      );
      for (int i = 2; i <= 12; i++) {
        s = engine.addPlayer(s, playerId: 'p$i', name: 'P$i').state;
      }
      s = engine.startGame(s).state;
      expect(s.maxLevel, 8);
      expect(s.lives, 4);
      expect(s.shurikens, 1);
      expect(s.currentLevel, 1);
      final dealt = s.players.expand((p) => p.hand).toSet();
      expect(dealt.length, 12);
    });

    test('Fluxo tempo real: concentração, erro (-1 vida + descarte menores), Estrela Ninja unânime e recompensas com teto', () {
      final engine = TheMindEngine(random: Random(3));
      var s = TheMindState(
        roomCode: 'TEST',
        roomName: 'Teste',
        hostIp: '127.0.0.1',
        hostPort: 4552,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 3,
        phase: TheMindPhase.syncCheck,
        currentLevel: 2,
        maxLevel: 10,
        lives: 2,
        shurikens: 1,
        tablePile: const [],
        discardPile: const [],
        players: const [
          TheMindPlayer(id: 'p1', name: 'Ana', isHost: true, hand: [10, 40]),
          TheMindPlayer(id: 'p2', name: 'Bia', hand: [15, 60]),
          TheMindPlayer(id: 'p3', name: 'Caio', hand: [25, 80]),
        ],
        logs: const [],
      );

      // Sincronização exige todos prontos
      s = engine.setReady(s, 'p1').state;
      s = engine.setReady(s, 'p2').state;
      expect(s.phase, TheMindPhase.syncCheck);
      s = engine.setReady(s, 'p3').state;
      expect(s.phase, TheMindPhase.realtimePlay);

      // ERRO proposital: Caio joga 25 enquanto Ana tem 10 e Bia tem 15!
      s = engine.playLowestCard(s, 'p3').state;
      expect(s.lives, 1);
      expect(s.phase, TheMindPhase.syncCheck); // pausa para reconcentrar!
      expect(s.topTableCard, 25);
      expect(s.discardPile.map((e) => e.cardNumber).toList(), [10, 15]);
      expect(s.playerById('p1')!.hand, [40]);
      expect(s.playerById('p2')!.hand, [60]);
      expect(s.playerById('p3')!.hand, [80]);

      // Reconcentra todos
      s = engine.setReady(s, 'p1').state;
      s = engine.setReady(s, 'p2').state;
      s = engine.setReady(s, 'p3').state;
      expect(s.phase, TheMindPhase.realtimePlay);

      // Estrela Ninja: se 1 recusar, cancela e preserva a estrela!
      s = engine.requestShuriken(s, 'p1').state;
      expect(s.phase, TheMindPhase.shurikenVote);
      s = engine.voteShuriken(s, 'p2', false).state;
      expect(s.phase, TheMindPhase.syncCheck);
      expect(s.shurikens, 1);

      // Reconcentra e pede novamente -> unanimidade descarta 40, 60, 80 e conclui o Nível 2 (+1 Estrela!)
      s = engine.setReady(s, 'p1').state;
      s = engine.setReady(s, 'p2').state;
      s = engine.setReady(s, 'p3').state;
      s = engine.requestShuriken(s, 'p1').state;
      s = engine.voteShuriken(s, 'p2', true).state;
      s = engine.voteShuriken(s, 'p3', true).state;

      // Estrela gasta (1 -> 0), todas mãos vazias -> Nível 2 concluído -> recompensa +1 Estrela (0 -> 1)!
      expect(s.phase, TheMindPhase.levelClear);
      expect(s.shurikens, 1);
      expect(s.lastRewardMessage, contains('Estrela Ninja'));
    });

    test('Derrota imediata quando vidas chegam a 0 e limites máximos (5 vidas, 3 estrelas)', () {
      final engine = TheMindEngine();
      var s = const TheMindState(
        roomCode: 'END',
        roomName: 'End',
        hostIp: '127.0.0.1',
        hostPort: 4552,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 2,
        phase: TheMindPhase.realtimePlay,
        currentLevel: 1,
        maxLevel: 12,
        lives: 1,
        shurikens: 1,
        tablePile: [],
        discardPile: [],
        players: [
          TheMindPlayer(id: 'p1', name: 'P1', isHost: true, hand: [5]),
          TheMindPlayer(id: 'p2', name: 'P2', hand: [50]),
        ],
        logs: [],
      );

      s = engine.playLowestCard(s, 'p2').state;
      expect(s.lives, 0);
      expect(s.phase, TheMindPhase.defeat);

      // Verifica teto de 5 vidas ao vencer Nível 3 já com 5 vidas
      var capState = const TheMindState(
        roomCode: 'CAP',
        roomName: 'Cap',
        hostIp: '127.0.0.1',
        hostPort: 4552,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 2,
        phase: TheMindPhase.realtimePlay,
        currentLevel: 3,
        maxLevel: 12,
        lives: 5,
        shurikens: 3,
        tablePile: [],
        discardPile: [],
        players: [
          TheMindPlayer(id: 'p1', name: 'P1', isHost: true, hand: [12]),
          TheMindPlayer(id: 'p2', name: 'P2', hand: []),
        ],
        logs: [],
      );
      capState = engine.playLowestCard(capState, 'p1').state;
      expect(capState.phase, TheMindPhase.levelClear);
      expect(capState.lives, 5); // Nunca passa de 5!
    });

    test('Bots cooperativos com relógio mental jogam em ordem crescente até concluir níveis', () {
      final engine = TheMindEngine(random: Random(77));
      var s = engine.createLobby(
        roomCode: 'BOTS',
        roomName: 'Bots',
        hostIp: '127.0.0.1',
        hostPort: 4552,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 4,
        hostId: 'b1',
        hostName: 'Bot 1',
      );
      s = s.copyWith(players: [s.players.first.copyWith(isBot: true)]);
      for (int i = 2; i <= 4; i++) {
        s = engine.addPlayer(s, playerId: 'b$i', name: 'Bot $i', isBot: true).state;
      }
      int clock = 10000;
      s = engine.startGame(s, nowMs: clock).state;

      int safety = 0;
      while (s.phase != TheMindPhase.victory &&
          s.phase != TheMindPhase.defeat &&
          safety < 2000) {
        if (s.phase == TheMindPhase.levelClear) {
          s = engine.advanceToNextLevel(s, nowMs: clock).state;
        } else {
          clock += 350;
          final next = engine.stepBotIfNeeded(s, nowMs: clock);
          if (next != null) s = next;
        }
        safety++;
      }
      expect(s.phase, TheMindPhase.victory);
      expect(s.currentLevel, 8);
    });
  });

  group('The Mind • Servidor Wi-Fi, Correção Anti-Glare do Chat de Voz & Regras UI', () {
    test('Iniciador determinístico de oferta WebRTC garante que apenas 1 lado envia oferta (zero glare)', () {
      expect(VoiceChatService.shouldInitiateOffer('p_100', 'p_200'), isTrue);
      expect(VoiceChatService.shouldInitiateOffer('p_200', 'p_100'), isFalse);
      expect(
        VoiceChatService.shouldInitiateOffer('tm_a', 'tm_b') !=
            VoiceChatService.shouldInitiateOffer('tm_b', 'tm_a'),
        isTrue,
      );
    });

    test('Servidor Wi-Fi do The Mind isola jogo, oculta cartas dos colegas e responde voice_ready', () async {
      final server = TheMindHostServer();
      final info = await server.start(
        roomName: 'Mente Wi-Fi',
        hostId: 'p1',
        hostName: 'Host',
        targetPlayerCount: 2,
        port: 0,
      );

      // Rejeita cliente de outro jogo
      final badWs = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final badReplyFuture = badWs.first;
      badWs.add(jsonEncode({
        'type': 'join',
        'gameId': 'scout',
        'playerId': 'bad',
        'name': 'Intruso',
      }));
      final badReply =
          jsonDecode((await badReplyFuture.timeout(const Duration(seconds: 4))) as String)
              as Map<String, dynamic>;
      expect(badReply['type'], 'error');
      expect((badReply['message'] as String), contains('The Mind'));
      await badWs.close();

      // Dois jogadores legítimos conectam e sinalizam voice_ready
      final ws1 = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final ws2 = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
      final msgs1 = <Map<String, dynamic>>[];
      final msgs2 = <Map<String, dynamic>>[];
      ws1.listen((raw) => msgs1.add(jsonDecode(raw as String) as Map<String, dynamic>));
      ws2.listen((raw) => msgs2.add(jsonDecode(raw as String) as Map<String, dynamic>));

      ws1.add(jsonEncode({'type': 'join', 'gameId': 'the_mind', 'playerId': 'p1', 'name': 'Host'}));
      ws2.add(jsonEncode({'type': 'join', 'gameId': 'the_mind', 'playerId': 'p2', 'name': 'Colega'}));
      await Future<void>.delayed(const Duration(milliseconds: 200));

      ws2.add(jsonEncode({'type': 'voice_ready', 'hasMic': true}));
      ws1.add(jsonEncode({'type': 'start_game'}));
      await Future<void>.delayed(const Duration(milliseconds: 250));

      // Confirma que voice_ready notificou pares e que a mão do colega fica oculta
      expect(
        msgs1.any((m) => m['type'] == 'rtc_peer_joined' && m['peerId'] == 'p2'),
        isTrue,
      );
      expect(
        msgs2.any((m) => m['type'] == 'rtc_peer_joined' && m['peerId'] == 'p1'),
        isTrue,
      );

      final lastState2 = msgs2.lastWhere((m) => m['type'] == 'state');
      expect(lastState2['gameId'], 'the_mind');
      final st2 =
          TheMindState.fromJson(lastState2['state'] as Map<String, dynamic>);
      expect(st2.playerById('p2')!.hand.length, 1);
      expect(st2.playerById('p1')!.hand, isEmpty);
      expect(st2.playerById('p1')!.handCount, 1);

      await ws1.close();
      await ws2.close();
      await server.stop();
    });

    testWidgets('Tela de Regras do The Mind exibe regras e galeria de cartas',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: NoirTheme.buildTheme(),
          home: const TheMindRulesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Regras do The Mind (PT-BR)'), findsOneWidget);
      expect(find.textContaining('COMUNICAÇÃO ZERO'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Nível 1'), 250);
      expect(find.text('Nível 1'), findsOneWidget);
    });
  });
}
