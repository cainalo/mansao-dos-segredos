import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/group_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> _players(int count) => [
  for (var index = 0; index < count; index++)
    RoomPlayer(
      id: 'p${index + 1}',
      name: 'Pessoa ${index + 1}',
      token: 't${index + 1}',
      isHost: index == 0,
      ready: true,
    ),
];

class _Clock {
  DateTime now = DateTime(2026, 12, 17, 20);
  DateTime call() => now;
  void advance(Duration duration) => now = now.add(duration);
}

QuizEmEquipeAdapter _adapter(int seed, _Clock clock) => QuizEmEquipeAdapter(
  random: Random(seed),
  clock: clock.call,
  useTimer: false,
);

/// Respostas certas da semente, via partida de sondagem idêntica.
List<int> _correctAnswers(int seed) {
  final probe = _adapter(seed, _Clock())..start(_players(2));
  final answers = <int>[];
  for (var round = 0; round < QuizEmEquipeAdapter.totalRounds; round++) {
    probe.handleAction('p1', {'kind': 'encerrar_pergunta'});
    answers.add(probe.viewFor('p1')['correctAnswer'] as int);
    probe.handleAction('p1', {'kind': 'continuar'});
  }
  return answers;
}

int _wrongChoice(int correct) => (correct + 1) % 4;

void main() {
  group('Quiz em Equipe', () {
    test(
      'divide em Sol e Lua, usa o banco compartilhado e esconde a resposta',
      () {
        final game = _adapter(9, _Clock())..start(_players(4));
        expect(game.viewFor('p1')['team'], 'Equipe Sol');
        expect(game.viewFor('p2')['team'], 'Equipe Lua');
        expect(game.viewFor('p3')['team'], 'Equipe Sol');
        expect(game.viewFor('p1')['correctAnswer'], isNull);
        expect(game.viewFor('p1')['category'], isA<String>());
        expect(game.viewFor('p1')['secondsLeft'], 20);
        expect(game.viewFor('p1')['sunMembers'], ['Pessoa 1', 'Pessoa 3']);
        expect(game.viewFor('p1')['moonMembers'], ['Pessoa 2', 'Pessoa 4']);
      },
    );

    test('primeiro acerto marca com bônus; erro da equipe desvaloriza', () {
      final correct = _correctAnswers(9).first;
      final game = _adapter(9, _Clock())..start(_players(4));
      final base = game.viewFor('p1')['basePoints'] as int;
      expect(
        game.viewFor('p1')['myTeamValue'],
        base + QuizEmEquipeAdapter.firstTeamBonus,
      );

      // Pessoa 1 (Sol) erra: a equipe continua no jogo, valendo menos.
      expect(
        game.handleAction('p1', {
          'kind': 'responder',
          'choice': _wrongChoice(correct),
        }),
        isNull,
      );
      expect(game.viewFor('p3')['canAnswer'], isTrue);
      expect(game.viewFor('p3')['myTeamValue'], base);
      expect(game.viewFor('p3')['myTeamWrongCount'], 1);

      // Pessoa 3 (Sol) acerta e marca antes da Lua.
      expect(
        game.handleAction('p3', {'kind': 'responder', 'choice': correct}),
        isNull,
      );
      expect(game.viewFor('p1')['sunScore'], base);
      expect(game.viewFor('p3')['personalScore'], base);
      // Companheiro que já errou não responde de novo.
      expect(
        game.handleAction('p1', {'kind': 'responder', 'choice': correct}),
        isNotNull,
      );

      // Lua ainda pode marcar, mas sem o bônus de marcar primeiro.
      expect(game.viewFor('p2')['myTeamValue'], base);
      expect(
        game.handleAction('p2', {'kind': 'responder', 'choice': correct}),
        isNull,
      );
      expect(game.viewFor('p2')['moonScore'], base);

      // Pessoa 4 ficou sem poder responder (equipe já marcou): revela.
      final reveal = game.viewFor('p4');
      expect(reveal['phase'], 'reveal');
      expect(reveal['sunRoundPoints'], base);
      expect(reveal['moonRoundPoints'], base);
      expect(reveal['scorerName'], 'Pessoa 3');
      expect(reveal['explanation'], isA<String>());
    });

    test('só o anfitrião libera a próxima pergunta', () {
      final game = _adapter(3, _Clock())..start(_players(2));
      expect(game.handleAction('p1', {'kind': 'encerrar_pergunta'}), isNull);
      expect(game.viewFor('p1')['phase'], 'reveal');
      expect(game.handleAction('p2', {'kind': 'continuar'}), isNotNull);
      expect(game.viewFor('p1')['round'], 1);
      expect(game.handleAction('p1', {'kind': 'continuar'}), isNull);
      expect(game.viewFor('p2')['round'], 2);
    });

    test('tempo esgotado revela mesmo sem ninguém responder', () {
      final clock = _Clock();
      final game = _adapter(3, clock)..start(_players(2));
      clock.advance(const Duration(seconds: 21));
      final view = game.viewFor('p1');
      expect(view['phase'], 'reveal');
      expect(view['correctAnswer'], isA<int>());
      expect(view['sunScore'], 0);
      expect(
        game.handleAction('p1', {'kind': 'responder', 'choice': 0}),
        isNotNull,
      );
    });

    test(
      'oito rodadas terminam com vencedor ou empate e jogar de novo zera',
      () {
        final game = _adapter(6, _Clock())..start(_players(2));
        for (var round = 0; round < QuizEmEquipeAdapter.totalRounds; round++) {
          expect(
            game.handleAction('p1', {'kind': 'encerrar_pergunta'}),
            isNull,
          );
          expect(game.handleAction('p1', {'kind': 'continuar'}), isNull);
        }
        expect(game.isFinished, isTrue);
        final finished = game.viewFor('p1');
        expect(finished['isTie'], isTrue);
        expect(finished['winners'], ['Equipe Sol', 'Equipe Lua']);
        expect(finished['canPlayAgain'], isTrue);

        expect(game.handleAction('p2', {'kind': 'jogar_de_novo'}), isNotNull);
        expect(game.handleAction('p1', {'kind': 'jogar_de_novo'}), isNull);
        final restarted = game.viewFor('p2');
        expect(restarted['phase'], 'answering');
        expect(restarted['round'], 1);
        expect(restarted['sunScore'], 0);
        expect(restarted['moonScore'], 0);
      },
    );
  });
}
