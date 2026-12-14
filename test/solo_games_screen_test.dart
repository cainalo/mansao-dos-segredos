import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/ui/solo_games_screen.dart';

void main() {
  testWidgets('catálogo solo apresenta três campanhas maduras', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: SoloGamesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Dossiê Véspera'), findsOneWidget);
    expect(find.text('Linha de Ruptura'), findsOneWidget);
    expect(find.text('Conselho de Ferro'), findsOneWidget);
    expect(find.text('Memória'), findsNothing);
    expect(find.text('Palavras'), findsNothing);
  });

  testWidgets('campanha de investigação abre com locais e suspeitos', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: SoloGamesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dossiê Véspera'));
    await tester.pumpAndSettle();

    expect(find.text('A morte no arquivo'), findsOneWidget);
    expect(find.text('Portaria e controle de acesso'), findsOneWidget);
    expect(find.text('Helena Vilar'), findsNWidgets(2));
    expect(find.text('RELAÇÕES ENTRE EVIDÊNCIAS'), findsOneWidget);
    expect(find.text('APRESENTAR ACUSAÇÃO'), findsOneWidget);
  });

  testWidgets('sobrevivência mostra recursos, ações e objetivo do transmissor', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: SoloGamesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Linha de Ruptura'));
    await tester.pumpAndSettle();

    expect(find.text('A transmissão precisa voltar.'), findsOneWidget);
    expect(find.text('CONDIÇÃO DA EXPEDIÇÃO'), findsOneWidget);
    expect(find.text('Vasculhar destroços'), findsOneWidget);
    expect(find.text('Reparar transmissor'), findsOneWidget);
  });

  testWidgets('estratégia apresenta crises, indicadores e decisões com efeitos', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: SoloGamesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Conselho de Ferro'));
    await tester.pumpAndSettle();

    expect(find.text('Um reino não se governa apenas pela força.'), findsOneWidget);
    expect(find.text('A fronteira em chamas'), findsOneWidget);
    expect(find.text('Enviar emissários'), findsOneWidget);
    expect(find.text('Reforçar a fronteira'), findsOneWidget);
  });
}
