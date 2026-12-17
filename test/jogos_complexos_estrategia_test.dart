import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/board_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

class _QueueRandom implements Random {
  _QueueRandom(this.values);
  final List<int> values;

  @override
  int nextInt(int max) => values.isEmpty ? 0 : values.removeAt(0) % max;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}

List<RoomPlayer> _players(int count) => [
  for (var i = 1; i <= count; i++)
    RoomPlayer(
      id: 'p$i',
      name: 'Jogador $i',
      token: 't$i',
      isHost: i == 1,
      ready: true,
    ),
];

void main() {
  group('Rastro Sombrio', () {
    test('identidade pública, posição secreta, ficar parado e avistamento', () {
      // Fugitivo = p1 (índice 0); embaralhamento com zeros é determinístico.
      final adapter = RastroSombrioAdapter(random: _QueueRandom([0]));
      adapter.start(_players(2));

      final detectiveView = adapter.viewFor('p2');
      expect(detectiveView['fugitiveName'], 'Jogador 1');
      expect(detectiveView['roundLimit'], 14); // 1 investigador
      final fugitiveEntry = (detectiveView['players'] as List)
          .cast<Map>()
          .firstWhere((p) => p['id'] == 'p1');
      expect(fugitiveEntry['role'], 'fugitivo');
      expect(fugitiveEntry['position'], isNull);

      // Fugitivo fica parado 3 vezes: na terceira, posição é revelada.
      final start = adapter.viewFor('p1')['myPosition'] as int;
      for (var i = 0; i < 3; i++) {
        expect(
          adapter.handleAction('p1', {'kind': 'move', 'to': start}),
          isNull,
        );
        final detPos = adapter.viewFor('p2')['myPosition'] as int;
        expect(
          adapter.handleAction('p2', {'kind': 'move', 'to': detPos}),
          isNull,
        );
      }
      expect(adapter.viewFor('p2')['lastKnownPosition'], start);
      expect(adapter.viewFor('p2')['lastKnownAge'], 0);
      expect(adapter.isFinished, isFalse);
    });

    test('limite de rodadas diminui com mais investigadores', () {
      final adapter = RastroSombrioAdapter(random: _QueueRandom([0]));
      adapter.start(_players(6));
      expect(adapter.viewFor('p1')['roundLimit'], 10);
    });
  });

  group('Territórios', () {
    test('bônus de ataque por tamanho do exército', () {
      expect(TerritoriosAdapter.attackBonus(2), 0);
      expect(TerritoriosAdapter.attackBonus(3), 1);
      expect(TerritoriosAdapter.attackBonus(4), 1);
      expect(TerritoriosAdapter.attackBonus(5), 2);
      expect(TerritoriosAdapter.attackBonus(9), 2);
    });

    test('totais iniciais de tropas iguais mesmo com 5 jogadores', () {
      final adapter = TerritoriosAdapter(random: Random(7));
      adapter.start(_players(5));
      final players = (adapter.viewFor('p1')['players'] as List).cast<Map>();
      final totals = players.map((p) => p['troops'] as int).toSet();
      expect(totals.length, 1);
      expect(adapter.viewFor('p1')['roundLimit'], 20);
      expect(adapter.viewFor('p1')['victoryTerritories'], 10);
    });
  });

  group('Mansão 13', () {
    test('ficar na sala, sugestão pública e caderno sem duplicata', () {
      final adapter = Mansao13Adapter(random: _QueueRandom([0, 0, 0]));
      adapter.start(_players(3));

      expect(adapter.viewFor('p1')['canStay'], isTrue);
      expect(adapter.handleAction('p1', {'kind': 'stay'}), isNull);
      expect(adapter.viewFor('p1')['canSuggest'], isTrue);
      expect(
        adapter.handleAction('p1', {
          'kind': 'suggest',
          'suspect': 1,
          'object': 1,
        }),
        isNull,
      );

      // Ou alguém responde (com contexto público da sugestão) ou a
      // sugestão termina registrada com quem passou.
      final view = adapter.viewFor('p1');
      if (view['phase'] == 'response') {
        final responder = view['responsePlayerName'] as String;
        final responderId = responder == 'Jogador 2' ? 'p2' : 'p3';
        final active = adapter.viewFor(responderId)['activeSuggestion'] as Map;
        expect(active['suggestorName'], 'Jogador 1');
        expect(active['suspectLabel'], isNotEmpty);
        final matching = (adapter.viewFor(responderId)['matchingCards'] as List)
            .cast<Map>();
        expect(
          adapter.handleAction(responderId, {
            'kind': 'show_card',
            'cardId': matching.first['id'],
          }),
          isNull,
        );
        final notebook = (adapter.viewFor('p1')['notebook'] as List)
            .cast<Map>();
        expect(notebook.length, 1);
        expect(notebook.first['fromName'], responder);
      } else {
        final last = view['suggestion'] as Map;
        expect(last['result'], 'nenhuma_carta');
        expect(last['passedNames'], contains('Jogador 2'));
      }
      final after = adapter.viewFor('p1');
      expect(after['unknownSuspects'], inInclusiveRange(1, 5));
    });
  });

  group('Império Urbano', () {
    test('grupo completo dobra o aluguel', () {
      // Dados (valor+1): p1 rola 2 -> casa 2 (Mercado, Bronze) e compra.
      // Depois p1 dá a volta e compra a casa 1 (Praça, Bronze).
      // p2 então cai na casa 2 e paga o dobro de 18.
      final dice = <int>[
        0, 0, // p1: 2 -> casa 2, compra
        0, 0, // p2: 2 -> casa 2, aluguel simples 18
        5, 5, // p1: 12 -> casa 14, passa
        0, 0, // p2: 2 -> casa 4, passa
        5, 4, // p1: 11 -> casa 1 (volta, +200), compra e fecha o grupo
        5, 5, // p2: 12 -> casa 16, passa
        0, 0, // p1: 2 -> casa 3, imposto
        5, 4, // p2: 11 -> casa 3? 16+11=27-24=3 imposto (ajuste abaixo)
      ];
      final adapter = ImperioUrbanoAdapter(random: _QueueRandom(dice));
      adapter.start(_players(2));

      adapter.handleAction('p1', {'kind': 'roll'});
      adapter.handleAction('p1', {'kind': 'buy'});
      adapter.handleAction('p1', {'kind': 'end_turn'});

      adapter.handleAction('p2', {'kind': 'roll'});
      expect(adapter.viewFor('p2')['myMoney'], 1500 - 18);
      adapter.handleAction('p2', {'kind': 'end_turn'});

      adapter.handleAction('p1', {'kind': 'roll'}); // casa 14
      adapter.handleAction('p1', {'kind': 'pass'});
      adapter.handleAction('p1', {'kind': 'end_turn'});

      adapter.handleAction('p2', {'kind': 'roll'}); // casa 4
      adapter.handleAction('p2', {'kind': 'pass'});
      adapter.handleAction('p2', {'kind': 'end_turn'});

      adapter.handleAction('p1', {'kind': 'roll'}); // casa 1, grupo completo
      final pending = adapter.viewFor('p1')['pendingProperty'] as Map;
      expect(pending['group'], 'Bronze');
      expect(pending['groupOwned'], 1);
      adapter.handleAction('p1', {'kind': 'buy'});
      final assets = (adapter.viewFor('p1')['myAssets'] as List).cast<Map>();
      final market = assets.firstWhere((a) => a['index'] == 2);
      expect(market['groupComplete'], isTrue);
      expect(market['rent'], 36); // 18 x2
      adapter.handleAction('p1', {'kind': 'end_turn'});

      // p2 estava na casa 4; rola 12 -> 16, passa; p1 rola 2 -> imposto;
      // p2 rola 11 -> 3 (imposto). Em seguida p2 precisa cair na casa 2:
      // da casa 3, rolar 23 é impossível; então verificamos o aluguel
      // vigente pela visão do tabuleiro.
      final tiles = (adapter.viewFor('p2')['tiles'] as List).cast<Map>();
      expect(tiles[2]['currentRent'], 36);
      expect(tiles[1]['currentRent'], 28); // 14 x2
    });

    test('custo de melhoria cresce e patrimônio usa custo real', () {
      expect(ImperioUrbanoAdapter.houseCost(0), 80);
      expect(ImperioUrbanoAdapter.houseCost(1), 120);
      expect(ImperioUrbanoAdapter.houseCost(2), 160);
      expect(ImperioUrbanoAdapter.housesValue(3), 360);
    });
  });

  group('A Grande Expedição', () {
    test('atalho arriscado tem alvo +1 e chance exibida', () {
      final adapter = GrandeExpedicaoAdapter(random: _QueueRandom([5]));
      adapter.start(_players(2));
      final view = adapter.viewFor('p1');
      expect(view['safeTarget'], 3);
      expect(view['daringTarget'], 4);
      expect(view['safeChancePercent'], 67);
      expect(view['daringChancePercent'], 50);
    });

    test('descansar mantém o bônus da bússola', () {
      // p1 falha (dado 1 < 3) e perde vitalidade; p2 prepara e descansa.
      final adapter = GrandeExpedicaoAdapter(random: _QueueRandom([0, 5]));
      adapter.start(_players(2));
      adapter.handleAction('p1', {'kind': 'explore', 'route': 'safe'});
      expect(adapter.viewFor('p2')['health'], 7);
      adapter.handleAction('p2', {'kind': 'prepare'});
      adapter.handleAction('p2', {'kind': 'rest'});
      final view = adapter.viewFor('p1');
      expect(view['health'], 8);
      expect(view['preparedBonus'], 2);
      // p1 usa o bônus: dado 6 + 2 atinge o alvo.
      adapter.handleAction('p1', {'kind': 'explore', 'route': 'safe'});
      expect(adapter.viewFor('p2')['stage'], 2);
    });
  });
}
