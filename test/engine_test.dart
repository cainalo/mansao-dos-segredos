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

bool canSearch(Role role) => switch (role) {
      Role.guardiao ||
      Role.jornalista ||
      Role.cumplice ||
      Role.testemunha ||
      Role.convidado => true,
      _ => false,
    };

void main() {
  group('sorteio e papéis', () {
    test('papéis escalam de 4 a 12 jogadores', () {
      for (var n = 4; n <= 12; n++) {
        final roles = Game.rolesFor(n);
        expect(roles.length, n);
        expect(roles.where((r) => r == Role.ladrao).length, 1);
        expect(roles.where((r) => r == Role.detetive).length, 1);
        expect(roles.contains(Role.cumplice), n >= 8);
        expect(roles.contains(Role.vidente), n >= 10);
        expect(roles.contains(Role.herdeiro), n >= 11);
        expect(roles.contains(Role.colecionador), n >= 12);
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
          if (i != g.truthThief && canSearch(g.players[i].role)) i,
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
      final target2 = [
        for (var i = 0; i < g2.players.length; i++)
          if (i != guard && i != g2.truthThief) i,
      ].first;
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

    test('motor rejeita ações incompatíveis, fantasmas e alvos inválidos', () {
      final g = makeGame(8);
      final detective = g.players.indexWhere((p) => p.role == Role.detetive);
      final accomplice = g.players.indexWhere((p) => p.role == Role.cumplice);
      final guest = g.players.indexWhere((p) => p.role == Role.convidado);
      g.players[detective].silenced = true;
      g.players[accomplice].ghost = true;

      expect(
        () => g.resolveNight(
          {
            -1: const NightAction(ActionType.desviar),
            g.players.length: const NightAction(
              ActionType.vasculhar,
              targetRoom: 99,
            ),
            detective: NightAction(
              ActionType.investigarJogador,
              targetPlayer: 99,
            ),
            accomplice: const NightAction(ActionType.desviar),
            guest: const NightAction(ActionType.vigiarComodo, targetRoom: 0),
            (g.truthThief + 1) % g.players.length:
                const NightAction(ActionType.vasculhar),
          },
          thiefSpecial: ThiefSpecial.silenciar,
          thiefTarget: 999,
        ),
        returnsNormally,
      );

      expect(g.divertUsed, isFalse);
      expect(g.players[detective].silenced, isFalse);
      expect(g.players[detective].investigations, 0);
      expect(
        g.players[detective].inbox.any((m) => m.contains('SUSPEITO')),
        isFalse,
      );
      expect(
        g.players[guest].inbox.any((message) =>
            message.startsWith('Ninguém passou por ') ||
            message.startsWith('Estiveram em ')),
        isFalse,
      );
    });

    test('fantasma não pode executar ação do papel que tinha em vida', () {
      final g = makeGame(8);
      final detective = g.players.indexWhere((p) => p.role == Role.detetive);
      g.players[detective].ghost = true;
      g.resolveNight({
        detective: NightAction(
          ActionType.investigarJogador,
          targetPlayer: g.truthThief,
        ),
      });
      expect(g.players[detective].investigations, 0);
      expect(
        g.players[detective].inbox.any((m) => m.startsWith('Investigação:')),
        isFalse,
      );
    });

    test('movimento inválido não altera a posição observada pelo mordomo', () {
      final g = makeGame(8);
      final start = g.thiefRoom;
      final farRooms = g.reachable(start, 2).where(
        (room) => room != start && !g.neighbors(start).contains(room),
      );
      expect(farRooms, isNotEmpty);
      final invalidDestination = farRooms.first;
      final butler = g.players.indexWhere((p) => p.role == Role.mordomo);
      g.players[butler].inbox.clear();

      g.resolveNight({
        g.truthThief: NightAction(
          ActionType.mover,
          targetRoom: invalidDestination,
        ),
        butler: NightAction(
          ActionType.vigiarComodo,
          targetRoom: invalidDestination,
        ),
      });

      expect(g.thiefRoom, start);
      final report = g.players[butler].inbox.singleWhere(
        (message) =>
            message.startsWith('Ninguém passou por ') ||
            message.startsWith('Estiveram em '),
      );
      expect(report, isNot(contains(g.thief.name)));
    });

    test('somente cúmplice vivo pode desviar e o desvio não se repete', () {
      final wrongRole = makeGame(8);
      final detective = wrongRole.players.indexWhere((p) => p.role == Role.detetive);
      final guest = wrongRole.players.indexWhere((p) => p.role == Role.convidado);
      wrongRole.resolveNight({
        detective: NightAction(
          ActionType.investigarJogador,
          targetPlayer: wrongRole.truthThief,
        ),
        guest: const NightAction(ActionType.desviar),
      });
      expect(wrongRole.divertUsed, isFalse);
      expect(
        wrongRole.players[detective].inbox.any((m) => m.contains('SUSPEITO')),
        isTrue,
      );

      final ghostAccomplice = makeGame(8);
      final detective2 = ghostAccomplice.players.indexWhere(
        (p) => p.role == Role.detetive,
      );
      final accomplice = ghostAccomplice.players.indexWhere(
        (p) => p.role == Role.cumplice,
      );
      ghostAccomplice.players[accomplice].ghost = true;
      ghostAccomplice.resolveNight({
        detective2: NightAction(
          ActionType.investigarJogador,
          targetPlayer: ghostAccomplice.truthThief,
        ),
        accomplice: const NightAction(ActionType.desviar),
      });
      expect(ghostAccomplice.divertUsed, isFalse);
      expect(
        ghostAccomplice.players[detective2].inbox.any((m) => m.contains('SUSPEITO')),
        isTrue,
      );

      final used = makeGame(8);
      final detective3 = used.players.indexWhere((p) => p.role == Role.detetive);
      final accomplice3 = used.players.indexWhere((p) => p.role == Role.cumplice);
      used.divertUsed = true;
      used.resolveNight({
        detective3: NightAction(
          ActionType.investigarJogador,
          targetPlayer: used.truthThief,
        ),
        accomplice3: const NightAction(ActionType.desviar),
      });
      expect(used.divertUsed, isTrue);
      expect(
        used.players[detective3].inbox.any((m) => m.contains('SUSPEITO')),
        isTrue,
      );
    });

    test('pista falsa esconde o ladrão apenas na noite em que é plantada', () {
      final planted = makeGame(8);
      final detective = planted.players.indexWhere((p) => p.role == Role.detetive);
      final thief = planted.truthThief;
      planted.resolveNight(
        {
          detective: NightAction(
            ActionType.investigarJogador,
            targetPlayer: thief,
          ),
        },
        thiefSpecial: ThiefSpecial.plantarPista,
      );
      expect(
        planted.players[detective].inbox.any((m) => m.contains('parece inocente')),
        isTrue,
      );

      final ordinary = makeGame(8);
      final ordinaryDetective =
          ordinary.players.indexWhere((p) => p.role == Role.detetive);
      ordinary.resolveNight({
        ordinaryDetective: NightAction(
          ActionType.investigarJogador,
          targetPlayer: ordinary.truthThief,
        ),
      });
      expect(
        ordinary.players[ordinaryDetective].inbox.any((m) => m.contains('SUSPEITO')),
        isTrue,
      );
    });
    test('investigar o inocente acusado pela pista plantada gera falso suspeito', () {
      var verified = false;
      for (var seed = 0; seed < 500 && !verified; seed++) {
        final g = makeGame(8, seed: seed);
        final detective = g.players.indexWhere((p) => p.role == Role.detetive);
        final possibleDecoys = [
          for (var i = 0; i < g.players.length; i++)
            if (i != g.truthThief && i != detective) i,
        ];
        final target = possibleDecoys.first;
        g.resolveNight(
          {
            detective: NightAction(
              ActionType.investigarJogador,
              targetPlayer: target,
            ),
          },
          thiefSpecial: ThiefSpecial.plantarPista,
        );
        final wasPlanted = g.morningNews.any(
          (news) => news.contains('iniciais de ${g.players[target].character}'),
        );
        if (wasPlanted) {
          expect(
            g.players[detective].inbox.any((m) => m.contains('SUSPEITO')),
            isTrue,
          );
          verified = true;
        }
      }
      expect(verified, isTrue);
    });
    test('evento surpresa é sorteado a cada manhã', () {
      final g = makeGame(6);
      g.resolveNight({});
      expect(g.eventTitle, isNotEmpty);
    });

    test('os doze novos eventos produzem efeitos observáveis', () {
      const expected = {
        'Ronda dos guardas',
        'Bilhete da governanta',
        'Herança inesperada',
        'Escândalo na varanda',
        'Juramento de silêncio',
        'Janela iluminada',
        'Baile de máscaras',
        'Diário rasgado',
        'Voto suspenso',
        'Relógio enlouquecido',
        'Conselho dos fantasmas',
        'Rumor contraditório',
      };
      final discovered = <String>{};
      for (var seed = 0; seed < 5000 && discovered.length < expected.length; seed++) {
        final g = makeGame(4, seed: seed);
        final reputations = [for (final p in g.players) p.reputation];
        final locations = Map<int, int>.from(g.lastLocation);
        final cardCount = g.players.fold<int>(0, (sum, p) => sum + p.cards.length);
        g.resolveNight({});
        switch (g.eventTitle) {
          case 'Ronda dos guardas':
            expect(g.protectedNextNight, hasLength(1));
            discovered.add(g.eventTitle);
          case 'Bilhete da governanta':
            expect(g.players.any((p) => p.inbox.any(
                (m) => m.startsWith('Bilhete da governanta:'))), isTrue);
            discovered.add(g.eventTitle);
          case 'Herança inesperada':
            expect(g.players.asMap().entries.any(
                (e) => e.value.reputation == reputations[e.key] + 1), isTrue);
            discovered.add(g.eventTitle);
          case 'Escândalo na varanda':
            expect(g.players.asMap().entries.any(
                (e) => e.value.reputation == reputations[e.key] - 1), isTrue);
            discovered.add(g.eventTitle);
          case 'Juramento de silêncio':
            expect(g.silenceBlockedNextNight, isTrue);
            discovered.add(g.eventTitle);
          case 'Janela iluminada':
            expect(g.morningNews.any((m) =>
                m.contains('perto de ${rooms[g.thiefRoom].name}')), isTrue);
            discovered.add(g.eventTitle);
          case 'Baile de máscaras':
            expect(g.lastLocation.entries.any(
                (e) => e.value != locations[e.key]), isTrue);
            discovered.add(g.eventTitle);
          case 'Diário rasgado':
            final afterCount = g.players.fold<int>(0, (sum, p) => sum + p.cards.length);
            expect(afterCount, cardCount - 1);
            expect(g.publishedCards, isNotEmpty);
            discovered.add(g.eventTitle);
          case 'Voto suspenso':
            expect(g.votersSuspendedToday, hasLength(1));
            discovered.add(g.eventTitle);
          case 'Relógio enlouquecido':
            expect(g.discussionSeconds, 60);
            discovered.add(g.eventTitle);
          case 'Conselho dos fantasmas':
            expect(g.ghostVotesEmpoweredToday, isTrue);
            discovered.add(g.eventTitle);
          case 'Rumor contraditório':
            expect(g.players.any((p) => p.inbox.any(
                (m) => m.startsWith('Rumor contraditório:'))), isTrue);
            discovered.add(g.eventTitle);
        }
      }
      expect(discovered, expected);
    });

    test('proteção, suspensão e voto dos fantasmas são aplicados', () {
      final protected = makeGame(8);
      final protectedTarget = (protected.truthThief + 1) % protected.players.length;
      protected.protectedNextNight.add(protectedTarget);
      protected.resolveNight(
        {},
        thiefSpecial: ThiefSpecial.silenciar,
        thiefTarget: protectedTarget,
      );
      expect(protected.players[protectedTarget].silenced, isFalse);
      expect(protected.protectedNextNight, isEmpty);

      final protectedAll = makeGame(8);
      final protectedAllTarget =
          (protectedAll.truthThief + 1) % protectedAll.players.length;
      protectedAll.silenceBlockedNextNight = true;
      protectedAll.resolveNight(
        {},
        thiefSpecial: ThiefSpecial.silenciar,
        thiefTarget: protectedAllTarget,
      );
      expect(protectedAll.players[protectedAllTarget].silenced, isFalse);
      expect(protectedAll.silenceBlockedNextNight, isFalse);

      final voting = makeGame(8);
      final thief = voting.truthThief;
      final suspended = (thief + 1) % voting.players.length;
      final ghost = (thief + 2) % voting.players.length;
      voting.players[ghost].ghost = true;
      voting.votersSuspendedToday.add(suspended);
      voting.ghostVotesEmpoweredToday = true;
      final result = voting.vote({suspended: thief, ghost: thief});
      expect(result.counts, {thief: 2});
      expect(voting.votersSuspendedToday, isEmpty);
      expect(voting.ghostVotesEmpoweredToday, isFalse);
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

    test('interrogatório oferece perguntas contextuais e perguntas de opinião', () {
      final g = makeGame(8, seed: 104);
      final kinds = <String>{};
      var subjectiveCount = 0;

      for (var i = 0; i < 140; i++) {
        final q = g.makeInterrogation(i % g.players.length);
        if (!q.isVerifiable) {
          subjectiveCount++;
          expect(q.options, ['Sim', 'Não', 'Prefiro não dizer']);
          continue;
        }

        expect(q.options, contains(q.truth));
        expect(q.options.toSet().length, q.options.length);
        if (q.question.startsWith('Onde você estava')) {
          kinds.add('localização');
        } else if (q.question.contains('cômodo do crime')) {
          kinds.add('local do crime');
        } else if (q.question.contains('trajeto do ladrão')) {
          kinds.add('trajeto');
        } else if (q.question.contains('mesmo cômodo que')) {
          kinds.add('co-localização');
        } else if (q.question.contains('tocou em')) {
          kinds.add('objeto');
        }
      }

      expect(kinds, containsAll({
        'localização',
        'local do crime',
        'trajeto',
        'co-localização',
        'objeto',
      }));
      expect(subjectiveCount, greaterThan(0));
    });

    test('interrogatório registra mentira verificável', () {
      final g = makeGame(8);
      var lied = false;
      for (var i = 0; i < 100 && !lied; i++) {
        final q = g.makeInterrogation(g.truthThief);
        if (q.isVerifiable) {
          final wrong = q.options.firstWhere(
            (option) => option != q.truth && option != 'Não me lembro',
          );
          lied = g.recordAnswer(g.truthThief, q, wrong);
        }
      }
      expect(lied, isTrue);
      expect(g.contradictions, hasLength(1));
      expect(g.contradictions.single.createdAtNight, g.night);
    });

    test('não me lembro e perguntas sem verdade não criam contradições', () {
      final g = makeGame(8);
      final unverifiable = Interrogation(
        'Você acredita que alguém mentiu?',
        ['Sim', 'Não', 'Prefiro não dizer'],
        null,
      );
      expect(
        g.recordAnswer(g.truthThief, unverifiable, 'Sim'),
        isFalse,
      );

      final remembered = Interrogation(
        'Você esteve no jardim?',
        ['Sim', 'Não', 'Não me lembro'],
        'Sim',
      );
      expect(
        g.recordAnswer(g.truthThief, remembered, 'Não me lembro'),
        isFalse,
      );
      expect(g.contradictions, isEmpty);
    });

    test('contradições são reveladas da mais antiga, uma por manhã seguinte', () {
      final g = makeGame(8, seed: 205);
      final target = g.truthThief;
      var recorded = 0;

      for (var i = 0; i < 200 && recorded < 2; i++) {
        final q = g.makeInterrogation(target);
        if (!q.isVerifiable) continue;
        final wrong = q.options.firstWhere(
          (option) => option != q.truth && option != 'Não me lembro',
        );
        expect(g.recordAnswer(target, q, wrong), isTrue);
        recorded++;
      }
      expect(g.contradictions, hasLength(2));
      expect(g.contradictions.every((c) => c.createdAtNight == g.night), isTrue);

      // A contradição ainda não pode vazar na manhã do mesmo dia.
      g.resolveNight({});
      expect(g.morningNews.where((n) => n.startsWith('Contradição!')), isEmpty);
      expect(g.contradictions.every((c) => !c.revealed), isTrue);

      // Na manhã seguinte aparece só a primeira; a outra permanece escondida.
      g.night++;
      g.resolveNight({});
      expect(
        g.morningNews.where((n) => n.startsWith('Contradição!')).length,
        1,
      );
      expect(g.contradictions.where((c) => c.revealed).length, 1);

      // A segunda é revelada na manhã posterior, em ordem de criação.
      g.night++;
      g.resolveNight({});
      expect(
        g.morningNews.where((n) => n.startsWith('Contradição!')).length,
        1,
      );
      expect(g.contradictions.every((c) => c.revealed), isTrue);
    });

    test('interrogatório rejeita alvo inválido', () {
      final g = makeGame(8);
      expect(() => g.makeInterrogation(-1), throwsArgumentError);
      expect(
        () => g.makeInterrogation(g.players.length),
        throwsArgumentError,
      );
    });
  });

  group('perseguição final e placar', () {
    test('cerco no cômodo certo pega o ladrão; errado ele escapa', () {
      final g = makeGame(8);
      final firstGuard = (g.truthThief + 1) % g.players.length;
      final caught = g.finalChase(g.thiefRoom, {firstGuard: g.thiefRoom});
      expect(caught, isTrue);
      expect(g.investigatorsWon, isTrue);

      final g2 = makeGame(8);
      final other = (g2.thiefRoom + 3) % rooms.length;
      final firstGuard2 = (g2.truthThief + 1) % g2.players.length;
      final secondGuard2 = (g2.truthThief + 2) % g2.players.length;
      final caught2 = g2.finalChase(
        g2.thiefRoom,
        {firstGuard2: other, secondGuard2: other},
      );
      expect(caught2, isFalse);
      expect(g2.investigatorsWon, isFalse);
    });

    test('a perseguição final não aceita o ladrão como próprio guarda', () {
      final g = makeGame(8);
      expect(
        g.finalChase(g.thiefRoom, {g.truthThief: g.thiefRoom}),
        isFalse,
      );
      expect(g.investigatorsWon, isFalse);
    });

    test('placar final ordena jogadores por pontos', () {
      final g = makeGame(8);
      final firstGuard = (g.truthThief + 1) % g.players.length;
      g.finalChase(g.thiefRoom, {firstGuard: g.thiefRoom});
      final ranking = g.ranking();
      expect(ranking.length, g.players.length);
      for (var i = 1; i < ranking.length; i++) {
        expect(g.players[ranking[i - 1]].points,
            greaterThanOrEqualTo(g.players[ranking[i]].points));
      }
    });
  });

  group('conteúdo procedural e equilíbrio', () {
    test('catálogos têm variedade e entradas únicas', () {
      expect(characters.length, greaterThanOrEqualTo(60));
      expect(professions.length, greaterThanOrEqualTo(50));
      expect(secrets.length, greaterThanOrEqualTo(50));
      expect(motives.length, greaterThanOrEqualTo(44));
      expect(stolenObjects.length, greaterThanOrEqualTo(40));
      expect(scenarios.length, greaterThanOrEqualTo(20));
      expect(interrogationQuestions.length, greaterThanOrEqualTo(50));
      expect(
        interrogationQuestions.toSet().length,
        interrogationQuestions.length,
      );
      expect(witnessFragments.length, greaterThanOrEqualTo(24));

      expect(characters.map((c) => c.name).toSet().length,
          characters.length);
      expect(witnessFragments.toSet().length, witnessFragments.length);
      expect(
        witnessFragments.every((fragment) =>
            fragment.contains('{comodo}') ||
            fragment.contains('{objeto}') ||
            fragment.contains('{origem}') ||
            fragment.contains('{destino}')),
        isTrue,
      );
      expect(professions.toSet().length, professions.length);
      expect(secrets.toSet().length, secrets.length);
      expect(motives.toSet().length, motives.length);
      expect(stolenObjects.toSet().length, stolenObjects.length);
      expect(scenarios.toSet().length, scenarios.length);
    });

    test('mapas de cenário têm dez cômodos próprios e conexões completas', () {
      expect(scenarioMaps.map((map) => map.id).toSet().length,
          scenarioMaps.length);
      for (final map in scenarioMaps) {
        final game = Game(
          names: [for (var i = 0; i < 8; i++) 'Jogador ${i + 1}'],
          maxNights: 5,
          rng: Random(73),
          mapId: map.id,
        );

        expect(game.mapName, map.name);
        expect(game.venuePhrase, map.venuePhrase);
        expect(game.scenario, isIn(map.storyContexts));
        expect(game.mapRooms, hasLength(10));
        expect(
          game.mapRooms.map((room) => room.name).toSet().length,
          game.mapRooms.length,
        );
        expect(game.mapLinks, isNotEmpty);
        expect(game.reachable(0, game.mapRooms.length).length,
            game.mapRooms.length);
        expect(map.crimeRoomCandidates, contains(game.truthRoom));
        expect(
          game.mapLinks.every((link) =>
              link.length == 2 &&
              link[0] >= 0 &&
              link[1] >= 0 &&
              link[0] < game.mapRooms.length &&
              link[1] < game.mapRooms.length &&
              link[0] != link[1]),
          isTrue,
        );
      }
    });

    test('textos de eventos usam a descrição do cenário ativo', () {
      for (final map in scenarioMaps) {
        final game = Game(
          names: [for (var i = 0; i < 8; i++) 'Jogador ${i + 1}'],
          maxNights: 5,
          rng: Random(91),
          mapId: map.id,
        );
        expect(game.players[game.truthThief].inbox.first,
            contains(map.venuePhrase));
        expect(game.mapName, map.name);
      }
    });

    test('mapa inexistente é rejeitado', () {
      expect(
        () => Game(
          names: [for (var i = 0; i < 4; i++) 'Jogador ${i + 1}'],
          maxNights: 5,
          mapId: 'lua',
        ),
        throwsArgumentError,
      );
    });

    test('Vidente vê uma carta sem removê-la e só pode usar uma vez', () {
      final g = makeGame(10, seed: 100);
      final vidente = g.players.indexWhere((p) => p.role == Role.vidente);
      final target = (vidente + 1) % g.players.length;
      final before = g.players[target].cards.length;

      g.resolveNight({
        vidente: NightAction(ActionType.espiarCarta, targetPlayer: target),
      });
      expect(g.players[vidente].usedVision, isTrue);
      expect(g.players[target].cards.length, before);
      expect(
        g.players[vidente].inbox.any((m) => m.contains('Sua visão revelou')),
        isTrue,
      );

      g.night++;
      g.players[vidente].inbox.clear();
      g.resolveNight({
        vidente: NightAction(ActionType.espiarCarta, targetPlayer: target),
      });
      expect(
        g.players[vidente].inbox.any((m) => m.contains('Sua visão revelou')),
        isFalse,
      );
    });

    test('apagão não consome poderes informativos', () {
      final g = makeGame(11, seed: 101);
      final vidente = g.players.indexWhere((p) => p.role == Role.vidente);
      final heir = g.players.indexWhere((p) => p.role == Role.herdeiro);
      final target = (vidente + 1) % g.players.length;
      g.blackoutNext = true;

      g.resolveNight({
        vidente: NightAction(ActionType.espiarCarta, targetPlayer: target),
        heir: NightAction(
          ActionType.examinarObjeto,
          targetObject: g.stolenObject,
        ),
      });
      expect(g.players[vidente].usedVision, isFalse);
      expect(g.players[heir].usedHeirloom, isFalse);
    });

    test('Herdeiro identifica objeto roubado e usa o poder uma vez', () {
      final g = makeGame(11, seed: 102);
      final heir = g.players.indexWhere((p) => p.role == Role.herdeiro);
      g.resolveNight({
        heir: NightAction(
          ActionType.examinarObjeto,
          targetObject: g.stolenObject,
        ),
      });
      expect(g.players[heir].usedHeirloom, isTrue);
      expect(
        g.players[heir].inbox.any((m) => m.contains('é o objeto roubado')),
        isTrue,
      );

      g.night++;
      g.players[heir].inbox.clear();
      final other = g.objectsInGame.firstWhere((o) => o != g.stolenObject);
      g.resolveNight({
        heir: NightAction(
          ActionType.examinarObjeto,
          targetObject: other,
        ),
      });
      expect(
        g.players[heir].inbox.any((m) => m.contains('não é o objeto roubado')),
        isFalse,
      );
    });

    test('Colecionador furta carta e pontua pelo lado do ladrão', () {
      final g = makeGame(12, seed: 103);
      final collector = g.players.indexWhere((p) => p.role == Role.colecionador);
      final target = (collector + 1) % g.players.length;
      final collectorCards = g.players[collector].cards.length;
      final targetCards = g.players[target].cards.length;
      g.players[target].inbox.clear();

      g.resolveNight({
        collector: NightAction(ActionType.furtarCarta, targetPlayer: target),
      });
      expect(g.players[collector].usedCollection, isTrue);
      expect(g.players[collector].cards.length, collectorCards + 1);
      expect(g.players[target].cards.length, targetCards - 1);
      expect(
        g.players[target].inbox.any((m) => m.contains('Uma carta desapareceu')),
        isTrue,
      );

      g.finalChase(g.thiefRoom, {});
      expect(g.players[collector].points, greaterThanOrEqualTo(3));
    });

    test('sorteios de 4, 8 e 12 jogadores não repetem elementos dos catálogos', () {
      for (final count in [4, 8, 12]) {
        for (var seed = 0; seed < 80; seed++) {
          final g = makeGame(count, seed: seed);
          expect(g.players.map((p) => p.character).toSet().length, count);
          expect(g.players.map((p) => p.profession).toSet().length, count);
          expect(g.players.map((p) => p.secret).toSet().length, count);
          expect(g.players.map((p) => p.motive).toSet().length, count);
          expect(g.objectsInGame, hasLength(8));
          expect(g.objectsInGame.toSet().length, 8);
          expect(g.objectsInGame, contains(g.stolenObject));
        }
      }
    });

    test('perguntas aleatórias combinam com respostas de sim ou não', () {
      expect(
        interrogationQuestions.every((q) => q.startsWith('Você ')),
        isTrue,
      );
      for (var seed = 0; seed < 40; seed++) {
        final g = makeGame(8, seed: seed);
        final target = seed % g.players.length;
        final q = g.makeInterrogation(target);
        if (q.truth == null) {
          expect(q.options, ['Sim', 'Não', 'Prefiro não dizer']);
        }
      }
    });

    test('objetivos secretos correspondem a ações disponíveis para o papel',
        () {
      for (var n = 4; n <= 12; n++) {
        for (var seed = 0; seed < 100; seed++) {
          final g = makeGame(n, seed: seed);
          for (final p in g.players) {
            final compatible = switch (p.objective.type) {
              ObjectiveType.ladraoRoubar ||
              ObjectiveType.ladraoSilenciar =>
                p.role == Role.ladrao,
              ObjectiveType.cumpliceVencer => p.role == Role.cumplice,
              ObjectiveType.videnteEspiar => p.role == Role.vidente,
              ObjectiveType.herdeiroExaminar => p.role == Role.herdeiro,
              ObjectiveType.colecionadorFurtar => p.role == Role.colecionador,
              ObjectiveType.investigar => p.role == Role.detetive,
              ObjectiveType.proteger => p.role == Role.guardiao,
              ObjectiveType.vigiar => p.role == Role.mordomo,
              ObjectiveType.publicarPista => p.role == Role.jornalista,
              ObjectiveType.vasculhar ||
              ObjectiveType.seguir =>
                p.role == Role.guardiao ||
                    p.role == Role.jornalista ||
                    p.role == Role.cumplice ||
                    p.role == Role.testemunha ||
                    p.role == Role.convidado,
              ObjectiveType.sobreviver ||
              ObjectiveType.reputacaoAlta => true,
              ObjectiveType.naoSerExpulso => false,
            };
            expect(compatible, isTrue,
                reason: '${p.role} recebeu ${p.objective.type}');
          }
        }
      }
    });
  });

  group('casos extremos do motor', () {
    test('recusa grupos e durações fora das regras', () {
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
      expect(
        () => Game(
          names: [for (var i = 0; i < 4; i++) 'Jogador $i'],
          maxNights: 4,
        ),
        throwsArgumentError,
      );
    });

    test('tempestade realmente limita o ladrão a um cômodo', () {
      final g = makeGame(8);
      g.night = 3;
      g.stormNext = true;
      final start = g.thiefRoom;
      final twoStepsAway = g
          .reachable(start, 2)
          .where((room) => room != start && !g.neighbors(start).contains(room));
      expect(twoStepsAway, isNotEmpty);

      g.resolveNight({
        g.truthThief: NightAction(
          ActionType.mover,
          targetRoom: twoStepsAway.first,
        ),
      });

      expect(g.thiefRoom, start);
      expect(g.thiefPath, [start]);
      expect(g.stormNext, isFalse);
    });

    test('fragmentos de testemunha citam apenas cômodos do trajeto real', () {
      final g = makeGame(6);
      final witness = g.players.indexWhere((p) => p.role == Role.testemunha);
      g.players[witness].inbox.clear();
      final destination = g.neighbors(g.thiefRoom).first;

      g.resolveNight({
        g.truthThief: NightAction(
          ActionType.mover,
          targetRoom: destination,
        ),
      });

      expect(g.thiefPath, [g.truthRoom, destination]);
      expect(g.players[witness].inbox, hasLength(1));
      final clue = g.players[witness].inbox.single;
      expect(
        g.thiefPath.any((room) => clue.contains(rooms[room].name)),
        isTrue,
      );
    });

    test('pista inicial não inventa um trajeto antes da primeira noite', () {
      final g = makeGame(6);
      final witness = g.players.indexWhere((p) => p.role == Role.testemunha);
      final clue = g.players[witness].inbox.single;

      expect(clue, isNot(contains('{')));
      expect(clue, isNot(contains('{origem}')));
      expect(clue, isNot(contains('{destino}')));
    });

    test('testemunha desmaiada não recebe fragmento secreto', () {
      final g = makeGame(6);
      final witness = g.players.indexWhere((p) => p.role == Role.testemunha);
      g.players[witness].inbox.clear();
      g.memoryLossPlayer = witness;

      g.resolveNight({});

      expect(g.players[witness].inbox, isEmpty);
      expect(g.memoryLossPlayer, isNull);
    });

    test('encurralar encerra a noite sem sortear outro evento', () {
      final g = makeGame(8);
      final searchers = [
        for (var i = 0; i < g.players.length; i++)
          if (i != g.truthThief && canSearch(g.players[i].role)) i,
      ].take(2);
      g.resolveNight({
        for (final i in searchers)
          i: NightAction(
            ActionType.vasculhar,
            targetRoom: g.thiefRoom,
          ),
      });

      expect(g.over, isTrue);
      expect(g.investigatorsWon, isTrue);
      expect(g.eventTitle, isEmpty);
    });

    test('eventos direcionados não quebram quando todos os investigadores são fantasmas', () {
      const targetedEvents = {
        'Ronda dos guardas',
        'Bilhete da governanta',
        'Rumor contraditório',
      };
      final discovered = <String>{};
      for (var seed = 0; seed < 3000 && discovered.length < targetedEvents.length; seed++) {
        final g = makeGame(4, seed: seed);
        for (var i = 0; i < g.players.length; i++) {
          if (i != g.truthThief) g.players[i].ghost = true;
        }
        expect(() => g.resolveNight({}), returnsNormally);
        if (g.eventTitle == 'Ronda dos guardas') {
          expect(g.protectedNextNight, isEmpty);
        } else if (g.eventTitle == 'Bilhete da governanta') {
          expect(
            g.players[g.truthThief].inbox.any(
                (m) => m.startsWith('Bilhete da governanta:')),
            isFalse,
          );
        } else if (g.eventTitle == 'Rumor contraditório') {
          expect(
            g.players[g.truthThief].inbox.any(
                (m) => m.startsWith('Rumor contraditório:')),
            isFalse,
          );
        }
        if (targetedEvents.contains(g.eventTitle)) {
          discovered.add(g.eventTitle);
        }
      }
      expect(discovered, targetedEvents);
    });
    test('eventos reservados a investigadores não beneficiam o cúmplice', () {
      const targetedEvents = {
        'Ronda dos guardas',
        'Bilhete da governanta',
        'Rumor contraditório',
      };
      final discovered = <String>{};

      for (var seed = 0; seed < 3000 && discovered.length < targetedEvents.length; seed++) {
        final g = makeGame(8, seed: seed);
        final accomplice =
            g.players.indexWhere((p) => p.role == Role.cumplice);
        for (var i = 0; i < g.players.length; i++) {
          if (i != g.truthThief && i != accomplice) {
            g.players[i].ghost = true;
          }
        }

        g.resolveNight({});
        if (g.eventTitle == 'Ronda dos guardas') {
          expect(g.protectedNextNight, isEmpty);
        } else if (g.eventTitle == 'Bilhete da governanta') {
          expect(
            g.players[accomplice].inbox.any(
                (m) => m.startsWith('Bilhete da governanta:')),
            isFalse,
          );
        } else if (g.eventTitle == 'Rumor contraditório') {
          expect(
            g.players[accomplice].inbox.any(
                (m) => m.startsWith('Rumor contraditório:')),
            isFalse,
          );
        }
        if (targetedEvents.contains(g.eventTitle)) {
          discovered.add(g.eventTitle);
        }
      }

      expect(discovered, targetedEvents);
    });

    test('entradas inválidas não alteram acusação, votação ou perseguição', () {
      final g = makeGame(4);
      final reputation = g.players[0].reputation;
      final accusation = g.accuse(0, 99, 99, 'Objeto inexistente');
      expect(accusation.correct, isFalse);
      expect(g.accusationsToday, 0);
      expect(g.players[0].reputation, reputation);

      final vote = g.vote({0: 99, 99: 1, 1: 1});
      expect(vote.tie, isTrue);
      expect(vote.counts, isEmpty);

      final validVoteGame = makeGame(4);
      final validVoter = (validVoteGame.truthThief + 1) % 4;
      final validVoterPoints = validVoteGame.players[validVoter].points;
      final validVote = validVoteGame.vote({
        validVoter: validVoteGame.truthThief,
        99: validVoteGame.truthThief,
      });
      expect(validVote.expelled, validVoteGame.truthThief);
      final voter = validVoteGame.players[validVoter];
      final objectiveBonus = switch (voter.objective.type) {
        ObjectiveType.sobreviver || ObjectiveType.naoSerExpulso => 2,
        _ => 0,
      };
      expect(
        voter.points,
        validVoterPoints + 3 + 3 + voter.reputation + objectiveBonus,
      );

      final thiefRoom = g.thiefRoom;
      expect(g.finalChase(99, {0: thiefRoom}), isFalse);
      expect(g.thiefRoom, thiefRoom);
    });
  });

}
