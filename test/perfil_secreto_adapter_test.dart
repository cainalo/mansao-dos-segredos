import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/board_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> _players({int count = 2}) => [
  RoomPlayer(id: 'p1', name: 'Ana', token: 't1', isHost: true, ready: true),
  RoomPlayer(id: 'p2', name: 'Bruno', token: 't2', ready: true),
  if (count >= 3) RoomPlayer(id: 'p3', name: 'Caio', token: 't3', ready: true),
  if (count >= 4) RoomPlayer(id: 'p4', name: 'Duda', token: 't4', ready: true),
];

List<Map<String, Object?>> _scoreboard(Map<String, Object?> view) =>
    (view['players'] as List)
        .whereType<Map>()
        .map(
          (entry) => entry.map((key, value) => MapEntry(key.toString(), value)),
        )
        .toList();

int _score(Map<String, Object?> view, String id) =>
    _scoreboard(view).firstWhere((player) => player['id'] == id)['score']
        as int;

void main() {
  group('Perfil Secreto', () {
    test('o baralho tem variedade e todas as cartas possuem vinte pistas', () {
      expect(PerfilSecretoAdapter.cards.length, greaterThanOrEqualTo(24));
      for (final card in PerfilSecretoAdapter.cards) {
        expect(card.clues, hasLength(20), reason: card.answer);
        expect(card.category, isNotEmpty);
        expect(card.theme, isNotEmpty);
        expect(card.imageUrl, startsWith('https://'));
      }
    });

    test('o mediador vê a resposta, mas os outros jogadores não', () {
      final adapter = PerfilSecretoAdapter(random: Random(3));
      adapter.start(_players());

      final readerView = adapter.viewFor('p1');
      final guesserView = adapter.viewFor('p2');
      expect(readerView['isReader'], isTrue);
      expect(readerView['answer'], isNotNull);
      expect(guesserView['isReader'], isFalse);
      expect(guesserView['answer'], isNull);
      expect(guesserView['canChooseClue'], isTrue);
      expect(guesserView['totalClues'], 20);
      expect(guesserView['availableClueNumbers'], hasLength(20));

      expect(
        adapter.handleAction('p1', {
          'kind': 'guess',
          'answer': 'qualquer coisa',
        }),
        isNotNull,
      );
      expect(
        adapter.handleAction('p1', {'kind': 'reveal_clue', 'number': 1}),
        isNotNull,
      );
    });

    test(
      'as pistas são escolhidas sem repetição e o turno passa após erro',
      () {
        final adapter = PerfilSecretoAdapter(random: Random(4));
        adapter.start(_players(count: 3));

        expect(adapter.viewFor('p2')['isMyTurn'], isTrue);
        expect(
          adapter.handleAction('p2', {'kind': 'reveal_clue', 'number': 7}),
          isNull,
        );
        expect(adapter.viewFor('p2')['canGuess'], isTrue);
        expect(adapter.viewFor('p3')['pendingClueNumber'], 7);
        expect(
          adapter.handleAction('p2', {'kind': 'reveal_clue', 'number': 7}),
          isNotNull,
        );
        expect(
          adapter.handleAction('p2', {
            'kind': 'guess',
            'answer': 'resposta errada um',
          }),
          isNull,
        );
        expect(adapter.viewFor('p3')['isMyTurn'], isTrue);
        expect(adapter.viewFor('p2')['isMyTurn'], isFalse);
        expect(
          adapter.handleAction('p3', {'kind': 'reveal_clue', 'number': 7}),
          isNotNull,
        );
        expect(
          adapter.handleAction('p3', {'kind': 'reveal_clue', 'number': 8}),
          isNull,
        );
        expect(
          adapter.handleAction('p3', {
            'kind': 'guess',
            'answer': 'resposta errada dois',
          }),
          isNull,
        );
        expect(adapter.viewFor('p2')['isMyTurn'], isTrue);
      },
    );

    test('vinte dicas dividem vinte pontos entre mediador e vencedor', () {
      const seed = 7;
      final expectedOrder = PerfilSecretoAdapter.cards.toList()
        ..shuffle(Random(seed));
      final adapter = PerfilSecretoAdapter(random: Random(seed));
      adapter.start(_players());

      for (var clue = 1; clue <= 5; clue++) {
        expect(
          adapter.handleAction('p2', {'kind': 'reveal_clue', 'number': clue}),
          isNull,
        );
        final guess = clue == 5
            ? expectedOrder.first.answer
            : 'palpite incorreto $clue';
        expect(
          adapter.handleAction('p2', {'kind': 'guess', 'answer': guess}),
          isNull,
        );
      }

      final view = adapter.viewFor('p2');
      expect(view['phase'], 'round_finished');
      expect(view['answer'], expectedOrder.first.answer);
      expect(view['roundWinnerName'], 'Bruno');
      expect(_score(view, 'p1'), 5);
      expect(_score(view, 'p2'), 15);
    });

    test('somente o anfitrião avança e o mediador muda a cada rodada', () {
      const seed = 11;
      final expectedOrder = PerfilSecretoAdapter.cards.toList()
        ..shuffle(Random(seed));
      final adapter = PerfilSecretoAdapter(random: Random(seed));
      adapter.start(_players());

      expect(
        adapter.handleAction('p2', {'kind': 'reveal_clue', 'number': 1}),
        isNull,
      );
      expect(
        adapter.handleAction('p2', {
          'kind': 'guess',
          'answer': expectedOrder.first.answer,
        }),
        isNull,
      );
      expect(adapter.handleAction('p2', {'kind': 'advance'}), isNotNull);
      expect(adapter.handleAction('p1', {'kind': 'advance'}), isNull);

      expect(adapter.viewFor('p2')['isReader'], isTrue);
      expect(adapter.viewFor('p1')['isMyTurn'], isTrue);
      expect(adapter.viewFor('p1')['answer'], isNull);
    });

    test('a partida termina depois de cada participante mediar uma carta', () {
      const seed = 13;
      final expectedOrder = PerfilSecretoAdapter.cards.toList()
        ..shuffle(Random(seed));
      final adapter = PerfilSecretoAdapter(random: Random(seed));
      adapter.start(_players());

      for (var round = 0; round < 2; round++) {
        final guesserId = round == 0 ? 'p2' : 'p1';
        final readerId = round == 0 ? 'p1' : 'p2';
        expect(
          adapter.handleAction(guesserId, {'kind': 'reveal_clue', 'number': 1}),
          isNull,
        );
        expect(
          adapter.handleAction(guesserId, {
            'kind': 'guess',
            'answer': expectedOrder[round].answer,
          }),
          isNull,
        );
        expect(adapter.handleAction('p1', {'kind': 'advance'}), isNull);
        if (round == 0) {
          expect(adapter.viewFor(readerId)['phase'], 'playing');
        }
      }

      expect(adapter.isFinished, isTrue);
      expect(adapter.viewFor('p2')['phase'], 'finished');
    });
  });
}
