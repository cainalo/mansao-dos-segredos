import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/ui/solo_classics_screen.dart';

void main() {
  testWidgets('catálogo solo apresenta jogos clássicos com identidade visual', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SoloClassicsScreen()));

    expect(find.text('JOGOS INDIVIDUAIS'), findsOneWidget);
    expect(find.text('PROGRESSO SALVO NO APARELHO'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    for (final title in [
      'Quiz de Conhecimento',
      'Crônicas de Valedorn',
      'Memória',
      'Palavra Oculta',
      'Perfil Secreto',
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
