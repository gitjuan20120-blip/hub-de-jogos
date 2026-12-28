import 'dart:convert';

import 'package:detetive_forense/core/network/p2p_mqtt_signaling.dart';
import 'package:detetive_forense/core/network/p2p_online_transport.dart';
import 'package:detetive_forense/core/theme/noir_theme.dart';
import 'package:detetive_forense/games/command_nature/ui/screens/cn_home_screen.dart';
import 'package:detetive_forense/games/coup/ui/screens/coup_home_screen.dart';
import 'package:detetive_forense/games/detetive_forense/network/game_session_controller.dart';
import 'package:detetive_forense/games/detetive_forense/ui/screens/home_screen.dart';
import 'package:detetive_forense/games/fishing/ui/screens/fishing_home_screen.dart';
import 'package:detetive_forense/games/flip7/ui/screens/flip7_home_screen.dart';
import 'package:detetive_forense/games/scout/ui/screens/scout_home_screen.dart';
import 'package:detetive_forense/games/the_mind/ui/screens/the_mind_home_screen.dart';
import 'package:detetive_forense/games/uno/ui/screens/uno_home_screen.dart';
import 'package:detetive_forense/games/unstable_unicorns/ui/screens/uu_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MqttWireCodec (Trystero/MQTT signaling)', () {
    test('codifica e decodifica pacote PUBLISH grande (>4 KB SDP WebRTC)', () {
      const topic = 'hubdejogos/p2p/v1/uno/K7P2';
      final fakeSdp =
          'v=0\r\n${'a=candidate:1 1 udp 2122260223 192.168.0.10 54321 typ host\r\n' * 75}';
      expect(fakeSdp.length, greaterThan(4200));

      final msg = P2pSignalMessage(
        msgId: 'm_sdp_1',
        from: 'peer_client',
        to: 'peer_host',
        type: 'p2p_offer',
        data: {'type': 'offer', 'sdp': fakeSdp},
      );
      final encoded =
          MqttWireCodec.buildPublish(topic, jsonEncode(msg.toJson()));

      final rx = <int>[...encoded];
      final packets = MqttWireCodec.drainPackets(rx);
      expect(packets.length, 1);
      expect(rx, isEmpty);
      expect(packets.first.type, 3);
      expect(packets.first.topic, topic);

      final parsed = P2pSignalMessage.tryParse(packets.first.payload!);
      expect(parsed, isNotNull);
      expect(parsed!.msgId, 'm_sdp_1');
      expect(parsed.from, 'peer_client');
      expect(parsed.to, 'peer_host');
      expect(parsed.type, 'p2p_offer');
      expect(parsed.data['sdp'], fakeSdp);
    });

    test('suporta múltiplos pacotes colados e framing fragmentado byte a byte',
        () {
      const topic = 'hubdejogos/p2p/v1/uno/ABCD';
      final connack = [0x20, 0x02, 0x00, 0x00];
      final suback = [0x90, 0x03, 0x00, 0x01, 0x00];
      final pub1 = MqttWireCodec.buildPublish(
          topic, '{"id":"1","from":"a","type":"p2p_ping","data":{}}');
      final pub2 = MqttWireCodec.buildPublish(topic,
          '{"id":"2","from":"b","type":"p2p_pong","data":{"ok":true}}');
      final pingresp = [0xD0, 0x00];

      final streamBytes = <int>[
        ...connack,
        ...suback,
        ...pub1,
        ...pub2,
        ...pingresp,
      ];

      final rx = <int>[];
      final drained = <MqttDecodedPacket>[];
      for (int i = 0; i < streamBytes.length; i += 7) {
        final end = (i + 7 > streamBytes.length) ? streamBytes.length : i + 7;
        rx.addAll(streamBytes.sublist(i, end));
        drained.addAll(MqttWireCodec.drainPackets(rx));
      }

      expect(rx, isEmpty);
      expect(drained.map((p) => p.type).toList(), [2, 9, 3, 3, 13]);
      expect(P2pSignalMessage.tryParse(drained[2].payload!)?.msgId, '1');
      expect(P2pSignalMessage.tryParse(drained[3].payload!)?.data['ok'], true);
    });

    test('encodeRemainingLength suporta 1, 2 e 3 bytes corretamente', () {
      expect(MqttWireCodec.encodeRemainingLength(0), [0]);
      expect(MqttWireCodec.encodeRemainingLength(127), [127]);
      expect(MqttWireCodec.encodeRemainingLength(128), [0x80, 0x01]);
      expect(MqttWireCodec.encodeRemainingLength(16383), [0xFF, 0x7F]);
      expect(MqttWireCodec.encodeRemainingLength(16384), [0x80, 0x80, 0x01]);
    });
  });

  group('P2pMessageChunker & P2pIceConfig', () {
    test('envia mensagens pequenas sem fragmentar', () {
      final chunker = P2pMessageChunker();
      final small = {'type': 'draw_card', 'playerId': 'p1'};
      final parts = chunker.encode(small);
      expect(parts.length, 1);
      expect(chunker.feed(parts.first), small);
    });

    test('divide e remonta estado grande (>35 KB) mesmo fora de ordem', () {
      final sender = P2pMessageChunker();
      final receiver = P2pMessageChunker();
      final largePayload = {
        'type': 'state',
        'gameId': 'command_nature',
        'cards': List.generate(
          600,
          (i) => {
            'id': 'card_$i',
            'color': 'red',
            'label': 'Carta número $i no baralho completo',
          },
        ),
      };

      final parts = sender.encode(largePayload);
      expect(parts.length, greaterThanOrEqualTo(3));

      Map<String, dynamic>? result;
      for (final p in parts.reversed) {
        final decoded = receiver.feed(p);
        if (decoded != null) result = decoded;
      }

      expect(result, isNotNull);
      expect(result!['gameId'], 'command_nature');
      expect((result['cards'] as List).length, 600);
      expect((result['cards'] as List).last['id'], 'card_599');
    });

    test(
        'P2pIceConfig inclui STUN públicos e injeta TURN opcional quando fornecido',
        () {
      const defaultCfg = P2pIceConfig();
      final defaultList = defaultCfg.toIceServersList();
      expect(defaultList.length, 4);
      expect(defaultList.first['urls'], contains('stun:'));

      const turnCfg = P2pIceConfig(
        turnUrl: 'turn:relay.example.com:3478',
        turnUsername: 'alice',
        turnCredential: 'secret123',
      );
      final withTurn = turnCfg.toIceServersList();
      expect(withTurn.length, 5);
      expect(withTurn.last['urls'], 'turn:relay.example.com:3478');
      expect(withTurn.last['username'], 'alice');
      expect(withTurn.last['credential'], 'secret123');
    });

    test('P2pSignalMessage ignora payloads malformados com segurança', () {
      expect(P2pSignalMessage.tryParse('not json'), isNull);
      expect(P2pSignalMessage.tryParse('[]'), isNull);
      expect(P2pSignalMessage.tryParse('{"id":"1"}'), isNull);
    });
  });

  group('Interface Oficial Online P2P em TODOS os 9 Jogos (390x844)', () {
    Future<void> verifyGameOnlineP2p(
      WidgetTester tester, {
      required Widget home,
      required String expectedTitle,
    }) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: NoirTheme.buildTheme(),
          home: home,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
      expect(find.text('ENTRAR EM SALA (WI-FI)'), findsOneWidget);
      expect(find.text('ONLINE P2P'), findsOneWidget);

      await tester.ensureVisible(find.text('ONLINE P2P'));
      await tester.tap(find.text('ONLINE P2P'));
      await tester.pumpAndSettle();

      expect(find.text('$expectedTitle • Online P2P'), findsOneWidget);
      expect(find.text('Criar Sala P2P'), findsOneWidget);
      expect(find.text('Entrar por Código'), findsOneWidget);
      expect(find.text('CRIAR SALA ONLINE P2P'), findsOneWidget);

      // Troca para aba Entrar por Código
      await tester.tap(find.text('Entrar por Código'));
      await tester.pumpAndSettle();
      expect(find.text('CONECTAR NA SALA P2P'), findsOneWidget);
      expect(find.text('Código da Sala (ex.: K7P2)'), findsOneWidget);
    }

    testWidgets('Deception abre Online P2P sem overflow', (tester) async {
      final ctrl = GameSessionController();
      addTearDown(ctrl.dispose);
      await verifyGameOnlineP2p(
        tester,
        home: HomeScreen(controller: ctrl),
        expectedTitle: 'Deception',
      );
    });

    testWidgets('Coup abre Online P2P sem overflow', (tester) async {
      await verifyGameOnlineP2p(
        tester,
        home: const CoupHomeScreen(),
        expectedTitle: 'Coup',
      );
    });

    testWidgets('UNO abre Online P2P sem overflow', (tester) async {
      await verifyGameOnlineP2p(
        tester,
        home: const UnoHomeScreen(),
        expectedTitle: 'UNO',
      );
    });

    testWidgets('Fishing abre Online P2P sem overflow', (tester) async {
      await verifyGameOnlineP2p(
        tester,
        home: const FishingHomeScreen(),
        expectedTitle: 'Fishing',
      );
    });

    testWidgets('Flip 7 abre Online P2P sem overflow', (tester) async {
      await verifyGameOnlineP2p(
        tester,
        home: const Flip7HomeScreen(),
        expectedTitle: 'Flip 7',
      );
    });

    testWidgets('Scout abre Online P2P sem overflow', (tester) async {
      await verifyGameOnlineP2p(
        tester,
        home: const ScoutHomeScreen(),
        expectedTitle: 'Scout',
      );
    });

    testWidgets('The Mind abre Online P2P sem overflow', (tester) async {
      await verifyGameOnlineP2p(
        tester,
        home: const TheMindHomeScreen(),
        expectedTitle: 'The Mind',
      );
    });

    testWidgets('Unstable Unicorns abre Online P2P sem overflow',
        (tester) async {
      await verifyGameOnlineP2p(
        tester,
        home: const UuHomeScreen(),
        expectedTitle: 'Unstable Unicorns',
      );
    });

    testWidgets('Command of Nature abre Online P2P sem overflow',
        (tester) async {
      await verifyGameOnlineP2p(
        tester,
        home: const CnHomeScreen(),
        expectedTitle: 'Command of Nature',
      );
    });
  });
}
