import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mansao_dos_segredos/ui/game_guide.dart';
import 'package:mansao_dos_segredos/ui/home_screen.dart';
import 'package:mansao_dos_segredos/ui/stop_screen.dart';

/// Telas do Stop: card limpo na home, ações dentro do jogo,
/// explicação da rodada só no toque (roleta da letra), escrita com
/// STOP habilitando ao preencher tudo, validação votando e
/// confirmando (tempo só na escrita: validação e placar avançam
/// pela confirmação de todos) e solo simulado de ponta a ponta.

Future<void> _preparar(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
  tester.view.physicalSize = const Size(480, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Visão falsa da partida, no contrato do motor, que reage às ações
/// da tela como o anfitrião reagiria (resposta, voto, confirmar).
class _PartidaFalsa extends StatefulWidget {
  const _PartidaFalsa({required this.viewInicial, required this.acoes});

  final Map<String, Object?> viewInicial;
  final List<Map<String, Object?>> acoes;

  @override
  State<_PartidaFalsa> createState() => _PartidaFalsaState();
}

class _PartidaFalsaState extends State<_PartidaFalsa> {
  late Map<String, Object?> view = Map.of(widget.viewInicial);

  void _aoAgir(Map<String, Object?> acao) {
    widget.acoes.add(acao);
    setState(() {
      switch (acao['tipo']) {
        case 'resposta':
          final minhas = Map<String, Object?>.of(
            (view['minhasRespostas'] as Map).cast<String, Object?>(),
          );
          minhas[acao['categoriaId'] as String] = acao['texto'];
          view['minhasRespostas'] = minhas;
          final preenchidas = minhas.values
              .where((t) => t is String && t.trim().isNotEmpty)
              .length;
          view['preenchidas'] = preenchidas;
          view['possoStop'] =
              preenchidas >= (view['categorias'] as List).length;
        case 'alternar_validacao':
          final respostas = [
            for (final r in (view['validacaoRespostas'] as List))
              Map<String, Object?>.of((r as Map).cast<String, Object?>()),
          ];
          for (final resposta in respostas) {
            if (resposta['grupoId'] == acao['grupoId']) {
              final marcada = !(resposta['minhaMarca'] == true);
              resposta['minhaMarca'] = marcada;
              resposta['marcasInverter'] =
                  (resposta['marcasInverter'] as int) + (marcada ? 1 : -1);
              final votantes = resposta['votantes'] as int;
              final inverte =
                  (resposta['marcasInverter'] as int) * 2 > votantes;
              resposta['validaParcial'] =
                  (resposta['padraoValida'] == true) != inverte;
            }
          }
          view['validacaoRespostas'] = respostas;
        case 'confirmar':
          view['confirmados'] = ['voce'];
          view['euConfirmei'] = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: StopView(view: view, isHost: true, onAction: _aoAgir),
      ),
    );
  }
}

Map<String, Object?> _viewEscrita() => {
  'gameId': 'stop',
  'fase': 'escrita',
  'rodada': 1,
  'totalRodadas': 5,
  'letra': 'M',
  'categorias': [
    {'id': 'nome', 'nome': 'Nome de pessoa'},
    {'id': 'animal', 'nome': 'Animal'},
    {'id': 'comida', 'nome': 'Comida'},
  ],
  'segundosRestantes': 90,
  'relogioPausado': true,
  'minhasRespostas': {'nome': '', 'animal': '', 'comida': ''},
  'preenchidas': 0,
  'possoStop': false,
  'stopPor': null,
  'gracaRestante': null,
  'jogadores': [
    {
      'jogadorId': 'voce',
      'nome': 'Você',
      'personagem': 0,
      'cor': 0,
      'souEu': true,
      'conectado': true,
    },
    {
      'jogadorId': 'bia',
      'nome': 'Bia',
      'personagem': 1,
      'cor': 4,
      'souEu': false,
      'conectado': true,
    },
  ],
};

Map<String, Object?> _viewValidacao() => {
  ..._viewEscrita(),
  'fase': 'validacao',
  'segundosRestantes': 0,
  'relogioPausado': false,
  'stopPor': 'bia',
  'validacaoCategoria': 0,
  'validacaoTotal': 3,
  'validacaoCategoriaId': 'nome',
  'validacaoCategoriaNome': 'Nome de pessoa',
  // Validação anônima e agrupada: card sem nome/avatar/cor de autor.
  'validacaoRespostas': [
    {
      'grupoId': 'grupo:maria',
      'texto': 'Maria',
      'quantidade': 1,
      'repetida': false,
      'padraoValida': true,
      'validaParcial': true,
      'minhaMarca': false,
      'marcasInverter': 0,
      'votantes': 1,
      'precisaParaInverter': 1,
      'possoVotar': false,
      'minhaResposta': true,
    },
    {
      'grupoId': 'grupo:marta',
      'texto': 'Marta',
      'quantidade': 1,
      'repetida': false,
      'padraoValida': true,
      'validaParcial': true,
      'minhaMarca': false,
      'marcasInverter': 0,
      'votantes': 1,
      'precisaParaInverter': 1,
      'possoVotar': true,
      'minhaResposta': false,
    },
  ],
  'confirmados': <String>[],
  'todosConfirmaram': false,
};

void main() {
  group('home e setup do Stop', () {
    testWidgets('card limpo do Stop na home, abaixo do Complete a frase', (
      tester,
    ) async {
      await _preparar(tester);
      await tester.pumpWidget(const MaterialApp(home: TurmoraHomeScreen()));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));

      await tester.ensureVisible(find.text('STOP'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('REMATE'), findsOneWidget);
      expect(find.text('STOP'), findsOneWidget);
      // Os dois cards mostram só nome + jogadores.
      expect(find.text('1 a 12 jogadores'), findsNWidgets(8));
      expect(find.byTooltip('Como jogar'), findsNWidgets(8));
    });

    testWidgets('como jogar do Stop abre o guia sem entrar no jogo', (
      tester,
    ) async {
      await _preparar(tester);
      await tester.pumpWidget(const MaterialApp(home: TurmoraHomeScreen()));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));

      // 6 cards na home: Complete a frase, Stop, Desenho, Impostor,
      // Mímica, Quem sou eu — o "Como jogar" do Stop é o segundo.
      await tester.ensureVisible(find.byTooltip('Como jogar').at(1));
      await tester.pump(const Duration(milliseconds: 400));
      // O card para sob a casca flutuante; rola um pouco de volta
      // para o botão do guia ficar tocável.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 160));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byTooltip('Como jogar').at(1));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));

      expect(
        find.textContaining('Preencher todas as categorias'),
        findsOneWidget,
      );
      expect(find.byType(StopSetupScreen), findsNothing);
    });

    testWidgets('tocar no card abre o setup com ações dentro do jogo', (
      tester,
    ) async {
      await _preparar(tester);
      await tester.pumpWidget(const MaterialApp(home: TurmoraHomeScreen()));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));

      await tester.tap(find.text('STOP'));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));
      // Capa primeiro; toque entra, guia de 1ª vez pode vir por cima.
      expect(find.text('Entrar'), findsOneWidget);
      await tester.tap(find.text('Entrar'));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));
      if (find.text('Pular').evaluate().isNotEmpty) {
        await tester.tap(find.text('Pular'));
        await tester.pump(const Duration(milliseconds: 800));
      }

      expect(find.byType(StopSetupScreen), findsOneWidget);
      // Fluxo invertido: primeiro decide como jogar.
      expect(find.text('Como você quer jogar?'), findsOneWidget);
      expect(find.text('Jogar sozinho (simulado)'), findsOneWidget);
      expect(find.text('Entrar numa sala'), findsOneWidget);
      expect(find.byTooltip('Como jogar'), findsOneWidget);
      await tester.ensureVisible(find.text('Criar sala'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Criar sala'));
      await tester.pump(const Duration(milliseconds: 800));
      // Configuração por etapas: modo primeiro.
      expect(find.text('MONTE A PARTIDA'), findsOneWidget);
      expect(find.text('Clássico'), findsOneWidget);
      expect(find.text('Polêmico leve'), findsOneWidget);

      // Etapa das categorias: anfitrião monta a lista a partir das
      // sugestões do jogo (mais de 20) e das da turma.
      await tester.ensureVisible(find.text('Continuar: Categorias'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Continuar: Categorias'));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('Monte a lista de categorias'), findsOneWidget);
      expect(find.textContaining('Sugestões do jogo'), findsOneWidget);
      expect(find.text('Marcar 12 do tema'), findsOneWidget);
      expect(find.text('Categorias da turma'), findsOneWidget);
      expect(find.text('Criar categoria da turma'), findsOneWidget);
      expect(find.text('Sugestões para inspirar'), findsOneWidget);
      // Nada imposto: começa com zero escolhidas e aviso claro.
      expect(
        find.textContaining('0 de 6 categorias escolhidas'),
        findsOneWidget,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('Marcar 12 do tema')),
        alignment: 0.4,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marcar 12 do tema'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('12 categorias escolhidas'), findsOneWidget);

      // Etapa do ritmo: rodadas, tempo e categorias por rodada.
      await tester.ensureVisible(find.text('Continuar: Ritmo'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Continuar: Ritmo'));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('Rodadas'), findsOneWidget);
      expect(find.text('Tempo para escrever'), findsOneWidget);
      expect(find.text('Categorias por rodada'), findsOneWidget);

      // Etapa das letras: só boas ou com difíceis.
      await tester.ensureVisible(find.text('Continuar: Letras'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Continuar: Letras'));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('Só letras boas'), findsOneWidget);
      expect(find.text('Com letras difíceis'), findsOneWidget);
      await tester.tap(find.text('Com letras difíceis'));
      await tester.pump(const Duration(milliseconds: 400));

      // Resumo: só a ação do modo escolhido (criar sala).
      await tester.ensureVisible(find.text('Continuar: Resumo'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Continuar: Resumo'));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('Resumo da partida'), findsOneWidget);
      expect(find.text('Letras difíceis'), findsWidgets);
      expect(find.text('Entram no sorteio'), findsOneWidget);
      expect(find.text('Criar sala e mostrar QR codes'), findsOneWidget);
      expect(find.text('Jogar sozinho (simulado)'), findsNothing);
    });

    testWidgets('criar categoria da turma guarda no aparelho e marca', (
      tester,
    ) async {
      await _preparar(tester);
      await tester.pumpWidget(const MaterialApp(home: StopSetupScreen()));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.ensureVisible(find.text('Criar sala'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Criar sala'));
      await tester.pump(const Duration(milliseconds: 800));

      await tester.ensureVisible(find.text('Continuar: Categorias'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Continuar: Categorias'));
      await tester.pump(const Duration(milliseconds: 800));

      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'Apelido do vizinho');
      await tester.ensureVisible(find.text('Guardar e usar nesta partida'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Guardar e usar nesta partida'));
      await tester.pump(const Duration(milliseconds: 800));

      // Aparece guardada/marcada e persistiu no aparelho.
      expect(find.text('Apelido do vizinho'), findsWidgets);
      expect(find.text('Categorias da turma'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString('turmora_stop_categorias_turma_v1'),
        contains('Apelido do vizinho'),
      );

      // Apagar remove da lista e do aparelho.
      await tester.ensureVisible(find.byTooltip('Apagar categoria guardada'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byTooltip('Apagar categoria guardada'));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('Apelido do vizinho'), findsNothing);
      expect(
        prefs.getString('turmora_stop_categorias_turma_v1'),
        isNot(contains('Apelido do vizinho')),
      );
    });

    testWidgets('categoria guardada volta na próxima abertura', (tester) async {
      await _preparar(tester);
      SharedPreferences.setMockInitialValues({
        'turmora_som_mudo': true,
        'turmora_stop_categorias_turma':
            '[{"id":"turma_superpoder_inutil","nome":"Superpoder inútil",'
            '"criadaEm":"2026-12-17T12:00:00.000"}]',
      });
      await tester.pumpWidget(const MaterialApp(home: StopSetupScreen()));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.ensureVisible(find.text('Criar sala'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Criar sala'));
      await tester.pump(const Duration(milliseconds: 800));

      await tester.ensureVisible(find.text('Continuar: Categorias'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Continuar: Categorias'));
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('Categorias da turma'), findsOneWidget);
      // Guardada + sugestão com o mesmo nome.
      expect(find.text('Superpoder inútil'), findsWidgets);
      expect(find.byTooltip('Apagar categoria guardada'), findsOneWidget);
    });

    testWidgets('jogar sozinho abre bots e ritmo', (tester) async {
      await _preparar(tester);
      await tester.pumpWidget(const MaterialApp(home: StopSetupScreen()));
      await tester.pump(const Duration(milliseconds: 800));

      await tester.ensureVisible(find.text('Jogar sozinho (simulado)'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Jogar sozinho (simulado)'));
      await tester.pump(const Duration(milliseconds: 800));

      // Configura depois de decidir: etapas até o resumo e só então
      // a ação do modo escolhido abre o setup de bots.
      for (final etapa in ['Categorias', 'Ritmo', 'Letras', 'Resumo']) {
        await tester.ensureVisible(find.text('Continuar: $etapa'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('Continuar: $etapa'));
        await tester.pump(const Duration(milliseconds: 800));
      }
      await tester.ensureVisible(find.text('Jogar sozinho (simulado)'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Jogar sozinho (simulado)'));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.byType(StopSoloSetupScreen), findsOneWidget);
      expect(find.text('Jogadores simulados'), findsOneWidget);
      expect(find.text('5 bots'), findsOneWidget);
      expect(find.text('Ritmo rápido para testar'), findsOneWidget);
      // Bots sugerem categorias e o humano escolhe.
      await tester.scrollUntilVisible(
        find.text('Sugestões dos bots'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Sugestões dos bots'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Começar partida solo'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Começar partida solo'), findsOneWidget);
    });

    test('guia do Stop pelo slug', () {
      final guide = gameGuideBySlug('stop');
      expect(guide, isNotNull);
      expect(guide!.title, 'STOP');
      expect(guide.subtitle, 'categorias com a letra');
      expect(guide.capa, 'assets/images/stop/capa.webp');
      expect(turmoraGameGuides.length, 8);
    });
  });

  group('partida do Stop', () {
    testWidgets('explicação da rodada só avança no toque, com roleta', (
      tester,
    ) async {
      await _preparar(tester);
      final acoes = <Map<String, Object?>>[];
      await tester.pumpWidget(
        _PartidaFalsa(viewInicial: _viewEscrita(), acoes: acoes),
      );
      await tester.pump();
      await tester.pump();

      // Explicação aberta, cena avisada (relógio pausado).
      expect(find.text('RODADA 1 DE 5'), findsOneWidget);
      expect(acoes.map((a) => a['tipo']), contains('cena_aberta'));

      // Tempo passando NÃO sai da explicação: a roleta para na letra
      // e a tela espera o toque.
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('A letra é M!'), findsOneWidget);
      expect(find.text('Toque para começar a escrever'), findsOneWidget);
      // Os campos estão atrás da explicação: não dá para tocar neles.
      expect(find.byType(TextField).hitTestable(), findsNothing);

      await tester.tap(find.text('Toque para começar a escrever'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(acoes.map((a) => a['tipo']), contains('cena_fechada'));
      expect(find.text('Escreva com a letra M'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(3));
    });

    testWidgets('escrita preenche e o STOP habilita', (tester) async {
      await _preparar(tester);
      final acoes = <Map<String, Object?>>[];
      await tester.pumpWidget(
        _PartidaFalsa(viewInicial: _viewEscrita(), acoes: acoes),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));
      await tester.tap(find.text('Toque para começar a escrever'));
      await tester.pump(const Duration(milliseconds: 600));

      // STOP desabilitado enquanto falta categoria.
      expect(find.textContaining('STOP! · faltam 3'), findsOneWidget);

      final campos = find.byType(TextField);
      await tester.enterText(campos.at(0), 'Maria');
      await tester.enterText(campos.at(1), 'Macaco');
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('STOP! · faltam 1'), findsOneWidget);

      await tester.enterText(campos.at(2), 'Maçã');
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('STOP!'), findsOneWidget);
      // Respostas enviadas ao anfitrião.
      expect(
        acoes.where((a) => a['tipo'] == 'resposta').length,
        greaterThanOrEqualTo(3),
      );

      await tester.tap(find.text('STOP!'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(acoes.map((a) => a['tipo']), contains('stop'));

      // Enviar é enviar: respostas travadas, sem editar e sem
      // botão extra de confirmar na escrita.
      expect(find.text('Respostas enviadas e travadas'), findsOneWidget);
      expect(find.textContaining('Confirmar'), findsNothing);
      for (final campo in tester.widgetList<TextField>(
        find.byType(TextField),
      )) {
        expect(campo.enabled, isFalse);
      }
    });

    testWidgets('quem deu STOP vê a folha travada aguardando', (tester) async {
      await _preparar(tester);
      final acoes = <Map<String, Object?>>[];
      final view = _viewEscrita()
        ..['stopPor'] = 'voce'
        ..['gracaRestante'] = 5
        ..['minhasRespostas'] = {
          'nome': 'Maria',
          'animal': 'Macaco',
          'comida': 'Maçã',
        }
        ..['preenchidas'] = 3;
      await tester.pumpWidget(_PartidaFalsa(viewInicial: view, acoes: acoes));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));
      await tester.tap(find.text('Toque para começar a escrever'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Respostas enviadas e travadas'), findsOneWidget);
      expect(
        find.textContaining('Aguardando os outros terminarem'),
        findsOneWidget,
      );
      expect(find.textContaining('Confirmar'), findsNothing);
      for (final campo in tester.widgetList<TextField>(
        find.byType(TextField),
      )) {
        expect(campo.enabled, isFalse);
      }
    });

    testWidgets('validação: sem botões, clique derruba e desfaz, '
        'confirma sem relógio', (tester) async {
      await _preparar(tester);
      final acoes = <Map<String, Object?>>[];
      await tester.pumpWidget(
        _PartidaFalsa(viewInicial: _viewValidacao(), acoes: acoes),
      );
      await tester.pump();
      await tester.pump();

      // Transição de tela inteira, só sai no toque.
      expect(find.text('Bia deu STOP!'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Toque para validar'), findsOneWidget);
      await tester.tap(find.text('Toque para validar'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Vale ou não vale?'), findsOneWidget);
      expect(find.text('Nome de pessoa'), findsOneWidget);
      expect(find.text('Marta'), findsOneWidget);
      // Card anônimo: nenhum nome de autor na validação.
      expect(find.text('Bia'), findsNothing);
      expect(find.text('Você'), findsNothing);
      // Sem botões Vale/Não vale: o estado está no card (VALE) e
      // o clique no card inverte.
      expect(find.text('Vale'), findsNothing);
      expect(find.text('Não vale'), findsNothing);
      expect(find.text('VALE'), findsNWidgets(2));
      expect(find.textContaining('toque para derrubar'), findsOneWidget);
      // Sem cronômetro empurrando a validação.
      expect(
        find.text(
          '0 de 2 confirmaram · avança quando todos '
          'confirmarem, sem pressa',
        ),
        findsOneWidget,
      );

      // Clicar no card marca a inversão do grupo: com 1 votante,
      // a maioria derruba e o card vira NÃO VALE.
      await tester.tap(find.text('Marta'));
      await tester.pump(const Duration(milliseconds: 400));
      final clique = acoes.lastWhere((a) => a['tipo'] == 'alternar_validacao');
      expect(clique['grupoId'], 'grupo:marta');
      expect(clique.containsKey('jogadorId'), isFalse);
      expect(clique['categoriaId'], 'nome');
      expect(find.text('NÃO VALE'), findsOneWidget);
      expect(find.textContaining('você marcou'), findsOneWidget);

      // Clicar de novo desfaz: volta a valer.
      await tester.tap(find.text('Marta'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('NÃO VALE'), findsNothing);
      expect(find.text('VALE'), findsNWidgets(2));

      // Confirmar: etapa avança quando todos confirmarem.
      await tester.ensureVisible(find.text('Confirmar'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Confirmar'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(acoes.map((a) => a['tipo']), contains('confirmar'));
      expect(find.text('Confirmado · aguardando a turma'), findsOneWidget);
    });

    testWidgets('placar avança por confirmação de todos', (tester) async {
      await _preparar(tester);
      final acoes = <Map<String, Object?>>[];
      final view = _viewEscrita()
        ..['fase'] = 'placar'
        ..['placar'] = [
          {
            'jogadorId': 'bia',
            'nome': 'Bia',
            'personagem': 1,
            'cor': 4,
            'pontos': 35,
            'pontosRodada': 35,
            'souEu': false,
          },
          {
            'jogadorId': 'voce',
            'nome': 'Você',
            'personagem': 0,
            'cor': 0,
            'pontos': 20,
            'pontosRodada': 20,
            'souEu': true,
          },
        ]
        ..['confirmados'] = <String>[]
        ..['todosConfirmaram'] = false;
      await tester.pumpWidget(_PartidaFalsa(viewInicial: view, acoes: acoes));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Placar da rodada'), findsOneWidget);
      expect(find.text('35 pts'), findsOneWidget);
      expect(find.text('+35'), findsOneWidget);

      await tester.tap(find.text('Confirmar e continuar'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(acoes.map((a) => a['tipo']), contains('confirmar'));
      expect(find.text('Confirmado · aguardando a turma'), findsOneWidget);
    });

    testWidgets('pódio com avatares e revanche', (tester) async {
      await _preparar(tester);
      final acoes = <Map<String, Object?>>[];
      final view = _viewEscrita()
        ..['fase'] = 'fim'
        ..['rodada'] = 5
        ..['placar'] = [
          {
            'jogadorId': 'voce',
            'nome': 'Você',
            'personagem': 0,
            'cor': 0,
            'pontos': 120,
            'pontosRodada': 30,
            'souEu': true,
          },
          {
            'jogadorId': 'bia',
            'nome': 'Bia',
            'personagem': 1,
            'cor': 4,
            'pontos': 95,
            'pontosRodada': 20,
            'souEu': false,
          },
        ];
      await tester.pumpWidget(_PartidaFalsa(viewInicial: view, acoes: acoes));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Folha de ganhos (moedas/missões) por cima do pódio: fecha
      // no Continuar e a revanche continua um toque.
      if (find.text('Continuar').evaluate().isNotEmpty) {
        await tester.tap(find.text('Continuar'), warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      expect(find.text('Você venceu!'), findsOneWidget);
      expect(find.text('Revanche'), findsOneWidget);
      await tester.tap(find.text('Revanche'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(acoes.map((a) => a['tipo']), contains('revanche'));
    });

    test('orientação por fase: escrita em pé, votar e placar deitado', () {
      expect(orientacoesPreferidasStop('escrita'), [
        DeviceOrientation.portraitUp,
      ]);
      expect(orientacoesPreferidasStop('aguardando'), [
        DeviceOrientation.portraitUp,
      ]);
      for (final fase in ['validacao', 'placar', 'fim']) {
        expect(stopFaseDeitada(fase), isTrue);
        expect(orientacoesPreferidasStop(fase), [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      }
      expect(stopFaseDeitada('escrita'), isFalse);
    });

    testWidgets('validação deitada: tudo visível sem rolar e '
        'confirmar embaixo', (tester) async {
      await _preparar(tester);
      tester.view.physicalSize = const Size(915, 412);
      final acoes = <Map<String, Object?>>[];
      await tester.pumpWidget(
        _PartidaFalsa(viewInicial: _viewValidacao(), acoes: acoes),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Toque para validar'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Vale ou não vale?'), findsOneWidget);
      expect(find.text('Nome de pessoa'), findsOneWidget);
      expect(find.text('VALE'), findsNWidgets(2));
      expect(find.byType(Scrollable), findsNothing);
      // Confirmar visível sem rolar, mesmo deitado.
      expect(find.text('Confirmar').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Marta'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(acoes.map((a) => a['tipo']), contains('alternar_validacao'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('solo simulado abre a partida de verdade', (tester) async {
      await _preparar(tester);
      await tester.pumpWidget(const MaterialApp(home: StopSetupScreen()));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.ensureVisible(find.text('Jogar sozinho (simulado)'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Jogar sozinho (simulado)'));
      await tester.pump(const Duration(milliseconds: 800));

      // Configura depois de decidir: etapas até o resumo e só então
      // a ação do modo escolhido abre o setup de bots.
      for (final etapa in ['Categorias', 'Ritmo', 'Letras', 'Resumo']) {
        await tester.ensureVisible(find.text('Continuar: $etapa'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('Continuar: $etapa'));
        await tester.pump(const Duration(milliseconds: 800));
      }
      await tester.ensureVisible(find.text('Jogar sozinho (simulado)'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Jogar sozinho (simulado)'));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));

      // Sem categorias escolhidas não começa: marca as do tema.
      await tester.scrollUntilVisible(
        find.text('Marcar 12 do tema'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marcar 12 do tema'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.scrollUntilVisible(
        find.text('Começar partida solo'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Começar partida solo'));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(StopSoloGameScreen), findsOneWidget);

      // Explicação da rodada 1 com a roleta da letra.
      expect(find.textContaining('RODADA 1 DE'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1400));
      expect(find.text('Toque para começar a escrever'), findsOneWidget);
      await tester.tap(find.text('Toque para começar a escrever'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(TextField), findsWidgets);

      // Sai da partida (cancela o timer da sessão).
      await tester.tap(find.byTooltip('Sair da partida solo'));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(StopSoloSetupScreen), findsOneWidget);
    });
  });
}
