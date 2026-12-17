import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/ui/game_guide.dart';
import 'package:mansao_dos_segredos/ui/host_presenter.dart';

void main() {
  group('roteiros do Turi', () {
    test('todos os jogos do catálogo têm família, chamada e pontos de '
        'ligação do apresentador', () {
      for (final guide in turmoraGameGuides) {
        expect(
          HostLines.familyBySlug.containsKey(guide.slug),
          isTrue,
          reason: '${guide.slug} sem família',
        );
        expect(
          HostLines.openingHookBySlug[guide.slug]?.trim(),
          isNotEmpty,
          reason: '${guide.slug} sem chamada de abertura',
        );
        expect(
          HostLines.recommendedCuesFor(guide.slug),
          isNotEmpty,
          reason: '${guide.slug} sem pontos de ligação',
        );
      }
    });

    test('toda família e todo momento têm fala pronta, sem marcadores '
        'sobrando', () {
      for (final family in HostFamily.values) {
        for (final moment in HostMoment.values) {
          for (var seed = 0; seed < 3; seed++) {
            final line = HostLines.forMoment(
              moment,
              family: family,
              seed: seed,
              gameTitle: 'Cidade Dorme',
              playerName: 'Ana',
              round: 5,
              totalRounds: 5,
            );
            expect(line.eyebrow.trim(), isNotEmpty);
            expect(line.title.trim(), isNotEmpty);
            expect(line.title, isNot(contains('{')));
            expect(line.body ?? '', isNot(contains('{')));
          }
        }
      }
    });

    test('abertura usa a chamada do jogo e versão curta ao repetir', () {
      final first = HostLines.openingFor(
        slug: 'cidade-dorme',
        gameTitle: 'Cidade Dorme',
      );
      expect(first.title, 'Cidade Dorme');
      expect(first.body, contains('apaga as luzes'));
      final again = HostLines.openingFor(
        slug: 'cidade-dorme',
        gameTitle: 'Cidade Dorme',
        returning: true,
      );
      expect(again.eyebrow, 'DE VOLTA AO PROGRAMA');
    });

    test('trava de frequência evita repetir o mesmo aviso', () {
      const key = 'teste-cooldown-turi';
      expect(
        HostPresenter.claimCooldown(key, const Duration(minutes: 1)),
        isTrue,
      );
      expect(
        HostPresenter.claimCooldown(key, const Duration(minutes: 1)),
        isFalse,
      );
    });
  });

  group('camada visual do apresentador', () {
    testWidgets('balão mostra o Turi, a fala e dispensa no X', (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HostSpeechCard(
              line: HostLines.forMoment(
                HostMoment.votacao,
                family: HostFamily.misterio,
              ),
              family: HostFamily.misterio,
              onDismiss: () => dismissed++,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('TURI'), findsOneWidget);
      expect(find.text('Hora de votar…'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump(const Duration(milliseconds: 400));
      expect(dismissed, 1);
      expect(find.text('Hora de votar…'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('placar de auditório ordena, mostra pódio e selo de '
        'pontos', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HostScoreboard(
                entries: [
                  HostScoreEntry(name: 'Bia', score: 300, delta: 100),
                  HostScoreEntry(name: 'Ana', score: 450, delta: 150),
                  HostScoreEntry(name: 'Caio', score: 200, isMe: true),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Ana'), findsWidgets);
      expect(find.text('+150'), findsOneWidget);
      expect(find.text('Caio (você)'), findsOneWidget);
      expect(find.byIcon(Icons.emoji_events_rounded), findsWidgets);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('chamada de fase pula com um toque e volta para a tela', (
      tester,
    ) async {
      var finished = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  await showHostPhaseCall(
                    context,
                    moment: HostMoment.ultimaRodada,
                    slug: 'quiz-classico',
                    duration: const Duration(seconds: 30),
                  );
                  finished = true;
                },
                child: const Text('chamar'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('chamar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Última rodada!'), findsOneWidget);
      expect(find.text('Toque para continuar'), findsOneWidget);

      await tester.tap(find.text('Última rodada!'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(finished, isTrue);
      expect(find.text('chamar'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('balão flutuante some sozinho sem bloquear a tela', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showHostTip(
                  context,
                  tip: 'Observe quem muda de história.',
                  slug: 'cidade-dorme',
                  cooldownKey: 'teste-balao-turi',
                ),
                child: const Text('dica'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('dica'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Observe quem muda de história.'), findsOneWidget);

      // A tela atrás continua tocável enquanto o balão está no ar.
      await tester.tap(find.text('dica'), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Observe quem muda de história.'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
