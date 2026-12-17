import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mansao_dos_segredos/ui/solo_classics_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Valedorn apresenta classes com números e inicia o combate', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: SoloRpgScreen()));
    await tester.pumpAndSettle();

    expect(find.text('ESCOLHA SUA CLASSE'), findsOneWidget);
    expect(find.textContaining('golpe pesado'), findsOneWidget);
    expect(find.textContaining('20% de chance de se esquivar'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Batedor'), 200);
    await tester.tap(find.text('Batedor'));
    await tester.pumpAndSettle();

    // A campanha abre com uma decisão; o combate vem em seguida, na história.
    expect(find.textContaining('CAPÍTULO 1'), findsOneWidget);
    expect(find.text('O QUE VOCÊ FAZ?'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ajudar Mira a erguer a carroça'),
      200,
    );
    await tester.tap(find.text('Ajudar Mira a erguer a carroça'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Ataque'), 200);
    expect(find.text('Ataque'), findsOneWidget);
    expect(find.text('Especial'), findsOneWidget);
    expect(find.textContaining('Nível 1'), findsWidgets);
  });

  testWidgets('Memória oferece níveis e troca o tamanho do tabuleiro', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: SoloMemoryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('6 pares'), findsOneWidget);
    expect(find.text('0/6'), findsOneWidget);

    await tester.tap(find.text('8 pares'));
    await tester.pumpAndSettle();

    expect(find.text('0/8'), findsOneWidget);
    expect(find.text('MOVIMENTOS'), findsOneWidget);
  });
}
