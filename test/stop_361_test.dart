import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mansao_dos_segredos/data/stop_categories.dart';
import 'package:mansao_dos_segredos/game/stop_engine.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/multiplayer/stop_adapter.dart';
import 'package:mansao_dos_segredos/ui/stop_screen.dart';

/// Stop 3.6.1 — correções da captura real do Cainã:
/// validação/placar deitados sem corte e sem rolagem (até 12
/// jogadores, respostas longas, tamanhos reais), categorias
/// montadas pelo anfitrião (20+ sugestões, sugestão de jogador
/// aprovada/recusada, solo com bots sugerindo, trava de início) e
/// votação sem botões (nasce válida, só a letra nasce inválida,
/// clique inverte/desfaz, vazia fora, pontos coerentes).

final t0 = DateTime(2026, 12, 17, 20);

List<StopCategoria> bancoFalso({int categorias = 18}) => [
  for (var i = 0; i < categorias; i++)
    StopCategoria(
      id: 'cat$i',
      nome: 'Categoria $i',
      temas: const {'classico', 'familia', 'polemica', 'criativa'},
      respostas: const ['Abacaxi', 'Banana', 'Casa', 'Dado'],
    ),
];

Map<String, Object?> _jogador(int i, {bool souEu = false}) => {
  'jogadorId': 'p$i',
  'nome': 'Jogador $i',
  'personagem': i % 12,
  'cor': i % 9,
  'souEu': souEu,
  'conectado': true,
};

Map<String, Object?> _viewValidacao12() => {
  'gameId': 'stop',
  'fase': 'validacao',
  'rodada': 2,
  'totalRodadas': 5,
  'letra': 'P',
  'categorias': [
    {'id': 'profissao', 'nome': 'Profissão'},
  ],
  'validacaoCategoria': 0,
  'validacaoTotal': 6,
  'validacaoCategoriaId': 'profissao',
  'validacaoCategoriaNome': 'Profissão',
  // Validação anônima e agrupada: card sem nome/avatar/cor de autor.
  'validacaoRespostas': [
    for (var i = 1; i <= 12; i++)
      {
        'grupoId': 'grupo:resposta$i',
        // Respostas longas (perto do teto de 40 letras).
        'texto': 'Profissional de panificação artesanal $i',
        'quantidade': 1,
        'repetida': false,
        'padraoValida': true,
        'validaParcial': true,
        'minhaMarca': false,
        'marcasInverter': 0,
        'votantes': 11,
        'precisaParaInverter': 6,
        'possoVotar': i != 1,
        'minhaResposta': i == 1,
      },
  ],
  'jogadores': [for (var i = 1; i <= 12; i++) _jogador(i, souEu: i == 1)],
  'confirmados': <String>[],
  'todosConfirmaram': false,
};

Map<String, Object?> _viewPlacar12() => {
  ..._viewValidacao12(),
  'fase': 'placar',
  'placar': [
    for (var i = 1; i <= 12; i++)
      {
        ..._jogador(i, souEu: i == 1),
        'pontos': 130 - i * 7,
        'pontosRodada': 30 - i,
      },
  ],
};

Future<void> _pumpDeitado(
  WidgetTester tester,
  Size tamanho,
  Map<String, Object?> view,
  List<Map<String, Object?>> acoes,
) async {
  SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: StopView(
          view: view,
          isHost: true,
          topInset: 56,
          onAction: acoes.add,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  // Transição da validação sai no toque.
  if (find.text('Toque para validar').evaluate().isNotEmpty) {
    await tester.tap(find.text('Toque para validar'));
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  group('layout deitado sem corte e sem rolagem', () {
    for (final tamanho in const [
      Size(844, 390),
      Size(800, 360),
      Size(915, 412),
    ]) {
      testWidgets('validação 12 jogadores respostas longas em '
          '${tamanho.width.toInt()}x${tamanho.height.toInt()}', (tester) async {
        final acoes = <Map<String, Object?>>[];
        await _pumpDeitado(tester, tamanho, _viewValidacao12(), acoes);

        expect(tester.takeException(), isNull);
        // Nada de tela rolável nem botões vale/não vale.
        expect(find.byType(Scrollable), findsNothing);
        expect(find.text('Vale'), findsNothing);
        expect(find.text('Não vale'), findsNothing);
        // Título discreto e categoria em destaque, numa linha só
        // (cards menores liberaram altura para ela).
        expect(
          tester.getSize(find.text('Vale ou não vale?')).height,
          lessThan(20),
        );
        expect(tester.getSize(find.text('Profissão')).height, lessThan(28));
        // Nenhum nome de autor nos cards.
        expect(find.text('Jogador 2'), findsNothing);
        // Todas as 12 respostas completas e dentro da tela.
        for (var i = 1; i <= 12; i++) {
          final finder = find.text('Profissional de panificação artesanal $i');
          expect(finder, findsOneWidget, reason: 'resposta $i');
          final rect = tester.getRect(finder);
          expect(rect.top, greaterThanOrEqualTo(0));
          expect(rect.bottom, lessThanOrEqualTo(tamanho.height));
          expect(rect.right, lessThanOrEqualTo(tamanho.width));
        }
        expect(find.text('VALE'), findsNWidgets(12));
        // Confirmar menor, embaixo e tocável.
        final confirmar = find.text('Confirmar');
        expect(confirmar.hitTestable(), findsOneWidget);
        expect(
          tester.getRect(confirmar).bottom,
          greaterThan(tamanho.height - 60),
        );
        // Clicar num card marca a inversão.
        await tester.tap(find.text('Profissional de panificação artesanal 2'));
        await tester.pump(const Duration(milliseconds: 300));
        final clique = acoes.lastWhere(
          (a) => a['tipo'] == 'alternar_validacao',
        );
        expect(clique['grupoId'], 'grupo:resposta2');
        expect(clique.containsKey('jogadorId'), isFalse);
        expect(tester.takeException(), isNull);
      });

      testWidgets('placar 12 jogadores em '
          '${tamanho.width.toInt()}x${tamanho.height.toInt()}', (tester) async {
        final acoes = <Map<String, Object?>>[];
        await _pumpDeitado(tester, tamanho, _viewPlacar12(), acoes);

        expect(tester.takeException(), isNull);
        expect(find.byType(Scrollable), findsNothing);
        for (var i = 1; i <= 12; i++) {
          final finder = find.text('Jogador $i');
          expect(finder, findsOneWidget, reason: 'jogador $i');
          final rect = tester.getRect(finder);
          expect(rect.bottom, lessThanOrEqualTo(tamanho.height));
          expect(rect.right, lessThanOrEqualTo(tamanho.width));
        }
        expect(find.text('Confirmar').hitTestable(), findsOneWidget);
      });
    }
  });

  group('votação sem botões: pontos coerentes', () {
    test('válida pontua, só-letra recuperada pontua, derrubada e '
        'vazia não pontuam', () {
      final game = StopGame(
        config: const StopConfig(
          rodadas: 2,
          segundosEscrita: 60,
          categoriasPorRodada: 1,
        ),
        jogadores: const [
          StopJogador(id: 'p1', nome: 'Ana'),
          StopJogador(id: 'p2', nome: 'Beto'),
          StopJogador(id: 'p3', nome: 'Cida'),
          StopJogador(id: 'p4', nome: 'Davi'),
        ],
        seed: 3,
        categorias: bancoFalso(),
        letras: const ['C', 'D'],
      );
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      game.submitAnswer('p1', categoria, 'Cachorro quente', t0);
      game.submitAnswer('p2', categoria, game.letra, t0); // só a letra
      game.submitAnswer('p3', categoria, 'Casa inventada', t0);
      // p4 não responde: nem aparece.
      game.advance('p1', t0);
      final respostas = game.viewFor('p1', t0)['validacaoRespostas'] as List;
      expect(respostas.length, 3);
      // Maioria (2 de 3 votantes) recupera a só-letra do p2 e
      // derruba a válida do p3.
      game.alternarValidacao('p1', 'p2', categoria, t0);
      game.alternarValidacao('p3', 'p2', categoria, t0);
      game.alternarValidacao('p1', 'p3', categoria, t0);
      game.alternarValidacao('p2', 'p3', categoria, t0);
      var guard = 0;
      while (game.fase == StopFase.validacao && guard++ < 10) {
        game.advance('p1', t0);
      }
      expect(game.fase, StopFase.placar);
      expect(game.pontosRodadaDe('p1'), 10);
      expect(game.pontosRodadaDe('p2'), 10);
      expect(game.pontosRodadaDe('p3'), 0);
      expect(game.pontosRodadaDe('p4'), 0);
    });
  });

  group('categorias montadas pelo anfitrião', () {
    testWidgets('configuração mostra 20+ sugestões e marca/desmarca', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
      tester.view.physicalSize = const Size(480, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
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

      // Pelo menos 20 sugestões do jogo visíveis para selecionar.
      final sugestoes = stopCategoriasDoTema('classico');
      expect(sugestoes.length, greaterThanOrEqualTo(20));
      var visiveis = 0;
      for (final categoria in sugestoes) {
        if (find.text(categoria.nome).evaluate().isNotEmpty) visiveis++;
      }
      expect(visiveis, greaterThanOrEqualTo(20));

      // Marcar e desmarcar uma sugestão mexe no contador.
      await Scrollable.ensureVisible(
        tester.element(find.text('Animal')),
        alignment: 0.4,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Animal'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('1 de 6 categorias'), findsOneWidget);
      await tester.tap(find.text('Animal'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('0 de 6 categorias'), findsOneWidget);
    });

    test('lobby: anfitrião marca/desmarca, jogador sugere uma, '
        'aprovada entra, recusada não, tirar funciona', () {
      final adapter = StopAdapter(
        config: const StopConfig(
          rodadas: 3,
          categoriasPorRodada: 2,
          incluirCategoriasDoBanco: false,
        ),
        seed: 5,
        clock: () => t0,
        categorias: bancoFalso(),
        letras: const ['A', 'B', 'C'],
        hostId: 'p1',
      );
      // Sem nada escolhido: motivo claro e lista vazia (nada imposto).
      expect(adapter.motivoNaoComecar, isNotNull);
      var view = adapter.lobbyViewFor('p1');
      expect((view['categoriasDaPartida'] as List), isEmpty);
      expect((view['sugestoesDoJogo'] as List).length, 18);

      // Só o anfitrião marca; marcar e desmarcar.
      expect(
        adapter.handleAction('p2', {
          'kind': 'alternar_categoria',
          'categoriaId': 'cat0',
        }),
        isNotNull,
      );
      for (final id in ['cat0', 'cat1', 'cat2', 'cat3', 'cat4', 'cat5']) {
        expect(
          adapter.handleAction('p1', {
            'kind': 'alternar_categoria',
            'categoriaId': id,
          }),
          isNull,
        );
      }
      expect(adapter.motivoNaoComecar, isNull);
      expect(
        adapter.handleAction('p1', {
          'kind': 'alternar_categoria',
          'categoriaId': 'cat5',
        }),
        isNull,
      );
      view = adapter.lobbyViewFor('p1');
      expect((view['categoriasDaPartida'] as List).length, 5);

      // Cada jogador sugere uma; a segunda é recusada.
      expect(
        adapter.handleAction('p2', {
          'kind': 'sugerir_categoria',
          'nome': 'Superpoder inútil',
        }),
        isNull,
      );
      expect(
        adapter.handleAction('p2', {
          'kind': 'sugerir_categoria',
          'nome': 'Outra ideia',
        }),
        isNotNull,
      );
      expect(
        adapter.handleAction('p3', {
          'kind': 'sugerir_categoria',
          'nome': 'Nome de banda',
        }),
        isNull,
      );
      view = adapter.lobbyViewFor('p1');
      final sugestoes = (view['sugestoes'] as List).cast<Map>();
      final doP2 = sugestoes.firstWhere((s) => s['autorId'] == 'p2');
      final doP3 = sugestoes.firstWhere((s) => s['autorId'] == 'p3');
      // Aprovada entra na lista final; recusada não entra.
      expect(
        adapter.handleAction('p1', {
          'kind': 'aprovar_categoria',
          'sugestaoId': doP2['id'],
        }),
        isNull,
      );
      expect(
        adapter.handleAction('p1', {
          'kind': 'recusar_categoria',
          'sugestaoId': doP3['id'],
        }),
        isNull,
      );
      view = adapter.lobbyViewFor('p1');
      final nomes = (view['categoriasDaPartida'] as List)
          .cast<Map>()
          .map((c) => c['nome'])
          .toList();
      expect(nomes, contains('Superpoder inútil'));
      expect(nomes, isNot(contains('Nome de banda')));
      // Tirar a aprovada da lista funciona (e o autor pode sugerir
      // de novo depois).
      expect(
        adapter.handleAction('p1', {
          'kind': 'remover_categoria',
          'categoriaId': 'turma_superpoder_inutil',
        }),
        isNull,
      );
      view = adapter.lobbyViewFor('p1');
      expect(
        (view['categoriasDaPartida'] as List).cast<Map>().map((c) => c['nome']),
        isNot(contains('Superpoder inútil')),
      );
      expect(
        adapter.handleAction('p2', {
          'kind': 'sugerir_categoria',
          'nome': 'Superpoder inútil',
        }),
        isNull,
      );
      adapter.dispose();
    });

    test('sala só começa com categorias suficientes; sorteio fica '
        'na lista escolhida sem repetir', () {
      final adapter = StopAdapter(
        config: const StopConfig(
          rodadas: 3,
          categoriasPorRodada: 2,
          categoriasEscolhidasIds: ['cat0', 'cat1'],
          incluirCategoriasDoBanco: false,
        ),
        seed: 5,
        clock: () => t0,
        categorias: bancoFalso(),
        letras: const ['A', 'B', 'C'],
      );
      final room = Room(code: 'ABC123', hostName: 'Ana', adapter: adapter);
      room.join(name: 'Beto', code: 'ABC123');
      room.join(name: 'Cida', code: 'ABC123');
      for (final player in room.players) {
        room.setReady(player.id, true);
      }
      // 2 escolhidas = uma rodada cheia: pode começar.
      expect(room.canStart, isTrue);
      // Anfitrião tira uma no lobby: trava com motivo claro.
      expect(
        room.act(room.host.id, {
          'kind': 'remover_categoria',
          'categoriaId': 'cat1',
        }).ok,
        isTrue,
      );
      expect(room.canStart, isFalse);
      expect(room.lobbyJson()['motivoNaoComecar'], isNotNull);
      expect(room.start(room.host.id).ok, isFalse);
      // Completa a lista e começa: rodadas só com as escolhidas,
      // sem repetir enquanto houver inéditas.
      for (final id in ['cat1', 'cat2', 'cat3', 'cat4', 'cat5']) {
        room.act(room.host.id, {
          'kind': 'alternar_categoria',
          'categoriaId': id,
        });
      }
      expect(room.canStart, isTrue);
      expect(room.start(room.host.id).ok, isTrue);
      final usadas = <String>{};
      for (var rodada = 0; rodada < 3; rodada++) {
        for (final categoria in adapter.game!.categoriasRodada) {
          expect([
            'cat0',
            'cat1',
            'cat2',
            'cat3',
            'cat4',
            'cat5',
          ], contains(categoria.id));
          expect(usadas.add(categoria.id), isTrue, reason: 'repetiu');
        }
        adapter.game!.advance(room.host.id, t0);
        var guard = 0;
        while (adapter.game!.fase == StopFase.validacao && guard++ < 10) {
          adapter.game!.advance(room.host.id, t0);
        }
        adapter.game!.advance(room.host.id, t0);
      }
      adapter.dispose();
    });

    testWidgets('painel do lobby: anfitrião inclui sugestão e vê '
        '20+ sugestões do jogo', (tester) async {
      SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
      tester.view.physicalSize = const Size(480, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final acoes = <Map<String, Object?>>[];
      final sugestoesJogo = stopCategoriasDoTema('classico');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StopLobbyCategorias(
                isHost: true,
                onAction: acoes.add,
                view: {
                  'categoriasDaPartida': [
                    {'id': 'animal', 'nome': 'Animal', 'daTurma': false},
                  ],
                  'categoriasPorRodada': 6,
                  'motivoNaoComecar': 'Escolha pelo menos 6 categorias',
                  'sugestoes': [
                    {
                      'id': 'sug1',
                      'nome': 'Superpoder inútil',
                      'autorId': 'p2',
                      'autorNome': 'Beto',
                      'autorAvatarId': 'gato',
                      'autorCorId': 'azul',
                      'status': 'pendente',
                      'minha': false,
                      'possoDecidir': true,
                    },
                  ],
                  'sugestoesDoJogo': [
                    for (final c in sugestoesJogo)
                      {
                        'id': c.id,
                        'nome': c.nome,
                        'selecionada': c.id == 'animal',
                      },
                  ],
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Categorias da partida'), findsOneWidget);
      expect(find.text('Superpoder inútil'), findsOneWidget);
      expect(find.textContaining('sugestão de Beto'), findsOneWidget);
      var visiveis = 0;
      for (final categoria in sugestoesJogo) {
        if (find.text(categoria.nome).evaluate().isNotEmpty) visiveis++;
      }
      expect(visiveis, greaterThanOrEqualTo(20));
      await tester.ensureVisible(find.text('Incluir na lista'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Incluir na lista'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(acoes.single['kind'], 'aprovar_categoria');
      expect(acoes.single['sugestaoId'], 'sug1');
    });

    testWidgets('solo: bots sugerem e o humano escolhe antes de '
        'começar', (tester) async {
      SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
      tester.view.physicalSize = const Size(480, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: StopSoloSetupScreen(
            config: StopConfig(
              rodadas: 3,
              categoriasPorRodada: 2,
              incluirCategoriasDoBanco: false,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      await tester.scrollUntilVisible(
        find.text('Sugestões dos bots'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 400));
      // Uma sugestão por bot (5 bots), com o nome de quem sugeriu.
      final chipsBots = find.textContaining(' · ');
      expect(chipsBots.evaluate().length, 5);
      // Sem escolher nada, começar fica travado com aviso.
      await tester.scrollUntilVisible(
        find.text('Começar partida solo'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Faltam 2 categorias'), findsOneWidget);
      // Incluir duas sugestões dos bots libera o começo.
      await tester.scrollUntilVisible(
        find.text('Sugestões dos bots'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(chipsBots.at(0));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(chipsBots.at(1));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.scrollUntilVisible(
        find.text('Começar partida solo'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Faltam'), findsNothing);
      await tester.tap(find.text('Começar partida solo'));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(StopSoloGameScreen), findsOneWidget);
      // Sai da partida (cancela o timer da sessão).
      await tester.tap(find.byTooltip('Sair da partida solo'));
      await tester.pump(const Duration(milliseconds: 600));
    });
  });
}
