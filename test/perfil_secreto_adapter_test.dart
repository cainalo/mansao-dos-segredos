import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/board_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> _players() => [
  RoomPlayer(id: 'p1', name: 'Ana', token: 't1', isHost: true, ready: true),
  RoomPlayer(id: 'p2', name: 'Bruno', token: 't2', ready: true),
];

void main() {
  group('Perfil Secreto', () {
    test('não revela a resposta e só avança quando todos tentam a pista', () {
      final adapter = PerfilSecretoAdapter(random: Random(3));
      adapter.start(_players());

      expect(adapter.viewFor('p1')['answer'], isNull);
      expect((adapter.viewFor('p1')['clues'] as List).length, 1);

      expect(
        adapter.handleAction('p1', {'kind': 'guess', 'answer': 'resposta incorreta'}),
        isNull,
      );
      expect((adapter.viewFor('p1')['clues'] as List).length, 1);
      expect(adapter.viewFor('p1')['mySubmitted'], isTrue);

      expect(
        adapter.handleAction('p2', {'kind': 'guess', 'answer': 'também incorreta'}),
        isNull,
      );
      expect((adapter.viewFor('p1')['clues'] as List).length, 2);
      expect(adapter.viewFor('p1')['mySubmitted'], isFalse);
    });

    test('acerto encerra a rodada e pontua mais nas primeiras pistas', () {
      const seed = 7;
      final expectedOrder = PerfilSecretoAdapter.cards.toList()
        ..shuffle(Random(seed));
      final adapter = PerfilSecretoAdapter(random: Random(seed));
      adapter.start(_players());

      final answer = expectedOrder.first.answer;
      expect(
        adapter.handleAction('p2', {'kind': 'guess', 'answer': answer}),
        isNull,
      );

      final view = adapter.viewFor('p2');
      expect(view['phase'], 'round_finished');
      expect(view['answer'], answer);
      final players = view['players'] as List;
      final bruno = players.whereType<Map>().map((player) => player.cast<String, Object?>()).firstWhere((player) => player['id'] == 'p2');
      expect(bruno['score'], 50);
    });

    test('somente o anfitrião avança e a quinta rodada encerra a partida', () {
      const seed = 11;
      final expectedOrder = PerfilSecretoAdapter.cards.toList()
        ..shuffle(Random(seed));
      final adapter = PerfilSecretoAdapter(random: Random(seed));
      adapter.start(_players());

      for (var round = 0; round < PerfilSecretoAdapter.totalRounds; round++) {
        expect(
          adapter.handleAction('p1', {
            'kind': 'guess',
            'answer': expectedOrder[round].answer,
          }),
          isNull,
        );

        expect(
          adapter.handleAction('p2', {'kind': 'advance'}),
          isNotNull,
        );
        expect(
          adapter.handleAction('p1', {'kind': 'advance'}),
          isNull,
        );
      }

      expect(adapter.isFinished, isTrue);
      expect(adapter.viewFor('p2')['phase'], 'finished');
    });
  });
}
