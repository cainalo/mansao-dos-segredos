import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/content.dart';
import 'package:mansao_dos_segredos/game/engine.dart';
import 'package:mansao_dos_segredos/game/models.dart';

class _SimulationResult {
  const _SimulationResult({
    required this.investigatorsWon,
    required this.rounds,
    required this.ending,
  });

  final bool investigatorsWon;
  final int rounds;
  final String ending;
}

int _pick(Random random, List<int> values) =>
    values[random.nextInt(values.length)];

List<int> _availablePlayers(Game game, int except) => [
      for (var i = 0; i < game.players.length; i++)
        if (i != except && !game.players[i].ghost) i,
    ];

NightAction _guestAction(
  Game game,
  Random random,
  int player,
  Set<int> privateRoomHints,
  int? publicRoomHint,
) {
  final followTargets = _availablePlayers(game, player);
  if (followTargets.isNotEmpty && random.nextDouble() < 0.35) {
    return NightAction(
      ActionType.seguir,
      targetPlayer: _pick(random, followTargets),
    );
  }

  final hints = <int>{
    ...privateRoomHints,
    ?publicRoomHint,
  };
  final room = hints.isNotEmpty && random.nextDouble() < 0.65
      ? _pick(random, hints.toList())
      : random.nextInt(rooms.length);
  return NightAction(ActionType.vasculhar, targetRoom: room);
}

_SimulationResult _simulateMatch({
  required int playerCount,
  required int nights,
  required int seed,
  required double suspectVoteProbability,
  required double detectivePlayerProbability,
  required double uninformedVoteProbability,
}) {
  final random = Random(seed);
  final game = Game(
    names: [for (var i = 0; i < playerCount; i++) 'Jogador ${i + 1}'],
    maxNights: nights,
    rng: random,
  );

  final privateRoomHints = [
    for (var i = 0; i < playerCount; i++) <int>{},
  ];
  final lastDetectiveTarget = <int, int>{};
  int? publiclySuspectedPlayer;
  int? latestPublicRoomHint;
  var roundsPlayed = 0;

  while (!game.over && game.night <= game.maxNights) {
    roundsPlayed++;

    // Cada participante lê as informações privadas que recebeu e as anota.
    // A testemunha pode usar seus cômodos conhecidos; os demais não recebem
    // automaticamente as pistas privadas de outra pessoa.
    for (var i = 0; i < playerCount; i++) {
      for (final message in game.players[i].inbox) {
        if (message.startsWith('Rumor contraditório:')) continue;
        for (var room = 0; room < rooms.length; room++) {
          if (message.contains(rooms[room].name)) {
            privateRoomHints[i].add(room);
          }
        }
      }
      game.players[i].inbox.clear();
    }

    final actions = <int, NightAction>{};
    var thiefSpecial = ThiefSpecial.nenhum;
    int? thiefTarget;

    for (var i = 0; i < playerCount; i++) {
      final player = game.players[i];

      if (i == game.truthThief) {
        final destinations =
            game.reachable(game.thiefRoom, game.thiefMoveAllowance).toList();
        final destination = _pick(random, destinations);
        final roll = random.nextDouble();

        if (game.night >= 2 && roll < 0.18) {
          thiefSpecial = ThiefSpecial.roubar;
        } else if (roll < 0.42) {
          thiefSpecial = ThiefSpecial.plantarPista;
        } else if (roll < 0.72) {
          thiefSpecial = ThiefSpecial.silenciar;
          final targets = _availablePlayers(game, i);
          final activeDetectives = targets
              .where((target) =>
                  game.players[target].role == Role.detetive &&
                  !game.players[target].silenced &&
                  game.memoryLossPlayer != target)
              .toList();
          if (activeDetectives.isNotEmpty) {
            thiefTarget = _pick(random, activeDetectives);
          } else if (targets.isNotEmpty) {
            thiefTarget = _pick(random, targets);
          } else {
            thiefSpecial = ThiefSpecial.nenhum;
          }
        }

        actions[i] = NightAction(
          ActionType.mover,
          targetRoom: destination,
        );
        continue;
      }

      if (player.silenced || game.memoryLossPlayer == i) {
        player.silenced = false;
        actions[i] = const NightAction(ActionType.descansar);
        continue;
      }

      if (player.ghost) {
        actions[i] = NightAction(
          ActionType.dicaFantasma,
          targetRoom: random.nextInt(game.ghostTips().length),
        );
        continue;
      }

      switch (player.role) {
        case Role.detetive:
          var targets = _availablePlayers(game, i);
          if (targets.length > 1 &&
              lastDetectiveTarget.containsKey(i)) {
            targets = targets
                .where((target) => target != lastDetectiveTarget[i])
                .toList();
          }
          if (targets.isEmpty) {
            actions[i] = const NightAction(ActionType.descansar);
          } else if (random.nextDouble() < detectivePlayerProbability) {
            final target = _pick(random, targets);
            lastDetectiveTarget[i] = target;
            actions[i] = NightAction(
              ActionType.investigarJogador,
              targetPlayer: target,
            );
          } else {
            final hintedRooms = <int>{
              ...privateRoomHints[i],
              ?latestPublicRoomHint,
            };
            final room = hintedRooms.isNotEmpty && random.nextDouble() < 0.65
                ? _pick(random, hintedRooms.toList())
                : random.nextInt(rooms.length);
            actions[i] = NightAction(
              ActionType.investigarComodo,
              targetRoom: room,
            );
          }
        case Role.guardiao:
          final targets = _availablePlayers(game, i);
          if (targets.isNotEmpty && random.nextDouble() < 0.65) {
            actions[i] = NightAction(
              ActionType.proteger,
              targetPlayer: _pick(random, targets),
            );
          } else {
            actions[i] = _guestAction(
              game,
              random,
              i,
              privateRoomHints[i],
              latestPublicRoomHint,
            );
          }
        case Role.mordomo:
          final hints = <int>{
            ...privateRoomHints[i],
            ?latestPublicRoomHint,
          };
          actions[i] = NightAction(
            ActionType.vigiarComodo,
            targetRoom: hints.isNotEmpty && random.nextBool()
                ? _pick(random, hints.toList())
                : random.nextInt(rooms.length),
          );
        case Role.jornalista:
          if (player.cards.isNotEmpty && random.nextDouble() < 0.60) {
            actions[i] = NightAction(
              ActionType.publicar,
              targetRoom: random.nextInt(player.cards.length),
            );
          } else {
            actions[i] = _guestAction(
              game,
              random,
              i,
              privateRoomHints[i],
              latestPublicRoomHint,
            );
          }
        case Role.cumplice:
          if (!game.divertUsed && random.nextDouble() < 0.45) {
            actions[i] = const NightAction(ActionType.desviar);
          } else {
            actions[i] = _guestAction(
              game,
              random,
              i,
              privateRoomHints[i],
              latestPublicRoomHint,
            );
          }
        case Role.vidente:
          final targets = _availablePlayers(game, i)
              .where((target) => game.players[target].cards.any(
                  (card) => !game.publishedCards.contains(card.label)))
              .toList();
          if (!player.usedVision && targets.isNotEmpty) {
            actions[i] = NightAction(
              ActionType.espiarCarta,
              targetPlayer: _pick(random, targets),
            );
          } else {
            actions[i] = const NightAction(ActionType.descansar);
          }
        case Role.herdeiro:
          final candidates = game.objectsInGame
              .where((object) => !game.publishedCards.contains(object))
              .toList();
          if (!player.usedHeirloom && candidates.isNotEmpty) {
            actions[i] = NightAction(
              ActionType.examinarObjeto,
              targetObject: candidates[random.nextInt(candidates.length)],
            );
          } else {
            actions[i] = const NightAction(ActionType.descansar);
          }
        case Role.colecionador:
          final targets = _availablePlayers(game, i)
              .where((target) => game.players[target].cards.any(
                  (card) => !game.publishedCards.contains(card.label)))
              .toList();
          if (!player.usedCollection && targets.isNotEmpty) {
            actions[i] = NightAction(
              ActionType.furtarCarta,
              targetPlayer: _pick(random, targets),
            );
          } else {
            actions[i] = const NightAction(ActionType.descansar);
          }
        case Role.testemunha:
        case Role.convidado:
          actions[i] = _guestAction(
            game,
            random,
            i,
            privateRoomHints[i],
            latestPublicRoomHint,
          );
        case Role.ladrao:
          // Tratado antes do switch: o ladrão escolhe movimento e ação especial.
          actions[i] = const NightAction(ActionType.descansar);
      }
    }

    game.resolveNight(
      actions,
      thiefSpecial: thiefSpecial,
      thiefTarget: thiefTarget,
    );
    if (game.over) break;

    // Na discussão, evidências privadas podem ser compartilhadas pelo grupo.
    // O grupo não tem certeza absoluta: a adesão ao suspeito é probabilística.
    for (var i = 0; i < playerCount; i++) {
      final action = actions[i];
      if (action == null) continue;
      final messages = game.players[i].inbox;
      if (action.type == ActionType.investigarJogador) {
        final foundSuspicion =
            messages.any((message) => message.contains('é SUSPEITO'));
        final foundInnocence =
            messages.any((message) => message.contains('parece inocente'));
        if (foundSuspicion) {
          publiclySuspectedPlayer = action.targetPlayer;
        } else if (foundInnocence &&
            publiclySuspectedPlayer == action.targetPlayer) {
          publiclySuspectedPlayer = null;
        }
      }
      if (action.type == ActionType.seguir &&
          messages.any((message) => message.contains('comportamento dela'))) {
        publiclySuspectedPlayer = action.targetPlayer;
      }
    }

    for (final news in game.morningNews) {
      if (news.contains('perto de ')) {
        for (var room = 0; room < rooms.length; room++) {
          if (news.contains('perto de ${rooms[room].name}')) {
            latestPublicRoomHint = room;
          }
        }
      }
    }

    final votes = <int, int?>{};
    for (var voter = 0; voter < playerCount; voter++) {
      final targets = _availablePlayers(game, voter);
      if (targets.isEmpty) {
        votes[voter] = null;
      } else if (publiclySuspectedPlayer != null &&
          targets.contains(publiclySuspectedPlayer) &&
          random.nextDouble() < suspectVoteProbability) {
        votes[voter] = publiclySuspectedPlayer;
      } else if (publiclySuspectedPlayer == null &&
          random.nextDouble() < uninformedVoteProbability) {
        // A interface permite abstenção: sem uma suspeita compartilhada,
        // não presumimos que todos inventem um alvo aleatório.
        votes[voter] = _pick(random, targets);
      } else {
        votes[voter] = null;
      }
    }
    game.vote(votes);
    if (game.over) break;

    if (game.isLastNight) {
      // O ladrão escolhe primeiro um destino possível na fuga. Depois, os
      // investigadores cercam com as informações públicas e privadas que têm.
      final destinations =
          game.reachable(game.thiefRoom, 2).toList();
      final thiefChoice = _pick(random, destinations);
      final guards = <int, int>{};
      for (var i = 0; i < playerCount; i++) {
        if (i == game.truthThief || game.players[i].ghost) continue;
        final useHint = latestPublicRoomHint != null &&
            random.nextDouble() < 0.60;
        guards[i] = useHint
            ? latestPublicRoomHint
            : random.nextInt(rooms.length);
      }
      game.finalChase(thiefChoice, guards);
    } else {
      game.night++;
    }
  }

  expect(game.over, isTrue,
      reason: 'A partida não terminou: $playerCount jogadores, $nights noites.');
  expect(
    game.endReason,
    isNotEmpty,
    reason: 'A partida terminou sem registrar o motivo do desfecho.',
  );
  final ending = game.endReason.contains('votação expulsou')
      ? 'votação'
      : game.endReason.contains('encurralado')
          ? 'cerco'
          : game.endReason.contains('acusação perfeita')
              ? 'acusação'
              : game.endReason.contains('perseguição final')
                  ? 'perseguição'
                  : 'fuga';
  return _SimulationResult(
    investigatorsWon: game.investigatorsWon,
    rounds: roundsPlayed,
    ending: ending,
  );
}

void main() {
  group('simulação de balanceamento', () {
    test('mede vitórias por grupo, duração e estilo de mesa', () {
      const sampleSize = 250;
      const playerCounts = [4, 8, 12];
      const nightOptions = [3, 5, 7];
      const scenarios = [
        (
          label: 'mesa casual',
          suspectVoteProbability: 0.55,
          detectivePlayerProbability: 0.65,
          uninformedVoteProbability: 0.12,
        ),
        (
          label: 'mesa coordenada',
          suspectVoteProbability: 0.85,
          detectivePlayerProbability: 0.90,
          uninformedVoteProbability: 0.35,
        ),
      ];

      for (final scenario in scenarios) {
        for (final players in playerCounts) {
          for (final nights in nightOptions) {
            var investigatorWins = 0;
            var thiefWins = 0;
            var totalRounds = 0;
            final endings = <String, int>{};

            for (var sample = 0; sample < sampleSize; sample++) {
              final result = _simulateMatch(
                playerCount: players,
                nights: nights,
                seed: 2026121300 +
                    players * 100000 +
                    nights * 10000 +
                    sample +
                    (scenario.label == 'mesa casual' ? 0 : 5000000),
                suspectVoteProbability: scenario.suspectVoteProbability,
                detectivePlayerProbability:
                    scenario.detectivePlayerProbability,
                uninformedVoteProbability:
                    scenario.uninformedVoteProbability,
              );
              if (result.investigatorsWon) {
                investigatorWins++;
              } else {
                thiefWins++;
              }
              totalRounds += result.rounds;
              endings[result.ending] = (endings[result.ending] ?? 0) + 1;
            }

            final investigatorRate = investigatorWins / sampleSize;
            final thiefRate = thiefWins / sampleSize;
            final averageRounds = totalRounds / sampleSize;
            final endingSummary = endings.entries
                .map((entry) => '${entry.key}: ${entry.value}')
                .join(', ');
            // Mantém a saída no log do CI para comparar os perfis.
            // ignore: avoid_print
            print(
              'BALANCEAMENTO ${scenario.label}, ${players}j/${nights}n: '
              'investigadores '
              '${(investigatorRate * 100).toStringAsFixed(1)}%, '
              'ladrão ${(thiefRate * 100).toStringAsFixed(1)}%, '
              'média ${averageRounds.toStringAsFixed(2)} rodadas; '
              'finais: $endingSummary.',
            );

            expect(investigatorWins + thiefWins, sampleSize);
            expect(averageRounds, greaterThan(0));
            expect(averageRounds, lessThanOrEqualTo(nights.toDouble()));
          }
        }
      }
    });
  });
}
