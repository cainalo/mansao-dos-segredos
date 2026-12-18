/// Autoria só depois dos votos (decisão do Cainã, 2026-12-17):
/// apresentação e votação anônimas — sem nome, id, avatar, cor ou
/// selo de robô do autor na visão (sala QR e solo) nem na tela —
/// e o autor aparecendo só na revelação, junto com quem votou em
/// quem e os pontos. Inclui o layout deitado dos cartazes novos
/// nos tamanhos reais, sem corte nem rolagem.
library;

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mansao_dos_segredos/data/complete_frase_phrases.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';
import 'package:mansao_dos_segredos/game/solo_session.dart';
import 'package:mansao_dos_segredos/multiplayer/complete_frase_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/ui/complete_frase_screen.dart';

final _t0 = DateTime(2026, 12, 17, 21);

CompleteFraseGame _game() {
  final game = CompleteFraseGame(
    players: [for (var i = 1; i <= 4; i++) (id: 'p$i', name: 'Jogador $i')],
    hostId: 'p1',
    config: const FraseConfig(rounds: 1, writeSeconds: 600),
    random: Random(7),
    prompts: [
      for (var i = 0; i < 40; i++)
        FrasePrompt('Frase de teste número $i é…', 'Cotidiano'),
    ],
  );
  game.start(_t0);
  return game;
}

void _answerAll(CompleteFraseGame game) {
  for (final player in game.players) {
    final desafios = (game.viewFor(player.id, _t0)['meusDesafios'] as List)
        .cast<Map>();
    for (final desafio in desafios) {
      expect(
        game.submitAnswer(
          player.id,
          desafio['id'] as String,
          'resposta secreta de ${player.id}',
          _t0,
        ),
        isNull,
      );
    }
  }
}

List<Map> _respostas(Map confronto) =>
    (confronto['respostas'] as List).cast<Map>();

void _expectAnonimas(List<Map> respostas) {
  expect(respostas, hasLength(2));
  for (final resposta in respostas) {
    expect(resposta['autor'], isNull, reason: 'nome do autor vazou');
    expect(resposta['autorId'], isNull, reason: 'id do autor vazou');
    expect(resposta['autorAvatarId'], isNull, reason: 'avatar vazou');
    expect(resposta['autorCorId'], isNull, reason: 'cor vazou');
    expect(resposta['robo'], isFalse, reason: 'selo de robô vazou');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('motor: anonimato antes, autoria na revelação', () {
    test('apresentação e votação sem autor; revelação com autor, '
        'votantes e pontos', () {
      final game = _game();
      _answerAll(game);
      expect(game.phase, FrasePhase.votacao);

      // Apresentação, passo a passo: nenhuma resposta expõe autor,
      // nem depois de as duas já terem sido mostradas.
      var now = _t0;
      for (var passo = 0; passo < 3; passo++) {
        expect(game.confrontoEtapa, ConfrontoEtapa.apresentacao);
        for (final player in game.players) {
          final confronto =
              game.viewFor(player.id, now)['confrontoAtual'] as Map;
          _expectAnonimas(_respostas(confronto));
        }
        now = now.add(const Duration(seconds: 3));
        game.tick(now);
      }

      // Votação aberta: continua anônimo para todos, inclusive
      // para os autores do confronto.
      expect(game.confrontoEtapa, ConfrontoEtapa.votacao);
      for (final player in game.players) {
        final confronto = game.viewFor(player.id, now)['confrontoAtual'] as Map;
        _expectAnonimas(_respostas(confronto));
      }

      // Todos os elegíveis votam: fecha e abre a revelação.
      for (final player in game.players) {
        final confronto = game.viewFor(player.id, now)['confrontoAtual'] as Map;
        if (confronto['possoVotar'] != true) continue;
        expect(
          game.vote(
            player.id,
            _respostas(confronto).first['id'] as String,
            now,
          ),
          isNull,
        );
      }
      expect(game.confrontoEtapa, ConfrontoEtapa.revelacao);

      // Agora sim: autor, quem votou em quem e pontos, tudo junto.
      final cena = game.viewFor('p1', now)['confrontoAtual'] as Map;
      expect(cena['pontosRevelados'], isTrue);
      final respostas = _respostas(cena);
      for (final resposta in respostas) {
        expect(resposta['autor'], isNotNull);
        expect(resposta['autorId'], isNotNull);
      }
      final votantes = (cena['votosRevelados'] as List).cast<Map>();
      expect(votantes, hasLength(2));
      expect(votantes.every((v) => v['votante'] != null), isTrue);
      expect(
        respostas.fold<int>(0, (s, r) => s + (r['pontos'] as int)),
        greaterThan(0),
      );
    });
  });

  group('sala QR: visão do convidado não vaza autor', () {
    test('adaptador entrega confronto anônimo até a revelação', () {
      final adapter = CompleteFraseAdapter(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 600,
          criacaoFrases: false,
        ),
        random: Random(3),
      );
      final room = Room(code: 'ABCD', hostName: 'Anfitrião', adapter: adapter);
      for (final nome in ['Ana', 'Beto', 'Cida']) {
        final player = room.join(name: nome, code: 'ABCD').player!;
        room.setReady(player.id, true);
      }
      expect(room.start(room.host.id).ok, isTrue);
      for (final player in room.players) {
        final desafios = (adapter.viewFor(player.id)['meusDesafios'] as List)
            .cast<Map>();
        for (final desafio in desafios) {
          final itens = desafio['itens'] as int? ?? 1;
          expect(
            room.act(player.id, {
              'kind': 'responder',
              'desafioId': desafio['id'],
              'texto': itens > 1 ? 'um\ndois\ntrês' : 'resposta da turma',
            }).ok,
            isTrue,
          );
        }
      }
      // Apresentação e votação: visão de cada convidado anônima.
      var guard = 0;
      while (adapter.viewFor(room.host.id)['etapaConfronto'] != 'revelacao' &&
          guard++ < 20) {
        for (final player in room.players) {
          final confronto = adapter.viewFor(player.id)['confrontoAtual'] as Map;
          _expectAnonimas(_respostas(confronto));
        }
        final etapa = adapter.viewFor(room.host.id)['etapaConfronto'];
        if (etapa == 'apresentacao') {
          expect(room.act(room.host.id, {'kind': 'avancar_cena'}).ok, isTrue);
        } else {
          for (final player in room.players) {
            final confronto =
                adapter.viewFor(player.id)['confrontoAtual'] as Map;
            if (confronto['possoVotar'] != true ||
                confronto['meuVoto'] != null) {
              continue;
            }
            expect(
              room.act(player.id, {
                'kind': 'votar',
                'answerId': _respostas(confronto).first['id'],
              }).ok,
              isTrue,
            );
          }
        }
      }
      expect(adapter.viewFor(room.host.id)['etapaConfronto'], 'revelacao');
      final cena = adapter.viewFor(room.host.id)['confrontoAtual'] as Map;
      for (final resposta in _respostas(cena)) {
        expect(resposta['autor'], isNotNull);
        expect(resposta['autorId'], isNotNull);
      }
      adapter.dispose();
    });
  });

  group('solo: avatar/cor do autor só na revelação', () {
    test('confrontoAtual anônimo na votação, revelado depois', () {
      final session = SoloSession(
        humanName: 'Cainã',
        humanAvatarId: 'raposa',
        humanCorId: 'amarelo',
        config: const SoloConfig(
          fraseConfig: FraseConfig(modo: 'relampago', criacaoFrases: false),
          botCount: 5,
        ),
        random: Random(42),
      );
      var now = DateTime(2026, 12, 17, 12);
      session.start(now);
      var viuVotacaoAnonima = false;
      var viuRevelacaoComAutor = false;
      var guard = 0;
      while (!session.isFinished && guard++ < 3000) {
        final view = session.view(now);
        if (view['fase'] == 'escrita') {
          for (final desafio in (view['meusDesafios'] as List).cast<Map>()) {
            if (desafio['respondido'] == true) continue;
            session.humanAction({
              'kind': 'responder',
              'desafioId': desafio['id'],
              'texto': 'resposta do humano para a turma',
            }, now);
          }
        }
        final confronto = view['confrontoAtual'] as Map?;
        if (confronto != null) {
          final respostas = _respostas(confronto);
          if (confronto['etapa'] == 'revelacao') {
            if (respostas.every(
              (r) => r['autor'] != null && r['autorAvatarId'] != null,
            )) {
              viuRevelacaoComAutor = true;
            }
          } else {
            _expectAnonimas(respostas);
            if (confronto['etapa'] == 'votacao') viuVotacaoAnonima = true;
          }
          if (confronto['possoVotar'] == true && confronto['meuVoto'] == null) {
            session.humanAction({
              'kind': 'votar',
              'answerId': respostas.first['id'],
            }, now);
          }
        }
        if (view['aguardandoConfirmacao'] == true &&
            view['euConfirmei'] != true) {
          session.humanAction({'kind': 'confirmar'}, now);
        }
        now = now.add(const Duration(seconds: 1));
        session.step(now);
      }
      expect(session.isFinished, isTrue);
      expect(viuVotacaoAnonima, isTrue);
      expect(viuRevelacaoComAutor, isTrue);
    });
  });

  group('tela: cartaz anônimo e layout deitado', () {
    Map<String, Object?> view(String etapa) => {
      'gameId': 'complete-a-frase',
      'fase': 'votacao',
      'rodada': 1,
      'totalRodadas': 3,
      'modo': 'classico',
      'segundosRestantes': 0,
      'semRelogio': etapa != 'apresentacao',
      'jogadores': [
        for (var i = 0; i < 6; i++)
          {
            'id': 'j$i',
            'nome': 'Jogador $i',
            'avatarId': 'gato',
            'corId': 'rosa',
            'pontos': 0,
            'souEu': i == 0,
          },
      ],
      'confrontoAtual': {
        'indice': 1,
        'total': 6,
        'frase':
            'O pior presente de aniversário que alguém pode ganhar '
            'da própria família é…',
        'categoria': 'Cotidiano',
        'formato': 'completa',
        'itens': 1,
        'etapa': etapa,
        'passo': 2,
        'pontosRevelados': etapa == 'revelacao',
        'empate': false,
        'votosRevelados': etapa == 'revelacao'
            ? [
                {'respostaId': 'r1', 'votanteId': 'j2', 'votante': 'Jogador 2'},
                {'respostaId': 'r1', 'votanteId': 'j3', 'votante': 'Jogador 3'},
              ]
            : const [],
        'possoVotar': etapa == 'votacao',
        'souAutor': false,
        'meuVoto': null,
        'respostas': [
          {
            'id': 'r1',
            'texto':
                'um par de meias furadas embrulhado no papel do ano '
                'passado, com um bilhete dizendo que é vintage e '
                'cheio de história para contar na ceia inteira',
            'minha': false,
            // Mesmo se a visão trouxer autor, a tela não mostra
            // antes da revelação.
            'autor': etapa == 'revelacao' ? 'Ana Beatriz' : null,
            'autorId': etapa == 'revelacao' ? 'j1' : null,
            'votosRevelados': etapa == 'revelacao' ? 2 : 0,
            'pontos': etapa == 'revelacao' ? 250 : 0,
            'vencedora': etapa == 'revelacao',
          },
          {
            'id': 'r2',
            'texto':
                'um abraço vencido e a promessa de que ano que vem '
                'melhora, igualzinho à promessa do ano retrasado e '
                'do outro também, com direito a discurso',
            'minha': false,
            'autor': etapa == 'revelacao' ? 'Beto Carlos' : null,
            'autorId': etapa == 'revelacao' ? 'j4' : null,
            'votosRevelados': 0,
            'pontos': 0,
            'vencedora': false,
          },
        ],
      },
      'confrontoIndice': 1,
      'confrontosTotal': 6,
      'quantosVotaram': 0,
      'faltamVotar': 4,
      'confirmados': const <String>[],
      'euConfirmei': false,
    };

    Future<void> pump(WidgetTester tester, String etapa, Size tamanho) async {
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompleteFraseView(
              view: view(etapa),
              isHost: false,
              topInset: 8,
              onAction: (_) {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      if (find.text('Toque para continuar').evaluate().isNotEmpty) {
        await tester.tap(find.text('Toque para continuar'));
        await tester.pump(const Duration(milliseconds: 600));
      }
    }

    for (final tamanho in const [
      Size(844, 390),
      Size(800, 360),
      Size(915, 412),
    ]) {
      testWidgets('votação anônima cabe deitada em $tamanho', (tester) async {
        await pump(tester, 'votacao', tamanho);
        expect(tester.takeException(), isNull);
        expect(find.text('RESPOSTA A'), findsOneWidget);
        expect(find.text('RESPOSTA B'), findsOneWidget);
        expect(find.text('autor secreto'), findsNWidgets(2));
        expect(find.textContaining('Ana Beatriz'), findsNothing);
        expect(find.textContaining('Beto Carlos'), findsNothing);
        expect(find.textContaining('meias furadas'), findsOneWidget);
        expect(find.textContaining('abraço vencido'), findsOneWidget);
        expect(find.byType(SingleChildScrollView), findsNothing);
      });

      testWidgets('revelação com autores cabe deitada em $tamanho', (
        tester,
      ) async {
        await pump(tester, 'revelacao', tamanho);
        expect(tester.takeException(), isNull);
        expect(find.textContaining('ANA BEATRIZ'), findsOneWidget);
        expect(find.textContaining('BETO CARLOS'), findsOneWidget);
        expect(find.text('autor secreto'), findsNothing);
        expect(find.text('2 votos'), findsOneWidget);
        expect(find.text('+250 pts'), findsOneWidget);
        expect(find.text('Jogador 2'), findsOneWidget);
        expect(find.byType(SingleChildScrollView), findsNothing);
      });
    }
  });
}
