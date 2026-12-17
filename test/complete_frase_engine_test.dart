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
    test('pelo menos 180 frases, únicas e em todas as categorias', () {
      expect(frasePrompts.length, greaterThanOrEqualTo(180));
      expect(fraseCategorias.length, greaterThanOrEqualTo(8));
      final textos = frasePrompts.map((p) => p.texto).toSet();
      expect(textos.length, frasePrompts.length);
      for (final categoria in fraseCategorias) {
        expect(
          frasePrompts.where((p) => p.categoria == categoria).length,
          greaterThanOrEqualTo(25),
          reason: categoria,
        );
      }
      // Todo prompt é um desafio aberto, pronto para o cartaz.
      for (final prompt in frasePrompts) {
        expect(
          prompt.texto.endsWith('…') ||
              prompt.texto.endsWith(':') ||
              prompt.texto.endsWith('?'),
          isTrue,
          reason: prompt.texto,
        );
        expect(fraseCategorias, contains(prompt.categoria));
        expect(
          fraseFormatos.map((f) => f.id),
          contains(prompt.formato),
          reason: prompt.texto,
        );
        // Polêmica só mora na categoria e nos quadros de polêmica.
        if (prompt.polemica) {
          expect(prompt.categoria, 'Polêmicas leves', reason: prompt.texto);
        }
      }
      // Banco amplo por quadro: pelo menos 12 prompts em cada um dos 12.
      expect(fraseFormatos.length, greaterThanOrEqualTo(8));
      for (final formato in fraseFormatos) {
        expect(
          fraseContagemPorFormato[formato.id],
          greaterThanOrEqualTo(12),
          reason: formato.id,
        );
        expect(formato.regra, isNotEmpty);
        expect(formato.limiteCaracteres, greaterThan(0));
      }
      // Robô tem repertório por quadro, respeitando uma palavra só.
      for (final formato in fraseFormatos) {
        final respostas = roboRespostasPorFormato[formato.id];
        if (formato.id == 'completar') continue;
        expect(respostas, isNotNull, reason: formato.id);
        expect(respostas!.length, greaterThanOrEqualTo(8));
        if (formato.umaPalavra) {
          for (final resposta in respostas) {
            expect(resposta.contains(' '), isFalse, reason: resposta);
          }
        }
      }
      expect(roboRespostas.length, greaterThanOrEqualTo(40));
      expect(roboRespostas.toSet().length, roboRespostas.length);
      // Nada de clichês adultos no banco inteiro.
      const proibidas = ['cerveja', 'vinho', 'álcool', 'bebida', 'namoro'];
      for (final prompt in frasePrompts) {
        for (final palavra in proibidas) {
          expect(
            prompt.texto.toLowerCase().contains(palavra),
            isFalse,
            reason: prompt.texto,
          );
        }
      }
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

    test('empate geral: ninguém leva o bônus de mais votada', () {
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
      // Todos com 1 voto: sem destaque, sem bônus — 100 para cada um.
      for (final player in game.players) {
        expect(player.score, 100, reason: player.name);
      }
      final resultados = (game.viewFor('p1', _t0)['resultados'] as List)
          .cast<Map>();
      expect(resultados.every((r) => r['vencedora'] == false), isTrue);
      expect(resultados.every((r) => r['ganhouBonus'] == false), isTrue);
    });

    test('empate parcial no topo: bônus para as empatadas', () {
      final game = makeGame(players: 5);
      answerAll(game);
      final ids = {
        for (final p in game.players) p.id: answerIdOf(game, p.id, mine: true),
      };
      // p1 e p2 com 2 votos, p3 com 1, p4 e p5 com 0.
      game.vote('p3', ids['p1']!, _t0);
      game.vote('p4', ids['p1']!, _t0);
      game.vote('p1', ids['p2']!, _t0);
      game.vote('p5', ids['p2']!, _t0);
      game.vote('p2', ids['p3']!, _t0);
      expect(game.phase, FrasePhase.resultados);
      expect(game.playerById('p1')!.score, 250);
      expect(game.playerById('p2')!.score, 250);
      expect(game.playerById('p3')!.score, 100);
      expect(game.playerById('p4')!.score, 0);
      final resultados = (game.viewFor('p1', _t0)['resultados'] as List)
          .cast<Map>();
      expect(resultados.where((r) => r['ganhouBonus'] == true).length, 2);
      // Posição por votos: 1, 1, 3, 4, 4.
      final posicoes = resultados.map((r) => r['posicao'] as int).toList()
        ..sort();
      expect(posicoes, [1, 1, 3, 4, 4]);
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
      // Duas respostas do robô empatadas com 2 votos: só uma soma, e
      // só metade dos pontos ((2 x 100 + 50) / 2), para não dominar.
      expect(game.robotScore, 125);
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

    test('JSON antigo, sem série nem presença, continua legível', () {
      final game = makeGame();
      answerAll(game);
      final json = game.toJson(_t0)
        ..remove('matchNumber')
        ..remove('robotSeriesWins')
        ..remove('robotSeriesScore')
        ..remove('seriesRecorded')
        ..remove('usedPromptIndexes')
        ..remove('roundPoints')
        ..remove('robotRoundPoints')
        ..remove('started');
      for (final player in (json['players'] as List).cast<Map>()) {
        player
          ..remove('connected')
          ..remove('seriesWins')
          ..remove('seriesScore');
      }
      final decoded = (jsonDecode(jsonEncode(json)) as Map)
          .cast<String, Object?>();
      final restored = CompleteFraseGame.fromJson(decoded, now: _t0);
      expect(restored.phase, FrasePhase.votacao);
      expect(restored.matchNumber, 1);
      expect(restored.players.every((p) => p.connected), isTrue);
    });

    test('série e presença sobrevivem à serialização', () {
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
      game.restart(_t0);
      game.setConnected('p4', false, _t0);
      final decoded = (jsonDecode(jsonEncode(game.toJson(_t0))) as Map)
          .cast<String, Object?>();
      final restored = CompleteFraseGame.fromJson(decoded, now: _t0);
      expect(restored.matchNumber, 2);
      expect(restored.playerById('p4')!.connected, isFalse);
      expect(restored.viewFor('p1', _t0)['partida'], 2);
    });
  });

  group('complete a frase: presença e prazos', () {
    test('desconectado não trava escrita nem votação', () {
      final game = makeGame();
      expect(game.setConnected('ninguem', false, _t0), isFalse);
      expect(game.setConnected('p4', false, _t0), isTrue);
      for (final id in ['p1', 'p2', 'p3']) {
        expect(game.submitAnswer(id, 'resposta de $id', _t0), isNull);
      }
      // Os três conectados responderam: votação abre sem esperar o p4.
      expect(game.phase, FrasePhase.votacao);
      expect(game.viewFor('p1', _t0)['faltamVotar'], 3);
      for (final id in ['p1', 'p2', 'p3']) {
        game.vote(id, answerIdOf(game, id, mine: false), _t0);
      }
      expect(game.phase, FrasePhase.resultados);
      // Reconectar devolve o jogador sem punição.
      expect(game.setConnected('p4', true, _t0), isTrue);
      final jogadores = (game.viewFor('p1', _t0)['jogadores'] as List)
          .cast<Map>();
      expect(jogadores.firstWhere((j) => j['id'] == 'p4')['conectado'], isTrue);
    });

    test('desconectar depois de todos agirem fecha a fase na hora', () {
      final game = makeGame();
      for (final id in ['p1', 'p2', 'p3']) {
        game.submitAnswer(id, 'resposta de $id', _t0);
      }
      expect(game.phase, FrasePhase.escrita);
      game.setConnected('p4', false, _t0);
      expect(game.phase, FrasePhase.votacao);
    });

    test('resposta e voto depois do prazo são recusados', () {
      final game = makeGame();
      final tarde = _t0.add(const Duration(seconds: 60));
      expect(game.submitAnswer('p1', 'cheguei tarde', tarde), isNotNull);
      // A tentativa tardia já vira a fase (robô cobre todo mundo).
      expect(game.phase, FrasePhase.votacao);
      final maisTarde = tarde.add(const Duration(seconds: 30));
      final alvo = answerIdOf(game, 'p1', mine: false);
      expect(game.vote('p1', alvo, maisTarde), isNotNull);
      expect(game.phase, FrasePhase.resultados);
    });

    test('ações antes de começar são recusadas sem quebrar', () {
      final game = CompleteFraseGame(
        players: const [
          (id: 'p1', name: 'A'),
          (id: 'p2', name: 'B'),
          (id: 'p3', name: 'C'),
        ],
        hostId: 'p1',
      );
      expect(game.submitAnswer('p1', 'oi', _t0), isNotNull);
      expect(game.vote('p1', 'x', _t0), isNotNull);
      expect(game.forceAdvance('p1', _t0), isNotNull);
      expect(game.tick(_t0), isFalse);
    });

    test('dá para retirar o voto antes de a fase fechar', () {
      final game = makeGame();
      answerAll(game);
      final alvo = answerIdOf(game, 'p1', mine: false);
      expect(game.vote('p1', alvo, _t0), isNull);
      expect(game.removeVote('p1', _t0), isNull);
      expect(game.viewFor('p1', _t0)['meuVoto'], isNull);
      expect(game.viewFor('p1', _t0)['quantosVotaram'], 0);
    });
  });

  group('complete a frase: respostas duplicadas', () {
    test('continuação igual à de outro jogador é recusada', () {
      final game = makeGame();
      expect(game.submitAnswer('p1', 'Culpa do Wi-Fi!', _t0), isNull);
      // Caixa, acento e pontuação não disfarçam a cópia.
      expect(game.submitAnswer('p2', 'culpa do wifi', _t0), isNotNull);
      expect(game.submitAnswer('p2', 'culpa do gato', _t0), isNull);
      // Trocar a própria resposta pela mesma continua valendo.
      expect(game.submitAnswer('p1', 'culpa do wi-fi', _t0), isNull);
    });

    test('robô não copia a continuação de um jogador', () {
      final game = CompleteFraseGame(
        players: const [
          (id: 'p1', name: 'A'),
          (id: 'p2', name: 'B'),
          (id: 'p3', name: 'C'),
        ],
        hostId: 'p1',
        config: const FraseConfig(rounds: 1),
        random: Random(7),
        robotAnswers: const ['minha resposta', 'outra do robô'],
      )..start(_t0);
      game.submitAnswer('p1', 'Minha resposta!', _t0);
      game.forceAdvance('p1', _t0);
      final respostas = (game.viewFor('p1', _t0)['respostas'] as List)
          .cast<Map>();
      final textos = respostas.map((r) => r['texto']).toList();
      expect(textos.where((t) => t == 'outra do robô').length, 2);
      expect(textos.contains('minha resposta'), isFalse);
    });
  });

  group('complete a frase: série e revanche', () {
    CompleteFraseGame finishedGame() {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
      );
      answerAll(game);
      final doP2 = answerIdOf(game, 'p2', mine: true);
      final doP1 = answerIdOf(game, 'p1', mine: true);
      game.vote('p1', doP2, _t0);
      game.vote('p3', doP2, _t0);
      game.vote('p4', doP2, _t0);
      game.vote('p2', doP1, _t0);
      game.forceAdvance('p1', _t0);
      expect(game.phase, FrasePhase.fim);
      return game;
    }

    test('jogar de novo acumula série e zera o placar da partida', () {
      final game = finishedGame();
      expect(game.winnerNames, ['Jogador 2']);
      game.restart(_t0);
      expect(game.matchNumber, 2);
      expect(game.phase, FrasePhase.escrita);
      expect(game.round, 1);
      expect(game.playerById('p2')!.score, 0);
      expect(game.playerById('p2')!.seriesWins, 1);
      expect(game.playerById('p2')!.seriesScore, 350);
      expect(game.playerById('p1')!.seriesScore, 100);
      final view = game.viewFor('p1', _t0);
      expect(view['partida'], 2);
      final serie = (view['serie'] as List).cast<Map>();
      expect(serie.first['nome'], 'Jogador 2');
      expect(serie.first['vitorias'], 1);
      expect(serie.first['posicao'], 1);
    });

    test('revanche não repete as frases da partida anterior', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 5,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
      );
      List<String> playMatch() {
        final vistas = <String>[];
        for (var rodada = 0; rodada < 5; rodada++) {
          vistas.add(game.currentPrompt.texto);
          game.forceAdvance('p1', _t0);
          game.forceAdvance('p1', _t0);
          game.forceAdvance('p1', _t0);
        }
        expect(game.phase, FrasePhase.fim);
        return vistas;
      }

      final primeira = playMatch().toSet();
      game.restart(_t0);
      final segunda = playMatch().toSet();
      expect(primeira.intersection(segunda), isEmpty);
    });

    test('categorias vizinhas não se repetem rodada após rodada', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 10,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
      );
      String? anterior;
      for (var rodada = 0; rodada < 10; rodada++) {
        expect(game.currentPrompt.categoria, isNot(anterior));
        anterior = game.currentPrompt.categoria;
        game.forceAdvance('p1', _t0);
        game.forceAdvance('p1', _t0);
        game.forceAdvance('p1', _t0);
      }
    });
  });

  group('complete a frase: configuração e validação', () {
    test('categorias escolhidas limitam o sorteio', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 5,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
          categorias: ['Família'],
        ),
      );
      expect(game.categoriasAtivas, ['Família']);
      for (var rodada = 0; rodada < 5; rodada++) {
        expect(game.currentPrompt.categoria, 'Família');
        game.forceAdvance('p1', _t0);
        game.forceAdvance('p1', _t0);
        game.forceAdvance('p1', _t0);
      }
    });

    test('categoria inexistente cai para o banco inteiro', () {
      final game = makeGame(
        config: const FraseConfig(categorias: ['Não existe']),
      );
      expect(game.categoriasAtivas.length, fraseCategorias.length);
    });

    test('presets e JSON tolerante a números decimais', () {
      expect(FraseConfig.rapida.rounds, 3);
      expect(FraseConfig.classica, const FraseConfig());
      expect(FraseConfig.longa.rounds, 8);
      final config = FraseConfig.fromJson(const {
        'rounds': 4.0,
        'writeSeconds': 45.0,
        'categorias': ['Família', 42],
      });
      expect(config.rounds, 4);
      expect(config.writeSeconds, 45);
      expect(config.categorias, ['Família']);
      expect(
        FraseConfig.fromJson(config.toJson()).categorias,
        config.categorias,
      );
    });

    test('valida ids únicos, anfitrião na sala e teto de jogadores', () {
      expect(
        () => CompleteFraseGame(
          players: const [
            (id: 'p1', name: 'A'),
            (id: 'p1', name: 'B'),
            (id: 'p3', name: 'C'),
          ],
          hostId: 'p1',
        ),
        throwsArgumentError,
      );
      expect(
        () => CompleteFraseGame(
          players: const [
            (id: 'p1', name: 'A'),
            (id: 'p2', name: 'B'),
            (id: 'p3', name: 'C'),
          ],
          hostId: 'ninguem',
        ),
        throwsArgumentError,
      );
      expect(
        () => CompleteFraseGame(
          players: [
            for (var i = 1; i <= 13; i++) (id: 'p$i', name: 'Jogador $i'),
          ],
          hostId: 'p1',
        ),
        throwsArgumentError,
      );
      expect(
        () => CompleteFraseGame(
          players: const [
            (id: 'p1', name: '  '),
            (id: 'p2', name: 'B'),
            (id: 'p3', name: 'C'),
          ],
          hostId: 'p1',
        ),
        throwsArgumentError,
      );
    });
  });

  group('complete a frase: visão por jogador', () {
    test('ordem das respostas gira por jogador, sem vazar autores', () {
      final game = makeGame();
      answerAll(game);
      List<String> ordemDe(String viewer) =>
          ((game.viewFor(viewer, _t0)['respostas'] as List).cast<Map>())
              .map((r) => r['id'] as String)
              .toList();
      final ordens = {for (final p in game.players) p.id: ordemDe(p.id)};
      // Mesmo conjunto de respostas, ordens diferentes entre celulares.
      for (final ordem in ordens.values) {
        expect(ordem.toSet(), ordens['p1']!.toSet());
      }
      expect(ordens.values.toSet().length, greaterThan(1));
      final respostas = (game.viewFor('p1', _t0)['respostas'] as List)
          .cast<Map>();
      for (final resposta in respostas) {
        expect(resposta.keys, unorderedEquals(['id', 'texto', 'minha']));
      }
    });

    test('placar marca posição com empates reais e regras na visão', () {
      final game = makeGame();
      game.playerById('p1')!.score = 300;
      game.playerById('p2')!.score = 300;
      game.playerById('p3')!.score = 100;
      final view = game.viewFor('p1', _t0);
      final placar = (view['placar'] as List).cast<Map>();
      expect(placar.map((e) => e['posicao']).toList(), [1, 1, 3, 4]);
      expect(view['minJogadores'], 3);
      expect(view['maxJogadores'], 12);
      final regras = (view['regras'] as Map).cast<String, Object?>();
      expect(regras['pontosPorVoto'], 100);
      expect(regras['bonusMaisVotada'], 50);
      expect(regras['roboPontuaMetade'], isTrue);
      expect(regras['multiplicadorRodadaFinal'], 2);
    });

    test('pódio empatado lista todos os vencedores', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
      );
      answerAll(game);
      final doP1 = answerIdOf(game, 'p1', mine: true);
      final doP2 = answerIdOf(game, 'p2', mine: true);
      final doP3 = answerIdOf(game, 'p3', mine: true);
      // p1 e p2 com 1 voto cada, p3 com 2: p3 vence sozinho...
      game.vote('p2', doP1, _t0);
      game.vote('p1', doP2, _t0);
      game.vote('p3', doP1, _t0);
      game.vote('p4', doP3, _t0);
      // p1: 2 votos (250), p2: 1 (100), p3: 1 (100).
      game.forceAdvance('p1', _t0);
      expect(game.winnerNames, ['Jogador 1']);
      expect(game.viewFor('p1', _t0)['vencedoresIds'], ['p1']);
    });
  });

  group('complete a frase: quadros e climas', () {
    /// Joga a partida inteira só forçando avanço e anota cada rodada.
    List<({String formato, FrasePrompt prompt})> playThrough(
      CompleteFraseGame game,
    ) {
      final rodadas = <({String formato, FrasePrompt prompt})>[];
      while (!game.isFinished) {
        expect(game.phase, FrasePhase.escrita);
        rodadas.add((
          formato: game.currentFormat.id,
          prompt: game.currentPrompt,
        ));
        game.forceAdvance('p1', _t0);
        game.forceAdvance('p1', _t0);
        game.forceAdvance('p1', _t0);
      }
      return rodadas;
    }

    test('programa de TV: abertura clássica, quadros variados, final '
        'especial', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 8,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
      );
      final rodadas = playThrough(game);
      expect(rodadas.length, 8);
      expect(rodadas.first.formato, 'completar');
      expect(rodadas.last.formato, 'mensagem-nunca');
      // Sem repetir quadro em sequência e com variedade de verdade.
      for (var i = 1; i < rodadas.length; i++) {
        expect(rodadas[i].formato, isNot(rodadas[i - 1].formato));
      }
      expect(
        rodadas.map((r) => r.formato).toSet().length,
        greaterThanOrEqualTo(6),
      );
      // Sem repetir prompt na partida.
      expect(rodadas.map((r) => r.prompt.texto).toSet().length, 8);
    });

    test('clima família nunca sorteia polêmica', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 8,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
          clima: FraseConfig.climaFamilia,
        ),
      );
      final rodadas = playThrough(game);
      for (final rodada in rodadas) {
        expect(rodada.prompt.polemica, isFalse, reason: rodada.prompt.texto);
        expect(rodada.formato, isNot('polemica'));
      }
      expect(
        game.formatosDisponiveis.map((f) => f.id),
        isNot(contains('polemica')),
      );
    });

    test('clima polêmico abre e fecha com polêmica', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 5,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
          clima: FraseConfig.climaPolemica,
        ),
      );
      final rodadas = playThrough(game);
      expect(rodadas.first.formato, 'completar');
      expect(rodadas.first.prompt.polemica, isTrue);
      expect(rodadas.last.formato, 'polemica');
      expect(rodadas.last.prompt.polemica, isTrue);
      expect(
        rodadas.where((r) => r.prompt.polemica).length,
        greaterThanOrEqualTo(2),
      );
    });

    test('clima inválido vira misto; presets e JSON do clima', () {
      expect(
        const FraseConfig(clima: 'pesado').sanitized().clima,
        FraseConfig.climaMisto,
      );
      expect(FraseConfig.familia.clima, FraseConfig.climaFamilia);
      expect(FraseConfig.polemica.clima, FraseConfig.climaPolemica);
      final config = FraseConfig.fromJson(const {'clima': 'familia'});
      expect(config.sanitized().clima, FraseConfig.climaFamilia);
      expect(
        FraseConfig.fromJson(FraseConfig.polemica.toJson()).clima,
        FraseConfig.climaPolemica,
      );
    });

    test('quadro de uma palavra só: regra, tempo e limite próprios', () {
      final game = CompleteFraseGame(
        players: const [
          (id: 'p1', name: 'A'),
          (id: 'p2', name: 'B'),
          (id: 'p3', name: 'C'),
        ],
        hostId: 'p1',
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
        random: Random(7),
        prompts: const [
          FrasePrompt(
            'Descreva a segunda:',
            'Cotidiano',
            formato: 'uma-palavra',
          ),
        ],
      )..start(_t0);
      expect(game.currentFormat.id, 'uma-palavra');
      // Metade do tempo de escrita do quadro clássico.
      expect(game.secondsLeft(_t0), 30);
      expect(game.answerLimit, 24);
      expect(game.submitAnswer('p1', 'duas palavras', _t0), isNotNull);
      expect(game.submitAnswer('p1', 'a' * 25, _t0), isNotNull);
      expect(game.submitAnswer('p1', 'caos', _t0), isNull);
      expect(game.submitAnswer('p2', 'soneca', _t0), isNull);
      expect(game.submitAnswer('p3', 'lanche', _t0), isNull);
      expect(game.phase, FrasePhase.votacao);
      // Votação também é mais rápida neste quadro (30 x 0,7).
      expect(game.secondsLeft(_t0), 21);
    });

    test('limite de caracteres muda por quadro', () {
      final game = CompleteFraseGame(
        players: const [
          (id: 'p1', name: 'A'),
          (id: 'p2', name: 'B'),
          (id: 'p3', name: 'C'),
        ],
        hostId: 'p1',
        config: const FraseConfig(rounds: 1),
        random: Random(7),
        prompts: const [
          FrasePrompt(
            'Um gato prefeito. Título:',
            'Animais',
            formato: 'titulo-filme',
          ),
        ],
      )..start(_t0);
      expect(game.answerLimit, 60);
      expect(game.submitAnswer('p1', 'a' * 61, _t0), isNotNull);
      expect(game.submitAnswer('p1', 'O Gato Prefeito', _t0), isNull);
    });

    test('visão expõe o desafio completo da rodada', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 2,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
          clima: FraseConfig.climaFamilia,
        ),
      );
      var view = game.viewFor('p1', _t0);
      expect(view['clima'], 'familia');
      expect(view['formato'], 'completar');
      var desafio = (view['desafio'] as Map).cast<String, Object?>();
      expect(desafio['nome'], 'Complete a frase');
      expect(desafio['regra'], isNotEmpty);
      expect(desafio['prompt'], view['frase']);
      expect(desafio['tempoEscrita'], 60);
      expect(desafio['limiteCaracteres'], 90);
      expect(desafio['rodadaFinal'], isFalse);
      // Rodada final: quadro especial, dobro e regra na visão.
      game.forceAdvance('p1', _t0);
      game.forceAdvance('p1', _t0);
      game.forceAdvance('p1', _t0);
      view = game.viewFor('p1', _t0);
      desafio = (view['desafio'] as Map).cast<String, Object?>();
      expect(view['formato'], 'mensagem-nunca');
      expect(desafio['nome'], 'A mensagem que você nunca mandaria');
      expect(desafio['rodadaFinal'], isTrue);
      expect(desafio['multiplicadorPontos'], 2);
      final regras = (view['regras'] as Map).cast<String, Object?>();
      expect(regras['clima'], 'familia');
      expect(
        (regras['quadros'] as List).length,
        game.formatosDisponiveis.length,
      );
    });

    test('robô responde no formato do quadro', () {
      final game = CompleteFraseGame(
        players: const [
          (id: 'p1', name: 'A'),
          (id: 'p2', name: 'B'),
          (id: 'p3', name: 'C'),
        ],
        hostId: 'p1',
        config: const FraseConfig(rounds: 1),
        random: Random(7),
        prompts: const [
          FrasePrompt(
            'Descreva a segunda:',
            'Cotidiano',
            formato: 'uma-palavra',
          ),
        ],
      )..start(_t0);
      game.submitAnswer('p1', 'caos', _t0);
      game.forceAdvance('p1', _t0);
      final respostas = (game.viewFor('p1', _t0)['respostas'] as List)
          .cast<Map>();
      // As respostas do robô também são uma palavra só.
      for (final resposta in respostas) {
        expect(
          (resposta['texto'] as String).contains(' '),
          isFalse,
          reason: '${resposta['texto']}',
        );
      }
    });
  });

  group('complete a frase: modos e configurações do anfitrião', () {
    /// Joga a partida inteira só forçando avanço e anota cada rodada.
    List<({String formato, FrasePrompt prompt})> playThrough(
      CompleteFraseGame game,
    ) {
      final rodadas = <({String formato, FrasePrompt prompt})>[];
      while (!game.isFinished) {
        rodadas.add((
          formato: game.currentFormat.id,
          prompt: game.currentPrompt,
        ));
        game.forceAdvance('p1', _t0);
        game.forceAdvance('p1', _t0);
        game.forceAdvance('p1', _t0);
      }
      return rodadas;
    }

    test('padrões: clássico, robô ligado, dobro ligado, 100/50', () {
      const config = FraseConfig();
      expect(config.modo, FraseConfig.modoClassico);
      expect(config.clima, FraseConfig.climaMisto);
      expect(config.rounds, 5);
      expect(config.writeSeconds, 60);
      expect(config.voteSeconds, 30);
      expect(config.resultsSeconds, 15);
      expect(config.roboAtivo, isTrue);
      expect(config.rodadaFinalDobro, isTrue);
      expect(config.pontosPorVoto, 100);
      expect(config.bonusMaisVotada, 50);
      expect(config, FraseConfig.classica);
      expect(config, FraseConfig.classico);
    });

    test('catálogo de modos com nome, descrição e preset', () {
      expect(FraseConfig.modoIds, [
        'classico',
        'polemica',
        'familia',
        'relampago',
        'maratona',
      ]);
      expect(FraseConfig.modos.length, 5);
      for (final modo in FraseConfig.modos) {
        expect(modo.nome, isNotEmpty, reason: modo.id);
        expect(modo.descricao, isNotEmpty, reason: modo.id);
        expect(modo.preset.modo, modo.id);
        expect(modo.preset.clima, modo.clima);
        expect(modo.toJson()['descricao'], modo.descricao);
      }
      expect(FraseConfig.infoDoModo(' RELAMPAGO ')!.nome, 'Relâmpago');
      expect(FraseConfig.infoDoModo('pesado'), isNull);
      expect(FraseConfig.presetDoModo('pesado').modo, 'classico');
    });

    test('presets coerentes de clima, rodadas e tempos', () {
      expect(FraseConfig.classico.rounds, 5);
      expect(FraseConfig.classico.clima, FraseConfig.climaMisto);
      expect(FraseConfig.polemica.clima, FraseConfig.climaPolemica);
      expect(FraseConfig.polemica.rounds, 5);
      expect(FraseConfig.familia.clima, FraseConfig.climaFamilia);
      expect(FraseConfig.familia.rounds, 5);
      // Relâmpago: menos rodadas e tempos curtos.
      expect(FraseConfig.relampago.rounds, 3);
      expect(FraseConfig.relampago.writeSeconds, 30);
      expect(FraseConfig.relampago.voteSeconds, 15);
      expect(FraseConfig.relampago.resultsSeconds, 8);
      // Maratona: muitas rodadas, todos os quadros.
      expect(FraseConfig.maratona.rounds, 12);
      expect(FraseConfig.maratona.writeSeconds, 60);
      expect(FraseConfig.presetDoModo('maratona'), FraseConfig.maratona);
      expect(FraseConfig.presetDoModo('relampago'), FraseConfig.relampago);
    });

    test('campo explícito vence o preset; o modo manda no clima', () {
      // Rodadas/tempos explícitos vencem; o resto herda do preset.
      const ajustado = FraseConfig(
        modo: 'relampago',
        rounds: 8,
        writeSeconds: 90,
      );
      expect(ajustado.rounds, 8);
      expect(ajustado.writeSeconds, 90);
      expect(ajustado.voteSeconds, 15);
      expect(ajustado.resultsSeconds, 8);
      expect(ajustado.clima, FraseConfig.climaMisto);
      // Clima explícito não vence o modo: para mudar o clima, muda o modo.
      const familia = FraseConfig(modo: 'familia', clima: 'polemica');
      expect(familia.clima, FraseConfig.climaFamilia);
      // Sem modo (configuração antiga), o modo é deduzido do clima e
      // rodadas/tempos explícitos são preservados.
      const antiga = FraseConfig(clima: 'familia', rounds: 7);
      expect(antiga.modo, 'familia');
      expect(antiga.rounds, 7);
      expect(antiga.writeSeconds, 60);
      const antigaPolemica = FraseConfig(clima: 'polemica');
      expect(antigaPolemica.modo, 'polemica');
      expect(antigaPolemica.rounds, 5);
      // Modo desconhecido é tratado como não informado.
      const invalido = FraseConfig(modo: 'pesado', clima: 'familia');
      expect(invalido.modo, 'familia');
      expect(const FraseConfig(modo: 'pesado').modo, 'classico');
    });

    test('comModo aplica o preset e mantém os ajustes do anfitrião', () {
      const base = FraseConfig(
        modo: 'classico',
        rounds: 9,
        writeSeconds: 99,
        categorias: ['Família'],
        roboAtivo: false,
        rodadaFinalDobro: false,
        pontosPorVoto: 10,
        bonusMaisVotada: 5,
      );
      final relampago = base.comModo('relampago');
      expect(relampago.modo, 'relampago');
      expect(relampago.rounds, 3);
      expect(relampago.writeSeconds, 30);
      expect(relampago.categorias, ['Família']);
      expect(relampago.roboAtivo, isFalse);
      expect(relampago.rodadaFinalDobro, isFalse);
      expect(relampago.pontosPorVoto, 10);
      expect(relampago.bonusMaisVotada, 5);
      // copyWith mantém "não informado" herdando do preset...
      final semRobo = FraseConfig.relampago.copyWith(roboAtivo: false);
      expect(semRobo.rounds, 3);
      expect(semRobo.writeSeconds, 30);
      expect(semRobo.roboAtivo, isFalse);
      // ...e trocar só o modo via copyWith NÃO apaga rodadas/tempos
      // explícitos (regra de conflito); comModo é quem aplica o preset.
      final explicita = base.sanitized().copyWith(modo: 'maratona');
      expect(explicita.modo, 'maratona');
      expect(explicita.rounds, 9);
      expect(explicita.writeSeconds, 99);
    });

    test('relâmpago no motor: 3 rodadas e tempos curtos de verdade', () {
      final game = makeGame(config: FraseConfig.relampago);
      expect(game.config.rounds, 3);
      expect(game.secondsLeft(_t0), 30);
      final view = game.viewFor('p1', _t0);
      expect(view['modo'], 'relampago');
      expect(view['modoNome'], 'Relâmpago');
      expect(view['totalRodadas'], 3);
      expect(playThrough(game).length, 3);
    });

    test('maratona passa por todos os 12 quadros', () {
      final game = makeGame(config: FraseConfig.maratona);
      final rodadas = playThrough(game);
      expect(rodadas.length, 12);
      expect(rodadas.first.formato, 'completar');
      expect(rodadas.last.formato, 'mensagem-nunca');
      expect(
        rodadas.map((r) => r.formato).toSet(),
        fraseFormatos.map((f) => f.id).toSet(),
      );
    });

    test('modo, clima e categorias funcionam juntos', () {
      // Família + categoria das polêmicas: o clima manda, nenhuma
      // polêmica entra e a categoria sai das ativas.
      final familia = makeGame(
        config: const FraseConfig(
          modo: 'familia',
          categorias: ['Polêmicas leves'],
        ),
      );
      expect(familia.categoriasAtivas, isNot(contains('Polêmicas leves')));
      for (final rodada in playThrough(familia)) {
        expect(rodada.prompt.polemica, isFalse, reason: rodada.prompt.texto);
      }
      // Polêmica + categoria das polêmicas: polêmica de verdade.
      final polemica = makeGame(
        config: const FraseConfig(
          modo: 'polemica',
          categorias: ['Polêmicas leves'],
        ),
      );
      expect(polemica.currentPrompt.polemica, isTrue);
      expect(polemica.currentPrompt.categoria, 'Polêmicas leves');
      // Família + categoria Família: sorteio limitado à categoria.
      final soFamilia = makeGame(
        config: const FraseConfig(modo: 'familia', categorias: ['Família']),
      );
      expect(soFamilia.categoriasAtivas, ['Família']);
      expect(soFamilia.currentPrompt.categoria, 'Família');
      expect(soFamilia.currentPrompt.polemica, isFalse);
      // Polêmica + categoria sem polêmica: a categoria explícita
      // limita o sorteio (a preferência por polêmica vale dentro dela).
      final polemicaFamilia = makeGame(
        config: const FraseConfig(modo: 'polemica', categorias: ['Família']),
      );
      expect(polemicaFamilia.currentPrompt.categoria, 'Família');
      expect(polemicaFamilia.currentPrompt.polemica, isFalse);
    });

    test('robô desligado: quem não responde fica sem resposta', () {
      final game = makeGame(
        config: const FraseConfig(rounds: 2, roboAtivo: false),
      );
      game.submitAnswer('p1', 'resposta um', _t0);
      game.submitAnswer('p2', 'resposta dois', _t0);
      game.forceAdvance('p1', _t0);
      expect(game.phase, FrasePhase.votacao);
      final view = game.viewFor('p1', _t0);
      expect((view['respostas'] as List).length, 2);
      expect(view['roboAtivo'], isFalse);
      final doP1 = answerIdOf(game, 'p1', mine: true);
      final doP2 = answerIdOf(game, 'p2', mine: true);
      game.vote('p1', doP2, _t0);
      game.vote('p2', doP1, _t0);
      game.vote('p3', doP1, _t0);
      game.vote('p4', doP1, _t0);
      expect(game.phase, FrasePhase.resultados);
      expect(game.playerById('p1')!.score, 350);
      expect(game.playerById('p3')!.score, 0);
      expect(game.robotScore, 0);
      final resultados = (game.viewFor('p1', _t0)['resultados'] as List)
          .cast<Map>();
      expect(resultados.length, 2);
      expect(resultados.any((r) => r['robo'] == true), isFalse);
      final placar = (game.viewFor('p1', _t0)['placar'] as List).cast<Map>();
      expect(placar.any((e) => e['robo'] == true), isFalse);
      expect(placar.firstWhere((e) => e['id'] == 'p3')['pontosRodada'], 0);
    });

    test('robô desligado e ninguém responde: rodada zerada, sem travar', () {
      final game = makeGame(
        config: const FraseConfig(rounds: 1, roboAtivo: false),
      );
      game.forceAdvance('p1', _t0);
      // Sem respostas não há votação: vai direto aos resultados.
      expect(game.phase, FrasePhase.resultados);
      final view = game.viewFor('p1', _t0);
      expect(view['resultados'], isEmpty);
      expect((view['placar'] as List).length, 4);
      game.forceAdvance('p1', _t0);
      expect(game.phase, FrasePhase.fim);
      expect(game.winnerNames, isEmpty);
    });

    test('robô desligado e uma resposta só: autor não trava a votação', () {
      final game = makeGame(
        config: const FraseConfig(rounds: 1, roboAtivo: false),
      );
      game.submitAnswer('p1', 'a única resposta', _t0);
      game.forceAdvance('p1', _t0);
      expect(game.phase, FrasePhase.votacao);
      // Só os outros três têm em quem votar.
      expect(game.viewFor('p1', _t0)['faltamVotar'], 3);
      final unica = answerIdOf(game, 'p2', mine: false);
      game.vote('p2', unica, _t0);
      game.vote('p3', unica, _t0);
      game.vote('p4', unica, _t0);
      // Fecha sem o voto impossível do autor.
      expect(game.phase, FrasePhase.resultados);
      // 3 votos, sem bônus: resposta única não é "destaque".
      expect(game.playerById('p1')!.score, 300);
      final resultados = (game.viewFor('p1', _t0)['resultados'] as List)
          .cast<Map>();
      expect(resultados.single['ganhouBonus'], isFalse);
    });

    test('rodada final sem dobro pontua normal', () {
      final game = makeGame(
        config: const FraseConfig(rounds: 2, rodadaFinalDobro: false),
      );
      game.forceAdvance('p1', _t0);
      game.forceAdvance('p1', _t0);
      game.forceAdvance('p1', _t0);
      expect(game.round, 2);
      expect(game.isFinalRound, isTrue);
      expect(game.pointsMultiplier, 1);
      final view = game.viewFor('p1', _t0);
      expect(view['rodadaFinal'], isTrue);
      expect(view['ultimaRodada'], isTrue);
      expect(view['rodadaFinalDobro'], isFalse);
      expect(view['multiplicadorPontos'], 1);
      final regras = (view['regras'] as Map).cast<String, Object?>();
      expect(regras['rodadaFinalDobro'], isFalse);
      expect(regras['multiplicadorRodadaFinal'], 1);
      answerAll(game);
      final doP2 = answerIdOf(game, 'p2', mine: true);
      final doP1 = answerIdOf(game, 'p1', mine: true);
      game.vote('p1', doP2, _t0);
      game.vote('p3', doP2, _t0);
      game.vote('p4', doP2, _t0);
      game.vote('p2', doP1, _t0);
      expect(game.playerById('p2')!.score, 350);
      expect(game.playerById('p1')!.score, 100);
    });

    test('pontos customizados, com dobro multiplicando o total', () {
      final game = makeGame(
        config: const FraseConfig(
          rounds: 2,
          pontosPorVoto: 10,
          bonusMaisVotada: 5,
        ),
      );
      game.forceAdvance('p1', _t0);
      game.forceAdvance('p1', _t0);
      game.forceAdvance('p1', _t0);
      expect(game.round, 2);
      answerAll(game);
      final doP2 = answerIdOf(game, 'p2', mine: true);
      final doP1 = answerIdOf(game, 'p1', mine: true);
      game.vote('p1', doP2, _t0);
      game.vote('p3', doP2, _t0);
      game.vote('p4', doP2, _t0);
      game.vote('p2', doP1, _t0);
      // (3 votos x 10 + bônus 5) x 2 da final = 70; 1 voto x 10 x 2 = 20.
      expect(game.playerById('p2')!.score, 70);
      expect(game.playerById('p1')!.score, 20);
      final regras = (game.viewFor('p1', _t0)['regras'] as Map)
          .cast<String, Object?>();
      expect(regras['pontosPorVoto'], 10);
      expect(regras['bonusMaisVotada'], 5);
    });

    test('JSON antigo sem os campos novos usa padrões e deduz o modo', () {
      final antiga = FraseConfig.fromJson(const {
        'rounds': 7,
        'writeSeconds': 45,
        'clima': 'familia',
        'categorias': ['Família'],
      });
      expect(antiga.modo, 'familia');
      expect(antiga.rounds, 7);
      expect(antiga.writeSeconds, 45);
      expect(antiga.voteSeconds, 30);
      expect(antiga.roboAtivo, isTrue);
      expect(antiga.rodadaFinalDobro, isTrue);
      expect(antiga.pontosPorVoto, 100);
      expect(antiga.bonusMaisVotada, 50);
      final vazia = FraseConfig.fromJson(const {});
      expect(vazia, const FraseConfig());
      expect(vazia.modo, 'classico');
    });

    test('JSON novo vai e volta com todos os campos', () {
      const config = FraseConfig(
        modo: 'maratona',
        rounds: 9,
        writeSeconds: 80,
        categorias: ['Comida'],
        roboAtivo: false,
        rodadaFinalDobro: false,
        pontosPorVoto: 25,
        bonusMaisVotada: 0,
      );
      final json = config.toJson();
      expect(json['modo'], 'maratona');
      expect(json['roboAtivo'], isFalse);
      expect(json['rodadaFinalDobro'], isFalse);
      expect(json['pontosPorVoto'], 25);
      expect(json['bonusMaisVotada'], 0);
      final decoded = (jsonDecode(jsonEncode(json)) as Map)
          .cast<String, Object?>();
      final restored = FraseConfig.fromJson(decoded);
      expect(restored, config);
      expect(restored.hashCode, config.hashCode);
      // Tipos inesperados viram padrão, número decimal é aceito.
      final torta = FraseConfig.fromJson(const {
        'roboAtivo': 'sim',
        'pontosPorVoto': 25.0,
        'bonusMaisVotada': 'cinco',
      });
      expect(torta.roboAtivo, isTrue);
      expect(torta.pontosPorVoto, 25);
      expect(torta.bonusMaisVotada, 50);
    });

    test('sanitização dos campos novos prende a limites jogáveis', () {
      final config = const FraseConfig(
        modo: ' RELAMPAGO ',
        pontosPorVoto: 99999,
        bonusMaisVotada: -5,
        roboAtivo: false,
        rodadaFinalDobro: false,
      ).sanitized();
      expect(config.modo, 'relampago');
      expect(config.rounds, 3);
      expect(config.pontosPorVoto, FraseConfig.maxPontosPorVoto);
      expect(config.bonusMaisVotada, 0);
      expect(config.roboAtivo, isFalse);
      expect(config.rodadaFinalDobro, isFalse);
      expect(
        const FraseConfig(pontosPorVoto: -10).sanitized().pontosPorVoto,
        0,
      );
      expect(const FraseConfig(modo: 'pesado').sanitized().modo, 'classico');
      // Sanitizada vem resolvida: trocar o modo depois não muda os
      // tempos já explícitos (regra de conflito).
      expect(config.copyWith(modo: 'maratona').writeSeconds, 30);
    });

    test('visão, regras e desafio expõem modo e ajustes', () {
      final game = makeGame(
        config: const FraseConfig(
          modo: 'polemica',
          rounds: 2,
          roboAtivo: false,
          rodadaFinalDobro: false,
          pontosPorVoto: 10,
          bonusMaisVotada: 5,
        ),
      );
      final view = game.viewFor('p1', _t0);
      expect(view['modo'], 'polemica');
      expect(view['modoNome'], 'Polêmica');
      expect(view['modoDescricao'], isNotEmpty);
      expect(view['clima'], 'polemica');
      expect(view['roboAtivo'], isFalse);
      expect(view['rodadaFinalDobro'], isFalse);
      expect(view['pontosPorVoto'], 10);
      expect(view['bonusMaisVotada'], 5);
      final modos = (view['modosDisponiveis'] as List).cast<Map>();
      expect(modos.length, 5);
      expect(modos.map((m) => m['id']).toList(), FraseConfig.modoIds);
      for (final modo in modos) {
        expect(modo['nome'], isNotEmpty);
        expect(modo['descricao'], isNotEmpty);
        expect(modo['rodadas'], isNotNull);
      }
      final configuracao = (view['configuracao'] as Map)
          .cast<String, Object?>();
      expect(configuracao['modo'], 'polemica');
      expect(configuracao['roboAtivo'], isFalse);
      final regras = (view['regras'] as Map).cast<String, Object?>();
      expect(regras['modo'], 'polemica');
      expect(regras['roboAtivo'], isFalse);
      expect(regras['rodadaFinalDobro'], isFalse);
      expect(regras['pontosPorVoto'], 10);
      expect(regras['bonusMaisVotada'], 5);
      expect((regras['modosDisponiveis'] as List).length, 5);
      final desafio = (view['desafio'] as Map).cast<String, Object?>();
      expect(desafio['modo'], 'polemica');
      expect(desafio['roboAtivo'], isFalse);
      expect(desafio['rodadaFinalDobro'], isFalse);
      expect(desafio['pontosPorVoto'], 10);
      expect(desafio['bonusMaisVotada'], 5);
    });
  });
}
