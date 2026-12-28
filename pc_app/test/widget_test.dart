import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hub_de_jogos_pc/desktop/pc_game_catalog.dart';
import 'package:hub_de_jogos_pc/main.dart';

void main() {
  testWidgets(
      'Hub de Jogos PC exibe os 9 jogos em layout desktop (1280x800), busca, Quick Join P2P e abre jogo no Stage',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const HubDeJogosPcApp());
    await tester.pumpAndSettle();

    expect(find.text('HUB DE JOGOS'), findsOneWidget);
    expect(find.text('EDIÇÃO PC • v1.0.0'), findsOneWidget);
    expect(find.text('BIBLIOTECA DE JOGOS • PC'), findsOneWidget);
    expect(PcGameCatalog.games.length, 9);

    // Filtra por Estratégia e verifica Unstable Unicorns + Command of Nature
    await tester.tap(find.text('Estratégia'));
    await tester.pumpAndSettle();
    expect(find.text('Unstable Unicorns'), findsOneWidget);
    expect(find.text('Command of Nature'), findsOneWidget);

    // Volta para Todos
    await tester.tap(find.text('Todos (9)'));
    await tester.pumpAndSettle();

    // Abre aba Entrar por Código P2P (Cross-Play PC <-> Celular)
    await tester.tap(find.text('Entrar por Código P2P'));
    await tester.pumpAndSettle();
    expect(find.text('ENTRAR RÁPIDO POR CÓDIGO P2P'), findsOneWidget);
    expect(find.text('ENTRAR NA SALA DE UNO'), findsOneWidget);

    // Troca o jogo no Quick Join para Command of Nature
    await tester.tap(find.text('Command of Nature'));
    await tester.pumpAndSettle();
    expect(find.text('ENTRAR NA SALA DE COMMAND OF NATURE'), findsOneWidget);

    // Abre aba Rede & Cross-Play
    await tester.tap(find.text('Rede & Cross-Play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('REDE & CROSS-PLAY (PC ↔ CELULAR)'), findsOneWidget);
    expect(find.text('Aplicativo Separado (pc_app)'), findsOneWidget);

    // Volta à Biblioteca e abre UNO dentro do PcGameStage
    await tester.tap(find.text('Biblioteca (9 Jogos)'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('UNO').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ABRIR UNO'));
    await tester.pumpAndSettle();

    expect(find.text('UNO • Hub de Jogos PC'), findsOneWidget);
    expect(find.text('Cross-Play PC ↔ Celular'), findsOneWidget);
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
    expect(find.text('ONLINE P2P'), findsOneWidget);

    // Retorna para a Biblioteca PC
    await tester.tap(find.text('Biblioteca PC'));
    await tester.pumpAndSettle();
    expect(find.text('BIBLIOTECA DE JOGOS • PC'), findsOneWidget);
  });
}
