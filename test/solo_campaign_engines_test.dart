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
        () => game.accuse(suspectId: 'helena', motiveId: 'fraude', methodId: 'painel'),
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
  });

  group('Linha de Ruptura', () {
    test('a segunda busca revela a bateria e o transmissor exige peças', () {
      final game = ExpeditionGameEngine();
      game.perform('salvage');
      game.perform('salvage');

      expect(game.batteryFound, isTrue);
      expect(game.scrap, 6);
      game.perform('repair');

      expect(game.signal, 20);
      expect(game.scrap, 3);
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
  });
}
