import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/ui/solo_classics_screen.dart';

void main() {
  testWidgets('catálogo solo apresenta jogos clássicos com identidade visual', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SoloClassicsScreen()));

    expect(find.text('JOGOS INDIVIDUAIS'), findsOneWidget);
    expect(find.text('PROGRESSO SALVO NO APARELHO'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    for (final title in [
      'Quiz de Conhecimento',
      'Crônicas de Valedorn',
      'Memória',
      'Palavra Oculta',
    ]) {
      await tester.scrollUntilVisible(
        find.text(title),
        260,
        scrollable: scrollable,
      );
      expect(find.text(title), findsOneWidget);
    }
  });
}
