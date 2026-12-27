import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:detetive_forense/games/fishing/data/fishing_catalog.dart';
import 'package:detetive_forense/games/fishing/engine/fishing_engine.dart';
import 'package:detetive_forense/games/fishing/models/fishing_models.dart';
import 'package:detetive_forense/games/fishing/network/fishing_host_server.dart';
import 'package:detetive_forense/games/fishing/network/fishing_session_controller.dart';
import 'package:detetive_forense/games/fishing/ui/screens/fishing_game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

FishingState _createFishingGame(
  FishingEngine engine,
  int playerCount, {
  int? forceStartIndex,
}) {
  var state = engine.createLobby(
    roomCode: 'FISH',
    roomName: 'Mesa Fishing Teste',
    hostIp: '192.168.0.10',
    hostPort: 4549,
    connectionType: NetworkConnectionType.wifi,
    targetPlayerCount: playerCount,
    hostId: 'p1',
    hostName: 'Pescador 1',
  );
  for (int i = 2; i <= playerCount; i++) {
    state = engine.addPlayer(state, playerId: 'p$i', name: 'Pescador $i').state;
  }
  return engine.startGame(state, forceStartIndex: forceStartIndex).state;
}

FishingCard _card(String id) {
  return FishingCatalog.buildAll100Cards().firstWhere((c) => c.id == id);
}

void main() {
  group('Fishing • Integridade dos Assets, Ícone do APK e Baralho de 100 Cartas', () {
    test('Ícone do aplicativo (Windows/macOS/Android/iOS/Hub) e todos os 115+ assets do Fishing existem no disco', () {
      expect(File('assets/hub/app_icon_hub.png').existsSync(), isTrue);
      expect(File('windows/runner/resources/app_icon.ico').existsSync(), isTrue);
      expect(File('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png').existsSync(), isTrue);
      expect(File('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png').existsSync(), isTrue);
      expect(File('android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml').existsSync(), isTrue);

      for (final path in FishingCatalog.allAssetPaths()) {
        expect(File(path).existsSync(), isTrue, reason: 'Arquivo ausente: $path');
      }
    });

    test('Baralho oficial tem exatamente 100 cartas e Ocean Stack respeita ordem 1★ → 5★', () {
      final all = FishingCatalog.buildAll100Cards();
      expect(all.length, 100);
      expect(all.where((c) => c.stars == 0).length, 40);
      expect(all.where((c) => c.stars == 1).length, 12);
      expect(all.where((c) => c.stars == 2).length, 9);
      expect(all.where((c) => c.stars == 3).length, 12);
      expect(all.where((c) => c.stars == 4).length, 12);
      expect(all.where((c) => c.stars == 5).length, 15);

      final ocean = FishingCatalog.buildTieredOceanStack(Random(42));
      expect(ocean.length, 60);
      for (int i = 1; i < ocean.length; i++) {
        expect(ocean[i].stars, greaterThanOrEqualTo(ocean[i - 1].stars));
      }
    });

    test('Setup filtra corretamente baralho inicial e tamanhos de mão (3, 4 e 5 jogadores)', () {
      expect(FishingCatalog.buildStartingDeck(3).length, 30);
      expect(FishingCatalog.buildStartingDeck(4).length, 36);
      expect(FishingCatalog.buildStartingDeck(5).length, 40);

      // 3 jogadores: sem 1, sem 2, sem 3 azul (caranguejo) e sem 3 vermelho (polvo)
      final d3 = FishingCatalog.buildStartingDeck(3);
      expect(d3.any((c) => c.value == 1 || c.value == 2), isFalse);
      expect(d3.any((c) => c.id == 'caranguejo_03' || c.id == 'polvo_03'), isFalse);
      expect(d3.any((c) => c.id == 'cavalo_marinho_03'), isTrue);
      expect(d3.any((c) => c.id == 'gaivota_03'), isTrue);

      // Tabelas oficiais das folhas de referência (rodadas 1 a 8)
      expect(
        [for (int r = 1; r <= 8; r++) FishingEngine.handSizeForRound(3, r)],
        [10, 10, 11, 11, 12, 12, 13, 13],
      );
      expect(
        [for (int r = 1; r <= 8; r++) FishingEngine.handSizeForRound(4, r)],
        [9, 9, 10, 10, 11, 11, 12, 12],
      );
      expect(
        [for (int r = 1; r <= 8; r++) FishingEngine.handSizeForRound(5, r)],
        [8, 8, 9, 9, 10, 10, 11, 11],
      );
    });
  });

  group('Fishing • Validação de Vazas, Trunfos, Carta 0 e Todas as 7 Boias', () {
    test('Obriga seguir naipe, libera Boia a qualquer momento e Trunfo Verde vence cor comum', () {
      final engine = FishingEngine(random: Random(10));
      var s = _createFishingGame(engine, 3, forceStartIndex: 0);

      s = s.copyWith(
        players: [
          s.players[0].copyWith(hand: [_card('caranguejo_07'), _card('polvo_05')]),
          s.players[1].copyWith(hand: [
            _card('caranguejo_04'),
            _card('polvo_10'),
            _card('boia_minus_3_a'),
          ]),
          s.players[2].copyWith(hand: [_card('peixe_02'), _card('polvo_09')]),
        ],
      );

      // p1 puxa Azul 7
      s = engine.playCard(s, playerId: 'p1', cardId: 'caranguejo_07').state;
      expect(s.currentTrick!.ledColor, FishingSuit.caranguejo);

      // p2 TEM Azul 4 -> tentar descartar Vermelho 10 deve ser BLOQUEADO!
      final illegal = engine.playCard(s, playerId: 'p2', cardId: 'polvo_10');
      expect(illegal.isOk, isFalse);

      // Mas p2 PODE jogar uma Boia (-3) mesmo tendo Azul 4!
      final buoyPlay = engine.playCard(s, playerId: 'p2', cardId: 'boia_minus_3_a');
      expect(buoyPlay.isOk, isTrue);
      s = buoyPlay.state;

      // p3 não tem Azul -> joga Trunfo Verde 2 -> p3 vence a vaza e leva as 3 cartas (incluindo -3)!
      s = engine.playCard(s, playerId: 'p3', cardId: 'peixe_02').state;
      expect(s.playerById('p3')!.fisherNet.length, 3);
      // Penalidade imediata de -3 pontos aplicada na hora!
      expect(s.playerById('p3')!.score, -3);
      // p3 inicia próxima vaza
      expect(s.currentTrick!.leadPlayerId, 'p3');
    });

    test('Boia 5★ captura todas as outras cartas e carta 0 jogada depois captura a própria Boia 5★', () {
      final engine = FishingEngine(random: Random(15));
      var s = _createFishingGame(engine, 3, forceStartIndex: 0);

      s = s.copyWith(
        players: [
          s.players[0].copyWith(hand: [_card('caranguejo_10'), _card('polvo_04')]),
          s.players[1].copyWith(hand: [_card('boia_catch_all'), _card('polvo_05')]),
          s.players[2].copyWith(hand: [_card('caranguejo_00'), _card('polvo_06')]),
        ],
      );

      // p1 joga Azul 10, p2 joga Boia 5★, p3 joga Azul 0
      s = engine.playCard(s, playerId: 'p1', cardId: 'caranguejo_10').state;
      s = engine.playCard(s, playerId: 'p2', cardId: 'boia_catch_all').state;
      s = engine.playCard(s, playerId: 'p3', cardId: 'caranguejo_00').state;

      // Boia 5★ foi jogada antes do 0 -> p2 já capturou Azul 10 e Azul 0 (2 cartas),
      // e agora pausa em waitingZeroChoice para p3 escolher a própria Boia 5★!
      expect(s.phase, FishingPhase.waitingZeroChoice);
      expect(s.playerById('p2')!.fisherNet.length, 2);
      expect(s.currentTrick!.remainingCards.map((c) => c.id), ['boia_catch_all']);

      // p3 captura a Boia 5★!
      s = engine
          .chooseZeroCapture(s, playerId: 'p3', cardId: 'boia_catch_all')
          .state;
      expect(s.phase, FishingPhase.trickPlay);
      expect(s.playerById('p3')!.fisherNet.length, 1);
      // Mesmo sem capturar cartas, p1 (maior carta: Azul 10) inicia a próxima vaza! (`regras5.png`)
      expect(s.playerById('p1')!.fisherNet.length, 0);
      expect(s.currentTrick!.leadPlayerId, 'p1');
    });

    test('Boias de próxima vaza: Definir Cor, Jogar 1º, Menor Carta Vence e Passar 1 à esquerda', () {
      final engine = FishingEngine(random: Random(21));
      var s = _createFishingGame(engine, 3, forceStartIndex: 0);

      s = s.copyWith(
        players: [
          s.players[0].copyWith(hand: [_card('boia_call_color'), _card('polvo_08'), _card('caranguejo_04')]),
          s.players[1].copyWith(hand: [_card('boia_lowest_wins'), _card('polvo_03'), _card('caranguejo_09')]),
          s.players[2].copyWith(hand: [_card('boia_pass_left'), _card('polvo_06'), _card('caranguejo_05')]),
        ],
      );

      // Todos jogam Boias na vaza 1 (1ª Boia vence -> p1 vence vaza 1)
      s = engine.playCard(s, playerId: 'p1', cardId: 'boia_call_color').state;
      s = engine.playCard(s, playerId: 'p2', cardId: 'boia_lowest_wins').state;
      s = engine.playCard(s, playerId: 'p3', cardId: 'boia_pass_left').state;

      // 1) Pausa em waitingCallColor para p1 escolher a cor da próxima vaza (Vermelho/Polvo)
      expect(s.phase, FishingPhase.waitingCallColor);
      s = engine
          .chooseNextTrickColor(s, playerId: 'p1', color: FishingSuit.polvo)
          .state;

      // 2) Pausa em passCardLeft aguardando todos simultaneamente!
      expect(s.phase, FishingPhase.passCardLeft);
      s = engine.submitPassCardLeft(s, playerId: 'p1', cardId: 'caranguejo_04').state;
      expect(s.phase, FishingPhase.passCardLeft); // ainda faltam p2 e p3
      s = engine.submitPassCardLeft(s, playerId: 'p2', cardId: 'caranguejo_09').state;
      s = engine.submitPassCardLeft(s, playerId: 'p3', cardId: 'caranguejo_05').state;

      // Troca concluída! p1 recebeu caranguejo_05 de p3, p2 recebeu caranguejo_04 de p1, p3 recebeu caranguejo_09 de p2!
      expect(s.phase, FishingPhase.trickPlay);
      expect(s.playerById('p1')!.hand.any((c) => c.id == 'caranguejo_05'), isTrue);
      expect(s.playerById('p2')!.hand.any((c) => c.id == 'caranguejo_04'), isTrue);
      expect(s.playerById('p3')!.hand.any((c) => c.id == 'caranguejo_09'), isTrue);

      // Próxima vaza tem Cor Obrigatória = Polvo (Vermelho) e Menor Carta Vence!
      expect(s.currentTrick!.modifiersForThisTrick.forcedColor, FishingSuit.polvo);
      expect(s.currentTrick!.modifiersForThisTrick.lowestWins, isTrue);

      // Mesmo sendo o 1º a jogar, p1 TEM Polvo 8 e NÃO pode abrir com Azul 5!
      expect(
        engine.playCard(s, playerId: 'p1', cardId: 'caranguejo_05').isOk,
        isFalse,
      );

      // p1 joga Polvo 8, p2 joga Polvo 3, p3 joga Polvo 6 -> como lowestWins == true, p2 (Polvo 3) vence!
      s = engine.playCard(s, playerId: 'p1', cardId: 'polvo_08').state;
      s = engine.playCard(s, playerId: 'p2', cardId: 'polvo_03').state;
      s = engine.playCard(s, playerId: 'p3', cardId: 'polvo_06').state;
      expect(s.currentTrick!.leadPlayerId, 'p2');
    });

    test('Pesca Predatória (Overfishing) encerra o jogo imediatamente se o Oceano não bastar', () {
      final engine = FishingEngine(random: Random(33));
      var s = _createFishingGame(engine, 3, forceStartIndex: 0);

      // Última vaza da Rodada 1 com apenas 1 carta na mão de cada e Ocean Stack quase vazio (1 carta)
      s = s.copyWith(
        oceanStack: [_card('peixe_01')],
        oceanStackCount: 1,
        players: [
          s.players[0].copyWith(hand: [_card('caranguejo_10')], fisherNet: const [], boatStock: const []),
          s.players[1].copyWith(hand: [_card('caranguejo_05')], fisherNet: const [], boatStock: const []),
          s.players[2].copyWith(hand: [_card('caranguejo_04')], fisherNet: const [], boatStock: const []),
        ],
      );

      s = engine.playCard(s, playerId: 'p1', cardId: 'caranguejo_10').state;
      s = engine.playCard(s, playerId: 'p2', cardId: 'caranguejo_05').state;
      s = engine.playCard(s, playerId: 'p3', cardId: 'caranguejo_04').state;

      expect(s.phase, FishingPhase.gameOver);
      expect(s.overfishingEnded, isTrue);
      expect(s.winnerIds, ['p1']);
      expect(s.playerById('p1')!.score, 3);
    });

    test('Transição de rodada pausa em refillHands exigindo clique manual no Barco e no Oceano', () {
      final engine = FishingEngine(random: Random(44));
      var s = _createFishingGame(engine, 3, forceStartIndex: 0);

      // Última vaza da Rodada 1: p1 ganha 3 cartas (Barco=3, falta 7 do Oceano),
      // p2 e p3 ganham 0 cartas (Barco=0, faltam 10 do Oceano cada).
      s = s.copyWith(
        players: [
          s.players[0].copyWith(hand: [_card('caranguejo_10')], fisherNet: const [], boatStock: const []),
          s.players[1].copyWith(hand: [_card('caranguejo_05')], fisherNet: const [], boatStock: const []),
          s.players[2].copyWith(hand: [_card('caranguejo_04')], fisherNet: const [], boatStock: const []),
        ],
      );

      s = engine.playCard(s, playerId: 'p1', cardId: 'caranguejo_10').state;
      s = engine.playCard(s, playerId: 'p2', cardId: 'caranguejo_05').state;
      s = engine.playCard(s, playerId: 'p3', cardId: 'caranguejo_04').state;

      // Deve pausar em refillHands para a Rodada 2 (10 cartas cada)!
      expect(s.phase, FishingPhase.refillHands);
      expect(s.round, 2);
      expect(s.boatDrawNeededFor('p1'), 3);
      expect(s.oceanDrawNeededFor('p1'), 7);
      expect(s.oceanDrawNeededFor('p2'), 10);
      expect(s.oceanDrawNeededFor('p3'), 10);
      // Ordem oficial do Oceano: maior déficit primeiro (p2 jogou antes de p3 -> p2, p3, p1)!
      expect(s.oceanRefillQueue, ['p2', 'p3', 'p1']);

      // p1 não pode comprar do Oceano antes do Barco nem fora da ordem!
      expect(engine.drawFromOcean(s, 'p1').isOk, isFalse);

      // p1 clica no seu Barco -> recebe 3 cartas
      s = engine.drawFromBoat(s, 'p1').state;
      expect(s.playerById('p1')!.hand.length, 3);
      expect(s.boatDrawNeededFor('p1'), 0);

      // p2 e p3 clicam no Oceano na ordem oficial -> depois p1 completa 10 cartas!
      s = engine.drawFromOcean(s, 'p2').state;
      expect(s.playerById('p2')!.hand.length, 10);
      s = engine.drawFromOcean(s, 'p3').state;
      expect(s.playerById('p3')!.hand.length, 10);
      s = engine.drawFromOcean(s, 'p1').state;
      expect(s.playerById('p1')!.hand.length, 10);

      // Todos completaram -> entra automaticamente na 1ª vaza da Rodada 2!
      expect(s.phase, FishingPhase.trickPlay);
      expect(s.currentTrick!.trickNumber, 1);
    });
  });

  group('Fishing • Simulação Completa (8 Rodadas), Rede Wi-Fi e Rolagem Invisível', () {
    test('4 Bots jogam uma partida completa de 8 rodadas até GAME_OVER sem travar', () {
      final engine = FishingEngine(random: Random(77));
      var state = engine.createLobby(
        roomCode: 'BOTS',
        roomName: 'Mesa Bots Fishing',
        hostIp: '127.0.0.1',
        hostPort: 4549,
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
      while (state.phase != FishingPhase.gameOver && steps < 1500) {
        final next = engine.stepBotIfNeeded(state);
        expect(next, isNotNull,
            reason: 'Bot travou na fase ${state.phase} rodada ${state.round} passo $steps');
        state = next!;
        steps++;
      }

      expect(state.phase, FishingPhase.gameOver);
      expect(state.winnerIds, isNotEmpty);
      expect(state.round == 8 || state.overfishingEnded, isTrue);
    });

    test('Servidor Wi-Fi protege cartas ocultas e bloqueia eco WebRTC para si mesmo', () async {
      final server = FishingHostServer();
      final info = await server.start(
        roomName: 'Fishing Wi-Fi Teste',
        hostId: 'h1',
        hostName: 'Anfitrião',
        targetPlayerCount: 3,
        port: 0,
      );

      final states = <String, FishingState>{};
      final receivedSelfEcho = <String>[];
      final sockets = <String, WebSocket>{};

      Future<void> join(String id, String name) async {
        final ws = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
        sockets[id] = ws;
        ws.listen((raw) {
          final msg = jsonDecode(raw as String) as Map<String, dynamic>;
          if (msg['type'] == 'state') {
            states[id] =
                FishingState.fromJson(msg['state'] as Map<String, dynamic>);
          } else if (msg['type'] == 'rtc_offer' && msg['from'] == id) {
            receivedSelfEcho.add(id);
          }
        });
        ws.add(jsonEncode({'type': 'join', 'playerId': id, 'name': name}));
      }

      await join('h1', 'Anfitrião');
      await join('p2', 'Marina');
      await join('p3', 'Lucas');
      await Future<void>.delayed(const Duration(milliseconds: 220));

      sockets['h1']!
          .add(jsonEncode({'type': 'rtc_offer', 'to': 'h1', 'sdp': 'x'}));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(receivedSelfEcho, isEmpty);

      sockets['h1']!.add(jsonEncode({'type': 'start_game'}));
      await Future<void>.delayed(const Duration(milliseconds: 220));

      final p2View = states['p2']!;
      expect(p2View.phase, FishingPhase.trickPlay);
      expect(p2View.playerById('p2')!.hand.length, 10);
      expect(p2View.playerById('p3')!.hand, isEmpty);
      expect(p2View.playerById('p3')!.cardCount, 10);
      expect(p2View.oceanStack, isEmpty);
      expect(p2View.oceanStackCount, 60);

      for (final ws in sockets.values) {
        await ws.close();
      }
      await server.stop();
    });

    testWidgets(
        'Mão do Fishing (13 cartas) permite arrastar com mouse em rolagem invisível e exibe botão Regras',
        (WidgetTester tester) async {
      final engine = FishingEngine(random: Random(9));
      var state = _createFishingGame(engine, 3, forceStartIndex: 0);
      final bigHand = FishingCatalog.buildAll100Cards().take(13).toList();
      state = state.copyWith(
        players: [
          state.players[0].copyWith(hand: bigHand, handCount: bigHand.length),
          state.players[1],
          state.players[2],
        ],
      );

      final fake = _TestFishingSessionController(state, 'p1');
      addTearDown(fake.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: FishingGameScreen(controller: fake),
        ),
      );
      await tester.pump();

      expect(find.text('Regras'), findsOneWidget);
      final listFinder = find.byKey(const Key('fishing_hand_scroll_view'));
      expect(listFinder, findsOneWidget);
      expect(find.byType(Scrollbar), findsNothing);

      final listView = tester.widget<ListView>(listFinder);
      final scrollController = listView.controller!;
      expect(scrollController.offset, 0.0);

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
      await tester.pumpAndSettle();

      expect(scrollController.offset, greaterThan(150));
    });
  });
}

class _TestFishingSessionController extends FishingSessionController {
  final FishingState _mockState;
  final String _mockSelfId;

  _TestFishingSessionController(this._mockState, this._mockSelfId);

  @override
  FishingState? get state => _mockState;

  @override
  String get selfId => _mockSelfId;

  @override
  FishingPlayer? get selfPlayer => _mockState.playerById(_mockSelfId);

  @override
  List<FishingCard> get legalCardsForSelf =>
      FishingEngine().legalCardsForPlayer(_mockState, _mockSelfId);
}
