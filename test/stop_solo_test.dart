import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/stop_categories.dart';
import 'package:mansao_dos_segredos/game/stop_engine.dart';
import 'package:mansao_dos_segredos/game/stop_solo.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/multiplayer/stop_adapter.dart';

/// Banco falso com respostas coerentes para as letras A–F, várias
/// por letra para os bots variarem (e repetirem naturalmente).
List<StopCategoria> bancoFalso() => [
  for (var i = 0; i < 18; i++)
    StopCategoria(
      id: 'cat$i',
      nome: 'Categoria $i',
      temas: const {'classico', 'familia', 'polemica', 'criativa'},
      respostas: const [
        'Abacaxi',
        'Amora',
        'Azul',
        'Banana',
        'Bola',
        'Barco',
        'Casa',
        'Cachorro',
        'Cadeira',
        'Dado',
        'Dente',
        'Doce',
        'Elefante',
        'Escola',
        'Estrela',
        'Faca',
        'Flor',
        'Fogo',
      ],
    ),
];

const letrasFalsas = ['A', 'B', 'C', 'D', 'E', 'F'];

StopSoloSession sessao({
  int seed = 42,
  int botCount = 5,
  List<String> letrasRecentes = const [],
}) => StopSoloSession(
  humanName: 'Cainã',
  humanAvatarId: 'raposa',
  humanCorId: 'laranja',
  config: StopSoloConfig(
    stopConfig: const StopConfig(
      rodadas: 3,
      segundosEscrita: 60,
      categoriasPorRodada: 4,
      segundosValidacao: 30,
      gracaSegundos: 5,
    ),
    botCount: botCount,
    fastPace: false,
  ),
  seed: seed,
  letrasRecentes: letrasRecentes,
  categorias: bancoFalso(),
  letras: letrasFalsas,
);

void main() {
  test('partida solo completa até o pódio, bots coerentes com a letra', () {
    final solo = sessao();
    var now = DateTime(2026, 12, 17, 20);
    solo.start(now);
    expect(solo.bots.length, 5);

    final respostasBotsVistas = <String>[];
    var guard = 0;
    while (!solo.isFinished && guard++ < 4000) {
      now = now.add(const Duration(seconds: 1));
      solo.step(now);
      final view = solo.view(now);
      switch (view['fase']) {
        case 'escrita':
          // Humano preenche tudo com resposta da letra e espera o
          // STOP (dele ou de um bot) ou o tempo.
          final minhas = view['minhasRespostas'] as Map;
          for (final categoria in view['categorias'] as List) {
            final id = (categoria as Map)['id'] as String;
            if ((minhas[id] as String).isEmpty) {
              expect(
                solo.action('resposta', {
                  'categoriaId': id,
                  'texto': '${view['letra']}humano$id',
                }, now),
                isTrue,
              );
            }
          }
          if (view['possoStop'] == true &&
              (view['segundosRestantes'] as int) <= 20) {
            solo.action('stop', const {}, now);
          }
        case 'validacao':
          for (final entry in view['validacaoRespostas'] as List) {
            final resposta = entry as Map;
            // Validação anônima e agrupada: sem autor no card.
            expect(resposta.containsKey('jogadorId'), isFalse);
            expect(resposta.containsKey('nome'), isFalse);
            expect(resposta.containsKey('avatarId'), isFalse);
            expect(resposta.containsKey('corId'), isFalse);
            final texto = resposta['texto'] as String;
            if (texto.isNotEmpty) {
              respostasBotsVistas.add(texto);
              // Toda resposta (humano e bots) começa com a letra.
              expect(
                stopInicial(texto),
                stopInicial(view['letra'] as String),
                reason:
                    'resposta "$texto" para a letra '
                    '${view['letra']}',
              );
            }
            if (resposta['possoVotar'] == true) {
              expect(
                solo.action('voto_validacao', {
                  'grupoId': resposta['grupoId'],
                  'categoriaId': view['validacaoCategoriaId'],
                  'vale': true,
                }, now),
                isTrue,
              );
            }
          }
          // Humano confirma depois de votar; os bots confirmam nos
          // ritmos deles e a categoria passa quando todos confirmarem.
          expect(solo.action('confirmar', const {}, now), isTrue);
        case 'placar':
          expect(solo.action('confirmar', const {}, now), isTrue);
      }
    }
    expect(solo.isFinished, isTrue, reason: 'partida não terminou');
    expect(respostasBotsVistas, isNotEmpty);
    final view = solo.view(now);
    expect(view['fase'], 'fim');
    expect(view['solo'], isTrue);
    expect((view['placar'] as List).length, 6);
    expect(solo.letrasUsadas.length, 3);
    expect(solo.letrasUsadas.toSet().length, 3);
    // Alguém pontuou (humano respondeu tudo, bots também).
    final placar = view['placar'] as List;
    expect((placar.first as Map)['pontos'] as int, greaterThan(0));

    // Revanche pela ação do humano.
    expect(solo.action('revanche', const {}, now), isTrue);
    expect(solo.view(now)['fase'], 'escrita');
    expect(solo.view(now)['rodada'], 1);
  });

  test('enviar é enviar no solo: STOP/enviar trava o humano de vez', () {
    final solo = sessao(seed: 31);
    final now = DateTime(2026, 12, 17, 20);
    solo.start(now);
    final view = solo.view(now);
    final letra = view['letra'] as String;
    final categorias = [
      for (final c in view['categorias'] as List) (c as Map)['id'] as String,
    ];
    for (final id in categorias) {
      expect(
        solo.action('resposta', {
          'categoriaId': id,
          'texto': '${letra}humano$id',
        }, now),
        isTrue,
      );
    }
    // Alias enviar = STOP: encerra e trava, sem confirmação geral.
    expect(solo.action('enviar', const {}, now), isTrue);
    expect(solo.view(now)['deiStop'], isTrue);
    expect(solo.view(now)['minhasRespostasTravadas'], isTrue);
    expect(
      solo.action('resposta', {
        'categoriaId': categorias.first,
        'texto': '${letra}editada',
      }, now),
      isFalse,
    );
    expect(
      solo.action('resposta', {
        'categoriaId': categorias.first,
        'texto': '',
      }, now),
      isFalse,
    );
    expect(solo.action('confirmar', const {}, now), isFalse);
    expect(
      (solo.view(now)['minhasRespostas'] as Map)[categorias.first],
      '${letra}humano${categorias.first}',
    );
  });

  test('bots escrevem, votam e a cena pausa bots e relógio', () {
    final solo = sessao(seed: 3);
    var now = DateTime(2026, 12, 17, 20);
    solo.start(now);
    // Cena aberta: nada anda.
    expect(solo.action('cena_aberta', const {}, now), isTrue);
    now = now.add(const Duration(seconds: 120));
    expect(solo.step(now), isFalse);
    expect(solo.view(now)['relogioPausado'], isTrue);
    expect(solo.action('cena_fechada', const {}, now), isTrue);
    // Depois do toque, bots escrevem nos seus ritmos.
    var botsPreencheram = false;
    for (var i = 0; i < 70 && !botsPreencheram; i++) {
      now = now.add(const Duration(seconds: 1));
      solo.step(now);
      final jogadores = solo.view(now)['jogadores'] as List;
      botsPreencheram = jogadores.any(
        (j) => (j as Map)['isBot'] == true && (j['preenchidas'] as int) > 0,
      );
    }
    expect(botsPreencheram, isTrue);
  });

  test('letras recentes são evitadas e aliases da tela funcionam', () {
    final solo = StopSoloSession(
      nome: 'Cainã',
      personagem: 'raposa',
      cor: 'laranja',
      config: const StopConfig(rodadas: 2, modo: 'familia'),
      quantidadeBots: 3,
      ritmoRapido: false,
      seed: 9,
      letrasRecentes: const ['A', 'B', 'C', 'D', 'E'],
      categorias: bancoFalso(),
      letras: letrasFalsas,
    );
    expect(solo.bots.length, 3);
    expect(solo.config.stopConfig.tema, 'familia');
    final now = DateTime(2026, 12, 17, 20);
    solo.start(now);
    expect(solo.view(now)['letra'], 'F');
    // Voto com jogadorId e sem categoria (formato da tela) é aceito
    // na validação.
    solo.action('avancar', const {}, now);
    final view = solo.view(now);
    expect(view['fase'], 'validacao');
  });

  test('sessão começa sozinha no primeiro step/view (tela sem start)', () {
    final solo = sessao(seed: 11);
    final now = DateTime(2026, 12, 17, 20);
    expect(solo.view(now)['fase'], 'escrita');
    expect(solo.view(now)['rodada'], 1);
    expect(solo.step(now.add(const Duration(seconds: 1))), isA<bool>());
  });

  test('bots confirmam sozinhos no ritmo deles, sem relógio empurrando', () {
    final solo = sessao(seed: 21);
    var now = DateTime(2026, 12, 17, 20);
    solo.start(now);
    // Emergência do humano só para cair direto na validação.
    expect(solo.action('avancar', const {}, now), isTrue);
    expect(solo.view(now)['fase'], 'validacao');
    final categoriaInicial = solo.view(now)['validacaoCategoriaId'];
    // Bots votam e confirmam em tempos variados: em algum momento
    // há confirmação parcial (nem ninguém, nem todos de uma vez).
    var viuParcial = false;
    for (var i = 0; i < 60; i++) {
      now = now.add(const Duration(seconds: 1));
      solo.step(now);
      final confirmados = solo.view(now)['confirmados'] as List;
      if (confirmados.isNotEmpty && confirmados.length < solo.bots.length) {
        viuParcial = true;
      }
    }
    expect(viuParcial, isTrue, reason: 'bots confirmaram todos juntos');
    // Sem o humano confirmar, tempo nenhum empurra a categoria —
    // mesmo com todos os bots já confirmados.
    now = now.add(const Duration(minutes: 10));
    solo.step(now);
    var view = solo.view(now);
    expect(view['fase'], 'validacao');
    expect(view['validacaoCategoriaId'], categoriaInicial);
    expect((view['confirmados'] as List).length, solo.bots.length);
    expect(view['euConfirmei'], isFalse);
    expect(view['todosConfirmaram'], isFalse);
    // Humano confirma: como os bots já confirmaram, passa na hora.
    expect(solo.action('confirmar', const {}, now), isTrue);
    view = solo.view(now);
    expect(view['validacaoCategoriaId'], isNot(categoriaInicial));
    expect(view['confirmados'], isEmpty);
    // Atravessa o resto da validação e o placar só confirmando:
    // bots confirmam sozinhos e a partida não trava.
    var guard = 0;
    while (solo.view(now)['fase'] != 'escrita' && guard++ < 600) {
      now = now.add(const Duration(seconds: 1));
      solo.step(now);
      final fase = solo.view(now)['fase'];
      if (fase == 'validacao' || fase == 'placar') {
        expect(solo.action('confirmar', const {}, now), isTrue);
      }
    }
    expect(solo.view(now)['fase'], 'escrita');
    expect(solo.view(now)['rodada'], 2);
  });

  test('banco real: partida solo com bots coerentes', () {
    final solo = StopSoloSession(
      humanName: 'Cainã',
      humanAvatarId: 'raposa',
      humanCorId: 'laranja',
      config: const StopSoloConfig(
        stopConfig: StopConfig(
          rodadas: 2,
          segundosEscrita: 60,
          categoriasPorRodada: 6,
          segundosValidacao: 30,
        ),
        botCount: 5,
        fastPace: false,
      ),
      seed: 123,
    );
    var now = DateTime(2026, 12, 17, 20);
    solo.start(now);
    var respostasBots = 0;
    var guard = 0;
    while (!solo.isFinished && guard++ < 3000) {
      now = now.add(const Duration(seconds: 1));
      solo.step(now);
      final view = solo.view(now);
      if (view['fase'] == 'validacao') {
        for (final entry in view['validacaoRespostas'] as List) {
          final resposta = entry as Map;
          final texto = resposta['texto'] as String;
          expect(resposta.containsKey('jogadorId'), isFalse);
          if (texto.isNotEmpty) {
            respostasBots++;
            expect(
              stopInicial(texto),
              stopInicial(view['letra'] as String),
              reason: 'resposta "$texto" para ${view['letra']}',
            );
          }
        }
        solo.action('confirmar', const {}, now);
      } else if (view['fase'] == 'placar') {
        solo.action('confirmar', const {}, now);
      }
    }
    expect(solo.isFinished, isTrue);
    expect(respostasBots, greaterThan(20));
  });

  group('adaptador da sala', () {
    test('fluxo básico: escrita, stop, validação, placar, revanche', () {
      var now = DateTime(2026, 12, 17, 20);
      final adapter = StopAdapter(
        config: const StopConfig(
          rodadas: 1,
          segundosEscrita: 60,
          categoriasPorRodada: 2,
          segundosValidacao: 30,
          gracaSegundos: 5,
        ),
        seed: 5,
        clock: () => now,
        categorias: bancoFalso(),
        letras: letrasFalsas,
      );
      expect(adapter.gameId, 'stop');
      expect(adapter.minPlayers, 3);
      expect(adapter.viewFor('p1')['fase'], 'aguardando');

      RoomPlayer jogador(String id, String nome, {bool host = false}) =>
          RoomPlayer(
            id: id,
            name: nome,
            token: 'token-$id',
            isHost: host,
            ready: true,
            avatarId: 'gato',
            corId: 'azul',
          );
      adapter.start([
        jogador('p1', 'Ana', host: true),
        jogador('p2', 'Beto'),
        jogador('p3', 'Cida'),
      ]);
      var view = adapter.viewFor('p1');
      expect(view['fase'], 'escrita');
      expect(view['souAnfitriao'], isTrue);
      final letra = view['letra'] as String;
      final categorias = [
        for (final c in view['categorias'] as List) (c as Map)['id'] as String,
      ];
      for (final categoriaId in categorias) {
        expect(
          adapter.handleAction('p1', {
            'kind': 'resposta',
            'categoriaId': categoriaId,
            'texto': '${letra}resposta$categoriaId',
          }),
          isNull,
        );
      }
      expect(adapter.handleAction('p2', {'kind': 'stop'}), isNotNull);
      expect(adapter.handleAction('p1', {'kind': 'stop'}), isNull);
      // Enviar é enviar: autor do STOP não edita nem apaga mais.
      expect(adapter.viewFor('p1')['minhasRespostasTravadas'], isTrue);
      expect(
        adapter.handleAction('p1', {
          'kind': 'resposta',
          'categoriaId': categorias.first,
          'texto': '${letra}editada',
        }),
        isNotNull,
      );
      expect(
        adapter.handleAction('p1', {
          'kind': 'resposta',
          'categoriaId': categorias.first,
          'texto': '',
        }),
        isNotNull,
      );
      // Graça de 5s pelo relógio falso + tick interno do motor via ação.
      now = now.add(const Duration(seconds: 6));
      adapter.game!.tick(now);
      view = adapter.viewFor('p2');
      expect(view['fase'], 'validacao');
      final validacao = view['validacaoRespostas'] as List;
      // Visão do convidado anônima: card sem autor, só o grupo.
      final doP1 = validacao.firstWhere(
        (r) => ((r as Map)['texto'] as String).contains('resposta'),
      ) as Map;
      for (final campo in [
        'jogadorId',
        'nome',
        'personagem',
        'cor',
        'avatarId',
        'corId',
        'isBot',
      ]) {
        expect(doP1.containsKey(campo), isFalse, reason: campo);
      }
      // Voto no formato da tela: grupoId + vale, sem categoria.
      expect(
        adapter.handleAction('p2', {
          'kind': 'voto_validacao',
          'grupoId': doP1['grupoId'],
          'vale': true,
        }),
        isNull,
      );
      // Tempo não empurra a validação.
      now = now.add(const Duration(hours: 2));
      adapter.game!.tick(now);
      expect(adapter.viewFor('p1')['fase'], 'validacao');
      expect(adapter.viewFor('p1')['validacaoCategoria'], 0);
      // Emergência é só do anfitrião; o caminho normal é confirmar.
      expect(adapter.handleAction('p2', {'kind': 'avancar'}), isNotNull);
      expect(adapter.handleAction('p1', {'kind': 'confirmar'}), isNull);
      var viewP1 = adapter.viewFor('p1');
      expect(viewP1['confirmados'], ['p1']);
      expect(viewP1['euConfirmei'], isTrue);
      expect(viewP1['todosConfirmaram'], isFalse);
      expect(adapter.viewFor('p2')['euConfirmei'], isFalse);
      expect(adapter.handleAction('p2', {'kind': 'confirmar'}), isNull);
      expect(adapter.viewFor('p1')['validacaoCategoria'], 0);
      expect(adapter.handleAction('p3', {'kind': 'confirmar'}), isNull);
      expect(adapter.viewFor('p1')['validacaoCategoria'], 1);
      expect(adapter.viewFor('p1')['confirmados'], isEmpty);
      // Segunda categoria e placar: todos confirmam.
      for (final id in ['p1', 'p2', 'p3']) {
        expect(adapter.handleAction(id, {'kind': 'confirmar'}), isNull);
      }
      expect(adapter.viewFor('p1')['fase'], 'placar');
      now = now.add(const Duration(hours: 2));
      adapter.game!.tick(now);
      expect(adapter.viewFor('p1')['fase'], 'placar');
      for (final id in ['p1', 'p2', 'p3']) {
        expect(adapter.handleAction(id, {'kind': 'confirmar'}), isNull);
      }
      expect(adapter.isFinished, isTrue);
      // Revanche só do anfitrião.
      expect(adapter.handleAction('p2', {'kind': 'revanche'}), isNotNull);
      expect(adapter.handleAction('p1', {'kind': 'revanche'}), isNull);
      expect(adapter.viewFor('p1')['fase'], 'escrita');
      adapter.dispose();
    });

    test('desconexão e reconexão não travam', () {
      final now = DateTime(2026, 12, 17, 20);
      final adapter = StopAdapter(
        config: const StopConfig(rodadas: 1, categoriasPorRodada: 2),
        seed: 5,
        clock: () => now,
        categorias: bancoFalso(),
        letras: letrasFalsas,
      );
      adapter.start([
        RoomPlayer(id: 'p1', name: 'Ana', token: 'a', isHost: true),
        RoomPlayer(id: 'p2', name: 'Beto', token: 'b'),
        RoomPlayer(id: 'p3', name: 'Cida', token: 'c', connected: false),
      ]);
      expect(adapter.handleAction('p1', {'kind': 'cena_aberta'}), isNull);
      adapter.setConnected('p1', false);
      expect(adapter.viewFor('p2')['relogioPausado'], isFalse);
      adapter.setConnected('p1', true);
      adapter.setConnected('p3', true);
      expect(adapter.viewFor('p3')['fase'], 'escrita');
      // p3 cai na validação: p1 e p2 confirmando bastam para passar.
      expect(adapter.handleAction('p1', {'kind': 'avancar'}), isNull);
      expect(adapter.viewFor('p1')['fase'], 'validacao');
      adapter.setConnected('p3', false);
      expect(adapter.handleAction('p1', {'kind': 'confirmar'}), isNull);
      expect(adapter.viewFor('p1')['validacaoCategoria'], 0);
      expect(adapter.handleAction('p2', {'kind': 'confirmar'}), isNull);
      expect(adapter.viewFor('p1')['validacaoCategoria'], 1);
      adapter.dispose();
    });
  });

  group('categorias da turma no solo e na sala', () {
    test('bots sugerem ocasionalmente; desligado não sugere', () {
      var mesasComSugestao = 0;
      for (var seed = 0; seed < 30; seed++) {
        final solo = sessao(seed: seed);
        final sugestoes = solo.game.sugestoes;
        expect(sugestoes.length, lessThanOrEqualTo(3));
        for (final sugestao in sugestoes) {
          expect(sugestao.pendente, isTrue);
          expect(stopSugestoesDosBots, contains(sugestao.nome));
          expect(sugestao.autorId, isNot(StopSoloSession.humanId));
        }
        if (sugestoes.isNotEmpty) mesasComSugestao++;
      }
      expect(mesasComSugestao, greaterThan(0));
      final semSugestao = StopSoloSession(
        config: const StopSoloConfig(botsSugeremCategorias: false),
        seed: 1,
        categorias: bancoFalso(),
        letras: letrasFalsas,
      );
      expect(semSugestao.game.sugestoes, isEmpty);
    });

    test('humano sugere (entra direto) e aprova sugestão de bot', () {
      final now = DateTime(2026, 12, 17, 20);
      StopSoloSession? comBot;
      for (var seed = 0; seed < 30 && comBot == null; seed++) {
        final candidata = sessao(seed: seed);
        if (candidata.game.sugestoes.isNotEmpty) comBot = candidata;
      }
      final solo = comBot!;
      solo.start(now);
      expect(
        solo.action('sugerir_categoria', {'nome': 'Minha categoria'}, now),
        isTrue,
        reason: solo.ultimoErro,
      );
      var view = solo.view(now);
      expect(
        (view['categoriasTurma'] as List).cast<Map>().map((c) => c['id']),
        contains('turma_minha_categoria'),
      );
      final doBot = (view['sugestoes'] as List).cast<Map>().firstWhere(
        (s) => s['status'] == 'pendente',
      );
      expect(doBot['possoDecidir'], isTrue);
      expect(
        solo.action('aprovar_categoria', {'sugestaoId': doBot['id']}, now),
        isTrue,
        reason: solo.ultimoErro,
      );
      view = solo.view(now);
      expect(
        (view['sugestoes'] as List).cast<Map>().firstWhere(
          (s) => s['id'] == doBot['id'],
        )['status'],
        'aprovada',
      );
    });

    test('bots respondem categoria da turma pela letra, sem travar', () {
      final now = DateTime(2026, 12, 17, 20);
      final solo = StopSoloSession(
        humanName: 'Cainã',
        config: const StopSoloConfig(
          stopConfig: StopConfig(
            rodadas: 1,
            segundosEscrita: 60,
            categoriasPorRodada: 2,
            incluirCategoriasDoBanco: false,
            categoriasTurma: [
              StopCategoriaTurma(nome: 'Superpoder inútil'),
              StopCategoriaTurma(nome: 'Comida de festa junina'),
            ],
          ),
          botCount: 5,
          fastPace: false,
          botsSugeremCategorias: false,
        ),
        seed: 7,
        letras: const ['A'],
      );
      solo.start(now);
      expect(solo.game.letra, 'A');
      expect(solo.game.categoriasRodada.length, 2);
      // Tempo de sobra para os bots escreverem (e talvez darem STOP).
      var instante = now;
      for (var i = 0; i < 70 && solo.game.fase == StopFase.escrita; i++) {
        instante = instante.add(const Duration(seconds: 1));
        solo.step(instante);
      }
      if (solo.game.fase == StopFase.escrita) {
        expect(solo.action('avancar', const {}, instante), isTrue);
      }
      expect(solo.game.fase, StopFase.validacao);
      final respostasBots = <String>[];
      var guard = 0;
      while (solo.game.fase == StopFase.validacao && guard++ < 10) {
        final view = solo.view(instante);
        for (final entry in (view['validacaoRespostas'] as List).cast<Map>()) {
          expect(entry.containsKey('jogadorId'), isFalse);
          if ((entry['texto'] as String).isNotEmpty) {
            respostasBots.add(entry['texto'] as String);
          }
        }
        expect(solo.action('avancar', const {}, instante), isTrue);
      }
      expect(respostasBots, isNotEmpty);
      for (final resposta in respostasBots) {
        expect(stopInicial(resposta), 'A', reason: resposta);
      }
      // Banco genérico/parecido cobre toda letra sorteável.
      for (final letra in [...stopLetrasNormais, ...stopLetrasDificeis]) {
        expect(
          stopRespostasParaCategoriaTurma('Superpoder inútil', letra),
          isNotEmpty,
          reason: letra,
        );
      }
    });

    test('sala: config com turma viaja e lobby sugere/aprova', () {
      final now = DateTime(2026, 12, 17, 20);
      final adapter = StopAdapter(
        config: const StopConfig(
          rodadas: 2,
          categoriasPorRodada: 3,
          categoriasEscolhidasIds: ['cat1', 'cat2'],
          categoriasTurma: [StopCategoriaTurma(nome: 'Guardada da turma')],
        ),
        seed: 5,
        clock: () => now,
        categorias: bancoFalso(),
        letras: letrasFalsas,
        hostId: 'p1',
      );
      // Convidado sugere no lobby; só o anfitrião decide.
      expect(
        adapter.handleAction('p2', {
          'kind': 'sugerir_categoria',
          'nome': 'Superpoder inútil',
        }),
        isNull,
      );
      expect(
        adapter.handleAction('p3', {
          'kind': 'sugerir_categoria',
          'nome': 'Nome de banda de garagem',
        }),
        isNull,
      );
      var view = adapter.viewFor('p1');
      expect(view['fase'], 'aguardando');
      final sugestoes = (view['sugestoes'] as List).cast<Map>();
      expect(sugestoes.length, 2);
      expect(
        adapter.handleAction('p2', {
          'kind': 'aprovar_categoria',
          'sugestaoId': sugestoes.first['id'],
        }),
        isNotNull,
      );
      expect(
        adapter.handleAction('p1', {
          'kind': 'aprovar_categoria',
          'sugestaoId': sugestoes.first['id'],
        }),
        isNull,
      );
      // Config efetiva (com a aprovada) viaja na visão do lobby.
      view = adapter.viewFor('p2');
      final configuracao = view['configuracao'] as Map;
      expect(
        (configuracao['categoriasTurma'] as List).cast<Map>().map(
          (c) => c['nome'],
        ),
        containsAll(['Guardada da turma', 'Superpoder inútil']),
      );
      expect(configuracao['categoriasEscolhidasIds'], ['cat1', 'cat2']);

      adapter.start([
        RoomPlayer(id: 'p1', name: 'Ana', token: 'a', isHost: true),
        RoomPlayer(id: 'p2', name: 'Beto', token: 'b'),
        RoomPlayer(id: 'p3', name: 'Cida', token: 'c'),
      ]);
      view = adapter.viewFor('p2');
      // Aprovada no lobby já está na lista e na primeira rodada
      // (vaga reservada da turma); a pendente foi importada.
      expect(
        (view['categorias'] as List).cast<Map>().map((c) => c['id']),
        contains('turma_superpoder_inutil'),
      );
      final pendentes = (view['sugestoes'] as List).cast<Map>().where(
        (s) => s['status'] == 'pendente',
      );
      expect(pendentes.single['nome'], 'Nome de banda de garagem');
      // Durante a partida também sugere/decide.
      expect(
        adapter.handleAction('p2', {
          'kind': 'sugerir_categoria',
          'nome': 'Coisa proibida no elevador',
        }),
        isNull,
      );
      final nova = (adapter.viewFor('p1')['sugestoes'] as List)
          .cast<Map>()
          .firstWhere((s) => s['nome'] == 'Coisa proibida no elevador');
      expect(
        adapter.handleAction('p1', {
          'kind': 'aprovar_categoria',
          'sugestaoId': nova['id'],
        }),
        isNull,
      );
      adapter.dispose();
    });
  });
}
