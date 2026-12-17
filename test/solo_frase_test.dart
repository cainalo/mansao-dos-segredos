import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';
import 'package:mansao_dos_segredos/game/solo_bots.dart';
import 'package:mansao_dos_segredos/game/solo_session.dart';

SoloSession _session({
  int seed = 42,
  int botCount = 5,
  FraseConfig fraseConfig = const FraseConfig(modo: 'relampago'),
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

/// Roda a partida inteira com relógio falso: o humano responde e
/// vota na hora, os bots agem nos tempos simulados.
SoloSession _playFullMatch(SoloSession session) {
  var now = DateTime(2026, 12, 17, 12);
  session.start(now);
  var guard = 0;
  while (!session.isFinished && guard++ < 5000) {
    final view = session.view(now);
    switch (view['fase']) {
      case 'escrita':
        if (view['minhaResposta'] == null) {
          session.humanAction({
            'kind': 'resposta',
            'texto': view['umaPalavra'] == true
                ? 'bagunça'
                : 'com a turma inteira rindo junto',
          }, now);
        }
      case 'votacao':
        if (view['meuVoto'] == null) {
          final respostas = (view['respostas'] as List).cast<Map>();
          final alvo = respostas.firstWhere((r) => r['minha'] != true);
          session.humanAction({'kind': 'voto', 'respostaId': alvo['id']}, now);
        }
    }
    now = now.add(const Duration(seconds: 1));
    session.step(now);
  }
  return session;
}

void main() {
  group('bots simulados', () {
    test('sorteio sem repetir personagem e fora do avatar humano', () {
      final bots = pickSoloBots(7, Random(7), excludeAvatarId: 'raposa');
      expect(bots, hasLength(7));
      expect(bots.map((b) => b.avatarId).toSet(), hasLength(7));
      expect(bots.any((b) => b.avatarId == 'raposa'), isFalse);
      expect(bots.map((b) => b.personality).toSet().length, greaterThan(2));
    });

    test('respostas variam e respeitam limite e uma palavra só', () {
      final brain = SoloBotBrain(Random(3));
      final bot = soloBotCast.first;
      final answers = {
        for (var i = 0; i < 30; i++)
          brain.answer(
            bot,
            formato: 'completar',
            categoria: 'Cotidiano',
            limite: 90,
            umaPalavra: false,
          ),
      };
      expect(answers.length, greaterThan(20));
      expect(answers.every((a) => a.length <= 90 && a.isNotEmpty), isTrue);

      final palavra = brain.answer(
        bot,
        formato: 'uma-palavra',
        categoria: 'Comida',
        limite: 24,
        umaPalavra: true,
      );
      expect(palavra.contains(' '), isFalse);
    });

    test('voto do bot é sempre uma das opções e varia', () {
      final brain = SoloBotBrain(Random(9));
      final options = [
        (id: 'a', text: 'com amor e bolo de vó'),
        (id: 'b', text: 'jamais, isso é óbvio e sempre foi assim!'),
        (id: 'c', text: 'montado num dinossauro de pijama na lua'),
      ];
      final votes = {
        for (var i = 0; i < 40; i++)
          brain.chooseVote(soloBotCast[i % soloBotCast.length], options),
      };
      expect(votes.length, greaterThan(1));
      expect(votes.every(['a', 'b', 'c'].contains), isTrue);
    });
  });

  group('sessão solo', () {
    test('partida completa termina com bots respondendo e votando', () {
      final session = _playFullMatch(_session());
      expect(session.isFinished, isTrue);
      final view = session.view(DateTime(2026, 12, 17, 13));
      expect(view['fase'], 'fim');
      expect(view['solo'], isTrue);
      expect(view['vencedores'], isNotEmpty);
      final jogadores = (view['jogadores'] as List).cast<Map>();
      expect(jogadores, hasLength(6));
      // Bots pontuaram: a mesa simulada jogou de verdade.
      final botPoints = jogadores
          .where((j) => j['id'] != SoloSession.humanId)
          .fold<int>(0, (sum, j) => sum + (j['pontos'] as int));
      expect(botPoints, greaterThan(0));
      // Perfis enriquecidos para a tela.
      expect(jogadores.every((j) => j['avatarId'] != null), isTrue);
    });

    test('sem repetição de frases na partida e variedade entre partidas', () {
      final first = _playFullMatch(_session(seed: 1));
      expect(
        first.seenPromptTexts.length,
        first.game.config.rounds,
        reason: 'cada rodada com prompt inédito',
      );
      final second = _playFullMatch(_session(seed: 2));
      final third = _playFullMatch(_session(seed: 3));
      final sets = [
        first.seenPromptTexts,
        second.seenPromptTexts,
        third.seenPromptTexts,
      ];
      // Partidas com sementes diferentes não são reprises idênticas.
      expect(sets[0] == sets[1] && sets[1] == sets[2], isFalse);
    });

    test('histórico recente sai do baralho da próxima partida', () {
      final first = _playFullMatch(_session(seed: 5));
      final next = _playFullMatch(
        _session(seed: 5, recent: first.seenPromptTexts.toList()),
      );
      expect(
        next.seenPromptTexts.intersection(first.seenPromptTexts),
        isEmpty,
      );
    });

    test('jogar de novo mantém a mesa e termina outra partida', () {
      final session = _playFullMatch(_session(seed: 11));
      var now = DateTime(2026, 12, 17, 14);
      expect(
        session.humanAction({'kind': 'jogar_de_novo'}, now),
        isNull,
      );
      expect(session.game.matchNumber, 2);
      var guard = 0;
      while (!session.isFinished && guard++ < 5000) {
        final view = session.view(now);
        if (view['fase'] == 'escrita' && view['minhaResposta'] == null) {
          session.humanAction({
            'kind': 'resposta',
            'texto': view['umaPalavra'] == true ? 'festa' : 'do meu jeito',
          }, now);
        }
        if (view['fase'] == 'votacao' && view['meuVoto'] == null) {
          final respostas = (view['respostas'] as List).cast<Map>();
          final alvo = respostas.firstWhere((r) => r['minha'] != true);
          session.humanAction({'kind': 'voto', 'respostaId': alvo['id']}, now);
        }
        now = now.add(const Duration(seconds: 1));
        session.step(now);
      }
      expect(session.isFinished, isTrue);
    });
  });
}
