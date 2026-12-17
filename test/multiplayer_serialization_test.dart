import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/engine.dart';
import 'package:mansao_dos_segredos/game/models.dart';

Game makeGame({int seed = 712, int players = 6, int nights = 3}) => Game(
  names: [for (var i = 0; i < players; i++) 'Jogador ${i + 1}'],
  maxNights: nights,
  seed: seed,
);

void main() {
  group('snapshot JSON', () {
    test(
      'round-trip preserva segredo, cartas, trajetória e estado aleatório',
      () {
        final original = makeGame(seed: 44, players: 8);
        final detective = original.players.indexWhere(
          (p) => p.role == Role.detetive,
        );
        original.multiplayerPhase = MultiplayerPhase.night;
        original.submitPlayerAction(
          original.players[detective].id,
          type: ActionType.investigarJogador,
          targetPlayerId: original.thief.id,
        );
        final encoded = jsonEncode(original.toJson());
        final restored = Game.fromJson(
          Map<String, dynamic>.from(jsonDecode(encoded) as Map),
        );
        expect(restored.toJson(), original.toJson());
        expect(restored.pendingNightActions, hasLength(1));
        expect(restored.multiplayerPhase, MultiplayerPhase.night);
        expect(restored.thiefPath, original.thiefPath);
        expect(
          restored.players.map((p) => p.cards.length),
          original.players.map((p) => p.cards.length),
        );

        original.resolveNight({});
        restored.resolveNight({});
        expect(restored.eventTitle, original.eventTitle);
        expect(
          restored.players.map((p) => p.inbox),
          original.players.map((p) => p.inbox),
        );
      },
    );

    test('rejeita papéis duplicados, contexto e local de crime inválidos', () {
      final duplicateThief = makeGame().toJson();
      final players = (duplicateThief['players'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      final thiefIndex = players.indexWhere(
        (p) => p['role'] == Role.ladrao.name,
      );
      final otherIndex = (thiefIndex + 1) % players.length;
      players[otherIndex]['role'] = Role.ladrao.name;
      duplicateThief['players'] = players;
      expect(() => Game.fromJson(duplicateThief), throwsFormatException);

      final invalidRoom = makeGame().toJson()..['truthRoom'] = 0;
      expect(() => Game.fromJson(invalidRoom), throwsFormatException);
      final invalidScenario = makeGame().toJson()
        ..['scenario'] = 'Outro cenário';
      expect(() => Game.fromJson(invalidScenario), throwsFormatException);
    });

    test('rejeita submissões pendentes de jogador desconhecido ou expulso', () {
      final foreignAction = makeGame().toJson();
      foreignAction['multiplayerPhase'] = MultiplayerPhase.night.name;
      foreignAction['pendingNightActions'] = [
        {
          'playerId': 'p-desconhecido',
          'action': const NightAction(ActionType.descansar).toJson(),
        },
      ];
      expect(() => Game.fromJson(foreignAction), throwsFormatException);

      final invalidVote = makeGame().toJson();
      invalidVote['multiplayerPhase'] = MultiplayerPhase.day.name;
      final victim = (invalidVote['players'] as List).first;
      final voterId = (invalidVote['players'] as List).last['id'] as String;
      victim['ghost'] = true;
      invalidVote['pendingVotes'] = [
        {'playerId': victim['id'], 'targetId': voterId},
      ];
      expect(() => Game.fromJson(invalidVote), throwsFormatException);
    });
    test('rejeita versão e solução adulterada', () {
      expect(
        () => Game.fromJson({'schemaVersion': 999}),
        throwsFormatException,
      );
      final corrupted = makeGame().toJson()..['truthThief'] = 999;
      expect(() => Game.fromJson(corrupted), throwsFormatException);
    });
  });

  group('não vazamento da solução', () {
    test('abertura e pistas públicas não revelam o nome do objeto roubado', () {
      var sawPublicVisit = false;
      for (var seed = 0; seed < 100; seed++) {
        final game = makeGame(seed: seed);
        expect(
          jsonEncode(game.publicView()),
          isNot(contains(game.stolenObject)),
        );
        game.resolveNight({});
        final viewJson = jsonEncode(game.publicView());
        expect(viewJson, isNot(contains(game.stolenObject)));
        if (game.eventTitle == 'Visita inesperada') {
          sawPublicVisit = true;
          expect(game.eventText, isNot(contains(game.stolenObject)));
        }
      }
      expect(sawPublicVisit, isTrue);
    });
  });
  group('projeções de informação', () {
    test('visão pública não inclui solução, papéis ou cartas privadas', () {
      final game = makeGame(players: 8);
      final view = game.publicView();
      expect(view.containsKey('solution'), isFalse);
      expect(view.containsKey('truthThief'), isFalse);
      expect(view.containsKey('truthRoom'), isFalse);
      expect(view.containsKey('stolenObject'), isFalse);
      expect(jsonEncode(view), isNot(contains(game.stolenObject)));
      final players = (view['players'] as List).cast<Map<String, dynamic>>();
      for (final player in players) {
        expect(player.containsKey('role'), isFalse);
        expect(player.containsKey('character'), isFalse);
        expect(player.containsKey('cards'), isFalse);
      }
      expect(() => jsonEncode(view), returnsNormally);
    });

    test('visão privada contém somente a mão e caixa postal do dono', () {
      final game = makeGame(players: 8);
      final owner = game.players.first;
      final other = game.players.last;
      final view = game.privateViewFor(owner.id);
      final privateData = Map<String, dynamic>.from(view['private'] as Map);
      expect(privateData['role'], owner.role.name);
      final privateCards = (privateData['cards'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      expect(
        privateCards.map((card) => card['label']).toSet(),
        owner.cards.map((card) => card.label).toSet(),
      );
      expect(privateData['inbox'], owner.inbox);
      expect(view.containsKey('truthThief'), isFalse);
      expect(() => game.privateViewFor('intruso'), throwsArgumentError);
      expect(other.id, isNot(owner.id));
    });
  });

  group('ações vinculadas à sessão do jogador', () {
    test('valida papel, alvo, fase e apenas um envio por rodada', () {
      final game = makeGame(players: 6);
      expect(game.startMultiplayer(), isTrue);
      final detective = game.players.firstWhere((p) => p.role == Role.detetive);
      final guest = game.players.firstWhere((p) => p.role == Role.convidado);
      expect(
        game.submitPlayerAction(
          guest.id,
          type: ActionType.investigarJogador,
          targetPlayerId: detective.id,
        ),
        isNotNull,
      );
      expect(
        game.submitPlayerAction(
          detective.id,
          type: ActionType.investigarJogador,
          targetPlayerId: game.thief.id,
        ),
        isNull,
      );
      expect(
        game.submitPlayerAction(detective.id, type: ActionType.descansar),
        isNotNull,
      );
      expect(game.resolveSubmittedNight(), isFalse);
      for (final player in game.players.where((p) => p.id != detective.id)) {
        expect(
          game.submitPlayerAction(player.id, type: ActionType.descansar),
          isNull,
        );
      }
      expect(game.resolveSubmittedNight(), isTrue);
      expect(game.multiplayerPhase, MultiplayerPhase.day);
      expect(
        game.submitPlayerAction(detective.id, type: ActionType.descansar),
        isNotNull,
      );
    });

    test('expulsos e jogadores fora da fase não enviam ações', () {
      final game = makeGame();
      final player = game.players.first;
      expect(
        game.submitPlayerAction(player.id, type: ActionType.descansar),
        isNotNull,
      );
      expect(game.startMultiplayer(), isTrue);
      player.ghost = true;
      expect(
        game.submitPlayerAction(player.id, type: ActionType.descansar),
        isNotNull,
      );
    });
  });

  group('retomada de decisões por fase', () {
    test('restaura votos recebidos parcialmente e conclui a votação', () {
      final game = makeGame(players: 6, nights: 3);
      game.multiplayerPhase = MultiplayerPhase.day;
      final active = game.players.where((p) => !p.ghost).toList();
      final target = active.firstWhere((p) => p.id != game.thief.id);
      final voters = active.where((p) => p.id != target.id).take(2).toList();
      for (final voter in voters) {
        expect(game.submitVote(voter.id, target.id), isNull);
      }
      final restored = Game.fromJson(
        Map<String, dynamic>.from(jsonDecode(jsonEncode(game.toJson())) as Map),
      );
      expect(restored.pendingVotes, hasLength(2));
      for (final player in restored.players.where(
        (p) => !p.ghost && !restored.pendingVotes.containsKey(p.id),
      )) {
        expect(
          restored.submitVote(
            player.id,
            player.id == target.id ? null : target.id,
          ),
          isNull,
        );
      }
      final result = restored.resolveSubmittedVotes();
      expect(result, isNotNull);
      expect(
        result!.expelled,
        target == restored.thief
            ? restored.truthThief
            : restored.players.indexWhere((p) => p.id == target.id),
      );
      expect(restored.multiplayerPhase, MultiplayerPhase.night);
      expect(restored.night, 2);
    });

    test('restaura escolhas parciais da perseguição final', () {
      final game = makeGame(players: 6, nights: 3);
      game.multiplayerPhase = MultiplayerPhase.chase;
      final active = game.players.where((p) => !p.ghost).toList();
      final first = active.first;
      expect(game.submitChaseChoice(first.id, 1), isNull);
      final restored = Game.fromJson(
        Map<String, dynamic>.from(jsonDecode(jsonEncode(game.toJson())) as Map),
      );
      expect(restored.pendingChaseChoices, hasLength(1));
      for (final player in restored.players.where(
        (p) => !p.ghost && !restored.pendingChaseChoices.containsKey(p.id),
      )) {
        expect(restored.submitChaseChoice(player.id, 1), isNull);
      }
      expect(restored.resolveSubmittedChase(), isTrue);
      expect(restored.over, isTrue);
      expect(restored.multiplayerPhase, MultiplayerPhase.ended);
    });
  });
  group('acusações autenticadas', () {
    test('jogador ativo pode acusar uma vez e estado persiste', () {
      final game = makeGame(players: 6);
      game.multiplayerPhase = MultiplayerPhase.day;
      final accuser = game.players.firstWhere((p) => p.id != game.thief.id);
      final suspect = game.players.firstWhere(
        (p) => p.id != game.thief.id && p.id != accuser.id,
      );
      final submission = game.submitPlayerAccusation(
        accuser.id,
        suspectId: suspect.id,
        room: game.truthRoom,
        object: game.stolenObject,
      );
      expect(submission.error, isNull);
      expect(submission.result!.correct, isFalse);
      expect(game.submittedAccusations, contains(accuser.id));
      final restored = Game.fromJson(
        Map<String, dynamic>.from(jsonDecode(jsonEncode(game.toJson())) as Map),
      );
      expect(restored.submittedAccusations, contains(accuser.id));
      final repeated = restored.submitPlayerAccusation(
        accuser.id,
        suspectId: suspect.id,
        room: game.truthRoom,
        object: game.stolenObject,
      );
      expect(repeated.error, isNotNull);
    });

    test('acusação correta encerra imediatamente e expõe a solução', () {
      final game = makeGame(players: 6);
      game.multiplayerPhase = MultiplayerPhase.day;
      final accuser = game.players.firstWhere((p) => p.id != game.thief.id);
      final submission = game.submitPlayerAccusation(
        accuser.id,
        suspectId: game.thief.id,
        room: game.truthRoom,
        object: game.stolenObject,
      );
      expect(submission.error, isNull);
      expect(submission.result!.correct, isTrue);
      expect(game.over, isTrue);
      expect(game.multiplayerPhase, MultiplayerPhase.ended);
      expect(game.publicView().containsKey('solution'), isTrue);
    });
  });
  group('votação e perseguição por participante', () {
    test('cada participante envia um voto e resolução aguarda os ativos', () {
      final game = makeGame(players: 6, nights: 3);
      game.startMultiplayer();
      for (final player in game.players) {
        expect(
          game.submitPlayerAction(player.id, type: ActionType.descansar),
          isNull,
        );
      }
      expect(game.resolveSubmittedNight(), isTrue);
      final active = game.players.where((p) => !p.ghost).toList();
      final target = active.firstWhere((p) => p.id != game.thief.id);
      expect(game.submitVote(target.id, game.thief.id), isNull);
      expect(game.submitVote(target.id, null), isNotNull);
      expect(game.resolveSubmittedVotes(), isNull);
      for (final player in active.where((p) => p.id != target.id)) {
        expect(game.submitVote(player.id, target.id), isNull);
      }
      expect(game.resolveSubmittedVotes(), isNotNull);
      expect(game.multiplayerPhase, MultiplayerPhase.night);
      expect(game.night, 2);
    });

    test(
      'perseguição exige escolha válida de todos os participantes ativos',
      () {
        final game = makeGame(players: 6, nights: 3);
        game.multiplayerPhase = MultiplayerPhase.chase;
        final active = game.players.where((p) => !p.ghost).toList();
        for (final player in active) {
          expect(game.submitChaseChoice(player.id, 0), isNull);
          expect(game.submitChaseChoice(player.id, 1), isNotNull);
        }
        expect(game.resolveSubmittedChase(), isTrue);
        expect(game.over, isTrue);
        expect(game.multiplayerPhase, MultiplayerPhase.ended);
      },
    );
  });
}
