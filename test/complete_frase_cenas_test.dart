import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';
import 'package:mansao_dos_segredos/game/solo_session.dart';
import 'package:mansao_dos_segredos/multiplayer/complete_frase_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/ui/complete_frase_screen.dart';

/// Feedback do Cainã no aparelho (2026-12-17): as cenas de explicação
/// sumiam sozinhas sem dar tempo de ler, e na primeira rodada do modo
/// clássico a tela não rolava nem aceitava toque para responder.
///
/// Reformulação um contra um: cada jogador recebe 2 frases secretas
/// por rodada, responde uma por vez e vota confronto a confronto.
/// Na 3.3.0 não há apresentador nem overlays de vídeo/abertura/
/// votação/resultados/pódio: antes de cada rodada, uma única tela de
/// explicação que só avança no toque, com o relógio pausado.
///
/// Regras do Cainã (2026-12-17): tempo só na hora de responder;
/// enviou, travou (sem editar depois); revelação e resultados só
/// passam com todo mundo confirmando. Os testes de tela usam visão
/// falsa (mapas no contrato novo), então passam independentemente
/// do motor; os dois últimos guardam o contrato mantido do relógio
/// pausado durante a leitura da cena.

Map<String, Object?> _jogador(
  String id,
  String nome, {
  bool souEu = false,
  int pontos = 0,
}) => {
  'id': id,
  'nome': nome,
  'pontos': pontos,
  'pontosRodada': 0,
  'vitorias': 0,
  'pontosSerie': 0,
  'souEu': souEu,
  'anfitriao': souEu,
  'conectado': true,
  'jaRespondeu': false,
  'jaVotou': false,
};

List<Map<String, Object?>> get _jogadores => [
  _jogador('eu', 'Cainã', souEu: true),
  _jogador('ana', 'Ana'),
  _jogador('beto', 'Beto'),
  _jogador('cida', 'Cida'),
  _jogador('davi', 'Davi'),
  _jogador('elisa', 'Elisa'),
];

Map<String, Object?> _desafio(
  String id,
  String frase, {
  int itens = 1,
  String formato = 'completa',
  String categoria = 'Cotidiano',
}) => {
  'id': id,
  'frase': frase,
  'categoria': categoria,
  'formato': formato,
  'itens': itens,
  'limiteCaracteres': 80,
  'minhaResposta': null,
  'respondido': false,
  'travado': false,
  'editavel': true,
  'textoOriginal': frase,
  'minhaPronta': false,
  'temRespostaPronta': true,
};

Map<String, Object?> _baseView({
  required String fase,
  int rodada = 1,
  int itens = 1,
  Map<String, Object?> extra = const {},
}) => {
  'gameId': 'complete-a-frase',
  'fase': fase,
  'partida': 1,
  'rodada': rodada,
  'totalRodadas': 5,
  'ultimaRodada': false,
  'rodadaFinal': false,
  'rodadaFinalDobro': true,
  'multiplicadorPontos': 1,
  'modo': 'classico',
  'modoNome': 'Clássico',
  'modoDescricao': 'O programa completo.',
  'roboAtivo': true,
  'pontosPorVoto': 100,
  'bonusMaisVotada': 50,
  'categoriasAtivas': ['Cotidiano'],
  'clima': 'misto',
  'formato': itens >= 3 ? 'tripla' : 'completa',
  'nomeDesafio': itens >= 3 ? 'Rodada tripla' : 'Complete a frase',
  'regraDesafio': itens >= 3
      ? 'Cada frase pede três itens.'
      : 'Complete cada frase com o final mais engraçado.',
  'limiteCaracteres': 80,
  'umaPalavra': false,
  'itens': itens,
  'segundosRestantes': 60,
  'relogioPausado': false,
  'lendoCena': false,
  'tempoDaFase': 60,
  'souAnfitriao': false,
  'jogadores': _jogadores,
  'placar': _jogadores,
  'serie': const [],
  'regras': const {},
  'vencedores': const [],
  'vencedoresIds': const [],
  ...extra,
};

Object? _deepCopy(Object? value) {
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), _deepCopy(v)));
  }
  if (value is List) return [for (final item in value) _deepCopy(item)];
  return value;
}

/// Anfitrião de mentira: aplica as ações na visão falsa como o motor
/// faria (marca desafio respondido, registra o voto) e guarda tudo.
class _FakeGame extends StatefulWidget {
  const _FakeGame({required this.initialView, required this.actions});

  final Map<String, Object?> initialView;
  final List<Map<String, Object?>> actions;

  @override
  State<_FakeGame> createState() => _FakeGameState();
}

class _FakeGameState extends State<_FakeGame> {
  late final Map<String, Object?> _view =
      _deepCopy(widget.initialView) as Map<String, Object?>;

  void _onAction(Map<String, Object?> action) {
    widget.actions.add(action);
    setState(() {
      switch (action['kind']) {
        case 'responder':
          final desafios = (_view['meusDesafios'] as List)
              .cast<Map<String, Object?>>();
          for (final desafio in desafios) {
            if (desafio['id'] == action['desafioId']) {
              desafio['respondido'] = true;
              desafio['travado'] = true;
              desafio['editavel'] = false;
              desafio['minhaResposta'] = action['texto'];
            }
          }
          _view['respostasEnviadas'] =
              (_view['respostasEnviadas'] as int? ?? 0) + 1;
          if (desafios.every((d) => d['respondido'] == true)) {
            _view['quantosResponderam'] =
                (_view['quantosResponderam'] as int? ?? 0) + 1;
            _view['faltamResponder'] =
                (_view['faltamResponder'] as int? ?? 1) - 1;
          }
        case 'resposta_pronta':
          final desafios = (_view['meusDesafios'] as List)
              .cast<Map<String, Object?>>();
          for (final desafio in desafios) {
            if (desafio['id'] == action['desafioId']) {
              desafio['respondido'] = true;
              desafio['travado'] = true;
              desafio['editavel'] = false;
              desafio['minhaPronta'] = true;
              desafio['minhaResposta'] =
                  'resposta pronta de ${action['desafioId']}';
            }
          }
          _view['respostasEnviadas'] =
              (_view['respostasEnviadas'] as int? ?? 0) + 1;
          if (desafios.every((d) => d['respondido'] == true)) {
            _view['quantosResponderam'] =
                (_view['quantosResponderam'] as int? ?? 0) + 1;
            _view['faltamResponder'] =
                (_view['faltamResponder'] as int? ?? 1) - 1;
          }
        case 'votar':
          final confronto = _view['confrontoAtual'] as Map<String, Object?>;
          if (confronto['meuVoto'] == null) {
            _view['quantosVotaram'] =
                (_view['quantosVotaram'] as int? ?? 0) + 1;
            _view['faltamVotar'] = (_view['faltamVotar'] as int? ?? 1) - 1;
          }
          confronto['meuVoto'] = action['answerId'];
        case 'confirmar':
          _view['euConfirmei'] = true;
          _view['confirmados'] = ['eu'];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: CompleteFraseView(
          view: _view,
          isHost: false,
          onAction: _onAction,
        ),
      ),
    );
  }
}

Future<void> _pumpFake(
  WidgetTester tester,
  Map<String, Object?> view,
  List<Map<String, Object?>> actions, {
  double largura = 390,
}) async {
  tester.view.physicalSize = Size(largura, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_FakeGame(initialView: view, actions: actions));
  await tester.pump(const Duration(milliseconds: 300));
}

/// A frase é RichText (nome citado em destaque), então a busca é
/// pelo texto puro dos spans.
Finder _richTextContaining(String trecho) => find.byWidgetPredicate(
  (widget) => widget is RichText && widget.text.toPlainText().contains(trecho),
);

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump();
}

void main() {
  testWidgets('explicação única da rodada só avança no toque, sem '
      'apresentador; escrita é frase 1 de 2, depois frase 2 de 2, e '
      'termina na espera', (tester) async {
    final actions = <Map<String, Object?>>[];
    await _pumpFake(
      tester,
      _baseView(
        fase: 'escrita',
        extra: {
          'meusDesafios': [
            _desafio('d1', 'Quando a Ana chega na festa, ela sempre…'),
            _desafio('d2', 'Meu cachorro aprendeu a…'),
          ],
          'respostasEnviadas': 4,
          'totalRespostas': 12,
          'quantosResponderam': 2,
          'faltamResponder': 4,
        },
      ),
      actions,
    );

    // Uma única tela de explicação antes da rodada: sem apresentador,
    // sem balão, sem overlay de abertura para dispensar antes.
    expect(find.text('Continuar'), findsNothing);
    expect(find.textContaining('Turi'), findsNothing);
    expect(find.text('Entendi, vamos lá'), findsOneWidget);
    expect(find.textContaining('duas frases'), findsWidgets);
    expect(find.textContaining('um contra um'), findsWidgets);
    await tester.pump(const Duration(seconds: 12));
    expect(
      find.text('Entendi, vamos lá'),
      findsOneWidget,
      reason: 'a explicação do quadro não pode sair sozinha',
    );
    await tester.tap(find.text('Entendi, vamos lá'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    // Frase 1 de 2 (citando a Ana), um campo só, alcançável rolando.
    expect(find.textContaining('FRASE 1 DE 2'), findsOneWidget);
    expect(_richTextContaining('Quando a Ana chega'), findsWidgets);
    expect(find.byType(TextField), findsOneWidget);
    await tester.ensureVisible(find.byType(TextField));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(
      find.byType(TextField),
      'traz bolo e some com o último pedaço',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await _tapVisible(tester, find.text('Enviar resposta'));
    await tester.pump(const Duration(milliseconds: 800));

    // Enviou a primeira: cai direto na frase 2 de 2.
    expect(find.textContaining('FRASE 2 DE 2'), findsOneWidget);
    expect(find.textContaining('Frase 1 · respondida'), findsOneWidget);
    await tester.ensureVisible(find.byType(TextField));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField), 'abrir a geladeira sozinho');
    await tester.pump(const Duration(milliseconds: 300));
    await _tapVisible(tester, find.text('Enviar resposta'));
    await tester.pump(const Duration(milliseconds: 800));

    // As duas respondidas: espera simples mostrando quantos faltam
    // e as respostas travadas — enviou, travou, sem editar depois.
    expect(find.text('Tudo respondido!'), findsOneWidget);
    expect(find.textContaining('Faltam 3 jogadores'), findsOneWidget);
    expect(find.text('ENVIADA · TRAVADA'), findsNWidgets(2));
    expect(
      find.text('Enviou, travou: as respostas ficam assim até os confrontos.'),
      findsOneWidget,
    );
    expect(find.textContaining('Editar frase'), findsNothing);
    expect(find.byType(TextField), findsNothing);

    // Ações no contrato novo, uma por frase, e cenas avisadas para
    // pausar o relógio durante a leitura.
    final respostas = actions.where((a) => a['kind'] == 'responder').toList();
    expect(respostas, hasLength(2));
    expect(respostas[0]['desafioId'], 'd1');
    expect(respostas[0]['texto'], 'traz bolo e some com o último pedaço');
    expect(respostas[1]['desafioId'], 'd2');
    expect(respostas[1]['texto'], 'abrir a geladeira sozinho');
    final kinds = [for (final action in actions) action['kind']];
    expect(kinds, contains('cena_aberta'));
    expect(kinds.lastIndexOf('cena_fechada'), greaterThan(0));
  });

  testWidgets('votação mostra o confronto anônimo, vota '
      'e pode trocar o voto', (tester) async {
    final actions = <Map<String, Object?>>[];
    await _pumpFake(
      tester,
      _baseView(
        fase: 'votacao',
        rodada: 2,
        extra: {
          'confrontoAtual': {
            'indice': 2,
            'total': 6,
            'frase': 'O pior presente de aniversário é…',
            'categoria': 'Cotidiano',
            'formato': 'completa',
            'itens': 1,
            'etapa': 'votacao',
            'passo': 0,
            'pontosRevelados': false,
            'votosRevelados': const [],
            'totalVotos': 0,
            'possoVotar': true,
            'souAutor': false,
            'meuVoto': null,
            'respostas': [
              {
                'id': 'r1',
                'texto': 'um par de meias furadas',
                'minha': false,
                'autor': 'Ana',
                'autorId': 'ana',
                'robo': false,
                'pronta': false,
                'votosRevelados': 0,
                'pontos': 0,
                'vencedora': false,
              },
              {
                'id': 'r2',
                'texto': 'um abraço com vale-presente vencido',
                'minha': false,
                'autor': 'Elisa',
                'autorId': 'elisa',
                'robo': false,
                'pronta': true,
                'votosRevelados': 0,
                'pontos': 0,
                'vencedora': false,
              },
            ],
          },
          'confrontoIndice': 2,
          'confrontosTotal': 6,
          'quantosVotaram': 1,
          'faltamVotar': 3,
        },
      ),
      actions,
      largura: 412,
    );

    // Transição de tela inteira anunciando o confronto; depois do
    // toque, a votação limpa (sem card de confronto/etapa), com os
    // cards anônimos (autoria só na revelação) e o numerinho.
    expect(find.text('Confronto 2'), findsOneWidget);
    await tester.tap(find.text('Confronto 2'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Continuar'), findsNothing);
    expect(find.textContaining('Turi'), findsNothing);
    expect(find.textContaining('CONFRONTO'), findsNothing);
    expect(find.text('VOTAÇÃO'), findsNothing);
    expect(find.text('2/6'), findsOneWidget);
    expect(find.text('RESPOSTA A'), findsOneWidget);
    expect(find.text('RESPOSTA B'), findsOneWidget);
    expect(find.textContaining('Ana'), findsNothing);
    expect(find.textContaining('Elisa'), findsNothing);
    expect(find.text('um par de meias furadas'), findsOneWidget);
    expect(find.text('um abraço com vale-presente vencido'), findsOneWidget);
    // Resposta pronta não é marcada antes da revelação (anonimato).
    expect(find.text('pronta'), findsNothing);

    await _tapVisible(tester, find.text('um par de meias furadas'));
    expect(find.text('SEU VOTO'), findsOneWidget);
    var votos = actions.where((a) => a['kind'] == 'votar').toList();
    expect(votos, hasLength(1));
    expect(votos.single['answerId'], 'r1');

    // Pode trocar enquanto a votação está aberta.
    await _tapVisible(tester, find.text('um abraço com vale-presente vencido'));
    votos = actions.where((a) => a['kind'] == 'votar').toList();
    expect(votos, hasLength(2));
    expect(votos.last['answerId'], 'r2');
  });

  testWidgets('autor do confronto não vota e aguarda na própria cena', (
    tester,
  ) async {
    final actions = <Map<String, Object?>>[];
    await _pumpFake(
      tester,
      _baseView(
        fase: 'votacao',
        rodada: 2,
        extra: {
          'confrontoAtual': {
            'indice': 3,
            'total': 6,
            'frase': 'Meu superpoder inútil seria…',
            'categoria': 'Cotidiano',
            'formato': 'completa',
            'itens': 1,
            'etapa': 'votacao',
            'passo': 0,
            'pontosRevelados': false,
            'votosRevelados': const [],
            'totalVotos': 0,
            'possoVotar': false,
            'souAutor': true,
            'meuVoto': null,
            'respostas': [
              {
                'id': 'r1',
                'texto': 'voar só de costas',
                'minha': true,
                'autor': 'Cainã',
                'autorId': 'eu',
                'robo': false,
                'pronta': false,
                'votosRevelados': 0,
                'pontos': 0,
                'vencedora': false,
              },
              {
                'id': 'r2',
                'texto': 'ler mentes de peixe',
                'minha': false,
                'autor': 'Beto',
                'autorId': 'beto',
                'robo': false,
                'pronta': false,
                'votosRevelados': 0,
                'pontos': 0,
                'vencedora': false,
              },
            ],
          },
          'confrontoIndice': 3,
          'confrontosTotal': 6,
          'quantosVotaram': 0,
          'faltamVotar': 4,
        },
      ),
      actions,
      largura: 412,
    );

    expect(find.text('Confronto 3'), findsOneWidget);
    await tester.tap(find.text('Confronto 3'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Continuar'), findsNothing);
    expect(
      find.text('Você está neste confronto — aguardando os votos'),
      findsOneWidget,
    );
    // Nem a própria resposta é destacada: os dois cartazes são
    // anônimos até a revelação.
    expect(find.text('Sua resposta'), findsNothing);
    expect(find.text('RESPOSTA A'), findsOneWidget);
    expect(find.text('RESPOSTA B'), findsOneWidget);
    expect(find.textContaining('Beto'), findsNothing);
    // Nada de revelação do confronto anterior ocupando a tela: ela já
    // foi mostrada na cena dele.
    expect(find.text('CONFRONTO ANTERIOR'), findsNothing);

    // Tocar na resposta rival não vota.
    await _tapVisible(tester, find.text('ler mentes de peixe'));
    expect(actions.where((a) => a['kind'] == 'votar'), isEmpty);
  });

  testWidgets('rodada tripla: 3 campos numerados enviados juntos', (
    tester,
  ) async {
    final actions = <Map<String, Object?>>[];
    await _pumpFake(
      tester,
      _baseView(
        fase: 'escrita',
        rodada: 3,
        itens: 3,
        extra: {
          'meusDesafios': [
            _desafio(
              'd1',
              'Na minha mochila de sobrevivência tem…',
              itens: 3,
              formato: 'tripla',
            ),
            _desafio(
              'd2',
              'Três coisas que somem na lavanderia…',
              itens: 3,
              formato: 'tripla',
            ),
          ],
          'respostasEnviadas': 0,
          'totalRespostas': 12,
          'quantosResponderam': 0,
          'faltamResponder': 6,
        },
      ),
      actions,
    );

    // A explicação única da rodada tripla, só no toque.
    expect(find.text('Entendi, vamos lá'), findsOneWidget);
    expect(find.textContaining('Rodada tripla'), findsWidgets);
    await tester.pump(const Duration(seconds: 12));
    expect(find.text('Entendi, vamos lá'), findsOneWidget);
    await tester.tap(find.text('Entendi, vamos lá'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    expect(find.textContaining('FRASE 1 DE 2'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    const itens = ['um guarda-chuva furado', 'três balas', 'um mapa errado'];
    for (var i = 0; i < itens.length; i++) {
      final field = find.byType(TextField).at(i);
      await tester.ensureVisible(field);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(field, itens[i]);
      await tester.pump(const Duration(milliseconds: 200));
    }
    await _tapVisible(tester, find.text('Enviar resposta'));
    await tester.pump(const Duration(milliseconds: 800));

    final respostas = actions.where((a) => a['kind'] == 'responder').toList();
    expect(respostas, hasLength(1));
    expect(respostas.single['desafioId'], 'd1');
    expect(respostas.single['texto'], itens.join('\n'));
    // Segunda frase da tripla também pede os 3 itens.
    expect(find.textContaining('FRASE 2 DE 2'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
  });

  testWidgets('resultados da rodada são só o placar e só passam com '
      'todos confirmando (confrontos já foram mostrados na cena)', (
    tester,
  ) async {
    final actions = <Map<String, Object?>>[];
    Map<String, Object?> jogador(
      String id,
      String nome,
      int pontos,
      int pontosRodada, {
      bool souEu = false,
    }) => {
      ..._jogador(id, nome, souEu: souEu, pontos: pontos),
      'pontosRodada': pontosRodada,
    };
    final placar = [
      jogador('eu', 'Cainã', 700, 450, souEu: true),
      jogador('ana', 'Ana', 550, 350),
      jogador('beto', 'Beto', 300, 100),
      jogador('cida', 'Cida', 200, 200),
      jogador('davi', 'Davi', 100, 0),
      jogador('elisa', 'Elisa', 0, 0),
    ];
    await _pumpFake(
      tester,
      _baseView(
        fase: 'resultados',
        rodada: 2,
        extra: {
          'jogadores': placar,
          'placar': placar,
          'confrontoIndice': 6,
          'confrontosTotal': 6,
          'semRelogio': true,
          'aguardandoConfirmacao': true,
          'euConfirmei': false,
          'confirmados': const <String>[],
          'faltamConfirmar': ['eu', 'ana', 'beto', 'cida', 'davi', 'elisa'],
        },
      ),
      actions,
    );

    // Sem overlay de resultados para dispensar e sem lista de
    // confrontos de novo: direto no placar da rodada.
    expect(find.text('Continuar'), findsNothing);
    expect(find.textContaining('Turi'), findsNothing);
    expect(find.text('CONFRONTOS DA RODADA'), findsNothing);
    expect(find.text('PLACAR DA RODADA 2'), findsOneWidget);
    expect(find.text('PLACAR'), findsOneWidget);
    expect(find.textContaining('Cainã (você)'), findsWidgets);
    expect(find.text('+450'), findsOneWidget);
    expect(find.text('700 pts'), findsOneWidget);
    // Sem relógio: a próxima rodada NÃO começa sozinha; o placar
    // fica em cena até todo mundo confirmar.
    expect(find.textContaining('começa sozinha'), findsNothing);
    expect(
      find.text(
        '0 de 6 confirmaram · avança quando todos confirmarem, '
        'sem pressa',
      ),
      findsOneWidget,
    );
    expect(find.text('Confirmar · próxima rodada'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    expect(
      find.text('PLACAR DA RODADA 2'),
      findsOneWidget,
      reason: 'resultados não avançam por tempo',
    );
    expect(actions.where((a) => a['kind'] == 'confirmar'), isEmpty);

    // Confirmar manda a ação e o botão vira aguardando a turma.
    await _tapVisible(tester, find.text('Confirmar · próxima rodada'));
    expect(actions.where((a) => a['kind'] == 'confirmar'), hasLength(1));
    expect(find.text('Confirmado · aguardando'), findsOneWidget);
  });

  test('solo: relógio e bots esperam a cena explicativa fechar', () {
    final session = SoloSession(
      humanName: 'Cainã',
      humanAvatarId: 'raposa',
      humanCorId: 'amarelo',
      config: const SoloConfig(
        fraseConfig: FraseConfig(
          modo: FraseConfig.modoClassico,
          criacaoFrases: false,
        ),
        botCount: 5,
      ),
      random: Random(42),
    );
    final t0 = DateTime(2026, 12, 17, 13);
    session.start(t0);
    final tempoDaFase = session.view(t0)['tempoDaFase'] as int;
    expect(session.view(t0)['segundosRestantes'], tempoDaFase);

    // Cena de abertura aberta: dez minutos de leitura não comem
    // nenhum segundo da escrita, e nenhum bot responde antes.
    expect(session.humanAction({'kind': 'cena_aberta'}, t0), isNull);
    final depoisDaLeitura = t0.add(const Duration(minutes: 10));
    session.step(depoisDaLeitura);
    final viewPausada = session.view(depoisDaLeitura);
    expect(viewPausada['fase'], 'escrita');
    expect(viewPausada['relogioPausado'], isTrue);
    expect(
      viewPausada['segundosRestantes'],
      tempoDaFase,
      reason: 'o tempo da fase não pode diminuir com a cena aberta',
    );
    expect(viewPausada['quantosResponderam'], 0);

    // Toque para avançar: o relógio volta a correr do mesmo ponto.
    expect(
      session.humanAction({'kind': 'cena_fechada'}, depoisDaLeitura),
      isNull,
    );
    final doisSegundosDepois = depoisDaLeitura.add(const Duration(seconds: 2));
    session.step(doisSegundosDepois);
    final viewCorrendo = session.view(doisSegundosDepois);
    expect(viewCorrendo['relogioPausado'], isFalse);
    expect(viewCorrendo['segundosRestantes'], tempoDaFase - 2);

    // E os bots agem normalmente depois da retomada.
    var now = doisSegundosDepois;
    var guard = 0;
    while (session.view(now)['quantosResponderam'] == 0 && guard++ < 120) {
      now = now.add(const Duration(seconds: 1));
      session.step(now);
    }
    expect(session.view(now)['quantosResponderam'], greaterThan(0));
  });

  test('sala: relógio só retoma quando o último leitor avança', () {
    var agora = DateTime(2026, 12, 17, 20);
    final adapter = CompleteFraseAdapter(
      config: const FraseConfig(
        rounds: 1,
        writeSeconds: 60,
        voteSeconds: 30,
        resultsSeconds: 15,
        criacaoFrases: false,
      ),
      random: Random(3),
      clock: () => agora,
    );
    final room = Room(code: 'ABCD', hostName: 'Anfitrião', adapter: adapter);
    for (final nome in ['Ana', 'Beto']) {
      final player = room.join(name: nome, code: 'ABCD').player!;
      room.setReady(player.id, true);
    }
    expect(room.start(room.host.id).ok, isTrue);
    final tempoInicial =
        adapter.viewFor(room.host.id)['segundosRestantes'] as int;
    expect(tempoInicial, greaterThan(0));

    // Dois jogadores lendo a explicação: tempo congelado.
    final ana = room.players[1];
    expect(room.act(room.host.id, {'kind': 'cena_aberta'}).ok, isTrue);
    expect(room.act(ana.id, {'kind': 'cena_aberta'}).ok, isTrue);
    agora = agora.add(const Duration(minutes: 10));
    expect(adapter.viewFor(room.host.id)['fase'], 'escrita');
    expect(adapter.viewFor(room.host.id)['relogioPausado'], isTrue);
    expect(adapter.viewFor(room.host.id)['segundosRestantes'], tempoInicial);

    // Um avançou, o outro ainda lê: continua pausado.
    expect(room.act(room.host.id, {'kind': 'cena_fechada'}).ok, isTrue);
    agora = agora.add(const Duration(minutes: 5));
    expect(adapter.viewFor(room.host.id)['segundosRestantes'], tempoInicial);

    // Último toque: o relógio volta a correr de onde parou.
    expect(room.act(ana.id, {'kind': 'cena_fechada'}).ok, isTrue);
    agora = agora.add(const Duration(seconds: 5));
    expect(adapter.viewFor(room.host.id)['relogioPausado'], isFalse);
    expect(
      adapter.viewFor(room.host.id)['segundosRestantes'],
      tempoInicial - 5,
    );
    adapter.dispose();
  });
}
