import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/cidade_dorme_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> _players(int count) => [
  for (var i = 0; i < count; i++)
    RoomPlayer(
      id: 'p${i + 1}',
      name: 'Pessoa ${i + 1}',
      token: 'token-${i + 1}',
      isHost: i == 0,
      ready: true,
    ),
];

void main() {
  group('Cidade Dorme multiplayer (refinos)', () {
    test('passar a noite resolve a fase e expõe contagem da votação', () {
      final adapter = CidadeDormeAdapter();
      final players = _players(8);
      adapter.start(players);

      for (final player in players) {
        final view = adapter.viewFor(player.id);
        if (view['canPassNight'] == true) {
          expect(view['passNightLabel'], isA<String>());
          expect(
            adapter.handleAction(player.id, {'kind': 'passar_noite'}),
            isNull,
          );
        }
      }
      expect(adapter.viewFor('p1')['phase'], 'day');
      expect(adapter.viewFor('p1')['requiredVotesToExpel'], 2);

      expect(adapter.handleAction('p1', {'kind': 'iniciar_votacao'}), isNull);
      // Todos se abstêm: ninguém sai e a contagem fica pública.
      for (final player in players) {
        expect(adapter.handleAction(player.id, {'kind': 'voto'}), isNull);
      }
      final view = adapter.viewFor('p1');
      expect(view['phase'], 'night');
      expect(view['lastVoteAbstentions'], 8);
      expect(view['lastVoteCounts'], isEmpty);
      expect(view['lastEvent'], contains('Ninguém votou'));
      adapter.dispose();
    });

    test('mesa pequena anuncia a primeira noite pacífica', () {
      final adapter = CidadeDormeAdapter();
      adapter.start(_players(5));
      final views = [for (var i = 1; i <= 5; i++) adapter.viewFor('p$i')];
      expect(views.every((view) => view['firstNightPeaceful'] == true), isTrue);
      // O ladrão não tem ação de ataque na primeira noite.
      final thiefView = views.firstWhere((view) => view['role'] == 'ladrao');
      expect(thiefView['nightActor'], isFalse);
      expect(thiefView['nightOptions'], isEmpty);
      adapter.dispose();
    });

    test('visão privada não vaza papel de outros vivos', () {
      final adapter = CidadeDormeAdapter();
      adapter.start(_players(8));
      for (var i = 1; i <= 8; i++) {
        final view = adapter.viewFor('p$i');
        final public = Map<String, Object?>.from(view['public'] as Map);
        for (final item in (public['players'] as List).whereType<Map>()) {
          expect(item.containsKey('role'), isFalse);
        }
        final allies = view['allies'] as List;
        expect(allies, isNot(contains('p$i')));
      }
      adapter.dispose();
    });
  });
}
