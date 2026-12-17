/// Testes transversais da revisão de balanceamento (frente BALANCEAMENTO E
/// TESTES TRANSVERSAIS). Cobrem invariantes que devem valer para TODOS os
/// jogos multiplayer do catálogo e para os motores solo de campanha,
/// sem duplicar os testes específicos de cada jogo:
///
/// - limites de jogadores sãos (2..12, min <= max) e ids únicos;
/// - partida começa não encerrada no mínimo e no máximo de jogadores;
/// - visão de cada jogador é JSON serializável (é o que viaja pela rede);
/// - nenhum placar/dinheiro visível começa negativo;
/// - ação de jogador desconhecido é rejeitada com erro, nunca exceção;
/// - a sala respeita min/max do adaptador escolhido;
/// - distribuições iniciais equilibradas (cartas da Mansão 13, territórios,
///   papéis do Cidade Dorme) e grafos simétricos (Rastro/Territórios);
/// - jogos com recurso finito terminam (Expedição, Império Urbano) e
///   recursos nunca ficam negativos durante a partida;
/// - motores solo: placar do Dossiê limitado, recursos da Linha de Ruptura
///   dentro dos limites e todos os caminhos do Conselho terminam.
///
/// Escritos de forma resiliente às frentes que editam os jogos em paralelo:
/// usam só o contrato público (GameAdapter/Room) e invariantes, não valores
/// exatos de pontuação que o balanceamento pode ajustar.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/simple_engine.dart';
import 'package:mansao_dos_segredos/game/solo_campaign_engines.dart';
import 'package:mansao_dos_segredos/multiplayer/board_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/cidade_dorme_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/complete_frase_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/drawing_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/dupla_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/group_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/party_adapters.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> _players(int count) => [
  for (var i = 0; i < count; i++)
    RoomPlayer(
      id: 'p${i + 1}',
      name: 'Pessoa ${i + 1}',
      token: 't${i + 1}',
      isHost: i == 0,
      ready: true,
    ),
];

/// Os 20 jogos multiplayer do catálogo, com semente fixa quando o
/// adaptador aceita [Random] (determinismo nos testes).
List<GameAdapter> _allAdapters() => [
  CidadeDormeAdapter(),
  CompleteFraseAdapter(random: Random(7)),
  SintoniaAdapter(),
  DueloPistasAdapter(random: Random(7)),
  QuizEmEquipeAdapter(random: Random(7)),
  QuizClassicoAdapter(random: Random(7)),
  ForcaCooperativaAdapter(random: Random(7)),
  MimicaRelampagoAdapter(random: Random(7)),
  StopDaTurmaAdapter(random: Random(7)),
  DesenhoRelampagoAdapter(random: Random(7)),
  TelefoneDesenhadoAdapter(),
  InfiltradoAdapter(),
  ContagemSilenciosaAdapter(),
  HistoriaEmCadeiaAdapter(),
  RastroSombrioAdapter(random: Random(7)),
  TerritoriosAdapter(random: Random(7)),
  Mansao13Adapter(random: Random(7)),
  PerfilSecretoAdapter(random: Random(7)),
  ImperioUrbanoAdapter(random: Random(7)),
  GrandeExpedicaoAdapter(random: Random(7)),
];

const _scoreKeys = {
  'score',
  'pontos',
  'money',
  'netWorth',
  'myMoney',
  'myNetWorth',
  'sunScore',
  'moonScore',
  'personalScore',
  'myScore',
  'partnerScore',
};

void _expectNoNegativeScores(Object? value, String path) {
  if (value is Map) {
    for (final entry in value.entries) {
      final key = entry.key.toString();
      if (_scoreKeys.contains(key) && entry.value is num) {
        expect(
          entry.value as num,
          greaterThanOrEqualTo(0),
          reason: '$path.$key não pode ser negativo',
        );
      }
      _expectNoNegativeScores(entry.value, '$path.$key');
    }
  } else if (value is List) {
    for (var i = 0; i < value.length; i++) {
      _expectNoNegativeScores(value[i], '$path[$i]');
    }
  } else if (value is double) {
    expect(value.isFinite, isTrue, reason: '$path deve ser finito');
  }
}

void main() {
  group('transversal: catálogo multiplayer', () {
    test('limites de jogadores sãos e ids únicos nos 20 jogos', () {
      final adapters = _allAdapters();
      expect(adapters, hasLength(20));
      final ids = <String>{};
      for (final adapter in adapters) {
        expect(adapter.gameId, isNotEmpty);
        expect(adapter.title, isNotEmpty, reason: adapter.gameId);
        expect(
          adapter.minPlayers,
          greaterThanOrEqualTo(2),
          reason: adapter.gameId,
        );
        expect(
          adapter.maxPlayers,
          greaterThanOrEqualTo(adapter.minPlayers),
          reason: adapter.gameId,
        );
        expect(
          adapter.maxPlayers,
          lessThanOrEqualTo(12),
          reason: '${adapter.gameId}: sala comporta no máximo 12',
        );
        expect(ids.add(adapter.gameId), isTrue, reason: adapter.gameId);
        adapter.dispose();
      }
    });

    test('começa no mínimo e no máximo, visão serializável e placar >= 0', () {
      for (final adapter in _allAdapters()) {
        for (final count in {adapter.minPlayers, adapter.maxPlayers}) {
          adapter.start(_players(count));
          expect(
            adapter.isFinished,
            isFalse,
            reason: '${adapter.gameId} com $count jogadores',
          );
          for (final viewer in ['p1', 'p$count']) {
            final view = adapter.viewFor(viewer);
            expect(view['gameId'], adapter.gameId);
            // A visão viaja como JSON para o celular de cada jogador.
            expect(
              () => jsonEncode(view),
              returnsNormally,
              reason: '${adapter.gameId} visão de $viewer',
            );
            _expectNoNegativeScores(view, adapter.gameId);
          }
        }
        adapter.dispose();
      }
    });

    test('ação de jogador desconhecido é erro legível, nunca exceção', () {
      for (final adapter in _allAdapters()) {
        adapter.start(_players(adapter.minPlayers));
        final error = adapter.handleAction('desconhecido', {
          'kind': '__revisao__',
        });
        expect(error, isNotNull, reason: adapter.gameId);
        expect(error, isNotEmpty, reason: adapter.gameId);
        adapter.dispose();
      }
    });
  });

  group('transversal: sala respeita os limites do jogo', () {
    test('não começa abaixo do mínimo do adaptador', () {
      final adapter = Mansao13Adapter(random: Random(1));
      final room = Room(code: 'ABCD', hostName: 'Ana', adapter: adapter);
      // Um convidado: total = minPlayers - 1.
      for (var i = 2; i < adapter.minPlayers; i++) {
        final joined = room.join(name: 'Pessoa $i', code: 'ABCD');
        expect(joined.ok, isTrue);
        room.setReady(joined.player!.id, true);
      }
      expect(room.canStart, isFalse);
      final result = room.start(room.host.id);
      expect(result.ok, isFalse);
      expect(result.errorCode, 'jogadores_insuficientes');
    });

    test('não entra ninguém acima do máximo do adaptador', () {
      final adapter = TerritoriosAdapter(random: Random(1));
      final room = Room(code: 'ABCD', hostName: 'Ana', adapter: adapter);
      for (var i = 2; i <= adapter.maxPlayers; i++) {
        expect(room.join(name: 'Pessoa $i', code: 'ABCD').ok, isTrue);
      }
      final extra = room.join(name: 'Extra', code: 'ABCD');
      expect(extra.ok, isFalse);
      expect(extra.errorCode, 'sala_cheia');
      expect(room.players, hasLength(adapter.maxPlayers));
    });
  });

  group('transversal: distribuições iniciais equilibradas', () {
    test('Cidade Dorme: ladrões sempre em minoria no início (4 a 12)', () {
      for (var count = 4; count <= 12; count++) {
        final roles = SimpleGame.rolesFor(count);
        expect(roles, hasLength(count), reason: '$count jogadores');
        final thieves = roles.where((role) => role.isThief).length;
        expect(thieves, greaterThanOrEqualTo(1), reason: '$count');
        // Sem paridade inicial: a partida não pode nascer decidida.
        expect(thieves * 2, lessThan(count), reason: '$count jogadores');
        expect(
          roles.where((role) => role == SimpleRole.detetive),
          isNotEmpty,
          reason: '$count jogadores',
        );
        expect(
          roles.where((role) => role == SimpleRole.guardiao),
          isNotEmpty,
          reason: '$count jogadores',
        );
      }
    });

    test('Mansão 13: 12 cartas distribuídas sem repetir, mãos parelhas', () {
      for (var count = 3; count <= 6; count++) {
        final adapter = Mansao13Adapter(random: Random(count));
        adapter.start(_players(count));
        final hands = <List<Object?>>[
          for (var i = 1; i <= count; i++)
            (adapter.viewFor('p$i')['hand'] as List)
                .map((card) => (card as Map)['id'])
                .toList(),
        ];
        final all = hands.expand((hand) => hand).toList();
        expect(all, hasLength(12), reason: '$count jogadores');
        expect(all.toSet(), hasLength(12), reason: 'sem carta repetida');
        final sizes = hands.map((hand) => hand.length).toList();
        expect(
          sizes.reduce(max) - sizes.reduce(min),
          lessThanOrEqualTo(1),
          reason: '$count jogadores: $sizes',
        );
      }
    });

    test(
      'Territórios: contagens parelhas, guarnição >= 1, grafo simétrico',
      () {
        for (var count = 2; count <= 5; count++) {
          final adapter = TerritoriosAdapter(random: Random(count));
          adapter.start(_players(count));
          final territories = (adapter.viewFor('p1')['territories'] as List)
              .cast<Map>();
          expect(territories, hasLength(12));
          final counts = List<int>.filled(count, 0);
          for (final territory in territories) {
            counts[territory['ownerIndex'] as int]++;
            expect(territory['troops'] as int, greaterThanOrEqualTo(1));
          }
          expect(
            counts.reduce(max) - counts.reduce(min),
            lessThanOrEqualTo(1),
            reason: '$count jogadores: $counts',
          );
        }
        for (var node = 0; node < TerritoriosAdapter.neighbors.length; node++) {
          for (final next in TerritoriosAdapter.neighbors[node]) {
            expect(
              TerritoriosAdapter.neighbors[next],
              contains(node),
              reason: 'fronteira $node-$next deve ser de mão dupla',
            );
          }
        }
      },
    );

    test('Rastro Sombrio: grafo simétrico, sem auto-laço nos vizinhos', () {
      for (var node = 0; node < RastroSombrioAdapter.stations.length; node++) {
        final neighbors = RastroSombrioAdapter.neighborsOf(node);
        expect(neighbors, isNot(contains(node)));
        expect(neighbors.toSet(), hasLength(neighbors.length));
        for (final next in neighbors) {
          expect(
            RastroSombrioAdapter.neighborsOf(next),
            contains(node),
            reason: 'ligação $node-$next deve ser de mão dupla',
          );
        }
      }
    });
  });

  group('transversal: término e recursos não negativos', () {
    test('Grande Expedição termina e recursos ficam nos limites', () {
      final adapter = GrandeExpedicaoAdapter(random: Random(42));
      adapter.start(_players(3));
      var steps = 0;
      while (!adapter.isFinished && steps < 200) {
        final view = adapter.viewFor('p1');
        expect(view['health'] as int, inInclusiveRange(0, 100));
        expect(view['supplies'] as int, greaterThanOrEqualTo(0));
        expect(view['compasses'] as int, greaterThanOrEqualTo(0));
        // Quem decide é o jogador da vez (nome "Pessoa N" -> id "pN").
        final currentName = view['currentPlayerName'] as String;
        final currentId = 'p${currentName.split(' ').last}';
        final error = adapter.handleAction(currentId, {
          'kind': 'explore',
          'route': 'safe',
        });
        expect(error, isNull);
        steps++;
      }
      expect(adapter.isFinished, isTrue, reason: 'provisões são finitas');
    });

    test('Império Urbano termina e ninguém fica com saldo negativo', () {
      final adapter = ImperioUrbanoAdapter(random: Random(42));
      adapter.start(_players(4));
      var steps = 0;
      while (!adapter.isFinished && steps < 1000) {
        final view = adapter.viewFor('p1');
        _expectNoNegativeScores(view, 'imperio-urbano');
        final currentId = view['currentPlayerId'] as String;
        final action = switch (view['phase']) {
          'roll' => {'kind': 'roll'},
          'purchase' => {'kind': 'pass'},
          'turn_end' => {'kind': 'end_turn'},
          _ => null,
        };
        expect(action, isNotNull, reason: 'fase inesperada: ${view['phase']}');
        expect(adapter.handleAction(currentId, action!), isNull);
        steps++;
      }
      expect(adapter.isFinished, isTrue, reason: 'há limite de rodadas');
    });

    test('Perfil Secreto: rodada distribui no máximo 20 pontos no total', () {
      final adapter = PerfilSecretoAdapter(random: Random(3));
      adapter.start(_players(2));
      final answer = adapter.viewFor('p1')['answer'] as String;
      expect(
        adapter.handleAction('p2', {'kind': 'reveal_clue', 'number': 1}),
        isNull,
      );
      expect(
        adapter.handleAction('p2', {'kind': 'guess', 'answer': answer}),
        isNull,
      );
      final players = (adapter.viewFor('p1')['players'] as List).cast<Map>();
      final total = players.fold<int>(
        0,
        (sum, player) => sum + (player['score'] as int),
      );
      expect(total, inInclusiveRange(0, 20));
      for (final player in players) {
        expect(player['score'] as int, greaterThanOrEqualTo(0));
      }
    });
  });

  group('transversal: motores solo de campanha', () {
    test('Dossiê Véspera: placar final sempre entre 0 e 100', () {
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
        suspectId: DossierCaseEngine.correctSuspect,
        motiveId: DossierCaseEngine.correctMotive,
        methodId: DossierCaseEngine.correctMethod,
      );
      expect(verdict.correct, isTrue);
      expect(verdict.score, inInclusiveRange(0, 100));
    });

    test('Linha de Ruptura: recursos nos limites até o desfecho', () {
      final game = ExpeditionGameEngine();
      var steps = 0;
      while (game.isActive && steps < 200) {
        expect(game.water, greaterThanOrEqualTo(0));
        expect(game.food, greaterThanOrEqualTo(0));
        expect(game.scrap, greaterThanOrEqualTo(0));
        expect(game.health, inInclusiveRange(0, 100));
        expect(game.energy, inInclusiveRange(0, 100));
        expect(game.morale, inInclusiveRange(0, 100));
        expect(game.signal, inInclusiveRange(0, 100));
        final event = game.pendingEvent;
        if (event != null) {
          game.chooseEvent(event.choices.first.id);
        } else {
          try {
            if (!game.batteryFound || game.scrap < 3) {
              game.perform('salvage');
            } else {
              game.perform('repair');
            }
          } on StateError {
            game.perform('rest');
          }
        }
        steps++;
      }
      expect(game.isActive, isFalse, reason: 'prazo de 10 dias encerra');
      expect(game.day, lessThanOrEqualTo(11));
    });

    test('Conselho de Ferro: todos os caminhos terminam, índices 0..100', () {
      final crises = CouncilGameEngine.crises.length;
      var paths = 1;
      for (var i = 0; i < crises; i++) {
        paths *= 3;
      }
      for (var path = 0; path < paths; path++) {
        final game = CouncilGameEngine();
        var code = path;
        var choices = 0;
        while (game.isActive && choices < crises) {
          final options = game.crisis.choices;
          game.choose(options[code % options.length].id);
          code ~/= 3;
          choices++;
          expect(game.authority, inInclusiveRange(0, 100));
          expect(game.army, inInclusiveRange(0, 100));
          expect(game.unrest, inInclusiveRange(0, 100));
          expect(game.stability, inInclusiveRange(0, 100));
        }
        expect(
          game.isActive,
          isFalse,
          reason: 'caminho $path deve terminar em $crises decretos',
        );
      }
    });
  });
}
