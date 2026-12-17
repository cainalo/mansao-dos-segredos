import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/ui/game_guide.dart';

void main() {
  group('guia Como jogar do Complete a frase', () {
    test('há um único guia, completo e coerente com as regras', () {
      // Direção de 2026-12-17: um jogo de cada vez; o Complete a frase
      // é o único jogo, então a lista tem um guia só.
      expect(turmoraGameGuides.length, 1);
      final guide = turmoraGameGuides.single;
      expect(identical(guide, completeFraseGuide), isTrue);
      expect(guide.slug, 'ultima-palavra');
      expect(guide.title, 'Complete a frase');

      expect(guide.objective.trim(), isNotEmpty);
      expect(guide.objective, contains('engraçado'));
      expect(guide.objective, contains('votos'));

      expect(guide.steps.length, greaterThanOrEqualTo(3));
      for (final step in guide.steps) {
        expect(step.trim(), isNotEmpty);
      }
      final passos = guide.steps.join('\n');
      // Entrada e climas/modos da partida escolhidos pelo anfitrião.
      expect(passos, contains('3 a 12'));
      expect(passos, contains('Wi-Fi'));
      expect(passos, contains('família'));
      expect(passos, contains('polêmico'));
      expect(passos, contains('misto'));
      // Sem apresentador (3.3.0): cada rodada é um quadro explicado
      // numa única tela, que só sai no toque do jogador.
      expect(passos, contains('quadro'));
      expect(passos, contains('explicado numa tela só'));
      expect(passos, contains('o relógio só corre depois do seu toque'));
      expect(passos, isNot(contains('Turi')));
      // Escrita contra o relógio, resposta pronta valendo metade e o
      // Robô da Mansão de substituto.
      expect(passos, contains('resposta pronta'));
      expect(passos, contains('metade dos pontos'));
      expect(passos, contains('Robô da Mansão'));
      // Votação cinematográfica com autores visíveis, revelação de
      // quem votou em quem e pontuação real do motor.
      expect(passos, isNot(contains('anônimas')));
      expect(passos, contains('com o nome dele'));
      expect(passos, contains('quem votou em quem'));
      expect(passos, contains('100 pontos'));
      expect(passos, contains('bônus de 50'));
      // Mecânica um contra um (2026-12-17): duas frases secretas por
      // jogador, confronto revelado na votação e rodada tripla.
      expect(passos, contains('DUAS frases'));
      expect(passos, contains('um contra um'));
      expect(passos, contains('TRÊS itens'));
      // Quadro final em dobro e pódio.
      expect(passos, contains('dobro'));
      expect(passos, contains('pódio'));

      expect(guide.win.trim(), isNotEmpty);
      expect(guide.win, contains('mais pontos'));
      expect(guide.win, contains('Robô da Mansão'));

      expect(guide.tip.trim(), isNotEmpty);
      expect(guide.tip, contains('curtas'));
    });

    test('busca aceita os dois slugs do jogo e rejeita o resto', () {
      // `ultima-palavra` é o slug do guia; `complete-a-frase` é o
      // identificador usado pela sala/tela do jogo.
      expect(gameGuideBySlug('ultima-palavra'), same(completeFraseGuide));
      expect(gameGuideBySlug('complete-a-frase'), same(completeFraseGuide));
      expect(gameGuideBySlug('complete-a-frase')?.title, 'Complete a frase');
      expect(gameGuideBySlug('jogo-inexistente'), isNull);
      // Jogos do catálogo removido não têm mais guia.
      expect(gameGuideBySlug('cidade-dorme'), isNull);
      expect(gameGuideBySlug('infiltrado'), isNull);
    });

    testWidgets('folha do guia mostra objetivo, passos, vitória e dica', (
      tester,
    ) async {
      final guide = gameGuideBySlug('complete-a-frase')!;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () => showGameGuide(
                  context,
                  guide,
                  colors: const [Color(0xFF3D1A78), Color(0xFF2B1055)],
                  accent: const Color(0xFFFFC400),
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
      // O título da capa é exibido em caixa alta, como cartaz.
      expect(find.text('COMPLETE A FRASE'), findsOneWidget);
      expect(find.text(guide.objective), findsOneWidget);
      expect(find.text(guide.steps.first), findsOneWidget);
      expect(find.text(guide.steps.last), findsOneWidget);
      expect(
        find.textContaining('Como vence', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining(guide.win, findRichText: true),
        findsOneWidget,
      );
      // Sem apresentador: a dica é só "Dica", sem dono.
      expect(find.textContaining('Turi', findRichText: true), findsNothing);
      expect(find.textContaining('Dica', findRichText: true), findsWidgets);
      expect(
        find.textContaining(guide.tip, findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Jogar agora'), findsOneWidget);
    });
  });
}
