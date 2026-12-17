import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/word_content.dart';
import 'package:mansao_dos_segredos/multiplayer/board_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> _players() => [
  RoomPlayer(id: 'p1', name: 'Ana', token: 't1', isHost: true, ready: true),
  RoomPlayer(id: 'p2', name: 'Bruno', token: 't2', ready: true),
];

WordPuzzle _puzzleForSeed(int seed) {
  final pool = ForcaCooperativaAdapter.cooperativePool;
  return pool[Random(seed).nextInt(pool.length)];
}

void main() {
  group('Forca Cooperativa', () {
    test('sorteia palavra de tamanho justo e alterna os participantes', () {
      const seed = 3;
      final puzzle = _puzzleForSeed(seed);
      expect(puzzle.word.length, inInclusiveRange(5, 12));
      final adapter = ForcaCooperativaAdapter(random: Random(seed));
      adapter.start(_players());

      final initial = adapter.viewFor('p1');
      expect(initial['answer'], isNull);
      expect(initial['wordLength'], puzzle.word.length);
      expect(initial['currentPlayerName'], 'Ana');
      expect(initial['round'], 1);

      final letter = puzzle.word.split('').first;
      expect(
        adapter.handleAction('p1', {'kind': 'guess', 'letter': letter}),
        isNull,
      );
      final after = adapter.viewFor('p2');
      expect(after['currentPlayerName'], 'Bruno');
      expect(after['answer'], isNull);
      expect((after['maskedWord'] as List).contains(letter), isTrue);
    });

    test('não aceita letras repetidas ou entradas inválidas', () {
      const seed = 7;
      final puzzle = _puzzleForSeed(seed);
      final adapter = ForcaCooperativaAdapter(random: Random(seed));
      adapter.start(_players());

      final letter = puzzle.word.split('').first;
      expect(
        adapter.handleAction('p1', {'kind': 'guess', 'letter': letter}),
        isNull,
      );
      expect(
        adapter.handleAction('p2', {'kind': 'guess', 'letter': letter}),
        isNotNull,
      );
      expect(
        adapter.handleAction('p2', {'kind': 'guess', 'letter': '12'}),
        isNotNull,
      );
      expect(
        adapter.handleAction('p2', {'kind': 'guess', 'letter': 'á'}),
        isNotNull,
      );
    });

    test('a equipe conclui a palavra e encerra a rodada', () {
      const seed = 11;
      final puzzle = _puzzleForSeed(seed);
      final adapter = ForcaCooperativaAdapter(random: Random(seed));
      adapter.start(_players());

      var current = 'p1';
      for (final letter in puzzle.word.split('').toSet()) {
        expect(
          adapter.handleAction(current, {'kind': 'guess', 'letter': letter}),
          isNull,
        );
        if (adapter.isFinished) break;
        current = current == 'p1' ? 'p2' : 'p1';
      }

      expect(adapter.isFinished, isTrue);
      expect(adapter.viewFor('p1')['won'], isTrue);
      expect(adapter.viewFor('p2')['answer'], puzzle.word);
    });

    test('arriscar a palavra inteira acerta com bônus e erra custando duas tentativas', () {
      const seed = 5;
      final puzzle = _puzzleForSeed(seed);
      final adapter = ForcaCooperativaAdapter(random: Random(seed));
      adapter.start(_players());

      // Chute de tamanho errado não gasta tentativa.
      expect(
        adapter.handleAction('p1', {'kind': 'guess_word', 'text': 'OI'}),
        isNotNull,
      );
      expect(adapter.viewFor('p1')['mistakes'], 0);

      // Chute errado do tamanho certo custa duas tentativas e passa a vez.
      final wrong = puzzle.word == 'AAAAA' ? 'BBBBB' : 'A' * puzzle.word.length;
      expect(
        adapter.handleAction('p1', {'kind': 'guess_word', 'text': wrong}),
        isNull,
      );
      expect(adapter.viewFor('p2')['mistakes'], 2);
      expect(adapter.viewFor('p2')['currentPlayerName'], 'Bruno');

      // Acerto fecha a rodada, aceitando caixa baixa e acentos.
      expect(
        adapter.handleAction('p2', {
          'kind': 'guess_word',
          'text': puzzle.word.toLowerCase(),
        }),
        isNull,
      );
      expect(adapter.isFinished, isTrue);
      expect(adapter.viewFor('p1')['won'], isTrue);
      final players = adapter.viewFor('p2')['players'] as List;
      final bruno =
          players.firstWhere((player) => (player as Map)['id'] == 'p2') as Map;
      expect(bruno['score'] as int, greaterThan(0));
    });

    test(
      'anfitrião começa nova rodada sem repetir a palavra e girando quem abre',
      () {
        const seed = 9;
        final puzzle = _puzzleForSeed(seed);
        final adapter = ForcaCooperativaAdapter(random: Random(seed));
        adapter.start(_players());

        // Não pode reiniciar no meio da rodada nem sendo convidado.
        expect(
          adapter.handleAction('p1', {'kind': 'jogar_de_novo'}),
          isNotNull,
        );

        expect(
          adapter.handleAction('p1', {
            'kind': 'guess_word',
            'text': puzzle.word,
          }),
          isNull,
        );
        expect(adapter.isFinished, isTrue);
        expect(
          adapter.handleAction('p2', {'kind': 'jogar_de_novo'}),
          isNotNull,
        );
        expect(adapter.handleAction('p1', {'kind': 'jogar_de_novo'}), isNull);

        final view = adapter.viewFor('p1');
        expect(view['round'], 2);
        expect(view['phase'], 'playing');
        expect(view['answer'], isNull);
        expect(view['currentPlayerName'], 'Bruno');
        expect(view['mistakes'], 0);
        // O placar acumula entre rodadas.
        final players = view['players'] as List;
        final ana = players.firstWhere(
          (player) => (player as Map)['id'] == 'p1',
        ) as Map;
        expect(ana['score'] as int, greaterThan(0));
      },
    );
  });
}
