import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/simple_engine.dart';

class _SimpleSimulationResult {
  const _SimpleSimulationResult({
    required this.guestsWon,
    required this.rounds,
  });

  final bool guestsWon;
  final int rounds;
}

SimplePlayer _randomTarget(SimpleGame game, Random random, String actorId) {
  final options = game.players
      .where((player) => player.alive && player.id != actorId)
      .toList();
  return options[random.nextInt(options.length)];
}

_SimpleSimulationResult _simulateSimpleMatch({
  required int players,
  required int seed,
  required double evidenceSharing,
  required double evidenceVoting,
  required double randomVoting,
}) {
  final random = Random(seed);
  final game = SimpleGame(
    names: [for (var i = 0; i < players; i++) 'Jogador ${i + 1}'],
    seed: seed,
  );
  var rounds = 0;

  while (!game.over && rounds < 30) {
    rounds++;
    String? sharedSuspect;
    final actions = <String, SimpleNightAction>{};

    // Noite: ladrões atacam; guardião protege; detetive e vidente recolhem informação.
    for (final actor in game.nightActors) {
      final action = switch (actor.role) {
        SimpleRole.ladrao => SimpleNightAction(
          SimpleActionType.attack,
          game
              .targetsFor(actor.id, SimpleActionType.attack)[random.nextInt(
                game.targetsFor(actor.id, SimpleActionType.attack).length,
              )]
              .id,
        ),
        SimpleRole.guardiao => SimpleNightAction(
          SimpleActionType.protect,
          game
              .targetsFor(actor.id, SimpleActionType.protect)[random.nextInt(
                game.targetsFor(actor.id, SimpleActionType.protect).length,
              )]
              .id,
        ),
        SimpleRole.detetive =>
          game.targetsFor(actor.id, SimpleActionType.investigate).isEmpty
              ? const SimpleNightAction(SimpleActionType.pass, '')
              : SimpleNightAction(
                  SimpleActionType.investigate,
                  game
                      .targetsFor(
                        actor.id,
                        SimpleActionType.investigate,
                      )[random.nextInt(
                        game
                            .targetsFor(actor.id, SimpleActionType.investigate)
                            .length,
                      )]
                      .id,
                ),
        SimpleRole.vidente => SimpleNightAction(
          SimpleActionType.revealRole,
          _randomTarget(game, random, actor.id).id,
        ),
        SimpleRole.cacador ||
        SimpleRole.cidadao => throw StateError('Papel sem ação noturna.'),
      };
      actions[actor.id] = action;
      expect(game.submitNightAction(actor.id, action), isNull);
    }

    final nightResult = game.resolveNight();
    expect(nightResult, isNotNull);

    // A informação começa privada. Só entra na conversa se o personagem decidir partilhá-la.
    for (final actor in game.nightActors) {
      final action = actions[actor.id];
      if (action == null || action.type == SimpleActionType.pass) continue;
      final target = game.playerById(action.targetPlayerId);
      final report = actor.inbox.isEmpty ? '' : actor.inbox.last;
      final foundThief = switch (actor.role) {
        SimpleRole.detetive =>
          action.type == SimpleActionType.investigate &&
              report.contains('pertence ao grupo dos ladrões'),
        SimpleRole.vidente =>
          action.type == SimpleActionType.revealRole &&
              report.contains(': Ladrão.'),
        _ => false,
      };
      if (foundThief && random.nextDouble() < evidenceSharing) {
        sharedSuspect = target.id;
      }
    }

    if (game.phase == SimplePhase.hunterReaction) {
      final hunterId = nightResult!.killedPlayerId!;
      final hunterTargets = game.players
          .where((player) => player.alive)
          .toList();
      final retaliationTarget =
          sharedSuspect != null &&
              hunterTargets.any((player) => player.id == sharedSuspect)
          ? sharedSuspect
          : hunterTargets[random.nextInt(hunterTargets.length)].id;
      expect(game.submitHunterShot(hunterId, retaliationTarget), isNull);
    }
    if (game.over) break;
    expect(game.phase, SimplePhase.day);

    // Discussão e voto: parte do grupo segue a evidência partilhada; os restantes
    // podem escolher ao acaso ou abster-se.
    expect(game.startVoting(), isTrue);
    final living = game.players.where((player) => player.alive).toList();
    for (final voter in living) {
      final possible = living.where((player) => player.id != voter.id).toList();
      String? targetId;
      if (sharedSuspect != null &&
          sharedSuspect != voter.id &&
          possible.any((player) => player.id == sharedSuspect) &&
          random.nextDouble() < evidenceVoting) {
        targetId = sharedSuspect;
      } else if (random.nextDouble() < randomVoting && possible.isNotEmpty) {
        targetId = possible[random.nextInt(possible.length)].id;
      }
      expect(game.submitVote(voter.id, targetId), isNull);
    }

    final vote = game.resolveVote();
    expect(vote, isNotNull);
    if (game.phase == SimplePhase.hunterReaction) {
      final hunter = game.players.firstWhere(
        (player) => !player.alive && player.role == SimpleRole.cacador,
      );
      final livingTargets = game.players
          .where((player) => player.alive)
          .toList();
      final retaliationTarget =
          sharedSuspect != null &&
              livingTargets.any((player) => player.id == sharedSuspect)
          ? sharedSuspect
          : livingTargets[random.nextInt(livingTargets.length)].id;
      expect(game.submitHunterShot(hunter.id, retaliationTarget), isNull);
    }
  }

  expect(
    game.over,
    isTrue,
    reason:
        'Partida simples não terminou: $players jogadores, $rounds rodadas.',
  );
  expect(game.winner, isNotNull);
  return _SimpleSimulationResult(
    guestsWon: game.winner == SimpleWinner.guests,
    rounds: rounds,
  );
}

void main() {
  group('simulação do modo simples', () {
    test('mede vitória e duração em mesas de 4, 8 e 12 participantes', () {
      const sampleSize = 250;
      const playerCounts = [4, 8, 12];
      const strategies = [
        (
          label: 'mesa casual',
          evidenceSharing: 0.45,
          evidenceVoting: 0.62,
          randomVoting: 0.18,
        ),
        (
          label: 'mesa coordenada',
          evidenceSharing: 0.90,
          evidenceVoting: 0.88,
          randomVoting: 0.10,
        ),
      ];

      for (final strategy in strategies) {
        for (final count in playerCounts) {
          var guestsWins = 0;
          var thiefWins = 0;
          var totalRounds = 0;
          for (var sample = 0; sample < sampleSize; sample++) {
            final result = _simulateSimpleMatch(
              players: count,
              seed:
                  2026121300 +
                  count * 100000 +
                  sample +
                  (strategy.label == 'mesa casual' ? 0 : 5000000),
              evidenceSharing: strategy.evidenceSharing,
              evidenceVoting: strategy.evidenceVoting,
              randomVoting: strategy.randomVoting,
            );
            if (result.guestsWon) {
              guestsWins++;
            } else {
              thiefWins++;
            }
            totalRounds += result.rounds;
          }
          final guestRate = guestsWins / sampleSize;
          final thiefRate = thiefWins / sampleSize;
          final averageRounds = totalRounds / sampleSize;
          // ignore: avoid_print
          print(
            'CIDADE DORME ${strategy.label}, ${count}j: '
            'convidados ${(guestRate * 100).toStringAsFixed(1)}%, '
            'ladrões ${(thiefRate * 100).toStringAsFixed(1)}%, '
            'média ${averageRounds.toStringAsFixed(2)} rodadas.',
          );
          expect(guestsWins + thiefWins, sampleSize);
          expect(averageRounds, greaterThan(0));
          expect(averageRounds, lessThan(30));
        }
      }
    });
  });
}
