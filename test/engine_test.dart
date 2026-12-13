import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/engine.dart';
import 'package:mansao_dos_segredos/game/models.dart';

Game makeGame(int count, {int seed = 42, String mapId = 'mansao'}) => Game(
      names: [for (var i = 0; i < count; i++) 'Jogador ${i + 1}'],
      maxNights: 5,
      mapId: mapId,
      seed: seed,
    );

int indexOfRole(Game game, Role role) =>
    game.players.indexWhere((player) => player.role == role);

void main() {
  group('núcleo da partida', () {
    test('monta partidas de 4 a 12 jogadores com um ladrão e um detetive', () {
      for (var count = 4; count <= 12; count++) {
        final game = makeGame(count, seed: count);
        expect(game.players, hasLength(count));
        expect(game.players.where((p) => p.role == Role.ladrao), hasLength(1));
        expect(game.players.where((p) => p.role == Role.detetive), hasLength(1));
        expect(game.players[game.truthThief].role, Role.ladrao);
      }
    });

    test('o trio verdadeiro fica fora das cartas distribuídas', () {
      final game = makeGame(8);
      final labels = game.players.expand((p) => p.cards.map((c) => c.label));
      expect(labels, isNot(contains(game.thief.character)));
      expect(labels, isNot(contains(game.mapRooms[game.truthRoom].name)));
      expect(labels, isNot(contains(game.stolenObject)));
    });

    test('os cinco mapas mantêm nomes e conexões válidas', () {
      final ids = ['mansao', 'trem-noturno', 'navio', 'teatro', 'museu'];
      for (final id in ids) {
        final game = makeGame(4, mapId: id);
        expect(game.mapRooms, hasLength(10));
        expect(game.mapLinks, isNotEmpty);
        for (var room = 0; room < game.mapRooms.length; room++) {
          expect(game.neighbors(room), isNotEmpty);
        }
      }
    });

    test('mapa inexistente e grupos fora do limite são rejeitados', () {
      expect(() => makeGame(4, mapId: 'castelo'), throwsArgumentError);
      expect(
        () => Game(names: ['A', 'B', 'C'], maxNights: 5),
        throwsArgumentError,
      );
      expect(
        () => Game(
          names: [for (var i = 0; i < 13; i++) 'Jogador $i'],
          maxNights: 5,
        ),
        throwsArgumentError,
      );
    });

    test('papéis especiais só aparecem nos grupos maiores', () {
      expect(Game.rolesFor(4), isNot(contains(Role.cumplice)));
      expect(Game.rolesFor(8), contains(Role.cumplice));
      expect(Game.rolesFor(10), contains(Role.vidente));
      expect(Game.rolesFor(11), contains(Role.herdeiro));
      expect(Game.rolesFor(12), contains(Role.colecionador));
      expect(Game.rolesFor(12), isNot(contains(Role.guardiao)));
    });
  });

  group('decisão noturna', () {
    test('ladrão pode mover-se para cômodo alcançável', () {
      final game = makeGame(6);
      final destination = game.neighbors(game.thiefRoom).first;
      game.resolveNight({
        game.truthThief:
            NightAction(ActionType.mover, targetRoom: destination),
      });
      expect(game.thiefRoom, destination);
      expect(game.thiefPath.last, destination);
    });

    test('movimento fora do alcance é ignorado', () {
      final game = makeGame(8);
      final origin = game.thiefRoom;
      final tooFar = game
          .reachable(origin, 2)
          .where((room) =>
              room != origin && !game.neighbors(origin).contains(room))
          .first;
      game.resolveNight({
        game.truthThief: NightAction(ActionType.mover, targetRoom: tooFar),
      });
      expect(game.thiefRoom, origin);
      expect(game.thiefPath, hasLength(1));
    });

    test('detetive recebe resultado privado ao investigar jogador', () {
      final game = makeGame(8);
      final detective = indexOfRole(game, Role.detetive);
      game.resolveNight({
        detective: NightAction(
          ActionType.investigarJogador,
          targetPlayer: game.truthThief,
        ),
      });
      expect(
        game.players[detective].inbox.any((message) => message.contains('SUSPEITO')),
        isTrue,
      );
    });

    test('testemunha recebe automaticamente uma pista verdadeira', () {
      final game = makeGame(6);
      final witness = indexOfRole(game, Role.testemunha);
      final before = game.players[witness].inbox.length;
      game.resolveNight({});
      expect(game.players[witness].inbox.length, greaterThan(before));
    });

    test('dois jogadores vasculhando o cômodo do ladrão o encurralam', () {
      final game = makeGame(8);
      final searchers = [
        for (var i = 0; i < game.players.length; i++)
          if (i != game.truthThief &&
              [
                Role.guardiao,
                Role.jornalista,
                Role.cumplice,
                Role.testemunha,
                Role.convidado,
              ].contains(game.players[i].role))
            i,
      ];
      expect(searchers.length, greaterThanOrEqualTo(2));
      game.resolveNight({
        searchers[0]:
            NightAction(ActionType.vasculhar, targetRoom: game.thiefRoom),
        searchers[1]:
            NightAction(ActionType.vasculhar, targetRoom: game.thiefRoom),
      });
      expect(game.over, isTrue);
      expect(game.investigatorsWon, isTrue);
    });

    test('habilidades antigas do ladrão não geram estados temporários', () {
      final game = makeGame(8);
      final target = (game.truthThief + 1) % game.players.length;
      game.resolveNight(
        {},
        thiefSpecial: ThiefSpecial.silenciar,
        thiefTarget: target,
      );
      expect(game.players[target].silenced, isFalse);
      expect(game.extraStolen, 0);
      expect(game.stormNext, isFalse);
      expect(game.blackoutNext, isFalse);
      expect(game.memoryLossPlayer, isNull);
    });

    test('publicação e furto simultâneos preservam a carta escolhida', () {
      final game = makeGame(12);
      final collector = indexOfRole(game, Role.colecionador);
      final journalist = indexOfRole(game, Role.jornalista);
      final card = game.players[journalist].cards.first;
      game.players[journalist].cards
        ..clear()
        ..add(card);
      game.resolveNight({
        collector: NightAction(
          ActionType.furtarCarta,
          targetPlayer: journalist,
        ),
        journalist: const NightAction(
          ActionType.publicar,
          targetRoom: 0,
        ),
      });
      expect(game.players[journalist].cards, isEmpty);
      expect(game.publishedCards, contains(card.label));
    });
    test('expulsos não executam ações noturnas', () {
      final game = makeGame(6);
      final target = (game.truthThief + 1) % game.players.length;
      game.players[target].ghost = true;
      final before = game.players[target].inbox.length;
      game.resolveNight({
        target: NightAction(
          ActionType.vasculhar,
          targetRoom: game.thiefRoom,
        ),
      });
      expect(game.players[target].inbox.length, before);
    });
  });

  group('papéis de grupo grande', () {
    test('vidente vê uma carta sem removê-la e só pode usar uma vez', () {
      final game = makeGame(12);
      final seer = indexOfRole(game, Role.vidente);
      final target = (seer + 1) % game.players.length;
      final before = game.players[target].cards.length;
      final action = NightAction(ActionType.espiarCarta, targetPlayer: target);
      game.resolveNight({seer: action});
      expect(game.players[seer].usedVision, isTrue);
      expect(game.players[target].cards, hasLength(before));
      final messages = game.players[seer].inbox.length;
      game.resolveNight({seer: action});
      expect(game.players[seer].inbox.length, messages);
    });

    test('herdeiro examina um objeto candidato uma vez', () {
      final game = makeGame(12);
      final heir = indexOfRole(game, Role.herdeiro);
      game.resolveNight({
        heir: NightAction(
          ActionType.examinarObjeto,
          targetObject: game.objectsInGame.first,
        ),
      });
      expect(game.players[heir].usedHeirloom, isTrue);
      expect(
        game.players[heir].inbox.any((message) => message.startsWith('A análise confirmou:')),
        isTrue,
      );
    });

    test('Vidente, Herdeiro e Colecionador podem explorar após gastar seu poder', () {
      final game = makeGame(12);
      final roles = [Role.vidente, Role.herdeiro, Role.colecionador];
      for (final role in roles) {
        final index = indexOfRole(game, role);
        final player = game.players[index];
        player.usedVision = true;
        player.usedHeirloom = true;
        player.usedCollection = true;
        final room = game.neighbors(game.thiefRoom).first;
        game.resolveNight({
          index: NightAction(ActionType.vasculhar, targetRoom: room),
        });
        expect(player.searches, 1, reason: role.label);
      }
    });
    test('colecionador transfere uma carta não pública e avisa a vítima', () {
      final game = makeGame(12);
      final collector = indexOfRole(game, Role.colecionador);
      final target = (collector + 1) % game.players.length;
      final beforeTarget = game.players[target].cards.length;
      final beforeCollector = game.players[collector].cards.length;
      game.resolveNight({
        collector: NightAction(
          ActionType.furtarCarta,
          targetPlayer: target,
        ),
      });
      expect(game.players[collector].usedCollection, isTrue);
      expect(game.players[target].cards.length, beforeTarget - 1);
      expect(game.players[collector].cards.length, beforeCollector + 1);
      expect(
        game.players[target].inbox.any((message) => message.contains('Uma carta desapareceu')),
        isTrue,
      );
    });
  });

  group('acusação, voto e encerramento', () {
    test('acusação correta encerra o jogo e a incorreta não abre refutação', () {
      final game = makeGame(6);
      final accuser = (game.truthThief + 1) % game.players.length;
      final wrong = game.players
          .asMap()
          .keys
          .firstWhere((i) => i != game.truthThief && i != accuser);
      final result = game.accuse(
        accuser,
        wrong,
        game.truthRoom,
        game.stolenObject,
      );
      expect(result.correct, isFalse);
      expect(result.refuter, isNull);
      expect(game.over, isFalse);

      final right = game.accuse(
        accuser,
        game.truthThief,
        game.truthRoom,
        game.stolenObject,
      );
      expect(right.correct, isTrue);
      expect(game.over, isTrue);
      expect(game.investigatorsWon, isTrue);
    });

    test('votação sem maioria não expulsa ninguém', () {
      final game = makeGame(6);
      final target = (game.truthThief + 1) % game.players.length;
      final voters = game.players.asMap().keys
          .where((i) => i != target && i != game.truthThief)
          .take(2)
          .toList();
      final result = game.vote({for (final voter in voters) voter: target});
      expect(result.expelled, isNull);
      expect(result.tie, isTrue);
      expect(result.requiredVotes, 4);
      expect(game.players[target].ghost, isFalse);
      expect(game.over, isFalse);
    });
    test('votação simples dá um voto por pessoa ativa e expulsa sem fantasma', () {
      final game = makeGame(6);
      final target = (game.truthThief + 1) % game.players.length;
      final reputationBefore = [
        for (final p in game.players) p.reputation,
      ];
      final votes = {
        for (var i = 0; i < game.players.length; i++)
          if (i != target) i: target,
      };
      final result = game.vote(votes);
      expect(result.expelled, target);
      expect(result.counts[target], game.players.length - 1);
      expect(game.players[target].ghost, isTrue);
      expect(
        [for (final p in game.players) p.reputation],
        reputationBefore,
      );
      final second = game.vote({target: game.truthThief});
      expect(second.counts, isEmpty);
    });

    test('perseguição final não conta o próprio ladrão como guarda', () {
      final game = makeGame(6);
      final choice = game.neighbors(game.thiefRoom).first;
      final thiefCaughtItself =
          game.finalChase(choice, {game.truthThief: choice});
      expect(thiefCaughtItself, isFalse);
      expect(game.over, isTrue);
      expect(game.investigatorsWon, isFalse);
    });

    test('os eventos são imediatos, públicos e sem efeitos pendentes', () {
      final titles = <String>{};
      for (var seed = 0; seed < 40; seed++) {
        final game = makeGame(6, seed: seed);
        game.resolveNight({});
        titles.add(game.eventTitle);
        expect(game.discussionSeconds, 180);
        expect(game.stormNext, isFalse);
        expect(game.blackoutNext, isFalse);
        expect(game.memoryLossPlayer, isNull);
        expect(game.silenceBlockedNextNight, isFalse);
        expect(game.protectedNextNight, isEmpty);
      }
      expect(
        titles,
        containsAll([
          'Sino da capela',
          'O retrato caído',
          'Janela iluminada',
          'Visita inesperada',
        ]),
      );
    });

    test('interrogatório e pontuação pessoal deixaram de produzir efeitos', () {
      final game = makeGame(6);
      final target = (game.truthThief + 1) % game.players.length;
      final question = game.makeInterrogation(target);
      expect(question.isVerifiable, isFalse);
      expect(game.recordAnswer(target, question, 'Discussão livre'), isFalse);
      expect(game.contradictions, isEmpty);
      game.accuse(
        target,
        game.truthThief,
        game.truthRoom,
        game.stolenObject,
      );
      expect(game.players[target].points, 0);
    });
  });
}
