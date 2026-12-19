import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:mansao_dos_segredos/data/mimica_content.dart';
import 'package:mansao_dos_segredos/game/mimica_engine.dart';
import 'package:mansao_dos_segredos/game/mimica_solo.dart';
import 'package:mansao_dos_segredos/game/party_common.dart';
import 'package:mansao_dos_segredos/multiplayer/mimica_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/ui/mimica_screen.dart';

List<PartyJogador> _jogadores() => [
  PartyJogador(id: 'a', nome: 'Ana'),
  PartyJogador(id: 'b', nome: 'Beto'),
  PartyJogador(id: 'c', nome: 'Cris'),
  PartyJogador(id: 'd', nome: 'Duda'),
];

MimicaGame _jogo({MimicaConfig config = const MimicaConfig(voltas: 1)}) {
  final game = MimicaGame(
    config: config,
    jogadores: _jogadores(),
    hostId: 'a',
    seed: 42,
  );
  game.start(DateTime(2026, 12, 17, 20));
  return game;
}

String _outro(MimicaGame game) =>
    game.jogadores.firstWhere((j) => j.id != game.atorId).id;

void main() {
  group('conteúdo', () {
    test('pelo menos 300 palavras atuáveis com pistas', () {
      expect(mimicaPalavras.length, greaterThanOrEqualTo(300));
      for (final categoria in mimicaCategorias) {
        expect(
          mimicaPalavrasDaCategoria(categoria.id).length,
          greaterThanOrEqualTo(30),
          reason: categoria.id,
        );
      }
      for (final palavra in mimicaPalavras) {
        expect(palavra.pistas.length, inInclusiveRange(2, 3));
        expect(palavra.dificuldade, inInclusiveRange(1, 3));
        expect(mimicaCategoriaValida(palavra.categoria), isTrue);
      }
    });
  });

  group('motor', () {
    test('vez completa: preparo, atuação, acerto, revelação, próximo', () {
      final game = _jogo();
      final t0 = DateTime(2026, 12, 17, 20);
      expect(game.fase, 'preparo');
      final ator = game.atorId!;
      // Quem não atua não começa a vez.
      expect(
        game.handleAction(_outro(game), {'kind': 'comecar'}, t0),
        isNotNull,
      );
      expect(game.handleAction(ator, {'kind': 'comecar'}, t0), isNull);
      expect(game.fase, 'atuando');
      expect(game.secondsLeft(t0), game.config.segundosPorVez);

      final palavra = game.palavraAtual!.palavra;
      final palpiteiro = _outro(game);
      // Palpite errado entra no feed e a vez continua.
      expect(
        game.handleAction(palpiteiro, {
          'kind': 'palpite',
          'texto': 'qualquer coisa',
        }, t0.add(const Duration(seconds: 5))),
        isNull,
      );
      expect(game.fase, 'atuando');
      expect(game.palpites, hasLength(1));
      // Acerto encerra na hora.
      expect(
        game.handleAction(palpiteiro, {
          'kind': 'palpite',
          'texto': palavra.toLowerCase(),
        }, t0.add(const Duration(seconds: 10))),
        isNull,
      );
      expect(game.fase, 'revelacao');
      final view = game.viewFor(palpiteiro, t0);
      expect(view['palavra'], palavra);
      expect(view['acertadorId'], palpiteiro);
      expect(view['tempoAcerto'], 10);

      // Revelação só passa com todo mundo confirmando.
      for (final jogador in game.jogadores) {
        game.handleAction(jogador.id, {
          'kind': 'confirmar',
        }, t0.add(const Duration(seconds: 12)));
      }
      expect(game.fase, 'preparo');
      expect(game.atorId, isNot(ator));
    });

    test('segredo: visão de quem não atua nunca contém a palavra', () {
      final game = _jogo();
      final t0 = DateTime(2026, 12, 17, 20);
      final palavra = game.palavraAtual!.palavra;
      for (final fase in ['preparo', 'atuando']) {
        if (fase == 'atuando') {
          game.handleAction(game.atorId!, {'kind': 'comecar'}, t0);
        }
        for (final jogador in game.jogadores) {
          if (jogador.id == game.atorId) continue;
          final view = game.viewFor(
            jogador.id,
            t0.add(const Duration(seconds: 80)),
          );
          expect(view['palavra'], isNull);
          expect(
            jsonEncode(view).toLowerCase().contains(palavra.toLowerCase()),
            isFalse,
            reason: 'palavra vazou na fase $fase para ${jogador.id}',
          );
        }
      }
      // O ator vê a palavra.
      expect(game.viewFor(game.atorId!, t0)['palavra'], palavra);
    });

    test('passar troca a palavra e respeita o limite', () {
      final game = _jogo(
        config: const MimicaConfig(voltas: 1, passesPorVez: 2),
      );
      final t0 = DateTime(2026, 12, 17, 20);
      game.handleAction(game.atorId!, {'kind': 'comecar'}, t0);
      final primeira = game.palavraAtual!.palavra;
      expect(game.handleAction(game.atorId!, {'kind': 'passar'}, t0), isNull);
      expect(game.palavraAtual!.palavra, isNot(primeira));
      expect(game.passesRestantes, 1);
      expect(game.handleAction(game.atorId!, {'kind': 'passar'}, t0), isNull);
      expect(game.passesRestantes, 0);
      expect(
        game.handleAction(game.atorId!, {'kind': 'passar'}, t0),
        isNotNull,
      );
    });

    test('tempo esgota e revela sem pontos', () {
      final game = _jogo(
        config: const MimicaConfig(voltas: 1, segundosPorVez: 60),
      );
      final t0 = DateTime(2026, 12, 17, 20);
      game.handleAction(game.atorId!, {'kind': 'comecar'}, t0);
      expect(game.tick(t0.add(const Duration(seconds: 59))), isFalse);
      expect(game.tick(t0.add(const Duration(seconds: 60))), isTrue);
      expect(game.fase, 'revelacao');
      expect(game.motivoFimVez, 'tempo');
      expect(game.jogadores.every((j) => j.pontos == 0), isTrue);
    });

    test('pontos: acerto com bônus de velocidade e ator pontua', () {
      final game = _jogo(
        config: const MimicaConfig(voltas: 2, segundosPorVez: 60),
      );
      final t0 = DateTime(2026, 12, 17, 20);
      final ator = game.atorId!;
      game.handleAction(ator, {'kind': 'comecar'}, t0);
      final palpiteiro = _outro(game);
      // Acerta com 30s restantes: 100 + 25 de bônus; ator +80.
      game.handleAction(palpiteiro, {
        'kind': 'palpite',
        'texto': game.palavraAtual!.palavra,
      }, t0.add(const Duration(seconds: 30)));
      final pontos = {for (final j in game.jogadores) j.id: j.pontos};
      expect(pontos[palpiteiro], 125);
      expect(pontos[ator], 80);
    });

    test('ator que cai pula a vez sem travar', () {
      final game = _jogo();
      final t0 = DateTime(2026, 12, 17, 20);
      final ator = game.atorId!;
      game.setConnected(ator, false, t0);
      expect(game.fase, 'preparo');
      expect(game.atorId, isNot(ator));
      // Atuando e caindo: revela.
      game.handleAction(game.atorId!, {'kind': 'comecar'}, t0);
      game.setConnected(game.atorId!, false, t0);
      expect(game.fase, 'revelacao');
      expect(game.motivoFimVez, 'ator_caiu');
    });

    test('configuração sanitiza e vai e volta no JSON', () {
      const config = MimicaConfig(
        voltas: 9,
        segundosPorVez: 45,
        categorias: ['animais', 'inexistente'],
        dificuldade: 'maluca',
        passesPorVez: 7,
        palavrasTurma: [
          MimicaPalavraTurma(
            palavra: '  dançar no chuveiro ',
            categoria: 'acoes',
          ),
          MimicaPalavraTurma(palavra: 'dançar no chuveiro', categoria: 'acoes'),
        ],
      );
      final limpa = MimicaConfig.fromJson(config.toJson());
      expect(limpa.voltas, 3);
      expect(limpa.segundosPorVez, 90);
      expect(limpa.categorias, ['animais']);
      expect(limpa.dificuldade, 'misto');
      expect(limpa.passesPorVez, 3);
      expect(limpa.palavrasTurma, hasLength(1));
    });
  });

  group('solo', () {
    test('partida completa com bots, sem travar', () {
      final session = MimicaSoloSession(
        config: const MimicaConfig(voltas: 1, segundosPorVez: 60),
        nomeHumano: 'Cainã',
        quantidadeBots: 3,
        seed: 7,
      );
      var humanoAcertou = false;
      var botsPalpitaramNaVezDoHumano = false;
      var guard = 0;
      while (!session.isFinished && guard++ < 400) {
        final view = session.view;
        switch (view['fase']) {
          case 'preparo':
            if (view['souAtor'] == true) {
              expect(session.action('comecar'), isTrue);
            } else {
              session.avancarTempo(const Duration(seconds: 6));
            }
          case 'atuando':
            if (view['souAtor'] == true) {
              // Humano atuando: bots palpitam no feed.
              session.avancarTempo(const Duration(seconds: 20));
              final palpites = session.view['palpites'] as List;
              if (palpites.isNotEmpty) botsPalpitaramNaVezDoHumano = true;
              session.avancarTempo(const Duration(seconds: 45));
            } else {
              // Bot atuando: pistas visuais aparecem e o humano
              // acerta o palpite (lendo a palavra do motor, como
              // quem entendeu a mímica).
              session.avancarTempo(const Duration(seconds: 8));
              final pistas = session.view['pistasVisuais'] as List;
              expect(pistas, isNotEmpty);
              if (!humanoAcertou && session.game.fase == 'atuando') {
                final palavra = session.game.palavraAtual!.palavra;
                expect(session.action('palpite', {'texto': palavra}), isTrue);
                humanoAcertou = true;
              } else {
                session.avancarTempo(const Duration(seconds: 60));
              }
            }
          case 'revelacao':
            session.avancarTempo(const Duration(seconds: 8));
            if (session.game.fase == 'revelacao') {
              session.action('confirmar');
            }
          default:
            session.avancarTempo(const Duration(seconds: 5));
        }
      }
      expect(session.isFinished, isTrue);
      expect(humanoAcertou, isTrue);
      expect(botsPalpitaramNaVezDoHumano, isTrue);
      // Revanche do anfitrião (humano) reinicia.
      expect(session.action('revanche'), isTrue);
      expect(session.game.fase, 'preparo');
    });
  });

  group('adaptador', () {
    test('sala: começa, atua, acerta e revela', () {
      final adapter = MimicaAdapter(
        config: const MimicaConfig(voltas: 1, segundosPorVez: 60),
        seed: 3,
      );
      addTearDown(adapter.dispose);
      expect(adapter.gameId, 'mimica');
      expect(adapter.title, 'CORPO FALA');
      expect(adapter.minPlayers, 3);
      expect(adapter.maxPlayers, 12);
      adapter.start([
        RoomPlayer(id: 'p1', name: 'Ana', token: 't1', isHost: true),
        RoomPlayer(id: 'p2', name: 'Beto', token: 't2'),
        RoomPlayer(id: 'p3', name: 'Cris', token: 't3'),
      ]);
      final view = adapter.viewFor('p1');
      expect(view['gameId'], 'mimica');
      expect(view['fase'], 'preparo');
      final atorId = view['atorId'] as String;
      expect(adapter.handleAction(atorId, {'kind': 'comecar'}), isNull);
      final palpiteiro = atorId == 'p1' ? 'p2' : 'p1';
      final palavra = adapter.game!.palavraAtual!.palavra;
      // Segredo também pela sala.
      expect(adapter.viewFor(palpiteiro)['palavra'], isNull);
      expect(
        adapter.handleAction(palpiteiro, {'kind': 'palpite', 'texto': palavra}),
        isNull,
      );
      expect(adapter.viewFor(palpiteiro)['fase'], 'revelacao');
    });
  });

  group('tela', () {
    testWidgets('revelação deitada 844x390 sem overflow', (tester) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = _jogo();
      final t0 = DateTime(2026, 12, 17, 20);
      game.handleAction(game.atorId!, {'kind': 'comecar'}, t0);
      final palpiteiro = _outro(game);
      game.handleAction(palpiteiro, {
        'kind': 'palpite',
        'texto': game.palavraAtual!.palavra,
      }, t0.add(const Duration(seconds: 9)));
      await tester.pumpWidget(
        MaterialApp(
          home: MimicaView(
            view: game.viewFor(palpiteiro, t0),
            isHost: palpiteiro == 'a',
            onAction: (_) {},
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text(game.palavraAtual!.palavra), findsOneWidget);
    });
  });
}
