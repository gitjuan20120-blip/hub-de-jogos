import 'package:detetive_forense/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Tela inicial renderiza menu principal com opções Wi-Fi/LAN',
      (WidgetTester tester) async {
    await tester.pumpWidget(const DetetiveForenseApp());
    await tester.pump();

    expect(find.text('DETETIVE FORENSE'), findsOneWidget);
    expect(find.text('CRIAR SALA (WI-FI / LAN)'), findsOneWidget);
    expect(find.text('ENTRAR EM SALA (WI-FI / LAN)'), findsOneWidget);
  });
}
