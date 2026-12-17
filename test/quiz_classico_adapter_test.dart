import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/board_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> _players() => [
  RoomPlayer(id: 'p1', name: 'Ana', token: 't1', isHost: true, ready: true),
  RoomPlayer(id: 'p2', name: 'Bruno', token: 't2', ready: true),
];

/// Relógio manual: os testes avançam o tempo sem esperar de verdade.
class _Clock {
  DateTime now = DateTime(2026, 12, 17, 20);
  DateTime call() => now;
  void advance(Duration duration) => now = now.add(duration);
}

QuizClassicoAdapter _adapter(int seed, _Clock clock) => QuizClassicoAdapter(
  random: Random(seed),
  clock: clock.call,
  useTimer: false,
);

/// Descobre as respostas certas de uma semente jogando uma partida de
/// sondagem idêntica (o baralho é sorteado na largada e não muda).
List<int> _correctAnswers(int seed) {
  final clock = _Clock();
  final probe = _adapter(seed, clock)..start(_players());
  final answers = <int>[];
  for (var round = 0; round < QuizClassicoAdapter.totalRounds; round++) {
    probe.handleAction('p1', {'kind': 'encerrar_pergunta'});
    answers.add(probe.viewFor('p1')['correctAnswer'] as int);
    probe.handleAction('p1', {'kind': 'advance'});
  }
  return answers;
}

int _wrongChoice(int correct) => (correct + 1) % 4;

void main() {
  group('Quiz Clássico', () {
    test('todos respondem antes da revelação e só o anfitrião avança', () {
      final clock = _Clock();
      final adapter = _adapter(5, clock)..start(_players());

      final initial = adapter.viewFor('p1');
      expect(initial['round'], 1);
      expect(initial['phase'], 'answering');
      expect(initial['correctAnswer'], isNull);
      expect(initial['isMyTurn'], isTrue);
      expect(initial['secondsLeft'], 20);
      expect(initial['category'], isA<String>());

      expect(
        adapter.handleAction('p1', {'kind': 'answer', 'choice': 0}),
        isNull,
      );
      expect(adapter.viewFor('p1')['phase'], 'answering');
      expect(adapter.viewFor('p2')['correctAnswer'], isNull);
      expect(
        adapter.handleAction('p1', {'kind': 'answer', 'choice': 1}),
        isNotNull,
      );

      expect(
        adapter.handleAction('p2', {'kind': 'answer', 'choice': 0}),
        isNull,
      );
      final reveal = adapter.viewFor('p1');
      expect(reveal['phase'], 'reveal');
      expect(reveal['correctAnswer'], isA<int>());
      expect(reveal['fact'], isA<String>());
      expect(adapter.handleAction('p2', {'kind': 'advance'}), isNotNull);
      expect(adapter.handleAction('p1', {'kind': 'advance'}), isNull);
      expect(adapter.viewFor('p2')['round'], 2);
    });

    test('placar ao vivo não entrega quem acertou antes da revelação', () {
      final correct = _correctAnswers(5).first;
      final clock = _Clock();
      final adapter = _adapter(5, clock)..start(_players());

      expect(
        adapter.handleAction('p1', {'kind': 'answer', 'choice': correct}),
        isNull,
      );
      final waiting = adapter.viewFor('p2');
      final players = (waiting['players'] as List).cast<Map>();
      expect(players.every((player) => player['score'] == 0), isTrue);
      expect(players.every((player) => player['streak'] == 0), isTrue);
      expect(players.every((player) => player['correct'] == null), isTrue);
      expect(waiting['myRoundPoints'], isNull);

      adapter.handleAction('p2', {
        'kind': 'answer',
        'choice': _wrongChoice(correct),
      });
      final reveal = adapter.viewFor('p1');
      expect(reveal['myRoundPoints'], greaterThan(100));
      final settled = (reveal['players'] as List).cast<Map>();
      expect(settled.first['score'], reveal['myRoundPoints']);
      expect(settled.first['streak'], 1);
    });

    test('responder rápido vale mais que responder no fim do tempo', () {
      final correct = _correctAnswers(9).first;

      final fastClock = _Clock();
      final fast = _adapter(9, fastClock)..start(_players());
      fast.handleAction('p1', {'kind': 'answer', 'choice': correct});
      fast.handleAction('p2', {'kind': 'answer', 'choice': correct});
      final fastBonus = fast.viewFor('p1')['mySpeedBonus'] as int;

      final slowClock = _Clock();
      final slow = _adapter(9, slowClock)..start(_players());
      slowClock.advance(const Duration(seconds: 19));
      slow.handleAction('p1', {'kind': 'answer', 'choice': correct});
      slow.handleAction('p2', {'kind': 'answer', 'choice': correct});
      final slowBonus = slow.viewFor('p1')['mySpeedBonus'] as int;

      expect(fastBonus, QuizClassicoAdapter.maxSpeedBonus);
      expect(slowBonus, lessThan(fastBonus));
      expect(
        fast.viewFor('p1')['myRoundPoints'],
        greaterThan(slow.viewFor('p1')['myRoundPoints'] as int),
      );
    });

    test(
      'tempo esgotado revela, zera quem não respondeu e bloqueia resposta',
      () {
        final clock = _Clock();
        final adapter = _adapter(4, clock)..start(_players());
        clock.advance(const Duration(seconds: 21));

        final view = adapter.viewFor('p1');
        expect(view['phase'], 'reveal');
        expect(view['correctAnswer'], isA<int>());
        expect(view['myRoundPoints'], 0);
        expect(
          adapter.handleAction('p1', {'kind': 'answer', 'choice': 0}),
          isNotNull,
        );
      },
    );

    test('só o anfitrião encerra a pergunta antes do tempo', () {
      final clock = _Clock();
      final adapter = _adapter(4, clock)..start(_players());
      expect(
        adapter.handleAction('p2', {'kind': 'encerrar_pergunta'}),
        isNotNull,
      );
      expect(adapter.viewFor('p1')['phase'], 'answering');
      expect(adapter.handleAction('p1', {'kind': 'encerrar_pergunta'}), isNull);
      expect(adapter.viewFor('p2')['phase'], 'reveal');
    });

    test(
      'dez perguntas concluem, empate é declarado e dá para jogar de novo',
      () {
        final answers = _correctAnswers(12);
        final clock = _Clock();
        final adapter = _adapter(12, clock)..start(_players());

        for (var round = 0; round < QuizClassicoAdapter.totalRounds; round++) {
          final wrong = _wrongChoice(answers[round]);
          expect(
            adapter.handleAction('p1', {'kind': 'answer', 'choice': wrong}),
            isNull,
          );
          expect(
            adapter.handleAction('p2', {'kind': 'answer', 'choice': wrong}),
            isNull,
          );
          expect(adapter.viewFor('p1')['phase'], 'reveal');
          expect(adapter.handleAction('p1', {'kind': 'advance'}), isNull);
        }

        expect(adapter.isFinished, isTrue);
        final finished = adapter.viewFor('p1');
        expect(finished['phase'], 'finished');
        expect(finished['isTie'], isTrue);
        expect(finished['winners'], ['Ana', 'Bruno']);
        expect(finished['canPlayAgain'], isTrue);

        expect(
          adapter.handleAction('p2', {'kind': 'jogar_de_novo'}),
          isNotNull,
        );
        expect(adapter.handleAction('p1', {'kind': 'jogar_de_novo'}), isNull);
        final restarted = adapter.viewFor('p2');
        expect(restarted['phase'], 'answering');
        expect(restarted['round'], 1);
        final players = (restarted['players'] as List).cast<Map>();
        expect(players.every((player) => player['score'] == 0), isTrue);
      },
    );

    test(
      'visão de quem não está na partida não quebra e largada valida a sala',
      () {
        final clock = _Clock();
        final adapter = _adapter(1, clock)..start(_players());
        expect(adapter.viewFor('desconhecido')['phase'], 'unavailable');
        expect(
          () => _adapter(1, _Clock()).start([_players().first]),
          throwsArgumentError,
        );
      },
    );
  });
}
