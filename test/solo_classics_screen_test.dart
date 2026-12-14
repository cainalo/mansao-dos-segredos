import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/ui/solo_classics_screen.dart';

void main() {
  testWidgets('catálogo solo apresenta jogos clássicos com identidade visual', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SoloClassicsScreen()));

    expect(find.text('Quiz de Conhecimento'), findsOneWidget);
    expect(find.text('Crônicas de Valedorn'), findsOneWidget);
    expect(find.text('Memória'), findsOneWidget);
    expect(find.text('Palavra Oculta'), findsOneWidget);
    expect(find.text('PROGRESSO SALVO NO APARELHO'), findsOneWidget);
  });
}
