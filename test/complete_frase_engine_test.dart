import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/complete_frase_phrases.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';

final _t0 = DateTime(2026, 12, 13, 20);

CompleteFraseGame makeGame({
  int players = 4,
  FraseConfig config = const FraseConfig(
    rounds: 2,
    writeSeconds: 60,
    voteSeconds: 30,
    resultsSeconds: 15,
  ),
}) {
  final game = CompleteFraseGame(
    players: [
      for (var i = 1; i <= players; i++) (id: 'p$i', name: 'Jogador $i'),
    ],
    hostId: 'p1',
    config: config,
    random: Random(7),
  )..start(_t0);
  return game;
}

/// Todos respondem e a fase vira votação.
void answerAll(CompleteFraseGame game) {
  for (final player in game.players) {
    expect(
      game.submitAnswer(player.id, 'resposta de ${player.name}', _t0),
      isNull,
    );
  }
  expect(game.phase, FrasePhase.votacao);
}

String answerIdOf(CompleteFraseGame game, String viewer, {required bool mine}) {
  final view = game.viewFor(viewer, _t0);
  final respostas = (view['respostas'] as List).cast<Map>();
  return respostas.firstWhere((r) => (r['minha'] == true) == mine)['id']
      as String;
}

void main() {
  group('banco de frases', () {
    test('pelo menos 150 frases, únicas e em todas as categorias', () {
      expect(frasePrompts.length, greaterThanOrEqualTo(150));
      final textos = frasePrompts.map((p) => p.texto).toSet();
      expect(textos.length, frasePrompts.length);
      for (final categoria in fraseCategorias) {
        expect(
          frasePrompts.where((p) => p.categoria == categoria).length,
          greaterThanOrEqualTo(25),
          reason: categoria,
        );
      }
      // Toda frase é um começo aberto, pronto para o cartaz.
      for (final prompt in frasePrompts) {
        expect(prompt.texto.endsWith('…'), isTrue, reason: prompt.texto);
        expect(fraseCategorias, contains(prompt.categoria));
      }
      expect(roboRespostas.length, greaterThanOrEqualTo(30));
      expect(roboRespostas.toSet().length, roboRespostas.length);
    });
  });

  group('complete a frase: escrita', () {
    test('começa na escrita da rodada 1 com cronômetro cheio', () {
      final game = makeGame();
      expect(game.phase, FrasePhase.escrita);
      expect(game.round, 1);
      expect(game.secondsLeft(_t0), 60);
      final view = game.viewFor('p1', _t0);
      expect(view['gameId'], 'complete-a-frase');
      expect(view['frase'], isNotNull);
      expect(view['categoria'], isNotNull);
    });

    test('valida resposta vazia, longa e jogador desconhecido', () {
      final game = makeGame();
      expect(game.submitAnswer('p1', '   ', _t0), isNotNull);
      expect(game.submitAnswer('p1', 'a' * 91, _t0), isNotNull);
      expect(game.submitAnswer('ninguem', 'oi', _t0), isNotNull);
      expect(game.submitAnswer('p1', 'resposta boa', _t0), isNull);
      // Pode trocar a resposta até a fase acabar.
      expect(game.submitAnswer('p1', 'resposta melhor', _t0), isNull);
      expect(game.viewFor('p1', _t0)['minhaResposta'], 'resposta melhor');
      // A resposta dos outros não vaza na escrita.
      expect(
        jsonEncode(game.viewFor('p2', _t0)).contains('resposta melhor'),
        isFalse,
      );
    });

    test('todo mundo respondeu: vai para a votação', () {
      final game = makeGame();
      answerAll(game);
      expect(game.secondsLeft(_t0), 30);
    });

    test('tempo acabou: quem não respondeu vira Robô da Mansão', () {
      final game = makeGame();
      game.submitAnswer('p1', 'minha resposta', _t0);
      final depois = _t0.add(const Duration(seconds: 61));
      expect(game.tick(depois), isTrue);
      expect(game.phase, FrasePhase.votacao);
      // Vota todo mundo em qualquer resposta que não seja a própria.
      for (final player in game.players) {
        final alvo = answerIdOf(game, player.id, mine: false);
        expect(game.vote(player.id, alvo, depois), isNull);
      }
      expect(game.phase, FrasePhase.resultados);
      final view = game.viewFor('p1', depois);
      final resultados = (view['resultados'] as List).cast<Map>();
      final doRobo = resultados.where((r) => r['robo'] == true).toList();
      expect(doRobo.length, 3);
      expect(doRobo.first['autor'], CompleteFraseGame.robotName);
    });
  });

  group('complete a frase: votação e pontos', () {
    test('não pode votar na própria resposta; pode trocar o voto', () {
      final game = makeGame();
      answerAll(game);
      final minha = answerIdOf(game, 'p1', mine: true);
      expect(game.vote('p1', minha, _t0), isNotNull);
      final outra = answerIdOf(game, 'p1', mine: false);
      expect(game.vote('p1', outra, _t0), isNull);
      expect(game.viewFor('p1', _t0)['meuVoto'], outra);
      expect(game.vote('p1', 'inexistente', _t0), isNotNull);
    });

    test('votação é anônima: visão não revela autores', () {
      final game = makeGame();
      answerAll(game);
      final view = game.viewFor('p1', _t0);
      final respostas = (view['respostas'] as List).cast<Map>();
      expect(respostas.length, 4);
      for (final resposta in respostas) {
        expect(resposta.containsKey('autor'), isFalse);
        expect(resposta.containsKey('autorId'), isFalse);
      }
    });

    test('pontos: 100 por voto e bônus de 50 para a mais votada', () {
      final game = makeGame();
      answerAll(game);
      // Todos votam na resposta do p2 (menos o p2, que vota na do p1).
      final doP2 = answerIdOf(game, 'p2', mine: true);
      final doP1 = answerIdOf(game, 'p1', mine: true);
      game.vote('p1', doP2, _t0);
      game.vote('p3', doP2, _t0);
      game.vote('p4', doP2, _t0);
      game.vote('p2', doP1, _t0);
      expect(game.phase, FrasePhase.resultados);
      expect(game.playerById('p2')!.score, 3 * 100 + 50);
      expect(game.playerById('p1')!.score, 100);
      expect(game.playerById('p3')!.score, 0);
      final view = game.viewFor('p1', _t0);
      final resultados = (view['resultados'] as List).cast<Map>();
      final vencedora = resultados.firstWhere((r) => r['vencedora'] == true);
      expect(vencedora['autor'], 'Jogador 2');
      expect(vencedora['votos'], 3);
    });

    test('empate na mais votada: bônus para todas as empatadas', () {
      final game = makeGame();
      answerAll(game);
      final doP1 = answerIdOf(game, 'p1', mine: true);
      final doP2 = answerIdOf(game, 'p2', mine: true);
      final doP3 = answerIdOf(game, 'p3', mine: true);
      final doP4 = answerIdOf(game, 'p4', mine: true);
      game.vote('p1', doP2, _t0);
      game.vote('p2', doP1, _t0);
      game.vote('p3', doP4, _t0);
      game.vote('p4', doP3, _t0);
      expect(game.phase, FrasePhase.resultados);
      // Todos com 1 voto: todos ganham 100 + 50 de bônus.
      for (final player in game.players) {
        expect(player.score, 150, reason: player.name);
      }
    });

    test('tempo de votação acabou: voto que falta não conta', () {
      final game = makeGame();
      answerAll(game);
      final doP2 = answerIdOf(game, 'p2', mine: true);
      game.vote('p1', doP2, _t0);
      final depois = _t0.add(const Duration(seconds: 31));
      expect(game.tick(depois), isTrue);
      expect(game.phase, FrasePhase.resultados);
      expect(game.playerById('p2')!.score, 150);
    });
  });

  group('complete a frase: rodadas e fim', () {
    test('resultados avançam sozinhos e a última rodada vai ao pódio', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
      );
      answerAll(game);
      for (final player in game.players) {
        game.vote(player.id, answerIdOf(game, player.id, mine: false), _t0);
      }
      expect(game.phase, FrasePhase.resultados);
      final depois = _t0.add(const Duration(seconds: 16));
      expect(game.tick(depois), isTrue);
      expect(game.phase, FrasePhase.fim);
      expect(game.isFinished, isTrue);
      final view = game.viewFor('p1', depois);
      expect(view['vencedores'], isNotEmpty);
      expect((view['placar'] as List).length, greaterThanOrEqualTo(4));
    });

    test('só o anfitrião força o avanço de fase', () {
      final game = makeGame();
      expect(game.forceAdvance('p2', _t0), isNotNull);
      expect(game.phase, FrasePhase.escrita);
      expect(game.forceAdvance('p1', _t0), isNull);
      expect(game.phase, FrasePhase.votacao);
    });

    test('frases não se repetem na mesma partida', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 10,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
      );
      final vistas = <String>{};
      for (var rodada = 0; rodada < 10; rodada++) {
        expect(vistas.add(game.currentPrompt.texto), isTrue);
        game.forceAdvance('p1', _t0); // escrita → votação
        game.forceAdvance('p1', _t0); // votação → resultados
        game.forceAdvance('p1', _t0); // resultados → próxima/fim
      }
      expect(game.phase, FrasePhase.fim);
      expect(vistas.length, 10);
    });

    test('precisa de 3 a 12 jogadores', () {
      expect(
        () => CompleteFraseGame(
          players: const [(id: 'p1', name: 'A'), (id: 'p2', name: 'B')],
          hostId: 'p1',
        ),
        throwsArgumentError,
      );
    });
  });

  group('complete a frase: balanceamento', () {
    test('resposta é normalizada para o cartaz', () {
      final game = makeGame();
      expect(game.submitAnswer('p1', '  …porque   sim,\n ué  ', _t0), isNull);
      expect(game.viewFor('p1', _t0)['minhaResposta'], 'porque sim, ué');
      expect(game.submitAnswer('p2', '...', _t0), isNotNull);
    });

    test('só a melhor resposta do robô pontua na rodada', () {
      final game = makeGame();
      game.submitAnswer('p1', 'minha resposta', _t0);
      final depois = _t0.add(const Duration(seconds: 61));
      game.tick(depois);
      // As três respostas que não são do p1 são do robô.
      final view = game.viewFor('p1', depois);
      final doRobo = (view['respostas'] as List)
          .cast<Map>()
          .where((r) => r['minha'] != true)
          .map((r) => r['id'] as String)
          .toList();
      expect(doRobo.length, 3);
      game.vote('p1', doRobo[0], depois);
      game.vote('p2', doRobo[1], depois);
      game.vote('p3', doRobo[1], depois);
      game.vote('p4', doRobo[0], depois);
      expect(game.phase, FrasePhase.resultados);
      // Duas respostas do robô empatadas com 2 votos: só uma soma
      // (2 x 100 + 50 de bônus), não as duas.
      expect(game.robotScore, 250);
      final resultados = (game.viewFor('p1', depois)['resultados'] as List)
          .cast<Map>();
      final pontuaram = resultados
          .where((r) => r['roboPontuou'] == true)
          .toList();
      expect(pontuaram.length, 1);
      final semPontos = resultados.where(
        (r) =>
            r['robo'] == true &&
            r['roboPontuou'] != true &&
            (r['votos'] as int) > 0,
      );
      expect(semPontos.length, 1);
      expect(semPontos.first['pontos'], 0);
    });

    test('rodada final vale pontos em dobro', () {
      final game = makeGame(); // 2 rodadas
      expect(game.viewFor('p1', _t0)['rodadaFinal'], isFalse);
      game.forceAdvance('p1', _t0); // escrita -> votação
      game.forceAdvance('p1', _t0); // votação -> resultados
      game.forceAdvance('p1', _t0); // resultados -> rodada 2
      expect(game.round, 2);
      expect(game.isFinalRound, isTrue);
      final view = game.viewFor('p1', _t0);
      expect(view['rodadaFinal'], isTrue);
      expect(view['multiplicadorPontos'], 2);
      answerAll(game);
      final doP2 = answerIdOf(game, 'p2', mine: true);
      final doP1 = answerIdOf(game, 'p1', mine: true);
      game.vote('p1', doP2, _t0);
      game.vote('p3', doP2, _t0);
      game.vote('p4', doP2, _t0);
      game.vote('p2', doP1, _t0);
      expect(game.playerById('p2')!.score, (3 * 100 + 50) * 2);
      expect(game.playerById('p1')!.score, 100 * 2);
    });

    test('partida de uma rodada só não tem dobro', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
      );
      expect(game.isFinalRound, isFalse);
      expect(game.pointsMultiplier, 1);
    });

    test('turma grande ganha tempo extra de votação e resultados', () {
      final game = makeGame(players: 12);
      answerAll(game);
      // 30s + 2s por jogador acima de 6 = 42s.
      expect(game.secondsLeft(_t0), 42);
      expect(game.viewFor('p1', _t0)['tempoDaFase'], 42);
      game.forceAdvance('p1', _t0);
      // 15s + 2s por jogador acima de 4 (teto +16s) = 31s.
      expect(game.secondsLeft(_t0), 31);
    });

    test('configuração absurda é presa a limites jogáveis', () {
      final game = CompleteFraseGame(
        players: const [
          (id: 'p1', name: 'A'),
          (id: 'p2', name: 'B'),
          (id: 'p3', name: 'C'),
        ],
        hostId: 'p1',
        config: const FraseConfig(
          rounds: 0,
          writeSeconds: -5,
          voteSeconds: 9999,
          resultsSeconds: -1,
        ),
      );
      expect(game.config.rounds, 1);
      expect(game.config.writeSeconds, 0);
      expect(game.config.voteSeconds, 300);
      expect(game.config.resultsSeconds, 0);
      expect(FraseConfig.fromJson(const {'rounds': 99}).sanitized().rounds, 20);
    });

    test('ninguém pontuou: sem vencedor no pódio', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
      );
      game.forceAdvance('p1', _t0);
      game.forceAdvance('p1', _t0);
      game.forceAdvance('p1', _t0);
      expect(game.phase, FrasePhase.fim);
      expect(game.winnerNames, isEmpty);
      expect(game.viewFor('p1', _t0)['vencedores'], isEmpty);
    });

    test('placar empatado fica em ordem alfabética', () {
      final game = CompleteFraseGame(
        players: const [
          (id: 'p1', name: 'Zeca'),
          (id: 'p2', name: 'Ana'),
          (id: 'p3', name: 'Bia'),
        ],
        hostId: 'p1',
        random: Random(7),
      )..start(_t0);
      final placar = (game.viewFor('p1', _t0)['placar'] as List).cast<Map>();
      expect(placar.map((e) => e['nome']).toList(), ['Ana', 'Bia', 'Zeca']);
    });
  });

  group('complete a frase: serialização', () {
    test('estado completo vai e volta no meio da votação', () {
      final game = makeGame();
      answerAll(game);
      final doP2 = answerIdOf(game, 'p2', mine: true);
      game.vote('p1', doP2, _t0);
      final json = game.toJson(_t0);
      // Garante que é JSON de verdade.
      final decoded = (jsonDecode(jsonEncode(json)) as Map)
          .cast<String, Object?>();
      final restored = CompleteFraseGame.fromJson(
        decoded,
        now: _t0,
        random: Random(7),
      );
      expect(restored.phase, FrasePhase.votacao);
      expect(restored.round, game.round);
      expect(restored.currentPrompt.texto, game.currentPrompt.texto);
      expect(restored.viewFor('p1', _t0)['meuVoto'], doP2);
      // E o jogo continua até o fim a partir do estado restaurado.
      for (final player in restored.players.skip(1)) {
        restored.vote(
          player.id,
          answerIdOf(restored, player.id, mine: false),
          _t0,
        );
      }
      expect(restored.phase, FrasePhase.resultados);
    });
  });
}
