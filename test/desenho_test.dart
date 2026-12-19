/// Testes do **Desenho** (telefone desenhado): partida completa no
/// motor, segredo do tema, enviar trava, confirmação de todos com
/// desconectado sem travar, solo com bots até o fim, adaptador da
/// sala e smoke das telas deitadas sem overflow.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/data/desenho_content.dart';
import 'package:mansao_dos_segredos/game/desenho_engine.dart';
import 'package:mansao_dos_segredos/game/desenho_solo.dart';
import 'package:mansao_dos_segredos/game/party_common.dart';
import 'package:mansao_dos_segredos/multiplayer/desenho_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/ui/brand.dart';
import 'package:mansao_dos_segredos/ui/desenho_screen.dart';

List<PartyJogador> _jogadores(int n) => [
  for (var i = 0; i < n; i++)
    PartyJogador(
      id: 'p${i + 1}',
      nome: 'Jogador ${i + 1}',
      personagem: i,
      cor: i,
    ),
];

Map<String, Object?> _desenhoSimples() => {
  'tracos': [
    {
      'cor': 0xFF21183E,
      'espessura': 12.0,
      'pontos': [
        [200, 200],
        [800, 200],
        [800, 800],
        [200, 800],
        [200, 200],
      ],
    },
  ],
};

void main() {
  group('conteúdo e configuração', () {
    test('banco tem pelo menos 240 temas únicos com categoria', () {
      expect(desenhoTemas.length, greaterThanOrEqualTo(240));
      final textos = desenhoTemas.map((t) => t.texto).toSet();
      expect(textos.length, desenhoTemas.length);
      for (final tema in desenhoTemas) {
        expect(desenhoCategoriasIds, contains(tema.categoria));
      }
      for (final categoria in desenhoCategoriasIds) {
        expect(
          desenhoTemas.where((t) => t.categoria == categoria).length,
          greaterThanOrEqualTo(30),
          reason: 'categoria $categoria magra demais',
        );
      }
    });

    test('config sanitiza, serializa e calcula passos ímpares', () {
      const config = DesenhoConfig(
        comprimento: 'completa',
        tempoDesenho: 999,
        categorias: ['animais', 'inexistente'],
        temasTurma: ['  tema da turma  ', 'x', 'tema da turma'],
      );
      final limpa = config.sanitized();
      expect(limpa.tempoDesenho, 180);
      expect(limpa.categorias, ['animais']);
      expect(limpa.temasTurma, ['tema da turma']);
      final volta = DesenhoConfig.fromJson(limpa.toJson());
      expect(volta.comprimento, 'completa');
      expect(volta.categorias, ['animais']);
      expect(volta.temasTurma, ['tema da turma']);
      // Passos sempre ímpares, sem repetir autor na corrente.
      expect(const DesenhoConfig(comprimento: 'curta').passosPara(12), 5);
      expect(const DesenhoConfig(comprimento: 'media').passosPara(12), 7);
      expect(const DesenhoConfig(comprimento: 'completa').passosPara(12), 11);
      expect(const DesenhoConfig(comprimento: 'completa').passosPara(5), 5);
      expect(const DesenhoConfig(comprimento: 'curta').passosPara(4), 3);
      expect(const DesenhoConfig(comprimento: 'media').passosPara(3), 3);
    });

    test('desenhoSanitizar limita traços, pontos e coordenadas', () {
      final bruto = {
        'tracos': [
          for (var i = 0; i < 200; i++)
            {
              'cor': 0xFF000000,
              'espessura': 999,
              'pontos': [
                for (var j = 0; j < 500; j++) [-50, 5000],
              ],
            },
          {'cor': 'errado', 'pontos': 'nada'},
          'lixo',
        ],
      };
      final limpo = desenhoSanitizar(bruto);
      final tracos = limpo['tracos'] as List;
      expect(tracos.length, lessThanOrEqualTo(desenhoMaxTracos));
      var total = 0;
      for (final traco in tracos) {
        final pontos = (traco as Map)['pontos'] as List;
        expect(pontos.length, lessThanOrEqualTo(desenhoMaxPontosPorTraco));
        total += pontos.length;
        expect(traco['espessura'], 60.0);
        for (final ponto in pontos) {
          expect((ponto as List)[0], inInclusiveRange(0, 1000));
          expect(ponto[1], inInclusiveRange(0, 1000));
        }
      }
      expect(total, lessThanOrEqualTo(desenhoMaxPontosTotal));
      expect(desenhoSanitizar(null)['tracos'], isEmpty);
      expect(desenhoSanitizar('oi')['tracos'], isEmpty);
    });
  });

  group('motor', () {
    test('partida completa com 4 jogadores até o fim', () {
      final agora = DateTime(2026, 12, 17, 20);
      final jogo = DesenhoGame(
        config: const DesenhoConfig(comprimento: 'curta'),
        jogadores: _jogadores(4),
        hostId: 'p1',
        seed: 42,
      );
      jogo.start(agora);
      expect(jogo.fase, 'tema');
      expect(jogo.totalPassos, 3); // 4 jogadores: ímpar sem repetir

      // Tema: cada um escolhe a primeira opção.
      for (final jogador in jogo.jogadores) {
        final visao = jogo.viewFor(jogador.id);
        expect(visao['gameId'], 'desenho');
        expect((visao['opcoesTema'] as List).length, 3);
        final erro = jogo.handleAction(jogador.id, {
          'kind': 'escolher_tema',
          'indice': 0,
        }, agora);
        expect(erro, isNull);
      }
      expect(jogo.fase, 'desenho');

      // Desenho: todo mundo desenha o tema que recebeu.
      for (final jogador in jogo.jogadores) {
        final visao = jogo.viewFor(jogador.id);
        expect(visao['temaParaDesenhar'], isA<String>());
        expect((visao['temaParaDesenhar'] as String).isNotEmpty, isTrue);
        final erro = jogo.handleAction(jogador.id, {
          'kind': 'enviar_desenho',
          'desenho': _desenhoSimples(),
        }, agora);
        expect(erro, isNull);
      }
      expect(jogo.fase, 'palpite');

      // Palpite: todo mundo palpita.
      for (final jogador in jogo.jogadores) {
        final visao = jogo.viewFor(jogador.id);
        expect(visao['desenhoParaPalpitar'], isA<Map>());
        final erro = jogo.handleAction(jogador.id, {
          'kind': 'enviar_palpite',
          'texto': 'um quadrado com autoestima',
        }, agora);
        expect(erro, isNull);
      }
      expect(jogo.fase, 'revelacao');

      // Revelação: 4 correntes × 3 passos, todos confirmam cada um.
      var guarda = 0;
      while (jogo.fase == 'revelacao' && guarda++ < 50) {
        final visao = jogo.viewFor('p1');
        final corrente = visao['corrente'] as Map;
        expect(
          (corrente['passos'] as List).length,
          (visao['passoRevelado'] as int) + 1,
        );
        for (final jogador in jogo.jogadores) {
          expect(
            jogo.handleAction(jogador.id, {'kind': 'confirmar'}, agora),
            isNull,
          );
        }
      }
      expect(jogo.fase, 'votacao');

      // Votação: um finalista por corrente, ninguém vota no seu.
      final visaoVoto = jogo.viewFor('p1');
      final candidatos = visaoVoto['candidatos'] as List;
      expect(candidatos.length, 4);
      for (final jogador in jogo.jogadores) {
        final visao = jogo.viewFor(jogador.id);
        final alvo = (visao['candidatos'] as List).firstWhere(
          (c) => (c as Map)['meu'] != true,
        ) as Map;
        expect(
          jogo.handleAction(jogador.id, {
            'kind': 'votar',
            'passoId': alvo['passoId'],
          }, agora),
          isNull,
        );
        expect(
          jogo.handleAction(jogador.id, {'kind': 'confirmar'}, agora),
          isNull,
        );
      }
      expect(jogo.fase, 'placar');

      final placar = jogo.viewFor('p1')['placar'] as List;
      expect(placar.length, 4);
      final totalPontos = placar.fold<int>(
        0,
        (soma, entrada) => soma + ((entrada as Map)['pontos'] as int),
      );
      expect(totalPontos, 400); // 4 votos × 100, sem acertos

      for (final jogador in jogo.jogadores) {
        expect(
          jogo.handleAction(jogador.id, {'kind': 'confirmar'}, agora),
          isNull,
        );
      }
      expect(jogo.fase, 'fim');
      expect(jogo.isFinished, isTrue);

      // Revanche só do anfitrião, e reinicia zerado.
      expect(jogo.handleAction('p2', {'kind': 'revanche'}, agora), isNotNull);
      expect(jogo.handleAction('p1', {'kind': 'revanche'}, agora), isNull);
      expect(jogo.fase, 'tema');
      expect(jogo.jogadores.every((j) => j.pontos == 0), isTrue);
    });

    test('quem palpita não vê o tema (segredo)', () {
      final agora = DateTime(2026, 12, 17, 20);
      final jogo = DesenhoGame(
        config: const DesenhoConfig(comprimento: 'curta'),
        jogadores: _jogadores(4),
        hostId: 'p1',
        seed: 7,
      );
      jogo.start(agora);
      // p1 escreve um tema secreto; os outros escolhem opção.
      expect(
        jogo.handleAction('p1', {
          'kind': 'escolher_tema',
          'texto': 'segredo absoluto xyz',
        }, agora),
        isNull,
      );
      for (final id in ['p2', 'p3', 'p4']) {
        jogo.handleAction(id, {'kind': 'escolher_tema', 'indice': 0}, agora);
      }
      // p2 desenha a corrente do p1 e vê o tema (é a vez dele).
      expect(jogo.viewFor('p2')['temaParaDesenhar'], 'segredo absoluto xyz');
      for (final jogador in jogo.jogadores) {
        jogo.handleAction(jogador.id, {
          'kind': 'enviar_desenho',
          'desenho': _desenhoSimples(),
        }, agora);
      }
      expect(jogo.fase, 'palpite');
      // p3 palpita a corrente do p1: a visão dele não contém o tema.
      final visaoPalpite = jogo.viewFor('p3');
      expect(jsonEncode(visaoPalpite).contains('segredo absoluto'), isFalse);
      expect(visaoPalpite.containsKey('temaParaDesenhar'), isFalse);
      expect(visaoPalpite.containsKey('opcoesTema'), isFalse);
    });

    test('enviar trava: sem edição depois de mandar', () {
      final agora = DateTime(2026, 12, 17, 20);
      final jogo = DesenhoGame(jogadores: _jogadores(4), hostId: 'p1', seed: 3);
      jogo.start(agora);
      expect(
        jogo.handleAction('p1', {'kind': 'escolher_tema', 'indice': 0}, agora),
        isNull,
      );
      expect(
        jogo.handleAction('p1', {'kind': 'escolher_tema', 'indice': 1}, agora),
        isNotNull,
      );
      for (final id in ['p2', 'p3', 'p4']) {
        jogo.handleAction(id, {'kind': 'escolher_tema', 'indice': 0}, agora);
      }
      expect(
        jogo.handleAction('p1', {
          'kind': 'enviar_desenho',
          'desenho': _desenhoSimples(),
        }, agora),
        isNull,
      );
      expect(
        jogo.handleAction('p1', {
          'kind': 'enviar_desenho',
          'desenho': _desenhoSimples(),
        }, agora),
        isNotNull,
      );
      // Voto também trava e não vale votar no próprio passo.
      for (final id in ['p2', 'p3', 'p4']) {
        jogo.handleAction(id, {
          'kind': 'enviar_desenho',
          'desenho': _desenhoSimples(),
        }, agora);
      }
      for (final jogador in jogo.jogadores) {
        jogo.handleAction(jogador.id, {
          'kind': 'enviar_palpite',
          'texto': 'um rabisco',
        }, agora);
      }
      var guarda = 0;
      while (jogo.fase == 'revelacao' && guarda++ < 50) {
        for (final jogador in jogo.jogadores) {
          jogo.handleAction(jogador.id, {'kind': 'confirmar'}, agora);
        }
      }
      final visao = jogo.viewFor('p1');
      final meus = (visao['candidatos'] as List)
          .where((c) => (c as Map)['meu'] == true)
          .toList();
      if (meus.isNotEmpty) {
        final meu = meus.first as Map;
        expect(
          jogo.handleAction('p1', {
            'kind': 'votar',
            'passoId': meu['passoId'],
          }, agora),
          isNotNull,
        );
      }
      final alvo = (visao['candidatos'] as List).firstWhere(
        (c) => (c as Map)['meu'] != true,
      ) as Map;
      expect(
        jogo.handleAction('p1', {
          'kind': 'votar',
          'passoId': alvo['passoId'],
        }, agora),
        isNull,
      );
      expect(
        jogo.handleAction('p1', {
          'kind': 'votar',
          'passoId': alvo['passoId'],
        }, agora),
        isNotNull,
      );
    });

    test('confirmação de todos avança e desconectado não trava', () {
      final agora = DateTime(2026, 12, 17, 20);
      final jogo = DesenhoGame(
        config: const DesenhoConfig(comprimento: 'curta', votacao: false),
        jogadores: _jogadores(4),
        hostId: 'p1',
        seed: 11,
      );
      jogo.start(agora);
      // p4 cai antes de escolher tema: os outros mandam e anda.
      jogo.setConnected('p4', false, agora);
      for (final id in ['p1', 'p2', 'p3']) {
        jogo.handleAction(id, {'kind': 'escolher_tema', 'indice': 0}, agora);
      }
      expect(jogo.fase, 'desenho');
      for (final id in ['p1', 'p2', 'p3']) {
        jogo.handleAction(id, {
          'kind': 'enviar_desenho',
          'desenho': _desenhoSimples(),
        }, agora);
      }
      expect(jogo.fase, 'palpite');
      for (final id in ['p1', 'p2', 'p3']) {
        jogo.handleAction(id, {
          'kind': 'enviar_palpite',
          'texto': 'um desenho misterioso',
        }, agora);
      }
      expect(jogo.fase, 'revelacao');
      // Revelação sem relógio: tick longe não avança sozinho.
      jogo.tick(agora.add(const Duration(hours: 2)));
      expect(jogo.fase, 'revelacao');
      expect(jogo.viewFor('p1')['passoRevelado'], 0);
      // Confirmar 2 de 3 conectados não avança; o terceiro avança.
      jogo.handleAction('p1', {'kind': 'confirmar'}, agora);
      jogo.handleAction('p2', {'kind': 'confirmar'}, agora);
      expect(jogo.viewFor('p1')['passoRevelado'], 0);
      jogo.handleAction('p3', {'kind': 'confirmar'}, agora);
      expect(jogo.viewFor('p1')['passoRevelado'], 1);
      // Sem votação: revelação vai direto ao placar.
      var guarda = 0;
      while (jogo.fase == 'revelacao' && guarda++ < 50) {
        for (final id in ['p1', 'p2', 'p3']) {
          jogo.handleAction(id, {'kind': 'confirmar'}, agora);
        }
      }
      expect(jogo.fase, 'placar');
    });

    test('tempo só na resposta: prazo preenche e vira o passo', () {
      final agora = DateTime(2026, 12, 17, 20);
      final jogo = DesenhoGame(
        config: const DesenhoConfig(tempoTema: 30, tempoDesenho: 60),
        jogadores: _jogadores(5),
        hostId: 'p1',
        seed: 5,
      );
      jogo.start(agora);
      expect(jogo.secondsLeft(agora), 30);
      // Explicação aberta pausa o relógio.
      jogo.handleAction('p1', {'kind': 'cena_aberta'}, agora);
      jogo.tick(agora.add(const Duration(minutes: 5)));
      expect(jogo.fase, 'tema');
      expect(jogo.secondsLeft(agora.add(const Duration(minutes: 5))), 30);
      jogo.handleAction('p1', {
        'kind': 'cena_fechada',
      }, agora.add(const Duration(minutes: 5)));
      // Prazo estourado: temas padrão e vira para desenho.
      final depois = agora.add(const Duration(minutes: 6));
      expect(jogo.tick(depois), isTrue);
      expect(jogo.fase, 'desenho');
      expect(jogo.secondsLeft(depois), 60);
    });

    test('palpite que acerta o tema pontua palpiteiro e desenhista', () {
      final agora = DateTime(2026, 12, 17, 20);
      final jogo = DesenhoGame(
        config: const DesenhoConfig(comprimento: 'curta', votacao: false),
        jogadores: _jogadores(4),
        hostId: 'p1',
        seed: 9,
      );
      jogo.start(agora);
      jogo.handleAction('p1', {
        'kind': 'escolher_tema',
        'texto': 'um gato de óculos de sol',
      }, agora);
      for (final id in ['p2', 'p3', 'p4']) {
        jogo.handleAction(id, {'kind': 'escolher_tema', 'indice': 0}, agora);
      }
      for (final jogador in jogo.jogadores) {
        jogo.handleAction(jogador.id, {
          'kind': 'enviar_desenho',
          'desenho': _desenhoSimples(),
        }, agora);
      }
      // p3 palpita a corrente do p1 (desenhada pelo p2) e acerta.
      jogo.handleAction('p3', {
        'kind': 'enviar_palpite',
        'texto': 'gato de óculos de sol',
      }, agora);
      for (final id in ['p1', 'p2', 'p4']) {
        jogo.handleAction(id, {
          'kind': 'enviar_palpite',
          'texto': 'uma coisa qualquer',
        }, agora);
      }
      var guarda = 0;
      while (jogo.fase == 'revelacao' && guarda++ < 50) {
        for (final jogador in jogo.jogadores) {
          jogo.handleAction(jogador.id, {'kind': 'confirmar'}, agora);
        }
      }
      expect(jogo.fase, 'placar');
      final pontos = {for (final j in jogo.jogadores) j.id: j.pontos};
      expect(pontos['p3'], 50);
      expect(pontos['p2'], 50);
      final acertos = jogo.viewFor('p1')['acertos'] as List;
      expect(acertos.length, 1);
    });
  });

  group('solo com bots', () {
    test('bots desenham modelos reconhecíveis e rabisco criativo', () {
      for (final texto in [
        'um gato de óculos de sol',
        'uma casa na árvore',
        'um peixe de bicicleta',
        'um robô apaixonado',
        'um bolo de aniversário',
      ]) {
        expect(desenhoModeloConhecido(texto), isTrue, reason: texto);
        final desenho = desenhoProcedural(texto, habilidade: 0.8);
        final tracos = desenho['tracos'] as List;
        expect(tracos.length, greaterThanOrEqualTo(4), reason: texto);
        for (final traco in tracos) {
          expect((traco as Map)['pontos'], isNotEmpty);
        }
      }
      final rabisco = desenhoProcedural('algo totalmente inventado zzz');
      expect((rabisco['tracos'] as List).length, greaterThanOrEqualTo(3));
    });

    test('partida solo completa via avancarTempo', () {
      final sessao = DesenhoSoloSession(
        config: const DesenhoConfig(comprimento: 'curta'),
        nomeHumano: 'Cainã',
        quantidadeBots: 4,
        seed: 123,
      );
      var guarda = 0;
      while (!sessao.isFinished && guarda++ < 3000) {
        final visao = sessao.view;
        switch (visao['fase']) {
          case 'tema':
            if (visao['jaEnviei'] != true) {
              expect(sessao.action('escolher_tema', {'indice': 0}), isTrue);
            }
          case 'desenho':
            if (visao['jaEnviei'] != true) {
              expect(
                sessao.action('enviar_desenho', {'desenho': _desenhoSimples()}),
                isTrue,
              );
            }
          case 'palpite':
            if (visao['jaEnviei'] != true) {
              expect(
                sessao.action('enviar_palpite', {
                  'texto': 'um rabisco caprichado',
                }),
                isTrue,
              );
            }
          case 'votacao':
            if (visao['meuVoto'] == null) {
              final alvo = (visao['candidatos'] as List).firstWhere(
                (c) => (c as Map)['meu'] != true,
              ) as Map;
              expect(
                sessao.action('votar', {'passoId': alvo['passoId']}),
                isTrue,
              );
            }
            if (visao['euConfirmei'] != true) {
              sessao.action('confirmar');
            }
          case 'revelacao':
          case 'placar':
            if (visao['euConfirmei'] != true) {
              sessao.action('confirmar');
            }
        }
        sessao.avancarTempo(const Duration(seconds: 2));
      }
      expect(
        sessao.isFinished,
        isTrue,
        reason: 'solo travou em ${sessao.view['fase']}',
      );
      final placar = sessao.view['placar'] as List;
      expect(placar.length, 5);
    });
  });

  group('adaptador da sala', () {
    test('inicia, aceita ação e expõe a visão', () {
      var agora = DateTime(2026, 12, 17, 20);
      final adaptador = DesenhoAdapter(seed: 21, clock: () => agora);
      expect(adaptador.gameId, 'desenho');
      expect(adaptador.title, 'RABISCO');
      expect(adaptador.minPlayers, 3);
      expect(adaptador.maxPlayers, 12);
      expect(adaptador.viewFor('p1')['fase'], 'aguardando');
      adaptador.start([
        RoomPlayer(id: 'p1', name: 'Anfitrião', token: 'a', isHost: true),
        RoomPlayer(id: 'p2', name: 'Bia', token: 'b'),
        RoomPlayer(id: 'p3', name: 'Rafa', token: 'c'),
        RoomPlayer(id: 'p4', name: 'Lulu', token: 'd'),
      ]);
      final visao = adaptador.viewFor('p1');
      expect(visao['fase'], 'tema');
      expect(visao['isHost'], isTrue);
      expect(
        adaptador.handleAction('p1', {'kind': 'escolher_tema', 'indice': 1}),
        isNull,
      );
      expect(
        adaptador.handleAction('p1', {'kind': 'escolher_tema', 'indice': 2}),
        isNotNull,
      );
      // Presença: desconectar não quebra nem trava.
      adaptador.setConnected('p4', false);
      agora = agora.add(const Duration(seconds: 5));
      expect(adaptador.viewFor('p2')['fase'], 'tema');
      adaptador.dispose();
    });
  });

  group('telas deitadas sem overflow (844x390)', () {
    Map<String, Object?> visaoBase(String fase) => {
      'gameId': 'desenho',
      'fase': fase,
      'partida': 1,
      'rodada': 1,
      'totalRodadas': 6,
      'passoAtual': 4,
      'totalPassos': 5,
      'correnteAtual': 0,
      'totalCorrentes': 6,
      'passoRevelado': 4,
      'meuId': 'p1',
      'isHost': true,
      'jogadores': [
        for (var i = 1; i <= 6; i++)
          {
            'id': 'p$i',
            'nome': 'Jogador $i',
            'personagem': i,
            'cor': i,
            'pontos': 0,
            'conectado': true,
            'enviou': true,
            'confirmou': i <= 2,
          },
      ],
      'placar': const [],
      'confirmados': const ['p1', 'p2'],
      'euConfirmei': false,
      'segundosRestantes': 0,
      'tempoDaFase': 0,
      'jaEnviei': true,
      'enviados': const ['p1', 'p2', 'p3', 'p4', 'p5', 'p6'],
      'aguardando': const <String>[],
    };

    Map<String, Object?> passo(String tipo, int autor, {bool novo = false}) => {
      'tipo': tipo,
      'autorId': 'p$autor',
      'autorNome': 'Jogador $autor',
      'texto': tipo == 'desenho' ? null : 'um gato de óculos de sol',
      'desenho': tipo == 'desenho' ? _desenhoSimples() : null,
      'votos': 0,
      'votantes': const <String>[],
      'passo': autor,
      'novo': novo,
    };

    Future<void> montar(WidgetTester tester, Map<String, Object?> visao) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: turmoraTheme(),
          home: Scaffold(
            body: DesenhoView(view: visao, isHost: true, onAction: (_) {}),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }

    testWidgets('revelação deitada cabe inteira', (tester) async {
      final visao = visaoBase('revelacao')
        ..['corrente'] = {
          'donoId': 'p1',
          'donoNome': 'Jogador 1',
          'passos': [
            passo('tema', 1),
            passo('desenho', 2),
            passo('palpite', 3),
            passo('desenho', 4),
            passo('palpite', 5, novo: true),
          ],
        };
      await montar(tester, visao);
      expect(find.text('CORRENTE 1 DE 6'), findsOneWidget);
      expect(find.text('Próximo passo'), findsOneWidget);
    });

    Future<void> montarEmPe(
      WidgetTester tester,
      Map<String, Object?> visao,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: turmoraTheme(),
          home: Scaffold(
            body: DesenhoView(view: visao, isHost: true, onAction: (_) {}),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }

    testWidgets('tema, desenho e palpite em pé sem overflow', (tester) async {
      // Tema: explicação primeiro (só avança no toque), depois opções.
      final visaoTema = visaoBase('tema')
        ..['jaEnviei'] = false
        ..['opcoesTema'] = const [
          'um gato de óculos de sol',
          'um robô dançando forró',
          'uma pizza com cobertura de sorvete',
        ]
        ..['temaProprioPermitido'] = true
        ..['segundosRestantes'] = 40
        ..['tempoDaFase'] = 45;
      await montarEmPe(tester, visaoTema);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Continuar'));
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.tap(find.text('Entendi, vamos jogar!'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('um gato de óculos de sol'), findsOneWidget);

      final visaoDesenho = visaoBase('desenho')
        ..['jaEnviei'] = false
        ..['temaParaDesenhar'] = 'um gato de óculos de sol'
        ..['segundosRestantes'] = 80
        ..['tempoDaFase'] = 90;
      await montarEmPe(tester, visaoDesenho);
      expect(find.text('Desenhe: um gato de óculos de sol'), findsOneWidget);
      expect(find.text('Desenhe alguma coisa'), findsOneWidget);

      final visaoPalpite = visaoBase('palpite')
        ..['jaEnviei'] = false
        ..['desenhoParaPalpitar'] = _desenhoSimples()
        ..['segundosRestantes'] = 30
        ..['tempoDaFase'] = 45;
      await montarEmPe(tester, visaoPalpite);
      expect(find.text('O que é isso?'), findsOneWidget);
    });

    testWidgets('votação deitada cabe inteira', (tester) async {
      final visao = visaoBase('votacao')
        ..['candidatos'] = [
          for (var i = 1; i <= 6; i++)
            {
              ...passo(i.isOdd ? 'desenho' : 'palpite', i),
              'passoId': 'c${i - 1}p1',
              'corrente': i - 1,
              'meu': i == 1,
            },
        ]
        ..['meuVoto'] = null;
      await montar(tester, visao);
      expect(find.text('VOTE NO PASSO MAIS ENGRAÇADO'), findsOneWidget);
      expect(find.text('Votar nesse'), findsOneWidget);
    });
  });
}
