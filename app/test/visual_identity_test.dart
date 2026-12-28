import 'dart:io';
import 'dart:math';

import 'package:detetive_forense/core/theme/game_atmosphere.dart';
import 'package:detetive_forense/games/detetive_forense/engine/game_engine.dart';
import 'package:detetive_forense/games/detetive_forense/models/game_models.dart';
import 'package:detetive_forense/games/detetive_forense/network/game_session_controller.dart';
import 'package:detetive_forense/games/detetive_forense/ui/screens/game_screen.dart';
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
}
