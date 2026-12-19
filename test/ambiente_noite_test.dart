/// Ambiente da Noite (frente F): modelo puro (votação justa com
/// desempate pela semente, fila, configuração compartilhada,
/// placar/moedas, próximo passo, bots coerentes, JSON) e telas
/// (fluxo solo atravessando a noite, sem rolagem vertical).
///
/// Prints das fases: rode com `AMBIENTE_PRINTS=1` para gravar PNGs
/// em `~/workspace/mansao-dos-segredos-apk/prints-complete-nomes/`
/// com prefixo `ambiente-` (conferência visual da frente).
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/ambiente_noite.dart';
import 'package:mansao_dos_segredos/ui/ambiente_noite_screen.dart';
import 'package:mansao_dos_segredos/ui/brand.dart';
import 'package:material_ui/material_ui.dart';

JogadorAmbiente _eu() => JogadorAmbiente(
  id: 'eu',
  nome: 'Cainã',
  avatarId: 'raposa',
  corId: 'amarelo',
  estilo: 'v2|ac=coroa|ex=feliz|po=reto|fu=confete|mo=anel-ouro|an=pulo|pe=2|ca=castanho|ro=amarelo',
);

AmbienteNoite _solo({int semente = 42}) =>
    ambienteSolo(jogadorLocal: _eu(), semente: semente);

/// Leva o ambiente solo até a fila (eu voto nos 3 primeiros, bots
/// votam com a semente dada) e devolve o ambiente na fase fila.
AmbienteNoite _ateFila({int semente = 42, int sementeBots = 7}) {
  final a = _solo(semente: semente);
  expect(a.abrirCatalogo('eu').ok, isTrue);
  a.botsVotamJogos(math.Random(sementeBots));
  for (final jogo in ['ultima-palavra', 'stop', 'desenho']) {
    expect(a.votarJogo('eu', jogo).ok, isTrue);
  }
  expect(a.confirmarVotosJogos('eu').ok, isTrue);
  expect(a.fecharVotacaoJogos('eu').ok, isTrue);
  return a;
}

void main() {
  group('modelo: lobby e jogadores', () {
    test('solo nasce com anfitrião + 5 bots marcados e prontos', () {
      final a = _solo();
      expect(a.fase, FaseAmbiente.lobby);
      expect(a.jogadores, hasLength(6));
      expect(a.anfitriao!.id, 'eu');
      expect(a.jogadores.where((j) => j.ehBot), hasLength(5));
      expect(a.todosProntos, isTrue);
    });

    test('anfitrião que sai passa o comando ao próximo humano', () {
      final a = AmbienteNoite(anfitriao: _eu(), semente: 1);
      a.adicionarJogador(JogadorAmbiente(id: 'ana', nome: 'Ana'));
      a.adicionarJogador(perfisBotAmbiente.first.criarJogador());
      expect(a.removerJogador('eu').ok, isTrue);
      expect(a.anfitriao!.id, 'ana');
    });

    test('personagem atualiza e duplicado é recusado com motivo', () {
      final a = _solo();
      expect(
        a.atualizarPersonagem('eu', nome: 'Cainã L.', avatarId: 'gato').ok,
        isTrue,
      );
      expect(a.jogadorPorId('eu')!.nome, 'Cainã L.');
      final dup = a.adicionarJogador(JogadorAmbiente(id: 'eu', nome: 'X'));
      expect(dup.ok, isFalse);
      expect(dup.motivo, isNotEmpty);
    });
  });

  group('modelo: votação de jogos e fila', () {
    test('cada um vota em N, confirma trava e a fila é a mais votada', () {
      final a = _ateFila();
      expect(a.fase, FaseAmbiente.fila);
      expect(a.fila, hasLength(3));
      // Contagem transparente soma todos os votos confirmados.
      final total = a.contagemJogos.values.fold(0, (s, v) => s + v);
      expect(total, 6 * 3);
      // A fila respeita a ordem dos votos.
      for (var i = 0; i + 1 < a.fila.length; i++) {
        expect(
          a.contagemJogos[a.fila[i]]!,
          greaterThanOrEqualTo(a.contagemJogos[a.fila[i + 1]]!),
        );
      }
      // Quem ficou fora não tem mais votos que quem entrou.
      final menorDentro = a.fila
          .map((id) => a.contagemJogos[id]!)
          .reduce(math.min);
      for (final jogo in catalogoAmbiente) {
        if (!a.fila.contains(jogo.id)) {
          expect(a.contagemJogos[jogo.id]!, lessThanOrEqualTo(menorDentro));
        }
      }
    });

    test('limite de escolhas e voto travado após confirmar', () {
      final a = _solo();
      a.abrirCatalogo('eu');
      a.votarJogo('eu', 'stop');
      a.votarJogo('eu', 'desenho');
      a.votarJogo('eu', 'mimica');
      final quarto = a.votarJogo('eu', 'impostor');
      expect(quarto.ok, isFalse);
      // Tirar uma libera a troca.
      expect(a.votarJogo('eu', 'mimica').ok, isTrue);
      expect(a.votarJogo('eu', 'impostor').ok, isTrue);
      expect(a.confirmarVotosJogos('eu').ok, isTrue);
      expect(a.votarJogo('eu', 'stop').ok, isFalse);
    });

    test('confirmar com menos escolhas é recusado', () {
      final a = _solo();
      a.abrirCatalogo('eu');
      a.votarJogo('eu', 'stop');
      final r = a.confirmarVotosJogos('eu');
      expect(r.ok, isFalse);
      expect(r.motivo, contains('faltam'));
    });

    test('só o anfitrião abre/fecha; fechar sem votos é recusado', () {
      final a = _solo();
      expect(a.abrirCatalogo('bot-luna').ok, isFalse);
      a.abrirCatalogo('eu');
      expect(a.fecharVotacaoJogos('eu').ok, isFalse);
      expect(a.fecharVotacaoJogos('bot-luna').ok, isFalse);
    });

    test('desempate é determinístico pela semente e justo', () {
      // Empate total: ninguém vota diferente — todos escolhem os
      // mesmos 3; os outros 3 empatam em 0. A seleção entre
      // empatados muda com a semente (não é ordem fixa do catálogo)
      // e é idêntica para a mesma semente em qualquer aparelho.
      List<String> filaComSemente(int semente) {
        final a = _solo(semente: semente);
        a.abrirCatalogo('eu', votos: 3, naFila: 4);
        for (final jogador in a.jogadores) {
          a.urnaJogos!.definirVotos(jogador.id, ['stop', 'desenho', 'mimica']);
          a.urnaJogos!.confirmar(jogador.id);
        }
        a.fecharVotacaoJogos('eu');
        return a.fila;
      }

      expect(filaComSemente(42), filaComSemente(42));
      final quartos = {
        for (var semente = 1; semente <= 30; semente++)
          filaComSemente(semente).last,
      };
      // O 4º lugar (empate em 0) gira entre os empatados conforme a
      // semente — ninguém ganha sempre.
      expect(quartos.length, greaterThan(1));
      expect(
        quartos.difference({'ultima-palavra', 'impostor', 'quem-sou-eu'}),
        isEmpty,
      );
    });

    test('contagem ao vivo inclui quem ainda não confirmou', () {
      final a = _solo();
      a.abrirCatalogo('eu');
      a.votarJogo('eu', 'stop');
      expect(a.urnaJogos!.contagem()['stop'], 1);
      expect(a.urnaJogos!.contagem(apenasConfirmados: true)['stop'], 0);
      expect(a.votacaoJogosCompleta, isFalse);
      expect(a.urnaJogos!.quemFalta(a.votantes.map((j) => j.id)), hasLength(6));
    });
  });

  group('modelo: configuração compartilhada', () {
    test('geral é do anfitrião; itens entram os mais votados', () {
      final a = _ateFila();
      // Força o STOP na frente para o exemplo das categorias.
      a.fila = ['stop', ...a.fila.where((id) => id != 'stop')];
      expect(a.iniciarConfiguracao('eu').ok, isTrue);
      expect(a.jogoAtualId, 'stop');
      expect(a.quantidadeItens, 8);
      expect(a.itensConfig, hasLength(14));

      expect(
        a
            .definirConfiguracaoGeral(
              'bot-luna',
              const ConfiguracaoGeralAmbiente(rodadas: 9),
            )
            .ok,
        isFalse,
      );
      expect(
        a
            .definirConfiguracaoGeral(
              'eu',
              const ConfiguracaoGeralAmbiente(rodadas: 7, tempoSegundos: 90),
            )
            .ok,
        isTrue,
      );
      expect(a.configuracaoAtual.rodadas, 7);

      a.botsVotamItens(math.Random(11));
      final minhas = a.itensConfig.take(8).map((i) => i.id).toList();
      for (final item in minhas) {
        expect(a.votarItem('eu', item).ok, isTrue);
      }
      expect(a.confirmarVotosItens('eu').ok, isTrue);
      expect(a.votacaoItensCompleta, isTrue);
      expect(a.fecharVotacaoItens('eu').ok, isTrue);
      expect(a.itensSelecionados, hasLength(8));
      final total = a.contagemItens.values.fold(0, (s, v) => s + v);
      expect(total, 6 * 8);
      final menorDentro = a.itensSelecionados
          .map((id) => a.contagemItens[id]!)
          .reduce(math.min);
      for (final item in a.itensConfig) {
        if (!a.itensSelecionados.contains(item.id)) {
          expect(a.contagemItens[item.id]!, lessThanOrEqualTo(menorDentro));
        }
      }
    });

    test('anfitrião muda a quantidade e a urna reabre zerada', () {
      final a = _ateFila();
      a.fila = ['stop'];
      a.iniciarConfiguracao('eu');
      a.votarItem('eu', 'nome');
      expect(a.definirQuantidadeItens('eu', 6).ok, isTrue);
      expect(a.quantidadeItens, 6);
      expect(a.urnaItens!.votosPorPessoa, 6);
      expect(a.urnaItens!.votosDe('eu'), isEmpty);
      expect(a.definirQuantidadeItens('bot-rafa', 4).ok, isFalse);
    });

    test('começar exige itens fechados', () {
      final a = _ateFila();
      a.iniciarConfiguracao('eu');
      expect(a.comecarJogo('eu').ok, isFalse);
    });
  });

  group('modelo: placar, moedas e próximo passo', () {
    AmbienteNoite ateEntreJogos() {
      final a = _ateFila();
      a.iniciarConfiguracao('eu');
      a.botsVotamItens(math.Random(3));
      for (final item in a.itensConfig.take(a.quantidadeItens)) {
        a.votarItem('eu', item.id);
      }
      a.confirmarVotosItens('eu');
      a.fecharVotacaoItens('eu');
      a.comecarJogo('eu');
      final pontos = {
        'eu': 300,
        for (final bot in a.jogadores.where((j) => j.ehBot)) bot.id: 100,
      };
      expect(a.registrarResultadoJogo(pontos).ok, isTrue);
      return a;
    }

    test('resultado acumula placar, moedas e volta ao ambiente', () {
      final a = ateEntreJogos();
      expect(a.fase, FaseAmbiente.entreJogos);
      expect(a.historico, hasLength(1));
      expect(a.pontosNoite['eu'], 300);
      expect(a.vitoriasNoite['eu'], 1);
      expect(a.jogadorPorId('eu')!.moedasNoite, moedasPorColocacao(1));
      // Bots empatados em 2º ganham moedas de 2º.
      expect(a.jogadorPorId('bot-luna')!.moedasNoite, moedasPorColocacao(2));
      expect(a.placarNoite.first.id, 'eu');
      expect(a.fila, hasLength(2));
      expect(a.urnaProximo, isNotNull);
    });

    test('revanche votada devolve o jogo para a frente da fila', () {
      final a = ateEntreJogos();
      final ultimo = a.ultimoJogoId!;
      for (final jogador in a.jogadores) {
        a.votarProximo(jogador.id, ProximoPassoAmbiente.revanche);
        a.confirmarVotoProximo(jogador.id);
      }
      expect(a.fecharVotacaoProximo('eu').ok, isTrue);
      expect(a.passoVencedor, ProximoPassoAmbiente.revanche);
      expect(a.fase, FaseAmbiente.fila);
      expect(a.fila.first, ultimo);
    });

    test('outro jogo votado entra na frente; encerrar vai ao fim', () {
      final a = ateEntreJogos();
      final fora = catalogoAmbiente
          .map((j) => j.id)
          .firstWhere((id) => !a.fila.contains(id) && id != a.ultimoJogoId);
      for (final jogador in a.jogadores) {
        a.votarProximo(jogador.id, ProximoPassoAmbiente.jogoEspecifico(fora));
        a.confirmarVotoProximo(jogador.id);
      }
      a.fecharVotacaoProximo('eu');
      expect(a.fila.first, fora);

      final b = ateEntreJogos();
      for (final jogador in b.jogadores) {
        b.votarProximo(jogador.id, ProximoPassoAmbiente.encerrar);
        b.confirmarVotoProximo(jogador.id);
      }
      b.fecharVotacaoProximo('eu');
      expect(b.fase, FaseAmbiente.fim);
      expect(b.placarNoite.first.id, 'eu');
    });

    test('voto do próximo passo troca antes de confirmar', () {
      final a = ateEntreJogos();
      a.votarProximo('eu', ProximoPassoAmbiente.revanche);
      a.votarProximo('eu', ProximoPassoAmbiente.encerrar);
      expect(a.urnaProximo!.votosDe('eu'), {ProximoPassoAmbiente.encerrar});
    });

    test('nova noite zera placar e mantém a turma', () {
      final a = ateEntreJogos();
      a.encerrarNoite('eu');
      expect(a.novaNoite('eu').ok, isTrue);
      expect(a.fase, FaseAmbiente.lobby);
      expect(a.historico, isEmpty);
      expect(a.jogadores, hasLength(6));
      expect(a.jogadorPorId('eu')!.moedasNoite, 0);
    });
  });

  group('modelo: bots coerentes', () {
    test('bot competitivo puxa STOP; engraçada puxa REMATE', () {
      var stopDoRafa = 0;
      var remateDaLuna = 0;
      for (var semente = 0; semente < 80; semente++) {
        final a = _solo(semente: semente);
        a.abrirCatalogo('eu');
        a.botsVotamJogos(math.Random(semente));
        if (a.urnaJogos!.votosDe('bot-rafa').contains('stop')) stopDoRafa++;
        if (a.urnaJogos!.votosDe('bot-luna').contains('ultima-palavra')) {
          remateDaLuna++;
        }
        expect(a.urnaJogos!.confirmou('bot-rafa'), isTrue);
      }
      // Aleatório daria ~40/80 (3 de 6 jogos); favorito passa de 70%.
      expect(stopDoRafa, greaterThan(56));
      expect(remateDaLuna, greaterThan(56));
    });

    test('bots não votam encerrar com a fila cheia', () {
      var encerramentos = 0;
      for (var semente = 0; semente < 40; semente++) {
        final a = _ateFila(sementeBots: semente);
        a.iniciarConfiguracao('eu');
        a.botsVotamItens(math.Random(semente));
        for (final item in a.itensConfig.take(a.quantidadeItens)) {
          a.votarItem('eu', item.id);
        }
        a.confirmarVotosItens('eu');
        a.fecharVotacaoItens('eu');
        a.comecarJogo('eu');
        a.registrarResultadoJogo({for (final j in a.jogadores) j.id: 100});
        a.botsVotamProximo(math.Random(semente + 100));
        for (final bot in a.jogadores.where((j) => j.ehBot)) {
          if (a.urnaProximo!
              .votosDe(bot.id)
              .contains(ProximoPassoAmbiente.encerrar)) {
            encerramentos++;
          }
        }
      }
      expect(encerramentos, lessThan(10));
    });
  });

  group('modelo: JSON da sala', () {
    test('ida e volta preserva fase, votos, fila e placar', () {
      final a = _ateFila();
      a.iniciarConfiguracao('eu');
      a.botsVotamItens(math.Random(5));
      a.votarItem('eu', a.itensConfig.first.id);
      final json = jsonDecode(jsonEncode(a.toJson()));
      final b = AmbienteNoite.fromJson(json)!;
      expect(b.fase, FaseAmbiente.configuracao);
      expect(b.semente, a.semente);
      expect(b.fila, a.fila);
      expect(b.jogadores, hasLength(6));
      expect(b.anfitriao!.id, 'eu');
      expect(
        b.urnaItens!.votosDe('bot-luna'),
        a.urnaItens!.votosDe('bot-luna'),
      );
      expect(b.contagemJogos, a.contagemJogos);
      // Mesmo estado + mesma semente = mesma seleção em outro aparelho.
      expect(
        b.urnaItens!.selecionadas(
          b.quantidadeItens,
          semente: b.semente,
          rodada: b.rodadaVotacao,
        ),
        a.urnaItens!.selecionadas(
          a.quantidadeItens,
          semente: a.semente,
          rodada: a.rodadaVotacao,
        ),
      );
    });

    test('lixo não quebra: sem jogadores válidos devolve null', () {
      expect(AmbienteNoite.fromJson(null), isNull);
      expect(AmbienteNoite.fromJson('oi'), isNull);
      expect(AmbienteNoite.fromJson({'jogadores': []}), isNull);
      final parcial = AmbienteNoite.fromJson({
        'jogadores': [
          {'id': 'eu', 'nome': 'Cainã'},
          'lixo',
        ],
        'fase': 'fase-que-nao-existe',
      });
      expect(parcial, isNotNull);
      expect(parcial!.fase, FaseAmbiente.lobby);
    });
  });

  // --- Telas --------------------------------------------------------

  final chavePrint = GlobalKey();

  Widget app(AmbienteNoite ambiente, {IniciarJogoAmbiente? onIniciarJogo}) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: turmoraTheme(),
      home: RepaintBoundary(
        key: chavePrint,
        child: AmbienteNoiteScreen(
          ambiente: ambiente,
          jogadorLocalId: 'eu',
          sementeBots: 7,
          onMontarPersonagem: () {},
          onIniciarJogo: onIniciarJogo,
        ),
      ),
    );
  }

  void tamanho(WidgetTester tester, [Size size = const Size(390, 844)]) {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
  }

  Future<void> printDaTela(WidgetTester tester, String nome) async {
    if (Platform.environment['AMBIENTE_PRINTS'] != '1') return;
    final boundary =
        chavePrint.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final imagem = await boundary.toImage(pixelRatio: 2);
      final bytes = await imagem.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory(
        '${Platform.environment['HOME']}/workspace/'
        'mansao-dos-segredos-apk/prints-complete-nomes',
      );
      await dir.create(recursive: true);
      await File('${dir.path}/ambiente-$nome.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
    });
  }

  Future<void> assentar(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  void semRolagem(WidgetTester tester) {
    expect(find.byType(Scrollable), findsNothing);
    expect(tester.takeException(), isNull);
  }

  testWidgets('lobby vivo: turma, bots marcados e abrir catálogo', (
    tester,
  ) async {
    tamanho(tester);
    final a = _solo();
    await tester.pumpWidget(app(a));
    await assentar(tester);
    expect(find.text('AMBIENTE DA NOITE'), findsOneWidget);
    expect(find.text('Cainã (você)'), findsOneWidget);
    expect(find.text('bot'), findsNWidgets(5));
    expect(find.text('anfitrião'), findsOneWidget);
    expect(find.text('Montar meu personagem'), findsOneWidget);
    semRolagem(tester);
    await printDaTela(tester, '01-lobby');

    await tester.tap(find.text('Abrir o catálogo de jogos'));
    await tester.pump(const Duration(milliseconds: 900)); // bots votam
    await assentar(tester);
    expect(find.text('QUAIS JOGOS HOJE?'), findsOneWidget);
    expect(find.text('REMATE'), findsOneWidget);
    expect(find.textContaining('votos'), findsWidgets);
    semRolagem(tester);
    await printDaTela(tester, '02-catalogo');
  });

  testWidgets('catálogo deitado cabe sem rolagem', (tester) async {
    tamanho(tester, const Size(844, 390));
    final a = _solo();
    a.abrirCatalogo('eu');
    a.botsVotamJogos(math.Random(7));
    await tester.pumpWidget(app(a));
    await assentar(tester);
    expect(find.text('REMATE'), findsOneWidget);
    semRolagem(tester);
    await printDaTela(tester, '10-catalogo-deitado');
  });

  testWidgets('fluxo solo: vota, fila, configura, joga e volta', (
    tester,
  ) async {
    tamanho(tester);
    final a = _solo();
    await tester.pumpWidget(app(a));
    await assentar(tester);

    // Catálogo: escolho os 3 primeiros jogos navegando pelas páginas.
    await tester.tap(find.text('Abrir o catálogo de jogos'));
    await tester.pump(const Duration(milliseconds: 900));
    for (var pagina = 0; pagina < 3; pagina++) {
      await tester.tap(find.text('Quero jogar'));
      await tester.pump(const Duration(milliseconds: 250));
      if (pagina < 2) {
        await tester.tap(find.bySemanticsLabel('Próximo jogo'));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }
    await tester.tap(find.text('Confirmar meus 3 jogos'));
    await assentar(tester);
    await tester.tap(find.text('Fechar e montar a fila'));
    await assentar(tester);
    expect(find.text('RESULTADO DA VOTAÇÃO'), findsOneWidget);
    semRolagem(tester);
    await printDaTela(tester, '03-resultado-jogos');

    await tester.tap(find.text('Ver a fila da noite'));
    await assentar(tester);
    expect(find.text('FILA DA NOITE'), findsOneWidget);
    expect(a.fila, hasLength(3));
    semRolagem(tester);
    await printDaTela(tester, '04-fila');

    // Configuração compartilhada do primeiro jogo da fila.
    final primeiro = jogoCatalogoPorId(a.fila.first)!;
    await tester.tap(find.text('Configurar o ${primeiro.nome}'));
    await assentar(tester);
    expect(find.text('CONFIGURAR O ${primeiro.nome}'), findsOneWidget);
    semRolagem(tester);
    await printDaTela(tester, '05-config-geral');

    final rotuloItens = rotuloItensConfig(primeiro.id);
    await tester.tap(find.text('Votar nos $rotuloItens'));
    await tester.pump(const Duration(milliseconds: 900)); // bots votam
    await assentar(tester);
    // Escolho os primeiros itens (paginando se precisar).
    var escolhidos = 0;
    while (escolhidos < a.quantidadeItens) {
      final item = a.itensConfig[escolhidos];
      final achado = find.text(item.rotulo);
      if (achado.evaluate().isEmpty) {
        await tester.tap(find.bySemanticsLabel('Próxima página'));
        await tester.pump(const Duration(milliseconds: 250));
        continue;
      }
      await tester.tap(achado);
      await tester.pump(const Duration(milliseconds: 200));
      escolhidos++;
    }
    semRolagem(tester);
    await printDaTela(tester, '06-votacao-itens');

    await tester.tap(
      find.text('Confirmar meus ${a.quantidadeItens} $rotuloItens'),
    );
    await assentar(tester);
    await tester.tap(find.text('Fechar e ver o resultado'));
    await assentar(tester);
    expect(a.itensSelecionados, hasLength(a.quantidadeItens));
    semRolagem(tester);
    await printDaTela(tester, '07-resultado-itens');

    // Começa (sem integração: simula o fim) e volta ao ambiente.
    await tester.tap(find.text('Começar o ${primeiro.nome}'));
    await assentar(tester);
    expect(find.text('${primeiro.nome} ACONTECENDO'), findsOneWidget);
    await printDaTela(tester, '08-jogando');
    await tester.tap(find.text('Simular o fim da partida'));
    await tester.pump(const Duration(milliseconds: 900)); // bots votam
    await assentar(tester);
    expect(find.text('DE VOLTA AO AMBIENTE'), findsOneWidget);
    expect(find.textContaining('votos'), findsWidgets);
    semRolagem(tester);
    await printDaTela(tester, '09-entre-jogos');

    // Voto no próximo da fila e fecho: volta para a fila.
    await tester.tap(find.textContaining('Próximo da fila'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Confirmar meu voto'));
    await assentar(tester);
    await tester.tap(find.text('Fechar e seguir a turma'));
    await assentar(tester);
    expect(a.historico, hasLength(1));
    expect(a.fase == FaseAmbiente.fila || a.fase == FaseAmbiente.fim, isTrue);
    semRolagem(tester);
  });

  testWidgets('configuração do STOP: 8 categorias votadas', (tester) async {
    tamanho(tester);
    final a = _ateFila();
    a.fila = ['stop', ...a.fila.where((id) => id != 'stop')];
    a.iniciarConfiguracao('eu');
    await tester.pumpWidget(app(a));
    await assentar(tester);
    expect(find.text('CONFIGURAR O STOP'), findsOneWidget);
    expect(find.text('Quantos categorias entram'), findsOneWidget);
    await tester.tap(find.text('Votar nos categorias'));
    await tester.pump(const Duration(milliseconds: 900));
    await assentar(tester);
    expect(find.text('VOTE NOS CATEGORIAS'), findsOneWidget);
    expect(find.text('Nome de pessoa'), findsOneWidget);
    semRolagem(tester);
    await printDaTela(tester, '06b-categorias-stop');
  });

  testWidgets('fim da noite: pódio com moedas', (tester) async {
    tamanho(tester);
    final a = _ateFila();
    // Joga os 3 da fila direto pelo modelo.
    for (var jogo = 0; jogo < 3; jogo++) {
      a.iniciarConfiguracao('eu');
      a.botsVotamItens(math.Random(jogo));
      for (final item in a.itensConfig.take(a.quantidadeItens)) {
        a.votarItem('eu', item.id);
      }
      a.confirmarVotosItens('eu');
      a.fecharVotacaoItens('eu');
      a.comecarJogo('eu');
      a.registrarResultadoJogo({
        'eu': 400 - jogo * 50,
        for (final bot in a.jogadores.where((j) => j.ehBot))
          bot.id: 100 + jogo * 40,
      });
      if (jogo < 2) {
        for (final jogador in a.jogadores) {
          a.votarProximo(jogador.id, ProximoPassoAmbiente.proximoDaFila);
          a.confirmarVotoProximo(jogador.id);
        }
        a.fecharVotacaoProximo('eu');
      }
    }
    a.encerrarNoite('eu');
    await tester.pumpWidget(app(a));
    await assentar(tester);
    expect(find.text('FIM DA NOITE'), findsOneWidget);
    expect(find.text('1º'), findsOneWidget);
    expect(find.textContaining('moedas'), findsWidgets);
    semRolagem(tester);
    await printDaTela(tester, '11-fim-podio');
  });

  testWidgets('integração: onIniciarJogo devolve pontos e volta', (
    tester,
  ) async {
    tamanho(tester);
    final a = _ateFila();
    a.iniciarConfiguracao('eu');
    a.botsVotamItens(math.Random(9));
    for (final item in a.itensConfig.take(a.quantidadeItens)) {
      a.votarItem('eu', item.id);
    }
    a.confirmarVotosItens('eu');
    a.fecharVotacaoItens('eu');
    String? jogoAberto;
    List<String>? itensRecebidos;
    await tester.pumpWidget(
      app(
        a,
        onIniciarJogo: (jogoId, geral, itens) async {
          jogoAberto = jogoId;
          itensRecebidos = itens;
          return {for (final j in a.jogadores) j.id: j.id == 'eu' ? 500 : 200};
        },
      ),
    );
    // A tela abre na etapa geral; avanço até começar.
    await assentar(tester);
    final rotuloItens = rotuloItensConfig(a.jogoAtualId!);
    await tester.tap(find.text('Votar nos $rotuloItens'));
    await tester.pump(const Duration(milliseconds: 900));
    await assentar(tester);
    // Já confirmei pelo modelo: fecho e começo.
    await tester.tap(find.text('Fechar e ver o resultado'));
    await assentar(tester);
    final nome = jogoCatalogoPorId(a.jogoAtualId!)!.nome;
    await tester.tap(find.text('Começar o $nome'));
    await tester.pump(const Duration(milliseconds: 900));
    await assentar(tester);
    expect(jogoAberto, a.historico.single.jogoId);
    expect(itensRecebidos, a.historico.single.itensSelecionados);
    expect(find.text('DE VOLTA AO AMBIENTE'), findsOneWidget);
    expect(a.pontosNoite['eu'], 500);
  });
}
