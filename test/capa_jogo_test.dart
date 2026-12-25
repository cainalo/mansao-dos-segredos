/// Capa de cada jogo (2026-12-19): nome criativo, subtítulo,
/// toque para entrar, como jogar discreto — e a regra das páginas
/// simples: sem rolagem vertical, cabe em pé, deitada, tela baixa
/// e fonte grande do sistema.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/ui/brand.dart';
import 'package:mansao_dos_segredos/ui/capa_jogo.dart';

Widget _app(Widget home, {double escalaFonte = 1}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: turmoraTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(escalaFonte)),
      child: child!,
    ),
    home: home,
  );
}

void _tamanho(WidgetTester tester, Size tamanho) {
  tester.view.physicalSize = tamanho * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Future<void> _assentar(WidgetTester tester) async {
  // Entradas escalonadas + pulso do botão: avança o relógio sem
  // esperar a animação infinita assentar.
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  group('capa de cada jogo', () {
    for (final jogo in JogoTurmora.values) {
      testWidgets('${jogo.nome}: nome, subtítulo e chamada na tela', (
        tester,
      ) async {
        _tamanho(tester, const Size(390, 844));
        var entrou = 0;
        await tester.pumpWidget(
          _app(CapaJogoScreen(jogo: jogo, onEntrar: () => entrou++)),
        );
        await _assentar(tester);

        expect(find.text(jogo.nome), findsOneWidget);
        expect(find.text(jogo.subtitulo), findsOneWidget);
        expect(find.text(jogo.chamada), findsOneWidget);
        expect(find.text('Entrar'), findsOneWidget);
        expect(find.text('Como jogar'), findsOneWidget);
        expect(find.textContaining(jogo.jogadores), findsOneWidget);
        // Página simples: nada rolável na capa.
        expect(find.byType(Scrollable), findsNothing);
        expect(tester.takeException(), isNull);
        expect(entrou, 0);
      });
    }

    testWidgets('toque em qualquer lugar entra na primeira página', (
      tester,
    ) async {
      _tamanho(tester, const Size(390, 844));
      var entrou = 0;
      await tester.pumpWidget(
        _app(
          CapaJogoScreen(jogo: JogoTurmora.rabisco, onEntrar: () => entrou++),
        ),
      );
      await _assentar(tester);

      await tester.tapAt(const Offset(60, 420));
      expect(entrou, 1);
      await tester.tap(find.text('Entrar'));
      expect(entrou, 2);
    });

    testWidgets('como jogar é discreto e não entra no jogo', (tester) async {
      _tamanho(tester, const Size(390, 844));
      var entrou = 0;
      var guiou = 0;
      await tester.pumpWidget(
        _app(
          CapaJogoScreen(
            jogo: JogoTurmora.farsante,
            onEntrar: () => entrou++,
            onComoJogar: () => guiou++,
          ),
        ),
      );
      await _assentar(tester);

      await tester.tap(find.text('Como jogar'));
      expect(guiou, 1);
      expect(entrou, 0);
    });

    testWidgets('sem onComoJogar, abre o guia visual do jogo', (tester) async {
      _tamanho(tester, const Size(390, 844));
      await tester.pumpWidget(
        _app(CapaJogoScreen(jogo: JogoTurmora.stop, onEntrar: () {})),
      );
      await _assentar(tester);

      await tester.tap(find.text('Como jogar'));
      await _assentar(tester);
      // A folha do guia sobe com o objetivo do STOP.
      expect(
        find.textContaining('Preencher todas as categorias'),
        findsWidgets,
      );
    });
  });

  group('cabe sem rolagem', () {
    for (final (nome, tamanho, fonte) in [
      ('celular em pé', const Size(390, 844), 1.0),
      ('tela baixa em pé', const Size(320, 568), 1.0),
      ('deitada', const Size(800, 360), 1.0),
      ('deitada larga', const Size(915, 412), 1.0),
      ('fonte grande do sistema', const Size(390, 844), 1.6),
    ]) {
      testWidgets('$nome: as 6 capas cabem inteiras', (tester) async {
        _tamanho(tester, tamanho);
        for (final jogo in JogoTurmora.values) {
          await tester.pumpWidget(
            _app(
              CapaJogoScreen(jogo: jogo, onEntrar: () {}),
              escalaFonte: fonte,
            ),
          );
          await _assentar(tester);
          expect(
            tester.takeException(),
            isNull,
            reason: '${jogo.nome} estourou em $nome',
          );
          expect(find.byType(Scrollable), findsNothing);
          expect(find.text('Entrar'), findsOneWidget);
        }
      });
    }
  });

  group('abrirJogoComCapa', () {
    testWidgets('capa entra na primeira página e voltar pula a capa', (
      tester,
    ) async {
      _tamanho(tester, const Size(390, 844));
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => abrirJogoComCapa(
                    context,
                    jogo: JogoTurmora.codinome,
                    primeiraPagina: (_) => const Scaffold(
                      body: Center(child: Text('PRIMEIRA PÁGINA')),
                    ),
                  ),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await _assentar(tester);
      expect(find.text('CODINOME'), findsOneWidget);

      await tester.tap(find.text('Entrar'));
      await _assentar(tester);
      expect(find.text('PRIMEIRA PÁGINA'), findsOneWidget);
      expect(find.text('CODINOME'), findsNothing);

      // Voltar da primeira página vai direto para a origem.
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.pop();
      await _assentar(tester);
      expect(find.text('abrir'), findsOneWidget);
      expect(find.text('CODINOME'), findsNothing);
    });
  });

  group('JogoTurmora.porSlug', () {
    test('resolve os slugs do guia e da sala', () {
      expect(JogoTurmora.porSlug('ultima-palavra'), JogoTurmora.remate);
      expect(JogoTurmora.porSlug('complete-a-frase'), JogoTurmora.remate);
      expect(JogoTurmora.porSlug('stop'), JogoTurmora.stop);
      expect(JogoTurmora.porSlug('desenho'), JogoTurmora.rabisco);
      expect(JogoTurmora.porSlug('impostor'), JogoTurmora.farsante);
      expect(JogoTurmora.porSlug('mimica'), JogoTurmora.corpoFala);
      expect(JogoTurmora.porSlug('quem-sou-eu'), JogoTurmora.codinome);
      expect(JogoTurmora.porSlug('devaneio'), JogoTurmora.devaneio);
      expect(JogoTurmora.porSlug('golpe'), JogoTurmora.golpe);
      expect(JogoTurmora.porSlug('quiz'), isNull);
    });

    test('nomes e subtítulos são os decididos em 2026-12-19', () {
      expect(
        [for (final jogo in JogoTurmora.values) jogo.nome],
        ['REMATE', 'STOP', 'RABISCO', 'FARSANTE', 'CORPO FALA', 'CODINOME', 'DEVANEIO', 'GOLPE', 'PERFIL'],
      );
      expect(
        [for (final jogo in JogoTurmora.values) jogo.subtitulo],
        [
          'complete a frase',
          'categorias com a letra',
          'desenho em cadeia',
          'quem está blefando?',
          'mímica e palpite',
          'descubra quem você é',
          'dica, carta e sonho',
          'blefe, moedas e poder',
          'só as cartas, um celular só',
        ],
      );
    });
  });
}
