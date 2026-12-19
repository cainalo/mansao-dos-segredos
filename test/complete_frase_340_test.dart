/// Testes de tela da 3.4.0 do Complete a frase (feedback do Cainã na
/// 3.3.0: estímulo demais, difícil acompanhar o ritmo):
///
/// - partida em tela inteira, sem moldura/card externo e sem os
///   cardzinhos de etapas (Escreva/Vote/Revele/Pódio), sem
///   "CONFRONTO x DE y", sem "APRESENTAÇÃO", sem topo
///   "QUADRO x DE y" e sem selo "VOTE!";
/// - transição de tela inteira "Confronto N" antes de cada confronto,
///   só saindo no toque, com a cena pausando o relógio, sem
///   reaparecer para o mesmo confronto;
/// - revelação com o avatar (e nome) de cada votante junto da
///   resposta em que votou, sem lista "fulano votou em ciclano";
/// - tela de criação de frase (fase `criacao`): enviar, pular,
///   trocar, quantos faltam e guardar no aparelho;
/// - resposta pronta escondida com nota curta quando
///   `prontaDisponivel` é false;
/// - acesso "Frases criadas pela turma" no setup (listar e apagar).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mansao_dos_segredos/data/frases_criadas.dart';
import 'package:mansao_dos_segredos/game/solo_session.dart';
import 'package:mansao_dos_segredos/ui/complete_frase_screen.dart';
import 'package:mansao_dos_segredos/ui/player_avatar.dart';
import 'package:mansao_dos_segredos/ui/solo_frase_screen.dart';

Map<String, Object?> _jogador(
  String id,
  String nome, {
  bool souEu = false,
  String? avatarId,
  String? corId,
}) => {
  'id': id,
  'nome': nome,
  'avatarId': avatarId,
  'corId': corId,
  'pontos': 0,
  'pontosRodada': 0,
  'souEu': souEu,
  'jaRespondeu': false,
  'jaVotou': false,
};

List<Map<String, Object?>> get _jogadores => [
  _jogador('eu', 'Cainã', souEu: true, avatarId: 'raposa', corId: 'azul'),
  _jogador('ana', 'Ana', avatarId: 'gato', corId: 'rosa'),
  _jogador('beto', 'Beto', avatarId: 'panda', corId: 'verde'),
  _jogador('cida', 'Cida', avatarId: 'coruja', corId: 'roxo'),
  // Davi sem avatar/cor na visão: a revelação cai na inicial do nome.
  _jogador('davi', 'Davi'),
  _jogador('elisa', 'Elisa', avatarId: 'sapo', corId: 'amarelo'),
];

Map<String, Object?> _desafio(
  String id,
  String frase, {
  bool prontaDisponivel = true,
}) => {
  'id': id,
  'frase': frase,
  'categoria': 'Cotidiano',
  'formato': 'completa',
  'itens': 1,
  'limiteCaracteres': 90,
  'minhaResposta': null,
  'respondido': false,
  'minhaPronta': false,
  'temRespostaPronta': prontaDisponivel,
  'prontaDisponivel': prontaDisponivel,
};

Map<String, Object?> _confronto({
  int indice = 1,
  int total = 6,
  String etapa = 'votacao',
  List<Map<String, Object?>> votosRevelados = const [],
  bool pontosRevelados = false,
}) => {
  'indice': indice,
  'total': total,
  'frase': 'O pior presente de aniversário é…',
  'categoria': 'Cotidiano',
  'formato': 'completa',
  'itens': 1,
  'etapa': etapa,
  'passo': etapa == 'apresentacao' ? 0 : 2,
  'pontosRevelados': pontosRevelados,
  'votosRevelados': votosRevelados,
  'possoVotar': etapa == 'votacao',
  'souAutor': false,
  'meuVoto': null,
  'respostas': [
    {
      'id': 'r1',
      'texto': 'um par de meias furadas',
      'minha': false,
      'autor': 'Ana',
      'autorId': 'ana',
      'pronta': false,
      'votosRevelados': votosRevelados
          .where((v) => v['respostaId'] == 'r1')
          .length,
      'pontos': pontosRevelados ? 150 : 0,
      'vencedora': pontosRevelados,
    },
    {
      'id': 'r2',
      'texto': 'um abraço vencido',
      'minha': false,
      'autor': 'Beto',
      'autorId': 'beto',
      'pronta': false,
      'votosRevelados': votosRevelados
          .where((v) => v['respostaId'] == 'r2')
          .length,
      'pontos': pontosRevelados ? 100 : 0,
      'vencedora': false,
    },
  ],
};

Map<String, Object?> _view({
  required String fase,
  int rodada = 1,
  Map<String, Object?>? confronto,
  Map<String, Object?>? criacao,
  bool primeiraSemPronta = false,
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
  'roboAtivo': true,
  'pontosPorVoto': 100,
  'bonusMaisVotada': 50,
  'nomeDesafio': 'Complete a frase',
  'regraDesafio': 'Complete cada frase com o final mais engraçado.',
  'limiteCaracteres': 90,
  'itens': 1,
  'segundosRestantes': 60,
  'tempoDaFase': 60,
  'relogioPausado': false,
  'jogadores': _jogadores,
  'placar': _jogadores,
  'vencedores': const [],
  'meusDesafios': [
    _desafio(
      'd1',
      'Quando a Ana chega na festa, ela sempre…',
      prontaDisponivel: !primeiraSemPronta,
    ),
    _desafio('d2', 'Meu cachorro aprendeu a…'),
  ],
  'respostasEnviadas': 0,
  'totalRespostas': 12,
  'quantosResponderam': 0,
  'faltamResponder': 6,
  'confrontoAtual': confronto,
  'confrontoIndice': confronto?['indice'] ?? 0,
  'confrontosTotal': confronto?['total'] ?? 0,
  'quantosVotaram': 0,
  'faltamVotar': 4,
  'criacao': criacao,
};

Map<String, Object?> _criacaoView({
  bool jaDecidi = false,
  Map<String, Object?>? minhaFrase,
  int prontos = 1,
  int total = 6,
}) => _view(
  fase: 'criacao',
  criacao: {
    'quadros': [
      {
        'id': 'completar',
        'nome': 'Complete a frase',
        'regra': 'Complete com o final mais engraçado.',
      },
      {
        'id': 'pior-desculpa',
        'nome': 'Pior desculpa',
        'regra': 'A desculpa mais furada possível.',
      },
    ],
    'jaDecidi': jaDecidi,
    'minhaFrase': minhaFrase,
    'prontos': prontos,
    'total': total,
    'maxCaracteres': 140,
  },
);

Future<void> _pump(
  WidgetTester tester,
  Map<String, Object?> view,
  List<Map<String, Object?>> actions,
) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: CompleteFraseView(
          key: const ValueKey('partida'),
          view: view,
          isHost: false,
          onAction: actions.add,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(finder);
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void _expectSemRuido() {
  for (final texto in const [
    'Escreva',
    'Vote',
    'Revele',
    'Pódio',
    'VOTE!',
    'ESCREVA!',
    'APRESENTAÇÃO',
    'VOTAÇÃO',
    'REVELAÇÃO DOS VOTOS',
  ]) {
    expect(find.text(texto), findsNothing, reason: 'não pode ter "$texto"');
  }
  expect(find.textContaining('CONFRONTO'), findsNothing);
  expect(find.textContaining('QUADRO'), findsNothing);
  expect(find.textContaining('DE 5 ·'), findsNothing);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('partida em tela inteira e simples', () {
    testWidgets('escrita ocupa a tela toda, sem cardzinhos nem selos, '
        'e sem resposta pronta quando prontaDisponivel é false', (
      tester,
    ) async {
      final actions = <Map<String, Object?>>[];
      await _pump(
        tester,
        _view(fase: 'escrita', primeiraSemPronta: true),
        actions,
      );

      // Explicação da rodada primeiro (só sai no toque).
      expect(find.text('Entendi, vamos lá'), findsOneWidget);
      expect(find.text('Rodada 1 de 5'), findsWidgets);
      _expectSemRuido();
      await tester.tap(find.text('Entendi, vamos lá'));
      await tester.pump(const Duration(milliseconds: 600));

      // Tela inteira: a visão da partida tem o tamanho da tela.
      expect(
        tester.getSize(find.byType(CompleteFraseView)),
        const Size(412, 915),
      );
      _expectSemRuido();
      expect(find.text('Rodada 1 de 5'), findsOneWidget);
      expect(find.text('60s'), findsOneWidget);
      expect(find.textContaining('FRASE 1 DE 2'), findsOneWidget);

      // Sem resposta pronta nesta frase: nota curta, sem botão.
      expect(find.text('Sem resposta pronta nesta frase.'), findsOneWidget);
      expect(find.textContaining('Usar resposta pronta'), findsNothing);
    });

    testWidgets('votação sem cards de confronto/etapa, só o numerinho '
        'discreto', (tester) async {
      final actions = <Map<String, Object?>>[];
      await _pump(
        tester,
        _view(fase: 'votacao', confronto: _confronto(indice: 2, total: 8)),
        actions,
      );
      // Transição primeiro; depois do toque, a votação limpa.
      await tester.tap(find.text('Confronto 2'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        tester.getSize(find.byType(CompleteFraseView)),
        const Size(412, 915),
      );
      _expectSemRuido();
      expect(find.text('2/8'), findsOneWidget);
      expect(find.text('um par de meias furadas'), findsOneWidget);
      expect(find.text('um abraço vencido'), findsOneWidget);
    });
  });

  group('transição entre confrontos', () {
    testWidgets('"Confronto N" em tela inteira, pausa o relógio, sai '
        'no toque e não reaparece para o mesmo confronto', (tester) async {
      final actions = <Map<String, Object?>>[];
      await _pump(
        tester,
        _view(fase: 'votacao', confronto: _confronto(indice: 1)),
        actions,
      );

      expect(find.text('Confronto 1'), findsOneWidget);
      expect(find.text('1 de 6'), findsOneWidget);
      expect(find.text('Toque para continuar'), findsOneWidget);
      // A cena pausou o relógio enquanto a transição está aberta.
      expect(actions.where((a) => a['kind'] == 'cena_aberta'), hasLength(1));
      // Não sai sozinha com o tempo.
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('Confronto 1'), findsOneWidget);

      await tester.tap(find.text('Confronto 1'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Confronto 1'), findsNothing);
      expect(find.text('1/6'), findsOneWidget);
      expect(actions.where((a) => a['kind'] == 'cena_fechada'), hasLength(1));

      // A visão atualiza (relógio/etapa) no mesmo confronto: a
      // transição não volta.
      await _pump(
        tester,
        _view(
          fase: 'votacao',
          confronto: _confronto(indice: 1, etapa: 'revelacao'),
        ),
        actions,
      );
      expect(find.text('Confronto 1'), findsNothing);
      expect(find.text('Toque para continuar'), findsNothing);

      // Confronto seguinte: transição nova, com o número dele.
      await _pump(
        tester,
        _view(fase: 'votacao', confronto: _confronto(indice: 2)),
        actions,
      );
      expect(find.text('Confronto 2'), findsOneWidget);
      await tester.tap(find.text('Toque para continuar'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Confronto 2'), findsNothing);
      expect(find.text('2/6'), findsOneWidget);
      expect(actions.where((a) => a['kind'] == 'cena_aberta'), hasLength(2));
      expect(actions.where((a) => a['kind'] == 'cena_fechada'), hasLength(2));
    });
  });

  group('revelação com avatares', () {
    testWidgets('avatar e nome de cada votante junto da resposta em '
        'que votou, sem "votou em"', (tester) async {
      final actions = <Map<String, Object?>>[];
      await _pump(
        tester,
        _view(
          fase: 'votacao',
          confronto: _confronto(
            etapa: 'revelacao',
            votosRevelados: [
              {
                'votanteId': 'cida',
                'votante': 'Cida',
                'respostaId': 'r1',
                'autor': 'Ana',
              },
              {
                'votanteId': 'davi',
                'votante': 'Davi',
                'respostaId': 'r2',
                'autor': 'Beto',
              },
            ],
          ),
        ),
        actions,
      );
      await tester.tap(find.text('Confronto 1'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.textContaining('votou em'), findsNothing);
      _expectSemRuido();
      expect(find.text('Cida'), findsOneWidget);
      expect(find.text('Davi'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Voto de Cida')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Voto de Davi')), findsOneWidget);
      // Cida tem personagem: avatar de verdade. Davi não: inicial.
      expect(find.bySemanticsLabel(RegExp('Avatar de Cida')), findsOneWidget);
      expect(find.text('D'), findsOneWidget);

      // Cada votante está junto da resposta em que votou: Cida entre
      // a resposta da Ana e a do Beto; Davi depois da do Beto.
      final yR1 = tester.getTopLeft(find.text('um par de meias furadas')).dy;
      final yCida = tester.getTopLeft(find.text('Cida')).dy;
      final yR2 = tester.getTopLeft(find.text('um abraço vencido')).dy;
      final yDavi = tester.getTopLeft(find.text('Davi')).dy;
      expect(yCida, greaterThan(yR1));
      expect(yCida, lessThan(yR2));
      expect(yDavi, greaterThan(yR2));
    });
  });

  group('criação de frase', () {
    testWidgets('enviar frase com quadro escolhido guarda no aparelho '
        'e mostra quantos faltam; dá para trocar', (tester) async {
      final actions = <Map<String, Object?>>[];
      await _pump(tester, _criacaoView(), actions);

      expect(
        find.text('Crie uma frase para a turma responder'),
        findsOneWidget,
      );
      expect(find.textContaining('Opcional'), findsOneWidget);
      expect(find.text('Complete a frase'), findsOneWidget);
      expect(find.text('Pior desculpa'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'A desculpa mais furada para faltar é…',
      );
      await tester.pump(const Duration(milliseconds: 300));
      await _tapVisible(tester, find.text('Pior desculpa'));
      await _tapVisible(tester, find.text('Enviar frase'));

      final envios = actions.where((a) => a['kind'] == 'criar_frase').toList();
      expect(envios, hasLength(1));
      expect(envios.single['tipo'], 'criar_frase');
      expect(envios.single['texto'], 'A desculpa mais furada para faltar é…');
      expect(envios.single['quadroId'], 'pior-desculpa');

      expect(find.text('Sua frase foi enviada:'), findsOneWidget);
      expect(
        find.text('A desculpa mais furada para faltar é…'),
        findsOneWidget,
      );
      expect(find.textContaining('1 de 6 prontos'), findsOneWidget);
      expect(find.textContaining('faltam 5'), findsOneWidget);

      // Guardada no aparelho para partidas futuras.
      final guardadas = await const FrasesCriadasStore().carregar();
      expect(guardadas, hasLength(1));
      expect(guardadas.single.texto, 'A desculpa mais furada para faltar é…');
      expect(guardadas.single.quadroId, 'pior-desculpa');

      // Trocar a frase antes de todos decidirem.
      await _tapVisible(tester, find.text('Trocar a frase'));
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        'Outra desculpa furada é…',
      );
      await tester.pump(const Duration(milliseconds: 300));
      await _tapVisible(tester, find.text('Enviar frase'));
      expect(actions.where((a) => a['kind'] == 'criar_frase'), hasLength(2));
      expect(find.text('Outra desculpa furada é…'), findsOneWidget);
    });

    testWidgets('pular, validação curta e voltar atrás', (tester) async {
      final actions = <Map<String, Object?>>[];
      await _pump(tester, _criacaoView(), actions);

      // Enviar vazio: erro curto na tela, nenhuma ação.
      await _tapVisible(tester, find.text('Enviar frase'));
      expect(find.text('Escreva uma frase ou toque em Pular.'), findsOneWidget);
      expect(actions.where((a) => a['kind'] == 'criar_frase'), isEmpty);

      await _tapVisible(tester, find.text('Pular'));
      final pulos = actions.where((a) => a['kind'] == 'pular_criacao').toList();
      expect(pulos, hasLength(1));
      expect(pulos.single['tipo'], 'pular_criacao');
      expect(find.text('Você pulou a criação.'), findsOneWidget);

      // Quem pulou pode voltar atrás e criar.
      await _tapVisible(tester, find.text('Criar uma frase'));
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Enviar frase'), findsOneWidget);
    });

    testWidgets('já decidiu pela visão: mostra a frase e os prontos', (
      tester,
    ) async {
      final actions = <Map<String, Object?>>[];
      await _pump(
        tester,
        _criacaoView(
          jaDecidi: true,
          minhaFrase: {
            'texto': 'O segredo do sucesso é…',
            'quadroId': 'completar',
          },
          prontos: 3,
          total: 6,
        ),
        actions,
      );
      expect(find.text('Sua frase foi enviada:'), findsOneWidget);
      expect(find.text('O segredo do sucesso é…'), findsOneWidget);
      expect(find.textContaining('3 de 6 prontos'), findsOneWidget);
      expect(find.textContaining('faltam 3'), findsOneWidget);
      expect(find.text('Trocar a frase'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });
  });

  group('setup e solo', () {
    testWidgets('setup lista e apaga frases criadas pela turma', (
      tester,
    ) async {
      await const FrasesCriadasStore().adicionar(
        'A frase guardada da turma é…',
        'completar',
      );
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: CompleteFraseSetupScreen()),
      );
      await tester.pump(const Duration(milliseconds: 600));

      // Fluxo invertido: decide o modo antes de configurar.
      await _tapVisible(tester, find.text('Criar sala'));
      await _tapVisible(tester, find.text('Frases criadas pela turma').first);
      expect(find.text('A frase guardada da turma é…'), findsOneWidget);

      await tester.tap(find.byTooltip('Apagar frase'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('A frase guardada da turma é…'), findsNothing);
      expect(
        find.textContaining('Nenhuma frase guardada ainda'),
        findsOneWidget,
      );
      expect(await const FrasesCriadasStore().carregar(), isEmpty);
    });

    testWidgets('solo em tela inteira, com sair discreto', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: SoloFraseGameScreen(
            profile: const PlayerProfile(nome: 'Cainã'),
            config: const SoloConfig(botCount: 3),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        tester.getSize(find.byType(CompleteFraseView)),
        const Size(412, 915),
      );
      expect(find.byTooltip('Sair da partida solo'), findsOneWidget);
      // Encerra a tela para o timer da sessão não vazar no teste.
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
