import 'dart:io';
import 'dart:math';

import 'package:detetive_forense/core/theme/game_atmosphere.dart';
import 'package:detetive_forense/core/widgets/card_clear_delay.dart';
import 'package:detetive_forense/games/coup/engine/coup_engine.dart';
import 'package:detetive_forense/games/coup/models/coup_models.dart';
import 'package:detetive_forense/games/coup/network/coup_session_controller.dart';
import 'package:detetive_forense/games/coup/ui/screens/coup_game_screen.dart';
import 'package:detetive_forense/games/detetive_forense/engine/game_engine.dart';
import 'package:detetive_forense/games/detetive_forense/models/game_models.dart';
import 'package:detetive_forense/games/detetive_forense/network/game_session_controller.dart';
import 'package:detetive_forense/games/detetive_forense/ui/screens/game_screen.dart';
import 'package:detetive_forense/games/fishing/engine/fishing_engine.dart';
import 'package:detetive_forense/games/fishing/models/fishing_models.dart';
import 'package:detetive_forense/games/fishing/network/fishing_session_controller.dart';
import 'package:detetive_forense/games/fishing/ui/screens/fishing_game_screen.dart';
import 'package:detetive_forense/games/flip7/engine/flip7_engine.dart';
import 'package:detetive_forense/games/flip7/models/flip7_models.dart';
import 'package:detetive_forense/games/flip7/network/flip7_session_controller.dart';
import 'package:detetive_forense/games/flip7/ui/screens/flip7_game_screen.dart';
import 'package:detetive_forense/games/the_mind/engine/the_mind_engine.dart';
import 'package:detetive_forense/games/the_mind/models/the_mind_models.dart';
import 'package:detetive_forense/games/the_mind/network/the_mind_session_controller.dart';
import 'package:detetive_forense/games/the_mind/ui/screens/the_mind_game_screen.dart';
import 'package:detetive_forense/games/uno/engine/uno_engine.dart';
import 'package:detetive_forense/games/uno/models/uno_models.dart';
import 'package:detetive_forense/games/uno/network/uno_session_controller.dart';
import 'package:detetive_forense/games/uno/ui/screens/uno_game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestUnoSessionController extends UnoSessionController {
  UnoState? _injectedState;
  String? _injectedSelfId;

  void inject(UnoState state, String selfId) {
    _injectedState = state;
    _injectedSelfId = selfId;
    notifyListeners();
  }

  @override
  UnoState? get state => _injectedState;

  @override
  String? get selfId => _injectedSelfId;

  @override
  UnoPlayer? get selfPlayer => _injectedState?.playerById(_injectedSelfId);

  @override
  bool get isHost => true;
}

class _TestDeceptionController extends GameSessionController {
  GameState? _injectedState;
  String? _injectedSelfId;

  void inject(GameState state, String selfId) {
    _injectedState = state;
    _injectedSelfId = selfId;
    notifyListeners();
  }

  @override
  GameState? get state => _injectedState;

  @override
  String? get selfId => _injectedSelfId;

  @override
  PlayerState? get selfPlayer => _injectedState?.playerById(_injectedSelfId);

  @override
  bool get isHost => true;
}

class _TestFishingController extends FishingSessionController {
  FishingState? _injectedState;
  String? _injectedSelfId;

  void inject(FishingState state, String selfId) {
    _injectedState = state;
    _injectedSelfId = selfId;
    notifyListeners();
  }

  @override
  FishingState? get state => _injectedState;

  @override
  String? get selfId => _injectedSelfId;

  @override
  FishingPlayer? get selfPlayer => _injectedState?.playerById(_injectedSelfId);

  @override
  bool get isHost => true;
}

class _TestTheMindController extends TheMindSessionController {
  TheMindState? _injectedState;
  String? _injectedSelfId;

  void inject(TheMindState state, String selfId) {
    _injectedState = state;
    _injectedSelfId = selfId;
    notifyListeners();
  }

  @override
  TheMindState? get state => _injectedState;

  @override
  String? get selfId => _injectedSelfId;

  @override
  TheMindPlayer? get selfPlayer => _injectedState?.playerById(_injectedSelfId);

  @override
  bool get isHost => true;
}

class _TestCoupController extends CoupSessionController {
  CoupState? _injectedState;
  String? _injectedSelfId;

  void inject(CoupState state, String selfId) {
    _injectedState = state;
    _injectedSelfId = selfId;
    notifyListeners();
  }

  @override
  CoupState? get state => _injectedState;

  @override
  String? get selfId => _injectedSelfId;

  @override
  CoupPlayer? get selfPlayer => _injectedState?.playerById(_injectedSelfId);

  @override
  bool get isHost => true;
}

class _TestFlip7Controller extends Flip7SessionController {
  Flip7State? _injectedState;
  String? _injectedSelfId;

  void inject(Flip7State state, String selfId) {
    _injectedState = state;
    _injectedSelfId = selfId;
    notifyListeners();
  }

  @override
  Flip7State? get state => _injectedState;

  @override
  String? get selfId => _injectedSelfId;

  @override
  Flip7Player? get selfPlayer => _injectedState?.playerById(_injectedSelfId);

  @override
  bool get isHost => true;
}

void main() {
  test('Todos os 9 jogos possuem identidade visual e arte de ambiente exclusiva',
      () {
    expect(GameVisualIdentity.values.length, 9);

    final assets = <String>{};
    final tags = <String>{};
    for (final id in GameVisualIdentity.values) {
      expect(assets.add(id.backgroundAsset), isTrue,
          reason: 'Asset duplicado: ${id.backgroundAsset}');
      expect(tags.add(id.environmentTag), isTrue,
          reason: 'Tag duplicada: ${id.environmentTag}');
      expect(File(id.backgroundAsset).existsSync(), isTrue,
          reason: 'Arquivo de fundo não encontrado: ${id.backgroundAsset}');

      final theme = id.buildTheme();
      expect(theme.scaffoldBackgroundColor, id.bgBase);
      expect(theme.inputDecorationTheme.filled, isTrue);
      expect(theme.inputDecorationTheme.fillColor, isNotNull);
    }
  });

  testWidgets(
      'UNO renderiza mesa oval e jogadores sentados sem overflow em celular (360x780) e PC (1280x800)',
      (WidgetTester tester) async {
    final engine = UnoEngine(random: Random(42));
    var st = engine.createLobby(
      roomCode: 'UNO1',
      roomName: 'Salão UNO',
      hostIp: '127.0.0.1',
      hostPort: 4549,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: 4,
      allowStacking: true,
      hostId: 'p1',
      hostName: 'Você',
    );
    st = engine.addPlayer(st, playerId: 'b1', name: 'Bot 1', isBot: true).state;
    st = engine.addPlayer(st, playerId: 'b2', name: 'Bot 2', isBot: true).state;
    st = engine.addPlayer(st, playerId: 'b3', name: 'Bot 3', isBot: true).state;
    st = engine.startGame(st).state;

    final controller = _TestUnoSessionController()..inject(st, 'p1');
    addTearDown(controller.dispose);

    for (final size in const [Size(360, 780), Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: UnoGameScreen(controller: controller),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.textContaining('MESA UNO'), findsOneWidget);
      expect(find.byType(GameEnvironmentBackdrop), findsOneWidget);
      expect(find.byKey(const Key('uno_hand_scroll_view')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'Deception renderiza ambiente da Delegacia e Quadro de Evidências sem overflow em celular (390x844) e PC (1280x800)',
      (WidgetTester tester) async {
    final engine = GameEngine(random: Random(42));
    var st = engine.createLobby(
      roomCode: 'DEC1',
      roomName: 'Delegacia Central',
      hostIp: '127.0.0.1',
      hostPort: 4545,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: 5,
      hostId: 'p1',
      hostName: 'Detetive',
    );
    st = engine.addPlayer(st, playerId: 'b1', name: 'Bot 1', isBot: true).state;
    st = engine.addPlayer(st, playerId: 'b2', name: 'Bot 2', isBot: true).state;
    st = engine.addPlayer(st, playerId: 'b3', name: 'Bot 3', isBot: true).state;
    st = engine.addPlayer(st, playerId: 'b4', name: 'Bot 4', isBot: true).state;
    st = engine.startGame(st).state;

    final controller = _TestDeceptionController()..inject(st, 'p1');
    addTearDown(controller.dispose);

    for (final size in const [Size(390, 844), Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: GameScreen(controller: controller),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.textContaining('Delegacia'), findsWidgets);
      expect(find.textContaining('DOSSIÊS DOS SUSPEITOS'), findsOneWidget);
      expect(find.byType(GameEnvironmentBackdrop), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    // Verifica também o Quadro de Evidências da Delegacia isoladamente
    await tester.pumpWidget(
      const MaterialApp(
        home: GameThemeScope(
          identity: GameVisualIdentity.deception,
          child: Scaffold(
            body: PrecinctEvidenceBoardFrame(
              headerTitle: 'QUADRO DE EVIDÊNCIAS • CIENTISTA FORENSE',
              child: Text('Causa da Morte'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(PrecinctEvidenceBoardFrame), findsOneWidget);
    expect(find.text('Causa da Morte'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Fishing retém todas as cartas da vaza concluída na mesa por 2,4s antes de limpar e exibe bandeja personalizada',
      (WidgetTester tester) async {
    final engine = FishingEngine(random: Random(7));
    var st = engine.createLobby(
      roomCode: 'FSH1',
      roomName: 'Mesa Fishing',
      hostIp: '127.0.0.1',
      hostPort: 4549,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: 3,
      hostId: 'p1',
      hostName: 'Capitão',
    );
    st = engine.addPlayer(st, playerId: 'b2', name: 'Bot 2', isBot: true).state;
    st = engine.addPlayer(st, playerId: 'b3', name: 'Bot 3', isBot: true).state;
    st = engine.startGame(st).state;

    final controller = _TestFishingController()..inject(st, 'p1');
    addTearDown(controller.dispose);

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: FishingGameScreen(controller: controller)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ThemedPlayerHandTray), findsOneWidget);

    // Todos os 3 jogadores jogam a vaza #1 até concluir!
    for (int i = 0; i < 3; i++) {
      final cur = st.currentTurnPlayer!;
      final legal = engine.legalCardsForPlayer(st, cur.id);
      st = engine.playCard(st, playerId: cur.id, cardId: legal.first.id).state;
      controller.inject(st, 'p1');
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Engine guardou a vaza completa e a tela está segurando as cartas visíveis silenciosamente (sem barra de tempo) com 🏆 VENCEU!
    expect(st.completedTrickSeq, 1);
    expect(st.lastCompletedTrick, isNotNull);
    expect(st.lastCompletedTrick!.plays.length, 3);
    expect(find.byType(CardClearHoldPill), findsNothing);
    expect(find.text('🏆 VENCEU'), findsOneWidget);

    // Após os 2,4s do delay, o hold limpa automaticamente e dispara o voo das cartas para o vencedor!
    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.text('🏆 VENCEU'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'The Mind renderiza cartas direto sobre a mesa (sem caixa extra) com bandeja cósmica personalizada e delay ao fim do nível',
      (WidgetTester tester) async {
    final engine = TheMindEngine(random: Random(9));
    var st = engine.createLobby(
      roomCode: 'MND1',
      roomName: 'Sincronia',
      hostIp: '127.0.0.1',
      hostPort: 4552,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: 2,
      hostId: 'p1',
      hostName: 'Mente 1',
    );
    st = engine.addPlayer(st, playerId: 'b2', name: 'Mente 2', isBot: true).state;
    st = engine.startGame(st).state;
    st = engine.setReady(st, 'p1').state;
    st = engine.setReady(st, 'b2').state;

    final controller = _TestTheMindController()..inject(st, 'p1');
    addTearDown(controller.dispose);

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: TheMindGameScreen(controller: controller)),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(ThemedPlayerHandTray), findsOneWidget);
    expect(find.byType(TabletopCardShadow), findsWidgets);

    // Joga as 2 cartas em ordem crescente para encerrar o Nível 1
    final order = [...st.players]
      ..sort((a, b) => a.hand.first.compareTo(b.hand.first));
    for (final p in order) {
      st = engine.playLowestCard(st, p.id).state;
      controller.inject(st, 'p1');
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Antes de mostrar o painel de nível concluído, segura a última carta silenciosamente por 2,3s na mesa (sem linha/barra de tempo)!
    expect(st.phase, TheMindPhase.levelClear);
    expect(find.byType(CardClearHoldPill), findsNothing);
    expect(find.textContaining('DISTRIBUIR NÍVEL'), findsNothing);

    await tester.pump(const Duration(milliseconds: 2400));
    expect(find.textContaining('DISTRIBUIR NÍVEL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Coup renderiza mesa real com jogadores em volta e Baralho da Corte central sem overflow',
      (WidgetTester tester) async {
    final engine = CoupEngine(random: Random(11));
    var st = engine.createLobby(
      roomCode: 'CUP1',
      roomName: 'Corte Real',
      hostIp: '127.0.0.1',
      hostPort: 4546,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: 4,
      deckMode: CoupDeckMode.allSix,
      hostId: 'p1',
      hostName: 'Duque 1',
    );
    st = engine.addPlayer(st, playerId: 'b2', name: 'Bot 2', isBot: true).state;
    st = engine.addPlayer(st, playerId: 'b3', name: 'Bot 3', isBot: true).state;
    st = engine.addPlayer(st, playerId: 'b4', name: 'Bot 4', isBot: true).state;
    st = engine.startGame(st).state;

    final controller = _TestCoupController()..inject(st, 'p1');
    addTearDown(controller.dispose);

    for (final size in const [Size(390, 844), Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(home: CoupGameScreen(controller: controller)),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Baralho da Corte'), findsOneWidget);
      expect(find.byType(ThemedPlayerHandTray), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'Flip 7 renderiza jogadores em volta da mesa sem caixas de notificação e com baralho central chamativo',
      (WidgetTester tester) async {
    final engine = Flip7Engine(random: Random(13));
    var st = engine.createLobby(
      roomCode: 'FLP1',
      roomName: 'Salão Flip 7',
      hostIp: '127.0.0.1',
      hostPort: 4550,
      connectionType: NetworkConnectionType.wifi,
      targetPlayerCount: 4,
      hostId: 'p1',
      hostName: 'Jogador',
    );
    st = engine.addPlayer(st, playerId: 'b2', name: 'Bot 2', isBot: true).state;
    st = engine.addPlayer(st, playerId: 'b3', name: 'Bot 3', isBot: true).state;
    st = engine.addPlayer(st, playerId: 'b4', name: 'Bot 4', isBot: true).state;
    st = engine.startGame(st).state;

    final controller = _TestFlip7Controller()..inject(st, 'p1');
    addTearDown(controller.dispose);

    for (final size in const [Size(390, 844), Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(home: Flip7GameScreen(controller: controller)),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.textContaining('SALÃO FLIP 7'), findsNothing);
      expect(find.textContaining('DISTRIBUIÇÃO INICIAL'), findsNothing);
      expect(find.byType(ThemedPlayerHandTray), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
