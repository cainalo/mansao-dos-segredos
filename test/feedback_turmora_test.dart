// Testes do sistema de feedback + ensinar jogando (frente E):
// botão que responde, rodapé consistente, barra de etapas, espera
// "quem falta", comemoração proporcional e guia de primeira vez
// dos seis jogos com marca persistida.
import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/ui/feedback_turmora.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget child, {bool movimentoReduzido = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: movimentoReduzido),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('botão principal e rodapé', () {
    testWidgets('toque chama som curto e ação, uma vez cada', (tester) async {
      var sons = 0;
      var acoes = 0;
      await tester.pumpWidget(
        _app(
          BotaoPrincipalTurmora(
            rotulo: 'Confirmar',
            aoTocarSom: () => sons++,
            onPressed: () => acoes++,
          ),
        ),
      );
      await tester.tap(find.text('Confirmar'));
      await tester.pump();
      expect(sons, 1);
      expect(acoes, 1);
    });

    testWidgets('desabilitado não toca som nem chama ação', (tester) async {
      var sons = 0;
      await tester.pumpWidget(
        _app(
          BotaoPrincipalTurmora(
            rotulo: 'Enviar',
            aoTocarSom: () => sons++,
            onPressed: null,
          ),
        ),
      );
      await tester.tap(find.text('Enviar'));
      await tester.pump();
      expect(sons, 0);
      expect(find.text('Enviar'), findsOneWidget);
    });

    testWidgets('pressionar comprime; redução de movimento não comprime', (
      tester,
    ) async {
      Future<double> escalaAoPressionar({required bool reduzido}) async {
        await tester.pumpWidget(
          _app(
            BotaoPrincipalTurmora(rotulo: 'Confirmar', onPressed: () {}),
            movimentoReduzido: reduzido,
          ),
        );
        final gesto = await tester.startGesture(
          tester.getCenter(find.text('Confirmar')),
        );
        await tester.pump(const Duration(milliseconds: 200));
        final escala = tester
            .widget<AnimatedScale>(find.byType(AnimatedScale).first)
            .scale;
        await gesto.up();
        await tester.pump();
        return escala;
      }

      expect(await escalaAoPressionar(reduzido: false), lessThan(1));
      expect(await escalaAoPressionar(reduzido: true), 1);
    });

    testWidgets('rodapé: principal no mesmo lugar com ou sem voltar/placar', (
      tester,
    ) async {
      Future<Rect> retanguloPrincipal({required bool comRedondos}) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              bottomNavigationBar: RodapeTurmora(
                rotuloPrincipal: 'Confirmar',
                onPrincipal: () {},
                onVoltar: comRedondos ? () {} : null,
                onPlacar: comRedondos ? () {} : null,
              ),
            ),
          ),
        );
        await tester.pump();
        return tester.getRect(find.byType(BotaoPrincipalTurmora));
      }

      final sem = await retanguloPrincipal(comRedondos: false);
      final com = await retanguloPrincipal(comRedondos: true);
      expect(com, sem);
      // Voltar e placar existem como botões semânticos próprios.
      expect(find.bySemanticsLabel('Voltar'), findsOneWidget);
      expect(find.bySemanticsLabel('Placar'), findsOneWidget);
    });
  });

  group('barra de etapas', () {
    testWidgets('mostra etapa, rótulo e grampa fora do intervalo', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const SizedBox(
            width: 320,
            child: BarraEtapasTurmora(
              etapaAtual: 9,
              totalEtapas: 3,
              rotulos: ['Escreva', 'Vote', 'Revele'],
            ),
          ),
        ),
      );
      expect(find.text('Etapa 3 de 3'), findsOneWidget);
      expect(find.text('Revele'), findsOneWidget);
      expect(find.bySemanticsLabel('Etapa 3 de 3: Revele'), findsOneWidget);
    });
  });

  group('espera quem falta', () {
    const jogadores = [
      JogadorEsperaTurmora(
        nome: 'Ana',
        avatarId: 'raposa',
        corId: 'coral',
        confirmado: true,
        voce: true,
      ),
      JogadorEsperaTurmora(
        nome: 'Bia',
        avatarId: 'coruja',
        corId: 'azul',
        confirmado: false,
      ),
      JogadorEsperaTurmora(
        nome: 'Caio',
        avatarId: 'gato',
        corId: 'verde',
        confirmado: false,
      ),
    ];

    test('resumo de quem falta', () {
      expect(resumoQuemFaltaTurmora(jogadores), 'Faltam Bia e Caio');
      expect(
        resumoQuemFaltaTurmora(const [
          JogadorEsperaTurmora(
            nome: 'Ana',
            avatarId: 'raposa',
            corId: 'coral',
            confirmado: true,
          ),
        ]),
        'Todo mundo confirmou!',
      );
      expect(
        resumoQuemFaltaTurmora([
          for (var i = 0; i < 5; i++)
            JogadorEsperaTurmora(
              nome: 'Jogador $i',
              avatarId: 'gato',
              corId: 'azul',
              confirmado: false,
            ),
        ]),
        'Faltam 5 pessoas',
      );
    });

    testWidgets('confirmado aceso com selo, faltante apagado', (tester) async {
      await tester.pumpWidget(
        _app(
          const SizedBox(
            width: 360,
            child: EsperaQuemFaltaTurmora(jogadores: jogadores),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Esperando a turma…'), findsOneWidget);
      expect(find.text('Faltam Bia e Caio'), findsOneWidget);
      expect(find.text('Ana (você)'), findsOneWidget);
      // Um selo ✓ só para quem confirmou.
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      // Faltantes apagados: opacidade baixa + filtro cinza.
      final opacidades = tester
          .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
          .map((w) => w.opacity)
          .toList();
      expect(opacidades, containsAll(<double>[1, 0.38, 0.38]));
      expect(find.byType(ColorFiltered), findsNWidgets(2));
    });
  });

  group('comemoração proporcional', () {
    test('regra de proporção e quantidade de confete', () {
      expect(
        comemoracaoParaResultado(venceuPartida: true),
        NivelComemoracaoTurmora.grande,
      );
      expect(
        comemoracaoParaResultado(venceuPartida: false, podio: true),
        NivelComemoracaoTurmora.media,
      );
      expect(
        comemoracaoParaResultado(venceuPartida: false),
        NivelComemoracaoTurmora.pequena,
      );
      expect(
        quantidadeConfeteTurmora(NivelComemoracaoTurmora.pequena),
        lessThan(quantidadeConfeteTurmora(NivelComemoracaoTurmora.media)),
      );
      expect(
        quantidadeConfeteTurmora(NivelComemoracaoTurmora.media),
        lessThan(quantidadeConfeteTurmora(NivelComemoracaoTurmora.grande)),
      );
    });

    testWidgets('grande mostra título e toca o som uma vez', (tester) async {
      var sons = 0;
      await tester.pumpWidget(
        _app(
          SizedBox(
            width: 360,
            height: 640,
            child: ComemoracaoTurmora(
              nivel: NivelComemoracaoTurmora.grande,
              titulo: 'Você venceu!',
              subtitulo: 'Campeão da noite',
              aoTocarSom: () => sons++,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Você venceu!'), findsOneWidget);
      expect(find.text('Campeão da noite'), findsOneWidget);
      expect(sons, 1);
      await tester.pumpAndSettle();
      expect(sons, 1, reason: 'som de vitória não pode repetir');
    });

    testWidgets('redução de movimento: sem animação pendente', (tester) async {
      await tester.pumpWidget(
        _app(
          const SizedBox(
            width: 360,
            height: 640,
            child: ComemoracaoTurmora(
              nivel: NivelComemoracaoTurmora.media,
              titulo: 'Pódio!',
            ),
          ),
          movimentoReduzido: true,
        ),
      );
      await tester.pump();
      expect(find.text('Pódio!'), findsOneWidget);
      // Se o confete estivesse caindo, isto estouraria o tempo.
      await tester.pumpAndSettle();
    });
  });

  group('guia de primeira vez', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('3 cartões curtos para cada um dos seis jogos', () {
      expect(guiaPrimeiraVezTurmora.keys, containsAll(JogoGuiaTurmora.values));
      for (final jogo in JogoGuiaTurmora.values) {
        final cartoes = guiaPrimeiraVezTurmora[jogo]!;
        expect(cartoes.length, 3, reason: jogo.nome);
        for (final cartao in cartoes) {
          expect(cartao.titulo.trim(), isNotEmpty, reason: jogo.nome);
          expect(cartao.texto.trim(), isNotEmpty, reason: jogo.nome);
          // Curto de verdade: nada de parede de regras.
          expect(
            cartao.texto.length,
            lessThanOrEqualTo(180),
            reason: '${jogo.nome}: ${cartao.titulo}',
          );
        }
      }
    });

    test('slugs antigos e novos resolvem para o mesmo jogo', () {
      expect(JogoGuiaTurmora.porSlug('remate'), JogoGuiaTurmora.remate);
      expect(JogoGuiaTurmora.porSlug('ultima-palavra'), JogoGuiaTurmora.remate);
      expect(
        JogoGuiaTurmora.porSlug('complete-a-frase'),
        JogoGuiaTurmora.remate,
      );
      expect(JogoGuiaTurmora.porSlug('stop'), JogoGuiaTurmora.stop);
      expect(JogoGuiaTurmora.porSlug('desenho'), JogoGuiaTurmora.rabisco);
      expect(JogoGuiaTurmora.porSlug('impostor'), JogoGuiaTurmora.farsante);
      expect(JogoGuiaTurmora.porSlug('mimica'), JogoGuiaTurmora.corpoFala);
      expect(JogoGuiaTurmora.porSlug('quem-sou-eu'), JogoGuiaTurmora.codinome);
      expect(JogoGuiaTurmora.porSlug('quiz'), isNull);
    });

    test('marca de visto é por jogo e persiste', () async {
      expect(
        await PrimeiraVezTurmora.deveMostrar(JogoGuiaTurmora.stop),
        isTrue,
      );
      await PrimeiraVezTurmora.marcarVisto(JogoGuiaTurmora.stop);
      expect(await PrimeiraVezTurmora.jaViu(JogoGuiaTurmora.stop), isTrue);
      // Marcar um jogo não marca os outros.
      expect(await PrimeiraVezTurmora.jaViu(JogoGuiaTurmora.remate), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getBool(PrimeiraVezTurmora.chave(JogoGuiaTurmora.stop)),
        isTrue,
      );
      await PrimeiraVezTurmora.limpar(JogoGuiaTurmora.stop);
      expect(await PrimeiraVezTurmora.jaViu(JogoGuiaTurmora.stop), isFalse);
    });

    testWidgets('um cartão por vez, pular sempre visível, conclui e marca', (
      tester,
    ) async {
      var concluiu = 0;
      await tester.pumpWidget(
        _app(
          SizedBox(
            width: 380,
            child: GuiaPrimeiraVezTurmora(
              jogo: JogoGuiaTurmora.farsante,
              onConcluir: () => concluiu++,
            ),
          ),
        ),
      );
      final cartoes = guiaPrimeiraVezTurmora[JogoGuiaTurmora.farsante]!;
      expect(find.text(cartoes[0].titulo), findsOneWidget);
      expect(find.text(cartoes[1].titulo), findsNothing);
      expect(find.text('Pular'), findsOneWidget);

      await tester.tap(find.text('Entendi, próximo'));
      await tester.pumpAndSettle();
      expect(find.text(cartoes[1].titulo), findsOneWidget);
      expect(find.text('Pular'), findsOneWidget);

      await tester.tap(find.text('Entendi, próximo'));
      await tester.pumpAndSettle();
      expect(find.text(cartoes[2].titulo), findsOneWidget);
      expect(find.text('Bora jogar!'), findsOneWidget);
      expect(find.text('Pular'), findsOneWidget);

      await tester.tap(find.text('Bora jogar!'));
      await tester.pumpAndSettle();
      expect(concluiu, 1);
      expect(await PrimeiraVezTurmora.jaViu(JogoGuiaTurmora.farsante), isTrue);
    });

    testWidgets('pular marca como visto e chama onPular', (tester) async {
      var pulou = 0;
      var concluiu = 0;
      await tester.pumpWidget(
        _app(
          SizedBox(
            width: 380,
            child: GuiaPrimeiraVezTurmora(
              jogo: JogoGuiaTurmora.codinome,
              onConcluir: () => concluiu++,
              onPular: () => pulou++,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Pular'));
      await tester.pumpAndSettle();
      expect(pulou, 1);
      expect(concluiu, 0);
      expect(await PrimeiraVezTurmora.jaViu(JogoGuiaTurmora.codinome), isTrue);
    });

    testWidgets('helper mostra só na primeira vez; forcar mostra de novo', (
      tester,
    ) async {
      late BuildContext contexto;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              contexto = context;
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      );

      final primeira = mostrarGuiaPrimeiraVezTurmora(
        contexto,
        JogoGuiaTurmora.rabisco,
      );
      await tester.pumpAndSettle();
      expect(find.text('RABISCO · primeira vez'), findsOneWidget);
      await tester.tap(find.text('Pular'));
      await tester.pumpAndSettle();
      expect(await primeira, isTrue);

      // Segunda vez: já visto, não mostra.
      expect(
        await mostrarGuiaPrimeiraVezTurmora(contexto, JogoGuiaTurmora.rabisco),
        isFalse,
      );
      await tester.pumpAndSettle();
      expect(find.text('RABISCO · primeira vez'), findsNothing);

      // Forçado (rever o guia): mostra mesmo já visto.
      final forcado = mostrarGuiaPrimeiraVezTurmora(
        contexto,
        JogoGuiaTurmora.rabisco,
        forcar: true,
      );
      await tester.pumpAndSettle();
      expect(find.text('RABISCO · primeira vez'), findsOneWidget);
      await tester.tap(find.text('Pular'));
      await tester.pumpAndSettle();
      expect(await forcado, isTrue);
    });

    testWidgets('guia cabe deitado, sem rolagem', (tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late BuildContext contexto;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              contexto = context;
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      );
      final mostrado = mostrarGuiaPrimeiraVezTurmora(
        contexto,
        JogoGuiaTurmora.corpoFala,
      );
      await tester.pumpAndSettle();
      expect(find.text('Pular'), findsOneWidget);
      expect(find.text('Entendi, próximo'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Pular'));
      await tester.pumpAndSettle();
      expect(await mostrado, isTrue);
    });
  });
}
