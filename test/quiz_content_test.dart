import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/quiz_content.dart';

void main() {
  group('Banco de perguntas do quiz', () {
    test('toda pergunta tem 4 alternativas distintas e resposta válida', () {
      var total = 0;
      for (final entry in quizBank.entries) {
        expect(
          entry.value.length,
          greaterThanOrEqualTo(8),
          reason: 'categoria ${entry.key} curta demais para o modo solo',
        );
        for (final question in entry.value) {
          total++;
          expect(question.options, hasLength(4), reason: question.prompt);
          expect(
            question.options.toSet(),
            hasLength(4),
            reason: 'alternativas repetidas em: ${question.prompt}',
          );
          expect(question.answer, inInclusiveRange(0, 3));
          expect(question.prompt.trim(), isNotEmpty);
          expect(question.fact.trim(), isNotEmpty);
          expect(question.difficulty, inInclusiveRange(1, 3));
          expect(question.basePoints, 100 + (question.difficulty - 1) * 25);
        }
      }
      expect(total, greaterThanOrEqualTo(110));
    });

    test('nenhuma pergunta se repete no banco', () {
      final prompts = [
        for (final questions in quizBank.values)
          for (final question in questions) question.prompt,
      ];
      expect(prompts.toSet(), hasLength(prompts.length));
    });

    test('há perguntas de aquecimento e de final de programa', () {
      final difficulties = [
        for (final questions in quizBank.values)
          for (final question in questions) question.difficulty,
      ];
      expect(
        difficulties.where((d) => d == 1).length,
        greaterThanOrEqualTo(20),
      );
      expect(difficulties.where((d) => d == 3).length, greaterThanOrEqualTo(5));
    });
  });

  group('Baralho da partida', () {
    test('não repete pergunta, espalha categorias e sobe a dificuldade', () {
      final deck = buildQuizDeck(count: 10, random: Random(7));
      expect(deck, hasLength(10));
      expect(deck.map((entry) => entry.question.prompt).toSet(), hasLength(10));
      expect(
        deck.map((entry) => entry.category).toSet().length,
        greaterThanOrEqualTo(7),
      );
      final difficulties = [
        for (final entry in deck) entry.question.difficulty,
      ];
      final sorted = [...difficulties]..sort();
      expect(difficulties, sorted);
      expect(difficulties.first, 1);
      expect(difficulties.last, 3);
    });

    test('alternativas embaralhadas mantêm a resposta certa', () {
      final original = quizBank['Brasil']!.first;
      for (var seed = 0; seed < 20; seed++) {
        final shuffled = original.shuffled(Random(seed));
        expect(shuffled.correctOption, original.correctOption);
        expect(shuffled.options.toSet(), original.options.toSet());
      }
      // No baralho, a letra da resposta certa varia entre partidas.
      final letters = <int>{};
      for (var seed = 0; seed < 30; seed++) {
        final deck = buildQuizDeck(count: 10, random: Random(seed));
        letters.addAll(deck.map((entry) => entry.question.answer));
      }
      expect(letters, {0, 1, 2, 3});
    });

    test('baralho de categoria única serve ao modo solo', () {
      final deck = buildQuizDeck(
        count: 8,
        random: Random(3),
        category: 'Brasil',
      );
      expect(deck, hasLength(8));
      expect(deck.every((entry) => entry.category == 'Brasil'), isTrue);
    });
  });
}
