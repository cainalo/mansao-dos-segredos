import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/quem_sou_eu_content.dart';
import 'package:mansao_dos_segredos/game/party_common.dart';
import 'package:mansao_dos_segredos/game/quem_sou_eu_engine.dart';
import 'package:mansao_dos_segredos/game/quem_sou_eu_solo.dart';
import 'package:mansao_dos_segredos/multiplayer/quem_sou_eu_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/ui/quem_sou_eu_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Quem sou eu?: conteúdo (perguntas, identidades, assinaturas),
/// motor (segredo, pergunta pronta/livre, palpite, teto, tempo,
/// desconexão, rodadas e revanche), solo com bots deduzindo,
/// adaptador da sala e revelação deitada sem corte.

final _t0 = DateTime(2026, 12, 17, 20);

List<PartyJogador> _jogadores([int quantidade = 4]) => [
  for (var i = 1; i <= quantidade; i++)
    PartyJogador(id: 'p$i', nome: 'Jogador $i', personagem: i - 1, cor: i - 1),
];

QuemSouEuGame _jogo({
  QuemSouEuConfig config = const QuemSouEuConfig(rodadas: 1, segundosVez: 0),
  int jogadores = 4,
  int seed = 42,
}) {
  final game = QuemSouEuGame(
    config: config,
    jogadores: _jogadores(jogadores),
    hostId: 'p1',
    seed: seed,
  );
  game.start(_t0);
  return game;
}

void _agir(
  QuemSouEuGame game,
  String jogador,
  String tipo, [
  Map<String, Object?> dados = const {},
  DateTime? agora,
]) {
  final erro = game.handleAction(jogador, {
    'kind': tipo,
    ...dados,
  }, agora ?? _t0);
  expect(erro, isNull, reason: '$jogador $tipo $dados');
}

Map<String, Object?> _jogadorView(Map<String, Object?> view, String id) {
  for (final jogador in view['jogadores'] as List) {
    if (jogador is Map && jogador['id'] == id) {
      return jogador.cast<String, Object?>();
    }
  }
  throw StateError('jogador $id fora da visão');
}

String _identidadeDe(QuemSouEuGame game, String id) =>
    game.identidadeSecretaDe(id)!.nome;

void main() {
  group('conteúdo', () {
    test('24 perguntas prontas e pelo menos 150 identidades', () {
      expect(quemSouEuPerguntas.length, 24);
      expect(quemSouEuIdentidades.length, greaterThanOrEqualTo(150));
      for (final categoria in quemSouEuCategorias) {
        final total = quemSouEuIdentidades
            .where((i) => i.categoria == categoria.id)
            .length;
        expect(total, greaterThanOrEqualTo(20), reason: categoria.id);
      }
    });

    test('atributos são ids de perguntas e nomes são únicos', () {
      final ids = quemSouEuPerguntas.map((p) => p.id).toSet();
      expect(ids.length, quemSouEuPerguntas.length);
      final nomes = <String>{};
      for (final identidade in quemSouEuIdentidades) {
        expect(nomes.add(identidade.nome), isTrue, reason: identidade.nome);
        for (final atributo in identidade.atributos) {
          expect(
            ids.contains(atributo),
            isTrue,
            reason: '${identidade.nome}: $atributo',
          );
        }
      }
    });

    test('assinaturas distinguíveis dentro de cada categoria', () {
      var colisoes = 0;
      for (final categoria in quemSouEuCategorias) {
        final porAssinatura = <String, List<String>>{};
        for (final identidade in quemSouEuIdentidades.where(
          (i) => i.categoria == categoria.id,
        )) {
          porAssinatura
              .putIfAbsent(identidade.assinatura, () => [])
              .add(identidade.nome);
        }
        colisoes += porAssinatura.values.where((v) => v.length > 1).length;
      }
      // Tolerando poucas colisões — hoje não há nenhuma.
      expect(colisoes, lessThanOrEqualTo(3));
    });
  });

  group('configuração', () {
    test('toJson/fromJson e saneamento', () {
      const config = QuemSouEuConfig(
        rodadas: 3,
        categorias: ['animais', 'contos', 'inventada'],
        tetoPerguntas: 20,
        segundosVez: 60,
        perguntaLivre: false,
        identidadesTurma: [
          QuemSouEuIdentidadeTurma(nome: 'Tio Zé', categoria: 'contos'),
        ],
      );
      final volta = QuemSouEuConfig.fromJson(config.toJson());
      expect(volta.rodadas, 3);
      expect(volta.categorias, ['animais', 'contos']);
      expect(volta.tetoPerguntas, 20);
      expect(volta.segundosVez, 60);
      expect(volta.perguntaLivre, isFalse);
      expect(volta.identidadesTurma.single.nome, 'Tio Zé');

      const exagerada = QuemSouEuConfig(
        rodadas: 99,
        categorias: [],
        tetoPerguntas: 999,
        segundosVez: 3,
      );
      final saneada = exagerada.sanitized();
      expect(saneada.rodadas, 3);
      expect(saneada.categorias.length, quemSouEuCategorias.length);
      expect(saneada.tetoPerguntas, 30);
      expect(saneada.segundosVez, 15);
    });
  });

  group('motor', () {
    test('segredo: ninguém vê a própria identidade, todos veem as outras', () {
      final game = _jogo();
      for (final jogador in game.jogadores) {
        final view = game.viewFor(jogador.id, _t0);
        expect(view['gameId'], 'quem-sou-eu');
        expect(view['fase'], 'vez');
        final eu = _jogadorView(view, jogador.id);
        expect(eu['identidade'], isNull);
        expect(eu['categoriaIdentidade'], isNull);
        // O nome da minha identidade não viaja na minha visão.
        expect(
          jsonEncode(view).contains(_identidadeDe(game, jogador.id)),
          isFalse,
        );
        for (final outro in game.jogadores) {
          if (outro.id == jogador.id) continue;
          expect(
            _jogadorView(view, outro.id)['identidade'],
            _identidadeDe(game, outro.id),
          );
        }
      }
    });

    test('pergunta pronta responde pelos atributos e passa a vez', () {
      final game = _jogo();
      expect(game.vezDe, 'p1');
      final atributos = game.identidadeSecretaDe('p1')!.atributos!;
      _agir(game, 'p1', 'pergunta_pronta', {'perguntaId': 'animal'});
      expect(game.vezDe, 'p2');
      final historico =
          _jogadorView(game.viewFor('p2', _t0), 'p1')['historico'] as List;
      final entrada = (historico.single as Map).cast<String, Object?>();
      expect(entrada['tipo'], 'pronta');
      expect(entrada['resposta'], atributos.contains('animal') ? 'sim' : 'nao');

      // Fora da vez e pergunta repetida são recusadas.
      expect(
        game.handleAction('p1', {
          'kind': 'pergunta_pronta',
          'perguntaId': 'voo',
        }, _t0),
        isNotNull,
      );
      _agir(game, 'p2', 'passar');
      _agir(game, 'p3', 'passar');
      _agir(game, 'p4', 'passar');
      expect(game.vezDe, 'p1');
      expect(
        game.handleAction('p1', {
          'kind': 'pergunta_pronta',
          'perguntaId': 'animal',
        }, _t0),
        contains('já fez'),
      );
    });

    test('pergunta livre: maioria decide, voto trava, empate é não sei', () {
      final game = _jogo();
      _agir(game, 'p1', 'pergunta_livre', {'texto': 'Eu uso chapéu'});
      expect(game.fase, QuemSouEuFase.resposta);
      // Quem perguntou não vota; voto repetido não vale.
      expect(
        game.handleAction('p1', {'kind': 'votar_resposta', 'voto': 'sim'}, _t0),
        isNotNull,
      );
      _agir(game, 'p2', 'votar_resposta', {'voto': 'sim'});
      expect(
        game.handleAction('p2', {'kind': 'votar_resposta', 'voto': 'nao'}, _t0),
        contains('já foi registrado'),
      );
      _agir(game, 'p3', 'votar_resposta', {'voto': 'sim'});
      expect(game.fase, QuemSouEuFase.resposta);
      _agir(game, 'p4', 'votar_resposta', {'voto': 'nao'});
      expect(game.fase, QuemSouEuFase.vez);
      expect(game.vezDe, 'p2');
      final historico =
          _jogadorView(game.viewFor('p1', _t0), 'p1')['historico'] as List;
      final entrada = (historico.single as Map).cast<String, Object?>();
      expect(entrada['resposta'], 'sim');
      expect(entrada['votosSim'], 2);
      expect(entrada['votosNao'], 1);

      // Empate sim/não vira "não sei".
      _agir(game, 'p2', 'pergunta_livre', {'texto': 'Sou famoso?'});
      _agir(game, 'p1', 'votar_resposta', {'voto': 'sim'});
      _agir(game, 'p3', 'votar_resposta', {'voto': 'nao'});
      _agir(game, 'p4', 'votar_resposta', {'voto': 'nao_sei'});
      final historicoP2 =
          _jogadorView(game.viewFor('p2', _t0), 'p2')['historico'] as List;
      expect((historicoP2.single as Map)['resposta'], 'nao_sei');
    });

    test('palpite certo pontua com bônus do primeiro; errado passa a vez', () {
      final game = _jogo();
      // p1 erra: histórico guarda e a vez passa, sem pontos.
      _agir(game, 'p1', 'palpite', {'texto': 'Coisa nenhuma'});
      expect(game.vezDe, 'p2');
      expect(game.jogadores.first.pontos, 0);

      // p2 acerta de primeira (0 perguntas): 200 + 50 de bônus.
      _agir(game, 'p2', 'palpite', {'texto': _identidadeDe(game, 'p2')});
      expect(game.jogadores[1].pontos, 250);
      // Quem acertou vê a própria identidade e sai da rotação.
      final viewP2 = game.viewFor('p2', _t0);
      expect(
        _jogadorView(viewP2, 'p2')['identidade'],
        _identidadeDe(game, 'p2'),
      );
      expect(game.vezDe, 'p3');

      // p3 faz 2 perguntas (p4 e p1 passam entre elas; p2 fora da
      // rotação) e acerta: 200 - 20, sem bônus.
      _agir(game, 'p3', 'pergunta_pronta', {'perguntaId': 'vivo'});
      _agir(game, 'p4', 'passar');
      _agir(game, 'p1', 'passar');
      expect(game.vezDe, 'p3');
      _agir(game, 'p3', 'pergunta_pronta', {'perguntaId': 'humano'});
      _agir(game, 'p4', 'passar');
      _agir(game, 'p1', 'passar');
      _agir(game, 'p3', 'palpite', {'texto': _identidadeDe(game, 'p3')});
      expect(game.jogadores[2].pontos, 180);
    });

    test('pontos do acerto têm mínimo de 50', () {
      final game = _jogo(
        config: const QuemSouEuConfig(
          rodadas: 1,
          segundosVez: 0,
          tetoPerguntas: 20,
        ),
        jogadores: 3,
      );
      // p2 acerta primeiro (leva o bônus) para p1 ficar sem bônus.
      _agir(game, 'p1', 'pergunta_pronta', {'perguntaId': 'vivo'});
      _agir(game, 'p2', 'palpite', {'texto': _identidadeDe(game, 'p2')});
      var feitas = 1;
      while (feitas < 16) {
        if (game.vezDe == 'p1') {
          final pergunta = quemSouEuPerguntas[feitas].id;
          _agir(game, 'p1', 'pergunta_pronta', {'perguntaId': pergunta});
          feitas++;
        } else {
          _agir(game, game.vezDe!, 'passar');
        }
      }
      while (game.vezDe != 'p1') {
        _agir(game, game.vezDe!, 'passar');
      }
      _agir(game, 'p1', 'palpite', {'texto': _identidadeDe(game, 'p1')});
      expect(game.jogadores.first.pontos, 50);
    });

    test('teto de perguntas: chance final só para palpitar ou passar', () {
      final game = _jogo(
        config: const QuemSouEuConfig(
          rodadas: 1,
          segundosVez: 0,
          tetoPerguntas: 5,
        ),
        jogadores: 3,
      );
      var feitas = 0;
      while (feitas < 5) {
        if (game.vezDe == 'p1') {
          _agir(game, 'p1', 'pergunta_pronta', {
            'perguntaId': quemSouEuPerguntas[feitas].id,
          });
          feitas++;
        } else {
          _agir(game, game.vezDe!, 'passar');
        }
      }
      while (game.vezDe != 'p1') {
        _agir(game, game.vezDe!, 'passar');
      }
      final view = game.viewFor('p1', _t0);
      expect(view['podePerguntar'], isFalse);
      expect(view['chanceFinal'], isTrue);
      expect(
        game.handleAction('p1', {
          'kind': 'pergunta_pronta',
          'perguntaId': 'asas',
        }, _t0),
        contains('todas as perguntas'),
      );
      // Errou na chance final: encerra e sai da rotação.
      _agir(game, 'p1', 'palpite', {'texto': 'Coisa nenhuma'});
      expect(_jogadorView(game.viewFor('p1', _t0), 'p1')['encerrado'], isTrue);
      // Os outros acertam e a rodada fecha na revelação.
      _agir(game, 'p2', 'palpite', {'texto': _identidadeDe(game, 'p2')});
      _agir(game, 'p3', 'palpite', {'texto': _identidadeDe(game, 'p3')});
      expect(game.fase, QuemSouEuFase.revelacao);
      final revelacao = game.viewFor('p1', _t0)['revelacao'] as List;
      expect(revelacao.length, 3);
      expect((revelacao.first as Map)['identidade'], _identidadeDe(game, 'p1'));
    });

    test('tempo só na vez: estourou, passa; explicação pausa o relógio', () {
      final game = _jogo(
        config: const QuemSouEuConfig(rodadas: 1, segundosVez: 60),
        jogadores: 3,
      );
      expect(game.secondsLeft(_t0), 60);
      expect(game.tick(_t0.add(const Duration(seconds: 59))), isFalse);
      expect(game.vezDe, 'p1');

      // Explicação aberta congela o relógio.
      _agir(game, 'p2', 'cena_aberta');
      expect(game.tick(_t0.add(const Duration(minutes: 5))), isFalse);
      expect(game.vezDe, 'p1');
      _agir(
        game,
        'p2',
        'cena_fechada',
        const {},
        _t0.add(const Duration(minutes: 5)),
      );
      expect(
        game.tick(_t0.add(const Duration(minutes: 5, seconds: 59))),
        isFalse,
      );
      expect(
        game.tick(_t0.add(const Duration(minutes: 6, seconds: 1))),
        isTrue,
      );
      expect(game.vezDe, 'p2');
    });

    test('desconectado não trava voto nem vez', () {
      final game = _jogo(jogadores: 3);
      _agir(game, 'p1', 'pergunta_livre', {'texto': 'Eu voo?'});
      _agir(game, 'p2', 'votar_resposta', {'voto': 'sim'});
      // p3 cai: a votação fecha com quem ficou.
      expect(game.setConnected('p3', false, _t0), isTrue);
      expect(game.fase, QuemSouEuFase.vez);
      expect(game.vezDe, 'p2');
      // p2 passa; a vez pula o desconectado e volta para p1.
      _agir(game, 'p2', 'passar');
      expect(game.vezDe, 'p1');
      // Quem está na vez cai: a vez passa sozinha.
      expect(game.setConnected('p1', false, _t0), isTrue);
      expect(game.vezDe, 'p2');
    });

    test('identidades da turma: pergunta pronta responde não sei', () {
      final game = _jogo(
        config: const QuemSouEuConfig(
          rodadas: 1,
          segundosVez: 0,
          categorias: [],
          identidadesTurma: [
            QuemSouEuIdentidadeTurma(nome: 'Tio Zé'),
            QuemSouEuIdentidadeTurma(nome: 'Rex, o cachorro'),
            QuemSouEuIdentidadeTurma(nome: 'Vó Cida'),
          ],
        ),
        jogadores: 3,
      );
      _agir(game, 'p1', 'pergunta_pronta', {'perguntaId': 'humano'});
      final historico =
          _jogadorView(game.viewFor('p1', _t0), 'p1')['historico'] as List;
      expect((historico.single as Map)['resposta'], 'nao_sei');
    });

    test('rodada completa, próxima rodada e revanche do anfitrião', () {
      final game = _jogo(
        config: const QuemSouEuConfig(rodadas: 2, segundosVez: 0),
        jogadores: 3,
      );
      final identidadesRodada1 = {
        for (final j in game.jogadores) _identidadeDe(game, j.id),
      };
      for (var rodada = 1; rodada <= 2; rodada++) {
        expect(game.rodada, rodada);
        while (game.fase == QuemSouEuFase.vez) {
          final vez = game.vezDe!;
          _agir(game, vez, 'palpite', {'texto': _identidadeDe(game, vez)});
        }
        expect(game.fase, QuemSouEuFase.revelacao);
        _agir(game, 'p1', 'confirmar');
        _agir(game, 'p2', 'confirmar');
        expect(game.fase, QuemSouEuFase.revelacao);
        _agir(game, 'p3', 'confirmar');
        if (rodada == 1) {
          // Identidades novas, sem repetir as da rodada anterior.
          final novas = {
            for (final j in game.jogadores) _identidadeDe(game, j.id),
          };
          expect(novas.intersection(identidadesRodada1), isEmpty);
        }
      }
      expect(game.fase, QuemSouEuFase.fim);
      expect(game.isFinished, isTrue);
      expect(
        game.handleAction('p2', {'kind': 'revanche'}, _t0),
        contains('anfitrião'),
      );
      _agir(game, 'p1', 'revanche');
      expect(game.rodada, 1);
      expect(game.fase, QuemSouEuFase.vez);
      expect(game.jogadores.every((j) => j.pontos == 0), isTrue);
    });
  });

  group('solo', () {
    test('partida completa: humano pergunta e palpita, bots deduzem', () {
      final session = QuemSouEuSoloSession(
        config: const QuemSouEuConfig(rodadas: 1, segundosVez: 0),
        nomeHumano: 'Cainã',
        quantidadeBots: 3,
        seed: 7,
      );
      var perguntasDoHumano = 0;
      var iteracoes = 0;
      while (!session.isFinished && iteracoes < 300) {
        iteracoes++;
        session.avancarTempo(const Duration(seconds: 5));
        final view = session.view;
        switch (view['fase']) {
          case 'vez':
            if (view['minhaVez'] == true) {
              if (perguntasDoHumano < 2) {
                final pergunta = (view['perguntasProntas'] as List)
                    .cast<Map>()
                    .firstWhere((p) => p['jaPerguntei'] != true);
                expect(
                  session.action('pergunta_pronta', {
                    'perguntaId': pergunta['id'],
                  }),
                  isNull,
                );
                perguntasDoHumano++;
              } else {
                // No teste, o humano "deduz" certo na terceira vez.
                expect(
                  session.action('palpite', {
                    'texto': session.game
                        .identidadeSecretaDe(QuemSouEuSoloSession.humanId)!
                        .nome,
                  }),
                  isNull,
                );
              }
            }
          case 'resposta':
            session.action('votar_resposta', {'voto': 'sim'});
          case 'revelacao':
            session.action('confirmar');
        }
      }
      expect(session.isFinished, isTrue);
      final placar = session.view['placar'] as List;
      expect(placar.length, 4);
      final humano = _jogadorView(session.view, QuemSouEuSoloSession.humanId);
      expect(humano['pontos'], greaterThan(0));
      // Bots perguntaram de verdade (histórico público deles).
      final historicosBots = [
        for (final jogador in session.view['jogadores'] as List)
          if ((jogador as Map)['id'] != QuemSouEuSoloSession.humanId)
            (jogador['historico'] as List).length,
      ];
      expect(historicosBots.any((n) => n > 0), isTrue);
    });

    test('bots votam pela verdade na pergunta livre do humano', () {
      final session = QuemSouEuSoloSession(
        config: const QuemSouEuConfig(rodadas: 1, segundosVez: 0),
        quantidadeBots: 3,
        seed: 11,
      );
      // Espera a vez do humano (bots jogam antes, se for o caso).
      var iteracoes = 0;
      while (session.view['minhaVez'] != true && iteracoes < 100) {
        iteracoes++;
        session.avancarTempo(const Duration(seconds: 5));
        if (session.view['fase'] == 'revelacao') {
          session.action('confirmar');
        }
      }
      expect(session.view['minhaVez'], isTrue);
      final atributos = session.game
          .identidadeSecretaDe(QuemSouEuSoloSession.humanId)!
          .atributos!;
      expect(session.action('pergunta_livre', {'texto': 'Eu voo?'}), isNull);
      session.avancarTempo(const Duration(seconds: 30));
      final historico =
          _jogadorView(session.view, QuemSouEuSoloSession.humanId)['historico']
              as List;
      final entrada = (historico.last as Map).cast<String, Object?>();
      expect(entrada['tipo'], 'livre');
      expect(entrada['resposta'], atributos.contains('voo') ? 'sim' : 'nao');
    });
  });

  group('adaptador', () {
    test('sala: começa, roteia ação e preserva o segredo', () {
      final adapter = QuemSouEuAdapter(
        config: const QuemSouEuConfig(rodadas: 1, segundosVez: 0),
        seed: 3,
        clock: () => _t0,
      );
      expect(adapter.gameId, 'quem-sou-eu');
      expect(adapter.title, 'Quem sou eu?');
      expect(adapter.minPlayers, 3);
      expect(adapter.maxPlayers, 12);
      expect(adapter.viewFor('p1')['fase'], 'aguardando');

      adapter.start([
        RoomPlayer(id: 'p1', name: 'Ana', token: 't1', isHost: true),
        RoomPlayer(id: 'p2', name: 'Beto', token: 't2'),
        RoomPlayer(id: 'p3', name: 'Cida', token: 't3'),
      ]);
      final view = adapter.viewFor('p1');
      expect(view['fase'], 'vez');
      expect(view['minhaVez'], isTrue);
      expect(_jogadorView(view, 'p1')['identidade'], isNull);
      expect(_jogadorView(view, 'p2')['identidade'], isNotNull);

      expect(
        adapter.handleAction('p1', {
          'kind': 'pergunta_pronta',
          'perguntaId': 'vivo',
        }),
        isNull,
      );
      expect(adapter.viewFor('p2')['minhaVez'], isTrue);
      expect(adapter.handleAction('p1', {'kind': 'passar'}), isNotNull);
      adapter.setConnected('p2', false);
      expect(adapter.viewFor('p3')['minhaVez'], isTrue);
      expect(adapter.isFinished, isFalse);
      adapter.dispose();
    });
  });

  group('tela', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
    });

    testWidgets('vez em pé: explicação no toque e pergunta pronta', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(480, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = _jogo(jogadores: 3);
      final acoes = <Map<String, Object?>>[];
      await tester.pumpWidget(
        MaterialApp(
          home: QuemSouEuView(
            view: game.viewFor('p1', _t0),
            isHost: true,
            onAction: acoes.add,
          ),
        ),
      );
      await tester.pump();
      // Explicação em tela inteira, avançando só no toque.
      expect(find.text('Uma identidade na sua testa'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pump();
      await tester.tap(find.text('Continuar'));
      await tester.pump();
      await tester.tap(find.text('Entendi, vamos jogar!'));
      await tester.pump();
      expect(find.text('Sua vez! Quem é você?'), findsOneWidget);
      expect(find.text('???'), findsOneWidget);

      await tester.tap(find.text('Sou um ser vivo?'));
      await tester.pump();
      expect(
        acoes.any(
          (a) => a['kind'] == 'pergunta_pronta' && a['perguntaId'] == 'vivo',
        ),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('revelação deitada 844x390 cabe sem overflow', (tester) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Map<String, Object?> jogador(int i) => {
        'id': 'p$i',
        'nome': 'Jogador $i',
        'personagem': i - 1,
        'cor': i - 1,
        'pontos': 100 * i,
        'pontosRodada': i.isEven ? 180 : 0,
        'conectado': true,
        'ehBot': false,
        'acertou': i.isEven,
        'encerrado': i.isOdd,
        'perguntasFeitas': 7,
        'perguntasRestantes': 8,
        'identidade': 'Identidade $i',
        'categoriaIdentidade': 'animais',
        'categoriaNome': 'Animais',
        'historico': const [],
      };
      final view = <String, Object?>{
        'gameId': 'quem-sou-eu',
        'fase': 'revelacao',
        'rodada': 1,
        'totalRodadas': 2,
        'meuId': 'p1',
        'isHost': true,
        'jogadores': [for (var i = 1; i <= 6; i++) jogador(i)],
        'placar': const [],
        'confirmados': const <String>[],
        'euConfirmei': false,
        'todosConfirmaram': false,
        'segundosRestantes': 0,
        'tempoDaFase': 0,
        'vezDe': null,
        'minhaVez': false,
        'perguntaAtual': null,
        'revelacao': [
          for (var i = 1; i <= 6; i++)
            {
              'jogadorId': 'p$i',
              'nome': 'Jogador $i',
              'identidade': 'Identidade bem comprida $i',
              'categoria': 'animais',
              'categoriaNome': 'Animais',
              'perguntasFeitas': 7,
              'acertou': i.isEven,
              'pontosRodada': i.isEven ? 180 : 0,
            },
        ],
      };
      final acoes = <Map<String, Object?>>[];
      await tester.pumpWidget(
        MaterialApp(
          home: QuemSouEuView(view: view, isHost: true, onAction: acoes.add),
        ),
      );
      await tester.pump();
      expect(find.textContaining('REVELAÇÃO'), findsOneWidget);
      expect(find.text('Próxima rodada'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Próxima rodada'));
      await tester.pump();
      expect(acoes.any((a) => a['kind'] == 'confirmar'), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('revelação deitada com 12 jogadores cabe sem overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final view = <String, Object?>{
        'gameId': 'quem-sou-eu',
        'fase': 'revelacao',
        'rodada': 2,
        'totalRodadas': 2,
        'meuId': 'p1',
        'isHost': true,
        'jogadores': [
          for (var i = 1; i <= 12; i++)
            {
              'id': 'p$i',
              'nome': 'Jogador $i',
              'personagem': (i - 1) % 12,
              'cor': (i - 1) % 9,
              'pontos': 100,
              'pontosRodada': 0,
              'conectado': true,
              'ehBot': false,
              'acertou': i.isEven,
              'encerrado': i.isOdd,
              'perguntasFeitas': 9,
              'perguntasRestantes': 6,
              'identidade': 'Identidade $i',
              'categoriaIdentidade': 'contos',
              'categoriaNome': 'Contos e folclore',
              'historico': const [],
            },
        ],
        'placar': const [],
        'confirmados': const <String>[],
        'euConfirmei': false,
        'todosConfirmaram': false,
        'segundosRestantes': 0,
        'tempoDaFase': 0,
        'vezDe': null,
        'minhaVez': false,
        'perguntaAtual': null,
        'revelacao': [
          for (var i = 1; i <= 12; i++)
            {
              'jogadorId': 'p$i',
              'nome': 'Jogador $i',
              'identidade': 'Monstro de Frankenstein $i',
              'categoria': 'contos',
              'categoriaNome': 'Contos e folclore',
              'perguntasFeitas': 9,
              'acertou': i.isEven,
              'pontosRodada': i.isEven ? 160 : 0,
            },
        ],
      };
      await tester.pumpWidget(
        MaterialApp(
          home: QuemSouEuView(view: view, isHost: true, onAction: (_) {}),
        ),
      );
      await tester.pump();
      expect(find.text('Ver o pódio'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
