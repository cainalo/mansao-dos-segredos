import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/simple_engine.dart';

SimpleGame makeGame(int count, {int seed = 42}) => SimpleGame(
      names: [for (var i = 0; i < count; i++) 'Jogador ${i + 1}'],
      seed: seed,
    );

SimplePlayer playerWithRole(SimpleGame game, SimpleRole role) =>
    game.players.firstWhere((player) => player.role == role);

String firstGuest(SimpleGame game) =>
    game.players.firstWhere((player) => player.role != SimpleRole.ladrao).id;

void submitNight(
  SimpleGame game, {
  String? attackTarget,
  String? protectTarget,
  String? investigateTarget,
  String? visionTarget,
}) {
  for (final actor in game.nightActors) {
    final action = switch (actor.role) {
      SimpleRole.ladrao => SimpleNightAction(
          SimpleActionType.attack,
          attackTarget ?? firstGuest(game),
        ),
      SimpleRole.guardiao => SimpleNightAction(
          SimpleActionType.protect,
          protectTarget ?? game.players.firstWhere((p) => p.id != actor.id).id,
        ),
      SimpleRole.detetive => SimpleNightAction(
          SimpleActionType.investigate,
          investigateTarget ?? game.players.firstWhere((p) => p.role == SimpleRole.ladrao).id,
        ),
      SimpleRole.vidente => SimpleNightAction(
          SimpleActionType.revealRole,
          visionTarget ?? game.players.firstWhere((p) => p.role == SimpleRole.ladrao).id,
        ),
      _ => throw StateError('Papel inesperado na ordem noturna: ${actor.role}.'),
    };
    expect(game.submitNightAction(actor.id, action), isNull);
  }
}

void submitAllVotes(SimpleGame game, String? targetId) {
  for (final player in game.players.where((player) => player.alive)) {
    final target = targetId == player.id ? null : targetId;
    expect(game.submitVote(player.id, target), isNull);
  }
}

void main() {
  group('distribuição de papéis', () {
    test('monta mesas de 4 a 12 com proporção de ladrões por faixa', () {
      for (var count = 4; count <= 12; count++) {
        final roles = SimpleGame.rolesFor(count);
        expect(roles, hasLength(count));
        expect(roles.where((role) => role == SimpleRole.ladrao).length,
            count < 7 ? 1 : count < 10 ? 2 : 3);
        expect(
          roles.where((role) => role == SimpleRole.detetive),
          hasLength(count >= 10 ? 2 : 1),
        );
        expect(
          roles.where((role) => role == SimpleRole.guardiao),
          hasLength(count >= 10 ? 2 : 1),
        );
        expect(roles.where((role) => role == SimpleRole.vidente).length,
            count >= 6 ? 1 : 0);
        expect(roles.where((role) => role == SimpleRole.cacador).length,
            count >= 8 ? 1 : 0);
      }
    });

    test('rejeita quantidade inválida, nomes vazios ou duplicados', () {
      expect(() => makeGame(3), throwsArgumentError);
      expect(() => makeGame(13), throwsArgumentError);
      expect(
        () => SimpleGame(names: ['Ana', 'Bia', 'Caio', '']),
        throwsArgumentError,
      );
      expect(
        () => SimpleGame(names: ['Ana', 'Bia', 'Caio', 'ana']),
        throwsArgumentError,
      );
    });
  });

  group('ciclo noturno', () {
    test('só os papéis com ação recebem turno e cada ação é validada uma vez', () {
      final game = makeGame(8);
      final thief = game.nightActors.first;
      final target = firstGuest(game);
      expect(
        game.submitNightAction(
          thief.id,
          SimpleNightAction(SimpleActionType.attack, target),
        ),
        isNull,
      );
      expect(
        game.submitNightAction(
          thief.id,
          SimpleNightAction(SimpleActionType.attack, target),
        ),
        isNotNull,
      );
      expect(game.resolveNight(), isNull);
      expect(
        game.submitNightAction(
          target,
          SimpleNightAction(SimpleActionType.attack, thief.id),
        ),
        isNotNull,
      );
    });

    test('ladrão não pode atacar aliado nem escolher a si mesmo', () {
      final game = makeGame(8);
      final thieves = game.players.where((p) => p.role == SimpleRole.ladrao).toList();
      final leader = game.nightActors.first;
      expect(
        game.submitNightAction(
          leader.id,
          SimpleNightAction(SimpleActionType.attack, thieves.last.id),
        ),
        isNotNull,
      );
      expect(
        game.submitNightAction(
          leader.id,
          SimpleNightAction(SimpleActionType.attack, leader.id),
        ),
        isNotNull,
      );
    });

    test('Guardião bloqueia o ataque e o Detetive recebe resultado privado', () {
      final game = makeGame(6);
      final thief = playerWithRole(game, SimpleRole.ladrao);
      final detective = playerWithRole(game, SimpleRole.detetive);
      final attacked = game.players.firstWhere((p) => p.role != SimpleRole.ladrao && p.role != SimpleRole.guardiao).id;
      submitNight(
        game,
        attackTarget: attacked,
        protectTarget: attacked,
        investigateTarget: thief.id,
      );
      final result = game.resolveNight();
      expect(result, isNotNull);
      expect(result!.protected, isTrue);
      expect(result.killedPlayerId, isNull);
      expect(game.playerById(attacked).alive, isTrue);
      expect(
        detective.inbox.any((message) => message.contains(thief.name) && message.contains('ladrões')),
        isTrue,
      );
      expect(game.phase, SimplePhase.day);
    });

    test('Guardião não pode proteger a mesma pessoa em noites consecutivas', () {
      final game = makeGame(6);
      final protected = game.players.firstWhere(
        (p) => p.role != SimpleRole.ladrao && p.role != SimpleRole.guardiao,
      ).id;
      submitNight(
        game,
        attackTarget: protected,
        protectTarget: protected,
      );
      game.resolveNight();
      expect(game.startVoting(), isTrue);
      submitAllVotes(game, null);
      game.resolveVote();
      final guardian = playerWithRole(game, SimpleRole.guardiao);
      expect(
        game.submitNightAction(
          guardian.id,
          SimpleNightAction(SimpleActionType.protect, protected),
        ),
        isNotNull,
      );
    });

    test('Vidente descobre papel exato uma única vez', () {
      final game = makeGame(8);
      final seer = playerWithRole(game, SimpleRole.vidente);
      final thief = playerWithRole(game, SimpleRole.ladrao);
      submitNight(game, visionTarget: thief.id);
      game.resolveNight();
      expect(seer.usedVision, isTrue);
      expect(
        seer.inbox.any((message) => message.contains(thief.name) && message.contains('Ladrão')),
        isTrue,
      );
      expect(game.nightActors.any((actor) => actor.id == seer.id), isFalse);
    });

    test('eliminado não age mais e a vítima é revelada publicamente', () {
      final game = makeGame(4);
      final victim = firstGuest(game);
      submitNight(game, attackTarget: victim, protectTarget: game.players.firstWhere((p) => p.role == SimpleRole.ladrao).id);
      final result = game.resolveNight();
      expect(result!.killedPlayerId, victim);
      expect(game.playerById(victim).alive, isFalse);
      expect(game.publicLog.last, contains('Papel:'));
      expect(
        game.submitNightAction(
          victim,
          SimpleNightAction(SimpleActionType.protect, game.players.firstWhere((p) => p.alive).id),
        ),
        isNotNull,
      );
    });
  });

  group('votação e vitória', () {
    test('empate no primeiro lugar não elimina ninguém', () {
      final game = makeGame(4);
      final thief = playerWithRole(game, SimpleRole.ladrao);
      final guardedTarget = game.players.firstWhere(
        (p) => p.role != SimpleRole.ladrao && p.role != SimpleRole.guardiao,
      );
      submitNight(
        game,
        attackTarget: guardedTarget.id,
        protectTarget: guardedTarget.id,
      );
      game.resolveNight();
      expect(game.startVoting(), isTrue);
      final first = game.players[0];
      final second = game.players[1];
      final firstTarget = game.players[2];
      final secondTarget = game.players[3];
      for (final player in game.players) {
        final target = player.id == first.id
            ? firstTarget.id
            : player.id == second.id
                ? secondTarget.id
                : null;
        expect(game.submitVote(player.id, target), isNull);
      }
      final result = game.resolveVote();
      expect(result, isNotNull);
      expect(result!.expelledPlayerId, isNull);
      expect(result.tie, isTrue);
      expect(result.requiredVotes, 1);
      expect(thief.alive, isTrue);
      expect(game.phase, SimplePhase.night);
    });

    test('um voto único com maior contagem elimina o suspeito', () {
      final game = makeGame(4);
      final thief = playerWithRole(game, SimpleRole.ladrao);
      final guardedTarget = game.players.firstWhere(
        (p) => p.role != SimpleRole.ladrao && p.role != SimpleRole.guardiao,
      );
      submitNight(
        game,
        attackTarget: guardedTarget.id,
        protectTarget: guardedTarget.id,
      );
      game.resolveNight();
      expect(game.startVoting(), isTrue);
      final voter = game.players.firstWhere((p) => p.id != thief.id);
      for (final player in game.players) {
        expect(
          game.submitVote(player.id, player.id == voter.id ? thief.id : null),
          isNull,
        );
      }
      final result = game.resolveVote();
      expect(result!.expelledPlayerId, thief.id);
      expect(result.requiredVotes, 1);
      expect(game.phase, SimplePhase.ended);
      expect(game.winner, SimpleWinner.guests);
    });

    test('expulsar o último ladrão encerra com vitória dos convidados', () {
      final game = makeGame(4);
      final thief = playerWithRole(game, SimpleRole.ladrao);
      final guardedTarget = game.players.firstWhere(
        (p) => p.role != SimpleRole.ladrao && p.role != SimpleRole.guardiao,
      );
      submitNight(
        game,
        attackTarget: guardedTarget.id,
        protectTarget: guardedTarget.id,
      );
      game.resolveNight();
      game.startVoting();
      submitAllVotes(game, thief.id);
      final result = game.resolveVote();
      expect(result!.expelledPlayerId, thief.id);
      expect(game.phase, SimplePhase.ended);
      expect(game.winner, SimpleWinner.guests);
      expect(game.endReason, contains('convidados venceram'));
    });

    test('paridade encerra com vitória dos ladrões após ataque noturno', () {
      final game = makeGame(4);
      final thief = playerWithRole(game, SimpleRole.ladrao);
      final detective = playerWithRole(game, SimpleRole.detetive);
      final guardian = playerWithRole(game, SimpleRole.guardiao);
      final citizen = playerWithRole(game, SimpleRole.cidadao);
      // A primeira vítima é o Guardião; ele protege o Detetive antes de sair.
      submitNight(
        game,
        attackTarget: guardian.id,
        protectTarget: detective.id,
      );
      game.resolveNight();
      expect(game.phase, SimplePhase.day);
      expect(guardian.alive, isFalse);
      expect(game.startVoting(), isTrue);
      submitAllVotes(game, null);
      game.resolveVote();
      // Sem Guardião na segunda noite, o ladrão elimina o último cidadão.
      submitNight(
        game,
        attackTarget: citizen.id,
        protectTarget: detective.id,
      );
      game.resolveNight();
      expect(game.phase, SimplePhase.ended);
      expect(game.winner, SimpleWinner.thieves);
    });

    test('Caçador pode retaliar e eliminar um ladrão antes da próxima fase', () {
      final game = makeGame(8);
      final hunter = playerWithRole(game, SimpleRole.cacador);
      final thief = playerWithRole(game, SimpleRole.ladrao);
      final guardTarget = game.players.firstWhere(
        (p) => p.alive && p.id != hunter.id && p.id != thief.id && p.role != SimpleRole.guardiao,
      );
      submitNight(
        game,
        attackTarget: hunter.id,
        protectTarget: guardTarget.id,
      );
      final result = game.resolveNight();
      expect(result!.killedPlayerId, hunter.id);
      expect(game.phase, SimplePhase.hunterReaction);
      expect(
        game.submitHunterShot(hunter.id, thief.id),
        isNull,
      );
      expect(thief.alive, isFalse);
      expect(game.phase, SimplePhase.day);
    });

    test('cada participante ativo vota no máximo uma vez e alvo inválido é rejeitado', () {
      final game = makeGame(4);
      final thief = playerWithRole(game, SimpleRole.ladrao);
      final guardedTarget = game.players.firstWhere(
        (p) => p.role != SimpleRole.ladrao && p.role != SimpleRole.guardiao,
      );
      submitNight(
        game,
        attackTarget: guardedTarget.id,
        protectTarget: guardedTarget.id,
      );
      game.resolveNight();
      game.startVoting();
      final voter = game.players.firstWhere((p) => p.id != thief.id);
      expect(game.submitVote(voter.id, voter.id), isNotNull);
      expect(game.submitVote(voter.id, thief.id), isNull);
      expect(game.submitVote(voter.id, null), isNotNull);
    });
  });

  group('privacidade das informações', () {
    test('visão pública esconde papéis ativos e visão privada só revela o próprio', () {
      final game = makeGame(8);
      final public = game.publicView();
      final active = game.players.firstWhere((p) => p.alive);
      final publicPlayer = (public['players'] as List).firstWhere(
        (item) => (item as Map)['id'] == active.id,
      ) as Map;
      expect(publicPlayer.containsKey('role'), isFalse);

      final private = game.privateViewFor(active.id);
      expect(private['role'], active.role.name);
      expect(private['playerId'], active.id);
      expect(private.containsKey('secret'), isFalse);
    });

    test('jogador desconhecido não recebe visão privada', () {
      final game = makeGame(4);
      expect(() => game.privateViewFor('intruso'), throwsArgumentError);
    });
  });
}
