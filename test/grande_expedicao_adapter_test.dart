import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/board_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

class _FixedRandom implements Random {
  _FixedRandom(this.value);

  final int value;

  @override
  int nextInt(int max) => value % max;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}

List<RoomPlayer> _players() => [
  RoomPlayer(id: 'p1', name: 'Ana', token: 't1', isHost: true, ready: true),
  RoomPlayer(id: 'p2', name: 'Bruno', token: 't2', ready: true),
];

void main() {
  group('A Grande Expedição', () {
    test('o grupo compartilha recursos e alterna as decisões', () {
      final adapter = GrandeExpedicaoAdapter(random: _FixedRandom(0));
      adapter.start(_players());

      expect(adapter.viewFor('p1')['isMyTurn'], isTrue);
      expect(
        adapter.handleAction('p1', {'kind': 'explore', 'route': 'safe'}),
        isNull,
      );

      final view = adapter.viewFor('p2');
      expect(view['supplies'], 11);
      expect(view['currentPlayerName'], 'Bruno');
      expect(view['lastDie'], 1);
      expect(view['phase'], 'playing');
    });

    test('bússola concede bônus de dois e é consumida no próximo teste', () {
      final adapter = GrandeExpedicaoAdapter(random: _FixedRandom(0));
      adapter.start(_players());

      expect(adapter.handleAction('p1', {'kind': 'prepare'}), isNull);
      expect(adapter.viewFor('p1')['preparedBonus'], 2);
      expect(
        adapter.handleAction('p1', {'kind': 'explore', 'route': 'safe'}),
        isNull,
      );

      final view = adapter.viewFor('p2');
      expect(view['lastBonus'], 2);
      expect(view['compasses'], 1);
      expect(view['preparedBonus'], 0);
      expect(view['stage'], 2);
    });

    test('oito etapas concluídas encerram a aventura com vitória coletiva', () {
      final adapter = GrandeExpedicaoAdapter(random: _FixedRandom(5));
      adapter.start(_players());

      for (
        var stage = 0;
        stage < GrandeExpedicaoAdapter.encounters.length;
        stage++
      ) {
        final playerId = stage.isEven ? 'p1' : 'p2';
        expect(
          adapter.handleAction(playerId, {'kind': 'explore', 'route': 'safe'}),
          isNull,
        );
      }

      expect(adapter.isFinished, isTrue);
      expect(adapter.viewFor('p1')['phase'], 'won');
      expect(adapter.viewFor('p1')['stage'], 8);
      expect(adapter.viewFor('p1')['relics'], 8);
    });

    test('descanso usa provisões para recuperar vitalidade', () {
      final adapter = GrandeExpedicaoAdapter(random: _FixedRandom(0));
      adapter.start(_players());
      adapter.handleAction('p1', {'kind': 'explore', 'route': 'safe'});

      expect(adapter.handleAction('p2', {'kind': 'rest'}), isNull);
      final view = adapter.viewFor('p1');
      expect(view['health'], 8);
      expect(view['supplies'], 9);
      expect(view['currentPlayerName'], 'Ana');
    });
  });
}
