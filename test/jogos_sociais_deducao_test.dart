import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/board_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/dupla_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/party_adapters.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> _players(int count) => [
  for (var i = 0; i < count; i++)
    RoomPlayer(
      id: 'p${i + 1}',
      name: 'Jogador ${i + 1}',
      token: 't${i + 1}',
      isHost: i == 0,
      ready: true,
    ),
];

void main() {
  group('Sintonia — justiça e sigilo', () {
    test('partnerName é o nome, não o id', () {
      final game = SintoniaAdapter(random: Random(1));
      game.start(_players(2));
      expect(game.viewFor('p1')['partnerName'], 'Jogador 2');
    });

    test('trio pontua mais que par e conta como sintonia', () {
      final game = SintoniaAdapter(random: Random(2));
      game.start(_players(4));
      for (final entry in const [('p1', 0), ('p2', 0), ('p3', 0), ('p4', 1)]) {
        expect(
          game.handleAction(entry.$1, {
            'kind': 'responder',
            'choice': entry.$2,
          }),
          isNull,
        );
      }
      final view = game.viewFor('p1');
      expect(view['largestGroup'], 3);
      expect(view['matches'], 1);
      expect(view['myScore'], 2);
      expect(game.viewFor('p4')['myScore'], 0);
    });

    test('par isolado em grupo grande pontua, mas não é sintonia coletiva', () {
      final game = SintoniaAdapter(random: Random(3));
      game.start(_players(8));
      const answers = [0, 0, 1, 1, 2, 2, 3, 3];
      for (var i = 0; i < 8; i++) {
        expect(
          game.handleAction('p${i + 1}', {
            'kind': 'responder',
            'choice': answers[i],
          }),
          isNull,
        );
      }
      final view = game.viewFor('p1');
      expect(view['largestGroup'], 2);
      expect(view['matches'], 0);
      expect(view['myScore'], 1);
    });

    test('perguntas sorteadas não repetem na mesma partida', () {
      final game = SintoniaAdapter(random: Random(4));
      final players = _players(2);
      game.start(players);
      final prompts = <String>{};
      for (var round = 0; round < SintoniaAdapter.totalRounds; round++) {
        prompts.add(game.viewFor('p1')['prompt'] as String);
        for (final player in players) {
          game.handleAction(player.id, {'kind': 'responder', 'choice': 0});
        }
        for (final player in players) {
          game.handleAction(player.id, {'kind': 'continuar'});
        }
      }
      expect(prompts, hasLength(SintoniaAdapter.totalRounds));
      expect(game.viewFor('p1')['level'], isNotNull);
    });
  });

  group('Duelo de Pistas — justiça e sigilo', () {
    test('rodadas são múltiplas do grupo: todos dão pista igual', () {
      for (final (count, rounds) in const [
        (2, 6),
        (3, 6),
        (4, 8),
        (5, 10),
        (7, 7),
        (8, 8),
      ]) {
        final game = DueloPistasAdapter(random: Random(count));
        game.start(_players(count));
        expect(
          game.viewFor('p1')['totalRounds'],
          rounds,
          reason: '$count jogadores',
        );
      }
    });

    test('pista não pode conter a palavra nem pedaço dela', () {
      final game = DueloPistasAdapter(random: Random(5));
      game.start(_players(2));
      final secret = game.viewFor('p1')['word'] as String;
      expect(
        game.handleAction('p1', {
          'kind': 'pista',
          'text': 'É $secret, certeza',
        }),
        isNotNull,
      );
      expect(game.viewFor('p2')['phase'], 'clue');
    });

    test('palpite repetido não gasta tentativa; artigo não custa o acerto', () {
      final game = DueloPistasAdapter(random: Random(6));
      game.start(_players(2));
      final secret = game.viewFor('p1')['word'] as String;
      expect(
        game.handleAction('p1', {'kind': 'pista', 'text': 'Pista boa'}),
        isNull,
      );
      expect(
        game.handleAction('p2', {'kind': 'chute', 'text': 'erro'}),
        isNull,
      );
      expect(
        game.handleAction('p2', {'kind': 'chute', 'text': 'Erro'}),
        isNotNull,
      );
      expect(game.viewFor('p2')['attemptsLeft'], 2);
      expect(
        game.handleAction('p2', {'kind': 'chute', 'text': 'o $secret'}),
        isNull,
      );
      expect(game.viewFor('p2')['roundResult'], 'correct');
      // Acertou na segunda tentativa: 2 pontos; quem deu a pista: 2.
      expect(game.viewFor('p2')['myScore'], 2);
      expect(game.viewFor('p1')['myScore'], 2);
    });
  });

  group('Infiltrado — blefe justo', () {
    test('pistas ficam secretas até todos enviarem', () {
      final game = InfiltradoAdapter(random: Random(7));
      final players = _players(5);
      game.start(players);
      expect(game.viewFor('p1')['category'], isNotEmpty);
      expect(
        game.handleAction('p1', {'kind': 'clue', 'text': 'pista discreta'}),
        isNull,
      );
      final view = game.viewFor('p2');
      expect(view['clues'], isEmpty);
      expect(view['cluesSubmitted'], 1);
      for (final player in (view['players'] as List).whereType<Map>()) {
        expect(player.containsKey('clue'), isFalse);
      }
      for (final player in players.skip(1)) {
        expect(
          game.handleAction(player.id, {'kind': 'clue', 'text': 'outra pista'}),
          isNull,
        );
      }
      expect(game.viewFor('p2')['phase'], 'votes');
      expect((game.viewFor('p2')['clues'] as List), hasLength(5));
    });

    test('pista longa ou com a própria palavra é recusada', () {
      final game = InfiltradoAdapter(random: Random(8));
      game.start(_players(4));
      final word = game.viewFor('p1')['word'] as String;
      expect(
        game.handleAction('p1', {
          'kind': 'clue',
          'text': 'uma pista bem longa demais',
        }),
        isNotNull,
      );
      expect(
        game.handleAction('p1', {'kind': 'clue', 'text': 'lembra $word'}),
        isNotNull,
      );
      expect(game.viewFor('p1')['canSubmitClue'], isTrue);
    });

    test('apuração da votação é pública, sem revelar quem votou em quem', () {
      final game = InfiltradoAdapter(random: Random(9));
      final players = _players(4);
      game.start(players);
      for (final player in players) {
        game.handleAction(player.id, {'kind': 'clue', 'text': 'pista curta'});
      }
      // Todos votam em p2 (menos p2, que vota em p1): p2 sai.
      for (final player in players) {
        game.handleAction(player.id, {
          'kind': 'vote',
          'targetId': player.id == 'p2' ? 'p1' : 'p2',
        });
      }
      final tally = (game.viewFor('p1')['lastVoteTally'] as List)
          .whereType<Map>()
          .toList();
      expect(tally.first['name'], 'Jogador 2');
      expect(tally.first['votes'], 3);
    });
  });

  group('Perfil Secreto — dedução justa', () {
    test('número da pista não entrega a dificuldade: ordem embaralhada', () {
      // Em pelo menos algumas partidas, a pista nº 20 não é a que diz a
      // resposta (última pista autoral da carta).
      var shuffled = 0;
      for (var seed = 0; seed < 12; seed++) {
        final expectedDeck = PerfilSecretoAdapter.cards.toList()
          ..shuffle(Random(seed));
        final game = PerfilSecretoAdapter(random: Random(seed));
        game.start(_players(2));
        expect(game.viewFor('p2')['theme'], isNull);
        game.handleAction('p2', {'kind': 'reveal_clue', 'number': 20});
        final text = game.viewFor('p2')['pendingClueText'] as String;
        if (text != expectedDeck.first.clues.last) shuffled++;
      }
      expect(shuffled, greaterThan(6));
    });

    test('palpite repetido não consome a vez e fica no histórico', () {
      final game = PerfilSecretoAdapter(random: Random(10));
      game.start(_players(3));
      game.handleAction('p2', {'kind': 'reveal_clue', 'number': 1});
      expect(
        game.handleAction('p2', {'kind': 'guess', 'answer': 'palpite errado'}),
        isNull,
      );
      game.handleAction('p3', {'kind': 'reveal_clue', 'number': 2});
      expect(
        game.handleAction('p3', {'kind': 'guess', 'answer': 'Palpite Errado'}),
        isNotNull,
      );
      // A vez continua com p3, que pode tentar outra coisa.
      expect(game.viewFor('p3')['canGuess'], isTrue);
      expect((game.viewFor('p3')['guessLog'] as List), hasLength(1));
    });

    test('jogar de novo pelo anfitrião e vencedores no fim', () {
      const seed = 11;
      final expectedDeck = PerfilSecretoAdapter.cards.toList()
        ..shuffle(Random(seed));
      final game = PerfilSecretoAdapter(random: Random(seed));
      game.start(_players(2));
      for (var round = 0; round < 2; round++) {
        final guesser = round == 0 ? 'p2' : 'p1';
        game.handleAction(guesser, {'kind': 'reveal_clue', 'number': 1});
        game.handleAction(guesser, {
          'kind': 'guess',
          'answer': 'a ${expectedDeck[round].answer}',
        });
        game.handleAction('p1', {'kind': 'advance'});
      }
      expect(game.isFinished, isTrue);
      expect(game.viewFor('p1')['winnerNames'], isNotEmpty);
      expect(game.handleAction('p2', {'kind': 'jogar_de_novo'}), isNotNull);
      expect(game.handleAction('p1', {'kind': 'jogar_de_novo'}), isNull);
      expect(game.isFinished, isFalse);
      expect(game.viewFor('p1')['round'], 1);
      expect(game.viewFor('p2')['answer'], isNull);
    });
  });
}
