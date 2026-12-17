import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/services/sound_service.dart';
import 'package:mansao_dos_segredos/ui/host_presenter.dart';

void main() {
  group('roteiros do Complete a frase', () {
    test('só o Complete a frase é exposto, nos dois slugs dele', () {
      expect(HostLines.familyBySlug.keys.toSet(), {
        'complete-a-frase',
        'ultima-palavra',
      });
      expect(HostLines.openingHookBySlug.keys.toSet(), {
        'complete-a-frase',
        'ultima-palavra',
      });
      expect(HostLines.recommendedCuesBySlug.keys.toSet(), {
        'complete-a-frase',
        'ultima-palavra',
      });
      expect(HostLines.familyForSlug('complete-a-frase'), HostFamily.cartaz);
      expect(HostLines.familyForSlug('ultima-palavra'), HostFamily.cartaz);
      // Slug de jogo removido/desconhecido não vaza roteiro antigo.
      expect(HostLines.recommendedCuesFor('cidade-dorme'), isEmpty);
      expect(CompleteFraseLines.isCompleteFraseSlug('quiz-classico'), isFalse);
    });

    test('toda fase tem fala variada, cue e ensino, sem marcadores', () {
      for (final phase in CompleteFrasePhase.values) {
        expect(
          CompleteFraseLines.variantCount(phase),
          greaterThanOrEqualTo(3),
          reason: '$phase com poucas variantes',
        );
        final titles = <String>{};
        for (var seed = 0; seed < 8; seed++) {
          final line = CompleteFraseLines.forPhase(
            phase,
            seed: seed,
            playerName: 'Ana',
            round: 5,
            totalRounds: 5,
            points: 300,
            answerText: 'um final absurdo',
          );
          expect(line.eyebrow.trim(), isNotEmpty);
          expect(line.title.trim(), isNotEmpty);
          expect(line.eyebrow, isNot(contains('{')));
          expect(line.title, isNot(contains('{')));
          expect(line.body ?? '', isNot(contains('{')));
          titles.add('${line.eyebrow}|${line.title}|${line.body}');
        }
        expect(titles.length, greaterThanOrEqualTo(3), reason: '$phase repete');
        final cue = CompleteFraseLines.cueFor(phase);
        expect(cue.when.trim(), isNotEmpty);
        final rule = CompleteFraseLines.ruleForPhase(phase);
        expect(rule.title.trim(), isNotEmpty);
        expect(rule.body?.trim(), isNotEmpty);
      }
      // Cues cobrem todas as fases, uma vez cada.
      expect(
        CompleteFraseLines.recommendedCues.map((c) => c.phase).toSet(),
        CompleteFrasePhase.values.toSet(),
      );
    });

    test('todo momento genérico tem fala, em qualquer família legada', () {
      for (final family in HostFamily.values) {
        for (final moment in HostMoment.values) {
          final line = HostLines.forMoment(
            moment,
            family: family,
            gameTitle: 'Complete a frase',
            playerName: 'Ana',
            round: 5,
            totalRounds: 5,
          );
          expect(line.title.trim(), isNotEmpty);
          expect(line.title, isNot(contains('{')));
          expect(line.body ?? '', isNot(contains('{')));
        }
      }
    });

    test('abertura gira a chamada e encurta ao repetir o jogo', () {
      final hooks = <String?>{
        for (var seed = 0; seed < 10; seed++)
          HostLines.openingFor(
            slug: 'complete-a-frase',
            gameTitle: 'Complete a frase',
            seed: seed,
          ).body,
      };
      expect(hooks.length, greaterThanOrEqualTo(4));
      final again = HostLines.openingFor(
        slug: 'complete-a-frase',
        gameTitle: 'Complete a frase',
        returning: true,
      );
      expect(again.title, 'Complete a frase');
      expect(again.body, isNotEmpty);
    });

    test('bordões giram sem repetir em sequência', () {
      final seen = [
        for (var seed = 0; seed < HostCharacter.catchphrases.length; seed++)
          HostCharacter.catchphrase(seed),
      ];
      expect(seen.toSet().length, HostCharacter.catchphrases.length);
      expect(HostCharacter.catchphrases.length, greaterThanOrEqualTo(10));
    });

    test('semente por chave nunca repete a variante anterior', () {
      var last = -1;
      for (var i = 0; i < 40; i++) {
        final seed = HostPresenter.seedFor('teste-fase-votacao', 5);
        expect(seed, inInclusiveRange(0, 4));
        expect(seed, isNot(last));
        last = seed;
      }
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

  group('quadros do programa e climas', () {
    test('todo quadro tem nome, regra de uma frase e critério de voto', () {
      for (final desafio in DesafioFrase.values) {
        expect(QuadrosDoPrograma.nomeDoQuadro[desafio]?.trim(), isNotEmpty);
        final regra = QuadrosDoPrograma.regraDoQuadro[desafio]!;
        expect(regra.trim(), isNotEmpty);
        expect(regra, endsWith('.'));
        expect(
          QuadrosDoPrograma.criterioDeVotacao[desafio]?.trim(),
          isNotEmpty,
        );
        // Anúncio gira e já ensina a regra no corpo.
        final anuncios = <String>{
          for (var seed = 0; seed < 6; seed++)
            QuadrosDoPrograma.anuncioDoQuadro(
              desafio,
              seed: seed,
              round: 2,
              totalRounds: 5,
            ).title,
        };
        expect(anuncios.length, greaterThanOrEqualTo(3), reason: '$desafio');
        final anuncio = QuadrosDoPrograma.anuncioDoQuadro(
          desafio,
          round: 2,
          totalRounds: 5,
        );
        expect(anuncio.eyebrow, contains('RODADA 2 DE 5'));
        expect(anuncio.body, contains(regra));
        expect(anuncio.title, isNot(contains('{')));
      }
    });

    test('grande final anuncia pontos em dobro com o quadro', () {
      for (final desafio in DesafioFrase.values) {
        final line = QuadrosDoPrograma.anuncioDaGrandeFinal(desafio);
        expect(line.eyebrow, contains('GRANDE FINAL'));
        expect(line.body, contains('dobro'));
        expect(line.title, contains(QuadrosDoPrograma.nomeDoQuadro[desafio]!));
      }
    });

    test('climas têm abertura e lembrete leve, sem ofensa', () {
      for (final clima in ClimaPartida.values) {
        final abertura = QuadrosDoPrograma.aberturaParaClima(clima);
        expect(abertura.title.trim(), isNotEmpty);
        final lembrete = QuadrosDoPrograma.lembreteDoClima(clima);
        expect(lembrete.body?.trim(), isNotEmpty);
      }
      expect(
        QuadrosDoPrograma.aberturaParaClima(ClimaPartida.polemico).body,
        contains('ofensa'),
      );
      // Quadro de opinião no clima polêmico reforça o debate bobo.
      final anuncio = QuadrosDoPrograma.anuncioDoQuadro(
        DesafioFrase.opiniaoPolemica,
        clima: ClimaPartida.polemico,
      );
      expect(anuncio.body, contains('sem ofensa'));
    });
  });

  group('som do Complete a frase', () {
    test('clima do jogo é cartaz; resto cai no tema', () {
      expect(climaDoCompleteFrase, ClimaSonoro.cartaz);
      expect(climaParaJogo('Complete a frase'), ClimaSonoro.cartaz);
      expect(climaParaJogo('ÚLTIMA\nPALAVRA DA FRASE'), ClimaSonoro.cartaz);
      expect(climaParaJogo('complete-a-frase'), ClimaSonoro.cartaz);
      expect(climaParaJogo('outra tela'), ClimaSonoro.tema);
    });

    test('toda fase e todo quadro têm cue; efeitos-chave existem', () {
      for (final phase in CompleteFrasePhase.values) {
        expect(cueParaFase(phase).efeito.arquivo, endsWith('.ogg'));
      }
      for (final desafio in DesafioFrase.values) {
        expect(cueParaDesafio(desafio), isNotNull);
      }
      expect(
        cueParaFase(CompleteFrasePhase.escrita).efeito,
        EfeitoSonoro.escrita,
      );
      expect(
        cueParaFase(CompleteFrasePhase.respostaEnviada).efeito,
        EfeitoSonoro.envio,
      );
      expect(
        cueParaFase(CompleteFrasePhase.votoRegistrado).efeito,
        EfeitoSonoro.voto,
      );
      expect(
        cueParaFase(CompleteFrasePhase.suspenseRevelacao).efeito,
        EfeitoSonoro.tensao,
      );
      expect(
        cueParaFase(CompleteFrasePhase.revelacaoAutores).efeito,
        EfeitoSonoro.revelacao,
      );
      expect(
        cueParaFase(CompleteFrasePhase.podio).efeito,
        EfeitoSonoro.vitoria,
      );
      expect(
        cueParaFase(CompleteFrasePhase.roboVenceu).efeito,
        EfeitoSonoro.derrota,
      );
      expect(CueSonoroFrase.quadroNovo.efeito, EfeitoSonoro.vinheta);
      expect(CueSonoroFrase.grandeFinal.abaixarMusica, isTrue);
      // Arquivos dos efeitos e climas usados existem no projeto.
      for (final efeito in EfeitoSonoro.values) {
        expect(
          File('assets/${efeito.arquivo}').existsSync(),
          isTrue,
          reason: efeito.arquivo,
        );
      }
      for (final clima in [ClimaSonoro.tema, ClimaSonoro.cartaz]) {
        expect(File('assets/${clima.arquivo}').existsSync(), isTrue);
      }
    });

    test('momentos genéricos mapeiam para efeito ou silêncio', () {
      expect(efeitoParaMomento(HostMoment.suspense), EfeitoSonoro.tensao);
      expect(efeitoParaMomento(HostMoment.revelacao), EfeitoSonoro.revelacao);
      expect(efeitoParaMomento(HostMoment.espera), isNull);
    });
  });

  group('camada visual do apresentador', () {
    testWidgets('balão mostra o Turi, a fala e dispensa no X', (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HostSpeechCard(
              line: CompleteFraseLines.forPhase(CompleteFrasePhase.votacao),
              family: HostFamily.cartaz,
              mood: HostMood.voting,
              onDismiss: () => dismissed++,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('TURI'), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump(const Duration(milliseconds: 400));
      expect(dismissed, 1);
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

    testWidgets('quadro da rodada anuncia, ensina e pula com um toque', (
      tester,
    ) async {
      final quadros = <(DesafioFrase, bool)>[];
      HostPresenter.onQuadro = (d, grandeFinal) =>
          quadros.add((d, grandeFinal));
      addTearDown(() => HostPresenter.onQuadro = null);
      var finished = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  await showQuadroCall(
                    context,
                    desafio: DesafioFrase.piorDesculpa,
                    clima: ClimaPartida.misto,
                    round: 2,
                    totalRounds: 5,
                    duration: const Duration(seconds: 30),
                  );
                  finished = true;
                },
                child: const Text('quadro'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('quadro'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.textContaining('A Pior Desculpa'), findsWidgets);
      expect(find.textContaining('desculpa mais furada'), findsOneWidget);
      expect(quadros, [(DesafioFrase.piorDesculpa, false)]);

      await tester.tap(find.text('Toque para continuar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(finished, isTrue);
      expect(find.text('quadro'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('fase em balão não bloqueia e dispara o gancho de som', (
      tester,
    ) async {
      final fases = <CompleteFrasePhase>[];
      HostPresenter.onPhase = fases.add;
      addTearDown(() => HostPresenter.onPhase = null);
      var toques = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  toques++;
                  showCompleteFrasePhase(
                    context,
                    phase: CompleteFrasePhase.respostaEnviada,
                    playerName: 'Ana',
                  );
                },
                child: const Text('enviar'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('enviar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('TURI'), findsOneWidget);
      expect(fases, [CompleteFrasePhase.respostaEnviada]);

      // A tela atrás continua tocável enquanto o balão está no ar.
      await tester.tap(find.text('enviar'), warnIfMissed: false);
      expect(toques, 2);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('chamada de votação pula com um toque e volta', (tester) async {
      var finished = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  await showCompleteFrasePhase(
                    context,
                    phase: CompleteFrasePhase.votacao,
                    duration: const Duration(seconds: 30),
                  );
                  finished = true;
                },
                child: const Text('votar'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('votar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Toque para continuar'), findsOneWidget);

      await tester.tap(find.text('Toque para continuar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(finished, isTrue);
      expect(find.text('votar'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
