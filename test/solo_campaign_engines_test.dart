import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/solo_campaign_engines.dart';

void main() {
  group('Dossiê Véspera', () {
    test('reúne provas, confronta depoimentos e valida a acusação', () {
      final game = DossierCaseEngine();

      expect(game.canAccuse, isFalse);
      game.inspectScene('portaria');
      game.inspectScene('arquivo');
      game.inspectScene('seguranca');
      game.interrogate('helena');
      game.interrogate('nuno');

      expect(game.evidence.length, greaterThanOrEqualTo(4));
      expect(game.canAccuse, isFalse);
      expect(game.connectEvidence('access', 'fiber'), isTrue);
      expect(game.connectEvidence('ledger', 'note'), isTrue);
      expect(game.connectionCount, 2);
      expect(game.canAccuse, isTrue);

      final verdict = game.accuse(
        suspectId: 'helena',
        motiveId: 'fraude',
        methodId: 'painel',
      );

      expect(verdict.correct, isTrue);
      expect(verdict.score, greaterThanOrEqualTo(70));
      expect(game.completed, isTrue);
    });

    test('rejeita relações que não são sustentadas por evidências', () {
      final game = DossierCaseEngine();
      game.inspectScene('portaria');
      game.inspectScene('arquivo');

      expect(game.connectEvidence('access', 'ledger'), isFalse);
      expect(game.connectionCount, 0);
    });

    test('não permite acusação antes da coleta mínima', () {
      final game = DossierCaseEngine();
      expect(
        () => game.accuse(
          suspectId: 'helena',
          motiveId: 'fraude',
          methodId: 'painel',
        ),
        throwsStateError,
      );
    });

    test('um interrogatório só é registrado uma vez', () {
      final game = DossierCaseEngine();
      final first = game.interrogate('mauro');
      final second = game.interrogate('mauro');

      expect(first.statement, second.statement);
      expect(game.interviewed.length, 1);
    });

    test('rever depoimento atualiza o confronto com novas provas', () {
      final game = DossierCaseEngine();
      final before = game.interrogate('helena');
      expect(before.contradiction, contains('precisa ser confrontada'));

      game.inspectScene('portaria');
      final after = game.interrogate('helena');

      expect(after.contradiction, contains('22h14'));
      expect(game.interviewed.length, 1);
      expect(game.interviews.length, 1);
    });

    test('ligação repetida é reconhecida e não conta duas vezes', () {
      final game = DossierCaseEngine();
      game.inspectScene('portaria');
      game.inspectScene('arquivo');

      expect(game.connectEvidence('access', 'fiber'), isTrue);
      expect(game.isConnected('fiber', 'access'), isTrue);
      expect(game.connectEvidence('fiber', 'access'), isFalse);
      expect(game.connectionCount, 1);
    });

    test('acusação errada não pontua acima de uma correta', () {
      final game = DossierCaseEngine();
      for (final scene in DossierCaseEngine.sceneOrder) {
        game.inspectScene(scene);
      }
      for (final suspect in DossierCaseEngine.suspectNames.keys) {
        game.interrogate(suspect);
      }
      game.connectEvidence('access', 'fiber');
      game.connectEvidence('ledger', 'note');
      game.connectEvidence('lock', 'relay');

      final verdict = game.accuse(
        suspectId: 'mauro',
        motiveId: 'vinganca',
        methodId: 'remoto',
      );

      expect(verdict.correct, isFalse);
      expect(verdict.score, lessThanOrEqualTo(59));
      expect(verdict.grade, 'Conclusão inconclusiva');
    });

    test('progresso salva e retoma sem perder o caso', () {
      final game = DossierCaseEngine();
      game.inspectScene('arquivo');
      game.interrogate('livia');
      game.connectEvidence('ledger', 'note');

      final restored = DossierCaseEngine.fromJson(game.toJson());

      expect(restored.foundEvidence, game.foundEvidence);
      expect(restored.interviewed, game.interviewed);
      expect(restored.connectionCount, 1);
      expect(restored.interviews.single.contradiction, contains('rubrica'));
    });
  });

  group('Linha de Ruptura', () {
    test('a segunda busca revela a bateria e o transmissor exige peças', () {
      final game = ExpeditionGameEngine();
      game.perform('salvage');
      game.perform('salvage');

      expect(game.batteryFound, isTrue);
      expect(game.scrap, 2 * ExpeditionGameEngine.salvageScrapGain);
      game.perform('repair');

      expect(game.signal, ExpeditionGameEngine.repairSignalGain);
      expect(game.scrap, 0);
    });

    test('fecha o dia, aplica consumo e exige decisão nos eventos', () {
      final game = ExpeditionGameEngine();
      game.perform('salvage');
      game.perform('salvage');
      game.perform('rest');

      expect(game.day, 2);
      expect(game.pendingEvent?.title, 'Chuva sobre o acampamento');
      expect(game.water, 5);
      expect(game.food, 4);

      game.chooseEvent('rain');
      expect(game.pendingEvent, isNull);
      expect(game.water, 10);
      expect(game.canAct, isTrue);
    });

    test('não permite reparar sem bateria ou sem peças', () {
      final game = ExpeditionGameEngine();
      expect(() => game.perform('repair'), throwsStateError);
    });

    test('moral cai com o isolamento e zerar encerra a expedição', () {
      final game = ExpeditionGameEngine();
      final moraleBefore = game.morale;
      game.perform('rest');
      game.perform('rest');
      game.perform('rest');
      expect(game.day, 2);
      expect(game.morale, lessThan(moraleBefore + 9));

      game.chooseEvent('rain');
      game.morale = ExpeditionGameEngine.dailyMoraleLoss;
      game.perform('rest');
      game.perform('rest');
      game.perform('rest');
      // Descansar recupera moral; força o limite para validar a derrota.
      game.morale = 0;
      game.perform('water');
      expect(game.status, CampaignStatus.lost);
    });

    test('evento de sinal exige a bateria localizada', () {
      final game = ExpeditionGameEngine();
      // Avança até o dia 6 sem vasculhar destroços.
      for (var day = 1; day <= 5; day++) {
        if (game.pendingEvent != null) {
          game.chooseEvent(game.pendingEvent!.choices.first.id);
        }
        game.perform('water');
        game.perform('food');
        game.perform('rest');
      }
      expect(game.day, 6);
      expect(game.batteryFound, isFalse);
      expect(() => game.chooseEvent('focus'), throwsStateError);
      game.chooseEvent('reserve');
      expect(game.pendingEvent, isNull);
    });

    test('progresso salva, retoma com evento pendente e reinicia', () {
      final game = ExpeditionGameEngine();
      game.perform('salvage');
      game.perform('salvage');
      game.perform('rest');
      expect(game.pendingEvent, isNotNull);

      final restored = ExpeditionGameEngine.fromJson(game.toJson());
      expect(restored.day, 2);
      expect(restored.batteryFound, isTrue);
      expect(restored.pendingEvent?.title, 'Chuva sobre o acampamento');
      expect(restored.water, game.water);

      restored.reset();
      expect(restored.day, 1);
      expect(restored.signal, 0);
      expect(restored.status, CampaignStatus.active);
    });
  });

  group('Conselho de Ferro', () {
    test('cada crise aceita um decreto e a estratégia equilibrada estabiliza o reino', () {
      final game = CouncilGameEngine();

      for (final decision in [
        'negotiate',
        'ration',
        'investigate',
        'tariffs',
        'freeze',
        'works',
        'mediate',
        'trial',
      ]) {
        game.choose(decision);
      }

      expect(game.year, 8);
      expect(game.status, CampaignStatus.won);
      expect(game.authority, greaterThanOrEqualTo(35));
      expect(game.unrest, lessThan(75));
      expect(game.chronicle.length, greaterThan(5));
    });

    test('impede a escolha de decretos fora da crise atual', () {
      final game = CouncilGameEngine();
      expect(() => game.choose('unknown'), throwsArgumentError);
      expect(game.year, 1);
    });

    test('progresso salva, retoma e reinicia o reinado', () {
      final game = CouncilGameEngine();
      game.choose('negotiate');
      game.choose('ration');

      final restored = CouncilGameEngine.fromJson(game.toJson());
      expect(restored.year, 3);
      expect(restored.gold, game.gold);
      expect(restored.authority, game.authority);
      expect(restored.chronicle.length, game.chronicle.length);
      expect(restored.lastChoice?.id, 'ration');

      restored.reset();
      expect(restored.year, 1);
      expect(restored.gold, 55);
      expect(restored.status, CampaignStatus.active);
    });
  });
}
