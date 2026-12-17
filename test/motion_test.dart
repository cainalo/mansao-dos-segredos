import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/ui/motion.dart';

void main() {
  group('motion compartilhado', () {
    testWidgets('virada de fase pula com um toque e chama onDone uma vez', (
      tester,
    ) async {
      var done = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TurmoraPhaseTransition(
              eyebrow: 'Rodada 2',
              title: 'A noite caiu',
              subtitle: 'Fechem os olhos…',
              duration: const Duration(seconds: 30),
              onDone: () => done++,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('A noite caiu'), findsOneWidget);
      expect(find.text('Toque para continuar'), findsOneWidget);

      await tester.tap(find.text('A noite caiu'));
      await tester.pump();
      expect(done, 1);

      await tester.tap(find.text('A noite caiu'));
      await tester.pump();
      expect(done, 1, reason: 'onDone não pode repetir');
    });

    testWidgets('virada embutida revela a próxima fase ao pular', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TurmoraPhaseTransition(
              title: 'Votação',
              duration: Duration(seconds: 30),
              child: Center(child: Text('Escolha um suspeito')),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Votação'));
      await tester.pumpAndSettle();
      expect(find.text('Escolha um suspeito'), findsOneWidget);
    });

    testWidgets('número animado troca o valor exibido', (tester) async {
      Widget app(int value) => MaterialApp(
        home: Scaffold(body: TurmoraAnimatedNumber(value: value)),
      );
      await tester.pumpWidget(app(2));
      expect(find.text('2'), findsOneWidget);
      await tester.pumpWidget(app(3));
      await tester.pumpAndSettle();
      expect(find.text('3'), findsOneWidget);
    });
  });
}
