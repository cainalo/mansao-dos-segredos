import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mansao_dos_segredos/data/complete_frase_phrases.dart';
import 'package:mansao_dos_segredos/data/frase_respostas.dart';
import 'package:mansao_dos_segredos/data/respostas_bilhete_personagem.dart';
import 'package:mansao_dos_segredos/data/respostas_completar_1.dart';
import 'package:mansao_dos_segredos/data/respostas_completar_2.dart';
import 'package:mansao_dos_segredos/data/respostas_completar_3.dart';
import 'package:mansao_dos_segredos/data/respostas_desculpa_mensagem.dart';
import 'package:mansao_dos_segredos/data/respostas_legenda_letra.dart';
import 'package:mansao_dos_segredos/data/respostas_palavra.dart';
import 'package:mansao_dos_segredos/data/respostas_polemica.dart';
import 'package:mansao_dos_segredos/data/respostas_titulo_slogan.dart';
import 'package:mansao_dos_segredos/data/respostas_tripla.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';
import 'package:mansao_dos_segredos/game/solo_bots.dart';
import 'package:mansao_dos_segredos/game/solo_session.dart';
import 'package:mansao_dos_segredos/ui/complete_frase_screen.dart';
import 'package:mansao_dos_segredos/ui/home_screen.dart';

/// Turmora 3.3.0 — Complete a frase sem apresentador:
/// uma explicação por rodada (só avança no toque, relógio pausado),
/// duas frases trocáveis antes de enviar cada uma, resposta pronta
/// específica da frase valendo metade, bots e robô respondendo do
/// banco da frase, votação cinematográfica (apresentação →
/// votação com autores → revelação completa → próximo confronto) e
/// home como catálogo, com as ações dentro da tela do jogo.
///
/// Regras do Cainã (2026-12-17) por cima disso: tempo só na hora de
/// responder (votação sem relógio, revelação/resultados só com
/// todos confirmando) e enviou, travou (resposta enviada, inclusive
/// a pronta, não se edita nem se troca).

final _t0 = DateTime(2026, 12, 17, 12);

/// Formata uma resposta do banco como o motor/bot entregam: `{nome}`
/// substituído e, na tripla, os 3 itens separados por quebra de linha.
String _formatarBanco(String texto, {String? nomeCitado, int itens = 1}) {
  var formatado = texto;
  if (nomeCitado != null) {
    formatado = formatado.replaceAll('{nome}', nomeCitado);
  }
  if (itens > 1) {
    final partes = [
      for (final item in formatado.split('|'))
        if (item.trim().isNotEmpty) item.trim(),
    ];
    if (partes.length >= itens) return partes.take(itens).join('\n');
  }
  return formatado.replaceAll(RegExp(r'\s+'), ' ').trim();
}

Set<String> _bancoFormatado(
  String textoOriginal, {
  String? nomeCitado,
  int itens = 1,
}) => {
  for (final resposta in respostasPorFrase[textoOriginal] ?? const [])
    _formatarBanco(resposta.texto, nomeCitado: nomeCitado, itens: itens),
};

CompleteFraseGame _officialGame({
  int players = 4,
  FraseConfig config = const FraseConfig(
    rounds: 1,
    writeSeconds: 600,
    voteSeconds: 600,
    resultsSeconds: 600,
  ),
  int seed = 7,
}) {
  final game = CompleteFraseGame(
    players: [
      for (var i = 1; i <= players; i++) (id: 'p$i', name: 'Jogador $i'),
    ],
    hostId: 'p1',
    config: config,
    random: Random(seed),
  );
  game.start(_t0);
  return game;
}

List<Map> _meusDesafios(CompleteFraseGame game, String playerId) =>
    (game.viewFor(playerId, _t0)['meusDesafios'] as List).cast<Map>();

/// Responde tudo que falta (texto simples, válido no quadro atual).
void _answerRest(CompleteFraseGame game, {Set<String> skip = const {}}) {
  for (final player in game.players) {
    if (skip.contains(player.id)) continue;
    for (final desafio in _meusDesafios(game, player.id)) {
      if (desafio['respondido'] == true) continue;
      final itens = desafio['itens'] as int? ?? 1;
      final texto = itens > 1
          ? 'um de ${player.id}\ndois de ${player.id}\ntrês de ${player.id}'
          : game.currentFormat.umaPalavra
          ? 'palavra${player.id}'
          : 'resposta de ${player.id} em ${desafio['id']}';
      expect(
        game.submitAnswer(player.id, desafio['id'] as String, texto, _t0),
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

/// Atravessa a votação inteira pelo fluxo normal: apresentação pelo
/// relógio (3s por passo), elegíveis votam com [choose] (votação
/// sem relógio) e a revelação só passa com todos confirmando.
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
          final confronto =
              game.viewFor(player.id, now)['confrontoAtual'] as Map?;
          if (confronto == null ||
              confronto['possoVotar'] != true ||
              confronto['meuVoto'] != null) {
            continue;
          }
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
  group('banco de respostas específicas (cobertura)', () {
    test('registro é a união dos arquivos respostas_*, sem chave repetida', () {
      final arquivos = <String, Map<String, List<RespostaEspecifica>>>{
        'respostas_bilhete_personagem': respostasBilhetePersonagem,
        'respostas_completar_1': respostasCompletar1,
        'respostas_completar_2': respostasCompletar2,
        'respostas_completar_3': respostasCompletar3,
        'respostas_desculpa_mensagem': respostasDesculpaMensagem,
        'respostas_legenda_letra': respostasLegendaLetra,
        'respostas_palavra': respostasPalavra,
        'respostas_polemica': respostasPolemica,
        'respostas_titulo_slogan': respostasTituloSlogan,
        'respostas_tripla': respostasTripla,
      };
      final vistas = <String, String>{};
      for (final arquivo in arquivos.entries) {
        expect(arquivo.value, isNotEmpty, reason: arquivo.key);
        for (final chave in arquivo.value.keys) {
          expect(
            vistas.containsKey(chave),
            isFalse,
            reason:
                '"$chave" está em ${vistas[chave]} e em ${arquivo.key}: '
                'a união no registro perderia um dos bancos',
          );
          vistas[chave] = arquivo.key;
          expect(
            respostasPorFrase[chave],
            arquivo.value[chave],
            reason: '"$chave" (${arquivo.key}) fora do registro',
          );
        }
      }
      expect(respostasPorFrase.length, vistas.length);
    });

    test('todo prompt oficial tem >= 3 respostas; nenhuma chave órfã', () {
      final textos = frasePrompts.map((p) => p.texto).toSet();
      expect(textos.length, frasePrompts.length, reason: 'prompts únicos');
      for (final prompt in frasePrompts) {
        final banco = respostasPorFrase[prompt.texto];
        expect(
          banco,
          isNotNull,
          reason: 'sem respostas específicas: ${prompt.texto}',
        );
        expect(
          banco!.length,
          greaterThanOrEqualTo(3),
          reason: 'menos de 3 respostas: ${prompt.texto}',
        );
      }
      for (final chave in respostasPorFrase.keys) {
        expect(
          textos,
          contains(chave),
          reason: 'respostas para prompt inexistente: $chave',
        );
      }
      // Todo quadro tem prompts cobertos (senão o quadro some do sorteio).
      for (final formato in fraseFormatos) {
        final cobertos = frasePrompts.where(
          (p) =>
              p.formato == formato.id &&
              (respostasPorFrase[p.texto]?.length ?? 0) >= 3,
        );
        expect(cobertos, isNotEmpty, reason: formato.id);
      }
    });

    test('tons válidos, respostas distintas e limites por quadro', () {
      for (final prompt in frasePrompts) {
        final formato = formatoPorId(prompt.formato);
        final banco = respostasPorFrase[prompt.texto]!;
        final distintas = <String>{};
        for (final resposta in banco) {
          expect(
            tonsDeResposta,
            contains(resposta.tom),
            reason: 'tom "${resposta.tom}" em ${prompt.texto}',
          );
          expect(
            distintas.add(resposta.texto.toLowerCase()),
            isTrue,
            reason: 'resposta repetida em ${prompt.texto}: ${resposta.texto}',
          );
          if (resposta.texto.contains('{nome}')) {
            expect(
              prompt.texto,
              contains('{nome}'),
              reason:
                  'resposta cita {{nome}} sem a frase citar: '
                  '${prompt.texto}',
            );
          }
          // Nome citado longo e plausível: o limite tem de aguentar.
          final texto = resposta.texto.replaceAll('{nome}', 'Alexandra');
          if (formato.itens > 1) {
            final itens = texto.split('|').map((s) => s.trim()).toList();
            expect(
              itens,
              hasLength(3),
              reason: 'tripla sem 3 itens: ${prompt.texto} -> $texto',
            );
            for (final item in itens) {
              expect(item, isNotEmpty, reason: prompt.texto);
              expect(
                item.length,
                lessThanOrEqualTo(formato.limiteCaracteres),
                reason: 'item da tripla acima do limite: $item',
              );
            }
          } else {
            expect(texto.trim(), isNotEmpty, reason: prompt.texto);
            expect(
              texto,
              isNot(contains('|')),
              reason: 'pipe fora da tripla: ${prompt.texto} -> $texto',
            );
            expect(
              texto.length,
              lessThanOrEqualTo(formato.limiteCaracteres),
              reason:
                  '${prompt.formato} acima de ${formato.limiteCaracteres}: '
                  '${prompt.texto} -> $texto',
            );
            if (formato.umaPalavra) {
              expect(
                texto.trim(),
                isNot(contains(RegExp(r'\s'))),
                reason: 'uma-palavra com espaço: ${prompt.texto} -> $texto',
              );
            }
          }
        }
      }
    });
  });

  group('resposta pronta específica da frase', () {
    test('vem do banco daquela frase e vale metade dos pontos', () {
      final game = _officialGame(players: 4);
      final desafio = _meusDesafios(game, 'p1').first;
      expect(desafio['temRespostaPronta'], isTrue);
      expect(desafio['minhaPronta'], isFalse);
      expect(desafio['textoOriginal'], isNotEmpty);

      expect(game.useReadyAnswer('p1', desafio['id'] as String, _t0), isNull);
      final salvo = _meusDesafios(
        game,
        'p1',
      ).firstWhere((d) => d['id'] == desafio['id']);
      expect(salvo['respondido'], isTrue);
      expect(salvo['minhaPronta'], isTrue);
      expect(
        _bancoFormatado(
          desafio['textoOriginal'] as String,
          nomeCitado: desafio['nomeCitado'] as String?,
          itens: desafio['itens'] as int,
        ),
        contains(salvo['minhaResposta']),
        reason: 'resposta pronta tem de ser escrita para esta frase',
      );

      _answerRest(game);
      // Todo mundo vota na resposta pronta quando ela está em cena.
      _voteAll(
        game,
        choose: (respostas, voter) {
          for (final resposta in respostas) {
            if (resposta['pronta'] == true) return resposta['id'] as String;
          }
          return respostas.first['id'] as String;
        },
      );
      final prontas = <Map>[
        for (final confronto in _confrontos(game))
          for (final resposta in (confronto['respostas'] as List).cast<Map>())
            if (resposta['pronta'] == true) resposta,
      ];
      expect(prontas, hasLength(1));
      final pronta = prontas.single;
      expect(pronta['autorId'], 'p1');
      expect(pronta['votos'], 2, reason: 'os 2 elegíveis votaram nela');
      expect(
        pronta['pontos'],
        (2 * 100 + 50) ~/ 2,
        reason: 'resposta pronta vale metade (votos + bônus)',
      );
      expect(pronta['vencedora'], isTrue);
    });

    test('pronta enviada trava: escrever por cima ou pedir outra '
        'é recusado e o selo fica', () {
      final game = _officialGame(players: 4);
      final desafio = _meusDesafios(game, 'p1').first;
      expect(game.useReadyAnswer('p1', desafio['id'] as String, _t0), isNull);
      final pronta = _meusDesafios(
        game,
        'p1',
      ).firstWhere((d) => d['id'] == desafio['id'])['minhaResposta'];
      expect(
        game.submitAnswer(
          'p1',
          desafio['id'] as String,
          'minha resposta de verdade',
          _t0,
        ),
        isNotNull,
        reason: 'enviou a pronta, travou',
      );
      expect(
        game.useReadyAnswer('p1', desafio['id'] as String, _t0),
        isNotNull,
        reason: 'não troca por outra pronta',
      );
      final salvo = _meusDesafios(
        game,
        'p1',
      ).firstWhere((d) => d['id'] == desafio['id']);
      expect(salvo['minhaPronta'], isTrue, reason: 'pronta vale metade');
      expect(salvo['minhaResposta'], pronta);
      expect(salvo['travado'], isTrue);
      expect(salvo['editavel'], isFalse);
    });

    test('frase sem banco específico recusa a resposta pronta', () {
      final game = CompleteFraseGame(
        players: [for (var i = 1; i <= 4; i++) (id: 'p$i', name: 'Jogador $i')],
        hostId: 'p1',
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
        ),
        random: Random(3),
        prompts: [
          for (var i = 0; i < 20; i++)
            FrasePrompt('Frase customizada $i é…', 'Cotidiano'),
        ],
      );
      game.start(_t0);
      final desafio = _meusDesafios(game, 'p1').first;
      expect(desafio['temRespostaPronta'], isFalse);
      expect(
        game.useReadyAnswer('p1', desafio['id'] as String, _t0),
        isNotNull,
      );
      expect(
        _meusDesafios(
          game,
          'p1',
        ).firstWhere((d) => d['id'] == desafio['id'])['respondido'],
        isFalse,
      );
    });
  });

  group('bots e robô respondem do banco da frase', () {
    test('answerSpecific: do banco, pelo tom da personalidade', () {
      const tomDaPersonalidade = {
        BotPersonality.engracado: 'engracada',
        BotPersonality.polemico: 'polemica',
        BotPersonality.fofo: 'fofa',
        BotPersonality.absurdo: 'absurda',
        BotPersonality.competitivo: 'esperta',
        BotPersonality.dramatico: 'dramatica',
      };
      // Um prompt de cada quadro, incluindo tripla e uma-palavra.
      final amostras = <FrasePrompt>[
        for (final formato in fraseFormatos)
          frasePrompts.firstWhere((p) => p.formato == formato.id),
      ];
      for (final bot in soloBotCast) {
        for (final prompt in amostras) {
          final formato = formatoPorId(prompt.formato);
          final brain = SoloBotBrain(Random(11));
          final texto = brain.answerSpecific(
            bot,
            textoOriginal: prompt.texto,
            itens: formato.itens,
            nomeCitado: 'Cainã',
          );
          expect(texto, isNotNull, reason: '${bot.name} em ${prompt.texto}');
          expect(
            _bancoFormatado(
              prompt.texto,
              nomeCitado: 'Cainã',
              itens: formato.itens,
            ),
            contains(texto),
            reason: 'bot saiu do banco da frase: ${prompt.texto}',
          );
          // Havendo resposta do tom da personalidade, a primeira
          // escolha (sem memória) é desse tom.
          final banco = respostasPorFrase[prompt.texto]!;
          final doTom = banco.where(
            (r) => r.tom == tomDaPersonalidade[bot.personality],
          );
          if (doTom.isNotEmpty) {
            expect(
              {
                for (final r in doTom)
                  _formatarBanco(
                    r.texto,
                    nomeCitado: 'Cainã',
                    itens: formato.itens,
                  ),
              },
              contains(texto),
              reason:
                  '${bot.name} (${bot.personality.nome}) devia preferir '
                  'o tom ${tomDaPersonalidade[bot.personality]}',
            );
          }
          if (formato.itens > 1) {
            expect(texto!.split('\n'), hasLength(3));
          }
          if (formato.umaPalavra) {
            expect(texto, isNot(contains(' ')));
          }
        }
      }
      // Frase fora do banco: null (o procedural só entra aí).
      expect(
        SoloBotBrain(Random(1)).answerSpecific(
          soloBotCast.first,
          textoOriginal: 'Frase que não existe no banco…',
        ),
        isNull,
      );
    });

    test('robô do motor cobre o slot com resposta do banco da frase', () {
      final game = _officialGame(players: 4);
      // textoOriginal de cada confronto, antes de a escrita fechar.
      final originais = <String, Map>{};
      for (final player in game.players) {
        for (final desafio in _meusDesafios(game, player.id)) {
          originais[desafio['id'] as String] = desafio;
        }
      }
      _answerRest(game, skip: {'p4'});
      expect(game.forceAdvance('p1', _t0), isNull);
      expect(game.phase, FrasePhase.votacao);
      _voteAll(game);
      var doRobo = 0;
      for (final confronto in _confrontos(game)) {
        final original = originais[confronto['id']]!;
        for (final resposta in (confronto['respostas'] as List).cast<Map>()) {
          if (resposta['robo'] != true) continue;
          doRobo++;
          expect(
            _bancoFormatado(
              original['textoOriginal'] as String,
              nomeCitado: original['nomeCitado'] as String?,
              itens: original['itens'] as int,
            ),
            contains(resposta['texto']),
            reason:
                'robô respondeu fora do banco de '
                '"${original['textoOriginal']}"',
          );
        }
      }
      expect(doRobo, 2, reason: 'p4 tinha 2 slots para o robô cobrir');
    });

    test('bots do solo respondem do banco na partida de verdade', () {
      final session = SoloSession(
        humanName: 'Cainã',
        humanAvatarId: 'raposa',
        humanCorId: 'amarelo',
        config: const SoloConfig(
          fraseConfig: FraseConfig(
            rounds: 1,
            writeSeconds: 600,
            voteSeconds: 600,
            resultsSeconds: 600,
            criacaoFrases: false,
          ),
          botCount: 5,
        ),
        random: Random(21),
      );
      var now = _t0;
      session.start(now);
      // Desafios de cada bot (frase original) antes de responderem.
      final desafiosDosBots = <String, Map>{};
      for (final bot in session.bots) {
        for (final desafio in _meusDesafios(session.game, bot.id)) {
          desafiosDosBots[desafio['id'] as String] = desafio;
        }
      }
      final view0 = session.view(now);
      for (final desafio in (view0['meusDesafios'] as List).cast<Map>()) {
        expect(
          session.humanAction({
            'kind': 'responder',
            'desafioId': desafio['id'],
            'texto': 'resposta do humano',
          }, now),
          isNull,
        );
      }
      var guard = 0;
      while (!session.isFinished && guard++ < 3000) {
        final view = session.view(now);
        if (view['fase'] == 'votacao') {
          final confronto = view['confrontoAtual'] as Map?;
          if (confronto != null &&
              confronto['possoVotar'] == true &&
              confronto['meuVoto'] == null) {
            final respostas = (confronto['respostas'] as List).cast<Map>();
            session.humanAction({
              'kind': 'votar',
              'answerId': respostas.first['id'],
            }, now);
          }
        }
        // Revelação/resultados só passam com todos confirmando
        // (bots confirmam no ritmo deles; o humano, aqui).
        if (view['aguardandoConfirmacao'] == true &&
            view['euConfirmei'] != true) {
          expect(session.humanAction({'kind': 'confirmar'}, now), isNull);
        }
        now = now.add(const Duration(seconds: 1));
        session.step(now);
      }
      expect(session.isFinished, isTrue);
      final view = session.view(now);
      var respostasDeBot = 0;
      for (final confronto in (view['confrontos'] as List).cast<Map>()) {
        final original = desafiosDosBots[confronto['id']];
        for (final resposta in (confronto['respostas'] as List).cast<Map>()) {
          final autorId = resposta['autorId'] as String;
          if (!autorId.startsWith('bot-')) continue;
          respostasDeBot++;
          expect(original, isNotNull, reason: 'confronto ${confronto['id']}');
          expect(
            _bancoFormatado(
              original!['textoOriginal'] as String,
              nomeCitado: original['nomeCitado'] as String?,
              itens: original['itens'] as int,
            ),
            contains(resposta['texto']),
            reason:
                '$autorId respondeu fora do banco de '
                '"${original['textoOriginal']}"',
          );
        }
      }
      expect(respostasDeBot, 10, reason: '5 bots × 2 frases');
    });
  });

  group('votação cinematográfica: apresentação pelo relógio, '
      'votação e revelação sem relógio', () {
    test('apresentação 3s/passo; votação espera os votos e a '
        'revelação completa espera todos confirmarem', () {
      final game = _officialGame(
        players: 4,
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 600,
          voteSeconds: 30,
          resultsSeconds: 600,
        ),
      );
      _answerRest(game);
      expect(game.confrontoEtapa, ConfrontoEtapa.apresentacao);
      expect(game.confrontoPasso, 0);

      // Passo 0 (frase) dura 3s; antes disso, nada muda.
      expect(game.tick(_t0.add(const Duration(milliseconds: 2900))), isFalse);
      expect(game.confrontoPasso, 0);
      game.tick(_t0.add(const Duration(seconds: 3)));
      expect(game.confrontoPasso, 1, reason: 'primeira resposta em cena');
      game.tick(_t0.add(const Duration(seconds: 6)));
      expect(game.confrontoPasso, 2, reason: 'segunda resposta em cena');
      game.tick(_t0.add(const Duration(seconds: 9)));
      expect(game.confrontoEtapa, ConfrontoEtapa.votacao);

      // Votação sem relógio: horas depois, continua aberta.
      final depois = _t0.add(const Duration(hours: 5));
      expect(game.tick(depois), isFalse);
      expect(game.confrontoEtapa, ConfrontoEtapa.votacao);
      expect(game.viewFor('p1', depois)['semRelogio'], isTrue);
      expect(game.viewFor('p1', depois)['tempoDaFase'], 0);

      // Elegíveis votam (ainda vale, sem prazo); o último fecha e
      // abre a revelação completa de uma vez.
      final tVoto = depois;
      for (final player in game.players) {
        final confronto =
            game.viewFor(player.id, tVoto)['confrontoAtual'] as Map;
        if (confronto['possoVotar'] != true) continue;
        final alvo =
            ((confronto['respostas'] as List).cast<Map>()).first['id']
                as String;
        expect(game.vote(player.id, alvo, tVoto), isNull);
      }
      expect(game.confrontoEtapa, ConfrontoEtapa.revelacao);
      expect(game.confrontoIndice, 1);
      final cena = game.viewFor('p1', tVoto)['confrontoAtual'] as Map;
      expect(cena['totalVotos'], 2);
      expect(
        (cena['votosRevelados'] as List),
        hasLength(2),
        reason: 'quem votou em quem, tudo de uma vez',
      );
      expect(cena['pontosRevelados'], isTrue);

      // Revelação sem relógio: tempo nenhum passa dela.
      final bemDepois = tVoto.add(const Duration(hours: 5));
      expect(game.tick(bemDepois), isFalse);
      expect(game.confrontoEtapa, ConfrontoEtapa.revelacao);
      expect(game.confrontoIndice, 1, reason: 'votos e pontos em cena');
      expect(game.viewFor('p1', bemDepois)['aguardandoConfirmacao'], isTrue);

      // Todos menos um confirmam: continua; o último destrava.
      _confirmarTodos(game, skip: {'p4'});
      expect(game.confrontoIndice, 1);
      expect(game.confirmAdvance('p4', bemDepois), isNull);
      expect(game.confrontoIndice, 2);
      expect(game.confrontoEtapa, ConfrontoEtapa.apresentacao);
      expect(game.confrontoPasso, 0);
    });

    test('com voteSeconds=0 só a apresentação é instantânea; '
        'votação, revelação e resultados esperam gente, não relógio', () {
      final game = _officialGame(
        players: 4,
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 600,
          voteSeconds: 0,
          resultsSeconds: 600,
        ),
      );
      _answerRest(game);
      expect(game.phase, FrasePhase.votacao);
      expect(game.confrontoEtapa, ConfrontoEtapa.apresentacao);
      game.tick(_t0);
      expect(
        game.confrontoEtapa,
        ConfrontoEtapa.votacao,
        reason: 'apresentação atravessada de uma vez no tick',
      );
      expect(game.confrontoIndice, 1);

      // Nem com o tempo zerado a votação fecha sozinha.
      final depois = _t0.add(const Duration(hours: 5));
      expect(game.tick(depois), isFalse);
      expect(game.phase, FrasePhase.votacao);
      expect(game.confrontoEtapa, ConfrontoEtapa.votacao);

      // Votando todos, a revelação abre completa — e também não
      // passa por tempo, só com todos confirmando.
      for (final player in game.players) {
        final confronto =
            game.viewFor(player.id, depois)['confrontoAtual'] as Map;
        if (confronto['possoVotar'] != true) continue;
        final alvo =
            ((confronto['respostas'] as List).cast<Map>()).first['id']
                as String;
        expect(game.vote(player.id, alvo, depois), isNull);
      }
      expect(game.confrontoEtapa, ConfrontoEtapa.revelacao);
      expect(game.tick(depois.add(const Duration(hours: 5))), isFalse);
      expect(game.confrontoIndice, 1);
      _confirmarTodos(game);
      expect(game.confrontoIndice, 2);
      expect(
        game.confrontoEtapa,
        ConfrontoEtapa.votacao,
        reason: 'apresentação do próximo também é instantânea',
      );

      // Resto da votação pelo fluxo normal até o placar; resultados
      // idem: sem relógio, só confirmação de todos leva ao pódio.
      _voteAll(game);
      expect(game.phase, FrasePhase.resultados);
      expect(_confrontos(game), hasLength(4));
      expect(game.tick(depois.add(const Duration(days: 1))), isFalse);
      expect(game.phase, FrasePhase.resultados);
      _confirmarTodos(game);
      expect(game.phase, FrasePhase.fim);
    });

    test('resultados expõem só o placar e só passam com todos '
        'confirmando, sem repetir a cena', () {
      final game = _officialGame(players: 4);
      _answerRest(game);
      _voteAll(game);
      final view = game.viewFor('p1', _t0);
      expect(view['fase'], 'resultados');
      expect(view['confrontoAtual'], isNull);
      expect(view['semRelogio'], isTrue);
      expect(view['aguardandoConfirmacao'], isTrue);
      expect((view['confirmacao'] as Map)['contexto'], 'resultados');
      final placar = (view['placar'] as List).cast<Map>();
      expect(placar, hasLength(4));
      final total = placar.fold<int>(0, (s, e) => s + (e['pontos'] as int));
      expect(total, greaterThan(0));
      expect(placar.every((e) => (e['pontosRodada'] as int) >= 0), isTrue);

      // Tempo nenhum sai do placar; todos menos um confirmando,
      // idem; o último leva ao pódio (rodada única).
      final depois = _t0.add(const Duration(hours: 5));
      expect(game.tick(depois), isFalse);
      expect(game.phase, FrasePhase.resultados);
      _confirmarTodos(game, skip: {'p2'});
      expect(game.phase, FrasePhase.resultados);
      expect(game.confirmAdvance('p2', depois), isNull);
      expect(game.phase, FrasePhase.fim);
    });
  });

  group('partida solo completa', () {
    test('relâmpago até o pódio, com pronta do humano e todas as etapas', () {
      final session = SoloSession(
        humanName: 'Cainã',
        humanAvatarId: 'raposa',
        humanCorId: 'amarelo',
        config: const SoloConfig(
          fraseConfig: FraseConfig(modo: 'relampago'),
          botCount: 5,
        ),
        random: Random(33),
      );
      var now = _t0;
      session.start(now);
      final fases = <String>{};
      final etapas = <String>{};
      var usouPronta = false;
      var guard = 0;
      while (!session.isFinished && guard++ < 5000) {
        final view = session.view(now);
        fases.add(view['fase'] as String);
        final confronto = view['confrontoAtual'] as Map?;
        if (confronto != null) etapas.add(confronto['etapa'] as String);
        switch (view['fase']) {
          case 'escrita':
            for (final desafio in (view['meusDesafios'] as List).cast<Map>()) {
              if (desafio['respondido'] == true) continue;
              if (!usouPronta && desafio['temRespostaPronta'] == true) {
                expect(
                  session.humanAction({
                    'kind': 'resposta_pronta',
                    'desafioId': desafio['id'],
                  }, now),
                  isNull,
                );
                usouPronta = true;
                continue;
              }
              final itens = desafio['itens'] as int? ?? 1;
              final texto = itens > 1
                  ? 'primeiro item\nsegundo item\nterceiro item'
                  : view['umaPalavra'] == true
                  ? 'bagunça'
                  : 'com a turma inteira rindo junto';
              expect(
                session.humanAction({
                  'kind': 'responder',
                  'desafioId': desafio['id'],
                  'texto': texto,
                }, now),
                isNull,
              );
            }
          case 'votacao':
            if (confronto != null &&
                confronto['possoVotar'] == true &&
                confronto['meuVoto'] == null) {
              final respostas = (confronto['respostas'] as List).cast<Map>();
              final alvo = respostas.firstWhere((r) => r['minha'] != true);
              expect(
                session.humanAction({
                  'kind': 'votar',
                  'answerId': alvo['id'],
                }, now),
                isNull,
              );
            }
        }
        // Revelação/resultados só passam com todos confirmando
        // (bots no ritmo deles; o humano, aqui).
        if (view['aguardandoConfirmacao'] == true &&
            view['euConfirmei'] != true) {
          expect(session.humanAction({'kind': 'confirmar'}, now), isNull);
        }
        now = now.add(const Duration(seconds: 1));
        session.step(now);
      }
      expect(session.isFinished, isTrue, reason: 'solo até o fim');
      expect(usouPronta, isTrue);
      expect(fases, containsAll(['escrita', 'votacao', 'resultados']));
      expect(
        etapas,
        containsAll(['apresentacao', 'votacao', 'revelacao']),
        reason: 'a cena cinematográfica passou por todas as etapas',
      );
      final view = session.view(now);
      expect(view['fase'], 'fim');
      expect(view['vencedores'], isNotEmpty);
      expect((view['placar'] as List), hasLength(6));
      expect(session.seenPromptTexts, hasLength(18));
    });
  });
  // -----------------------------------------------------------------
  // Telas (visão falsa no contrato novo)
  // -----------------------------------------------------------------

  group('tela da partida sem apresentador', () {
    testWidgets('uma explicação por rodada, só no toque, e nenhuma '
        'nas outras fases', (tester) async {
      final actions = <Map<String, Object?>>[];
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      Future<void> pumpView(Map<String, Object?> view) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CompleteFraseView(
                key: const ValueKey('partida'),
                view: view,
                isHost: false,
                onAction: actions.add,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
      }

      // Rodada 1: explicação única (quadro, regra e pontos), sem
      // apresentador/balão e sem sair sozinha com o tempo.
      await pumpView(_fakeView(fase: 'escrita', rodada: 1));
      expect(find.text('Entendi, vamos lá'), findsOneWidget);
      expect(find.text('Continuar'), findsNothing);
      expect(find.textContaining('Turi'), findsNothing);
      expect(find.textContaining('100 pontos por voto'), findsOneWidget);
      expect(find.textContaining('bônus de 50'), findsOneWidget);
      await tester.pump(const Duration(seconds: 15));
      expect(
        find.text('Entendi, vamos lá'),
        findsOneWidget,
        reason: 'a explicação não pode sair sozinha',
      );
      await tester.tap(find.text('Entendi, vamos lá'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Entendi, vamos lá'), findsNothing);
      expect(find.textContaining('FRASE 1 DE 2'), findsOneWidget);
      expect(find.textContaining('Turi'), findsNothing);

      // Mesma rodada redesenhando (relógio): explicação não volta.
      await pumpView(_fakeView(fase: 'escrita', rodada: 1));
      expect(find.text('Entendi, vamos lá'), findsNothing);

      // Votação e resultados da mesma rodada: nenhum overlay.
      await pumpView(_fakeView(fase: 'votacao', rodada: 1));
      expect(find.text('Entendi, vamos lá'), findsNothing);
      expect(find.text('Continuar'), findsNothing);
      expect(find.textContaining('Turi'), findsNothing);
      await pumpView(_fakeView(fase: 'resultados', rodada: 1));
      expect(find.text('Entendi, vamos lá'), findsNothing);
      expect(find.text('PLACAR DA RODADA 1'), findsOneWidget);

      // Rodada 2: a explicação dela, uma vez só.
      await pumpView(_fakeView(fase: 'escrita', rodada: 2));
      expect(find.text('Entendi, vamos lá'), findsOneWidget);
      await tester.pump(const Duration(seconds: 15));
      expect(find.text('Entendi, vamos lá'), findsOneWidget);
      await tester.tap(find.text('Entendi, vamos lá'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Entendi, vamos lá'), findsNothing);

      // O relógio foi pausado uma vez por explicação e retomado no
      // toque, nas duas rodadas.
      final kinds = [for (final a in actions) a['kind']];
      expect(kinds.where((k) => k == 'cena_aberta'), hasLength(2));
      expect(kinds.where((k) => k == 'cena_fechada'), hasLength(2));
    });

    testWidgets('trocar entre as duas frases antes de enviar; '
        'enviada, trava sem editar', (tester) async {
      final actions = <Map<String, Object?>>[];
      await _pumpFakeGame(tester, _fakeView(fase: 'escrita'), actions);
      await tester.tap(find.text('Entendi, vamos lá'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.textContaining('FRASE 1 DE 2'), findsOneWidget);
      expect(find.text('Frase 1 · pendente'), findsOneWidget);
      expect(find.text('Frase 2 · pendente'), findsOneWidget);

      // Botão de troca leva para a outra frase...
      await _tapVisible(tester, find.text('Ir para a outra frase').last);
      expect(find.textContaining('FRASE 2 DE 2'), findsOneWidget);
      // ...e o indicador traz de volta, sem perder nada.
      await _tapVisible(tester, find.text('Frase 1 · pendente'));
      expect(find.textContaining('FRASE 1 DE 2'), findsOneWidget);

      await tester.ensureVisible(find.byType(TextField).first);
      await tester.enterText(find.byType(TextField).first, 'resposta um');
      await tester.pump(const Duration(milliseconds: 300));
      await _tapVisible(tester, find.text('Enviar resposta').last);
      await tester.pump(const Duration(milliseconds: 800));

      // Enviou a 1: cai na 2, indicador marca a 1 como respondida.
      expect(find.textContaining('FRASE 2 DE 2'), findsOneWidget);
      expect(find.text('Frase 1 · respondida'), findsOneWidget);

      // Voltando à frase 1: só leitura travada, sem campo para
      // editar — enviou, travou.
      await _tapVisible(tester, find.text('Frase 1 · respondida'));
      expect(find.textContaining('FRASE 1 DE 2'), findsOneWidget);
      expect(find.text('ENVIADA · TRAVADA'), findsOneWidget);
      expect(find.text('resposta um'), findsOneWidget);
      expect(
        find.text('Enviou, travou: esta resposta não dá mais para editar.'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Enviar resposta'), findsNothing);
      expect(find.textContaining('Editar'), findsNothing);

      // A outra frase segue livre até enviar.
      await _tapVisible(tester, find.text('Ir para a outra frase').last);
      expect(find.textContaining('FRASE 2 DE 2'), findsOneWidget);
      await tester.ensureVisible(find.byType(TextField).first);
      await tester.enterText(find.byType(TextField).first, 'resposta dois');
      await tester.pump(const Duration(milliseconds: 300));
      await _tapVisible(tester, find.text('Enviar resposta').last);
      await tester.pump(const Duration(milliseconds: 800));

      // Enviadas as duas, a escrita encerra sozinha na espera, com
      // as duas travadas e nenhuma edição oferecida.
      expect(find.text('Tudo respondido!'), findsOneWidget);
      expect(find.text('ENVIADA · TRAVADA'), findsNWidgets(2));
      expect(find.textContaining('Editar frase'), findsNothing);
      expect(find.byType(TextField), findsNothing);

      final respostas = actions.where((a) => a['kind'] == 'responder').toList();
      expect(respostas, hasLength(2));
      expect(respostas[0]['desafioId'], 'd1');
      expect(respostas[0]['texto'], 'resposta um');
      expect(respostas[1]['desafioId'], 'd2');
      expect(respostas[1]['texto'], 'resposta dois');
    });

    testWidgets('botão de resposta pronta avisa que vale metade e '
        'dispara a ação da frase', (tester) async {
      final actions = <Map<String, Object?>>[];
      await _pumpFakeGame(tester, _fakeView(fase: 'escrita'), actions);
      await tester.tap(find.text('Entendi, vamos lá'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Travou? Resposta pronta'), findsOneWidget);
      expect(
        find.textContaining('escrita para esta frase e vale metade'),
        findsOneWidget,
      );
      await _tapVisible(tester, find.text('Travou? Resposta pronta'));
      await tester.pump(const Duration(milliseconds: 800));

      final prontas = actions
          .where((a) => a['kind'] == 'resposta_pronta')
          .toList();
      expect(prontas, hasLength(1));
      expect(prontas.single['desafioId'], 'd1');
      // Caiu na frase 2; a 1 ficou marcada como respondida.
      expect(find.textContaining('FRASE 2 DE 2'), findsOneWidget);
      expect(find.text('Frase 1 · respondida'), findsOneWidget);

      // Voltando à frase 1: pronta enviada e travada, sem trocar
      // por outra nem escrever por cima.
      await _tapVisible(tester, find.text('Frase 1 · respondida'));
      expect(find.textContaining('FRASE 1 DE 2'), findsOneWidget);
      expect(find.text('ENVIADA · TRAVADA'), findsOneWidget);
      expect(find.text('resposta pronta de d1'), findsOneWidget);
      expect(
        find.text('Enviou, travou: esta resposta não dá mais para editar.'),
        findsOneWidget,
      );
      expect(find.text('Trocar por outra resposta pronta'), findsNothing);
      expect(find.text('Travou? Resposta pronta'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(
        actions.where((a) => a['kind'] == 'resposta_pronta'),
        hasLength(1),
        reason: 'nenhuma segunda pronta foi pedida',
      );
    });

    testWidgets('cena da votação na tela: apresentação passo a passo, '
        'votação, revelação e pontos', (tester) async {
      final actions = <Map<String, Object?>>[];
      tester.view.physicalSize = const Size(560, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      Map<String, Object?> cena({
        required String etapa,
        int passo = 0,
        bool pontosRevelados = false,
        List<Map<String, Object?>> votosRevelados = const [],
        int votosAna = 0,
        int votosBeto = 0,
      }) => _fakeView(
        fase: 'votacao',
        rodada: 2,
        confronto: {
          'indice': 1,
          'total': 6,
          'frase': 'O pior presente de aniversário é…',
          'categoria': 'Cotidiano',
          'formato': 'completa',
          'itens': 1,
          'etapa': etapa,
          'passo': passo,
          'pontosRevelados': pontosRevelados,
          'votosRevelados': votosRevelados,
          'totalVotos': 2,
          'possoVotar': etapa == 'votacao',
          'souAutor': false,
          'meuVoto': null,
          'respostas': [
            {
              'id': 'r1',
              'texto': 'um par de meias furadas',
              'minha': false,
              'autor': 'Ana',
              'autorId': 'ana',
              'robo': false,
              'pronta': false,
              'votosRevelados': votosAna,
              'pontos': pontosRevelados ? 250 : 0,
              'vencedora': pontosRevelados,
            },
            {
              'id': 'r2',
              'texto': 'um abraço vencido',
              'minha': false,
              'autor': 'Beto',
              'autorId': 'beto',
              'robo': false,
              'pronta': false,
              'votosRevelados': votosBeto,
              'pontos': 0,
              'vencedora': false,
            },
          ],
        },
      );

      Future<void> pumpCena(Map<String, Object?> view) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CompleteFraseView(
                key: const ValueKey('cena'),
                view: view,
                isHost: false,
                onAction: actions.add,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
      }

      // Transição de tela inteira antes do confronto; depois do
      // toque, passo 0: só a frase, nenhuma resposta ainda, sem
      // selo de etapa — só o numerinho discreto.
      await pumpCena(cena(etapa: 'apresentacao', passo: 0));
      expect(find.text('Confronto 1'), findsOneWidget);
      await tester.tap(find.text('Confronto 1'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('APRESENTAÇÃO'), findsNothing);
      expect(find.textContaining('CONFRONTO'), findsNothing);
      expect(find.text('1/6'), findsOneWidget);
      expect(
        find.text('Dois jogadores responderam a esta frase…'),
        findsOneWidget,
      );
      expect(find.text('um par de meias furadas'), findsNothing);
      expect(find.text('um abraço vencido'), findsNothing);

      // Passo 1: primeira resposta, anônima (autoria só na revelação).
      await pumpCena(cena(etapa: 'apresentacao', passo: 1));
      expect(find.text('RESPOSTA A'), findsOneWidget);
      expect(find.textContaining('Ana'), findsNothing);
      expect(find.text('um par de meias furadas'), findsOneWidget);
      expect(find.text('um abraço vencido'), findsNothing);

      // Passo 2: a segunda também.
      await pumpCena(cena(etapa: 'apresentacao', passo: 2));
      expect(find.text('RESPOSTA B'), findsOneWidget);
      expect(find.textContaining('Beto'), findsNothing);
      expect(find.text('um abraço vencido'), findsOneWidget);

      // Votação: cards anônimos, sem selo de etapa nem autores.
      await pumpCena(cena(etapa: 'votacao'));
      expect(find.text('VOTAÇÃO'), findsNothing);
      expect(find.text('RESPOSTA A'), findsOneWidget);
      expect(find.text('RESPOSTA B'), findsOneWidget);
      expect(find.textContaining('Ana'), findsNothing);
      expect(find.textContaining('Beto'), findsNothing);

      // Revelação sem nenhum voto: recado claro e barra de
      // confirmação (sem relógio, ninguém é atropelado).
      await pumpCena(cena(etapa: 'revelacao', pontosRevelados: true));
      expect(find.text('REVELAÇÃO DOS VOTOS'), findsNothing);
      expect(find.text('Ninguém votou neste confronto.'), findsOneWidget);
      expect(find.text('Confirmar e passar'), findsOneWidget);

      // Revelação completa de uma vez: avatar de cada votante junto
      // da resposta escolhida, pontos e vencedor na mesma cena, sem
      // selo de etapa nem lista "votou em" embaixo.
      await pumpCena(
        cena(
          etapa: 'revelacao',
          passo: 2,
          pontosRevelados: true,
          votosAna: 2,
          votosRevelados: [
            {
              'votanteId': 'cida',
              'votante': 'Cida',
              'respostaId': 'r1',
              'autor': 'Ana',
            },
            {
              'votanteId': 'davi',
              'votante': 'Davi',
              'respostaId': 'r1',
              'autor': 'Ana',
            },
          ],
        ),
      );
      expect(find.text('Cida'), findsOneWidget);
      expect(find.text('Davi'), findsOneWidget);
      expect(find.textContaining('votou em'), findsNothing);
      expect(find.text('2 votos'), findsOneWidget);
      expect(find.text('PONTOS'), findsNothing);
      expect(find.text('+250 pts'), findsOneWidget);
      expect(find.text('venceu o confronto'), findsOneWidget);
      expect(
        find.text(
          '0 de 6 confirmaram · avança quando todos '
          'confirmarem, sem pressa',
        ),
        findsOneWidget,
      );

      // O tempo não tira a revelação da tela; confirmar manda a
      // ação e o botão vira aguardando a turma.
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('+250 pts'), findsOneWidget);
      expect(actions.where((a) => a['kind'] == 'confirmar'), isEmpty);
      await _tapVisible(tester, find.text('Confirmar e passar'));
      expect(actions.where((a) => a['kind'] == 'confirmar'), hasLength(1));
      expect(find.text('Confirmado · aguardando'), findsOneWidget);
      expect(find.textContaining('Turi'), findsNothing);
    });
  });

  group('home catálogo da Turmora', () {
    testWidgets('home tem noite em destaque e card abre capa do jogo', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(480, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: TurmoraHomeScreen()));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));

      // Casca 4.8.0: página de jogos, perfil flutuante e card.
      expect(find.text('Jogos da turma'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Seu personagem')), findsWidgets);
      expect(find.text('REMATE'), findsOneWidget);
      // Noite é página da casca (ícone na barra inferior); solo +
      // QR ficam na página de jogos.
      expect(find.byIcon(Icons.groups_rounded), findsWidgets);
      expect(find.text('Jogar sozinho'), findsOneWidget);
      expect(find.text('Entrar com QR'), findsOneWidget);
      expect(find.text('Criar sala e mostrar QR codes'), findsNothing);
      expect(find.byTooltip('Como jogar'), findsNWidgets(8)); // um por jogo

      // Tocar no card abre a capa; toque entra (guia 1ª vez por cima).
      await tester.tap(find.text('REMATE'));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('Entrar'), findsOneWidget);
      await tester.tap(find.text('Entrar'));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));
      if (find.text('Pular').evaluate().isNotEmpty) {
        await tester.tap(find.text('Pular'));
        await tester.pump(const Duration(milliseconds: 800));
      }
      expect(find.byType(CompleteFraseSetupScreen), findsOneWidget);
      expect(find.byTooltip('Como jogar'), findsOneWidget);
      // Fluxo invertido: primeiro decide como jogar.
      expect(find.text('Como você quer jogar?'), findsOneWidget);
      expect(find.text('Jogar sozinho (simulado)'), findsOneWidget);
      expect(find.text('Entrar numa sala'), findsOneWidget);
      await tester.ensureVisible(find.text('Criar sala'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Criar sala'));
      await tester.pump(const Duration(milliseconds: 800));

      // Criar sala fica no resumo da montagem da partida.
      for (final etapa in ['Ritmo', 'Regras', 'Resumo']) {
        await tester.ensureVisible(find.text('Continuar: $etapa'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('Continuar: $etapa'));
        await tester.pump(const Duration(milliseconds: 700));
      }
      await tester.ensureVisible(find.text('Criar sala e mostrar QR codes'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Criar sala e mostrar QR codes'), findsOneWidget);
    });
  });
}

// ---------------------------------------------------------------------
// Visão falsa e anfitrião de mentira para os testes de tela
// ---------------------------------------------------------------------

Map<String, Object?> _jogadorFake(
  String id,
  String nome, {
  bool souEu = false,
}) => {
  'id': id,
  'nome': nome,
  'pontos': 0,
  'pontosRodada': 0,
  'vitorias': 0,
  'pontosSerie': 0,
  'souEu': souEu,
  'anfitriao': souEu,
  'conectado': true,
  'jaRespondeu': false,
  'jaVotou': false,
};

List<Map<String, Object?>> get _jogadoresFake => [
  _jogadorFake('eu', 'Cainã', souEu: true),
  _jogadorFake('ana', 'Ana'),
  _jogadorFake('beto', 'Beto'),
  _jogadorFake('cida', 'Cida'),
  _jogadorFake('davi', 'Davi'),
  _jogadorFake('elisa', 'Elisa'),
];

Map<String, Object?> _desafioFake(String id, String frase) => {
  'id': id,
  'frase': frase,
  'categoria': 'Cotidiano',
  'formato': 'completa',
  'itens': 1,
  'limiteCaracteres': 90,
  'minhaResposta': null,
  'respondido': false,
  'travado': false,
  'editavel': true,
  'textoOriginal': frase,
  'minhaPronta': false,
  'temRespostaPronta': true,
};

Map<String, Object?> _fakeView({
  required String fase,
  int rodada = 1,
  Map<String, Object?>? confronto,
}) => {
  'gameId': 'complete-a-frase',
  'fase': fase,
  'partida': 1,
  'rodada': rodada,
  'totalRodadas': 5,
  'ultimaRodada': false,
  'rodadaFinal': false,
  'rodadaFinalDobro': true,
  'multiplicadorPontos': 1,
  'modo': 'classico',
  'modoNome': 'Clássico',
  'modoDescricao': 'O programa completo.',
  'roboAtivo': true,
  'pontosPorVoto': 100,
  'bonusMaisVotada': 50,
  'categoriasAtivas': ['Cotidiano'],
  'clima': 'misto',
  'formato': 'completa',
  'nomeDesafio': 'Complete a frase',
  'regraDesafio': 'Complete cada frase com o final mais engraçado.',
  'limiteCaracteres': 90,
  'umaPalavra': false,
  'itens': 1,
  'segundosRestantes': 60,
  'relogioPausado': false,
  'lendoCena': 0,
  'tempoDaFase': 60,
  'souAnfitriao': false,
  'jogadores': _jogadoresFake,
  'placar': _jogadoresFake,
  'serie': const [],
  'regras': const {},
  'vencedores': const [],
  'vencedoresIds': const [],
  'meusDesafios': [
    _desafioFake('d1', 'Quando a Ana chega na festa, ela sempre…'),
    _desafioFake('d2', 'Meu cachorro aprendeu a…'),
  ],
  'respostasEnviadas': 0,
  'totalRespostas': 12,
  'quantosResponderam': 0,
  'faltamResponder': 6,
  'confrontoAtual': confronto,
  'confrontoIndice': confronto?['indice'] ?? 0,
  'confrontosTotal': confronto?['total'] ?? 0,
  'quantosVotaram': 0,
  'faltamVotar': 4,
  'semRelogio': fase != 'escrita',
  'aguardandoConfirmacao':
      fase == 'resultados' || confronto?['etapa'] == 'revelacao',
  'euConfirmei': false,
  'confirmados': const <String>[],
  'faltamConfirmar': const ['eu', 'ana', 'beto', 'cida', 'davi', 'elisa'],
};

Object? _deepCopy(Object? value) {
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), _deepCopy(v)));
  }
  if (value is List) return [for (final item in value) _deepCopy(item)];
  return value;
}

class _FakeGame extends StatefulWidget {
  const _FakeGame({required this.initialView, required this.actions});

  final Map<String, Object?> initialView;
  final List<Map<String, Object?>> actions;

  @override
  State<_FakeGame> createState() => _FakeGameState();
}

class _FakeGameState extends State<_FakeGame> {
  late final Map<String, Object?> _view =
      _deepCopy(widget.initialView) as Map<String, Object?>;

  void _onAction(Map<String, Object?> action) {
    widget.actions.add(action);
    setState(() {
      final desafios = (_view['meusDesafios'] as List)
          .cast<Map<String, Object?>>();
      switch (action['kind']) {
        case 'responder':
        case 'resposta_pronta':
          for (final desafio in desafios) {
            if (desafio['id'] == action['desafioId']) {
              desafio['respondido'] = true;
              desafio['travado'] = true;
              desafio['editavel'] = false;
              desafio['minhaPronta'] = action['kind'] == 'resposta_pronta';
              desafio['minhaResposta'] = action['kind'] == 'resposta_pronta'
                  ? 'resposta pronta de ${action['desafioId']}'
                  : action['texto'];
            }
          }
          if (desafios.every((d) => d['respondido'] == true)) {
            _view['faltamResponder'] = 5;
          }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: CompleteFraseView(
          view: _view,
          isHost: false,
          onAction: _onAction,
        ),
      ),
    );
  }
}

Future<void> _pumpFakeGame(
  WidgetTester tester,
  Map<String, Object?> view,
  List<Map<String, Object?>> actions,
) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_FakeGame(initialView: view, actions: actions));
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 800));
  await tester.tap(finder);
  // Em passos: a troca animada mantém o editor que sai por alguns
  // frames; um pump só não atravessa a transição inteira.
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}
