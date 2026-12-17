import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/dupla_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> partyPlayers(int count) => [
  for (var i = 0; i < count; i++)
    RoomPlayer(
      id: 'p${i + 1}',
      name: 'Jogador ${i + 1}',
      token: 'token-${i + 1}',
      isHost: i == 0,
      ready: true,
    ),
];

void main() {
  group('Sintonia em grupo', () {
    test('com quatro pessoas mantém todas as respostas privadas e pontua quem combina', () {
      final game = SintoniaAdapter();
      final players = partyPlayers(4);
      game.start(players);

      expect(game.viewFor('p1')['phase'], 'answering');
      expect(game.viewFor('p1').containsKey('allAnswers'), isTrue);
      expect(game.viewFor('p1')['allAnswers'], isEmpty);

      for (final entry in const [('p1', 0), ('p2', 0), ('p3', 1), ('p4', 1)]) {
        expect(
          game.handleAction(entry.$1, {
            'kind': 'responder',
            'choice': entry.$2,
          }),
          isNull,
        );
      }

      final reveal = game.viewFor('p1');
      expect(reveal['phase'], 'reveal');
      expect(reveal['matchedPlayers'], 4);
      expect((reveal['allAnswers'] as List), hasLength(4));
      expect(reveal['myScore'], 1);
      expect(game.viewFor('p3')['myScore'], 1);

      for (final player in players.take(3)) {
        expect(game.handleAction(player.id, {'kind': 'continuar'}), isNull);
      }
      expect(game.viewFor('p1')['phase'], 'reveal');
      expect(game.handleAction('p4', {'kind': 'continuar'}), isNull);
      expect(game.viewFor('p1')['round'], 2);
      expect(game.viewFor('p1')['phase'], 'answering');
    });

    test('limita a sala a oito participantes', () {
      final room = Room(
        code: 'SINT',
        hostName: 'Host',
        adapter: SintoniaAdapter(),
        maxPlayers: 8,
      );
      for (var i = 2; i <= 8; i++) {
        expect(room.join(name: 'Jogador $i', code: 'SINT').ok, isTrue);
      }
      expect(room.join(name: 'Extra', code: 'SINT').errorCode, 'sala_cheia');
      expect(room.lobbyJson()['maxPlayers'], 8);
    });
  });

  group('Duelo de Pistas em grupo', () {
    test('todos menos o autor podem tentar, com três chances individuais e rotação', () {
      final game = DueloPistasAdapter();
      final players = partyPlayers(4);
      game.start(players);

      final secret = game.viewFor('p1')['word'] as String;
      expect(game.viewFor('p2')['word'], isNull);
      expect(game.viewFor('p3')['word'], isNull);
      expect(game.viewFor('p4')['word'], isNull);

      expect(
        game.handleAction('p1', {
          'kind': 'pista',
          'text': 'Pista criativa para o grupo',
        }),
        isNull,
      );
      for (final guess in ['erro um', 'erro dois', 'erro tres']) {
        expect(
          game.handleAction('p2', {'kind': 'chute', 'text': guess}),
          isNull,
        );
      }
      expect(game.viewFor('p3')['phase'], 'guess');
      expect(
        game.handleAction('p2', {'kind': 'chute', 'text': 'quarta tentativa'}),
        isNotNull,
      );
      expect(
        game.handleAction('p3', {'kind': 'chute', 'text': 'palpite errado'}),
        isNull,
      );
      expect(
        game.handleAction('p4', {'kind': 'chute', 'text': secret}),
        isNull,
      );
      // A rodada não é corrida: p3 ainda tem tentativas e continua jogando.
      expect(game.viewFor('p3')['phase'], 'guess');
      expect(
        game.handleAction('p3', {'kind': 'chute', 'text': 'outro erro'}),
        isNull,
      );
      expect(
        game.handleAction('p3', {'kind': 'chute', 'text': 'mais um erro'}),
        isNull,
      );
      expect(game.viewFor('p2')['phase'], 'reveal');
      expect(game.viewFor('p4')['winnerName'], 'Jogador 4');
      expect(game.viewFor('p4')['myScore'], 3);
      expect(game.viewFor('p1')['myScore'], 2);

      for (final player in players) {
        expect(game.handleAction(player.id, {'kind': 'continuar'}), isNull);
      }
      expect(game.viewFor('p2')['round'], 2);
      expect(game.viewFor('p2')['isClueGiver'], isTrue);
    });
  });
}
