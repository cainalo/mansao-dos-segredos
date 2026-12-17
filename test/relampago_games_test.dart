import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/drawing_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/group_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/relampago_cards.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> relampagoPlayers(int count) => [
  for (var index = 0; index < count; index++)
    RoomPlayer(
      id: 'p${index + 1}',
      name: 'Pessoa ${index + 1}',
      token: 'token-${index + 1}',
      isHost: index == 0,
      ready: true,
    ),
];

Map<String, int> scoreMap(Map<String, Object?> view) => {
  for (final entry in (view['scores'] as List).whereType<Map>())
    entry['name'] as String: entry['score'] as int,
};

void main() {
  group('Bancos Relâmpago', () {
    test('bancos grandes, sem palavra repetida e com categorias variadas', () {
      for (final bank in [mimicaBank, desenhoBank]) {
        expect(bank.length, greaterThanOrEqualTo(64));
        final words = bank.map((card) => normaliseGuess(card.word)).toSet();
        expect(words, hasLength(bank.length));
        expect(
          bank.map((card) => card.category).toSet().length,
          greaterThanOrEqualTo(6),
        );
        for (final card in bank) {
          expect(card.level, inInclusiveRange(1, 3));
          expect(card.performerTip, isNotEmpty);
        }
      }
    });

    test('baralho não repete carta nem categoria em rodadas seguidas', () {
      for (final bank in [mimicaBank, desenhoBank]) {
        final deck = shuffledRelampagoDeck(bank, Random(42));
        expect(deck.map((c) => c.word).toSet(), hasLength(bank.length));
        for (var i = 1; i < deck.length; i++) {
          expect(deck[i].category, isNot(deck[i - 1].category));
        }
      }
    });

    test('palpite aceita apelido, artigo, plural e falta de acento', () {
      final card = mimicaBank.firstWhere((c) => c.word.contains('pinguim'));
      expect(guessMatchesCard('pinguim', card), isTrue);
      expect(guessMatchesCard('O PINGUIM', card), isTrue);
      expect(guessMatchesCard('pinguins', card), isTrue);
      expect(guessMatchesCard('gelo', card), isFalse);
      final desenho = desenhoBank.firstWhere((c) => c.word == 'jacaré');
      expect(guessMatchesCard('jacare', desenho), isTrue);
      expect(guessMatchesCard('crocodilo', desenho), isTrue);
    });

    test('feedback quente/frio não entrega a resposta', () {
      final card = desenhoBank.firstWhere((c) => c.word == 'tartaruga');
      expect(guessFeedback('tartaruga marinha', card), 'perto');
      expect(guessFeedback('tartarugu', card), 'perto');
      expect(guessFeedback('avião', card), 'longe');
    });
  });

  group('Mímica Relâmpago refinada', () {
    test('acerto rápido vale 3 para quem adivinha e 2 para o ator', () {
      var now = DateTime(2026, 12, 17, 20);
      final game = MimicaRelampagoAdapter(random: Random(11), clock: () => now);
      game.start(relampagoPlayers(3));
      final word = game.viewFor('p1')['word'] as String;
      expect(game.viewFor('p2')['word'], isNull);
      expect(game.viewFor('p2')['tip'], isNull);
      expect(game.viewFor('p1')['tip'], isNotNull);
      expect(game.handleAction('p1', {'kind': 'iniciar_mimica'}), isNull);
      now = now.add(const Duration(seconds: 8));
      expect(game.viewFor('p2')['secondsLeft'], 52);
      expect(game.handleAction('p2', {'kind': 'chute', 'text': word}), isNull);
      final view = game.viewFor('p2');
      expect(view['phase'], 'reveal');
      expect(view['winnerPoints'], 3);
      expect(view['actorPoints'], 2);
      expect(scoreMap(view), {'Pessoa 1': 2, 'Pessoa 2': 3, 'Pessoa 3': 0});
      game.dispose();
    });

    test('acerto tardio vale 2 e ninguém acertar não pontua ninguém', () {
      var now = DateTime(2026, 12, 17, 20);
      final game = MimicaRelampagoAdapter(random: Random(5), clock: () => now);
      game.start(relampagoPlayers(2));
      final word = game.viewFor('p1')['word'] as String;
      game.handleAction('p1', {'kind': 'iniciar_mimica'});
      now = now.add(const Duration(seconds: 45));
      game.handleAction('p2', {'kind': 'chute', 'text': word});
      expect(game.viewFor('p2')['winnerPoints'], 2);

      // Segunda rodada: palpiteiro esgota as tentativas (3 com 2 pessoas).
      game.handleAction('p1', {'kind': 'continuar'});
      game.handleAction('p2', {'kind': 'continuar'});
      expect(game.viewFor('p2')['isActor'], isTrue);
      game.handleAction('p2', {'kind': 'iniciar_mimica'});
      for (final guess in ['mesa', 'cadeira', 'janela']) {
        expect(
          game.handleAction('p1', {'kind': 'chute', 'text': guess}),
          isNull,
        );
      }
      final view = game.viewFor('p1');
      expect(view['phase'], 'reveal');
      expect(view['winnerName'], isNull);
      expect(view['actorPoints'], 0);
      // Placar intacto: ator obscuro não ganha mais que ator descoberto.
      expect(scoreMap(view), {'Pessoa 1': 2, 'Pessoa 2': 2});
      game.dispose();
    });

    test('palpite repetido não gasta tentativa e ator não palpita', () {
      final game = MimicaRelampagoAdapter(random: Random(3));
      game.start(relampagoPlayers(4));
      game.handleAction('p1', {'kind': 'iniciar_mimica'});
      expect(
        game.handleAction('p1', {'kind': 'chute', 'text': 'algo'}),
        isNotNull,
      );
      expect(
        game.handleAction('p2', {'kind': 'chute', 'text': 'mesa'}),
        isNull,
      );
      expect(
        game.handleAction('p2', {'kind': 'chute', 'text': 'MESA'}),
        isNotNull,
      );
      expect(game.viewFor('p2')['myAttempts'], 1);
      expect(game.viewFor('p2')['attemptsPerPlayer'], 2);
      game.dispose();
    });

    test('troca de carta uma vez, desistência e avanço do anfitrião', () {
      final game = MimicaRelampagoAdapter(random: Random(9));
      game.start(relampagoPlayers(3));
      final firstWord = game.viewFor('p1')['word'];
      expect(game.handleAction('p2', {'kind': 'trocar_carta'}), isNotNull);
      expect(game.handleAction('p1', {'kind': 'trocar_carta'}), isNull);
      expect(game.viewFor('p1')['word'], isNot(firstWord));
      expect(game.handleAction('p1', {'kind': 'trocar_carta'}), isNotNull);
      game.handleAction('p1', {'kind': 'iniciar_mimica'});
      expect(game.handleAction('p3', {'kind': 'desistir'}), isNotNull);
      expect(game.handleAction('p1', {'kind': 'desistir'}), isNull);
      expect(game.viewFor('p2')['gaveUp'], isTrue);
      // Anfitrião avança sem esperar confirmação de todo mundo.
      expect(game.handleAction('p2', {'kind': 'forcar_continuar'}), isNotNull);
      expect(game.handleAction('p1', {'kind': 'forcar_continuar'}), isNull);
      expect(game.viewFor('p2')['isActor'], isTrue);
      expect(game.viewFor('p2')['phase'], 'acting');
      game.dispose();
    });

    test('tempo esgotado revela sem pontos e bloqueia palpite tardio', () {
      var now = DateTime(2026, 12, 17, 20);
      final game = MimicaRelampagoAdapter(random: Random(2), clock: () => now);
      game.start(relampagoPlayers(3));
      final word = game.viewFor('p1')['word'] as String;
      game.handleAction('p1', {'kind': 'iniciar_mimica'});
      now = now.add(const Duration(seconds: 61));
      final view = game.viewFor('p2');
      expect(view['phase'], 'reveal');
      expect(view['timedOut'], isTrue);
      expect(view['word'], word);
      expect(
        game.handleAction('p2', {'kind': 'chute', 'text': word}),
        isNotNull,
      );
      expect(scoreMap(view).values, everyElement(0));
      game.dispose();
    });

    test('rodadas: duas voltas até 6 pessoas, uma volta acima disso', () {
      expect(MimicaRelampagoAdapter.totalRoundsFor(2), 4);
      expect(MimicaRelampagoAdapter.totalRoundsFor(6), 12);
      expect(MimicaRelampagoAdapter.totalRoundsFor(12), 12);
      final game = MimicaRelampagoAdapter(random: Random(1));
      game.start(relampagoPlayers(2));
      expect(game.viewFor('p1')['totalRounds'], 4);
      game.dispose();
    });

    test('partida completa termina, só anfitrião reinicia e placar zera', () {
      final game = MimicaRelampagoAdapter(random: Random(7));
      game.start(relampagoPlayers(2));
      for (var round = 0; round < 4; round++) {
        final actor = round.isEven ? 'p1' : 'p2';
        final guesser = round.isEven ? 'p2' : 'p1';
        final word = game.viewFor(actor)['word'] as String;
        game.handleAction(actor, {'kind': 'iniciar_mimica'});
        game.handleAction(guesser, {'kind': 'chute', 'text': word});
        game.handleAction('p1', {'kind': 'continuar'});
        game.handleAction('p2', {'kind': 'continuar'});
      }
      expect(game.isFinished, isTrue);
      expect(game.handleAction('p2', {'kind': 'jogar_de_novo'}), isNotNull);
      expect(game.handleAction('p1', {'kind': 'jogar_de_novo'}), isNull);
      expect(game.viewFor('p1')['phase'], 'acting');
      expect(scoreMap(game.viewFor('p1')).values, everyElement(0));
      game.dispose();
    });
  });

  group('Desenho Relâmpago refinado', () {
    final strokes = [
      {
        'points': [
          [0.1, 0.1],
          [0.4, 0.5],
          [0.8, 0.6],
        ],
        'color': 0xFFE64A73,
        'width': 7.5,
      },
    ];

    test(
      'categoria visível a todos, palavra só ao desenhista, acerto rápido',
      () {
        var now = DateTime(2026, 12, 17, 20);
        final game = DesenhoRelampagoAdapter(
          random: Random(7),
          clock: () => now,
        );
        game.start(relampagoPlayers(3));
        final word = game.viewFor('p1')['word'] as String;
        expect(game.viewFor('p2')['word'], isNull);
        expect(game.viewFor('p2')['category'], game.viewFor('p1')['category']);
        expect(game.viewFor('p2')['strokes'], isEmpty);
        expect(
          game.handleAction('p1', {
            'kind': 'enviar_desenho',
            'strokes': strokes,
          }),
          isNull,
        );
        expect(game.viewFor('p2')['strokes'], isNotEmpty);
        now = now.add(const Duration(seconds: 10));
        expect(game.viewFor('p2')['secondsLeft'], 50);
        expect(
          game.handleAction('p2', {'kind': 'chute', 'text': word}),
          isNull,
        );
        final view = game.viewFor('p2');
        expect(view['winnerPoints'], 3);
        expect(view['drawerPoints'], 2);
        expect(scoreMap(view), {'Pessoa 1': 2, 'Pessoa 2': 3, 'Pessoa 3': 0});
        game.dispose();
      },
    );

    test(
      'troca de palavra, desistência do desenhista e avanço do anfitrião',
      () {
        final game = DesenhoRelampagoAdapter(random: Random(4));
        game.start(relampagoPlayers(3));
        final firstWord = game.viewFor('p1')['word'];
        expect(game.handleAction('p1', {'kind': 'trocar_carta'}), isNull);
        expect(game.viewFor('p1')['word'], isNot(firstWord));
        expect(game.handleAction('p1', {'kind': 'trocar_carta'}), isNotNull);
        expect(game.handleAction('p2', {'kind': 'desistir'}), isNotNull);
        expect(game.handleAction('p1', {'kind': 'desistir'}), isNull);
        expect(game.viewFor('p2')['phase'], 'reveal');
        expect(game.viewFor('p2')['word'], isNotNull);
        expect(game.handleAction('p1', {'kind': 'forcar_continuar'}), isNull);
        expect(game.viewFor('p2')['isDrawer'], isTrue);
        expect(game.viewFor('p2')['strokes'], isEmpty);
        game.dispose();
      },
    );

    test('ninguém acertar não pontua; repetido não gasta tentativa', () {
      final game = DesenhoRelampagoAdapter(random: Random(6));
      game.start(relampagoPlayers(2));
      game.handleAction('p1', {'kind': 'enviar_desenho', 'strokes': strokes});
      expect(
        game.handleAction('p2', {'kind': 'chute', 'text': 'mesa'}),
        isNull,
      );
      expect(
        game.handleAction('p2', {'kind': 'chute', 'text': 'mesa'}),
        isNotNull,
      );
      expect(game.viewFor('p2')['myAttempts'], 1);
      expect(game.viewFor('p2')['myLastFeedback'], isIn(['perto', 'longe']));
      game.handleAction('p2', {'kind': 'chute', 'text': 'cadeira'});
      game.handleAction('p2', {'kind': 'chute', 'text': 'janela'});
      final view = game.viewFor('p2');
      expect(view['phase'], 'reveal');
      expect(view['drawerPoints'], 0);
      expect(scoreMap(view).values, everyElement(0));
      game.dispose();
    });

    test('tempo esgotado nos palpites revela a palavra sem pontos', () {
      var now = DateTime(2026, 12, 17, 20);
      final game = DesenhoRelampagoAdapter(random: Random(8), clock: () => now);
      game.start(relampagoPlayers(4));
      game.handleAction('p1', {'kind': 'enviar_desenho', 'strokes': strokes});
      now = now.add(const Duration(minutes: 2));
      final view = game.viewFor('p3');
      expect(view['phase'], 'reveal');
      expect(view['timedOut'], isTrue);
      expect(view['word'], isNotNull);
      game.dispose();
    });

    test('rodadas e jogar de novo', () {
      expect(DesenhoRelampagoAdapter.totalRoundsFor(3), 6);
      expect(DesenhoRelampagoAdapter.totalRoundsFor(10), 10);
      final game = DesenhoRelampagoAdapter(random: Random(12));
      game.start(relampagoPlayers(2));
      for (var round = 0; round < 4; round++) {
        final drawer = round.isEven ? 'p1' : 'p2';
        final guesser = round.isEven ? 'p2' : 'p1';
        final word = game.viewFor(drawer)['word'] as String;
        game.handleAction(drawer, {
          'kind': 'enviar_desenho',
          'strokes': strokes,
        });
        game.handleAction(guesser, {'kind': 'chute', 'text': word});
        game.handleAction('p1', {'kind': 'continuar'});
        game.handleAction('p2', {'kind': 'continuar'});
      }
      expect(game.isFinished, isTrue);
      expect(game.handleAction('p1', {'kind': 'jogar_de_novo'}), isNull);
      expect(game.viewFor('p1')['phase'], 'drawing');
      expect(scoreMap(game.viewFor('p1')).values, everyElement(0));
      game.dispose();
    });
  });
}
