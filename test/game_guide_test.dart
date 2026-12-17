import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/ui/game_guide.dart';

void main() {
  group('guias Como jogar', () {
    test('todos os jogos do catálogo têm guia completo', () {
      expect(turmoraGameGuides.length, 25);
      final slugs = turmoraGameGuides.map((g) => g.slug).toSet();
      expect(slugs.length, turmoraGameGuides.length, reason: 'slugs únicos');
      for (final guide in turmoraGameGuides) {
        expect(guide.title.trim(), isNotEmpty, reason: guide.slug);
        expect(guide.objective.trim(), isNotEmpty, reason: guide.slug);
        expect(guide.steps.length, greaterThanOrEqualTo(3), reason: guide.slug);
        for (final step in guide.steps) {
          expect(step.trim(), isNotEmpty, reason: guide.slug);
        }
        expect(guide.win.trim(), isNotEmpty, reason: guide.slug);
        expect(guide.tip.trim(), isNotEmpty, reason: guide.slug);
      }
    });

    test('busca por slug encontra e rejeita desconhecido', () {
      expect(gameGuideBySlug('cidade-dorme')?.title, 'Cidade Dorme');
      expect(gameGuideBySlug('jogo-inexistente'), isNull);
    });

    testWidgets('folha do guia mostra objetivo, passos e vitória', (
      tester,
    ) async {
      final guide = gameGuideBySlug('infiltrado')!;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () => showGameGuide(
                  context,
                  guide,
                  colors: const [Color(0xFF54274F), Color(0xFF8B375D)],
                  accent: const Color(0xFFFFD66B),
                  onPlay: () {},
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.text('COMO JOGAR'), findsOneWidget);
      expect(find.text('Infiltrado'), findsOneWidget);
      expect(find.text(guide.objective), findsOneWidget);
      expect(find.text(guide.steps.first), findsOneWidget);
      expect(
        find.textContaining('Como vence', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Jogar agora'), findsOneWidget);
    });
  });
}
