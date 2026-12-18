import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/complete_frase_phrases.dart';
import 'package:mansao_dos_segredos/data/frases_criadas.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';
import 'package:mansao_dos_segredos/game/solo_bots.dart';
import 'package:mansao_dos_segredos/game/solo_session.dart';
import 'package:mansao_dos_segredos/multiplayer/complete_frase_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _t0 = DateTime(2026, 12, 17, 12);

CompleteFraseGame _game({
  int players = 4,
  int rounds = 1,
  int seed = 7,
  bool criacao = true,
  List<FrasePrompt> guardadas = const [],
}) {
  final game = CompleteFraseGame(
    players: [
      for (var i = 0; i < players; i++) (id: 'p$i', name: 'Jogador $i'),
    ],
    hostId: 'p0',
    config: FraseConfig(
      rounds: rounds,
      writeSeconds: 600,
      voteSeconds: 600,
      resultsSeconds: 600,
      criacaoFrases: criacao,
    ),
    random: Random(seed),
    frasesGuardadas: guardadas,
  );
  game.start(_t0);
  return game;
}

/// Desafios da rodada atual com os autores de cada um, juntando a
/// visão secreta de todos os jogadores.
Map<String, ({Map desafio, Set<String> autores})> _desafiosDaRodada(
  CompleteFraseGame game,
) {
  final mapa = <String, ({Map desafio, Set<String> autores})>{};
  for (final player in game.players) {
    final view = game.viewFor(player.id, _t0);
    for (final desafio in (view['meusDesafios'] as List).cast<Map>()) {
      final entry = mapa.putIfAbsent(
        desafio['id'] as String,
        () => (desafio: desafio, autores: <String>{}),
      );
      entry.autores.add(player.id);
    }
  }
  return mapa;
}

void _responderTodos(CompleteFraseGame game, {Set<String> pular = const {}}) {
  for (final player in game.players) {
    final view = game.viewFor(player.id, _t0);
    for (final desafio in (view['meusDesafios'] as List).cast<Map>()) {
      if (desafio['respondido'] == true) continue;
      if (pular.contains('${player.id}:${desafio['id']}')) continue;
      final itens = desafio['itens'] as int? ?? 1;
      final texto = itens > 1
          ? 'um de ${player.id}\ndois de ${player.id}\ntrês de ${player.id}'
          : desafio['umaPalavra'] == true
          ? 'bagunça'
          : 'resposta de ${player.id} em ${desafio['id']}';
      expect(
        game.submitAnswer(player.id, desafio['id'] as String, texto, _t0),
        isNull,
      );
    }
  }
}

/// Joga a partida inteira (responde tudo e o anfitrião avança as
/// cenas), devolvendo os confrontos revelados de cada rodada.
List<List<Map>> _jogarPartida(CompleteFraseGame game) {
  final rodadas = <List<Map>>[];
  var guard = 0;
  while (!game.isFinished && guard++ < 2000) {
    switch (game.phase) {
      case FrasePhase.criacao:
        for (final player in game.players) {
          if (game.phase != FrasePhase.criacao) break;
          game.skipCreation(player.id, _t0);
        }
      case FrasePhase.escrita:
        _responderTodos(game);
        if (game.phase == FrasePhase.escrita) {
          game.forceAdvance(game.hostId, _t0);
        }
      case FrasePhase.votacao:
        game.forceAdvance(game.hostId, _t0);
      case FrasePhase.resultados:
        rodadas.add(
          (game.viewFor(game.hostId, _t0)['confrontos'] as List).cast<Map>(),
        );
        game.forceAdvance(game.hostId, _t0);
      case FrasePhase.fim:
        break;
    }
  }
  expect(game.isFinished, isTrue);
  return rodadas;
}

void main() {
  group('configuração da criação', () {
    test('padrão desligada no motor, serializa e copia', () {
      const config = FraseConfig();
      expect(config.criacaoFrases, isFalse);
      expect(config.criacaoFrasesInformada, isFalse);
      expect(config.creationSeconds, 90);

      final ligada = config.copyWith(criacaoFrases: true);
      expect(ligada.criacaoFrases, isTrue);
      expect(ligada.criacaoFrasesInformada, isTrue);
      expect(FraseConfig.fromJson(ligada.toJson()), ligada);
      expect(
        FraseConfig.fromJson(const {'rounds': 3}).criacaoFrasesInformada,
        isFalse,
        reason: 'JSON antigo não informa a criação',
      );
      expect(ligada.comModo('maratona').criacaoFrases, isTrue);
    });
  });

  group('fase de criação no motor', () {
    test('visão da criação e pular todo mundo começa a rodada 1', () {
      final game = _game(rounds: 5);
      expect(game.phase, FrasePhase.criacao);
      final view = game.viewFor('p0', _t0);
      expect(view['fase'], 'criacao');
      expect(view['tempoDaFase'], 90);
      expect(view['segundosRestantes'], 90);
      final criacao = view['criacao'] as Map;
      final quadros = (criacao['quadros'] as List).cast<Map>();
      expect(quadros.first['id'], 'completar');
      expect(quadros.map((q) => q['id']).toSet(), hasLength(quadros.length));
      expect(
        quadros.every((q) => q['nome'] != null && q['regra'] != null),
        isTrue,
      );
      expect(criacao['jaDecidi'], isFalse);
      expect(criacao['minhaFrase'], isNull);
      expect(criacao['prontos'], 0);
      expect(criacao['total'], 4);

      for (final player in game.players) {
        expect(game.skipCreation(player.id, _t0), isNull);
      }
      expect(game.phase, FrasePhase.escrita);
      expect(game.round, 1);
      expect(game.viewFor('p0', _t0)['criacao'], isNull);
      expect(_desafiosDaRodada(game), hasLength(4));
    });

    test('sem criação na config, começa direto na escrita', () {
      final game = _game(criacao: false);
      expect(game.phase, FrasePhase.escrita);
    });

    test('validação: vazia, longa, quadro fora da partida e palavra '
        'pesada; brincadeira leve passa', () {
      final game = _game(rounds: 1);
      expect(
        game.submitCreatedPrompt('p0', '   ', 'completar', _t0),
        isNotNull,
      );
      expect(
        game.submitCreatedPrompt('p0', 'a' * 141, 'completar', _t0),
        contains('140'),
      );
      expect(
        game.submitCreatedPrompt('p0', 'frase boa...', 'tripla', _t0),
        contains('quadros desta partida'),
        reason: 'partida de 1 rodada só tem o completar',
      );
      expect(
        game.submitCreatedPrompt(
          'p0',
          'isso aqui é uma puta bagunça...',
          'completar',
          _t0,
        ),
        contains('pesada demais'),
      );
      expect(game.viewFor('p0', _t0)['criacao'], isA<Map>());
      expect(
        (game.viewFor('p0', _t0)['criacao'] as Map)['jaDecidi'],
        isFalse,
        reason: 'frase recusada não conta como decisão',
      );
      expect(
        game.submitCreatedPrompt(
          'p0',
          'que merda de segunda-feira, o despertador...',
          'completar',
          _t0,
        ),
        isNull,
        reason: 'brincadeira leve não é censurada',
      );
    });

    test('reenviar substitui, pular retira e criar depois de pular vale', () {
      final game = _game();
      expect(
        game.submitCreatedPrompt('p0', 'primeira versão...', 'completar', _t0),
        isNull,
      );
      expect(
        game.submitCreatedPrompt('p0', 'versão final...', 'completar', _t0),
        isNull,
      );
      var criacao = game.viewFor('p0', _t0)['criacao'] as Map;
      expect((criacao['minhaFrase'] as Map)['texto'], 'versão final...');
      expect(criacao['prontos'], 1);

      expect(game.skipCreation('p0', _t0), isNull);
      criacao = game.viewFor('p0', _t0)['criacao'] as Map;
      expect(criacao['jaDecidi'], isTrue);
      expect(criacao['minhaFrase'], isNull);
      expect(game.frasesCriadas, isEmpty);

      expect(
        game.submitCreatedPrompt('p0', 'voltei atrás...', 'completar', _t0),
        isNull,
      );
      expect(game.frasesCriadas.single.texto, 'voltei atrás...');
    });

    test('tempo acaba começa a rodada; desconectado não trava; cena '
        'pausa o relógio', () {
      final game = _game(players: 3);
      game.setConnected('p2', false, _t0);
      expect(
        game.submitCreatedPrompt('p0', 'frase do p0...', 'completar', _t0),
        isNull,
      );
      expect(game.phase, FrasePhase.criacao);
      expect(game.skipCreation('p1', _t0), isNull);
      expect(
        game.phase,
        FrasePhase.escrita,
        reason: 'conectados decidiram, desconectado não trava',
      );

      final game2 = _game(players: 3);
      game2.submitCreatedPrompt('p0', 'frase do p0...', 'completar', _t0);
      game2.setSceneOpen('p1', true, _t0);
      game2.tick(_t0.add(const Duration(minutes: 10)));
      expect(
        game2.phase,
        FrasePhase.criacao,
        reason: 'lendo a cena, o relógio não corre',
      );
      expect(game2.secondsLeft(_t0.add(const Duration(minutes: 10))), 90);
      game2.setSceneOpen('p1', false, _t0.add(const Duration(minutes: 10)));
      game2.tick(_t0.add(const Duration(minutes: 10, seconds: 91)));
      expect(game2.phase, FrasePhase.escrita);
      final frases = _desafiosDaRodada(game2).values
          .map((e) => e.desafio['frase'])
          .toList();
      expect(frases, contains('frase do p0...'));
    });
  });

  group('frase criada na partida', () {
    test('entra na rodada do quadro, autor não responde, pronta '
        'indisponível e robô responde', () {
      final game = _game();
      expect(
        game.submitCreatedPrompt(
          'p0',
          'O segredo mais bem guardado da turma é...',
          'completar',
          _t0,
        ),
        isNull,
      );
      for (final id in ['p1', 'p2', 'p3']) {
        game.skipCreation(id, _t0);
      }
      expect(game.phase, FrasePhase.escrita);
      final desafios = _desafiosDaRodada(game);
      expect(desafios, hasLength(4));
      final criada = desafios.values.singleWhere(
        (e) =>
            e.desafio['frase'] == 'O segredo mais bem guardado da turma é...',
      );
      expect(criada.desafio['categoria'], 'Criada pela turma');
      expect(criada.desafio['daTurma'], isTrue);
      expect(criada.desafio['prontaDisponivel'], isFalse);
      expect(criada.autores, hasLength(2));
      expect(criada.autores, isNot(contains('p0')));
      for (final entry in desafios.values) {
        expect(entry.autores, hasLength(2));
        if (entry.desafio['id'] != criada.desafio['id']) {
          expect(
            entry.desafio['prontaDisponivel'],
            isTrue,
            reason: 'frase do banco oficial tem pronta',
          );
        }
      }
      for (final player in game.players) {
        final meus = (game.viewFor(player.id, _t0)['meusDesafios'] as List);
        expect(meus, hasLength(2), reason: '${player.id} responde 2');
      }
      // Resposta pronta recusada na frase criada.
      final autor = criada.autores.first;
      expect(
        game.useReadyAnswer(autor, criada.desafio['id'] as String, _t0),
        contains('não tem resposta pronta'),
      );
      // Um autor da frase criada some: o Robô cobre o slot dele.
      _responderTodos(game, pular: {'$autor:${criada.desafio['id']}'});
      game.forceAdvance(game.hostId, _t0);
      final rodadas = _jogarPartida(game);
      final confronto = rodadas.single.singleWhere(
        (c) => c['frase'] == 'O segredo mais bem guardado da turma é...',
      );
      expect(confronto['daTurma'], isTrue);
      expect(confronto['criadaPor'], 'Jogador 0');
      final respostas = (confronto['respostas'] as List).cast<Map>();
      expect(respostas, hasLength(2));
      expect(respostas.any((r) => r['robo'] == true), isTrue);
      expect(respostas.every((r) => (r['texto'] as String).isNotEmpty), isTrue);
    });

    for (final total in [3, 12]) {
      test('todo mundo criando para o mesmo quadro com $total jogadores', () {
        final game = _game(players: total, seed: 11);
        for (var i = 0; i < total; i++) {
          expect(
            game.submitCreatedPrompt(
              'p$i',
              'frase criada número $i da turma...',
              'completar',
              _t0,
            ),
            isNull,
          );
        }
        expect(game.phase, FrasePhase.escrita);
        final desafios = _desafiosDaRodada(game);
        expect(desafios, hasLength(total));
        final porJogador = <String, int>{};
        for (final entry in desafios.values) {
          expect(entry.desafio['daTurma'], isTrue);
          expect(entry.autores, hasLength(2));
          final texto = entry.desafio['frase'] as String;
          final autor = 'p${texto.split(' ')[3]}';
          expect(
            entry.autores,
            isNot(contains(autor)),
            reason: 'autor fora dos autores de "$texto"',
          );
          for (final id in entry.autores) {
            porJogador[id] = (porJogador[id] ?? 0) + 1;
          }
        }
        for (var i = 0; i < total; i++) {
          expect(porJogador['p$i'], 2, reason: 'p$i responde exatamente 2');
        }
      });
    }

    test('quadros variados: cada criada entra uma vez, na rodada do '
        'quadro escolhido', () {
      final game = _game(players: 6, rounds: 5, seed: 3);
      final quadros = game.quadrosPlanejados.map((q) => q.id).toList();
      expect(quadros, contains('tripla'));
      final escolhas = <String, String>{};
      for (var i = 0; i < 6; i++) {
        final quadro = quadros[i % quadros.length];
        escolhas['frase da turma $i para $quadro'] = quadro;
        expect(
          game.submitCreatedPrompt(
            'p$i',
            'frase da turma $i para $quadro',
            quadro,
            _t0,
          ),
          isNull,
        );
      }
      final rodadas = _jogarPartida(game);
      final vistas = <String, int>{};
      for (final confrontos in rodadas) {
        for (final confronto in confrontos) {
          final frase = confronto['frase'] as String;
          if (escolhas.containsKey(frase)) {
            vistas[frase] = (vistas[frase] ?? 0) + 1;
            expect(
              confronto['formato'],
              escolhas[frase],
              reason: '"$frase" na rodada do quadro escolhido',
            );
          }
        }
      }
      expect(
        vistas.keys.toSet(),
        escolhas.keys.toSet(),
        reason: 'todas as criadas foram usadas',
      );
      expect(
        vistas.values.every((v) => v == 1),
        isTrue,
        reason: 'nenhuma criada se repete na partida',
      );
    });

    test('robô responde frase criada da tripla com 3 itens', () {
      final game = _game(rounds: 2, seed: 5);
      game.submitCreatedPrompt(
        'p0',
        'Três coisas que somem na casa da turma:',
        'tripla',
        _t0,
      );
      for (final id in ['p1', 'p2', 'p3']) {
        game.skipCreation(id, _t0);
      }
      // Rodada 1 normal; na 2, um autor da criada não responde.
      _responderTodos(game);
      var guard = 0;
      while (game.round < 2 && guard++ < 100) {
        game.forceAdvance(game.hostId, _t0);
      }
      expect(game.phase, FrasePhase.escrita);
      final criada = _desafiosDaRodada(game).values.singleWhere(
        (e) => e.desafio['frase'] == 'Três coisas que somem na casa da turma:',
      );
      _responderTodos(
        game,
        pular: {'${criada.autores.first}:${criada.desafio['id']}'},
      );
      game.forceAdvance(game.hostId, _t0);
      final rodadas = _jogarPartida(game);
      final confronto = rodadas.last.singleWhere(
        (c) => c['frase'] == 'Três coisas que somem na casa da turma:',
      );
      final robo = (confronto['respostas'] as List).cast<Map>().singleWhere(
        (r) => r['robo'] == true,
      );
      expect((robo['texto'] as String).split('\n'), hasLength(3));
    });

    test('jogar de novo passa pela criação de novo', () {
      final game = _game();
      _jogarPartida(game);
      game.restart(_t0);
      expect(game.phase, FrasePhase.criacao);
      expect(game.matchNumber, 2);
      expect(game.frasesCriadas, isEmpty);
    });
  });

  group('frases guardadas no sorteio', () {
    test('guardada entra em partidas futuras, sem pronta e sem repetir', () {
      const guardada = FrasePrompt(
        'A frase guardada da turma passada é...',
        'Criada pela turma',
        formato: 'completar',
      );
      var apareceu = 0;
      for (var seed = 0; seed < 40; seed++) {
        final game = _game(criacao: false, seed: seed, guardadas: [guardada]);
        final desafios = _desafiosDaRodada(game).values.toList();
        final dela = desafios
            .where((e) => e.desafio['frase'] == guardada.texto)
            .toList();
        expect(dela.length, lessThanOrEqualTo(1));
        if (dela.isNotEmpty) {
          apareceu++;
          expect(dela.single.desafio['categoria'], 'Criada pela turma');
          expect(dela.single.desafio['prontaDisponivel'], isFalse);
          expect(
            game.useReadyAnswer(
              dela.single.autores.first,
              dela.single.desafio['id'] as String,
              _t0,
            ),
            contains('não tem resposta pronta'),
          );
        }
      }
      expect(
        apareceu,
        greaterThan(0),
        reason: 'guardada entra no sorteio de partidas futuras',
      );
    });
  });

  group('persistência local', () {
    test('adicionar com dedupe, carregar, remover e limpar', () async {
      SharedPreferences.setMockInitialValues({});
      const store = FrasesCriadasStore();
      expect(await store.carregar(), isEmpty);
      expect(
        await store.adicionar('A culpa é do Wi-Fi...', 'completar', agora: _t0),
        isTrue,
      );
      expect(
        await store.adicionar('a culpa e do wifi', 'completar'),
        isFalse,
        reason: 'dedupe por texto normalizado + quadro',
      );
      expect(
        await store.adicionar('A culpa é do Wi-Fi...', 'pior-desculpa'),
        isTrue,
        reason: 'mesmo texto em outro quadro é outra frase',
      );
      expect(await store.adicionar('', 'completar'), isFalse);
      expect(await store.adicionar('frase', 'quadro-que-nao-existe'), isFalse);

      final frases = await store.carregar();
      expect(frases, hasLength(2));
      expect(frases.first.texto, 'A culpa é do Wi-Fi...');
      expect(frases.first.criadaEm, _t0);
      final prompts = await store.carregarPrompts();
      expect(prompts.first.categoria, 'Criada pela turma');
      expect(prompts.first.formato, 'completar');

      expect(await store.remover('A CULPA É DO WI-FI', 'completar'), isTrue);
      expect(await store.carregar(), hasLength(1));
      await store.limpar();
      expect(await store.carregar(), isEmpty);
    });
  });

  group('serialização', () {
    test('meio da criação e frase agendada sobrevivem ao JSON', () {
      final game = _game(rounds: 2, seed: 9);
      game.submitCreatedPrompt('p1', 'Três mistérios da turma:', 'tripla', _t0);
      game.skipCreation('p2', _t0);
      final restored = CompleteFraseGame.fromJson(
        game.toJson(_t0),
        now: _t0,
        random: Random(9),
      );
      expect(restored.phase, FrasePhase.criacao);
      final criacao = restored.viewFor('p1', _t0)['criacao'] as Map;
      expect(criacao['jaDecidi'], isTrue);
      expect((criacao['minhaFrase'] as Map)['quadroId'], 'tripla');
      expect(criacao['prontos'], 2);
      expect(
        restored.quadrosPlanejados.map((q) => q.id),
        game.quadrosPlanejados.map((q) => q.id),
      );

      restored.skipCreation('p0', _t0);
      restored.skipCreation('p3', _t0);
      expect(restored.phase, FrasePhase.escrita);
      // Salva de novo com a criada ainda agendada para a rodada 2.
      final restored2 = CompleteFraseGame.fromJson(
        restored.toJson(_t0),
        now: _t0,
        random: Random(9),
      );
      final rodadas = _jogarPartida(restored2);
      final frases = [
        for (final confrontos in rodadas)
          for (final confronto in confrontos) confronto['frase'],
      ];
      expect(frases, contains('Três mistérios da turma:'));
      final confronto = rodadas.last.singleWhere(
        (c) => c['frase'] == 'Três mistérios da turma:',
      );
      expect(confronto['criadaPor'], 'Jogador 1');
    });
  });

  group('sala (adaptador)', () {
    test('criação ligada por padrão, ações e callback do anfitrião', () {
      final guardadas = <(String, String)>[];
      final adapter = CompleteFraseAdapter(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
        ),
        random: Random(3),
        onFraseCriada: (texto, quadroId) => guardadas.add((texto, quadroId)),
      );
      final room = Room(code: 'ABCD', hostName: 'Anfitrião', adapter: adapter);
      for (final nome in ['Ana', 'Beto', 'Cida']) {
        final player = room.join(name: nome, code: 'ABCD').player!;
        room.setReady(player.id, true);
      }
      expect(adapter.viewFor(room.host.id)['criacaoFrases'], isTrue);
      expect(room.start(room.host.id).ok, isTrue);
      expect(adapter.viewFor(room.host.id)['fase'], 'criacao');
      final criacao = adapter.viewFor(room.host.id)['criacao'] as Map;
      expect((criacao['quadros'] as List), isNotEmpty);

      final ana = room.players[1];
      expect(
        room.act(ana.id, {
          'kind': 'criar_frase',
          'texto': 'O maior mistério da nossa sala é...',
          'quadroId': 'completar',
        }).ok,
        isTrue,
      );
      expect(guardadas, [('O maior mistério da nossa sala é...', 'completar')]);
      for (final player in room.players) {
        if (player.id == ana.id) continue;
        expect(room.act(player.id, {'kind': 'pular_criacao'}).ok, isTrue);
      }
      expect(adapter.viewFor(room.host.id)['fase'], 'escrita');
      // Ana não responde a própria frase.
      final desafiosAna = (adapter.viewFor(ana.id)['meusDesafios'] as List)
          .cast<Map>();
      expect(
        desafiosAna.map((d) => d['frase']),
        isNot(contains('O maior mistério da nossa sala é...')),
      );
      adapter.dispose();
    });
  });

  group('solo com criação', () {
    SoloSession sessao({
      int seed = 42,
      List<FrasePrompt> guardadas = const [],
    }) {
      return SoloSession(
        humanName: 'Cainã',
        humanAvatarId: 'raposa',
        humanCorId: 'amarelo',
        config: const SoloConfig(
          fraseConfig: FraseConfig(modo: 'relampago'),
          botCount: 5,
        ),
        random: Random(seed),
        frasesGuardadas: guardadas,
      );
    }

    test('partida solo completa: humano cria, bots respondem a frase '
        'dele', () {
      final session = sessao();
      var now = _t0;
      session.start(now);
      expect(session.view(now)['fase'], 'criacao');
      expect(
        session.humanAction({
          'kind': 'criar_frase',
          'texto': 'O maior segredo da mesa solo é...',
          'quadroId': 'completar',
        }, now),
        isNull,
      );
      var guard = 0;
      while (!session.isFinished && guard++ < 5000) {
        final view = session.view(now);
        switch (view['fase']) {
          case 'escrita':
            for (final desafio in (view['meusDesafios'] as List).cast<Map>()) {
              if (desafio['respondido'] == true) continue;
              final itens = desafio['itens'] as int? ?? 1;
              final texto = itens > 1
                  ? 'primeiro\nsegundo\nterceiro'
                  : view['umaPalavra'] == true
                  ? 'bagunça'
                  : 'com a turma inteira rindo';
              expect(
                session.humanAction({
                  'kind': 'responder',
                  'desafioId': desafio['id'],
                  'texto': texto,
                }, now),
                isNull,
              );
            }
          case 'votacao':
            final confronto = view['confrontoAtual'] as Map?;
            if (confronto != null &&
                confronto['possoVotar'] == true &&
                confronto['meuVoto'] == null) {
              final respostas = (confronto['respostas'] as List).cast<Map>();
              session.humanAction({
                'kind': 'votar',
                'answerId': respostas.first['id'],
              }, now);
            }
        }
        // Revelação/resultados só passam com todos confirmando
        // (bots no ritmo deles; o humano, aqui).
        if (view['aguardandoConfirmacao'] == true &&
            view['euConfirmei'] != true) {
          expect(session.humanAction({'kind': 'confirmar'}, now), isNull);
        }
        now = now.add(const Duration(seconds: 1));
        session.step(now);
      }
      expect(session.isFinished, isTrue);
      expect(
        session.frasesCriadasNaPartida.any(
          (f) => f.autorId == SoloSession.humanId,
        ),
        isTrue,
      );
      // Jogar de novo passa pela criação de novo.
      expect(session.humanAction({'kind': 'jogar_de_novo'}, now), isNull);
      expect(session.view(now)['fase'], 'criacao');
    });

    test('bots criam ocasionalmente e os demais pulam', () {
      var comCriacaoDeBot = 0;
      var semTodosCriando = 0;
      for (var seed = 0; seed < 20; seed++) {
        final session = sessao(seed: seed);
        var now = _t0;
        session.start(now);
        expect(session.humanAction({'kind': 'pular_criacao'}, now), isNull);
        var guard = 0;
        while (session.view(now)['fase'] == 'criacao' && guard++ < 200) {
          now = now.add(const Duration(seconds: 1));
          session.step(now);
        }
        expect(session.view(now)['fase'], 'escrita');
        final deBots = session.frasesCriadasNaPartida
            .where((f) => f.autorId != SoloSession.humanId)
            .length;
        if (deBots > 0) comCriacaoDeBot++;
        if (deBots < session.bots.length) semTodosCriando++;
        for (final criada in session.frasesCriadasNaPartida) {
          expect(criada.texto.length, lessThanOrEqualTo(140));
        }
      }
      expect(
        comCriacaoDeBot,
        greaterThan(0),
        reason: 'bots criam em algumas partidas',
      );
      expect(
        semTodosCriando,
        greaterThan(0),
        reason: 'nem sempre todo mundo cria',
      );
    });

    test('cérebro do bot: frase criada válida e resposta por formato', () {
      final brain = SoloBotBrain(Random(2));
      final bot = soloBotCast.first;
      for (final quadro in fraseFormatos) {
        final criada = brain.createPrompt(bot, [quadro.id]);
        expect(criada.quadroId, quadro.id);
        expect(criada.texto, isNotEmpty);
        expect(criada.texto.length, lessThanOrEqualTo(140));
      }
      // Frase da turma sem banco específico: molde do quadro.
      final tripla = brain.answer(
        bot,
        formato: 'tripla',
        categoria: 'Criada pela turma',
        limite: 40,
        umaPalavra: false,
        itens: 3,
      );
      expect(tripla.split('\n'), hasLength(3));
      final palavra = brain.answer(
        bot,
        formato: 'uma-palavra',
        categoria: 'Criada pela turma',
        limite: 24,
        umaPalavra: true,
      );
      expect(palavra.contains(' '), isFalse);
    });
  });
}
