/// Testes visuais do Complete a frase (feedback do Cainã,
/// 2026-12-17): cards coloridos com borda grossa e sombra dura
/// (nada de card branco apagado), títulos com letras coloridas,
/// confirmação de todos nas etapas sem tempo e resposta travada
/// depois de enviar (trocar entre as duas só antes de enviar).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mansao_dos_segredos/ui/complete_frase_screen.dart';

Map<String, Object?> _jogador(int i) => {
  'id': 'j$i',
  'nome': 'Jogador $i',
  'avatarId': 'raposa',
  'corId': 'azul',
  'pontos': 900 - i * 100,
  'pontosRodada': 200 - i * 30,
  'souEu': i == 0,
  'jaRespondeu': false,
  'jaVotou': i < 2,
};

Map<String, Object?> _base(String fase) => {
  'gameId': 'complete-a-frase',
  'fase': fase,
  'partida': 1,
  'rodada': 1,
  'totalRodadas': 5,
  'ultimaRodada': false,
  'rodadaFinal': false,
  'modo': 'classico',
  'pontosPorVoto': 100,
  'bonusMaisVotada': 50,
  'segundosRestantes': 42,
  'tempoDaFase': 60,
  'relogioPausado': false,
  'jogadores': [for (var i = 0; i < 4; i++) _jogador(i)],
  'placar': [for (var i = 0; i < 4; i++) _jogador(i)],
  'vencedores': const [],
  'meusDesafios': const [],
  'respostasEnviadas': 0,
  'totalRespostas': 8,
  'quantosResponderam': 0,
  'faltamResponder': 4,
  'confrontoAtual': null,
  'confirmados': const ['j1', 'j2'],
  'euConfirmei': false,
};

Map<String, Object?> _viewEscrita() => {
  ..._base('escrita'),
  'desafio': {
    'nome': 'Quadro de abertura',
    'regra': 'Complete as duas frases do jeito mais engraçado.',
    'categoria': 'Cotidiano',
  },
  'meusDesafios': [
    {
      'id': 'd1',
      'frase': 'O pior presente de aniversário é…',
      'categoria': 'Cotidiano',
      'itens': 1,
      'respondido': false,
      'prontaDisponivel': false,
    },
    {
      'id': 'd2',
      'frase': 'Ninguém deveria confiar em quem…',
      'categoria': 'Opinião',
      'itens': 1,
      'respondido': false,
      'prontaDisponivel': false,
    },
  ],
};

Map<String, Object?> _viewVotacaoDeitada() => {
  ..._base('votacao'),
  'rodada': 2,
  'confrontoAtual': {
    'indice': 1,
    'total': 4,
    'frase': 'O pior presente de aniversário é…',
    'categoria': 'Cotidiano',
    'itens': 1,
    'etapa': 'votacao',
    'passo': 2,
    'pontosRevelados': false,
    'empate': false,
    'votosRevelados': const [],
    'possoVotar': true,
    'souAutor': false,
    'meuVoto': null,
    'respostas': [
      {
        'id': 'r1',
        'texto': 'um par de meias furadas com bilhete de vintage',
        'minha': false,
        'autor': 'Ana',
        'autorId': 'j1',
        'pronta': false,
        'votosRevelados': 0,
        'pontos': 0,
        'vencedora': false,
      },
      {
        'id': 'r2',
        'texto': 'um abraço vencido e promessa para o ano que vem',
        'minha': false,
        'autor': 'Beto',
        'autorId': 'j2',
        'pronta': false,
        'votosRevelados': 0,
        'pontos': 0,
        'vencedora': false,
      },
    ],
  },
  'quantosVotaram': 2,
  'faltamVotar': 2,
};

/// Avança o relógio em passos para as trocas animadas terminarem
/// (o editor anterior sai da árvore).
Future<void> _assenta(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pump(
  WidgetTester tester,
  Map<String, Object?> view, {
  Size tamanho = const Size(390, 844),
  bool isHost = false,
  List<Map<String, Object?>>? acoes,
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
          onAction: (acao) => acoes?.add(acao),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump();
  // Explicação da rodada e transição de confronto saem no toque.
  if (find.text('Entendi, vamos lá').evaluate().isNotEmpty) {
    await tester.tap(find.text('Entendi, vamos lá'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
  }
  if (find.text('Toque para continuar').evaluate().isNotEmpty) {
    await tester.tap(find.text('Toque para continuar'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('escrita: trocar entre as duas antes de enviar é fácil', (
    tester,
  ) async {
    await _pump(tester, _viewEscrita());
    expect(
      find.textContaining('pior presente', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(find.text('Ir para a outra frase'));
    await _assenta(tester);
    expect(
      find.textContaining('Ninguém deveria confiar', findRichText: true),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('escrita: enviou, travou — selo e sem editar', (tester) async {
    final acoes = <Map<String, Object?>>[];
    await _pump(tester, _viewEscrita(), acoes: acoes);
    await tester.enterText(find.byType(TextField), 'um par de meias furadas');
    await tester.pump();
    await tester.tap(find.text('Enviar resposta'));
    await _assenta(tester);
    expect(acoes.where((a) => a['kind'] == 'responder'), hasLength(1));
    // Caiu na outra frase; voltar para a enviada mostra a travada.
    await tester.tap(find.text('Frase 1 · respondida'));
    await _assenta(tester);
    expect(find.text('ENVIADA · TRAVADA'), findsOneWidget);
    expect(find.textContaining('meias furadas'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('Editar'), findsNothing);
    expect(find.text('Enviar troca'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('confronto deitado: nenhum card grande branco apagado', (
    tester,
  ) async {
    await _pump(tester, _viewVotacaoDeitada(), tamanho: const Size(844, 390));
    expect(tester.takeException(), isNull);
    final coresGrandes = <Color>{};
    for (final elemento in find.byType(Material).evaluate()) {
      final material = elemento.widget as Material;
      final tamanho = tester.getSize(find.byWidget(material));
      if (tamanho.width > 150 && tamanho.height > 50) {
        coresGrandes.add(material.color ?? Colors.transparent);
      }
    }
    expect(coresGrandes, isNotEmpty);
    expect(coresGrandes, isNot(contains(FraseColors.papel)));
    expect(coresGrandes, isNot(contains(Colors.white)));
    // Frase + um card de cada lado, cada um com a sua cor.
    expect(coresGrandes.length, greaterThanOrEqualTo(3));
    // Sombra dura deslocada do cartaz.
    var temSombraDura = false;
    for (final elemento in find.byType(DecoratedBox).evaluate()) {
      final decoracao = (elemento.widget as DecoratedBox).decoration;
      if (decoracao is BoxDecoration) {
        for (final sombra in decoracao.boxShadow ?? const <BoxShadow>[]) {
          if (sombra.offset != Offset.zero && sombra.blurRadius == 0) {
            temSombraDura = true;
          }
        }
      }
    }
    expect(temSombraDura, isTrue);
  });

  testWidgets('placar em pé: título com letras coloridas e confirmação', (
    tester,
  ) async {
    final acoes = <Map<String, Object?>>[];
    await _pump(tester, _base('resultados'), acoes: acoes);
    expect(tester.takeException(), isNull);
    final titulo = tester.widget<Text>(find.text('PLACAR DA RODADA 1'));
    final cores = <Color?>{
      for (final span in (titulo.textSpan! as TextSpan).children!)
        (span as TextSpan).style?.color,
    };
    expect(cores.length, greaterThanOrEqualTo(4));
    // Não-anfitrião confirma e vê quem já confirmou.
    expect(find.textContaining('2 de 4 confirmaram'), findsOneWidget);
    await tester.ensureVisible(find.text('Confirmar · próxima rodada'));
    await tester.tap(find.text('Confirmar · próxima rodada'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(acoes, contains(equals({'kind': 'confirmar'})));
    expect(find.text('Confirmado · aguardando'), findsOneWidget);
    expect(find.textContaining('3 de 4 confirmaram'), findsOneWidget);
  });
}
