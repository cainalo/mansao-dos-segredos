import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/complete_frase_phrases.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';
import 'package:mansao_dos_segredos/game/solo_session.dart';

/// Fluxo novo do Complete a frase (decisão do Cainã, 2026-12-17):
/// tempo só na hora de responder; votação, revelação e resultados
/// avançam só quando todo mundo confirmar (desconectado não trava,
/// bots do solo confirmam no ritmo deles); resposta enviada trava.

final _t0 = DateTime(2026, 12, 17, 21);

List<FrasePrompt> _bank() => [
  for (var i = 0; i < 40; i++)
    FrasePrompt('Frase de teste número $i é…', 'Cotidiano'),
  for (var i = 0; i < 40; i++)
    FrasePrompt('Três coisas do teste $i:', 'Cotidiano', formato: 'tripla'),
];

CompleteFraseGame _game({
  int players = 4,
  int rounds = 1,
  int seed = 7,
  bool officialBank = false,
}) {
  final game = CompleteFraseGame(
    players: [
      for (var i = 1; i <= players; i++) (id: 'p$i', name: 'Jogador $i'),
    ],
    hostId: 'p1',
    config: FraseConfig(
      rounds: rounds,
      writeSeconds: 600,
      voteSeconds: 30,
      resultsSeconds: 15,
    ),
    random: Random(seed),
    prompts: officialBank ? null : _bank(),
  );
  game.start(_t0);
  return game;
}

List<Map> _meusDesafios(CompleteFraseGame game, String playerId) =>
    (game.viewFor(playerId, _t0)['meusDesafios'] as List).cast<Map>();

String _texto(CompleteFraseGame game, String playerId, Map desafio) {
  if ((desafio['itens'] as int? ?? 1) > 1) {
    return 'um de $playerId\ndois de $playerId\ntrês de $playerId';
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
          _texto(game, player.id, desafio),
          _t0,
        ),
        isNull,
        reason: '${player.id} em ${desafio['id']}',
      );
    }
  }
}

/// Abre a votação do confronto atual atravessando a apresentação
/// pelo relógio (3s por passo: frase, resposta 1, resposta 2).
void _abrirVotacao(CompleteFraseGame game) {
  var guard = 0;
  var now = _t0;
  while (game.phase == FrasePhase.votacao &&
      game.confrontoEtapa == ConfrontoEtapa.apresentacao &&
      guard++ < 10) {
    now = now.add(const Duration(seconds: 3));
    game.tick(now);
  }
  expect(game.confrontoEtapa, ConfrontoEtapa.votacao);
}

/// Todos os elegíveis votam na primeira resposta: fecha a votação
/// e abre a revelação.
void _votarTodos(CompleteFraseGame game) {
  for (final player in game.players) {
    final confronto = game.viewFor(player.id, _t0)['confrontoAtual'] as Map?;
    if (confronto == null || confronto['possoVotar'] != true) continue;
    final alvo =
        ((confronto['respostas'] as List).cast<Map>()).first['id'] as String;
    expect(game.vote(player.id, alvo, _t0), isNull, reason: player.id);
  }
  expect(game.confrontoEtapa, ConfrontoEtapa.revelacao);
}

void _confirmarTodos(CompleteFraseGame game, {Set<String> skip = const {}}) {
  for (final player in game.players) {
    if (skip.contains(player.id)) continue;
    expect(game.confirmAdvance(player.id, _t0), isNull, reason: player.id);
  }
}

/// Atravessa a votação inteira pelo fluxo normal: apresentação pelo
/// relógio, votos de todos, confirmação de todos em cada revelação.
void _atravessarVotacao(CompleteFraseGame game) {
  var guard = 0;
  while (game.phase == FrasePhase.votacao && guard++ < 100) {
    switch (game.confrontoEtapa) {
      case ConfrontoEtapa.apresentacao:
        _abrirVotacao(game);
      case ConfrontoEtapa.votacao:
        _votarTodos(game);
      case ConfrontoEtapa.revelacao:
        _confirmarTodos(game);
    }
  }
  expect(game.phase, FrasePhase.resultados);
}

void main() {
  group('tempo só na hora de responder', () {
    test('votação não avança por tempo, mesmo após horas', () {
      final game = _game();
      _answerAll(game);
      expect(game.phase, FrasePhase.votacao);
      _abrirVotacao(game);
      final indice = game.confrontoIndice;

      final depois = _t0.add(const Duration(hours: 5));
      expect(game.tick(depois), isFalse);
      expect(game.phase, FrasePhase.votacao);
      expect(game.confrontoEtapa, ConfrontoEtapa.votacao);
      expect(game.confrontoIndice, indice);

      final view = game.viewFor('p1', depois);
      expect(view['semRelogio'], isTrue);
      expect(view['tempoDaFase'], 0);
      expect(view['segundosRestantes'], 0);
      expect(view['aguardandoConfirmacao'], isFalse);

      // E votar continua valendo depois de todo esse tempo.
      _votarTodos(game);
    });

    test('revelação mostra votos e pontos e só passa com todos '
        'confirmando', () {
      final game = _game();
      _answerAll(game);
      _abrirVotacao(game);
      _votarTodos(game);
      final indice = game.confrontoIndice;

      // Revelação completa de uma vez: quem votou em quem + pontos.
      final cena = game.viewFor('p1', _t0)['confrontoAtual'] as Map;
      expect(cena['totalVotos'], 2, reason: '4 jogadores, 2 autores');
      expect((cena['votosRevelados'] as List), hasLength(2));
      expect(cena['pontosRevelados'], isTrue);

      // Tempo nenhum passa da revelação.
      final depois = _t0.add(const Duration(hours: 5));
      expect(game.tick(depois), isFalse);
      expect(game.confrontoEtapa, ConfrontoEtapa.revelacao);
      expect(game.confrontoIndice, indice);

      // Visão da confirmação para a tela.
      var view = game.viewFor('p1', _t0);
      expect(view['aguardandoConfirmacao'], isTrue);
      expect(view['euConfirmei'], isFalse);
      expect(view['confirmados'], isEmpty);
      expect(
        (view['faltamConfirmar'] as List).cast<String>(),
        containsAll(['p1', 'p2', 'p3', 'p4']),
      );
      final confirmacao = view['confirmacao'] as Map;
      expect(confirmacao['contexto'], 'revelacao');
      expect(confirmacao['acao'], 'confirmar');
      expect((confirmacao['faltam'] as List), hasLength(4));

      // Todos menos um confirmam: continua na revelação.
      _confirmarTodos(game, skip: {'p4'});
      expect(game.confrontoEtapa, ConfrontoEtapa.revelacao);
      expect(game.confrontoIndice, indice);
      view = game.viewFor('p1', _t0);
      expect(view['euConfirmei'], isTrue);
      expect(
        (view['confirmados'] as List).cast<String>(),
        containsAll(['p1', 'p2', 'p3']),
      );
      expect(view['faltamConfirmar'], ['p4']);
      final jogadores = (view['jogadores'] as List).cast<Map>();
      expect(
        jogadores.firstWhere((j) => j['id'] == 'p4')['confirmou'],
        isFalse,
      );
      expect(jogadores.firstWhere((j) => j['id'] == 'p1')['confirmou'], isTrue);

      // Confirmar de novo é inofensivo; o último destrava.
      expect(game.confirmAdvance('p1', _t0), isNull);
      expect(game.confrontoIndice, indice);
      expect(game.confirmAdvance('p4', _t0), isNull);
      expect(game.confrontoIndice, indice + 1);
      expect(game.confrontoEtapa, ConfrontoEtapa.apresentacao);
      expect(game.viewFor('p1', _t0)['aguardandoConfirmacao'], isFalse);
    });

    test('resultados não avançam por tempo; todos confirmando, '
        'próxima rodada', () {
      final game = _game(rounds: 2);
      _answerAll(game);
      _atravessarVotacao(game);
      expect(game.round, 1);

      final depois = _t0.add(const Duration(hours: 5));
      expect(game.tick(depois), isFalse);
      expect(game.phase, FrasePhase.resultados);
      expect(game.round, 1);

      final view = game.viewFor('p2', depois);
      expect(view['semRelogio'], isTrue);
      expect(view['tempoDaFase'], 0);
      expect((view['confirmacao'] as Map)['contexto'], 'resultados');

      _confirmarTodos(game, skip: {'p2'});
      expect(game.phase, FrasePhase.resultados);
      expect(game.confirmAdvance('p2', _t0), isNull);
      expect(game.phase, FrasePhase.escrita);
      expect(game.round, 2);
    });

    test('confirmar fora de etapa de confirmação é recusado', () {
      final game = _game();
      expect(
        game.confirmAdvance('p1', _t0),
        isNotNull,
        reason: 'escrita não confirma, responde',
      );
      _answerAll(game);
      _abrirVotacao(game);
      expect(
        game.confirmAdvance('p1', _t0),
        isNotNull,
        reason: 'votação fecha votando, não confirmando',
      );
    });

    test('desconectado não trava revelação nem resultados', () {
      final game = _game(rounds: 1);
      _answerAll(game);
      _abrirVotacao(game);
      _votarTodos(game);
      final indice = game.confrontoIndice;

      _confirmarTodos(game, skip: {'p4'});
      expect(game.confrontoIndice, indice);
      // p4 cai sem confirmar: a mesa passa sem ele.
      game.setConnected('p4', false, _t0);
      expect(game.confrontoIndice, indice + 1);

      // Resto da votação sem o p4 (ele também não trava os votos).
      var guard = 0;
      while (game.phase == FrasePhase.votacao && guard++ < 100) {
        switch (game.confrontoEtapa) {
          case ConfrontoEtapa.apresentacao:
            _abrirVotacao(game);
          case ConfrontoEtapa.votacao:
            for (final player in game.players) {
              if (!player.connected) continue;
              final confronto =
                  game.viewFor(player.id, _t0)['confrontoAtual'] as Map?;
              if (confronto == null || confronto['possoVotar'] != true) {
                continue;
              }
              final alvo =
                  ((confronto['respostas'] as List).cast<Map>()).first['id']
                      as String;
              expect(game.vote(player.id, alvo, _t0), isNull);
            }
            expect(game.confrontoEtapa, ConfrontoEtapa.revelacao);
          case ConfrontoEtapa.revelacao:
            _confirmarTodos(game, skip: {'p4'});
        }
      }
      expect(game.phase, FrasePhase.resultados);

      // Nos resultados, idem: conectados confirmam e o pódio vem.
      _confirmarTodos(game, skip: {'p4'});
      expect(game.phase, FrasePhase.fim);
    });

    test('emergência do anfitrião continua existindo (avancar)', () {
      final game = _game();
      _answerAll(game);
      _abrirVotacao(game);
      _votarTodos(game);
      // Ninguém confirmou, mas o anfitrião força: passa.
      expect(
        game.forceAdvance('p2', _t0),
        isNotNull,
        reason: 'só o anfitrião força',
      );
      expect(game.forceAdvance(game.hostId, _t0), isNull);
      expect(game.confrontoIndice, 2);
    });
  });

  group('enviar trava', () {
    test('reenviar/editar slot enviado é recusado e preserva o texto', () {
      final game = _game(players: 3);
      final desafio = _meusDesafios(game, 'p1').first;
      expect(
        game.submitAnswer('p1', desafio['id'] as String, 'primeira', _t0),
        isNull,
      );
      expect(
        game.submitAnswer('p1', desafio['id'] as String, 'melhorada', _t0),
        isNotNull,
      );
      final salvo = _meusDesafios(
        game,
        'p1',
      ).firstWhere((d) => d['id'] == desafio['id']);
      expect(salvo['minhaResposta'], 'primeira');
      expect(salvo['respondido'], isTrue);
      expect(salvo['travado'], isTrue);
      expect(salvo['editavel'], isFalse);
    });

    test('resposta pronta trava também (não troca pela própria nem '
        'pede outra)', () {
      final game = _game(officialBank: true);
      final desafio = _meusDesafios(
        game,
        'p1',
      ).firstWhere((d) => d['temRespostaPronta'] == true);
      expect(game.useReadyAnswer('p1', desafio['id'] as String, _t0), isNull);
      expect(
        game.submitAnswer('p1', desafio['id'] as String, 'a minha', _t0),
        isNotNull,
      );
      expect(
        game.useReadyAnswer('p1', desafio['id'] as String, _t0),
        isNotNull,
      );
      final salvo = _meusDesafios(
        game,
        'p1',
      ).firstWhere((d) => d['id'] == desafio['id']);
      expect(salvo['minhaPronta'], isTrue, reason: 'pronta vale metade');
      expect(salvo['travado'], isTrue);
    });

    test('pronta depois de enviar a própria também é recusada', () {
      final game = _game(officialBank: true);
      final desafio = _meusDesafios(game, 'p1').first;
      expect(
        game.submitAnswer('p1', desafio['id'] as String, 'a minha', _t0),
        isNull,
      );
      expect(
        game.useReadyAnswer('p1', desafio['id'] as String, _t0),
        isNotNull,
      );
      final salvo = _meusDesafios(
        game,
        'p1',
      ).firstWhere((d) => d['id'] == desafio['id']);
      expect(salvo['minhaResposta'], 'a minha');
      expect(salvo['minhaPronta'], isFalse);
    });

    test('enviadas as duas, a escrita do jogador encerra sozinha', () {
      final game = _game();
      final desafios = _meusDesafios(game, 'p1');
      expect(desafios, hasLength(2));
      // Trocar entre as frases antes de enviar cada uma: envia a
      // segunda primeiro, depois a primeira.
      expect(
        game.submitAnswer(
          'p1',
          desafios[1]['id'] as String,
          'segunda frase',
          _t0,
        ),
        isNull,
      );
      var view = game.viewFor('p1', _t0);
      expect(view['minhasRespostasEnviadas'], 1);
      expect(view['termineiEscrita'], isFalse);
      expect(
        game.submitAnswer(
          'p1',
          desafios[0]['id'] as String,
          'primeira frase',
          _t0,
        ),
        isNull,
      );
      view = game.viewFor('p1', _t0);
      expect(view['minhasRespostasEnviadas'], 2);
      expect(view['termineiEscrita'], isTrue);
      // A fase continua aberta para os outros; para o p1, acabou —
      // sem confirmação extra e sem editar nada.
      expect(game.phase, FrasePhase.escrita);
      expect(
        game.submitAnswer(
          'p1',
          desafios[0]['id'] as String,
          'quero mudar',
          _t0,
        ),
        isNotNull,
      );
      _answerAll(game, skip: {'p1'});
      expect(
        game.phase,
        FrasePhase.votacao,
        reason: 'todos enviaram as duas: votação abre',
      );
    });
  });

  group('solo: bots confirmam no ritmo deles', () {
    SoloSession session() => SoloSession(
      humanName: 'Cainã',
      humanAvatarId: 'raposa',
      humanCorId: 'amarelo',
      config: const SoloConfig(
        fraseConfig: FraseConfig(modo: 'relampago', criacaoFrases: false),
        botCount: 5,
      ),
      random: Random(42),
    );

    test('revelação espera o humano; bots confirmam sozinhos', () {
      final solo = session();
      var now = _t0;
      solo.start(now);

      // Humano responde as duas; bots no ritmo deles.
      for (final desafio
          in (solo.view(now)['meusDesafios'] as List).cast<Map>()) {
        expect(
          solo.humanAction({
            'kind': 'responder',
            'desafioId': desafio['id'],
            'texto': 'resposta do humano',
          }, now),
          isNull,
        );
      }
      var guard = 0;
      while (solo.view(now)['fase'] == 'escrita' && guard++ < 300) {
        now = now.add(const Duration(seconds: 1));
        solo.step(now);
      }
      expect(solo.view(now)['fase'], 'votacao');

      // Até a primeira revelação: humano vota quando pode.
      guard = 0;
      while (guard++ < 600) {
        final view = solo.view(now);
        final confronto = view['confrontoAtual'] as Map?;
        if (confronto?['etapa'] == 'revelacao') break;
        if (confronto != null &&
            confronto['possoVotar'] == true &&
            confronto['meuVoto'] == null) {
          final respostas = (confronto['respostas'] as List).cast<Map>();
          solo.humanAction({
            'kind': 'votar',
            'answerId': respostas.first['id'],
          }, now);
        }
        now = now.add(const Duration(seconds: 1));
        solo.step(now);
      }
      var view = solo.view(now);
      expect((view['confrontoAtual'] as Map)['etapa'], 'revelacao');
      final indice = view['confrontoIndice'];
      expect(view['aguardandoConfirmacao'], isTrue);
      expect(view['euConfirmei'], isFalse);

      // Bots confirmam nos ritmos deles, sem o humano tocar em nada;
      // a revelação continua em cena esperando o humano.
      for (var i = 0; i < 20; i++) {
        now = now.add(const Duration(seconds: 1));
        solo.step(now);
      }
      view = solo.view(now);
      expect(
        view['confrontoIndice'],
        indice,
        reason: 'revelação não passa por tempo nem sem o humano',
      );
      expect((view['confrontoAtual'] as Map)['etapa'], 'revelacao');
      final confirmados = (view['confirmados'] as List).cast<String>();
      expect(confirmados, hasLength(5), reason: 'os 5 bots confirmaram');
      expect(confirmados, isNot(contains(SoloSession.humanId)));
      expect(view['faltamConfirmar'], [SoloSession.humanId]);
      // Avatar/cor enriquecidos na confirmação para a tela.
      final confirmacao = view['confirmacao'] as Map;
      for (final pessoa in (confirmacao['confirmados'] as List).cast<Map>()) {
        expect(pessoa['avatarId'], isNotNull);
        expect(pessoa['corId'], isNotNull);
      }

      // Humano confirma: próximo confronto entra.
      expect(solo.humanAction({'kind': 'confirmar'}, now), isNull);
      view = solo.view(now);
      expect(view['confrontoIndice'], (indice as int) + 1);
    });

    test('partida solo completa confirmando revelação e resultados', () {
      final solo = session();
      var now = _t0;
      solo.start(now);
      var guard = 0;
      while (!solo.isFinished && guard++ < 5000) {
        final view = solo.view(now);
        switch (view['fase']) {
          case 'escrita':
            for (final desafio in (view['meusDesafios'] as List).cast<Map>()) {
              if (desafio['respondido'] == true) continue;
              final itens = desafio['itens'] as int? ?? 1;
              solo.humanAction({
                'kind': 'responder',
                'desafioId': desafio['id'],
                'texto': itens > 1
                    ? 'primeiro item\nsegundo item\nterceiro item'
                    : view['umaPalavra'] == true
                    ? 'bagunça'
                    : 'com a turma inteira rindo junto',
              }, now);
            }
          case 'votacao':
            final confronto = view['confrontoAtual'] as Map?;
            if (confronto != null &&
                confronto['possoVotar'] == true &&
                confronto['meuVoto'] == null) {
              final respostas = (confronto['respostas'] as List).cast<Map>();
              solo.humanAction({
                'kind': 'votar',
                'answerId': respostas.first['id'],
              }, now);
            }
        }
        if (view['aguardandoConfirmacao'] == true &&
            view['euConfirmei'] != true) {
          expect(solo.humanAction({'kind': 'confirmar'}, now), isNull);
        }
        now = now.add(const Duration(seconds: 1));
        solo.step(now);
      }
      expect(solo.isFinished, isTrue, reason: 'solo até o pódio');
      expect(solo.view(now)['vencedores'], isNotEmpty);
    });
  });
}
