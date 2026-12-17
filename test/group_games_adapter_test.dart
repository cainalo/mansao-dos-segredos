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
      final game = QuizEmEquipeAdapter(random: Random(9), useTimer: false);
      final players = groupPlayers(4);
      game.start(players);

      expect(game.viewFor('p1')['team'], 'Equipe Sol');
      expect(game.viewFor('p2')['team'], 'Equipe Lua');
      expect(game.viewFor('p1')['correctAnswer'], isNull);

      for (final player in players) {
        // Se a equipe já marcou, o companheiro não responde mais.
        expect(
          game.handleAction(player.id, {'kind': 'responder', 'choice': 0}),
          anyOf(isNull, isA<String>()),
        );
      }

      final reveal = game.viewFor('p1');
      expect(reveal['phase'], 'reveal');
      expect(reveal['correctAnswer'], isA<int>());
      expect((reveal['answers'] as List).length, inInclusiveRange(2, 4));
      expect(reveal['sunScore'], inInclusiveRange(0, 175));
      expect(reveal['moonScore'], inInclusiveRange(0, 175));
    });

    test('bloqueia uma segunda resposta e só reinicia após o fim', () {
      final game = QuizEmEquipeAdapter(random: Random(3), useTimer: false);
      game.start(groupPlayers(2));
      expect(
        game.handleAction('p1', {'kind': 'responder', 'choice': 0}),
        isNull,
      );
      expect(
        game.handleAction('p1', {'kind': 'responder', 'choice': 1}),
        isNotNull,
      );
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
    test(
      'preserva os rascunhos do grupo quando a primeira pessoa aperta STOP',
      () {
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

        expect(
          game.handleAction('p2', {
            'kind': 'rascunho',
            'answers': answers('b'),
          }),
          isNull,
        );
        expect(
          game.handleAction('p3', {
            'kind': 'rascunho',
            'answers': answers('c'),
          }),
          isNull,
        );
        expect(
          game.handleAction('p1', {'kind': 'parar', 'answers': answers('a')}),
          isNull,
        );

        final reveal = game.viewFor('p2');
        expect(reveal['phase'], 'reveal');
        final submissions = (reveal['submissions'] as List)
            .whereType<Map>()
            .toList();
        expect(submissions, hasLength(3));
        expect(
          (submissions[1]['answers'] as Map)['Cidade'],
          answers('b')['Cidade'],
        );
        expect(
          (submissions[2]['answers'] as Map)['Objeto'],
          answers('c')['Objeto'],
        );
        expect(
          game.handleAction('p2', {
            'kind': 'rascunho',
            'answers': answers('x'),
          }),
          isNotNull,
        );
      },
    );

    test('não permite STOP com categoria vazia', () {
      final game = StopDaTurmaAdapter(random: Random(2));
      game.start(groupPlayers(2));
      expect(
        game.handleAction('p1', {
          'kind': 'parar',
          'answers': {'Nome': 'Ana'},
        }),
        isNotNull,
      );
    });

    test(
      'não permite gritar STOP com resposta fora da letra ou de uma letra só',
      () {
        final game = StopDaTurmaAdapter(random: Random(4));
        game.start(groupPlayers(2));
        final letter = game.viewFor('p1')['letter'] as String;
        final wrong = letter == 'Z' ? 'A' : 'Z';
        Map<String, String> answers(String first) => {
          'Nome': '${first}nome',
          'Cidade': '${letter}cidade',
          'Animal': '${letter}animal',
          'Comida': '${letter}comida',
          'Objeto': '${letter}objeto',
        };
        expect(
          game.handleAction('p1', {'kind': 'parar', 'answers': answers(wrong)}),
          isNotNull,
        );
        expect(game.viewFor('p1')['phase'], 'writing');
        final single = answers(letter)..['Nome'] = letter;
        expect(
          game.handleAction('p1', {'kind': 'parar', 'answers': single}),
          isNotNull,
        );
        expect(game.viewFor('p1')['phase'], 'writing');
      },
    );

    test('pontua única com 10, repetida com 5 e inválida com 0, ignorando acento e espaço', () {
      final game = StopDaTurmaAdapter(random: Random(5));
      game.start(groupPlayers(3));
      final letter = game.viewFor('p1')['letter'] as String;
      Map<String, String> answers(String nome, String cidade) => {
        'Nome': nome,
        'Cidade': cidade,
        'Animal': '${letter}animal',
        'Comida': '${letter}comida',
        'Objeto': '${letter}objeto',
      };
      // p2 repete o nome de p1 com acento/espaço diferentes; p3 erra a cidade.
      game.handleAction('p2', {
        'kind': 'rascunho',
        'answers': answers('$letterána maria', '${letter}vila'),
      });
      game.handleAction('p3', {
        'kind': 'rascunho',
        'answers': answers('${letter}bia', 'Zcidade'),
      });
      expect(
        game.handleAction('p1', {
          'kind': 'parar',
          'answers': answers('${letter}ana-maria', '${letter}vila'),
        }),
        isNull,
      );

      final submissions = (game.viewFor('p1')['submissions'] as List)
          .whereType<Map>()
          .toList();
      Map pointsOf(int index) => submissions[index]['points'] as Map;
      expect(pointsOf(0)['Nome'], 5);
      expect(pointsOf(1)['Nome'], 5);
      expect(pointsOf(2)['Nome'], 10);
      expect(pointsOf(0)['Cidade'], 5);
      expect(pointsOf(2)['Cidade'], 0);
      expect(pointsOf(0)['Animal'], 5);
      expect(submissions[0]['isStopper'], isTrue);
      expect(submissions[0]['roundScore'], 25);
      expect(submissions[2]['roundScore'], 25);
    });

    test(
      'letra não se repete, categorias giram e anfitrião destrava a partida',
      () {
        final game = StopDaTurmaAdapter(random: Random(6));
        game.start(groupPlayers(2));
        final letters = <String>{};
        for (var round = 0; round < StopDaTurmaAdapter.totalRounds; round++) {
          final view = game.viewFor('p1');
          expect(letters.add(view['letter'] as String), isTrue);
          expect(view['categories'], StopDaTurmaAdapter.categorySets[round]);
          // Só o anfitrião encerra; vale o rascunho de cada um.
          expect(game.handleAction('p2', {'kind': 'encerrar'}), isNotNull);
          expect(game.handleAction('p1', {'kind': 'encerrar'}), isNull);
          expect(game.viewFor('p1')['stopperName'], isNull);
          // p2 "desconectou": anfitrião avança sem esperar.
          expect(game.handleAction('p2', {'kind': 'avancar'}), isNotNull);
          expect(game.handleAction('p1', {'kind': 'avancar'}), isNull);
        }
        expect(game.isFinished, isTrue);
        // Ninguém pontuou: empate declarado com os dois nomes.
        expect(game.viewFor('p1')['winners'], hasLength(2));
        expect(game.handleAction('p2', {'kind': 'jogar_de_novo'}), isNotNull);
        expect(game.handleAction('p1', {'kind': 'jogar_de_novo'}), isNull);
        expect(game.viewFor('p1')['round'], 1);
        expect(game.viewFor('p1')['categories'], StopDaTurmaAdapter.categories);
      },
    );
  });

  group('Desenho Relâmpago', () {
    test(
      'mostra palavra só ao desenhista e revela desenho ao grupo após envio',
      () {
        final game = DesenhoRelampagoAdapter(random: Random(7));
        game.start(groupPlayers(3));
        final word = game.viewFor('p1')['word'] as String;
        expect(game.viewFor('p2')['word'], isNull);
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
        expect(
          game.handleAction('p1', {
            'kind': 'enviar_desenho',
            'strokes': strokes,
          }),
          isNull,
        );
        expect(game.viewFor('p2')['strokes'], isNotEmpty);
        final sharedStroke =
            (game.viewFor('p2')['strokes'] as List).first as Map;
        expect(sharedStroke['color'], 0xFFE64A73);
        expect(sharedStroke['width'], 7.5);
        expect(game.viewFor('p2')['word'], isNull);
        expect(
          game.handleAction('p2', {'kind': 'chute', 'text': word}),
          isNull,
        );
        expect(game.viewFor('p2')['phase'], 'reveal');
        expect(game.viewFor('p2')['winnerName'], 'Pessoa 2');

        for (final id in ['p1', 'p2', 'p3']) {
          expect(game.handleAction(id, {'kind': 'continuar'}), isNull);
        }
        expect(game.viewFor('p2')['isDrawer'], isTrue);
      },
    );
  });

  group('Telefone Desenhado', () {
    test('cadeias paralelas: todos agem ao mesmo tempo e o álbum termina em interpretação', () {
      final game = TelefoneDesenhadoAdapter(random: Random(4));
      game.start(groupPlayers(3));

      // Rodada 1: cada pessoa abre a própria cadeia, com sugestões.
      for (final id in ['p1', 'p2', 'p3']) {
        expect(game.viewFor(id)['phase'], 'write');
        expect(game.viewFor(id)['yourTurn'], isTrue);
        expect(game.viewFor(id)['suggestions'], hasLength(3));
        expect(game.viewFor(id)['previousStep'], isNull);
      }
      expect(
        game.handleAction('p1', {
          'kind': 'escrever',
          'text': 'Um pato astronauta',
        }),
        isNull,
      );
      // Envio duplicado na mesma rodada é recusado.
      expect(
        game.handleAction('p1', {'kind': 'escrever', 'text': 'Outra frase'}),
        isNotNull,
      );
      expect(game.viewFor('p1')['submitted'], isTrue);
      expect(game.viewFor('p1')['waitingFor'], hasLength(2));
      expect(
        game.handleAction('p2', {
          'kind': 'escrever',
          'text': 'Uma girafa de skate',
        }),
        isNull,
      );
      expect(
        game.handleAction('p3', {
          'kind': 'escrever',
          'text': 'Um robô cozinheiro',
        }),
        isNull,
      );

      // Rodada 2: cada um desenha a frase de outra pessoa, sem ver o resto.
      expect(game.viewFor('p1')['phase'], 'draw');
      expect(game.viewFor('p1')['round'], 2);
      expect(
        Map<String, Object?>.from(
          game.viewFor('p2')['previousStep'] as Map,
        )['text'],
        'Um pato astronauta',
      );
      expect(
        Map<String, Object?>.from(
          game.viewFor('p1')['previousStep'] as Map,
        )['text'],
        'Um robô cozinheiro',
      );
      expect(game.viewFor('p1')['chains'], isEmpty);
      final strokes = [
        {
          'points': [
            [0.2, 0.2],
            [0.7, 0.7],
          ],
          'color': 0xFF3685D6,
          'width': 5.0,
        },
      ];
      for (final id in ['p1', 'p2', 'p3']) {
        expect(
          game.handleAction(id, {'kind': 'desenhar', 'strokes': strokes}),
          isNull,
        );
      }

      // Rodada 3: interpretação do desenho recebido fecha cada cadeia.
      expect(game.viewFor('p1')['phase'], 'guess');
      expect(
        Map<String, Object?>.from(
          game.viewFor('p3')['previousStep'] as Map,
        )['type'],
        'drawing',
      );
      for (final id in ['p1', 'p2', 'p3']) {
        expect(
          game.handleAction(id, {
            'kind': 'descrever',
            'text': 'Interpretação de $id',
          }),
          isNull,
        );
      }

      expect(game.isFinished, isTrue);
      final chains = game.viewFor('p1')['chains'] as List;
      expect(chains, hasLength(3));
      for (final rawChain in chains) {
        final chain = Map<String, Object?>.from(rawChain as Map);
        final steps = chain['steps'] as List;
        expect(steps, hasLength(3));
        expect((steps.first as Map)['type'], 'text');
        expect((steps[1] as Map)['type'], 'drawing');
        // A cadeia termina numa frase: é a punchline da revelação.
        expect((steps.last as Map)['type'], 'text');
      }
    });

    test(
      'rodadas são ímpares, com teto para turmas grandes, e anfitrião reinicia',
      () {
        expect(TelefoneDesenhadoAdapter.roundsFor(3), 3);
        expect(TelefoneDesenhadoAdapter.roundsFor(4), 5);
        expect(TelefoneDesenhadoAdapter.roundsFor(6), 7);
        expect(TelefoneDesenhadoAdapter.roundsFor(12), 7);

        final game = TelefoneDesenhadoAdapter(random: Random(2));
        game.start(groupPlayers(4));
        expect(game.viewFor('p1')['maxRounds'], 5);
        expect(game.handleAction('p2', {'kind': 'jogar_de_novo'}), isNotNull);
        expect(
          game.handleAction('p1', {
            'kind': 'escrever',
            'text': 'Frase inicial',
          }),
          isNull,
        );
        expect(game.handleAction('p1', {'kind': 'jogar_de_novo'}), isNull);
        expect(game.viewFor('p1')['round'], 1);
        expect(game.viewFor('p1')['submitted'], isFalse);
        expect(game.isFinished, isFalse);
      },
    );
  });
}
