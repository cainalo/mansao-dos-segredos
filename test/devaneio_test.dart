/// DEVANEIO (4.6.0): motor, pontuação clássica adaptada, segredo
/// da visão, solo com bots, sala, noite e telas sem rolagem.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/devaneio_content.dart';
import 'package:mansao_dos_segredos/game/ambiente_noite.dart';
import 'package:mansao_dos_segredos/game/devaneio_engine.dart';
import 'package:mansao_dos_segredos/game/devaneio_solo.dart';
import 'package:mansao_dos_segredos/game/party_common.dart';
import 'package:mansao_dos_segredos/multiplayer/ambiente_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/devaneio_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/services/sound_service.dart';
import 'package:mansao_dos_segredos/ui/capa_jogo.dart';
import 'package:mansao_dos_segredos/ui/devaneio_screen.dart';
import 'package:mansao_dos_segredos/ui/game_guide.dart';
import 'package:mansao_dos_segredos/ui/party_common.dart' show ModoDeJogo;
import 'package:material_ui/material_ui.dart';

List<PartyJogador> _jogadores(int n) => [
  for (var i = 0; i < n; i++)
    PartyJogador(id: 'p$i', nome: 'Jogador $i', personagem: i, cor: i),
];

DevaneioGame _jogo({int jogadores = 5, DevaneioConfig? config, int seed = 7}) {
  final game = DevaneioGame(
    config: config ?? const DevaneioConfig(),
    jogadores: _jogadores(jogadores),
    hostId: 'p0',
    seed: seed,
  );
  game.start(DateTime(2026, 12, 22, 3));
  return game;
}

final _agora = DateTime(2026, 12, 22, 3);

/// Leva o jogo até a votação com escolhas determinísticas.
DevaneioGame _ateVotacao({int jogadores = 5, int seed = 7}) {
  final game = _jogo(jogadores: jogadores, seed: seed);
  for (final j in game.jogadores) {
    expect(game.handleAction(j.id, {'kind': 'confirmar'}, _agora), isNull);
  }
  expect(game.fase, 'dica');
  final narrador = game.narradorId!;
  final cartaNarrador = game.maoDe(narrador).first.id;
  expect(
    game.handleAction(narrador, {
      'kind': 'dar_dica',
      'cartaId': cartaNarrador,
      'dica': 'Onde o vento mora',
    }, _agora),
    isNull,
  );
  expect(game.fase, 'escolha');
  for (final j in game.jogadores) {
    if (j.id == narrador) continue;
    expect(
      game.handleAction(j.id, {
        'kind': 'escolher_carta',
        'cartaId': game.maoDe(j.id).first.id,
      }, _agora),
      isNull,
    );
  }
  expect(game.fase, 'votacao');
  return game;
}

void main() {
  group('baralho ilustrado', () {
    test('192 cartas originais, 32 por mundo, sem combinação repetida', () {
      expect(devaneioBaralho.length, 192);
      for (final mundo in devaneioMundos) {
        expect(
          devaneioBaralho.where((c) => c.mundo == mundo.id).length,
          32,
          reason: mundo.id,
        );
      }
      expect(
        devaneioBaralho.map((c) => c.imagem).toSet().length,
        192,
        reason: 'uma imagem gerada para cada carta',
      );
      final combinacoes = {
        for (final c in devaneioBaralho)
          '${c.mundo}|${c.astro}|${c.paisagem}|${c.estrutura}|${c.criatura}|${c.objeto}',
      };
      expect(combinacoes.length, 192);
      // Toda etiqueta tem dica pronta para o narrador robô.
      for (final carta in devaneioBaralho) {
        for (final etiqueta in carta.etiquetas) {
          expect(devaneioDicasEtiqueta[etiqueta], isNotEmpty, reason: etiqueta);
        }
      }
    });

    test('bots leem dica escrita por palavras-chave', () {
      final etiquetas = devaneioEtiquetasDaDica(
        partyNormalizar('A baleia canta na noite de saudade'),
      );
      expect(etiquetas, containsAll(['baleia', 'lua', 'saudade']));
    });
  });

  group('motor', () {
    test('explicação espera todo mundo confirmar, sem relógio', () {
      final game = _jogo();
      expect(game.fase, 'explicacao');
      expect(game.secondsLeft(_agora), 0);
      // Tempo passando não avança a explicação.
      expect(game.tick(_agora.add(const Duration(hours: 1))), isFalse);
      for (final j in game.jogadores.take(4)) {
        game.handleAction(j.id, {'kind': 'confirmar'}, _agora);
      }
      expect(game.fase, 'explicacao');
      game.handleAction(game.jogadores.last.id, {'kind': 'confirmar'}, _agora);
      expect(game.fase, 'dica');
      expect(game.secondsLeft(_agora), game.config.segundosResposta);
    });

    test('só o narrador dá dica, com carta da própria mão', () {
      final game = _jogo();
      for (final j in game.jogadores) {
        game.handleAction(j.id, {'kind': 'confirmar'}, _agora);
      }
      final narrador = game.narradorId!;
      final outro = game.jogadores.firstWhere((j) => j.id != narrador);
      expect(
        game.handleAction(outro.id, {
          'kind': 'dar_dica',
          'cartaId': game.maoDe(outro.id).first.id,
          'dica': 'sonho',
        }, _agora),
        isNotNull,
      );
      expect(
        game.handleAction(narrador, {
          'kind': 'dar_dica',
          'cartaId': game.maoDe(outro.id).first.id,
          'dica': 'sonho',
        }, _agora),
        isNotNull,
      );
      expect(
        game.handleAction(narrador, {
          'kind': 'dar_dica',
          'cartaId': game.maoDe(narrador).first.id,
          'dica': '   ',
        }, _agora),
        isNotNull,
      );
    });

    test('modo uma palavra e frase validam a dica', () {
      for (final (modo, dicaRuim, dicaBoa) in [
        ('uma_palavra', 'duas palavras', 'Saudade'),
        ('frase', 'só duas', 'a saudade aperta forte'),
      ]) {
        final game = _jogo(config: DevaneioConfig(modoDica: modo));
        for (final j in game.jogadores) {
          game.handleAction(j.id, {'kind': 'confirmar'}, _agora);
        }
        final narrador = game.narradorId!;
        final carta = game.maoDe(narrador).first.id;
        expect(
          game.handleAction(narrador, {
            'kind': 'dar_dica',
            'cartaId': carta,
            'dica': dicaRuim,
          }, _agora),
          isNotNull,
          reason: modo,
        );
        expect(
          game.handleAction(narrador, {
            'kind': 'dar_dica',
            'cartaId': carta,
            'dica': dicaBoa,
          }, _agora),
          isNull,
          reason: modo,
        );
      }
    });

    test('enviar trava: escolha e voto não editam; sem voto na própria', () {
      final game = _ateVotacao();
      final narrador = game.narradorId!;
      final votante = game.jogadores.firstWhere((j) => j.id != narrador);
      // Votar na própria carta é recusado.
      expect(
        game.handleAction(votante.id, {
          'kind': 'votar',
          'cartaId': game.escolhaDe(votante.id),
        }, _agora),
        isNotNull,
      );
      // Narrador não vota.
      expect(
        game.handleAction(narrador, {
          'kind': 'votar',
          'cartaId': game.mesaCartas.first.id,
        }, _agora),
        isNotNull,
      );
      final alvo = game.mesaCartas
          .firstWhere((c) => c.id != game.escolhaDe(votante.id))
          .id;
      expect(
        game.handleAction(votante.id, {
          'kind': 'votar',
          'cartaId': alvo,
        }, _agora),
        isNull,
      );
      expect(
        game.handleAction(votante.id, {
          'kind': 'votar',
          'cartaId': alvo,
        }, _agora),
        isNotNull,
      );
    });

    test('pontuação: alguns acham — narrador e acertadores +3, isca +1', () {
      final game = _ateVotacao();
      final narrador = game.narradorId!;
      final outros = [
        for (final j in game.jogadores)
          if (j.id != narrador) j.id,
      ];
      // Dois acertam a carta do narrador; dois votam na isca do
      // primeiro outro (que também acerta).
      game.handleAction(outros[0], {
        'kind': 'votar',
        'cartaId': game.cartaNarradorId,
      }, _agora);
      game.handleAction(outros[1], {
        'kind': 'votar',
        'cartaId': game.cartaNarradorId,
      }, _agora);
      game.handleAction(outros[2], {
        'kind': 'votar',
        'cartaId': game.escolhaDe(outros[0]),
      }, _agora);
      game.handleAction(outros[3], {
        'kind': 'votar',
        'cartaId': game.escolhaDe(outros[0]),
      }, _agora);
      expect(game.fase, 'revelacao');
      expect(game.resultadoTipo, 'alguns');
      expect(game.pontosRodada[narrador], 3);
      expect(game.pontosRodada[outros[0]], 3 + 2); // acerto + 2 votos na isca
      expect(game.pontosRodada[outros[1]], 3);
      expect(game.pontosRodada[outros[2]], 0);
      expect(game.pontosRodada[outros[3]], 0);
    });

    test('pontuação: todo mundo acha — narrador 0, outros +2', () {
      final game = _ateVotacao();
      final narrador = game.narradorId!;
      for (final j in game.jogadores) {
        if (j.id == narrador) continue;
        game.handleAction(j.id, {
          'kind': 'votar',
          'cartaId': game.cartaNarradorId,
        }, _agora);
      }
      expect(game.resultadoTipo, 'todos');
      expect(game.pontosRodada[narrador], 0);
      for (final j in game.jogadores) {
        if (j.id != narrador) expect(game.pontosRodada[j.id], 2);
      }
    });

    test('pontuação: ninguém acha — narrador 0, outros +2 e isca pontua', () {
      final game = _ateVotacao();
      final narrador = game.narradorId!;
      final outros = [
        for (final j in game.jogadores)
          if (j.id != narrador) j.id,
      ];
      // Todos votam na isca de outros[1] (menos ele, que vota na
      // de outros[0]).
      for (final id in outros) {
        game.handleAction(id, {
          'kind': 'votar',
          'cartaId': game.escolhaDe(id == outros[1] ? outros[0] : outros[1]),
        }, _agora);
      }
      expect(game.resultadoTipo, 'ninguem');
      expect(game.pontosRodada[narrador], 0);
      expect(game.pontosRodada[outros[1]], 2 + 3);
      expect(game.pontosRodada[outros[0]], 2 + 1);
    });

    test('visão protege segredo: mesa sem dono e mão só do dono', () {
      final game = _ateVotacao();
      final narrador = game.narradorId!;
      final outro = game.jogadores.firstWhere((j) => j.id != narrador);
      final view = game.viewFor(outro.id, _agora);
      final mesa = view['mesa'] as List;
      expect(mesa.length, game.jogadores.length);
      for (final entrada in mesa) {
        final mapa = entrada as Map;
        expect(mapa.containsKey('donoId'), isFalse);
        expect(mapa.containsKey('votos'), isFalse);
      }
      expect(view['cartaNarradorId'], isNull);
      final minhaMao = view['minhaMao'] as List;
      expect(minhaMao.length, game.config.tamanhoMao);
      expect(
        [for (final c in minhaMao) (c as Map)['id']],
        [for (final c in game.maoDe(outro.id)) c.id],
      );
    });

    test('tempo vencido resolve dica, escolha e votação sozinho', () {
      final game = _jogo(config: const DevaneioConfig(segundosResposta: 20));
      for (final j in game.jogadores) {
        game.handleAction(j.id, {'kind': 'confirmar'}, _agora);
      }
      var t = _agora.add(const Duration(seconds: 21));
      expect(game.tick(t), isTrue);
      expect(game.fase, 'escolha');
      expect(game.dicaAtual, isNotEmpty);
      t = t.add(const Duration(seconds: 21));
      expect(game.tick(t), isTrue);
      expect(game.fase, 'votacao');
      t = t.add(const Duration(seconds: 21));
      expect(game.tick(t), isTrue);
      expect(game.fase, 'revelacao');
    });

    test('mão repõe e narrador gira na próxima rodada', () {
      final game = _ateVotacao();
      final narradorAntes = game.narradorId;
      for (final j in game.jogadores) {
        if (j.id == narradorAntes) continue;
        game.handleAction(j.id, {
          'kind': 'votar',
          'cartaId': game.cartaNarradorId,
        }, _agora);
      }
      for (final j in game.jogadores) {
        game.handleAction(j.id, {'kind': 'confirmar'}, _agora);
      }
      expect(game.fase, 'explicacao');
      expect(game.rodada, 2);
      expect(game.narradorId, isNot(narradorAntes));
      for (final j in game.jogadores) {
        expect(game.maoDe(j.id).length, game.config.tamanhoMao);
      }
    });

    test('meta encerra a partida e revanche recomeça', () {
      final game = DevaneioGame(
        config: const DevaneioConfig(metaPontos: 20, rodadasMaximas: 4),
        jogadores: _jogadores(3),
        hostId: 'p0',
        seed: 3,
      );
      game.start(_agora);
      // Força pontos perto da meta e joga uma rodada completa.
      game.jogadores.first.pontos = 19;
      for (var rodada = 0; rodada < 4 && !game.isFinished; rodada++) {
        for (final j in game.jogadores) {
          game.handleAction(j.id, {'kind': 'confirmar'}, _agora);
        }
        if (game.fase == 'dica') {
          final narrador = game.narradorId!;
          game.handleAction(narrador, {
            'kind': 'dar_dica',
            'cartaId': game.maoDe(narrador).first.id,
            'dica': 'sonho',
          }, _agora);
          for (final j in game.jogadores) {
            if (j.id != narrador) {
              game.handleAction(j.id, {
                'kind': 'escolher_carta',
                'cartaId': game.maoDe(j.id).first.id,
              }, _agora);
            }
          }
          for (final j in game.jogadores) {
            if (j.id != narrador) {
              game.handleAction(j.id, {
                'kind': 'votar',
                'cartaId': game.cartaNarradorId,
              }, _agora);
            }
          }
        }
        for (final j in game.jogadores) {
          game.handleAction(j.id, {'kind': 'confirmar'}, _agora);
        }
      }
      expect(game.isFinished, isTrue);
      expect(game.handleAction('p0', {'kind': 'revanche'}, _agora), isNull);
      expect(game.fase, 'explicacao');
      expect(game.jogadores.every((j) => j.pontos == 0), isTrue);
    });

    test('configuração sanitiza e viaja em JSON', () {
      const config = DevaneioConfig(
        metaPontos: 99,
        mundos: ['mar', 'mar', 'inexistente'],
        modoDica: 'banana',
      );
      final limpa = config.sanitized();
      expect(limpa.metaPontos, 30);
      expect(limpa.mundos, ['mar']);
      expect(limpa.modoDica, 'livre');
      final volta = DevaneioConfig.fromJson(limpa.toJson());
      expect(volta.mundos, ['mar']);
      expect(volta.metaPontos, 30);
    });
  });

  group('solo com bots', () {
    test('partida inteira termina sem travar, bots jogam de verdade', () {
      final session = DevaneioSoloSession(
        config: const DevaneioConfig(metaPontos: 20, rodadasMaximas: 8),
        quantidadeBots: 5,
        seed: 11,
      );
      var guard = 0;
      while (!session.isFinished && guard++ < 400) {
        final view = session.view;
        switch (view['fase']) {
          case 'explicacao':
          case 'revelacao':
            session.action('confirmar');
          case 'dica':
            if (view['souNarrador'] == true) {
              final mao = view['minhaMao'] as List;
              session.action('dar_dica', {
                'cartaId': (mao.first as Map)['id'],
                'dica': 'Onde a saudade mora',
              });
            }
          case 'escolha':
            if (view['souNarrador'] != true && view['jaEscolhi'] != true) {
              final mao = view['minhaMao'] as List;
              session.action('escolher_carta', {
                'cartaId': (mao.first as Map)['id'],
              });
            }
          case 'votacao':
            if (view['souNarrador'] != true && view['meuVoto'] == null) {
              final mesa = view['mesa'] as List;
              final minha = view['minhaCartaId'];
              final alvo = mesa.firstWhere(
                (e) => ((e as Map)['carta'] as Map)['id'] != minha,
              );
              session.action('votar', {
                'cartaId': ((alvo as Map)['carta'] as Map)['id'],
              });
            }
        }
        session.avancarTempo(const Duration(seconds: 2));
      }
      expect(session.isFinished, isTrue, reason: 'guard=$guard');
      final placar = session.view['placar'] as List;
      expect(placar.length, 6);
      expect((placar.first as Map)['pontos'] as int, greaterThan(0));
    });
  });

  group('sala e noite', () {
    test('adaptador da sala joga uma rodada', () {
      final adapter = DevaneioAdapter(seed: 5);
      adapter.start([
        for (var i = 0; i < 4; i++)
          RoomPlayer(
            id: 'p$i',
            name: 'Jogador $i',
            token: 'token-$i',
            isHost: i == 0,
            connected: true,
          ),
      ]);
      expect(adapter.gameId, 'devaneio');
      expect(adapter.title, 'DEVANEIO');
      expect(adapter.minPlayers, 3);
      final view = adapter.viewFor('p0');
      expect(view['gameId'], 'devaneio');
      expect(view['fase'], 'explicacao');
      for (var i = 0; i < 4; i++) {
        expect(adapter.handleAction('p$i', {'kind': 'confirmar'}), isNull);
      }
      expect(adapter.viewFor('p0')['fase'], 'dica');
      adapter.dispose();
    });

    test('catálogo da noite, itens votáveis e configuração traduzida', () {
      final jogo = jogoCatalogoPorId('devaneio');
      expect(jogo, isNotNull);
      expect(jogo!.nome, 'DEVANEIO');
      expect(
        [for (final item in itensConfigPadrao('devaneio')) item.id],
        ['ceu', 'mar', 'floresta', 'deserto', 'cidade', 'gelo'],
      );
      expect(rotuloItensConfig('devaneio'), 'mundos');
      final config = configDevaneioNoite(
        const ConfiguracaoGeralAmbiente(
          rodadas: 12,
          tempoSegundos: 60,
          modo: 'classico',
        ),
        const ['mar', 'ceu'],
      );
      expect(config.mundos, ['mar', 'ceu']);
      expect(config.metaPontos, 30);
      final adapter = criarAdaptadorJogoNoite(
        'devaneio',
        const ConfiguracaoGeralAmbiente(),
        const ['mar'],
      );
      expect(adapter, isA<DevaneioAdapter>());
      adapter.dispose();
    });

    test('guia, capa e trilhas registrados', () {
      expect(devaneioGuide.title, 'DEVANEIO');
      expect(devaneioGuide.subtitle, 'dica, carta e sonho');
      expect(gameGuideBySlug('devaneio'), same(devaneioGuide));
      expect(JogoTurmora.devaneio.nome, 'DEVANEIO');
      expect(JogoTurmora.porSlug('devaneio'), JogoTurmora.devaneio);
      for (final momento in [
        MomentoSonoro.escrita,
        MomentoSonoro.votacao,
        MomentoSonoro.revelacao,
        MomentoSonoro.podio,
      ]) {
        expect(
          ServicoDeSom.arquivoTrilha('devaneio', momento),
          startsWith('audio/devaneio_'),
        );
      }
    });
  });

  group('telas sem rolagem', () {
    Future<void> pumpView(
      WidgetTester tester,
      Map<String, Object?> view,
      Size tamanho,
    ) async {
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: DevaneioView(view: view, isHost: true, onAction: (_) {}),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      // Sem rolagem vertical: o único Scrollable permitido é o
      // carrossel horizontal de cartas grandes (passando para o
      // lado, tela sempre em pé).
      for (final scrollable in tester.widgetList<Scrollable>(
        find.byType(Scrollable),
      )) {
        expect(scrollable.axisDirection, AxisDirection.right);
      }
      expect(
        tester.takeException(),
        isNull,
        reason: 'fase ${view['fase']} em $tamanho',
      );
    }

    testWidgets('tudo em pé: explicação, dica, escolha, votação e revelação', (tester) async {
      final session = DevaneioSoloSession(quantidadeBots: 5, seed: 4);
      // Explicação em pé (celular comum e baixo).
      await pumpView(tester, session.view, const Size(390, 844));
      await pumpView(tester, session.view, const Size(360, 640));
      // Avança até a dica/escolha conforme o papel do humano.
      session.action('confirmar');
      session.avancarTempo(const Duration(seconds: 8));
      await pumpView(tester, session.view, const Size(390, 844));
      // Força votação e revelação pelo motor, sempre em pé
      // (DEVANEIO só vertical, cartas grandes passando de lado).
      final game = _ateVotacao(jogadores: 12, seed: 9);
      final votante = game.jogadores.firstWhere((j) => j.id != game.narradorId);
      await pumpView(
        tester,
        game.viewFor(votante.id, _agora),
        const Size(390, 844),
      );
      await pumpView(
        tester,
        game.viewFor(votante.id, _agora),
        const Size(360, 640),
      );
      for (final j in game.jogadores) {
        if (j.id != game.narradorId) {
          game.handleAction(j.id, {
            'kind': 'votar',
            'cartaId': game.cartaNarradorId,
          }, _agora);
        }
      }
      expect(game.fase, 'revelacao');
      await pumpView(
        tester,
        game.viewFor(votante.id, _agora),
        const Size(390, 844),
      );
      await pumpView(
        tester,
        game.viewFor(votante.id, _agora),
        const Size(412, 915),
      );
    });

    testWidgets('configuração por etapas cabe em pé', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: DevaneioSetupScreen(modoInicial: ModoDeJogo.solo),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('DEVANEIO'), findsOneWidget);
      expect(find.text('Quantos pontos para vencer?'), findsOneWidget);
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text('Continuar'));
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull, reason: 'etapa $i');
      }
      expect(find.text('O sonho está montado'), findsOneWidget);
      expect(find.textContaining('Começar com'), findsOneWidget);
    });

    testWidgets('capa do DEVANEIO em pé e deitada', (tester) async {
      for (final tamanho in [const Size(390, 844), const Size(844, 390)]) {
        tester.view.physicalSize = tamanho;
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(
          MaterialApp(
            home: CapaJogoScreen(jogo: JogoTurmora.devaneio, onEntrar: () {}),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('DEVANEIO'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      addTearDown(tester.view.reset);
    });
  });
}
