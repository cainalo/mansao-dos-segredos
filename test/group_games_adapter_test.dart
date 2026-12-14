import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/drawing_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/group_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> groupPlayers(int count) => [
  for (var index = 0; index < count; index++)
    RoomPlayer(
      id: 'p${index + 1}',
      name: 'Pessoa ${index + 1}',
      token: 'token-${index + 1}',
      isHost: index == 0,
      ready: true,
    ),
];

void main() {
  group('Quiz em Equipe', () {
    test('divide participantes em duas equipes e só revela após todos ou equipes pontuarem', () {
      final game = QuizEmEquipeAdapter(random: Random(9));
      final players = groupPlayers(4);
      game.start(players);

      expect(game.viewFor('p1')['team'], 'Equipe Sol');
      expect(game.viewFor('p2')['team'], 'Equipe Lua');
      expect(game.viewFor('p1')['correctAnswer'], isNull);

      for (final player in players) {
        expect(game.handleAction(player.id, {'kind': 'responder', 'choice': 0}), isNull);
      }

      final reveal = game.viewFor('p1');
      expect(reveal['phase'], 'reveal');
      expect(reveal['correctAnswer'], isA<int>());
      expect(reveal['answers'], hasLength(4));
      expect(reveal['sunScore'], anyOf(0, 1));
      expect(reveal['moonScore'], anyOf(0, 1));
    });

    test('bloqueia uma segunda resposta e só reinicia após o fim', () {
      final game = QuizEmEquipeAdapter(random: Random(3));
      game.start(groupPlayers(2));
      expect(game.handleAction('p1', {'kind': 'responder', 'choice': 0}), isNull);
      expect(game.handleAction('p1', {'kind': 'responder', 'choice': 1}), isNotNull);
      expect(game.handleAction('p1', {'kind': 'jogar_de_novo'}), isNotNull);
    });
  });

  group('Mímica Relâmpago', () {
    test('mantém palavra privada, aceita vários palpites e alterna o ator', () {
      final game = MimicaRelampagoAdapter(random: Random(11));
      game.start(groupPlayers(3));
      final actorView = game.viewFor('p1');
      final word = actorView['word'] as String;
      expect(game.viewFor('p2')['word'], isNull);
      expect(game.viewFor('p3')['word'], isNull);

      expect(game.handleAction('p1', {'kind': 'iniciar_mimica'}), isNull);
      expect(game.viewFor('p2')['canGuess'], isTrue);
      expect(game.handleAction('p2', {'kind': 'chute', 'text': word}), isNull);
      expect(game.viewFor('p2')['phase'], 'reveal');
      expect(game.viewFor('p2')['winnerName'], 'Pessoa 2');
      expect(game.viewFor('p2')['word'], word);

      for (final id in ['p1', 'p2', 'p3']) {
        expect(game.handleAction(id, {'kind': 'continuar'}), isNull);
      }
      expect(game.viewFor('p2')['isActor'], isTrue);
      expect(game.viewFor('p2')['word'], isNotNull);
    });
  });

  group('Stop da Turma', () {
    test('preserva os rascunhos do grupo quando a primeira pessoa aperta STOP', () {
      final game = StopDaTurmaAdapter(random: Random(1));
      game.start(groupPlayers(3));
      final letter = game.viewFor('p1')['letter'] as String;
      Map<String, String> answers(String suffix) => {
        'Nome': '${letter}ana$suffix',
        'Cidade': '${letter}cidade$suffix',
        'Animal': '${letter}animal$suffix',
        'Comida': '${letter}comida$suffix',
        'Objeto': '${letter}objeto$suffix',
      };

      expect(game.handleAction('p2', {'kind': 'rascunho', 'answers': answers('b')}), isNull);
      expect(game.handleAction('p3', {'kind': 'rascunho', 'answers': answers('c')}), isNull);
      expect(game.handleAction('p1', {'kind': 'parar', 'answers': answers('a')}), isNull);

      final reveal = game.viewFor('p2');
      expect(reveal['phase'], 'reveal');
      final submissions = (reveal['submissions'] as List).whereType<Map>().toList();
      expect(submissions, hasLength(3));
      expect((submissions[1]['answers'] as Map)['Cidade'], answers('b')['Cidade']);
      expect((submissions[2]['answers'] as Map)['Objeto'], answers('c')['Objeto']);
      expect(game.handleAction('p2', {'kind': 'rascunho', 'answers': answers('x')}), isNotNull);
    });

    test('não permite STOP com categoria vazia', () {
      final game = StopDaTurmaAdapter(random: Random(2));
      game.start(groupPlayers(2));
      expect(game.handleAction('p1', {'kind': 'parar', 'answers': {'Nome': 'Ana'}}), isNotNull);
    });
  });

  group('Desenho Relâmpago', () {
    test('mostra palavra só ao desenhista e revela desenho ao grupo após envio', () {
      final game = DesenhoRelampagoAdapter(random: Random(7));
      game.start(groupPlayers(3));
      final word = game.viewFor('p1')['word'] as String;
      expect(game.viewFor('p2')['word'], isNull);
      final strokes = [
        {'points': [[0.1, 0.1], [0.4, 0.5], [0.8, 0.6]], 'color': 0xFFE64A73, 'width': 7.5},
      ];
      expect(game.handleAction('p1', {'kind': 'enviar_desenho', 'strokes': strokes}), isNull);
      expect(game.viewFor('p2')['strokes'], isNotEmpty);
      final sharedStroke = (game.viewFor('p2')['strokes'] as List).first as Map;
      expect(sharedStroke['color'], 0xFFE64A73);
      expect(sharedStroke['width'], 7.5);
      expect(game.viewFor('p2')['word'], isNull);
      expect(game.handleAction('p2', {'kind': 'chute', 'text': word}), isNull);
      expect(game.viewFor('p2')['phase'], 'reveal');
      expect(game.viewFor('p2')['winnerName'], 'Pessoa 2');

      for (final id in ['p1', 'p2', 'p3']) {
        expect(game.handleAction(id, {'kind': 'continuar'}), isNull);
      }
      expect(game.viewFor('p2')['isDrawer'], isTrue);
    });
  });

  group('Telefone Desenhado', () {
    test('alterna frase, desenho e interpretação e mantém etapas privadas até o fim', () {
      final game = TelefoneDesenhadoAdapter();
      game.start(groupPlayers(3));
      expect(game.viewFor('p1')['phase'], 'write');
      expect(game.viewFor('p2')['yourTurn'], isFalse);
      expect(game.handleAction('p1', {'kind': 'escrever', 'text': 'Um pato astronauta'}), isNull);

      expect(game.viewFor('p2')['phase'], 'draw');
      expect(Map<String, Object?>.from(game.viewFor('p2')['previousStep'] as Map)['text'], 'Um pato astronauta');
      expect(game.viewFor('p1')['previousStep'], isNull);
      final strokes = [
        {'points': [[0.2, 0.2], [0.7, 0.7]], 'color': 0xFF3685D6, 'width': 5.0},
      ];
      expect(game.handleAction('p2', {'kind': 'desenhar', 'strokes': strokes}), isNull);

      expect(game.viewFor('p3')['phase'], 'guess');
      expect(Map<String, Object?>.from(game.viewFor('p3')['previousStep'] as Map)['type'], 'drawing');
      expect(game.handleAction('p3', {'kind': 'descrever', 'text': 'Um pato no espaço'}), isNull);

      expect(game.handleAction('p1', {'kind': 'desenhar', 'strokes': strokes}), isNull);
      expect(game.handleAction('p2', {'kind': 'descrever', 'text': 'Um foguete com asas'}), isNull);
      expect(game.handleAction('p3', {'kind': 'desenhar', 'strokes': strokes}), isNull);
      expect(game.isFinished, isTrue);
      expect(game.viewFor('p1')['story'], hasLength(6));
    });
  });
}
