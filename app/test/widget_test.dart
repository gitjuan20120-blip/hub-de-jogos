import 'package:detetive_forense/core/voice/voice_widgets.dart';
import 'package:detetive_forense/games/detetive_forense/ui/widgets/game_card_widget.dart';
import 'package:detetive_forense/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Hub de Jogos exibe Biblioteca com os 9 jogos (incluindo Command of Nature) e abre todos',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MesaHubApp());
    await tester.pump();

    expect(find.text('BIBLIOTECA DE JOGOS'), findsOneWidget);
    expect(find.text('Deception'), findsOneWidget);
    expect(find.text('Detetive Forense'), findsNothing);
    expect(find.text('Rats & Relics'), findsNothing);
    expect(find.text('Coup'), findsOneWidget);
    expect(find.textContaining('INTERNET'), findsNothing);
    expect(find.textContaining('LAN'), findsNothing);

    await tester.scrollUntilVisible(find.text('Command of Nature'), 250);
    await tester.ensureVisible(find.text('Command of Nature'));
    await tester.pumpAndSettle();
    expect(find.text('Command of Nature'), findsOneWidget);

    // Abre Command of Nature e verifica menu Wi-Fi e Regras PT-BR
    await tester.tap(find.text('Command of Nature'));
    await tester.pumpAndSettle();
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
    expect(find.text('ENTRAR EM SALA (WI-FI)'), findsOneWidget);
    expect(find.text('REGRAS, TABULEIROS E 140 CARTAS (PT-BR)'), findsOneWidget);
    await tester.tap(find.text('REGRAS, TABULEIROS E 140 CARTAS (PT-BR)'));
    await tester.pumpAndSettle();
    expect(find.text('Regras • Command of Nature (PT-BR)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Unstable Unicorns'), -250);
    await tester.ensureVisible(find.text('Unstable Unicorns'));
    await tester.pumpAndSettle();
    expect(find.text('Unstable Unicorns'), findsOneWidget);

    // Abre Unstable Unicorns e verifica menu Wi-Fi e Regras PT-BR
    await tester.tap(find.text('Unstable Unicorns'));
    await tester.pumpAndSettle();
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
    expect(find.text('ENTRAR EM SALA (WI-FI)'), findsOneWidget);
    expect(find.text('REGRAS E TODAS AS CARTAS (PT-BR)'), findsOneWidget);
    await tester.tap(find.text('REGRAS E TODAS AS CARTAS (PT-BR)'));
    await tester.pumpAndSettle();
    expect(find.text('Regras • Unstable Unicorns (PT-BR)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('The Mind'), -250);
    await tester.ensureVisible(find.text('The Mind'));
    await tester.pumpAndSettle();
    expect(find.text('The Mind'), findsOneWidget);
    expect(find.text('Rats & Relics'), findsNothing);

    // Abre The Mind e verifica o botão de Regras em Português
    await tester.tap(find.text('The Mind'));
    await tester.pumpAndSettle();
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
    expect(find.text('ENTRAR EM SALA (WI-FI)'), findsOneWidget);
    expect(find.text('REGRAS E RECOMPENSAS (PT-BR)'), findsOneWidget);
    await tester.tap(find.text('REGRAS E RECOMPENSAS (PT-BR)'));
    await tester.pumpAndSettle();
    expect(find.text('Regras do The Mind (PT-BR)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voltar ao Hub'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Scout'), -250);
    await tester.ensureVisible(find.text('Scout'));
    await tester.pumpAndSettle();
    expect(find.text('Scout'), findsOneWidget);

    // Abre Scout e verifica o botão do Livro de Regras traduzido em Português
    await tester.tap(find.text('Scout'));
    await tester.pumpAndSettle();
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
    expect(find.text('ENTRAR EM SALA (WI-FI)'), findsOneWidget);
    expect(find.text('LIVRO DE REGRAS EM PORTUGUÊS (PT-BR)'), findsOneWidget);
    await tester.tap(find.text('LIVRO DE REGRAS EM PORTUGUÊS (PT-BR)'));
    await tester.pumpAndSettle();
    expect(find.text('Regras do SCOUT (PT-BR)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voltar ao Hub'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Flip 7'), -250);
    await tester.ensureVisible(find.text('Flip 7'));
    await tester.pumpAndSettle();
    expect(find.text('Flip 7'), findsOneWidget);

    // Abre Flip 7 e verifica o botão do Livro de Regras traduzido em Português
    await tester.tap(find.text('Flip 7'));
    await tester.pumpAndSettle();
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
    expect(find.text('ONLINE P2P'), findsOneWidget);
    expect(find.text('LIVRO DE REGRAS (PT-BR)'), findsOneWidget);
    await tester.ensureVisible(find.text('LIVRO DE REGRAS (PT-BR)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LIVRO DE REGRAS (PT-BR)'));
    await tester.pumpAndSettle();
    expect(find.text('Livro de Regras • Flip 7 (PT-BR)'), findsOneWidget);
    expect(find.text('Página 1 • Objetivo'), findsOneWidget);

    // Volta ao Flip 7 e depois ao Hub
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Biblioteca de Jogos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Biblioteca de Jogos'));
    await tester.pumpAndSettle();

    // Abre o Fishing e verifica o botão de Regras em Português
    await tester.scrollUntilVisible(find.text('Fishing'), 250);
    await tester.ensureVisible(find.text('Fishing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fishing'));
    await tester.pumpAndSettle();
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
    expect(find.text('REGRAS E COMO JOGAR (PT-BR)'), findsOneWidget);

    // Volta ao Hub e abre o UNO
    await tester.tap(find.text('Biblioteca de Jogos'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('UNO'), -250);
    await tester.ensureVisible(find.text('UNO'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UNO'));
    await tester.pumpAndSettle();
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
    expect(find.text('Regras do UNO'), findsOneWidget);

    // Volta ao Hub e abre o Coup
    await tester.tap(find.text('Biblioteca de Jogos'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Coup'), -250);
    await tester.ensureVisible(find.text('Coup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coup'));
    await tester.pumpAndSettle();
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);

    // Volta ao Hub e abre Deception
    await tester.tap(find.text('Biblioteca de Jogos'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Deception'), -250);
    await tester.ensureVisible(find.text('Deception'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deception'));
    await tester.pumpAndSettle();

    expect(find.text('DECEPTION'), findsOneWidget);
    expect(find.text('CRIAR SALA (WI-FI)'), findsOneWidget);
    expect(find.text('ENTRAR EM SALA (WI-FI)'), findsOneWidget);
    expect(find.text('ONLINE P2P'), findsOneWidget);
    expect(find.textContaining('LAN'), findsNothing);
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
