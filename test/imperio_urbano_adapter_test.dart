import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/board_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

class _FixedRandom implements Random {
  _FixedRandom(this.values);

  final List<int> values;

  @override
  int nextInt(int max) => values.isEmpty ? 0 : values.removeAt(0) % max;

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
  group('Império Urbano', () {
    test('compra propriedades e cobra aluguel de quem parar nelas', () {
      final adapter = ImperioUrbanoAdapter(
        random: _FixedRandom([0, 0, 0, 0, 0, 0]),
      );
      adapter.start(_players());

      expect(adapter.viewFor('p1')['canRoll'], isTrue);
      expect(adapter.handleAction('p1', {'kind': 'roll'}), isNull);
      expect(adapter.viewFor('p1')['phase'], 'purchase');
      expect(
        (adapter.viewFor('p1')['pendingProperty'] as Map)['index'],
        2,
      );

      expect(adapter.handleAction('p1', {'kind': 'buy'}), isNull);
      expect(adapter.viewFor('p1')['myMoney'], 1360);
      expect(adapter.handleAction('p1', {'kind': 'end_turn'}), isNull);

      expect(adapter.handleAction('p2', {'kind': 'roll'}), isNull);
      expect(adapter.viewFor('p2')['phase'], 'turn_end');
      expect(adapter.viewFor('p2')['myMoney'], 1482);
      expect(adapter.viewFor('p1')['myMoney'], 1378);
    });

    test('permite construir melhorias e aumenta o aluguel da propriedade', () {
      final adapter = ImperioUrbanoAdapter(
        random: _FixedRandom([0, 0, 0, 0, 0, 0]),
      );
      adapter.start(_players());

      adapter.handleAction('p1', {'kind': 'roll'});
      adapter.handleAction('p1', {'kind': 'buy'});
      adapter.handleAction('p1', {'kind': 'end_turn'});
      adapter.handleAction('p2', {'kind': 'roll'});
      adapter.handleAction('p2', {'kind': 'end_turn'});
      adapter.handleAction('p1', {'kind': 'roll'});
      adapter.handleAction('p1', {'kind': 'buy'});

      expect(adapter.viewFor('p1')['canBuild'], isTrue);
      expect(adapter.handleAction('p1', {'kind': 'build', 'tile': 2}), isNull);

      final assets = adapter.viewFor('p1')['myAssets'] as List;
      final market = (assets.first as Map).cast<String, Object?>();
      expect(market['name'], 'Mercado Velho');
      expect(market['houses'], 1);
      expect(market['rent'], 36);
    });

    test('rejeita compras e movimentos fora da fase correta', () {
      final adapter = ImperioUrbanoAdapter(random: _FixedRandom([0, 0]));
      adapter.start(_players());

      expect(adapter.handleAction('p1', {'kind': 'buy'}), isNotNull);
      expect(adapter.handleAction('p2', {'kind': 'roll'}), isNotNull);
      expect(adapter.handleAction('p1', {'kind': 'roll'}), isNull);
      expect(adapter.handleAction('p1', {'kind': 'roll'}), isNotNull);
    });
  });
}
