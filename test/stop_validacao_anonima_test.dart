import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mansao_dos_segredos/data/stop_categories.dart';
import 'package:mansao_dos_segredos/game/stop_engine.dart';
import 'package:mansao_dos_segredos/game/stop_solo.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/multiplayer/stop_adapter.dart';
import 'package:mansao_dos_segredos/ui/stop_screen.dart';

/// Validação anônima e agrupada do Stop (pedido do Cainã,
/// 2026-12-17): sem revelar quem escreveu cada resposta, iguais
/// aparecem uma única vez e valem (ou não) para todos os autores,
/// clique inverte o grupo inteiro, repetida continua 5 para cada
/// autor e única 10, na sala QR e no solo, com cards menores
/// cabendo deitado sem corte e sem rolagem.

final t0 = DateTime(2026, 12, 17, 21, 32);

List<StopCategoria> bancoFalso() => [
  for (var i = 0; i < 18; i++)
    StopCategoria(
      id: 'cat$i',
      nome: 'Categoria $i',
      temas: const {'classico', 'familia', 'polemica', 'criativa'},
      respostas: const ['Casa', 'Cachorro', 'Árvore', 'Dado'],
    ),
];

StopGame jogo({
  int jogadores = 4,
  int rodadas = 2,
  int categoriasPorRodada = 1,
  List<String> letras = const ['C', 'D'],
}) => StopGame(
  config: StopConfig(
    rodadas: rodadas,
    segundosEscrita: 60,
    categoriasPorRodada: categoriasPorRodada,
    gracaSegundos: 5,
  ),
  jogadores: [
    for (var i = 1; i <= jogadores; i++)
      StopJogador(
        id: 'p$i',
        nome: 'Jogador $i',
        personagem: i % 12,
        cor: i % 9,
      ),
  ],
  seed: 11,
  categorias: bancoFalso(),
  letras: letras,
);

List<Map> cards(StopGame game, [String quem = 'p1']) => [
  for (final r in game.viewFor(quem, t0)['validacaoRespostas'] as List)
    r as Map,
];

Map cardPorTexto(StopGame game, String texto, [String quem = 'p1']) =>
    cards(game, quem).firstWhere((c) => c['texto'] == texto);

void fecharValidacao(StopGame game) {
  var guard = 0;
  while (game.fase == StopFase.validacao && guard++ < 20) {
    game.advance('p1', t0);
  }
  expect(game.fase, StopFase.placar);
}

void esperarAnonimo(Map card) {
  for (final campo in [
    'jogadorId',
    'id',
    'nome',
    'personagem',
    'cor',
    'avatarId',
    'corId',
    'isBot',
    'souEu',
    'autores',
    'autorId',
  ]) {
    expect(card.containsKey(campo), isFalse, reason: campo);
  }
}

void main() {
  group('agrupamento e anonimato no motor', () {
    test('iguais com acento, caixa e espaço viram um card só, '
        'sem autor, e repetida vale 5 para cada autor', () {
      final game = jogo();
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      game.submitAnswer('p1', categoria, 'Cachorro', t0);
      game.submitAnswer('p2', categoria, ' cachorro ', t0);
      game.submitAnswer('p3', categoria, 'CACHORRO', t0);
      game.submitAnswer('p4', categoria, 'Casa', t0);
      game.advance('p1', t0);

      final lista = cards(game);
      expect(lista.length, 2);
      for (final card in lista) {
        esperarAnonimo(card);
      }
      final repetida = cardPorTexto(game, 'Cachorro');
      expect(repetida['quantidade'], 3);
      expect(repetida['repetida'], isTrue);
      expect(repetida['padraoValida'], isTrue);
      expect(repetida['validaParcial'], isTrue);
      // Só quem não escreveu vota no grupo: aqui, só o p4.
      expect(repetida['votantes'], 1);
      expect(repetida['precisaParaInverter'], 1);
      expect(repetida['minhaResposta'], isTrue);
      expect(repetida['possoVotar'], isFalse);
      final unica = cardPorTexto(game, 'Casa');
      expect(unica['quantidade'], 1);
      expect(unica['repetida'], isFalse);
      expect(unica['votantes'], 3);
      expect(unica['minhaResposta'], isFalse);
      expect(unica['possoVotar'], isTrue);

      // Ordem dos cards igual para todo mundo (não segue a mesa
      // nem muda por espectador).
      final ordemP1 = [for (final c in cards(game)) c['grupoId']];
      for (final quem in ['p2', 'p3', 'p4']) {
        expect([for (final c in cards(game, quem)) c['grupoId']], ordemP1);
      }
      // Cada um só reconhece o próprio card como seu.
      expect(cardPorTexto(game, 'Cachorro', 'p2')['minhaResposta'], isTrue);
      expect(cardPorTexto(game, 'Cachorro', 'p4')['minhaResposta'], isFalse);

      fecharValidacao(game);
      // Repetida: 5 para cada um dos três autores. Única: 10.
      expect(game.pontosRodadaDe('p1'), 5);
      expect(game.pontosRodadaDe('p2'), 5);
      expect(game.pontosRodadaDe('p3'), 5);
      expect(game.pontosRodadaDe('p4'), 10);
    });

    test('acento agrupa e a grafia do card é a mais repetida', () {
      final game = jogo(letras: const ['A', 'B']);
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      game.submitAnswer('p1', categoria, 'Árvore', t0);
      game.submitAnswer('p2', categoria, 'arvore', t0);
      game.submitAnswer('p3', categoria, 'ÁRVORE', t0);
      game.advance('p1', t0);
      final lista = cards(game);
      expect(lista.length, 1);
      expect(lista.single['quantidade'], 3);
      fecharValidacao(game);
      expect(game.pontosRodadaDe('p1'), 5);
      expect(game.pontosRodadaDe('p2'), 5);
      expect(game.pontosRodadaDe('p3'), 5);
      expect(game.pontosRodadaDe('p4'), 0);
    });

    test('inversão vale para o grupo inteiro: maioria, empate, '
        'desfazer e autor não vota', () {
      final game = jogo(jogadores: 6);
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      game.submitAnswer('p1', categoria, 'Cachorro', t0);
      game.submitAnswer('p2', categoria, 'cachorro', t0);
      game.submitAnswer('p3', categoria, 'Casa', t0);
      game.submitAnswer('p4', categoria, 'Cavalo', t0);
      game.submitAnswer('p5', categoria, 'Cadeira', t0);
      game.submitAnswer('p6', categoria, 'Caneta', t0);
      game.advance('p1', t0);
      final grupo = cardPorTexto(game, 'Cachorro')['grupoId'] as String;
      // 4 votantes (quem não escreveu), precisa de 3 marcas.
      expect(cardPorTexto(game, 'Cachorro')['votantes'], 4);
      expect(cardPorTexto(game, 'Cachorro')['precisaParaInverter'], 3);
      // Autor do grupo não vota nele.
      expect(game.alternarValidacao('p1', grupo, categoria, t0), isFalse);
      expect(game.alternarValidacao('p2', grupo, categoria, t0), isFalse);
      // 2 de 4 = empate com o padrão: continua valendo.
      expect(game.alternarValidacao('p3', grupo, categoria, t0), isTrue);
      expect(game.alternarValidacao('p4', grupo, categoria, t0), isTrue);
      expect(cardPorTexto(game, 'Cachorro')['validaParcial'], isTrue);
      // Maioria derruba o grupo inteiro de uma vez.
      expect(game.alternarValidacao('p5', grupo, categoria, t0), isTrue);
      expect(cardPorTexto(game, 'Cachorro')['validaParcial'], isFalse);
      // Clicar de novo desfaz e o grupo volta a valer.
      expect(game.alternarValidacao('p5', grupo, categoria, t0), isTrue);
      expect(cardPorTexto(game, 'Cachorro')['validaParcial'], isTrue);
      // Derrubar de vez: nenhum autor pontua aquela resposta.
      expect(game.alternarValidacao('p6', grupo, categoria, t0), isTrue);
      expect(cardPorTexto(game, 'Cachorro')['validaParcial'], isFalse);
      fecharValidacao(game);
      expect(game.pontosRodadaDe('p1'), 0);
      expect(game.pontosRodadaDe('p2'), 0);
      expect(game.pontosRodadaDe('p3'), 10);
    });

    test('só a letra agrupada nasce inválida e a maioria '
        'recupera para todos', () {
      final game = jogo();
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      game.submitAnswer('p1', categoria, 'C', t0);
      game.submitAnswer('p2', categoria, 'c', t0);
      game.submitAnswer('p3', categoria, 'Casa', t0);
      // p4 não responde: nem aparece.
      game.advance('p1', t0);
      expect(cards(game).length, 2);
      final grupoLetra =
          cards(game).firstWhere((c) => c['quantidade'] == 2)['grupoId']
              as String;
      final cardLetra = cards(game)
          .firstWhere((c) => c['grupoId'] == grupoLetra);
      expect(cardLetra['padraoValida'], isFalse);
      expect(cardLetra['validaParcial'], isFalse);
      expect(cardLetra['votantes'], 2);
      // 1 de 2 não recupera (empate mantém o padrão).
      expect(game.alternarValidacao('p3', grupoLetra, categoria, t0), isTrue);
      expect(
        cards(game)
            .firstWhere((c) => c['grupoId'] == grupoLetra)['validaParcial'],
        isFalse,
      );
      expect(game.alternarValidacao('p4', grupoLetra, categoria, t0), isTrue);
      expect(
        cards(game)
            .firstWhere((c) => c['grupoId'] == grupoLetra)['validaParcial'],
        isTrue,
      );
      fecharValidacao(game);
      // Recuperada e repetida: 5 para cada autor.
      expect(game.pontosRodadaDe('p1'), 5);
      expect(game.pontosRodadaDe('p2'), 5);
      expect(game.pontosRodadaDe('p3'), 10);
    });

    test('todo mundo igual: ninguém vota, padrão fica, 5 cada', () {
      final game = jogo(jogadores: 3);
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      for (final id in ['p1', 'p2', 'p3']) {
        game.submitAnswer(id, categoria, 'Casa', t0);
      }
      game.advance('p1', t0);
      final card = cards(game).single;
      expect(card['quantidade'], 3);
      expect(card['votantes'], 0);
      expect(card['possoVotar'], isFalse);
      expect(card['validaParcial'], isTrue);
      expect(
        game.alternarValidacao('p1', card['grupoId'] as String, categoria, t0),
        isFalse,
      );
      fecharValidacao(game);
      for (final id in ['p1', 'p2', 'p3']) {
        expect(game.pontosRodadaDe(id), 5);
      }
    });

    test('bônus de STOP e última rodada em dobro com repetida', () {
      final game = jogo(rodadas: 1, categoriasPorRodada: 2);
      game.start(t0);
      final c1 = game.categoriasRodada[0].id;
      final c2 = game.categoriasRodada[1].id;
      // p1 grita STOP; p2 repete a resposta dele numa categoria.
      game.submitAnswer('p1', c1, 'Casa', t0);
      game.submitAnswer('p1', c2, 'Cachorro', t0);
      game.submitAnswer('p2', c1, 'casa', t0);
      game.submitAnswer('p2', c2, 'Cavalo', t0);
      expect(game.callStop('p1', t0), isTrue);
      game.tick(t0.add(const Duration(seconds: 5)));
      expect(game.fase, StopFase.validacao);
      fecharValidacao(game);
      // Última rodada em dobro: repetida 5×2, única 10×2,
      // bônus do STOP 5×2 (todas as do p1 valeram).
      expect(game.pontosRodadaDe('p1'), 10 + 20 + 10);
      expect(game.pontosRodadaDe('p2'), 10 + 20);
      expect(game.viewFor('p1', t0)['bonusStopAplicado'], isTrue);
    });
  });

  group('sala QR e solo', () {
    test('visão do convidado anônima, clique por grupo e '
        'reconexão preserva a marca', () {
      var now = t0;
      final adapter = StopAdapter(
        config: const StopConfig(
          rodadas: 2,
          segundosEscrita: 60,
          categoriasPorRodada: 1,
          gracaSegundos: 5,
        ),
        seed: 5,
        clock: () => now,
        categorias: bancoFalso(),
        letras: const ['C', 'D'],
      );
      RoomPlayer jogador(String id, String nome, {bool host = false}) =>
          RoomPlayer(
            id: id,
            name: nome,
            token: 'token-$id',
            isHost: host,
            ready: true,
            avatarId: 'gato',
            corId: 'azul',
          );
      adapter.start([
        jogador('p1', 'Ana', host: true),
        jogador('p2', 'Beto'),
        jogador('p3', 'Cida'),
        jogador('p4', 'Davi'),
      ]);
      final categoria = adapter.game!.categoriasRodada.first.id;
      for (final (id, texto) in [
        ('p1', 'Casa'),
        ('p2', 'casa'),
        ('p3', 'Cachorro'),
      ]) {
        expect(
          adapter.handleAction(id, {
            'kind': 'resposta',
            'categoriaId': categoria,
            'texto': texto,
          }),
          isNull,
        );
      }
      expect(adapter.handleAction('p1', {'kind': 'avancar'}), isNull);
      // Convidado (p4, não respondeu) vê cards sem autor.
      final view = adapter.viewFor('p4');
      final lista = [
        for (final r in view['validacaoRespostas'] as List) r as Map,
      ];
      expect(lista.length, 2);
      for (final card in lista) {
        esperarAnonimo(card);
      }
      final grupoCasa =
          lista.firstWhere((c) => c['quantidade'] == 2)['grupoId'] as String;
      // Autor não clica no próprio grupo; quem não escreveu, sim.
      expect(
        adapter.handleAction('p1', {
          'kind': 'alternar_validacao',
          'grupoId': grupoCasa,
        }),
        isNotNull,
      );
      // Votantes do grupo: p3 e p4 (precisa dos 2 para derrubar).
      expect(
        adapter.handleAction('p4', {
          'kind': 'alternar_validacao',
          'grupoId': grupoCasa,
        }),
        isNull,
      );
      Map cardCasa(String quem) =>
          (adapter.viewFor(quem)['validacaoRespostas'] as List)
              .cast<Map>()
              .firstWhere((c) => c['grupoId'] == grupoCasa);
      expect(cardCasa('p4')['minhaMarca'], isTrue);
      expect(cardCasa('p4')['validaParcial'], isTrue);
      // Cai e volta: a marca continua lá (serialização/reconexão
      // não dependem de autor no card).
      adapter.setConnected('p4', false);
      adapter.setConnected('p4', true);
      expect(cardCasa('p4')['minhaMarca'], isTrue);
      expect(cardCasa('p4')['marcasInverter'], 1);
      // Segundo votante derruba o grupo para os dois autores.
      expect(
        adapter.handleAction('p3', {
          'kind': 'alternar_validacao',
          'grupoId': grupoCasa,
        }),
        isNull,
      );
      expect(cardCasa('p4')['validaParcial'], isFalse);
      now = now.add(const Duration(seconds: 1));
      adapter.dispose();
    });

    test('solo: bots votam por grupo e a visão é anônima', () {
      final solo = StopSoloSession(
        config: const StopSoloConfig(
          stopConfig: StopConfig(
            rodadas: 2,
            segundosEscrita: 60,
            categoriasPorRodada: 1,
          ),
          botCount: 5,
          fastPace: false,
          botsSugeremCategorias: false,
        ),
        seed: 42,
        categorias: bancoFalso(),
        letras: const ['C', 'D'],
      );
      var now = t0;
      solo.start(now);
      final categoria = solo.game.categoriasRodada.first.id;
      expect(
        solo.action('resposta', {
          'categoriaId': categoria,
          'texto': 'Casa',
        }, now),
        isTrue,
      );
      // Bots escrevem; depois a escrita fecha e abre a validação.
      for (var i = 0; i < 70 && solo.game.fase == StopFase.escrita; i++) {
        now = now.add(const Duration(seconds: 1));
        solo.step(now);
      }
      if (solo.game.fase == StopFase.escrita) {
        expect(solo.action('avancar', const {}, now), isTrue);
      }
      expect(solo.game.fase, StopFase.validacao);
      // Bots votam e confirmam nos ritmos deles; o humano ainda
      // não confirmou, então a categoria continua aberta.
      for (var i = 0; i < 40; i++) {
        now = now.add(const Duration(seconds: 1));
        solo.step(now);
      }
      expect(solo.game.fase, StopFase.validacao);
      final view = solo.view(now);
      final lista = [
        for (final r in view['validacaoRespostas'] as List) r as Map,
      ];
      expect(lista, isNotEmpty);
      for (final card in lista) {
        esperarAnonimo(card);
        // Voto de bot é por grupo: marcas nunca passam dos
        // votantes e o estado segue padrão/maioria.
        final marcas = card['marcasInverter'] as int;
        final votantes = card['votantes'] as int;
        expect(marcas, lessThanOrEqualTo(votantes));
        if (votantes > 0) {
          expect(
            card['validaParcial'],
            (card['padraoValida'] as bool) != (marcas * 2 > votantes),
          );
        }
      }
      // Humano clica num grupo que não é dele, pelo grupoId.
      final clicavel = lista.firstWhere((c) => c['possoVotar'] == true);
      final marcaAntes = clicavel['minhaMarca'] as bool;
      expect(
        solo.action('alternar_validacao', {
          'grupoId': clicavel['grupoId'],
          'categoriaId': categoria,
        }, now),
        isTrue,
      );
      final depois = (solo.view(now)['validacaoRespostas'] as List)
          .cast<Map>()
          .firstWhere((c) => c['grupoId'] == clicavel['grupoId']);
      expect(depois['minhaMarca'], !marcaAntes);
    });
  });

  group('layout deitado dos cards menores', () {
    Map<String, Object?> viewValidacao12() => {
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
      'validacaoRespostas': [
        for (var i = 1; i <= 12; i++)
          {
            'grupoId': 'grupo:resposta$i',
            'texto': 'Profissional de panificação artesanal $i',
            // Um grupo repetido para o selo aparecer no layout.
            'quantidade': i == 3 ? 3 : 1,
            'repetida': i == 3,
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
      'jogadores': [
        for (var i = 1; i <= 12; i++)
          {
            'jogadorId': 'p$i',
            'nome': 'Jogador $i',
            'personagem': i % 12,
            'cor': i % 9,
            'souEu': i == 1,
            'conectado': true,
          },
      ],
      'confirmados': <String>[],
      'todosConfirmaram': false,
    };

    for (final tamanho in const [
      Size(844, 390),
      Size(800, 360),
      Size(915, 412),
    ]) {
      testWidgets('12 cards anônimos sem corte nem rolagem em '
          '${tamanho.width.toInt()}x${tamanho.height.toInt()}', (tester) async {
        SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
        tester.view.physicalSize = tamanho;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final acoes = <Map<String, Object?>>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StopView(
                view: viewValidacao12(),
                isHost: true,
                topInset: 56,
                onAction: acoes.add,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        if (find.text('Toque para validar').evaluate().isNotEmpty) {
          await tester.tap(find.text('Toque para validar'));
          await tester.pump(const Duration(milliseconds: 400));
        }

        expect(tester.takeException(), isNull);
        expect(find.byType(Scrollable), findsNothing);
        // Categoria em destaque, maior que o título discreto.
        final alturaCategoria = tester.getSize(find.text('Profissão')).height;
        expect(alturaCategoria, greaterThan(18));
        expect(alturaCategoria, lessThan(28));
        // Nenhum nome de autor; selo de repetida visível.
        expect(find.text('Jogador 2'), findsNothing);
        expect(find.text('×3'), findsOneWidget);
        expect(find.text('VALE'), findsNWidgets(12));
        // Todas as respostas inteiras, dentro da tela e sem
        // reticências de corte.
        for (var i = 1; i <= 12; i++) {
          final finder = find.text('Profissional de panificação artesanal $i');
          expect(finder, findsOneWidget, reason: 'resposta $i');
          final rect = tester.getRect(finder);
          expect(rect.top, greaterThanOrEqualTo(0));
          expect(rect.bottom, lessThanOrEqualTo(tamanho.height));
          expect(rect.right, lessThanOrEqualTo(tamanho.width));
          final paragrafo = tester.renderObject<RenderParagraph>(finder);
          expect(
            paragrafo.didExceedMaxLines,
            isFalse,
            reason: 'resposta $i cortada',
          );
        }
        expect(find.text('Confirmar').hitTestable(), findsOneWidget);
        // Clique manda o grupo, nunca um jogador.
        await tester.tap(find.text('Profissional de panificação artesanal 2'));
        await tester.pump(const Duration(milliseconds: 300));
        final clique = acoes.lastWhere(
          (a) => a['tipo'] == 'alternar_validacao',
        );
        expect(clique['grupoId'], 'grupo:resposta2');
        expect(clique.containsKey('jogadorId'), isFalse);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
