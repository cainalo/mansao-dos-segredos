/// Testes da tela deitada do Complete a frase (ajuste pedido pelo
/// Cainã em 2026-12-17, mesmo padrão da correção do Stop):
/// explicação e escrita em pé; confrontos, placar e pódio deitados,
/// cabendo inteiros sem rolagem nem corte, com a frase em cima, uma
/// resposta de cada lado, título pequeno e botões menores embaixo.
library;

import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mansao_dos_segredos/ui/complete_frase_screen.dart';

Map<String, Object?> _jogador(int i) => {
  'id': 'j$i',
  'nome': 'Jogador $i',
  'avatarId': 'raposa',
  'corId': 'azul',
  'pontos': 1200 - i * 70,
  'pontosRodada': 300 - i * 20,
  'souEu': i == 0,
  'jaRespondeu': true,
  'jaVotou': true,
};

List<Map<String, Object?>> get _jogadores12 => [
  for (var i = 0; i < 12; i++) _jogador(i),
];

Map<String, Object?> _confronto({
  String etapa = 'votacao',
  bool pontosRevelados = false,
  int votantes = 0,
}) => {
  'indice': 3,
  'total': 12,
  'frase':
      'O pior presente de aniversário que alguém pode ganhar da '
      'própria família é…',
  'categoria': 'Cotidiano',
  'formato': 'completa',
  'itens': 1,
  'etapa': etapa,
  'passo': 2,
  'pontosRevelados': pontosRevelados,
  'empate': false,
  'votosRevelados': [
    for (var i = 0; i < votantes; i++)
      {
        'respostaId': i.isEven ? 'r1' : 'r2',
        'votanteId': 'j${i + 2}',
        'votante': 'Jogador ${i + 2}',
        'avatarId': 'gato',
        'corId': 'rosa',
      },
  ],
  'possoVotar': etapa == 'votacao',
  'souAutor': false,
  'meuVoto': null,
  'respostas': [
    {
      'id': 'r1',
      'texto':
          'um par de meias furadas embrulhado no papel do ano passado, '
          'com um bilhete dizendo que é vintage e cheio de história',
      'minha': false,
      'autor': 'Ana Beatriz',
      'autorId': 'j1',
      'pronta': false,
      'votosRevelados': (votantes + 1) ~/ 2,
      'pontos': pontosRevelados ? 650 : 0,
      'vencedora': pontosRevelados,
    },
    {
      'id': 'r2',
      'texto':
          'um abraço vencido e a promessa de que ano que vem melhora, '
          'igualzinho à promessa do ano retrasado e do outro também',
      'minha': false,
      'autor': 'Beto Carlos',
      'autorId': 'j2',
      'pronta': false,
      'votosRevelados': votantes ~/ 2,
      'pontos': pontosRevelados ? 400 : 0,
      'vencedora': false,
    },
  ],
};

Map<String, Object?> _view({
  required String fase,
  Map<String, Object?>? confronto,
}) => {
  'gameId': 'complete-a-frase',
  'fase': fase,
  'partida': 1,
  'rodada': 2,
  'totalRodadas': 5,
  'ultimaRodada': fase == 'fim',
  'rodadaFinal': false,
  'rodadaFinalDobro': true,
  'multiplicadorPontos': 1,
  'modo': 'classico',
  'roboAtivo': true,
  'pontosPorVoto': 100,
  'bonusMaisVotada': 50,
  'segundosRestantes': 42,
  'tempoDaFase': 60,
  'relogioPausado': false,
  'jogadores': _jogadores12,
  'placar': _jogadores12,
  'vencedores': fase == 'fim' ? ['Jogador 0'] : const [],
  'meusDesafios': const [],
  'respostasEnviadas': 2,
  'totalRespostas': 24,
  'quantosResponderam': 12,
  'faltamResponder': 0,
  'confrontoAtual': confronto,
  'confrontoIndice': confronto?['indice'] ?? 0,
  'confrontosTotal': confronto?['total'] ?? 0,
  'quantosVotaram': 7,
  'faltamVotar': 3,
};

Future<void> _pumpDeitado(
  WidgetTester tester,
  Map<String, Object?> view, {
  Size tamanho = const Size(844, 390),
  bool isHost = true,
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: CompleteFraseView(
          view: view,
          isHost: isHost,
          topInset: 8,
          onAction: (_) {},
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 600));
  // Transição "Confronto N" (se aparecer) sai no toque.
  final transicao = find.textContaining('Confronto');
  if (transicao.evaluate().isNotEmpty &&
      find.textContaining('meias furadas').evaluate().isEmpty) {
    await tester.tap(transicao.first);
    await tester.pump(const Duration(milliseconds: 600));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('orientação por fase: escrita em pé, confrontos deitados', () {
    expect(completeFraseFaseDeitada('criacao'), isFalse);
    expect(completeFraseFaseDeitada('escrita'), isFalse);
    expect(completeFraseFaseDeitada('votacao'), isTrue);
    expect(completeFraseFaseDeitada('resultados'), isTrue);
    expect(completeFraseFaseDeitada('fim'), isTrue);
    expect(
      orientacoesPreferidasCompleteFrase('escrita'),
      [DeviceOrientation.portraitUp],
    );
    expect(
      orientacoesPreferidasCompleteFrase('votacao'),
      contains(DeviceOrientation.landscapeLeft),
    );
  });

  for (final tamanho in const [
    Size(844, 390),
    Size(800, 360),
    Size(915, 412),
  ]) {
    testWidgets('votação deitada cabe inteira em $tamanho', (tester) async {
      await _pumpDeitado(
        tester,
        _view(fase: 'votacao', confronto: _confronto()),
        tamanho: tamanho,
      );
      expect(tester.takeException(), isNull);
      // Frase em cima e as duas respostas visíveis de uma vez.
      expect(find.textContaining('pior presente', findRichText: true), findsOneWidget);
      expect(find.textContaining('meias furadas'), findsOneWidget);
      expect(find.textContaining('abraço vencido'), findsOneWidget);
      expect(find.text('VS'), findsOneWidget);
      // Sem rolagem na tela deitada.
      expect(find.byType(SingleChildScrollView), findsNothing);
    });

    testWidgets('revelação deitada com 10 votantes cabe em $tamanho', (
      tester,
    ) async {
      await _pumpDeitado(
        tester,
        _view(
          fase: 'votacao',
          confronto: _confronto(
            etapa: 'revelacao',
            pontosRevelados: true,
            votantes: 10,
          ),
        ),
        tamanho: tamanho,
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('meias furadas'), findsOneWidget);
      expect(find.textContaining('abraço vencido'), findsOneWidget);
      expect(find.textContaining('venceu o confronto'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsNothing);
    });

    testWidgets('placar deitado com 12 jogadores cabe em $tamanho', (
      tester,
    ) async {
      await _pumpDeitado(tester, _view(fase: 'resultados'), tamanho: tamanho);
      expect(tester.takeException(), isNull);
      expect(find.text('PLACAR DA RODADA 2'), findsOneWidget);
      expect(find.textContaining('Jogador 11'), findsOneWidget);
      expect(find.text('Próxima rodada'), findsOneWidget);
    });

    testWidgets('pódio deitado com 12 jogadores cabe em $tamanho', (
      tester,
    ) async {
      await _pumpDeitado(tester, _view(fase: 'fim'), tamanho: tamanho);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('VENCEU'), findsOneWidget);
      expect(find.textContaining('Jogador 11'), findsOneWidget);
      expect(find.text('Jogar de novo na mesma sala'), findsOneWidget);
    });
  }
}
