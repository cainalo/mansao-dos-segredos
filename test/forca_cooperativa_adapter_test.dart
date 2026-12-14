import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/word_content.dart';
import 'package:mansao_dos_segredos/multiplayer/board_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> _players() => [
  RoomPlayer(id: 'p1', name: 'Ana', token: 't1', isHost: true, ready: true),
  RoomPlayer(id: 'p2', name: 'Bruno', token: 't2', ready: true),
];

void main() {
  group('Forca Cooperativa', () {
    test('revela letras sem expor a palavra e alterna os participantes', () {
      const seed = 3;
      final puzzle = wordBank[Random(seed).nextInt(wordBank.length)];
      final adapter = ForcaCooperativaAdapter(random: Random(seed));
      adapter.start(_players());

      final initial = adapter.viewFor('p1');
      expect(initial['answer'], isNull);
      expect(initial['wordLength'], puzzle.word.length);
      expect(initial['currentPlayerName'], 'Ana');

      final letter = puzzle.word.split('').first;
      expect(adapter.handleAction('p1', {'kind': 'guess', 'letter': letter}), isNull);
      final after = adapter.viewFor('p2');
      expect(after['currentPlayerName'], 'Bruno');
      expect(after['answer'], isNull);
      expect((after['maskedWord'] as List).contains(letter), isTrue);
    });

    test('não aceita letras repetidas ou entradas inválidas', () {
      const seed = 7;
      final puzzle = wordBank[Random(seed).nextInt(wordBank.length)];
      final adapter = ForcaCooperativaAdapter(random: Random(seed));
      adapter.start(_players());

      final letter = puzzle.word.split('').first;
      expect(adapter.handleAction('p1', {'kind': 'guess', 'letter': letter}), isNull);
      expect(adapter.handleAction('p2', {'kind': 'guess', 'letter': letter}), isNotNull);
      expect(adapter.handleAction('p2', {'kind': 'guess', 'letter': '12'}), isNotNull);
      expect(adapter.handleAction('p2', {'kind': 'guess', 'letter': 'á'}), isNotNull);
    });

    test('a equipe conclui a palavra e encerra a rodada', () {
      const seed = 11;
      final puzzle = wordBank[Random(seed).nextInt(wordBank.length)];
      final adapter = ForcaCooperativaAdapter(random: Random(seed));
      adapter.start(_players());

      var current = 'p1';
      for (final letter in puzzle.word.split('').toSet()) {
        expect(adapter.handleAction(current, {'kind': 'guess', 'letter': letter}), isNull);
        if (adapter.isFinished) break;
        current = current == 'p1' ? 'p2' : 'p1';
      }

      expect(adapter.isFinished, isTrue);
      expect(adapter.viewFor('p1')['won'], isTrue);
      expect(adapter.viewFor('p2')['answer'], puzzle.word);
    });
  });
}
