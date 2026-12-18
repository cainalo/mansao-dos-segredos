import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/data/impostor_content.dart';
import 'package:mansao_dos_segredos/game/impostor_engine.dart';
import 'package:mansao_dos_segredos/game/impostor_solo.dart';
import 'package:mansao_dos_segredos/game/party_common.dart';
import 'package:mansao_dos_segredos/multiplayer/impostor_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/ui/impostor_screen.dart';

List<PartyJogador> _jogadores(int n) => [
  for (var i = 1; i <= n; i++)
    PartyJogador(id: 'p$i', nome: 'Jogador $i', personagem: i % 12, cor: i % 9),
];

ImpostorGame _jogo({
  int jogadores = 5,
  ImpostorConfig config = const ImpostorConfig(rodadas: 3),
  int seed = 42,
}) {
  final game = ImpostorGame(
    config: config,
    jogadores: _jogadores(jogadores),
    hostId: 'p1',
    seed: seed,
  );
  game.start(DateTime(2026, 12, 17, 20));
  return game;
}

final _inicio = DateTime(2026, 12, 17, 20);
int _contadorPista = 0;

/// Dá pistas válidas para todo mundo até a discussão.
void _darTodasPistas(ImpostorGame game) {
  var guarda = 0;
  while (game.fase == ImpostorFase.pistas && guarda++ < 40) {
    final vez = game.vezDe!;
    final erro = game.handleAction(vez, {
      'kind': 'pista',
      'tipo': 'pista',
      'texto': 'dica${_contadorPista++}',
    }, _inicio);
    expect(erro, isNull);
  }
  expect(game.fase, ImpostorFase.discussao);
}

void _confirmarTodos(ImpostorGame game) {
  for (final j in game.jogadores) {
    game.handleAction(j.id, {
      'kind': 'confirmar',
      'tipo': 'confirmar',
    }, _inicio);
  }
}

void _votar(ImpostorGame game, String de, String para) {
  final erro = game.handleAction(de, {
    'kind': 'votar',
    'tipo': 'votar',
    'alvoId': para,
  }, _inicio);
  expect(erro, isNull);
}

int _pontos(ImpostorGame game, String id) =>
    game.jogadores.firstWhere((j) => j.id == id).pontos;

void main() {
  group('conteúdo', () {
    test('14 categorias x 18 palavras, pistas específicas e vagas', () {
      expect(impostorCategorias.length, greaterThanOrEqualTo(14));
      var total = 0;
      for (final categoria in impostorCategorias) {
        expect(
          categoria.palavras.length,
          greaterThanOrEqualTo(18),
          reason: categoria.nome,
        );
        expect(
          categoria.pistasVagas.length,
          greaterThanOrEqualTo(6),
          reason: categoria.nome,
        );
        for (final palavra in categoria.palavras) {
          total++;
          expect(
            palavra.pistas.length,
            greaterThanOrEqualTo(6),
            reason: palavra.palavra,
          );
        }
      }
      expect(total, greaterThanOrEqualTo(252));
    });

    test('config json ida e volta + sanitização', () {
      const config = ImpostorConfig(
        rodadas: 7,
        categoriasIds: ['animais', 'inexistente'],
        dicaCategoria: false,
        tempoPista: 99,
        duasVoltas: true,
        doisImpostores: true,
        palavrasTurma: [
          ImpostorPalavraTurma(palavra: 'rolê', categoria: 'Da turma'),
        ],
      );
      final volta = ImpostorConfig.fromJson(config.toJson());
      expect(volta.rodadas, 7);
      expect(volta.categoriasIds, ['animais']);
      expect(volta.dicaCategoria, isFalse);
      expect(volta.tempoPista, 60);
      expect(volta.palavrasTurma.single.palavra, 'rolê');
    });

    test('dois impostores só com 7+ jogadores', () {
      final pequeno = _jogo(
        jogadores: 5,
        config: const ImpostorConfig(doisImpostores: true),
      );
      expect(pequeno.impostorIds.length, 1);
      final grande = _jogo(
        jogadores: 8,
        config: const ImpostorConfig(doisImpostores: true),
      );
      expect(grande.impostorIds.length, 2);
    });
  });

  group('motor', () {
    test('rodada completa: pego, chute errado, pontos e placar', () {
      final game = _jogo();
      final impostor = game.impostorIds.single;
      _darTodasPistas(game);
      _confirmarTodos(game);
      expect(game.fase, ImpostorFase.votacao);
      for (final j in game.jogadores) {
        _votar(
          game,
          j.id,
          j.id == impostor ? (impostor == 'p1' ? 'p2' : 'p1') : impostor,
        );
      }
      expect(game.fase, ImpostorFase.revelacao);
      expect(game.viewFor('p1', _inicio)['escapou'], isFalse);
      _confirmarTodos(game);
      expect(game.fase, ImpostorFase.chute);
      final erro = game.handleAction(impostor, {
        'kind': 'chute',
        'tipo': 'chute',
        'texto': 'palavraerrada',
      }, _inicio);
      expect(erro, isNull);
      expect(game.fase, ImpostorFase.placar);
      // Quem votou no impostor: 100 + 50 extra (chute errado).
      for (final j in game.jogadores) {
        expect(_pontos(game, j.id), j.id == impostor ? 0 : 150, reason: j.id);
      }
      _confirmarTodos(game);
      expect(game.fase, ImpostorFase.pistas);
      expect(game.rodada, 2);
    });

    test('impostor pego que acerta o chute leva 150', () {
      final game = _jogo(seed: 7);
      final impostor = game.impostorIds.single;
      final palavra = game.palavraAtual!.palavra;
      _darTodasPistas(game);
      _confirmarTodos(game);
      for (final j in game.jogadores) {
        _votar(
          game,
          j.id,
          j.id == impostor ? (impostor == 'p1' ? 'p2' : 'p1') : impostor,
        );
      }
      _confirmarTodos(game);
      game.handleAction(impostor, {
        'kind': 'chute',
        'tipo': 'chute',
        'texto': palavra,
      }, _inicio);
      expect(game.fase, ImpostorFase.placar);
      expect(_pontos(game, impostor), 150);
      for (final j in game.jogadores) {
        if (j.id != impostor) expect(_pontos(game, j.id), 100);
      }
    });

    test('empate no topo: impostor escapa e leva 200', () {
      final game = _jogo(seed: 11);
      final impostor = game.impostorIds.single;
      final outros = [
        for (final j in game.jogadores)
          if (j.id != impostor) j.id,
      ];
      _darTodasPistas(game);
      _confirmarTodos(game);
      // 2 votos no impostor, 2 em outro, impostor vota num terceiro.
      _votar(game, outros[0], impostor);
      _votar(game, outros[1], impostor);
      _votar(game, outros[2], outros[0]);
      _votar(game, outros[3], outros[0]);
      _votar(game, impostor, outros[1]);
      expect(game.fase, ImpostorFase.revelacao);
      expect(game.viewFor('p1', _inicio)['escapou'], isTrue);
      _confirmarTodos(game);
      expect(game.fase, ImpostorFase.placar); // sem chute
      expect(_pontos(game, impostor), 200);
      expect(_pontos(game, outros[0]), 100);
      expect(_pontos(game, outros[2]), 0);
    });

    test('segredo: impostor não vê a palavra, ninguém vê o impostor', () {
      final game = _jogo(seed: 3);
      final impostor = game.impostorIds.single;
      final palavra = game.palavraAtual!.palavra;
      for (final j in game.jogadores) {
        final view = game.viewFor(j.id, _inicio);
        expect(view.containsKey('impostores'), isFalse, reason: j.id);
        if (j.id == impostor) {
          expect(view['palavraSecreta'], isNull);
          expect(jsonEncode(view).contains(palavra), isFalse);
          expect(view['categoria'], isNotNull); // dica ligada
        } else {
          expect(view['palavraSecreta'], palavra);
          expect(view['souImpostor'], isFalse);
        }
      }
      // Na revelação antes do chute, o impostor ainda não vê a palavra.
      _darTodasPistas(game);
      _confirmarTodos(game);
      for (final j in game.jogadores) {
        _votar(
          game,
          j.id,
          j.id == impostor ? (impostor == 'p1' ? 'p2' : 'p1') : impostor,
        );
      }
      final viewImpostor = game.viewFor(impostor, _inicio);
      expect(viewImpostor['palavraSecreta'], isNull);
      expect(jsonEncode(viewImpostor).contains(palavra), isFalse);
    });

    test('pista inválida é recusada: duas palavras, secreta, repetida', () {
      final game = _jogo(seed: 5);
      final vez = game.vezDe!;
      final palavra = game.palavraAtual!.palavra;
      String? tentar(String texto) => game.handleAction(vez, {
        'kind': 'pista',
        'tipo': 'pista',
        'texto': texto,
      }, _inicio);
      expect(tentar('duas palavras'), isNotNull);
      expect(tentar(palavra), isNotNull);
      expect(tentar('x'), isNotNull);
      expect(tentar('validissima'), isNull);
      // Próximo da vez não pode repetir.
      final proximo = game.vezDe!;
      expect(
        game.handleAction(proximo, {
          'kind': 'pista',
          'tipo': 'pista',
          'texto': 'Validissima',
        }, _inicio),
        isNotNull,
      );
      // Fora da vez também não.
      expect(
        game.handleAction(vez, {
          'kind': 'pista',
          'tipo': 'pista',
          'texto': 'outra',
        }, _inicio),
        isNotNull,
      );
    });

    test('voto trava, não vota em si, todos votando avança', () {
      final game = _jogo(seed: 9);
      _darTodasPistas(game);
      _confirmarTodos(game);
      expect(
        game.handleAction('p1', {
          'kind': 'votar',
          'tipo': 'votar',
          'alvoId': 'p1',
        }, _inicio),
        isNotNull,
      );
      _votar(game, 'p1', 'p2');
      expect(
        game.handleAction('p1', {
          'kind': 'votar',
          'tipo': 'votar',
          'alvoId': 'p3',
        }, _inicio),
        isNotNull,
      );
      _votar(game, 'p2', 'p1');
      _votar(game, 'p3', 'p1');
      _votar(game, 'p4', 'p1');
      expect(game.fase, ImpostorFase.votacao);
      _votar(game, 'p5', 'p1');
      expect(game.fase, ImpostorFase.revelacao);
    });

    test('timeout da pista vira pista vazia e passa a vez', () {
      final game = _jogo(
        config: const ImpostorConfig(rodadas: 3, tempoPista: 30),
      );
      final primeiraVez = game.vezDe;
      final mudou = game.tick(_inicio.add(const Duration(seconds: 31)));
      expect(mudou, isTrue);
      expect(game.pistasDadas.single.texto, '—');
      expect(game.vezDe, isNot(primeiraVez));
    });

    test('desconectado não trava confirmação nem votação', () {
      final game = _jogo(seed: 13);
      _darTodasPistas(game);
      game.setConnected('p5', false, _inicio);
      for (final id in ['p1', 'p2', 'p3', 'p4']) {
        game.handleAction(id, {
          'kind': 'confirmar',
          'tipo': 'confirmar',
        }, _inicio);
      }
      expect(game.fase, ImpostorFase.votacao);
      _votar(game, 'p1', 'p2');
      _votar(game, 'p2', 'p1');
      _votar(game, 'p3', 'p1');
      _votar(game, 'p4', 'p1');
      expect(game.fase, ImpostorFase.revelacao);
    });
  });

  group('solo', () {
    void jogarPartidaSolo(ImpostorSoloSession sessao) {
      var guarda = 0;
      var dicas = 0;
      while (!sessao.isFinished && guarda++ < 3000) {
        sessao.avancarTempo(const Duration(seconds: 1));
        final view = sessao.view;
        switch (view['fase']) {
          case ImpostorFase.pistas:
            if (view['minhaVez'] == true) {
              sessao.action('pista', {'texto': 'dicasolo${dicas++}'});
            }
          case ImpostorFase.discussao:
          case ImpostorFase.revelacao:
          case ImpostorFase.placar:
            if (view['euConfirmei'] != true) sessao.action('confirmar');
          case ImpostorFase.votacao:
            if (view['jaVotei'] != true) {
              final alvo = (view['jogadores'] as List)
                  .cast<Map<String, Object?>>()
                  .firstWhere((j) => j['id'] != 'humano')['id'];
              sessao.action('votar', {'alvoId': alvo});
            }
          case ImpostorFase.chute:
            if (view['souPego'] == true && view['jaChutei'] != true) {
              sessao.action('chute', {'texto': 'chutesolo'});
            }
        }
      }
      expect(sessao.isFinished, isTrue, reason: 'partida solo travou');
      expect(sessao.view['fase'], ImpostorFase.fim);
    }

    test('bots completam a partida via avancarTempo', () {
      final sessao = ImpostorSoloSession(
        config: const ImpostorConfig(rodadas: 3, tempoPista: 30),
        quantidadeBots: 5,
        seed: 21,
      );
      jogarPartidaSolo(sessao);
      // Revanche do anfitrião (humano) reinicia.
      expect(sessao.action('revanche'), isNull);
      expect(sessao.view['rodada'], 1);
    });

    test('humano impostor forçado: não vê a palavra e joga até o fim', () {
      final sessao = ImpostorSoloSession(
        config: const ImpostorConfig(rodadas: 2, tempoPista: 30),
        quantidadeBots: 5,
        seed: 33,
        humanoSempreImpostor: true,
      );
      final view = sessao.view;
      expect(view['souImpostor'], isTrue);
      expect(view['palavraSecreta'], isNull);
      expect(view['categoria'], isNotNull);
      jogarPartidaSolo(sessao);
    });
  });

  group('adaptador', () {
    test('inicia, expõe visão e roteia ação com erro legível', () {
      final adapter = ImpostorAdapter(
        config: const ImpostorConfig(rodadas: 3),
        seed: 17,
      );
      addTearDown(adapter.dispose);
      expect(adapter.gameId, 'impostor');
      expect(adapter.minPlayers, 4);
      expect(adapter.maxPlayers, 12);
      expect(adapter.viewFor('p1')['fase'], 'aguardando');
      adapter.start([
        for (var i = 1; i <= 4; i++)
          RoomPlayer(
            id: 'p$i',
            name: 'Jogador $i',
            token: 't$i',
            isHost: i == 1,
          ),
      ]);
      final view = adapter.viewFor('p1');
      expect(view['gameId'], 'impostor');
      expect(view['fase'], ImpostorFase.pistas);
      final vez = adapter.game!.vezDe!;
      expect(
        adapter.handleAction(vez, {'kind': 'pista', 'texto': 'primeira'}),
        isNull,
      );
      final foraDaVez = vez == 'p1' ? 'p2' : 'p1';
      expect(
        adapter.handleAction(foraDaVez, {'kind': 'pista', 'texto': 'cedo'}),
        isNotNull,
      );
    });
  });

  group('tela', () {
    testWidgets('revelação deitada 844x390 com 12 jogadores sem overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = _jogo(jogadores: 12, seed: 23);
      final impostor = game.impostorIds.single;
      _darTodasPistas(game);
      _confirmarTodos(game);
      for (final j in game.jogadores) {
        _votar(
          game,
          j.id,
          j.id == impostor ? (impostor == 'p1' ? 'p2' : 'p1') : impostor,
        );
      }
      expect(game.fase, ImpostorFase.revelacao);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ImpostorView(
              view: game.viewFor('p1', _inicio),
              isHost: true,
              topInset: 8,
              onAction: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Impostor desmascarado!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
