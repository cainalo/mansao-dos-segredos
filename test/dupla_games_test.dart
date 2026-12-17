import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/dupla_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> players() => [
  RoomPlayer(id: 'p1', name: 'Ana', token: 'a', isHost: true, ready: true),
  RoomPlayer(id: 'p2', name: 'Bia', token: 'b', ready: true),
];

void main() {
  group('Jogos para duas pessoas', () {
    test('Sintonia mantém respostas privadas até ambos responderem', () {
      final game = SintoniaAdapter();
      final pair = players();
      game.start(pair);

      final first = game.viewFor('p1');
      final second = game.viewFor('p2');
      expect(first['gameId'], 'sintonia');
      expect(first['partnerAnswer'], isNull);
      expect(second['partnerAnswer'], isNull);
      expect(
        game.handleAction('p1', {'kind': 'responder', 'choice': 1}),
        isNull,
      );
      expect(game.viewFor('p1')['phase'], 'answering');
      expect(game.viewFor('p2')['partnerAnswer'], isNull);
      expect(
        game.handleAction('p2', {'kind': 'responder', 'choice': 1}),
        isNull,
      );
      expect(game.viewFor('p1')['phase'], 'reveal');
      expect(game.viewFor('p1')['partnerAnswer'], 1);
      expect(game.viewFor('p1')['matches'], 1);
      expect(game.handleAction('p1', {'kind': 'continuar'}), isNull);
      expect(game.viewFor('p1')['phase'], 'reveal');
      expect(game.handleAction('p2', {'kind': 'continuar'}), isNull);
      expect(game.viewFor('p1')['phase'], 'answering');
      expect(game.viewFor('p1')['round'], 2);
    });

    test('Duelo de Pistas alterna quem dá a palavra e quem adivinha', () {
      final game = DueloPistasAdapter();
      final pair = players();
      game.start(pair);

      final secret = game.viewFor('p1')['word'] as String;
      expect(game.viewFor('p2')['word'], isNull);
      expect(
        game.handleAction('p1', {
          'kind': 'pista',
          'text': 'Uma dica bem criativa',
        }),
        isNull,
      );
      expect(game.viewFor('p2')['clue'], 'Uma dica bem criativa');
      expect(game.viewFor('p2')['word'], isNull);
      expect(
        game.handleAction('p2', {'kind': 'chute', 'text': secret}),
        isNull,
      );
      expect(game.viewFor('p1')['phase'], 'reveal');
      expect(game.viewFor('p2')['roundResult'], 'correct');
      expect(game.viewFor('p2')['myScore'], 3);
      expect(game.viewFor('p2')['partnerScore'], 2);
      expect(game.handleAction('p1', {'kind': 'continuar'}), isNull);
      expect(game.handleAction('p2', {'kind': 'continuar'}), isNull);
      expect(game.viewFor('p1')['round'], 2);
      expect(game.viewFor('p2')['isClueGiver'], isTrue);
      expect(game.viewFor('p1')['isClueGiver'], isFalse);
      expect(game.viewFor('p1')['word'], isNull);
    });

    test('sala de Sintonia aceita grupos de até oito pessoas', () {
      final room = Room(
        code: 'ABCD',
        hostName: 'Ana',
        adapter: SintoniaAdapter(),
      );
      expect(room.join(name: 'Bia', code: 'ABCD').ok, isTrue);
      final third = room.join(name: 'Caio', code: 'ABCD');
      expect(third.ok, isTrue);
      for (var index = 4; index <= 8; index++) {
        expect(room.join(name: 'Pessoa $index', code: 'ABCD').ok, isTrue);
      }
      expect(room.join(name: 'Pessoa 9', code: 'ABCD').errorCode, 'sala_cheia');
      expect(room.lobbyJson()['maxPlayers'], 8);
    });
  });
}
