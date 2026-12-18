import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/complete_frase_phrases.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';

final _t0 = DateTime(2026, 12, 17, 12);

/// Banco customizado pequeno e controlado: prompts suficientes de
/// completar (metade com nome), tripla e um quadro sorteável.
List<FrasePrompt> _bank({int completar = 40, int tripla = 40}) => [
  for (var i = 0; i < completar; i++)
    if (i.isEven)
      FrasePrompt(
        'Coisas que {nome} faz no teste $i:',
        'Cotidiano',
        comNome: true,
      )
    else
      FrasePrompt('Frase de teste número $i é…', 'Cotidiano'),
  for (var i = 0; i < tripla; i++)
    FrasePrompt('Três coisas do teste $i:', 'Cotidiano', formato: 'tripla'),
  for (var i = 0; i < 40; i++)
    FrasePrompt('Produto impossível $i', 'Comida', formato: 'slogan-absurdo'),
];

CompleteFraseGame _game({
  int players = 4,
  FraseConfig config = const FraseConfig(
    rounds: 1,
    writeSeconds: 600,
    voteSeconds: 600,
    resultsSeconds: 600,
  ),
  int seed = 7,
  List<FrasePrompt>? prompts,
  List<String>? robotAnswers,
}) {
  final game = CompleteFraseGame(
    players: [
      for (var i = 1; i <= players; i++) (id: 'p$i', name: 'Jogador $i'),
    ],
    hostId: 'p1',
    config: config,
    random: Random(seed),
    prompts: prompts ?? _bank(),
    robotAnswers: robotAnswers,
  );
  game.start(_t0);
  return game;
}

List<Map> _meusDesafios(CompleteFraseGame game, String playerId) =>
    (game.viewFor(playerId, _t0)['meusDesafios'] as List).cast<Map>();

/// Texto válido para o quadro atual, único por jogador/desafio.
String _textoPara(CompleteFraseGame game, String playerId, Map desafio) {
  if ((desafio['itens'] as int? ?? 1) > 1) {
    return 'item um de $playerId\nitem dois de $playerId\n'
        'item três de $playerId';
  }
  if (game.currentFormat.umaPalavra) return 'palavra$playerId';
  return 'resposta de $playerId em ${desafio['id']}';
}

void _answerAll(CompleteFraseGame game, {Set<String> skip = const {}}) {
  for (final player in game.players) {
    if (skip.contains(player.id)) continue;
    for (final desafio in _meusDesafios(game, player.id)) {
      if (desafio['respondido'] == true) continue;
      expect(
        game.submitAnswer(
          player.id,
          desafio['id'] as String,
          _textoPara(game, player.id, desafio),
          _t0,
        ),
        isNull,
        reason: '${player.id} em ${desafio['id']}',
      );
    }
  }
}

/// Todos os conectados confirmam para passar da etapa atual
/// (revelação ou resultados) — o fluxo normal, sem relógio.
void _confirmarTodos(CompleteFraseGame game, {Set<String> skip = const {}}) {
  for (final player in game.players) {
    if (!player.connected || skip.contains(player.id)) continue;
    expect(game.confirmAdvance(player.id, _t0), isNull, reason: player.id);
  }
}

/// Vota em todos os confrontos pelo fluxo normal: apresentação pelo
/// relógio (3s por passo), votação sem relógio fechando nos votos e
/// revelação passando só com a confirmação de todos. [choose]
/// recebe as respostas do confronto e devolve o id escolhido (ou
/// null para não votar; se ninguém votar, o anfitrião fecha o
/// confronto pela emergência).
void _voteAll(
  CompleteFraseGame game, {
  String? Function(List<Map> respostas, String voterId)? choose,
}) {
  var guard = 0;
  var now = _t0;
  while (game.phase == FrasePhase.votacao && guard++ < 300) {
    switch (game.confrontoEtapa) {
      case ConfrontoEtapa.apresentacao:
        now = now.add(const Duration(seconds: 3));
        game.tick(now);
      case ConfrontoEtapa.revelacao:
        _confirmarTodos(game);
      case ConfrontoEtapa.votacao:
        var votou = false;
        for (final player in game.players) {
          if (game.phase != FrasePhase.votacao ||
              game.confrontoEtapa != ConfrontoEtapa.votacao) {
            break;
          }
          final view = game.viewFor(player.id, now);
          final confronto = view['confrontoAtual'] as Map?;
          if (confronto == null || confronto['possoVotar'] != true) continue;
          if (confronto['meuVoto'] != null) continue;
          final respostas = (confronto['respostas'] as List).cast<Map>();
          final alvo = choose == null
              ? respostas.first['id'] as String
              : choose(respostas, player.id);
          if (alvo == null) continue;
          expect(game.vote(player.id, alvo, now), isNull);
          votou = true;
        }
        if (!votou &&
            game.phase == FrasePhase.votacao &&
            game.confrontoEtapa == ConfrontoEtapa.votacao) {
          // Ninguém votou: emergência do anfitrião fecha o confronto.
          expect(game.forceAdvance(game.hostId, now), isNull);
        }
    }
  }
  expect(game.phase, FrasePhase.resultados);
}

List<Map> _confrontos(CompleteFraseGame game, [String viewer = 'p1']) =>
    (game.viewFor(viewer, _t0)['confrontos'] as List).cast<Map>();

void main() {
  group('pareamento um contra um', () {
    for (var n = 3; n <= 12; n++) {
      test('N=$n: cada jogador tem 2 prompts, cada prompt tem 2 autores', () {
        final game = _game(players: n, seed: 100 + n);
        final porDesafio = <String, List<String>>{};
        for (final player in game.players) {
          final desafios = _meusDesafios(game, player.id);
          expect(desafios, hasLength(2), reason: player.id);
          expect(
            desafios.map((d) => d['id']).toSet(),
            hasLength(2),
            reason: 'os 2 prompts de ${player.id} são distintos',
          );
          for (final desafio in desafios) {
            porDesafio
                .putIfAbsent(desafio['id'] as String, () => [])
                .add(player.id);
          }
        }
        expect(porDesafio, hasLength(n), reason: 'N prompts na rodada');
        for (final entry in porDesafio.entries) {
          expect(entry.value, hasLength(2), reason: entry.key);
          expect(
            entry.value.toSet(),
            hasLength(2),
            reason: 'autores distintos em ${entry.key}',
          );
        }
        final view = game.viewFor('p1', _t0);
        expect(view['totalRespostas'], 2 * n);
        expect(view['respostasEnviadas'], 0);
        expect(view['quantosResponderam'], 0);
      });
    }

    test('confrontos são secretos na visão de escrita', () {
      final game = _game(players: 6);
      final view = game.viewFor('p1', _t0);
      final meus = _meusDesafios(game, 'p1');
      for (final desafio in meus) {
        expect(desafio.keys, isNot(contains('autor')));
        expect(desafio.keys, isNot(contains('autorId')));
        expect(desafio.keys, isNot(contains('oponente')));
        expect(desafio.keys, isNot(contains('autorIds')));
      }
      // Nenhum desafio alheio aparece na minha visão.
      final meusIds = meus.map((d) => d['id']).toSet();
      for (final player in game.players.skip(1)) {
        for (final desafio in _meusDesafios(game, player.id)) {
          if (!meusIds.contains(desafio['id'])) {
            expect(view.toString(), isNot(contains(desafio['id'] as String)));
          }
        }
      }
      expect(view['confrontoAtual'], isNull);
      expect(view['ultimoConfronto'], isNull);
    });

    test('oponentes mudam entre rodadas (sem repetir pares se der)', () {
      final game = _game(
        players: 6,
        config: const FraseConfig(
          rounds: 3,
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
        ),
        seed: 42,
      );
      Set<String> paresDaRodada() {
        final porDesafio = <String, List<String>>{};
        for (final player in game.players) {
          for (final desafio in _meusDesafios(game, player.id)) {
            porDesafio
                .putIfAbsent(desafio['id'] as String, () => [])
                .add(player.id);
          }
        }
        return {
          for (final autores in porDesafio.values) (autores..sort()).join('|'),
        };
      }

      final rodada1 = paresDaRodada();
      _answerAll(game);
      _voteAll(game);
      _confirmarTodos(game); // placar só passa confirmando
      final rodada2 = paresDaRodada();
      expect(rodada2, isNot(rodada1));
      expect(
        rodada2.intersection(rodada1),
        isEmpty,
        reason: 'com 6 jogadores dá para não repetir nenhum par',
      );
    });
  });

  group('prompts com nome', () {
    test('frase exibe nome de participante, igual para os dois autores', () {
      final game = _game(players: 6, seed: 5);
      final nomes = game.players.map((p) => p.name).toSet();
      final porDesafio = <String, List<Map>>{};
      for (final player in game.players) {
        for (final desafio in _meusDesafios(game, player.id)) {
          porDesafio
              .putIfAbsent(desafio['id'] as String, () => [])
              .add(desafio);
        }
      }
      var comNome = 0;
      for (final desafios in porDesafio.values) {
        expect(desafios, hasLength(2));
        expect(
          desafios[0]['frase'],
          desafios[1]['frase'],
          reason: 'mesma frase substituída para os dois autores',
        );
        expect(desafios[0]['frase'] as String, isNot(contains('{nome}')));
        if (desafios[0]['comNome'] == true) {
          comNome++;
          expect(nomes, contains(desafios[0]['nomeCitado']));
          expect(
            desafios[0]['frase'] as String,
            contains(desafios[0]['nomeCitado'] as String),
          );
        }
      }
      // Banco metade com nome: mira ~1/3 dos 6 prompts.
      expect(comNome, 2);
    });
  });

  group('votação confronto por confronto', () {
    test('cena do confronto: apresentação passo a passo pelo relógio, '
        'votação sem relógio e anônima, revelação completa com autores '
        'só passando com todos confirmando', () {
      final game = _game(players: 4);
      _answerAll(game);
      expect(game.phase, FrasePhase.votacao);
      expect(game.confrontoIndice, 1);
      expect(game.confrontosTotal, 4);

      // Apresentação, passo 0: só a frase em foco; ninguém vota ainda.
      expect(game.confrontoEtapa, ConfrontoEtapa.apresentacao);
      expect(game.confrontoPasso, 0);
      final autores = <String>[];
      final elegiveis = <String>[];
      for (final player in game.players) {
        final confronto = game.viewFor(player.id, _t0)['confrontoAtual'] as Map;
        expect(confronto['indice'], 1);
        expect(confronto['total'], 4);
        expect(confronto['etapa'], 'apresentacao');
        expect(confronto['passo'], 0);
        expect(confronto['possoVotar'], isFalse);
        expect(confronto['votosRevelados'], isEmpty);
        expect(confronto['pontosRevelados'], isFalse);
        final respostas = (confronto['respostas'] as List).cast<Map>();
        expect(respostas, hasLength(2));
        if (confronto['souAutor'] == true) {
          autores.add(player.id);
        } else {
          elegiveis.add(player.id);
        }
      }
      expect(autores, hasLength(2));
      expect(elegiveis, hasLength(2));
      final confronto0 =
          game.viewFor(elegiveis.first, _t0)['confrontoAtual'] as Map;
      final respostas0 = (confronto0['respostas'] as List).cast<Map>();
      // Votar durante a apresentação é recusado.
      expect(
        game.vote(elegiveis.first, respostas0.first['id'] as String, _t0),
        isNotNull,
      );

      // Apresentação pelo relógio (3s por passo): primeira resposta,
      // segunda resposta, e só então a votação abre.
      expect(game.tick(_t0.add(const Duration(milliseconds: 2900))), isFalse);
      expect(game.confrontoPasso, 0);
      game.tick(_t0.add(const Duration(seconds: 3)));
      expect(game.confrontoEtapa, ConfrontoEtapa.apresentacao);
      expect(game.confrontoPasso, 1);
      game.tick(_t0.add(const Duration(seconds: 6)));
      expect(game.confrontoPasso, 2);
      game.tick(_t0.add(const Duration(seconds: 9)));
      expect(game.confrontoEtapa, ConfrontoEtapa.votacao);

      // Votação sem relógio: horas depois, continua aberta esperando
      // os votos (tempo só na hora de responder).
      final depois = _t0.add(const Duration(hours: 5));
      expect(game.tick(depois), isFalse);
      expect(game.confrontoEtapa, ConfrontoEtapa.votacao);
      expect(game.confrontoIndice, 1);
      expect(game.viewFor('p1', depois)['semRelogio'], isTrue);
      expect(game.viewFor('p1', depois)['aguardandoConfirmacao'], isFalse);

      // Na votação os cards são anônimos (autoria só depois dos
      // votos) e só os não-autores votam.
      for (final player in game.players) {
        final confronto = game.viewFor(player.id, _t0)['confrontoAtual'] as Map;
        expect(confronto['etapa'], 'votacao');
        final respostas = (confronto['respostas'] as List).cast<Map>();
        expect(
          respostas.every((r) => r['autorId'] == null && r['autor'] == null),
          isTrue,
          reason: 'autoria escondida durante a votação',
        );
        expect(
          confronto['possoVotar'],
          elegiveis.contains(player.id),
          reason: player.id,
        );
      }
      final confronto =
          game.viewFor(elegiveis.first, _t0)['confrontoAtual'] as Map;
      final respostas = (confronto['respostas'] as List).cast<Map>();
      // Autor não vota no próprio confronto.
      expect(
        game.vote(autores.first, respostas.first['id'] as String, _t0),
        isNotNull,
      );
      // Voto em resposta de outro confronto é recusado.
      expect(game.vote(elegiveis.first, 'p1r1d9a0', _t0), isNotNull);
      // Elegível vota e pode trocar enquanto a votação está aberta.
      expect(
        game.vote(elegiveis.first, respostas[0]['id'] as String, _t0),
        isNull,
      );
      expect(game.confrontoIndice, 1, reason: 'ainda falta um elegível');
      expect(game.confrontoEtapa, ConfrontoEtapa.votacao);
      expect(
        game.vote(elegiveis.first, respostas[1]['id'] as String, _t0),
        isNull,
      );
      final view = game.viewFor(elegiveis.first, _t0);
      expect(view['meuVoto'], respostas[1]['id']);
      expect(view['quantosVotaram'], 1);
      expect(view['faltamVotar'], 1);

      // Último elegível fecha a votação e abre a revelação completa
      // de uma vez: quem votou em quem + pontos, tudo na hora.
      expect(
        game.vote(elegiveis.last, respostas[1]['id'] as String, _t0),
        isNull,
      );
      expect(game.confrontoIndice, 1);
      expect(game.confrontoEtapa, ConfrontoEtapa.revelacao);
      final cena = game.viewFor('p1', _t0)['confrontoAtual'] as Map;
      expect(cena['totalVotos'], 2);
      final revelados = (cena['votosRevelados'] as List).cast<Map>();
      expect(revelados, hasLength(2));
      expect(revelados.map((v) => v['votanteId']).toSet(), elegiveis.toSet());
      expect(
        revelados.every((v) => v['respostaId'] == respostas[1]['id']),
        isTrue,
      );
      expect(
        revelados.every(
          (v) => autores
              .map((id) => 'Jogador ${id.substring(1)}')
              .contains(v['autor']),
        ),
        isTrue,
      );
      expect(cena['pontosRevelados'], isTrue);
      final pontuadas = (cena['respostas'] as List).cast<Map>();
      // Na revelação a autoria aparece, junto com votos e pontos.
      expect(pontuadas.map((r) => r['autorId']).toSet(), autores.toSet());
      final vencedora = pontuadas.firstWhere(
        (r) => r['id'] == respostas[1]['id'],
      );
      expect(vencedora['votosRevelados'], 2);
      expect(vencedora['pontos'], 2 * 100 + 50);
      expect(vencedora['vencedora'], isTrue);
      // Votar na revelação é recusado.
      expect(
        game.vote(elegiveis.first, respostas[0]['id'] as String, _t0),
        isNotNull,
      );

      // Revelação sem relógio: tempo nenhum passa dela; só a
      // confirmação de todos os conectados.
      expect(game.tick(depois), isFalse);
      expect(game.confrontoEtapa, ConfrontoEtapa.revelacao);
      expect(game.confrontoIndice, 1, reason: 'votos e pontos em cena');
      expect(game.viewFor('p1', depois)['aguardandoConfirmacao'], isTrue);
      _confirmarTodos(game, skip: {'p4'});
      expect(game.confrontoIndice, 1, reason: 'ainda falta o p4 confirmar');
      expect(game.viewFor('p4', _t0)['euConfirmei'], isFalse);
      expect(game.viewFor('p4', _t0)['faltamConfirmar'], ['p4']);
      expect(game.confirmAdvance('p4', _t0), isNull);
      expect(game.confrontoIndice, 2);
      expect(game.confrontoEtapa, ConfrontoEtapa.apresentacao);
      expect(game.confrontoPasso, 0);
      final ultimo = game.viewFor('p1', _t0)['ultimoConfronto'] as Map;
      final reveladas = (ultimo['respostas'] as List).cast<Map>();
      expect(reveladas.map((r) => r['autorId']).toSet(), autores.toSet());
    });

    test('pontos por voto + bônus; perdedor com votos pontua', () {
      final game = _game(players: 6);
      _answerAll(game);
      var votosNoConfronto = 0;
      var indiceAtual = game.confrontoIndice;
      _voteAll(
        game,
        choose: (respostas, voter) {
          if (game.confrontoIndice != indiceAtual) {
            indiceAtual = game.confrontoIndice;
            votosNoConfronto = 0;
          }
          votosNoConfronto++;
          return (votosNoConfronto <= 3 ? respostas[0] : respostas[1])['id']
              as String;
        },
      );
      for (final confronto in _confrontos(game)) {
        final respostas = (confronto['respostas'] as List).cast<Map>();
        final ordenadas = [...respostas]
          ..sort((a, b) => (b['votos'] as int).compareTo(a['votos'] as int));
        expect(ordenadas[0]['votos'], 3);
        expect(ordenadas[0]['pontos'], 3 * 100 + 50);
        expect(ordenadas[0]['ganhouBonus'], isTrue);
        expect(ordenadas[0]['vencedora'], isTrue);
        expect(ordenadas[1]['votos'], 1);
        expect(
          ordenadas[1]['pontos'],
          100,
          reason: 'perdedor pontua pelos votos recebidos',
        );
        expect(ordenadas[1]['ganhouBonus'], isFalse);
        expect(confronto['empate'], isFalse);
      }
      final placar = (game.viewFor('p1', _t0)['placar'] as List).cast<Map>();
      final total = placar.fold<int>(0, (s, e) => s + (e['pontos'] as int));
      expect(total, 6 * (350 + 100));
    });

    test('empate divide o bônus (metade arredondada para cada)', () {
      final game = _game(
        players: 4,
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
          bonusMaisVotada: 51,
        ),
      );
      _answerAll(game);
      var votos = 0;
      var indice = game.confrontoIndice;
      _voteAll(
        game,
        choose: (respostas, voter) {
          if (game.confrontoIndice != indice) {
            indice = game.confrontoIndice;
            votos = 0;
          }
          votos++;
          return respostas[votos - 1]['id'] as String;
        },
      );
      for (final confronto in _confrontos(game)) {
        expect(confronto['empate'], isTrue);
        for (final resposta in (confronto['respostas'] as List).cast<Map>()) {
          expect(resposta['votos'], 1);
          expect(
            resposta['pontos'],
            100 + 26,
            reason: 'bônus 51 dividido: metade arredondada = 26',
          );
          expect(resposta['ganhouBonus'], isTrue);
          expect(resposta['vencedora'], isFalse);
        }
      }
    });

    test('empate sem nenhum voto não rende bônus', () {
      final game = _game(players: 4);
      _answerAll(game);
      _voteAll(game, choose: (respostas, voter) => null);
      for (final confronto in _confrontos(game)) {
        for (final resposta in (confronto['respostas'] as List).cast<Map>()) {
          expect(resposta['votos'], 0);
          expect(resposta['pontos'], 0);
          expect(resposta['ganhouBonus'], isFalse);
        }
      }
    });
  });

  group('robô e W.O.', () {
    test('robô cobre slot vazio e só a melhor resposta dele pontua', () {
      final game = _game(players: 4);
      _answerAll(game, skip: {'p4'});
      expect(game.forceAdvance('p1', _t0), isNull);
      expect(game.phase, FrasePhase.votacao);
      _voteAll(
        game,
        choose: (respostas, voter) {
          for (final resposta in respostas) {
            if (!(resposta['texto'] as String).contains('resposta de p')) {
              return resposta['id'] as String;
            }
          }
          return respostas.first['id'] as String;
        },
      );
      final doRobo = <Map>[
        for (final confronto in _confrontos(game))
          for (final resposta in (confronto['respostas'] as List).cast<Map>())
            if (resposta['robo'] == true) resposta,
      ];
      expect(doRobo, hasLength(2), reason: 'p4 tinha 2 slots');
      final pontuaram = doRobo.where((r) => r['roboPontuou'] == true);
      expect(pontuaram, hasLength(1));
      final melhor = pontuaram.single;
      expect(melhor['votos'], greaterThan(0));
      expect(melhor['pontos'], (melhor['pontosBrutos'] as int) ~/ 2);
      for (final outra in doRobo.where((r) => r['roboPontuou'] != true)) {
        expect(outra['pontos'], 0);
      }
      expect(game.robotScore, melhor['pontos']);
    });

    test('robô desligado: confronto com uma resposta vence por W.O.; '
        'sem voto, sem bônus', () {
      final game = _game(
        players: 4,
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
          roboAtivo: false,
        ),
      );
      _answerAll(game, skip: {'p4'});
      expect(game.forceAdvance('p1', _t0), isNull);
      expect(
        game.confrontosTotal,
        4,
        reason: 'confrontos de p4 têm a resposta do oponente',
      );
      var votosUnitarios = 0;
      _voteAll(
        game,
        choose: (respostas, voter) {
          if (respostas.length == 1) {
            votosUnitarios++;
            // Só os 2 elegíveis do primeiro confronto unitário votam;
            // no segundo, ninguém vota.
            return votosUnitarios <= 2 ? respostas.first['id'] as String : null;
          }
          return respostas.first['id'] as String;
        },
      );
      final unitarios = _confrontos(game)
          .where((c) => (c['respostas'] as List).length == 1)
          .toList();
      expect(unitarios, hasLength(2));
      final respostasUnitarias = [
        for (final c in unitarios) (c['respostas'] as List).cast<Map>().single,
      ];
      final comVotos = respostasUnitarias.where((r) => (r['votos'] as int) > 0);
      final semVotos = respostasUnitarias.where(
        (r) => (r['votos'] as int) == 0,
      );
      expect(comVotos, hasLength(1));
      expect(
        comVotos.single['pontos'],
        (comVotos.single['votos'] as int) * 100 + 50,
      );
      expect(comVotos.single['ganhouBonus'], isTrue);
      expect(semVotos, hasLength(1));
      expect(semVotos.single['pontos'], 0);
      expect(semVotos.single['ganhouBonus'], isFalse);
    });
  });

  group('quadros e sequência', () {
    CompleteFraseGame realGame(FraseConfig config, int seed) {
      final game = CompleteFraseGame(
        players: [for (var i = 1; i <= 4; i++) (id: 'p$i', name: 'Jogador $i')],
        hostId: 'p1',
        config: config,
        random: Random(seed),
      );
      game.start(_t0);
      return game;
    }

    test('sequência: completar, sorteado, tripla, sorteado, tripla final', () {
      final game = realGame(
        const FraseConfig(
          rounds: 5,
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
        ),
        11,
      );
      final formatos = <String>[];
      for (var rodada = 1; rodada <= 5; rodada++) {
        formatos.add(game.currentFormat.id);
        _answerAll(game);
        _voteAll(game);
        _confirmarTodos(game); // placar só passa confirmando
      }
      expect(game.phase, FrasePhase.fim);
      expect(formatos[0], 'completar');
      expect(formatos[2], 'tripla');
      expect(formatos[4], 'tripla');
      expect(formatos[1], isNot(anyOf('completar', 'tripla')));
      expect(formatos[3], isNot(anyOf('completar', 'tripla')));
    });

    test('relâmpago: completar, sorteado, tripla final em dobro', () {
      final game = realGame(
        const FraseConfig(
          modo: 'relampago',
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
        ),
        3,
      );
      final formatos = <String>[];
      for (var rodada = 1; rodada <= 3; rodada++) {
        formatos.add(game.currentFormat.id);
        if (rodada == 3) {
          expect(game.viewFor('p1', _t0)['multiplicadorPontos'], 2);
          expect(game.viewFor('p1', _t0)['itens'], 3);
        }
        _answerAll(game);
        _voteAll(game);
        _confirmarTodos(game); // placar só passa confirmando
      }
      expect(formatos[0], 'completar');
      expect(formatos[2], 'tripla');
      expect(formatos[1], isNot(anyOf('completar', 'tripla')));
    });

    test('tripla exige 3 itens não vazios, cada um até o limite', () {
      final game = _game(
        players: 4,
        config: const FraseConfig(
          rounds: 2,
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
        ),
      );
      _answerAll(game);
      _voteAll(game);
      _confirmarTodos(game); // placar só passa confirmando
      expect(game.currentFormat.id, 'tripla');
      expect(game.answerItems, 3);
      final desafio = _meusDesafios(game, 'p1').first;
      final id = desafio['id'] as String;
      // Tentativas inválidas são recusadas sem travar o slot.
      expect(game.submitAnswer('p1', id, 'um\ndois', _t0), isNotNull);
      expect(
        game.submitAnswer('p1', id, 'um\ndois\ntrês\nquatro', _t0),
        isNotNull,
      );
      expect(
        game.submitAnswer('p1', id, '${'x' * 41}\ndois\ntrês', _t0),
        isNotNull,
        reason: 'limite por item da tripla é 40',
      );
      expect(
        _meusDesafios(
          game,
          'p1',
        ).firstWhere((d) => d['id'] == id)['respondido'],
        isFalse,
        reason: 'recusa não envia nem trava',
      );
      expect(
        game.submitAnswer('p1', id, 'um\n\ndois\nquatro', _t0),
        isNull,
        reason: 'linha vazia no meio é ignorada, sobram 3 itens',
      );
      // Enviou, travou: reenviar no mesmo slot é recusado e o texto
      // enviado fica preservado.
      expect(
        game.submitAnswer('p1', id, 'um\ndois\ntrês', _t0),
        isNotNull,
        reason: 'tripla enviada não se edita',
      );
      final salvo = _meusDesafios(game, 'p1').firstWhere((d) => d['id'] == id);
      expect(salvo['minhaResposta'], 'um\ndois\nquatro');
      expect(salvo['travado'], isTrue);
      expect(salvo['editavel'], isFalse);
    });

    test('uma palavra continua validado por prompt', () {
      final game = _game(
        players: 3,
        config: const FraseConfig(
          rounds: 3,
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
        ),
        prompts: [
          for (var i = 0; i < 20; i++)
            FrasePrompt('Frase comum $i é…', 'Cotidiano'),
          for (var i = 0; i < 20; i++)
            FrasePrompt(
              'Palavra para o teste $i:',
              'Cotidiano',
              formato: 'uma-palavra',
            ),
          for (var i = 0; i < 20; i++)
            FrasePrompt('Três coisas $i:', 'Cotidiano', formato: 'tripla'),
        ],
      );
      _answerAll(game);
      _voteAll(game);
      _confirmarTodos(game); // placar só passa confirmando
      expect(
        game.currentFormat.id,
        'uma-palavra',
        reason: 'único quadro sorteável do banco customizado',
      );
      final desafio = _meusDesafios(game, 'p1').first;
      expect(
        game.submitAnswer('p1', desafio['id'] as String, 'duas palavras', _t0),
        isNotNull,
      );
      expect(
        game.submitAnswer('p1', desafio['id'] as String, 'caos', _t0),
        isNull,
      );
    });

    test('tempos: escrita base × fator × 1,5 é o único prazo; '
        'votação/resultados são só referência de ritmo', () {
      final game = _game(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
        prompts: frasePrompts,
      );
      expect(game.writeDurationSeconds, 90, reason: '60 × 1 × 1,5');
      expect(game.voteDurationSeconds, 30);
      final quadros = (game.rulesJson['quadros'] as List).cast<Map>();
      Map quadro(String id) => quadros.firstWhere((q) => q['formato'] == id);
      expect(quadro('tripla')['tempoEscrita'], 126, reason: '60 × 1,4 × 1,5');
      expect(quadro('tripla')['tempoVotacao'], 36);
      expect(quadro('tripla')['itens'], 3);
      expect(
        quadro('uma-palavra')['tempoEscrita'],
        45,
        reason: '60 × 0,5 × 1,5',
      );
      final curto = _game(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 60,
          voteSeconds: 5,
          resultsSeconds: 15,
        ),
      );
      expect(
        curto.voteDurationSeconds,
        10,
        reason: 'mínimo da referência de ritmo (não é prazo)',
      );
      // O contrato anuncia as regras novas para tela/guia.
      expect(game.rulesJson['tempoSoNaEscrita'], isTrue);
      expect(game.rulesJson['votacaoSemRelogio'], isTrue);
      expect(game.rulesJson['resultadoPorConfirmacao'], isTrue);
      expect(game.rulesJson['respostaEnviadaTrava'], isTrue);
    });
  });

  group('sem repetição de prompt', () {
    test('partida inteira sem repetir prompt; revanche usa inéditos', () {
      final game = CompleteFraseGame(
        players: [for (var i = 1; i <= 6; i++) (id: 'p$i', name: 'Jogador $i')],
        hostId: 'p1',
        config: const FraseConfig(
          rounds: 5,
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
        ),
        random: Random(9),
      );
      game.start(_t0);
      final vistos = <String>{};
      for (var rodada = 1; rodada <= 5; rodada++) {
        for (final texto in game.roundPromptTexts) {
          expect(
            vistos.add(texto),
            isTrue,
            reason: 'prompt repetido na partida: $texto',
          );
        }
        _answerAll(game);
        _voteAll(game);
        _confirmarTodos(game); // placar só passa confirmando
      }
      expect(vistos, hasLength(30), reason: '5 rodadas × 6 jogadores');
      game.restart(_t0);
      for (final texto in game.roundPromptTexts) {
        expect(
          vistos.contains(texto),
          isFalse,
          reason: 'revanche repete prompt havendo inédito: $texto',
        );
      }
    });
  });

  group('relógio, cenas e desconexão', () {
    test('cena aberta pausa o relógio também na votação', () {
      final game = _game(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
      );
      _answerAll(game);
      expect(game.phase, FrasePhase.votacao);
      expect(game.confrontoEtapa, ConfrontoEtapa.apresentacao);
      expect(game.setSceneOpen('p1', true, _t0), isNull);
      final depois = _t0.add(const Duration(minutes: 5));
      expect(game.tick(depois), isFalse);
      expect(game.confrontoIndice, 1);
      expect(game.confrontoPasso, 0, reason: 'a cena não avança lendo');
      expect(
        game.secondsLeft(depois),
        3,
        reason: 'congelado nos 3s do passo de apresentação',
      );
      expect(game.viewFor('p1', depois)['tempoDaFase'], 3);
      expect(game.viewFor('p1', depois)['relogioPausado'], isTrue);
      expect(game.setSceneOpen('p1', false, depois), isNull);
      _voteAll(game);
    });

    test('desconexão não trava escrita nem votação', () {
      final game = _game(players: 6);
      _answerAll(game, skip: {'p6'});
      expect(game.phase, FrasePhase.escrita);
      game.setConnected('p6', false, _t0);
      expect(
        game.phase,
        FrasePhase.votacao,
        reason: 'conectados responderam os 2: fecha sem o p6',
      );
      // Apresentação do confronto até abrir a votação (3s por passo).
      var agora = _t0;
      while (game.confrontoEtapa == ConfrontoEtapa.apresentacao) {
        agora = agora.add(const Duration(seconds: 3));
        game.tick(agora);
      }
      final elegiveisConectados = [
        for (final player in game.players)
          if (player.connected &&
              (game.viewFor(player.id, _t0)['confrontoAtual']
                      as Map)['possoVotar'] ==
                  true)
            player.id,
      ];
      expect(elegiveisConectados.length, greaterThanOrEqualTo(3));
      final confronto =
          game.viewFor(elegiveisConectados.first, _t0)['confrontoAtual'] as Map;
      final alvo =
          ((confronto['respostas'] as List).cast<Map>()).first['id'] as String;
      // Todos os elegíveis conectados votam, menos o último...
      for (final voter in elegiveisConectados.take(
        elegiveisConectados.length - 1,
      )) {
        expect(game.vote(voter, alvo, _t0), isNull);
      }
      expect(game.confrontoEtapa, ConfrontoEtapa.votacao);
      // ...que cai: a votação fecha sem ele, direto para a revelação.
      game.setConnected(elegiveisConectados.last, false, _t0);
      expect(
        game.confrontoEtapa,
        ConfrontoEtapa.revelacao,
        reason: 'elegível desconectado não segura o fechamento da votação',
      );
      // Revelação completa em cena; desconectados não travam: os
      // conectados confirmando, o próximo confronto entra.
      expect(game.viewFor('p1', _t0)['aguardandoConfirmacao'], isTrue);
      _confirmarTodos(game);
      expect(game.confrontoIndice, 2);
      expect(game.confrontoEtapa, ConfrontoEtapa.apresentacao);
    });

    test('enviar trava: editar/reenviar é recusado e preserva a '
        'primeira; a outra frase segue livre', () {
      final game = _game(players: 3);
      final desafios = _meusDesafios(game, 'p1');
      final desafio = desafios.first;
      expect(
        game.submitAnswer('p1', desafio['id'] as String, 'primeira', _t0),
        isNull,
      );
      expect(
        game.submitAnswer('p1', desafio['id'] as String, 'melhorada', _t0),
        isNotNull,
        reason: 'enviou, travou — sem confirmação geral extra',
      );
      final salvo = _meusDesafios(
        game,
        'p1',
      ).firstWhere((d) => d['id'] == desafio['id']);
      expect(salvo['minhaResposta'], 'primeira');
      expect(salvo['respondido'], isTrue);
      expect(salvo['travado'], isTrue);
      expect(salvo['editavel'], isFalse);
      final view = game.viewFor('p1', _t0);
      expect(view['respostasEnviadas'], 1);
      expect(view['quantosResponderam'], 0, reason: 'só respondeu 1 dos 2');
      expect(
        (view['jogadores'] as List).cast<Map>().firstWhere(
          (j) => j['id'] == 'p1',
        )['jaRespondeu'],
        isFalse,
      );
      // A outra frase continua editável até enviar; enviadas as
      // duas, a escrita do jogador encerra sozinha.
      expect(
        game.submitAnswer('p1', desafios[1]['id'] as String, 'segunda', _t0),
        isNull,
      );
      final fim = game.viewFor('p1', _t0);
      expect(fim['minhasRespostasEnviadas'], 2);
      expect(fim['termineiEscrita'], isTrue);
      expect(game.phase, FrasePhase.escrita, reason: 'os outros escrevem');
    });
  });

  group('serialização', () {
    test('toJson/fromJson no meio da votação preserva confronto e voto', () {
      final game = _game(players: 5);
      _answerAll(game);
      var guard = 0;
      var agora = _t0;
      while (game.confrontoIndice == 1 && guard++ < 40) {
        if (game.confrontoEtapa == ConfrontoEtapa.apresentacao) {
          agora = agora.add(const Duration(seconds: 3));
          game.tick(agora);
          continue;
        }
        if (game.confrontoEtapa == ConfrontoEtapa.revelacao) {
          _confirmarTodos(game);
          continue;
        }
        for (final player in game.players) {
          final confronto =
              game.viewFor(player.id, _t0)['confrontoAtual'] as Map?;
          if (confronto?['possoVotar'] == true &&
              confronto?['meuVoto'] == null) {
            final alvo =
                ((confronto!['respostas'] as List).cast<Map>()).first['id']
                    as String;
            game.vote(player.id, alvo, _t0);
          }
        }
      }
      expect(game.confrontoIndice, 2);
      expect(game.confrontoEtapa, ConfrontoEtapa.apresentacao);
      final restaurado = CompleteFraseGame.fromJson(game.toJson(_t0), now: _t0);
      expect(restaurado.phase, FrasePhase.votacao);
      expect(restaurado.confrontoIndice, 2);
      expect(restaurado.confrontoEtapa, ConfrontoEtapa.apresentacao);
      expect(restaurado.confrontoPasso, game.confrontoPasso);
      expect(restaurado.confrontosTotal, game.confrontosTotal);
      expect(
        restaurado.viewFor('p1', _t0)['ultimoConfronto'].toString(),
        game.viewFor('p1', _t0)['ultimoConfronto'].toString(),
      );
      _voteAll(restaurado);
      expect(_confrontos(restaurado), hasLength(5));
    });

    test('JSON antigo (um prompt só) não quebra', () {
      final antigo = <String, Object?>{
        'config': const FraseConfig(rounds: 2).toJson(),
        'hostId': 'p1',
        'started': true,
        'phase': 'escrita',
        'round': 1,
        'matchNumber': 1,
        'secondsLeft': 60,
        'players': [
          for (var i = 1; i <= 4; i++)
            {
              'id': 'p$i',
              'name': 'Jogador $i',
              'score': 0,
              'connected': true,
              'seriesWins': 0,
              'seriesScore': 0,
            },
        ],
        'currentPrompt': {
          'texto': 'A frase antiga é…',
          'categoria': 'Cotidiano',
          'formato': 'completar',
          'polemica': false,
        },
        'submitted': {'p1': 'resposta antiga'},
        'answers': const [],
      };
      final game = CompleteFraseGame.fromJson(antigo, now: _t0);
      expect(game.phase, FrasePhase.escrita);
      expect(_meusDesafios(game, 'p1'), hasLength(2));
      expect(game.viewFor('p1', _t0)['respostasEnviadas'], 1);
      _answerAll(game);
      _voteAll(game);
      expect(_confrontos(game), hasLength(4));
    });
  });

  group('configuração e modos (preservados)', () {
    test('presets de modo e regra de conflito', () {
      expect(FraseConfig.relampago.rounds, 3);
      expect(FraseConfig.maratona.rounds, 12);
      expect(FraseConfig.familia.clima, 'familia');
      final ajustado = const FraseConfig(modo: 'relampago', rounds: 5);
      expect(ajustado.rounds, 5, reason: 'explícito vence o preset');
      expect(ajustado.clima, 'misto', reason: 'clima é sempre o do modo');
    });

    test('clima família nunca sorteia polêmica', () {
      final game = _game(
        players: 4,
        config: const FraseConfig(
          modo: 'familia',
          rounds: 1,
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
        ),
        prompts: [
          for (var i = 0; i < 20; i++)
            FrasePrompt('Polêmica $i…', 'Polêmicas leves', polemica: true),
          for (var i = 0; i < 20; i++)
            FrasePrompt('Frase da família $i…', 'Família'),
        ],
      );
      for (final texto in game.roundPromptTexts) {
        expect(texto, startsWith('Frase da família'));
      }
    });

    test('banco do robô tem tripla com 3 itens', () {
      final tripla = roboRespostasPorFormato['tripla'];
      expect(tripla, isNotNull);
      for (final resposta in tripla!) {
        expect(
          resposta.split('\n').where((l) => l.trim().isNotEmpty),
          hasLength(3),
        );
      }
    });
  });
}
