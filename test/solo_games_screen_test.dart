import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/ui/solo_games_screen.dart';

void main() {
  testWidgets('catálogo solo apresenta os quatro jogos individuais', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SoloGamesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('MODO SOLO'), findsOneWidget);
    expect(find.text('Memória'), findsOneWidget);
    expect(find.text('Palavras'), findsOneWidget);
    expect(find.text('Quiz solo'), findsOneWidget);
    expect(find.text('Sequência'), findsOneWidget);
    expect(find.text('OFFLINE'), findsOneWidget);
  });

  testWidgets('jogo da memória abre e permite reiniciar', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SoloGamesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Memória'));
    await tester.pumpAndSettle();

    expect(find.text('ENCONTRE OS PARES'), findsOneWidget);
    expect(find.text('Recomeçar partida'), findsOneWidget);

    await tester.ensureVisible(find.text('Recomeçar partida'));
    await tester.tap(find.text('Recomeçar partida'));
    await tester.pumpAndSettle();
    expect(find.text('ENCONTRE OS PARES'), findsOneWidget);
  });
}
