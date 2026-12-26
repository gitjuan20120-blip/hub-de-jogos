import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:detetive_forense/games/uno/data/uno_catalog.dart';
import 'package:detetive_forense/games/uno/engine/uno_engine.dart';
import 'package:detetive_forense/games/uno/models/uno_models.dart';
import 'package:detetive_forense/games/uno/network/uno_host_server.dart';
import 'package:detetive_forense/games/uno/network/uno_session_controller.dart';
import 'package:detetive_forense/games/uno/ui/screens/uno_game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

UnoState _createUnoGame(
  UnoEngine engine,
  int playerCount, {
  bool allowStacking = false,
  int? forceStartIndex,
}) {
  var state = engine.createLobby(
    roomCode: 'UNO1',
    roomName: 'Mesa UNO Teste',
    hostIp: '192.168.0.10',
    hostPort: 4548,
    connectionType: NetworkConnectionType.wifi,
    targetPlayerCount: playerCount,
    allowStacking: allowStacking,
    hostId: 'p1',
    hostName: 'Jogador 1',
  );
  for (int i = 2; i <= playerCount; i++) {
    state = engine.addPlayer(state, playerId: 'p$i', name: 'Jogador $i').state;
  }
  return engine.startGame(state, forceStartIndex: forceStartIndex).state;
}

void main() {
  group('UNO • Integridade dos Assets e Baralho Oficial de 108 Cartas', () {
    test('Todos os assets do UNO (ícone, verso e 54 faces) existem no disco', () {
      final paths = UnoCatalog.allAssetPaths();
      // 1 hub icon + 1 verso + 2 coringas + (4 cores * 13 cartas = 52) = 56 paths
      expect(paths.length, 56);
      for (final path in paths) {
        expect(File(path).existsSync(), isTrue, reason: 'Arquivo ausente: $path');
      }
    });

    test('Baralho oficial possui exatamente 108 cartas com distribuição oficial', () {
      final deck = UnoCatalog.buildOfficial108Deck();
      expect(deck.length, 108);

      for (final color in UnoColorX.playableColors) {
        final ofColor = deck.where((c) => c.color == color).toList();
        expect(ofColor.length, 25, reason: 'Cor ${color.name} deve ter 25 cartas');
        expect(ofColor.where((c) => c.value == UnoValue.n0).length, 1);
        for (final v in [
          UnoValue.n1,
          UnoValue.n2,
          UnoValue.n3,
          UnoValue.n4,
          UnoValue.n5,
          UnoValue.n6,
          UnoValue.n7,
          UnoValue.n8,
          UnoValue.n9,
          UnoValue.bloqueio,
          UnoValue.reverter,
          UnoValue.mais2,
        ]) {
          expect(ofColor.where((c) => c.value == v).length, 2);
        }
      }

      expect(deck.where((c) => c.value == UnoValue.coringa).length, 4);
      expect(deck.where((c) => c.value == UnoValue.coringaMais4).length, 4);
    });

    test('Distribui 7 cartas para cada jogador e abre com 1 carta numérica', () {
      final engine = UnoEngine(random: Random(7));
      final s = _createUnoGame(engine, 4, forceStartIndex: 0);

      expect(s.phase, UnoPhase.playing);
      expect(s.topDiscardCard, isNotNull);
      expect(s.topDiscardCard!.value.isNumber, isTrue);
      expect(s.topDiscardCard!.value.isWild, isFalse);
      expect(s.activeColor, s.topDiscardCard!.color);
      for (final p in s.players) {
        expect(p.hand.length, 7);
      }
      // 108 - (4 * 7) - 1 = 79 cartas no monte
      expect(s.drawPile.length, 79);
      expect(s.drawPileCount, 79);
    });
  });

  group('UNO • Regras Oficiais das Cartas Especiais e Empilhamento', () {
    test('Bloqueio pula o próximo jogador; Reverter inverte sentido em 3+ e pula em 2 jogadores', () {
      final engine = UnoEngine(random: Random(11));

      // 3 jogadores: Bloqueio e Reverter
      var s3 = _createUnoGame(engine, 3, forceStartIndex: 0);
      const topRed5 = UnoCard(id: 'top', color: UnoColor.vermelho, value: UnoValue.n5);
      const redSkip = UnoCard(id: 'sk', color: UnoColor.vermelho, value: UnoValue.bloqueio);
      const redRev = UnoCard(id: 'rv', color: UnoColor.vermelho, value: UnoValue.reverter);
      const blue1 = UnoCard(id: 'b1', color: UnoColor.azul, value: UnoValue.n1);
      const red2 = UnoCard(id: 'r2', color: UnoColor.vermelho, value: UnoValue.n2);

      s3 = s3.copyWith(
        activeColor: UnoColor.vermelho,
        topDiscardCard: topRed5,
        discardPile: [topRed5],
        players: [
          s3.players[0].copyWith(hand: [redSkip, blue1]),
          s3.players[1].copyWith(hand: [red2, blue1]),
          s3.players[2].copyWith(hand: [redRev, blue1]),
        ],
      );

      // p1 joga Bloqueio -> pula p2 -> vez de p3
      s3 = engine.playCard(s3, playerId: 'p1', cardId: 'sk').state;
      expect(s3.currentTurnPlayer!.id, 'p3');

      // p3 joga Reverter -> direção vira -1 -> próximo após p3 no anti-horário é p2!
      s3 = engine.playCard(s3, playerId: 'p3', cardId: 'rv').state;
      expect(s3.direction, -1);
      expect(s3.currentTurnPlayer!.id, 'p2');

      // 2 jogadores: Reverter funciona como Bloqueio (jogador joga novamente!)
      var s2 = _createUnoGame(engine, 2, forceStartIndex: 0);
      s2 = s2.copyWith(
        activeColor: UnoColor.vermelho,
        topDiscardCard: topRed5,
        discardPile: [topRed5],
        players: [
          s2.players[0].copyWith(hand: [redRev, red2]),
          s2.players[1].copyWith(hand: [blue1, red2]),
        ],
      );
      s2 = engine.playCard(s2, playerId: 'p1', cardId: 'rv').state;
      expect(s2.currentTurnPlayer!.id, 'p1');
    });

    test('+2 e Coringa +4 no modo clássico fazem o próximo comprar e perder a vez', () {
      final engine = UnoEngine(random: Random(13));
      var s = _createUnoGame(engine, 3, allowStacking: false, forceStartIndex: 0);

      const topBlue3 = UnoCard(id: 'top', color: UnoColor.azul, value: UnoValue.n3);
      const bluePlus2 = UnoCard(id: 'p2c', color: UnoColor.azul, value: UnoValue.mais2);
      const wild4 = UnoCard(id: 'w4', color: UnoColor.coringa, value: UnoValue.coringaMais4);
      const dummy = UnoCard(id: 'd1', color: UnoColor.verde, value: UnoValue.n9);

      s = s.copyWith(
        activeColor: UnoColor.azul,
        topDiscardCard: topBlue3,
        discardPile: [topBlue3],
        players: [
          s.players[0].copyWith(hand: [bluePlus2, dummy]),
          s.players[1].copyWith(hand: [dummy, dummy]),
          s.players[2].copyWith(hand: [wild4, dummy]),
        ],
      );

      // p1 joga +2 Azul -> p2 compra 2 (vai de 2 para 4) e perde a vez -> vez de p3!
      s = engine.playCard(s, playerId: 'p1', cardId: 'p2c').state;
      expect(s.playerById('p2')!.hand.length, 4);
      expect(s.currentTurnPlayer!.id, 'p3');

      // p3 tenta jogar Coringa +4 sem escolher cor -> erro!
      final badWild = engine.playCard(s, playerId: 'p3', cardId: 'w4');
      expect(badWild.isOk, isFalse);

      // p3 joga Coringa +4 escolhendo Amarelo -> p1 compra 4 (1 -> 5) e perde a vez -> vez de p2!
      s = engine
          .playCard(s,
              playerId: 'p3',
              cardId: 'w4',
              chosenWildColor: UnoColor.amarelo)
          .state;
      expect(s.activeColor, UnoColor.amarelo);
      expect(s.playerById('p1')!.hand.length, 5);
      expect(s.currentTurnPlayer!.id, 'p2');
    });

    test('Modo empilhamento acumula +2 com +2/+4 e força compra acumulada', () {
      final engine = UnoEngine(random: Random(19));
      var s = _createUnoGame(engine, 3, allowStacking: true, forceStartIndex: 0);

      const topGreen1 = UnoCard(id: 'top', color: UnoColor.verde, value: UnoValue.n1);
      const gPlus2 = UnoCard(id: 'gp2', color: UnoColor.verde, value: UnoValue.mais2);
      const rPlus2 = UnoCard(id: 'rp2', color: UnoColor.vermelho, value: UnoValue.mais2);
      const g7 = UnoCard(id: 'g7', color: UnoColor.verde, value: UnoValue.n7);
      const dummy = UnoCard(id: 'd1', color: UnoColor.amarelo, value: UnoValue.n4);

      s = s.copyWith(
        activeColor: UnoColor.verde,
        topDiscardCard: topGreen1,
        discardPile: [topGreen1],
        players: [
          s.players[0].copyWith(hand: [gPlus2, dummy]),
          s.players[1].copyWith(hand: [rPlus2, g7]),
          s.players[2].copyWith(hand: [g7, dummy]),
        ],
      );

      // p1 joga +2 -> pendingDrawCount = 2, vez de p2
      s = engine.playCard(s, playerId: 'p1', cardId: 'gp2').state;
      expect(s.pendingDrawCount, 2);
      expect(s.currentTurnPlayer!.id, 'p2');

      // p2 não pode jogar carta normal Verde 7 enquanto há +2 acumulado
      expect(engine.playCard(s, playerId: 'p2', cardId: 'g7').isOk, isFalse);

      // p2 empilha +2 Vermelho -> pendingDrawCount = 4, vez de p3
      s = engine.playCard(s, playerId: 'p2', cardId: 'rp2').state;
      expect(s.pendingDrawCount, 4);
      expect(s.currentTurnPlayer!.id, 'p3');

      // p3 não tem +2/+4 e compra as 4 cartas acumuladas -> volta para p1!
      s = engine.drawCard(s, 'p3').state;
      expect(s.pendingDrawCount, 0);
      expect(s.playerById('p3')!.hand.length, 6);
      expect(s.currentTurnPlayer!.id, 'p1');
    });
  });

  group('UNO • Compra, Reembaralhamento, Grito UNO e Vencedor Inicia Próxima', () {
    test('Comprar carta jogável permite jogar ou passar; reembaralha descarte quando monte zera', () {
      final engine = UnoEngine(random: Random(23));
      var s = _createUnoGame(engine, 2, forceStartIndex: 0);

      const topRed8 = UnoCard(id: 't1', color: UnoColor.vermelho, value: UnoValue.n8);
      const oldDiscard = UnoCard(id: 'old', color: UnoColor.vermelho, value: UnoValue.n4);
      const blue2 = UnoCard(id: 'b2', color: UnoColor.azul, value: UnoValue.n2);
      const green9 = UnoCard(id: 'g9', color: UnoColor.verde, value: UnoValue.n9);

      // Monte vazio -> reembaralha oldDiscard (Vermelho 4, que é jogável sobre Vermelho 8!)
      s = s.copyWith(
        activeColor: UnoColor.vermelho,
        topDiscardCard: topRed8,
        discardPile: [oldDiscard, topRed8],
        drawPile: const [],
        drawPileCount: 0,
        players: [
          s.players[0].copyWith(hand: [blue2, green9]),
          s.players[1].copyWith(hand: [blue2, green9]),
        ],
      );

      s = engine.drawCard(s, 'p1').state;
      expect(s.pendingDrawnCardId, 'old');
      expect(s.currentTurnPlayer!.id, 'p1');
      expect(s.playerById('p1')!.hand.length, 3);

      // Jogador escolhe guardar e passar a vez
      s = engine.passAfterDraw(s, 'p1').state;
      expect(s.pendingDrawnCardId, isNull);
      expect(s.currentTurnPlayer!.id, 'p2');
    });

    test('Ao comprar carta, só passa a vez automaticamente se NÃO houver nenhuma carta jogável na mão', () {
      final engine = UnoEngine(random: Random(29));
      var s = _createUnoGame(engine, 2, forceStartIndex: 0);

      const topRed8 = UnoCard(id: 'top', color: UnoColor.vermelho, value: UnoValue.n8);
      const red3 = UnoCard(id: 'r3', color: UnoColor.vermelho, value: UnoValue.n3);
      const blue2 = UnoCard(id: 'b2', color: UnoColor.azul, value: UnoValue.n2);
      const green9 = UnoCard(id: 'g9', color: UnoColor.verde, value: UnoValue.n9);
      const yellow4 = UnoCard(id: 'y4', color: UnoColor.amarelo, value: UnoValue.n4);

      // Caso A: p1 JÁ tem Vermelho 3 na mão e compra Verde 9 (não jogável) -> NÃO passa a vez!
      s = s.copyWith(
        activeColor: UnoColor.vermelho,
        topDiscardCard: topRed8,
        discardPile: [topRed8],
        drawPile: [green9, yellow4],
        drawPileCount: 2,
        players: [
          s.players[0].copyWith(hand: [red3, blue2]),
          s.players[1].copyWith(hand: [blue2, yellow4]),
        ],
      );

      s = engine.drawCard(s, 'p1').state;
      expect(s.currentTurnPlayer!.id, 'p1');
      expect(s.pendingDrawnCardId, 'g9');

      // p1 consegue jogar o Vermelho 3 que já tinha na mão normalmente!
      final playRes = engine.playCard(s, playerId: 'p1', cardId: 'r3');
      expect(playRes.isOk, isTrue);
      s = playRes.state;
      expect(s.currentTurnPlayer!.id, 'p2');

      // Caso B: p2 NÃO tem nenhuma carta Vermelha nem 3, e compra Amarelo 4 -> agora SIM passa a vez!
      s = engine.drawCard(s, 'p2').state;
      expect(s.currentTurnPlayer!.id, 'p1');
      expect(s.pendingDrawnCardId, isNull);
    });

    test('Esquecer de gritar UNO permite penalidade +2; vencer define quem inicia a próxima', () {
      final engine = UnoEngine(random: Random(31));
      var s = _createUnoGame(engine, 3, forceStartIndex: 0);

      const topYellow6 = UnoCard(id: 'top', color: UnoColor.amarelo, value: UnoValue.n6);
      const y1 = UnoCard(id: 'y1', color: UnoColor.amarelo, value: UnoValue.n1);
      const y2 = UnoCard(id: 'y2', color: UnoColor.amarelo, value: UnoValue.n2);
      const b9 = UnoCard(id: 'b9', color: UnoColor.azul, value: UnoValue.n9);

      s = s.copyWith(
        activeColor: UnoColor.amarelo,
        topDiscardCard: topYellow6,
        discardPile: [topYellow6],
        players: [
          s.players[0].copyWith(hand: [y1, b9]),
          s.players[1].copyWith(hand: [y2, y1]),
          s.players[2].copyWith(hand: [b9, b9]),
        ],
      );

      // p1 joga y1 sem gritar UNO -> fica com 1 carta e vulnerável!
      s = engine.playCard(s, playerId: 'p1', cardId: 'y1').state;
      expect(s.vulnerableUnoPlayerId, 'p1');

      // p2 pega p1 sem UNO -> p1 compra +2 cartas (vai para 3) e deixa de ser vulnerável
      s = engine.catchMissedUno(s, 'p2').state;
      expect(s.vulnerableUnoPlayerId, isNull);
      expect(s.playerById('p1')!.hand.length, 3);

      // p2 grita UNO antes de jogar penúltima carta -> não fica vulnerável!
      s = engine.callUno(s, 'p2').state;
      s = engine.playCard(s, playerId: 'p2', cardId: 'y2').state;
      expect(s.vulnerableUnoPlayerId, isNull);
      expect(s.playerById('p2')!.hand.length, 1);

      // Dá a vez de volta para p2 jogar sua última carta e vencer!
      s = s.copyWith(currentTurnIndex: 1);
      s = engine.playCard(s, playerId: 'p2', cardId: 'y1').state;
      expect(s.phase, UnoPhase.gameOver);
      expect(s.winnerId, 'p2');
      expect(s.lastWinnerId, 'p2');

      // Volta ao lobby e inicia próxima partida -> p2 (vencedor) DEVE começar!
      final lobby = engine.resetToLobby(s);
      final nextGame = engine.startGame(lobby).state;
      expect(nextGame.currentTurnPlayer!.id, 'p2');
    });
  });

  group('UNO • Bots e Servidor Wi-Fi (WebSocket + Anti-Vazamento + Zero Eco)', () {
    test('4 Bots jogam uma partida completa de UNO até haver um vencedor', () {
      final engine = UnoEngine(random: Random(88));
      var state = engine.createLobby(
        roomCode: 'BOTS',
        roomName: 'Mesa Bots UNO',
        hostIp: '127.0.0.1',
        hostPort: 4548,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 4,
        allowStacking: false,
        hostId: 'b1',
        hostName: 'Bot UNO 1',
      );
      state = state.copyWith(
        players: [state.players.first.copyWith(isBot: true)],
      );
      for (int i = 2; i <= 4; i++) {
        state = engine
            .addPlayer(state, playerId: 'b$i', name: 'Bot UNO $i', isBot: true)
            .state;
      }
      state = engine.startGame(state).state;

      int steps = 0;
      while (state.phase != UnoPhase.gameOver && steps < 1000) {
        final next = engine.stepBotIfNeeded(state);
        expect(next, isNotNull, reason: 'Bot travou no passo $steps');
        state = next!;
        steps++;
      }

      expect(state.phase, UnoPhase.gameOver);
      expect(state.winnerId, isNotNull);
      expect(state.playerById(state.winnerId)!.hand, isEmpty);
    });

    test('Servidor Wi-Fi conecta 3 jogadores, oculta mãos alheias e bloqueia eco WebRTC', () async {
      final server = UnoHostServer();
      final info = await server.start(
        roomName: 'UNO Wi-Fi Teste',
        hostId: 'h1',
        hostName: 'Anfitrião',
        targetPlayerCount: 4,
        allowStacking: false,
        port: 0,
      );

      final states = <String, UnoState>{};
      final receivedSelfEcho = <String>[];
      final sockets = <String, WebSocket>{};

      Future<void> join(String id, String name) async {
        final ws = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
        sockets[id] = ws;
        ws.listen((raw) {
          final msg = jsonDecode(raw as String) as Map<String, dynamic>;
          if (msg['type'] == 'state') {
            states[id] =
                UnoState.fromJson(msg['state'] as Map<String, dynamic>);
          } else if (msg['type'] == 'rtc_offer' && msg['from'] == id) {
            receivedSelfEcho.add(id);
          }
        });
        ws.add(jsonEncode({'type': 'join', 'playerId': id, 'name': name}));
      }

      await join('h1', 'Anfitrião');
      await join('p2', 'Ana');
      await join('p3', 'Carlos');
      await Future<void>.delayed(const Duration(milliseconds: 220));

      expect(states['h1']?.players.length, 3);

      // Tenta enviar rtc_offer para si mesmo -> servidor DEVE ignorar (zero retorno!)
      sockets['h1']!
          .add(jsonEncode({'type': 'rtc_offer', 'to': 'h1', 'sdp': 'x'}));
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(receivedSelfEcho, isEmpty);

      // Inicia partida -> p2 vê apenas suas 7 cartas; mão de p3 vem oculta com handCount == 7
      sockets['h1']!.add(jsonEncode({'type': 'start_game'}));
      await Future<void>.delayed(const Duration(milliseconds: 220));

      final p2View = states['p2']!;
      expect(p2View.phase, UnoPhase.playing);
      expect(p2View.playerById('p2')!.hand.length, 7);
      expect(p2View.playerById('p3')!.hand, isEmpty);
      expect(p2View.playerById('p3')!.cardCount, 7);

      for (final ws in sockets.values) {
        await ws.close();
      }
      await server.stop();
    });

    testWidgets(
        'Mão com muitas cartas permite apertar e arrastar com mouse/toque em rolagem invisível',
        (WidgetTester tester) async {
      final engine = UnoEngine(random: Random(5));
      var state = _createUnoGame(engine, 2, forceStartIndex: 0);
      final bigHand = UnoCatalog.buildOfficial108Deck().take(18).toList();
      state = state.copyWith(
        players: [
          state.players[0].copyWith(hand: bigHand, handCount: bigHand.length),
          state.players[1],
        ],
      );

      final fake = _TestUnoSessionController(state, 'p1');
      addTearDown(fake.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: UnoGameScreen(controller: fake),
        ),
      );
      await tester.pump();

      final listFinder = find.byKey(const Key('uno_hand_scroll_view'));
      expect(listFinder, findsOneWidget);
      expect(find.byType(Scrollbar), findsNothing);

      final listView = tester.widget<ListView>(listFinder);
      final scrollController = listView.controller!;
      expect(scrollController.offset, 0.0);
      expect(scrollController.position.maxScrollExtent, greaterThan(400));

      // Simula apertar e arrastar com o MOUSE (PointerDeviceKind.mouse) em múltiplos passos reais
      final center = tester.getCenter(listFinder);
      final gesture = await tester.startGesture(
        center,
        kind: PointerDeviceKind.mouse,
      );
      for (int i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(-36, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 250));

      expect(scrollController.offset, greaterThan(200));
    });

    testWidgets(
        'Diálogo de escolha de cor no Coringa exibe todos os nomes em uma única linha sem quebra',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final engine = UnoEngine(random: Random(4));
      var state = _createUnoGame(engine, 2, forceStartIndex: 0);
      const wild = UnoCard(
        id: 'w1',
        color: UnoColor.coringa,
        value: UnoValue.coringa,
      );
      state = state.copyWith(
        players: [
          state.players[0].copyWith(hand: [wild], handCount: 1),
          state.players[1],
        ],
      );

      final fake = _TestUnoSessionController(state, 'p1');
      addTearDown(fake.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: UnoGameScreen(controller: fake),
        ),
      );
      await tester.pump();

      // Toca na carta Coringa na mão para abrir o diálogo de cores
      await tester.tap(find.byType(Image).last);
      await tester.pump(const Duration(milliseconds: 250));

      final dialogFinder = find.byType(AlertDialog);
      expect(dialogFinder, findsOneWidget);
      for (final label in ['VERMELHO', 'AZUL', 'VERDE', 'AMARELO']) {
        final textFinder = find.descendant(
          of: dialogFinder,
          matching: find.text(label),
        );
        expect(textFinder, findsOneWidget);
        final textWidget = tester.widget<Text>(textFinder);
        expect(textWidget.maxLines, 1);
        expect(textWidget.softWrap, isFalse);
      }
    });
  });
}

class _TestUnoSessionController extends UnoSessionController {
  final UnoState _mockState;
  final String _mockSelfId;

  _TestUnoSessionController(this._mockState, this._mockSelfId);

  @override
  UnoState? get state => _mockState;

  @override
  String get selfId => _mockSelfId;

  @override
  UnoPlayer? get selfPlayer => _mockState.playerById(_mockSelfId);

  @override
  bool canPlayCard(UnoCard card) => UnoEngine().canPlayCard(_mockState, card);
}
