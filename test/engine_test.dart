import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/content.dart';
import 'package:mansao_dos_segredos/game/engine.dart';
import 'package:mansao_dos_segredos/game/models.dart';

Game makeGame(int n, {int nights = 5, int seed = 42}) => Game(
      names: [for (var i = 0; i < n; i++) 'Jogador ${i + 1}'],
      maxNights: nights,
      rng: Random(seed),
    );

void main() {
  group('sorteio e papéis', () {
    test('papéis escalam de 4 a 12 jogadores', () {
      for (var n = 4; n <= 12; n++) {
        final roles = Game.rolesFor(n);
        expect(roles.length, n);
        expect(roles.where((r) => r == Role.ladrao).length, 1);
        expect(roles.where((r) => r == Role.detetive).length, 1);
        expect(roles.contains(Role.cumplice), n >= 8);
      }
    });

    test('partida de 4 e de 12 jogadores é montada', () {
      for (final n in [4, 12]) {
        final g = makeGame(n);
        expect(g.players.length, n);
        expect(g.players[g.truthThief].role, Role.ladrao);
        expect(g.objectsInGame.contains(g.stolenObject), isTrue);
      }
    });

    test('trio verdadeiro não está nas cartas de ninguém', () {
      final g = makeGame(8);
      final labels = [
        for (final p in g.players) ...p.cards.map((c) => c.label),
      ];
      expect(labels.contains(g.players[g.truthThief].character), isFalse);
      expect(labels.contains(rooms[g.truthRoom].name), isFalse);
      expect(labels.contains(g.stolenObject), isFalse);
    });

    test('partidas diferentes geram histórias diferentes', () {
      final a = makeGame(8, seed: 1);
      final b = makeGame(8, seed: 999);
      final same = a.stolenObject == b.stolenObject &&
          a.truthThief == b.truthThief &&
          a.truthRoom == b.truthRoom &&
          a.scenario == b.scenario;
      expect(same, isFalse);
    });
  });

  group('mapa e movimento', () {
    test('cômodos têm vizinhos e alcance respeita passos', () {
      final g = makeGame(6);
      for (var i = 0; i < rooms.length; i++) {
        expect(g.neighbors(i), isNotEmpty);
      }
      final one = g.reachable(0, 1);
      expect(one.contains(0), isTrue);
      for (final n in g.neighbors(0)) {
        expect(one.contains(n), isTrue);
      }
      expect(g.reachable(0, 2).length, greaterThan(one.length));
    });

    test('ladrão se move para cômodo vizinho na resolução da noite', () {
      final g = makeGame(6);
      final dest = g.neighbors(g.thiefRoom).first;
      g.resolveNight({
        g.truthThief: NightAction(ActionType.mover, targetRoom: dest),
      });
      expect(g.thiefRoom, dest);
      expect(g.thiefPath.last, dest);
    });

    test('dois vasculhando o cômodo do ladrão o encurralam', () {
      final g = makeGame(8);
      final others = [
        for (var i = 0; i < g.players.length; i++)
          if (i != g.truthThief) i,
      ];
      g.resolveNight({
        others[0]: NightAction(ActionType.vasculhar, targetRoom: g.thiefRoom),
        others[1]: NightAction(ActionType.vasculhar, targetRoom: g.thiefRoom),
      });
      expect(g.over, isTrue);
      expect(g.investigatorsWon, isTrue);
    });
  });

  group('noite', () {
    test('silenciar funciona e proteção bloqueia', () {
      final g = makeGame(8);
      final target = (g.truthThief + 1) % g.players.length;
      g.resolveNight({}, thiefSpecial: ThiefSpecial.silenciar, thiefTarget: target);
      expect(g.players[target].silenced, isTrue);

      final g2 = makeGame(8);
      final guard = g2.players.indexWhere((p) => p.role == Role.guardiao);
      final target2 = (g2.truthThief + 1) % g2.players.length;
      g2.resolveNight(
        {guard: NightAction(ActionType.proteger, targetPlayer: target2)},
        thiefSpecial: ThiefSpecial.silenciar,
        thiefTarget: target2,
      );
      expect(g2.players[target2].silenced, isFalse);
    });

    test('detetive identifica o ladrão e cúmplice desvia', () {
      final g = makeGame(8);
      final detective =
          g.players.indexWhere((p) => p.role == Role.detetive);
      g.resolveNight({
        detective: NightAction(ActionType.investigarJogador,
            targetPlayer: g.truthThief),
      });
      expect(
        g.players[detective].inbox.any((m) => m.contains('SUSPEITO')),
        isTrue,
      );

      final g2 = makeGame(8);
      final detective2 =
          g2.players.indexWhere((p) => p.role == Role.detetive);
      final accomplice =
          g2.players.indexWhere((p) => p.role == Role.cumplice);
      g2.resolveNight({
        detective2: NightAction(ActionType.investigarJogador,
            targetPlayer: g2.truthThief),
        accomplice: const NightAction(ActionType.desviar),
      });
      expect(
        g2.players[detective2].inbox.any((m) => m.contains('inocente')),
        isTrue,
      );
      expect(g2.divertUsed, isTrue);
    });

    test('evento surpresa é sorteado a cada manhã', () {
      final g = makeGame(6);
      g.resolveNight({});
      expect(g.eventTitle, isNotEmpty);
    });
  });

  group('dia', () {
    test('acusação perfeita vence; errada é desmentida e custa reputação',
        () {
      final g = makeGame(8);
      final accuser = (g.truthThief + 1) % g.players.length;
      final wrongRoom = (g.truthRoom + 1) % rooms.length;
      final repBefore = g.players[accuser].reputation;
      final result = g.accuse(accuser, g.truthThief, wrongRoom, g.stolenObject);
      expect(result.correct, isFalse);
      expect(g.players[accuser].reputation, repBefore - 1);
      expect(g.over, isFalse);

      final g2 = makeGame(8);
      final accuser2 = (g2.truthThief + 1) % g2.players.length;
      final result2 =
          g2.accuse(accuser2, g2.truthThief, g2.truthRoom, g2.stolenObject);
      expect(result2.correct, isTrue);
      expect(g2.over, isTrue);
      expect(g2.investigatorsWon, isTrue);
    });

    test('votação expulsa inocente como fantasma e ladrão encerra', () {
      final g = makeGame(8);
      final innocent = (g.truthThief + 1) % g.players.length;
      final votes = <int, int?>{
        for (var i = 0; i < g.players.length; i++)
          if (i != innocent) i: innocent,
      };
      final result = g.vote(votes);
      expect(result.expelled, innocent);
      expect(g.players[innocent].ghost, isTrue);
      expect(g.over, isFalse);

      final votes2 = <int, int?>{
        for (var i = 0; i < g.players.length; i++)
          if (i != g.truthThief) i: g.truthThief,
      };
      g.vote(votes2);
      expect(g.over, isTrue);
      expect(g.investigatorsWon, isTrue);
    });

    test('empate na votação não expulsa ninguém', () {
      final g = makeGame(6);
      final result = g.vote({0: 1, 1: 0});
      expect(result.tie, isTrue);
      expect(result.expelled, isNull);
    });

    test('interrogatório registra mentira verificável', () {
      final g = makeGame(8);
      // Força pergunta verificável tentando algumas vezes.
      var lied = false;
      for (var i = 0; i < 20 && !lied; i++) {
        final q = g.makeInterrogation(g.truthThief);
        if (q.truth != null) {
          final wrong = q.options.firstWhere((o) => o != q.truth);
          lied = g.recordAnswer(g.truthThief, q, wrong);
        }
      }
      expect(lied, isTrue);
      expect(g.contradictions, isNotEmpty);
    });
  });

  group('perseguição final e placar', () {
    test('cerco no cômodo certo pega o ladrão; errado ele escapa', () {
      final g = makeGame(8);
      final caught = g.finalChase(g.thiefRoom, {0: g.thiefRoom});
      expect(caught, isTrue);
      expect(g.investigatorsWon, isTrue);

      final g2 = makeGame(8);
      final other = (g2.thiefRoom + 3) % rooms.length;
      final caught2 = g2.finalChase(g2.thiefRoom, {0: other, 1: other});
      expect(caught2, isFalse);
      expect(g2.investigatorsWon, isFalse);
    });

    test('placar final ordena jogadores por pontos', () {
      final g = makeGame(8);
      g.finalChase(g.thiefRoom, {0: g.thiefRoom});
      final ranking = g.ranking();
      expect(ranking.length, g.players.length);
      for (var i = 1; i < ranking.length; i++) {
        expect(g.players[ranking[i - 1]].points,
            greaterThanOrEqualTo(g.players[ranking[i]].points));
      }
    });
  });
}
