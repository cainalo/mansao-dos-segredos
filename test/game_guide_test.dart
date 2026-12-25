import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/ui/game_guide.dart';

void main() {
  group('guia Como jogar do Complete a frase', () {
    test('guias dos jogos atuais, completos e coerentes com as regras', () {
      // Um jogo de cada vez: Complete a frase e, desde a 3.6.0, o Stop.
      expect(turmoraGameGuides.length, 9);
      final guide = turmoraGameGuides.first;
      expect(identical(guide, completeFraseGuide), isTrue);
      expect(guide.slug, 'ultima-palavra');
      expect(guide.title, 'REMATE');
      expect(guide.subtitle, 'complete a frase');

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
      expect(passos, contains('cartazes anônimos'));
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

    test('nomes criativos com subtítulo, slugs internos intactos', () {
      // Decisão do Cainã (2026-12-19): só o nome exibido muda.
      expect(
        [for (final g in turmoraGameGuides) (g.slug, g.title, g.subtitle)],
        [
          ('ultima-palavra', 'REMATE', 'complete a frase'),
          ('stop', 'STOP', 'categorias com a letra'),
          ('desenho', 'RABISCO', 'desenho em cadeia'),
          ('impostor', 'FARSANTE', 'quem está blefando?'),
          ('mimica', 'CORPO FALA', 'mímica e palpite'),
          ('quem-sou-eu', 'CODINOME', 'descubra quem você é'),
          ('devaneio', 'DEVANEIO', 'dica, carta e sonho'),
          ('golpe', 'GOLPE', 'blefe, moedas e poder'),
          ('perfil', 'PERFIL', 'só as cartas, um celular só'),
        ],
      );
    });

    test('busca aceita os dois slugs do jogo e rejeita o resto', () {
      // `ultima-palavra` é o slug do guia; `complete-a-frase` é o
      // identificador usado pela sala/tela do jogo.
      expect(gameGuideBySlug('ultima-palavra'), same(completeFraseGuide));
      expect(gameGuideBySlug('complete-a-frase'), same(completeFraseGuide));
      expect(gameGuideBySlug('complete-a-frase')?.title, 'REMATE');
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
      expect(find.text('REMATE'), findsOneWidget);
      expect(find.text('complete a frase'), findsOneWidget);
      expect(find.text(guide.objective), findsOneWidget);
      // Guia paginado (4.4.0): passos, seções, vitória e dica
      // aparecem página por página, sem rolagem.
      var viuPrimeiroPasso = false;
      var viuUltimoPasso = false;
      var viuVitoria = false;
      var viuDica = false;
      for (var pagina = 0; pagina < 20; pagina++) {
        if (find.text(guide.steps.first).evaluate().isNotEmpty) {
          viuPrimeiroPasso = true;
        }
        if (find.text(guide.steps.last).evaluate().isNotEmpty) {
          viuUltimoPasso = true;
        }
        if (find
            .textContaining(guide.win, findRichText: true)
            .evaluate()
            .isNotEmpty) {
          viuVitoria = true;
        }
        if (find
            .textContaining(guide.tip, findRichText: true)
            .evaluate()
            .isNotEmpty) {
          viuDica = true;
        }
        expect(find.textContaining('Turi', findRichText: true), findsNothing);
        if (find.text('Próximo').evaluate().isEmpty) break;
        // Toca no botão (o texto pode estar escalado pelo FittedBox).
        await tester.tap(
          find.ancestor(
            of: find.text('Próximo'),
            matching: find.byType(InkWell),
          ),
        );
        await tester.pumpAndSettle();
      }
      expect(viuPrimeiroPasso, isTrue, reason: 'primeiro passo no guia');
      expect(viuUltimoPasso, isTrue, reason: 'último passo no guia');
      expect(viuVitoria, isTrue, reason: 'como vence no guia');
      expect(viuDica, isTrue, reason: 'dica no guia');
    });
  });
}
