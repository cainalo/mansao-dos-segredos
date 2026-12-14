import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/board_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> _players() => [
  RoomPlayer(id: 'p1', name: 'Ana', token: 't1', isHost: true, ready: true),
  RoomPlayer(id: 'p2', name: 'Bruno', token: 't2', ready: true),
];

void main() {
  group('Quiz Clássico', () {
    test('todos respondem antes da revelação e só o anfitrião avança', () {
      final adapter = QuizClassicoAdapter(random: Random(5));
      adapter.start(_players());

      final initial = adapter.viewFor('p1');
      expect(initial['round'], 1);
      expect(initial['phase'], 'answering');
      expect(initial['correctAnswer'], isNull);
      expect(initial['isMyTurn'], isTrue);

      expect(adapter.handleAction('p1', {'kind': 'answer', 'choice': 0}), isNull);
      expect(adapter.viewFor('p1')['phase'], 'answering');
      expect(adapter.viewFor('p2')['correctAnswer'], isNull);
      expect(adapter.handleAction('p1', {'kind': 'answer', 'choice': 1}), isNotNull);

      expect(adapter.handleAction('p2', {'kind': 'answer', 'choice': 0}), isNull);
      final reveal = adapter.viewFor('p1');
      expect(reveal['phase'], 'reveal');
      expect(reveal['correctAnswer'], isA<int>());
      expect(reveal['fact'], isA<String>());
      expect(adapter.handleAction('p2', {'kind': 'advance'}), isNotNull);
      expect(adapter.handleAction('p1', {'kind': 'advance'}), isNull);
      expect(adapter.viewFor('p2')['round'], 2);
    });

    test('dez perguntas concluem a partida e publicam o placar', () {
      final adapter = QuizClassicoAdapter(random: Random(12));
      adapter.start(_players());

      for (var round = 0; round < QuizClassicoAdapter.totalRounds; round++) {
        expect(adapter.handleAction('p1', {'kind': 'answer', 'choice': 0}), isNull);
        expect(adapter.handleAction('p2', {'kind': 'answer', 'choice': 0}), isNull);
        expect(adapter.viewFor('p1')['phase'], 'reveal');
        expect(adapter.handleAction('p1', {'kind': 'advance'}), isNull);
      }

      expect(adapter.isFinished, isTrue);
      expect(adapter.viewFor('p1')['phase'], 'finished');
      expect(adapter.viewFor('p1')['players'], isA<List>());
    });
  });
}
