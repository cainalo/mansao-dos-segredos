import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/complete_frase_phrases.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';
import 'package:mansao_dos_segredos/game/solo_bots.dart';
import 'package:mansao_dos_segredos/game/solo_session.dart';

SoloSession _session({
  int seed = 42,
  int botCount = 5,
  // Criação desligada aqui: estes testes jogam direto; a criação
  // (ligada por padrão no solo) tem cobertura em frases_criadas_test.
  FraseConfig fraseConfig = const FraseConfig(
    modo: 'relampago',
    criacaoFrases: false,
  ),
  List<String> recent = const [],
}) {
  return SoloSession(
    humanName: 'Cainã',
    humanAvatarId: 'raposa',
    humanCorId: 'amarelo',
    config: SoloConfig(fraseConfig: fraseConfig, botCount: botCount),
    random: Random(seed),
    recentPromptTexts: recent,
  );
}

/// Roda a partida inteira com relógio falso: o humano responde os 2
/// desafios (enviou, travou), vota nos confrontos alheios e confirma
/// para passar da revelação/resultados; os bots agem nos tempos
/// simulados e confirmam no ritmo deles.
SoloSession _playFullMatch(SoloSession session) {
  var now = DateTime(2026, 12, 17, 12);
  session.start(now);
  var guard = 0;
  while (!session.isFinished && guard++ < 5000) {
    final view = session.view(now);
    switch (view['fase']) {
      case 'escrita':
        for (final desafio in (view['meusDesafios'] as List).cast<Map>()) {
          if (desafio['respondido'] == true) continue;
          final itens = desafio['itens'] as int? ?? 1;
          final texto = itens > 1
              ? 'primeiro item\nsegundo item\nterceiro item'
              : view['umaPalavra'] == true
              ? 'bagunça'
              : 'com a turma inteira rindo junto';
          final erro = session.humanAction({
            'kind': 'responder',
            'desafioId': desafio['id'],
            'texto': texto,
          }, now);
          expect(erro, isNull, reason: 'humano em ${desafio['id']}');
        }
      case 'votacao':
        final confronto = view['confrontoAtual'] as Map?;
        if (confronto != null &&
            confronto['possoVotar'] == true &&
            confronto['meuVoto'] == null) {
          final respostas = (confronto['respostas'] as List).cast<Map>();
          final alvo = respostas.firstWhere((r) => r['minha'] != true);
          final erro = session.humanAction({
            'kind': 'votar',
            'answerId': alvo['id'],
          }, now);
          expect(erro, isNull);
        }
    }
    // Revelação/resultados não passam por tempo: o humano confirma
    // (os bots confirmam sozinhos no ritmo deles).
    if (view['aguardandoConfirmacao'] == true && view['euConfirmei'] != true) {
      expect(session.humanAction({'kind': 'confirmar'}, now), isNull);
    }
    now = now.add(const Duration(seconds: 1));
    session.step(now);
  }
  expect(session.isFinished, isTrue, reason: 'partida solo até o pódio');
  return session;
}

void main() {
  group('bots simulados', () {
    test('sorteio sem repetir personagem e fora do avatar humano', () {
      final bots = pickSoloBots(7, Random(7), excludeAvatarId: 'raposa');
      expect(bots, hasLength(7));
      expect(bots.map((b) => b.avatarId).toSet(), hasLength(7));
      expect(bots.map((b) => b.avatarId), isNot(contains('raposa')));
    });

    test('resposta respeita limite e uma-palavra', () {
      final brain = SoloBotBrain(Random(1));
      final bot = soloBotCast.first;
      for (var i = 0; i < 30; i++) {
        final texto = brain.answer(
          bot,
          formato: 'completar',
          categoria: 'Cotidiano',
          limite: 40,
          umaPalavra: false,
        );
        expect(texto.length, lessThanOrEqualTo(40));
        final palavra = brain.answer(
          bot,
          formato: 'uma-palavra',
          categoria: 'Cotidiano',
          limite: 24,
          umaPalavra: true,
        );
        expect(palavra.contains(' '), isFalse);
      }
    });

    test('tripla gera 3 itens; com nome reage ao citado', () {
      final brain = SoloBotBrain(Random(2));
      final bot = soloBotCast.first;
      for (var i = 0; i < 20; i++) {
        final texto = brain.answer(
          bot,
          formato: 'tripla',
          categoria: 'Família',
          limite: 40,
          umaPalavra: false,
          itens: 3,
        );
        final itens = texto
            .split('\n')
            .where((l) => l.trim().isNotEmpty)
            .toList();
        expect(itens, hasLength(3));
        for (final item in itens) {
          expect(item.length, lessThanOrEqualTo(40));
        }
      }
      var reagiu = 0;
      for (var i = 0; i < 30; i++) {
        final texto = brain.answer(
          bot,
          formato: 'completar',
          categoria: 'Cotidiano',
          limite: 90,
          umaPalavra: false,
          nomeCitado: 'Cainã',
        );
        if (texto.contains('Cainã')) reagiu++;
      }
      expect(
        reagiu,
        greaterThan(5),
        reason: 'boa parte das respostas cita o nome do prompt',
      );
    });
  });

  group('partida solo um contra um', () {
    test('partida completa com bots até o pódio, sem repetir prompt', () {
      final session = _playFullMatch(_session());
      final view = session.view(DateTime(2026, 12, 17, 13));
      expect(view['fase'], 'fim');
      expect(view['vencedores'], isNotEmpty);
      expect((view['placar'] as List), isNotEmpty);
      // Relâmpago: 3 rodadas × 6 jogadores = 18 prompts distintos.
      expect(session.seenPromptTexts, hasLength(18));
      // Confrontos da última rodada revelados com avatar/cor dos bots.
      final confrontos = (view['confrontos'] as List).cast<Map>();
      expect(confrontos, hasLength(6));
      for (final confronto in confrontos) {
        for (final resposta in (confronto['respostas'] as List).cast<Map>()) {
          expect(resposta['autorAvatarId'], isNotNull);
          expect(resposta['autorCorId'], isNotNull);
        }
      }
    });

    test('bots respondem os 2 desafios e votam só em confronto alheio', () {
      final session = _session(seed: 8);
      var now = DateTime(2026, 12, 17, 12);
      session.start(now);
      // Humano responde na hora; bots no ritmo deles.
      final view0 = session.view(now);
      expect((view0['meusDesafios'] as List), hasLength(2));
      for (final desafio in (view0['meusDesafios'] as List).cast<Map>()) {
        session.humanAction({
          'kind': 'responder',
          'desafioId': desafio['id'],
          'texto': 'resposta do humano',
        }, now);
      }
      var guard = 0;
      while (session.view(now)['fase'] == 'escrita' && guard++ < 200) {
        now = now.add(const Duration(seconds: 1));
        session.step(now);
      }
      final view = session.view(now);
      expect(view['fase'], 'votacao');
      expect(view['respostasEnviadas'], 12, reason: '6 jogadores × 2');
      expect(view['quantosResponderam'], 6);
      // Nos confrontos em que o humano é autor, os bots fecham sozinhos.
      guard = 0;
      var viuConfrontoDoHumano = false;
      while (session.view(now)['fase'] == 'votacao' && guard++ < 500) {
        final v = session.view(now);
        final confronto = v['confrontoAtual'] as Map?;
        if (confronto?['souAutor'] == true) viuConfrontoDoHumano = true;
        if (confronto != null &&
            confronto['possoVotar'] == true &&
            confronto['meuVoto'] == null) {
          final respostas = (confronto['respostas'] as List).cast<Map>();
          session.humanAction({
            'kind': 'votar',
            'answerId': respostas.first['id'],
          }, now);
        }
        // Revelação só passa com todo mundo confirmando.
        if (v['aguardandoConfirmacao'] == true && v['euConfirmei'] != true) {
          expect(session.humanAction({'kind': 'confirmar'}, now), isNull);
        }
        now = now.add(const Duration(seconds: 1));
        session.step(now);
      }
      expect(viuConfrontoDoHumano, isTrue);
      expect(session.view(now)['fase'], 'resultados');
    });

    test('cena aberta congela bots e relógio', () {
      final session = _session(seed: 4);
      var now = DateTime(2026, 12, 17, 12);
      session.start(now);
      expect(session.humanAction({'kind': 'cena_aberta'}, now), isNull);
      now = now.add(const Duration(minutes: 5));
      session.step(now);
      final view = session.view(now);
      expect(view['fase'], 'escrita');
      expect(
        view['respostasEnviadas'],
        0,
        reason: 'bot nenhum respondeu durante a leitura',
      );
      expect(view['relogioPausado'], isTrue);
      expect(session.humanAction({'kind': 'cena_fechada'}, now), isNull);
      // Depois do toque, os bots voltam a agir.
      var guard = 0;
      while ((session.view(now)['respostasEnviadas'] as int) == 0 &&
          guard++ < 120) {
        now = now.add(const Duration(seconds: 1));
        session.step(now);
      }
      expect(session.view(now)['respostasEnviadas'], greaterThan(0));
    });

    test('prompts recentes ficam fora do baralho solo', () {
      final recentes = [
        for (final prompt in frasePrompts)
          if (prompt.formato == 'completar') prompt.texto,
      ].take(60).toList();
      final session = _session(seed: 6, recent: recentes);
      final now = DateTime(2026, 12, 17, 12);
      session.start(now);
      expect(session.seenPromptTexts, hasLength(6));
      for (final texto in session.seenPromptTexts) {
        expect(recentes, isNot(contains(texto)));
      }
    });

    test('jogar de novo mantém a série e os bots', () {
      final session = _playFullMatch(_session(seed: 12));
      final now = DateTime(2026, 12, 17, 14);
      expect(session.humanAction({'kind': 'jogar_de_novo'}, now), isNull);
      final view = session.view(now);
      expect(view['fase'], 'escrita');
      expect(view['partida'], 2);
      expect((view['meusDesafios'] as List), hasLength(2));
    });
  });
}
