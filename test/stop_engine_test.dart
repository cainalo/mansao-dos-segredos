import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/stop_categories.dart';
import 'package:mansao_dos_segredos/game/stop_engine.dart';

/// Banco falso: categorias suficientes para várias rodadas sem
/// repetir, respostas para as letras A–F.
List<StopCategoria> bancoFalso({int categorias = 18}) => [
  for (var i = 0; i < categorias; i++)
    StopCategoria(
      id: 'cat$i',
      nome: 'Categoria $i',
      temas: const {'classico', 'familia', 'polemica', 'criativa'},
      respostas: const [
        'Abacaxi',
        'Amora',
        'Banana',
        'Bola',
        'Casa',
        'Cachorro',
        'Dado',
        'Dente',
        'Elefante',
        'Escola',
        'Faca',
        'Flor',
      ],
    ),
];

const letrasFalsas = ['A', 'B', 'C', 'D', 'E', 'F'];

StopGame jogo({
  StopConfig config = const StopConfig(
    rodadas: 3,
    segundosEscrita: 60,
    categoriasPorRodada: 3,
    segundosValidacao: 30,
    gracaSegundos: 5,
  ),
  int jogadores = 3,
  int seed = 7,
  List<String> letrasRecentes = const [],
}) => StopGame(
  config: config,
  jogadores: [
    for (var i = 0; i < jogadores; i++)
      StopJogador(id: 'p${i + 1}', nome: 'Jogador ${i + 1}', personagem: i),
  ],
  seed: seed,
  categorias: bancoFalso(),
  letras: letrasFalsas,
  letrasRecentes: letrasRecentes,
);

final t0 = DateTime(2026, 12, 17, 20);

/// Preenche todas as categorias do jogador com respostas da letra.
void preencher(
  StopGame game,
  String jogadorId,
  DateTime now, {
  String? sufixo,
}) {
  for (final categoria in game.categoriasRodada) {
    final ok = game.submitAnswer(
      jogadorId,
      categoria.id,
      '${game.letra}resposta${sufixo ?? jogadorId}-${categoria.id}',
      now,
    );
    expect(ok, isTrue, reason: game.ultimoErro);
  }
}

/// Todos os jogadores confirmam a etapa atual.
void confirmarTodos(StopGame game, DateTime now, {List<String>? ids}) {
  for (final id in ids ?? [for (final j in game.jogadores) j.id]) {
    expect(game.confirm(id, now), isTrue, reason: game.ultimoErro);
  }
}

/// Atravessa a validação inteira pelo anfitrião (emergência) até o
/// placar.
void fecharValidacao(StopGame game, DateTime now) {
  var guard = 0;
  while (game.fase == StopFase.validacao && guard++ < 50) {
    expect(game.advance('p1', now), isTrue, reason: game.ultimoErro);
  }
  expect(game.fase, StopFase.placar);
}

void main() {
  group('sorteio', () {
    test('letra e categorias não repetem na partida enquanto há inéditas', () {
      final game = jogo(
        config: const StopConfig(
          rodadas: 4,
          segundosEscrita: 60,
          categoriasPorRodada: 3,
          segundosValidacao: 30,
        ),
      );
      game.start(t0);
      final letras = <String>{};
      final categorias = <String>{};
      for (var rodada = 1; rodada <= 4; rodada++) {
        expect(game.rodada, rodada);
        expect(letras.add(game.letra), isTrue, reason: 'letra repetida');
        for (final categoria in game.categoriasRodada) {
          expect(
            categorias.add(categoria.id),
            isTrue,
            reason: 'categoria repetida',
          );
        }
        expect(game.advance('p1', t0), isTrue);
        fecharValidacao(game, t0);
        expect(game.advance('p1', t0), isTrue);
      }
      expect(game.fase, StopFase.fim);
      expect(game.letrasUsadas.length, 4);
    });

    test('letras recentes ficam para o fim do baralho', () {
      final game = jogo(letrasRecentes: const ['A', 'B', 'C', 'D', 'E']);
      game.start(t0);
      expect(game.letra, 'F');
    });

    test('configuração padrão e aliases da tela', () {
      const padrao = StopConfig();
      expect(padrao.rodadas, 5);
      expect(padrao.segundosEscrita, 90);
      expect(padrao.categoriasPorRodada, 6);
      expect(padrao.tema, 'classico');
      const daTela = StopConfig(modo: 'polemico', tempoEscrita: 45);
      expect(daTela.sanitized().tema, 'polemica');
      expect(daTela.segundosEscrita, 45);
      const ritmo = StopConfig(modo: 'relampago', rodadas: 3);
      expect(ritmo.sanitized().tema, 'classico');
    });
  });

  group('escrita e STOP', () {
    test('STOP só de quem preencheu tudo, com graça para os outros', () {
      final game = jogo();
      game.start(t0);
      expect(game.callStop('p2', t0), isFalse);
      preencher(game, 'p2', t0);
      final t1 = t0.add(const Duration(seconds: 10));
      expect(game.callStop('p2', t1), isTrue, reason: game.ultimoErro);
      final view = game.viewFor('p1', t1);
      expect(view['stopPor'], 'p2');
      expect(view['gracaRestante'], 5);
      // Quem gritou trava; os outros ainda escrevem na graça.
      final categoria = game.categoriasRodada.first.id;
      expect(game.submitAnswer('p2', categoria, 'Outra', t1), isFalse);
      expect(
        game.submitAnswer('p1', categoria, '${game.letra}ola', t1),
        isTrue,
      );
      // Ninguém grita de novo.
      preencher(game, 'p1', t1);
      expect(game.callStop('p1', t1), isFalse);
      // Graça acaba: validação.
      game.tick(t1.add(const Duration(seconds: 5)));
      expect(game.fase, StopFase.validacao);
    });

    test('enviar é enviar: STOP trava o autor, sem edição nem apagar', () {
      final game = jogo();
      game.start(t0);
      preencher(game, 'p2', t0);
      final categoria = game.categoriasRodada.first.id;
      final enviada =
          (game.viewFor('p2', t0)['minhasRespostas'] as Map)[categoria];
      expect(game.callStop('p2', t0), isTrue);
      expect(game.respostasTravadas('p2'), isTrue);
      expect(game.viewFor('p2', t0)['minhasRespostasTravadas'], isTrue);
      expect(game.viewFor('p2', t0)['deiStop'], isTrue);
      // Nem editar, nem apagar, nem confirmação geral da escrita.
      expect(
        game.submitAnswer('p2', categoria, '${game.letra}editada', t0),
        isFalse,
      );
      expect(game.submitAnswer('p2', categoria, '', t0), isFalse);
      expect(game.confirm('p2', t0), isFalse);
      expect(
        (game.viewFor('p2', t0)['minhasRespostas'] as Map)[categoria],
        enviada,
      );
      // Quem não deu STOP ainda escreve na graça — e trava no fim dela.
      expect(game.respostasTravadas('p1'), isFalse);
      expect(
        game.submitAnswer('p1', categoria, '${game.letra}naGraca', t0),
        isTrue,
      );
      game.tick(t0.add(const Duration(seconds: 5)));
      expect(game.fase, StopFase.validacao);
      for (final id in ['p1', 'p2', 'p3']) {
        expect(game.respostasTravadas(id), isTrue);
        expect(
          game.submitAnswer(id, categoria, '${game.letra}tarde', t0),
          isFalse,
        );
      }
      expect(
        (game.viewFor('p1', t0)['minhasRespostas'] as Map)[categoria],
        '${game.letra}naGraca',
      );
    });

    test('enviar é enviar: fim do tempo trava todos como estavam', () {
      final game = jogo();
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      game.submitAnswer('p1', categoria, '${game.letra}original', t0);
      // Tentativa já vencida (sem tick antes): recusada e fecha.
      final vencido = t0.add(const Duration(seconds: 61));
      expect(
        game.submitAnswer('p1', categoria, '${game.letra}editada', vencido),
        isFalse,
      );
      expect(game.fase, StopFase.validacao);
      expect(
        (game.viewFor('p1', vencido)['minhasRespostas'] as Map)[categoria],
        '${game.letra}original',
      );
      // Emergência do anfitrião fechando a escrita também trava todos.
      final outro = jogo();
      outro.start(t0);
      outro.submitAnswer('p3', categoria, '${outro.letra}original', t0);
      expect(outro.advance('p1', t0), isTrue);
      expect(outro.respostasTravadas('p3'), isTrue);
      expect(
        outro.submitAnswer('p3', categoria, '${outro.letra}editada', t0),
        isFalse,
      );
    });

    test('tempo limite encerra a escrita', () {
      final game = jogo();
      game.start(t0);
      game.tick(t0.add(const Duration(seconds: 59)));
      expect(game.fase, StopFase.escrita);
      game.tick(t0.add(const Duration(seconds: 60)));
      expect(game.fase, StopFase.validacao);
    });

    test('view da escrita não vaza respostas alheias', () {
      final game = jogo();
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      game.submitAnswer('p2', categoria, '${game.letra}segredoDoP2', t0);
      final viewJson = jsonEncode(game.viewFor('p1', t0));
      expect(viewJson.contains('segredoDoP2'), isFalse);
      expect(
        (game.viewFor('p2', t0)['minhasRespostas'] as Map)[categoria],
        '${game.letra}segredoDoP2',
      );
    });

    test('resposta vazia limpa e longa demais é recusada', () {
      final game = jogo();
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      expect(game.submitAnswer('p1', categoria, 'Algo', t0), isTrue);
      expect(game.viewFor('p1', t0)['preenchidas'], 1);
      expect(game.submitAnswer('p1', categoria, '   ', t0), isTrue);
      expect(game.viewFor('p1', t0)['preenchidas'], 0);
      expect(game.submitAnswer('p1', categoria, 'a' * 41, t0), isFalse);
      expect(game.submitAnswer('p1', 'inexistente', 'Algo', t0), isFalse);
    });
  });

  group('validação', () {
    test('respondida nasce válida, só a letra nasce inválida, '
        'vazia nem aparece; clique inverte e desfaz', () {
      final game = jogo();
      game.start(t0);
      final categoria = game.categoriasRodada.first;
      // p1 deixa vazio; p2 responde (mesmo com inicial errada,
      // nasce válida: a turma é quem derruba clicando); p3 só a
      // letra, nasce inválida.
      final inicialErrada = game.letra == 'Z' ? 'A' : 'Z';
      game.submitAnswer('p2', categoria.id, '${inicialErrada}errada', t0);
      game.submitAnswer('p3', categoria.id, game.letra, t0);
      game.advance('p1', t0);
      final respostas = game.viewFor('p1', t0)['validacaoRespostas'] as List;
      // Validação anônima e agrupada: um card por resposta, sem
      // nome/avatar/cor/id de autor. Quem não respondeu nem aparece.
      expect(respostas.length, 2);
      for (final r in respostas) {
        final card = r as Map;
        for (final campo in [
          'jogadorId',
          'id',
          'nome',
          'personagem',
          'cor',
          'avatarId',
          'corId',
          'isBot',
          'souEu',
        ]) {
          expect(card.containsKey(campo), isFalse, reason: campo);
        }
      }
      Map cardDe(String texto) =>
          respostas.firstWhere((r) => (r as Map)['texto'] == texto) as Map;
      Map cardAtual(String grupoId) =>
          (game.viewFor('p1', t0)['validacaoRespostas'] as List).firstWhere(
            (r) => (r as Map)['grupoId'] == grupoId,
          ) as Map;
      final grupoErrada = cardDe('${inicialErrada}errada')['grupoId'] as String;
      final grupoLetra = cardDe(game.letra)['grupoId'] as String;
      expect(cardDe('${inicialErrada}errada')['padraoValida'], isTrue);
      expect(cardDe('${inicialErrada}errada')['validaParcial'], isTrue);
      expect(cardDe(game.letra)['padraoValida'], isFalse);
      expect(cardDe(game.letra)['validaParcial'], isFalse);
      // Sem clique no próprio grupo nem em quem não respondeu.
      expect(
        game.alternarValidacao('p2', grupoErrada, categoria.id, t0),
        isFalse,
      );
      expect(game.alternarValidacao('p2', 'p1', categoria.id, t0), isFalse);
      // Um clique (1 de 2 votantes) não derruba: empate mantém.
      expect(
        game.alternarValidacao('p1', grupoErrada, categoria.id, t0),
        isTrue,
      );
      expect(cardAtual(grupoErrada)['minhaMarca'], isTrue);
      expect(cardAtual(grupoErrada)['marcasInverter'], 1);
      expect(cardAtual(grupoErrada)['precisaParaInverter'], 2);
      expect(cardAtual(grupoErrada)['validaParcial'], isTrue);
      // Maioria clicando derruba; clicar de novo desfaz.
      expect(
        game.alternarValidacao('p3', grupoErrada, categoria.id, t0),
        isTrue,
      );
      expect(cardAtual(grupoErrada)['validaParcial'], isFalse);
      expect(
        game.alternarValidacao('p3', grupoErrada, categoria.id, t0),
        isTrue,
      );
      expect(cardAtual(grupoErrada)['validaParcial'], isTrue);
      // Só a letra: maioria clicando recupera.
      expect(
        game.alternarValidacao('p1', grupoLetra, categoria.id, t0),
        isTrue,
      );
      expect(
        game.alternarValidacao('p2', grupoLetra, categoria.id, t0),
        isTrue,
      );
      expect(cardAtual(grupoLetra)['validaParcial'], isTrue);
    });

    test('inicial com acento nasce válida (Á conta como A)', () {
      final game = StopGame(
        config: const StopConfig(rodadas: 1, categoriasPorRodada: 1),
        jogadores: const [
          StopJogador(id: 'p1', nome: 'Ana'),
          StopJogador(id: 'p2', nome: 'Beto'),
        ],
        seed: 1,
        categorias: bancoFalso(),
        letras: const ['A'],
      );
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      game.submitAnswer('p1', categoria, 'Árvore', t0);
      game.submitAnswer('p2', categoria, 'arvore', t0);
      game.advance('p1', t0);
      final respostas = game.viewFor('p1', t0)['validacaoRespostas'] as List;
      // "Árvore" e "arvore" são a mesma resposta: um card só.
      expect(respostas.length, 1);
      final card = respostas.single as Map;
      expect(card['quantidade'], 2);
      expect(card['repetida'], isTrue);
      expect(card['padraoValida'], isTrue);
      expect(card['validaParcial'], isTrue);
      fecharValidacao(game, t0);
      // Mesma resposta normalizada: repetida para os dois (5 × 2 da
      // última rodada).
      expect(game.pontosRodadaDe('p1'), 10);
      expect(game.pontosRodadaDe('p2'), 10);
    });

    test('maioria decide a partir do padrão, empate mantém, '
        'clique desfaz', () {
      final game = jogo(jogadores: 5);
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      for (final id in ['p1', 'p2', 'p3', 'p4', 'p5']) {
        game.submitAnswer(id, categoria, '${game.letra}resposta$id', t0);
      }
      game.advance('p1', t0);
      Map respostaDe(String id) =>
          (game.viewFor('p1', t0)['validacaoRespostas'] as List).firstWhere(
            (r) => (r as Map)['texto'] == '${game.letra}resposta$id',
          ) as Map;
      // p2: 4 votantes, precisa de 3 marcas para derrubar.
      expect(respostaDe('p2')['votantes'], 4);
      expect(respostaDe('p2')['precisaParaInverter'], 3);
      game.alternarValidacao('p1', 'p2', categoria, t0);
      game.alternarValidacao('p3', 'p2', categoria, t0);
      // 2 de 4 = empate com o padrão: continua válida.
      expect(respostaDe('p2')['validaParcial'], isTrue);
      game.alternarValidacao('p4', 'p2', categoria, t0);
      expect(respostaDe('p2')['validaParcial'], isFalse);
      // Desfazer um clique volta ao padrão.
      game.alternarValidacao('p4', 'p2', categoria, t0);
      expect(respostaDe('p2')['validaParcial'], isTrue);
      // Declarar o estado desejado (bots) marca/desmarca igual.
      game.voteValidation('p4', 'p2', categoria, false, t0);
      expect(respostaDe('p2')['validaParcial'], isFalse);
      game.voteValidation('p4', 'p2', categoria, true, t0);
      expect(respostaDe('p2')['validaParcial'], isTrue);
      // Categoria que não está em validação é recusada.
      final outra = game.categoriasRodada[1].id;
      expect(game.alternarValidacao('p1', 'p2', outra, t0), isFalse);
    });

    test('validação não avança por tempo; avança com todos confirmando', () {
      final game = jogo();
      game.start(t0);
      // Confirmar na escrita não vale.
      expect(game.confirm('p1', t0), isFalse);
      game.advance('p1', t0);
      expect(game.validacaoIndice, 0);
      // Tick bem além do antigo segundosValidacao: nada anda.
      game.tick(t0.add(const Duration(hours: 2)));
      expect(game.fase, StopFase.validacao);
      expect(game.validacaoIndice, 0);
      expect(game.viewFor('p1', t0)['segundosRestantes'], 0);
      // Confirmações parciais não avançam; view expõe quem confirmou.
      expect(game.confirm('p1', t0), isTrue);
      expect(game.confirm('p1', t0), isTrue, reason: 'idempotente');
      expect(game.confirm('p2', t0), isTrue);
      expect(game.validacaoIndice, 0);
      final view = game.viewFor('p1', t0);
      expect(view['confirmados'], ['p1', 'p2']);
      expect(view['euConfirmei'], isTrue);
      expect(view['todosConfirmaram'], isFalse);
      expect(game.viewFor('p3', t0)['euConfirmei'], isFalse);
      // Último confirma: passa de categoria e zera as confirmações.
      expect(game.confirm('p3', t0), isTrue);
      expect(game.validacaoIndice, 1);
      expect(game.confirmados, isEmpty);
      expect(game.viewFor('p1', t0)['euConfirmei'], isFalse);
      // Categoria a categoria até o placar, só confirmando.
      confirmarTodos(game, t0);
      expect(game.validacaoIndice, 2);
      confirmarTodos(game, t0);
      expect(game.fase, StopFase.placar);
      expect(game.confirmados, isEmpty);
    });

    test('placar não avança por tempo; todos confirmando abre a rodada', () {
      final game = jogo(
        config: const StopConfig(
          rodadas: 2,
          segundosEscrita: 60,
          categoriasPorRodada: 1,
          segundosValidacao: 1,
        ),
      );
      game.start(t0);
      game.advance('p1', t0);
      confirmarTodos(game, t0);
      expect(game.fase, StopFase.placar);
      game.tick(t0.add(const Duration(hours: 3)));
      expect(game.fase, StopFase.placar);
      expect(game.rodada, 1);
      game.confirm('p1', t0);
      game.confirm('p2', t0);
      expect(game.fase, StopFase.placar);
      game.confirm('p3', t0);
      expect(game.fase, StopFase.escrita);
      expect(game.rodada, 2);
      expect(game.confirmados, isEmpty);
      // Última rodada: placar confirmado por todos leva ao pódio.
      game.advance('p1', t0);
      confirmarTodos(game, t0);
      expect(game.fase, StopFase.placar);
      confirmarTodos(game, t0);
      expect(game.fase, StopFase.fim);
      expect(game.confirm('p1', t0), isFalse);
    });

    test('desconectado não conta, não trava e a queda pode avançar', () {
      final game = jogo();
      game.start(t0);
      game.advance('p1', t0);
      // p3 confirma e cai: a confirmação dele sai da conta.
      game.confirm('p3', t0);
      game.setConnected('p3', false, t0);
      expect(game.confirmados, isEmpty);
      // Desconectado não confirma.
      expect(game.confirm('p3', t0), isFalse);
      // Restantes confirmam: avança sem o p3.
      game.confirm('p1', t0);
      expect(game.validacaoIndice, 0);
      game.confirm('p2', t0);
      expect(game.validacaoIndice, 1);
      // p3 volta, os outros confirmam e ele cai sem confirmar:
      // a queda destrava e a etapa avança na hora.
      game.setConnected('p3', true, t0);
      game.confirm('p1', t0);
      game.confirm('p2', t0);
      expect(game.validacaoIndice, 1);
      game.setConnected('p3', false, t0);
      expect(game.validacaoIndice, 2);
      expect(game.confirmados, isEmpty);
    });

    test('emergência do anfitrião ainda avança validação e placar', () {
      final game = jogo();
      game.start(t0);
      game.advance('p1', t0);
      // Só o anfitrião tem a emergência.
      expect(game.advance('p2', t0), isFalse);
      expect(game.validacaoIndice, 0);
      // Ninguém confirmou, mas o anfitrião destrava.
      game.confirm('p2', t0);
      expect(game.advance('p1', t0), isTrue);
      expect(game.validacaoIndice, 1);
      expect(game.confirmados, isEmpty);
      fecharValidacao(game, t0);
      expect(game.advance('p1', t0), isTrue);
      expect(game.fase, StopFase.escrita);
      expect(game.rodada, 2);
    });
  });

  group('pontuação', () {
    test('única 10, repetida 5, inválida 0, bônus do STOP', () {
      final game = jogo(
        config: const StopConfig(
          rodadas: 2,
          segundosEscrita: 60,
          categoriasPorRodada: 2,
          segundosValidacao: 30,
          gracaSegundos: 5,
        ),
      );
      game.start(t0);
      final letra = game.letra;
      final c1 = game.categoriasRodada[0].id;
      final c2 = game.categoriasRodada[1].id;
      // c1: p1 e p2 repetem (5), p3 única (10).
      game.submitAnswer('p1', c1, '${letra}mesma', t0);
      game.submitAnswer('p2', c1, '${letra}MESMA', t0);
      game.submitAnswer('p3', c1, '${letra}unica', t0);
      // c2: p1 única (10), p2 vazia (0, nem aparece), p3 só a
      // letra (nasce inválida, 0).
      game.submitAnswer('p1', c2, '${letra}outra', t0);
      game.submitAnswer('p3', c2, letra, t0);
      expect(game.callStop('p1', t0), isTrue);
      game.tick(t0.add(const Duration(seconds: 5)));
      fecharValidacao(game, t0.add(const Duration(seconds: 5)));
      // p1: 5 + 10 + bônus 5 = 20. p2: 5. p3: 10.
      expect(game.pontosRodadaDe('p1'), 20);
      expect(game.pontosRodadaDe('p2'), 5);
      expect(game.pontosRodadaDe('p3'), 10);
      expect(game.viewFor('p1', t0)['bonusStopAplicado'], isTrue);
      final placar = game.viewFor('p1', t0)['placar'] as List;
      expect((placar.first as Map)['jogadorId'], 'p1');
    });

    test('sem bônus se alguma resposta de quem gritou cair', () {
      final game = jogo(
        config: const StopConfig(
          rodadas: 2,
          categoriasPorRodada: 1,
          segundosValidacao: 30,
          gracaSegundos: 5,
        ),
      );
      game.start(t0);
      final categoria = game.categoriasRodada.first.id;
      game.submitAnswer('p1', categoria, '${game.letra}inventada', t0);
      game.submitAnswer('p2', categoria, '${game.letra}boa', t0);
      expect(game.callStop('p1', t0), isTrue);
      game.tick(t0.add(const Duration(seconds: 5)));
      // Turma derruba a resposta do p1 clicando (maioria dos 2
      // votantes marca a inversão).
      game.voteValidation('p2', 'p1', categoria, false, t0);
      game.voteValidation('p3', 'p1', categoria, false, t0);
      fecharValidacao(game, t0);
      expect(game.pontosRodadaDe('p1'), 0);
      expect(game.viewFor('p1', t0)['bonusStopAplicado'], isFalse);
    });

    test('última rodada vale em dobro, pódio e revanche', () {
      final game = jogo(
        config: const StopConfig(
          rodadas: 2,
          categoriasPorRodada: 1,
          segundosValidacao: 30,
          gracaSegundos: 5,
        ),
      );
      game.start(t0);
      // Rodada 1: p1 única (10).
      var categoria = game.categoriasRodada.first.id;
      game.submitAnswer('p1', categoria, '${game.letra}um', t0);
      game.advance('p1', t0);
      fecharValidacao(game, t0);
      expect(game.pontosDe('p1'), 10);
      game.advance('p1', t0);
      // Rodada 2 (dobro): p1 única (20) + bônus do STOP em dobro (10).
      categoria = game.categoriasRodada.first.id;
      game.submitAnswer('p1', categoria, '${game.letra}dois', t0);
      expect(game.callStop('p1', t0), isTrue);
      game.tick(t0.add(const Duration(seconds: 5)));
      fecharValidacao(game, t0);
      expect(game.pontosRodadaDe('p1'), 30);
      expect(game.pontosDe('p1'), 40);
      game.advance('p1', t0);
      expect(game.fase, StopFase.fim);
      expect(game.winnerIds, ['p1']);
      expect(game.viewFor('p1', t0)['vencedoresIds'], ['p1']);
      // Revanche mantém a mesa e zera o placar.
      game.restart(t0);
      expect(game.fase, StopFase.escrita);
      expect(game.rodada, 1);
      expect(game.pontosDe('p1'), 0);
      expect(game.jogadores.length, 3);
    });
  });

  group('cena explicativa', () {
    test('pausa o relógio até todos fecharem', () {
      final game = jogo();
      game.start(t0);
      game.setSceneOpen('p1', true, t0.add(const Duration(seconds: 10)));
      game.setSceneOpen('p2', true, t0.add(const Duration(seconds: 12)));
      final durante = t0.add(const Duration(seconds: 50));
      expect(game.viewFor('p1', durante)['relogioPausado'], isTrue);
      expect(game.viewFor('p1', durante)['segundosRestantes'], 50);
      game.tick(durante);
      expect(game.fase, StopFase.escrita);
      // p1 fecha, p2 ainda lendo: continua pausado.
      game.setSceneOpen('p1', false, durante);
      expect(game.clockPaused, isTrue);
      // p2 fecha aos 70s: prazo desloca 60s (10→70), restam 50s.
      game.setSceneOpen('p2', false, t0.add(const Duration(seconds: 70)));
      expect(game.clockPaused, isFalse);
      expect(
        game.viewFor(
          'p1',
          t0.add(const Duration(seconds: 70)),
        )['segundosRestantes'],
        50,
      );
      game.tick(t0.add(const Duration(seconds: 119)));
      expect(game.fase, StopFase.escrita);
      game.tick(t0.add(const Duration(seconds: 120)));
      expect(game.fase, StopFase.validacao);
    });

    test('desconectado não trava a cena nem a partida', () {
      final game = jogo();
      game.start(t0);
      game.setSceneOpen('p3', true, t0.add(const Duration(seconds: 5)));
      expect(game.clockPaused, isTrue);
      game.setConnected('p3', false, t0.add(const Duration(seconds: 20)));
      expect(game.clockPaused, isFalse);
      // Prazo deslocado pelos 15s de leitura.
      expect(
        game.viewFor(
          'p1',
          t0.add(const Duration(seconds: 20)),
        )['segundosRestantes'],
        55,
      );
      game.setConnected('p3', true, t0.add(const Duration(seconds: 25)));
      expect(game.conectado('p3'), isTrue);
    });
  });

  test('valida quantidade de jogadores e ids', () {
    expect(
      () => StopGame(
        config: const StopConfig(),
        jogadores: const [StopJogador(id: 'p1', nome: 'Sozinho')],
        categorias: bancoFalso(),
        letras: letrasFalsas,
      ),
      throwsArgumentError,
    );
    expect(
      () => StopGame(
        config: const StopConfig(),
        jogadores: const [
          StopJogador(id: 'p1', nome: 'Ana'),
          StopJogador(id: 'p1', nome: 'Outra Ana'),
        ],
        categorias: bancoFalso(),
        letras: letrasFalsas,
      ),
      throwsArgumentError,
    );
  });

  group('personalização ampla e categorias da turma', () {
    test('config JSON ida e volta com escolhidas, turma e mistura', () {
      const config = StopConfig(
        rodadas: 7,
        segundosEscrita: 45,
        categoriasPorRodada: 8,
        tema: 'criativa',
        letrasDificeis: true,
        categoriasEscolhidasIds: ['animal', 'comida', 'animal', ' '],
        categoriasTurma: [
          StopCategoriaTurma(nome: 'Desculpa esfarrapada', autorId: 'p2'),
          StopCategoriaTurma(nome: 'desculpa  ESFARRAPADA'),
          StopCategoriaTurma(nome: 'x'),
          StopCategoriaTurma(nome: 'Superpoder inútil'),
        ],
        incluirCategoriasDoBanco: false,
      );
      final limpa = config.sanitized();
      expect(limpa.categoriasEscolhidasIds, ['animal', 'comida']);
      expect(limpa.categoriasTurma.map((c) => c.id), [
        'turma_desculpa_esfarrapada',
        'turma_superpoder_inutil',
      ]);
      final volta = StopConfig.fromJson(
        jsonDecode(jsonEncode(limpa.toJson())) as Map<String, Object?>,
      );
      expect(volta, limpa);
      expect(volta.letrasDificeis, isTrue);
      expect(volta.incluirCategoriasDoBanco, isFalse);
      // JSON antigo, sem os campos novos, continua lendo.
      final antiga = StopConfig.fromJson({'rodadas': 3});
      expect(antiga.categoriasTurma, isEmpty);
      expect(antiga.incluirCategoriasDoBanco, isTrue);
    });

    test('categoria da turma entra na rodada misturada às prontas', () {
      final game = jogo(
        config: const StopConfig(
          rodadas: 2,
          segundosEscrita: 60,
          categoriasPorRodada: 3,
          categoriasTurma: [
            StopCategoriaTurma(nome: 'Coisa que some em casa', autorId: 'p2'),
          ],
        ),
      );
      game.start(t0);
      // Vaga reservada: a da turma já vem na primeira rodada.
      final ids = game.categoriasRodada.map((c) => c.id).toList();
      expect(ids, contains('turma_coisa_que_some_em_casa'));
      expect(ids.where((id) => id.startsWith('cat')).length, 2);
      expect(game.categoriaDaTurma('turma_coisa_que_some_em_casa'), isTrue);
      final view = game.viewFor('p1', t0);
      final daTurma = (view['categorias'] as List).cast<Map>().singleWhere(
        (c) => c['daTurma'] == true,
      );
      expect(daTurma['autorId'], 'p2');
      expect(
        (view['categoriasDaPartida'] as List).length,
        game.categoriasDaPartida.length,
      );
      expect((view['categoriasTurma'] as List).length, 1);
    });

    test('escolhidas a dedo + turma são exatamente a lista', () {
      final game = jogo(
        config: const StopConfig(
          rodadas: 1,
          segundosEscrita: 60,
          categoriasPorRodada: 3,
          categoriasEscolhidasIds: ['cat1', 'cat2', 'nao_existe'],
          categoriasTurma: [StopCategoriaTurma(nome: 'Inventada')],
        ),
      );
      game.start(t0);
      expect(game.categoriasRodada.map((c) => c.id).toSet(), {
        'cat1',
        'cat2',
        'turma_inventada',
      });
    });

    test('só turma, sem banco; lista vazia não completa com o tema', () {
      final soTurma = jogo(
        config: const StopConfig(
          rodadas: 1,
          segundosEscrita: 60,
          categoriasPorRodada: 2,
          incluirCategoriasDoBanco: false,
          categoriasTurma: [
            StopCategoriaTurma(nome: 'Uma inventada'),
            StopCategoriaTurma(nome: 'Outra inventada'),
          ],
        ),
      );
      soTurma.start(t0);
      expect(
        soTurma.categoriasRodada.every((c) => soTurma.categoriaDaTurma(c.id)),
        isTrue,
      );
      // Lista montada vazia continua vazia (nada imposto): o pool
      // é vazio e o motor recusa a partida — a sala/solo seguram o
      // início até o anfitrião escolher categorias suficientes.
      const vazia = StopConfig(
        rodadas: 1,
        categoriasPorRodada: 2,
        incluirCategoriasDoBanco: false,
      );
      expect(stopPoolCategorias(vazia, injetadas: bancoFalso()), isEmpty);
      expect(() => jogo(config: vazia), throwsArgumentError);
    });

    test('sugestão de convidado espera o anfitrião e entra na próxima', () {
      final game = jogo(
        config: const StopConfig(
          rodadas: 2,
          segundosEscrita: 60,
          categoriasPorRodada: 3,
        ),
      );
      game.start(t0);
      expect(game.sugerirCategoria('p2', 'Superpoder inútil'), isTrue);
      expect(game.sugestoes.single.pendente, isTrue);
      // Repetida e inválida não entram; convidado não decide.
      expect(game.sugerirCategoria('p3', 'superpoder inutil'), isFalse);
      expect(game.sugerirCategoria('p3', 'x'), isFalse);
      expect(game.aprovarSugestao('p2', game.sugestoes.single.id), isFalse);
      expect(game.aprovarSugestao('p1', game.sugestoes.single.id), isTrue);
      // Rodada em andamento não muda; a próxima traz a aprovada.
      expect(
        game.categoriasRodada.map((c) => c.id),
        isNot(contains('turma_superpoder_inutil')),
      );
      expect(game.advance('p1', t0), isTrue);
      fecharValidacao(game, t0);
      expect(game.advance('p1', t0), isTrue);
      expect(game.rodada, 2);
      expect(
        game.categoriasRodada.map((c) => c.id),
        contains('turma_superpoder_inutil'),
      );
      // Sugestão do anfitrião entra direto; recusada pode voltar.
      expect(game.sugerirCategoria('p1', 'Nome de banda'), isTrue);
      expect(game.sugestoes.last.aprovada, isTrue);
      expect(game.sugerirCategoria('p2', 'Coisa proibida'), isTrue);
      expect(game.recusarSugestao('p1', game.sugestoes.last.id), isTrue);
      expect(game.sugerirCategoria('p2', 'Coisa proibida'), isTrue);
    });
  });
}
