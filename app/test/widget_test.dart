import 'package:detetive_forense/main.dart';
import 'package:detetive_forense/ui/widgets/game_card_widget.dart';
import 'package:detetive_forense/ui/widgets/voice_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Tela inicial renderiza menu principal limpo sem opções de teste nem textos técnicos',
      (WidgetTester tester) async {
    await tester.pumpWidget(const DetetiveForenseApp());
    await tester.pump();

    expect(find.text('DETETIVE FORENSE'), findsOneWidget);
    expect(find.text('CRIAR SALA (WI-FI / LAN)'), findsOneWidget);
    expect(find.text('ENTRAR EM SALA (WI-FI / LAN)'), findsOneWidget);
    expect(find.textContaining('TESTE'), findsNothing);
    expect(find.textContaining('BOT'), findsNothing);
    expect(find.textContaining('2.1'), findsNothing);
  });

  testWidgets('Ícone personalizado da bala e microfone animado renderizam corretamente',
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
