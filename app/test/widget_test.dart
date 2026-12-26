import 'package:detetive_forense/core/voice/voice_widgets.dart';
import 'package:detetive_forense/games/detetive_forense/ui/widgets/game_card_widget.dart';
import 'package:detetive_forense/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Hub de Jogos exibe Biblioteca com Detetive Forense, Coup e UNO e abre os três sem erros',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MesaHubApp());
    await tester.pump();

    expect(find.text('BIBLIOTECA DE JOGOS'), findsOneWidget);
    expect(find.text('Detetive Forense'), findsOneWidget);
    expect(find.text('Coup'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('UNO'), 200);
    expect(find.text('UNO'), findsOneWidget);

    // Abre o UNO a partir do Hub
    await tester.tap(find.text('UNO'));
    await tester.pumpAndSettle();
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
    expect(find.text('ENTRAR EM SALA (WI-FI)'), findsOneWidget);
    expect(find.text('Regras do UNO'), findsOneWidget);

    // Volta ao Hub e abre o Coup
    await tester.tap(find.text('Biblioteca de Jogos'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Coup'), -200);
    await tester.tap(find.text('Coup'));
    await tester.pumpAndSettle();
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
    expect(find.text('ENTRAR EM SALA (WI-FI)'), findsOneWidget);

    // Volta ao Hub e abre Detetive Forense
    await tester.tap(find.text('Biblioteca de Jogos'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Detetive Forense'), -200);
    await tester.tap(find.text('Detetive Forense'));
    await tester.pumpAndSettle();

    expect(find.text('DETETIVE FORENSE'), findsOneWidget);
    expect(find.text('CRIAR SALA (WI-FI / LAN)'), findsOneWidget);
    expect(find.textContaining('TESTE'), findsNothing);
    expect(find.textContaining('2.1'), findsNothing);
  });

  testWidgets(
      'Ícone personalizado da bala e microfone animado renderizam corretamente',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              BulletMarkerChip(),
              AnimatedMicIcon(isMuted: false, audioLevel: 0.65),
              AnimatedMicIcon(isMuted: true, audioLevel: 0.0),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(BulletMarkerChip), findsOneWidget);
    expect(find.byType(AnimatedMicIcon), findsNWidgets(2));
  });
}
