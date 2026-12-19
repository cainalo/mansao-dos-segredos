/// Testes da progressão (frente D): missões do dia, sequência com
/// tolerância, títulos e persistência.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mansao_dos_segredos/game/missoes_progressao.dart';
import 'package:mansao_dos_segredos/game/ranking_loja.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  /// Primeira data a partir de 2026-01-01 cujas missões incluem
  /// [missaoId] (o sorteio é determinístico, então a busca é estável).
  DateTime dataComMissao(String missaoId) {
    for (var i = 0; i < 365; i++) {
      final data = DateTime(2026, 1, 1, 20).add(Duration(days: i));
      if (missoesParaData(data).any((missao) => missao.id == missaoId)) {
        return data;
      }
    }
    fail('nenhuma data de 2026 tem a missão $missaoId');
  }

  group('sorteio das missões', () {
    test('3 por dia, uma de cada dificuldade, determinístico', () {
      final data = DateTime(2026, 12, 19, 9);
      final missoes = missoesParaData(data);
      expect(missoes.length, 3);
      expect(missoes.map((missao) => missao.dificuldade), [
        DificuldadeMissao.facil,
        DificuldadeMissao.media,
        DificuldadeMissao.desafio,
      ]);
      // Mesma data, mesmas missões — em qualquer hora do dia.
      expect(
        missoesParaData(DateTime(2026, 12, 19, 23, 59)).map((m) => m.id),
        missoes.map((m) => m.id),
      );
      // Sem tipo repetido no mesmo dia.
      expect(missoes.map((m) => m.tipo).toSet().length, 3);
      // Recompensa do dia inteiro na faixa combinada (~80 moedas).
      final total = missoes.fold(0, (soma, m) => soma + m.recompensaMoedas);
      expect(total, 80);
    });

    test('o sorteio varia ao longo dos dias', () {
      final combinacoes = <String>{};
      for (var i = 0; i < 60; i++) {
        final data = DateTime(2026, 1, 1).add(Duration(days: i));
        combinacoes.add(missoesParaData(data).map((m) => m.id).join(','));
      }
      expect(combinacoes.length, greaterThan(20));
    });
  });

  group('missões e resgate', () {
    test('progresso anda com a partida e resgate paga uma vez só', () async {
      final hoje = dataComMissao('jogar-1');
      final store = ProgressaoStore.memoria(relogio: () => hoje);
      final missao = store.missoesDeHoje().firstWhere(
        (item) => item.missao.id == 'jogar-1',
      );
      expect(missao.progresso, 0);
      expect(missao.concluida, isFalse);
      expect(await store.resgatar('jogar-1'), 0); // ainda não concluiu

      final registro = await store.registrarPartida(
        jogoId: 'stop',
        venceu: false,
        colocacao: 4,
      );
      expect(store.progresso('jogar-1'), 1);
      expect(
        registro.missoesConcluidasAgora.map((item) => item.missao.id),
        contains('jogar-1'),
      );
      expect(registro.moedasResgataveis, greaterThanOrEqualTo(15));

      expect(await store.resgatar('jogar-1'), 15);
      expect(await store.resgatar('jogar-1'), 0); // não paga duas vezes
      expect(store.missoesResgatadasTotais, 1);
      expect(
        store
            .missoesDeHoje()
            .firstWhere((item) => item.missao.id == 'jogar-1')
            .resgatada,
        isTrue,
      );
    });

    test('vencer todos os jogos conclui as 3 missões do dia', () async {
      final hoje = DateTime(2026, 12, 19, 20);
      final store = ProgressaoStore.memoria(relogio: () => hoje);
      for (final jogoId in jogosProgressao) {
        await store.registrarPartida(
          jogoId: jogoId,
          venceu: true,
          colocacao: 1,
          pontos: 100,
          usouRespostaPronta: false,
          respostasSemPronta: 6,
          solo: jogoId == 'stop',
          emSala: jogoId != 'stop',
        );
      }
      final missoes = store.missoesDeHoje();
      expect(
        missoes.every((item) => item.concluida),
        isTrue,
        reason: missoes.map((i) => '${i.missao.id} ${i.progresso}').join(),
      );
      // Progresso nunca passa da meta na exibição.
      for (final item in missoes) {
        expect(item.progresso, lessThanOrEqualTo(item.missao.meta));
        expect(item.fracao, 1);
      }
      expect(store.moedasResgataveis(), 80);
      expect(await store.resgatarTodas(), 80);
      expect(await store.resgatarTodas(), 0);
      expect(store.missoesConcluidasTotais, 3);
    });

    test('moedas do resgate creditam no saldo do ranking_loja', () async {
      final hoje = dataComMissao('jogar-1');
      final progressao = ProgressaoStore.memoria(relogio: () => hoje);
      await progressao.registrarPartida(jogoId: 'stop', venceu: true);

      // Fluxo documentado no cabeçalho: resgatar devolve, integração soma.
      final moedas = await progressao.resgatar('jogar-1');
      final ranking = RankingLojaStore.memoria(comBotsIniciais: false);
      ranking.garantirPerfil('Cainã').moedas += moedas;
      await ranking.salvar();

      expect(moedas, 15);
      expect(ranking.perfil('Cainã')!.moedas, 15);
    });

    test('missão sem pronta só anda quando o jogo informa', () async {
      final hoje = dataComMissao('sem-pronta-1');
      final store = ProgressaoStore.memoria(relogio: () => hoje);

      // Jogo que não sabe (null) e partida com pronta: não anda.
      await store.registrarPartida(jogoId: 'stop', venceu: true);
      await store.registrarPartida(
        jogoId: 'complete-frase',
        venceu: false,
        usouRespostaPronta: true,
      );
      expect(store.progresso('sem-pronta-1'), 0);

      await store.registrarPartida(
        jogoId: 'complete-frase',
        venceu: false,
        usouRespostaPronta: false,
        respostasSemPronta: 2,
      );
      expect(store.progresso('sem-pronta-1'), 1);
      expect(store.partidasSemProntaTotais, 1);
      expect(store.respostasSemProntaTotais, 2);
    });

    test('jogoId vazio é erro de integração, não conta partida', () async {
      final store = ProgressaoStore.memoria();
      await expectLater(
        store.registrarPartida(jogoId: '  ', venceu: true),
        throwsArgumentError,
      );
      expect(store.partidasTotais, 0);
    });
  });

  group('virada de dia', () {
    test('contadores zeram, resgatada libera e não resgatada expira', () async {
      var agora = dataComMissao('jogar-1');
      final store = ProgressaoStore.memoria(relogio: () => agora);
      await store.registrarPartida(jogoId: 'stop', venceu: true);
      expect(store.moedasResgataveis(), greaterThan(0));

      // Não resgatou: no dia seguinte expirou, sem punição nem saldo.
      agora = agora.add(const Duration(days: 1));
      expect(
        store.missoesDeHoje().every((item) => item.progresso == 0),
        isTrue,
      );
      expect(store.moedasResgataveis(), 0);
      expect(await store.resgatarTodas(), 0);
      // Totais da vida e sequência não zeram na virada.
      expect(store.partidasTotais, 1);
      expect(store.sequenciaAtual(), 1);
    });
  });

  group('sequência de dias', () {
    test(
      'soma em dias seguidos, tolera pular um e zera pulando dois',
      () async {
        var agora = DateTime(2026, 12, 14, 20); // segunda
        final store = ProgressaoStore.memoria(relogio: () => agora);
        Future<void> jogar() =>
            store.registrarPartida(jogoId: 'stop', venceu: false);

        await jogar();
        expect(store.sequenciaAtual(), 1);
        await jogar(); // mesmo dia não soma
        expect(store.sequenciaAtual(), 1);
        expect(store.diasJogados, 1);

        agora = DateTime(2026, 12, 15, 9);
        expect(store.sequenciaEmRisco(), isTrue); // ainda não jogou hoje
        expect(store.usandoTolerancia(), isFalse);
        await jogar();
        expect(store.sequenciaAtual(), 2);

        // Pula o dia 16; no 17 está na tolerância e a sequência vive.
        agora = DateTime(2026, 12, 17, 20);
        expect(store.sequenciaAtual(), 2);
        expect(store.usandoTolerancia(), isTrue);
        await jogar(); // continua de onde estava (+1, dia pulado não soma)
        expect(store.sequenciaAtual(), 3);
        expect(store.sequenciaRecorde, 3);

        // Pula 18 e 19: no 20 a sequência já zerou; recorde fica.
        agora = DateTime(2026, 12, 20, 20);
        expect(store.sequenciaAtual(), 0);
        expect(store.sequenciaEmRisco(), isFalse);
        await jogar();
        expect(store.sequenciaAtual(), 1);
        expect(store.sequenciaRecorde, 3);
        expect(store.diasJogados, 4);
      },
    );

    test('relógio voltando não apaga o dia nem a sequência', () async {
      var agora = DateTime(2026, 12, 19, 20);
      final store = ProgressaoStore.memoria(relogio: () => agora);
      await store.registrarPartida(jogoId: 'stop', venceu: true);
      final progressoAntes = store.missoesDeHoje();

      agora = DateTime(2026, 12, 18, 20); // um dia para trás
      expect(store.sequenciaAtual(), 1);
      // Missões continuam as do dia guardado, com o progresso dele.
      expect(
        store.missoesDeHoje().map((item) => item.missao.id),
        progressoAntes.map((item) => item.missao.id),
      );
    });
  });

  group('títulos', () {
    test(
      'primeira partida/vitória desbloqueia e equipar respeita trava',
      () async {
        final store = ProgressaoStore.memoria(
          relogio: () => DateTime(2026, 12, 19, 20),
        );
        expect(store.titulosDesbloqueados, isEmpty);
        expect(store.tituloEquipado, isNull);
        expect(await store.equiparTitulo('rei-do-remate'), isFalse);
        expect(await store.equiparTitulo('nao-existe'), isFalse);

        final registro = await store.registrarPartida(
          jogoId: 'stop',
          venceu: true,
        );
        expect(
          registro.titulosNovos.map((titulo) => titulo.id),
          containsAll(['estreante', 'pe-quente']),
        );
        // Desbloquear não equipa sozinho: o jogador escolhe.
        expect(store.tituloEquipado, isNull);

        expect(await store.equiparTitulo('pe-quente'), isTrue);
        expect(store.tituloEquipado!.nome, 'Pé Quente');
        await store.desequiparTitulo();
        expect(store.tituloEquipado, isNull);
      },
    );

    test('títulos por jogo: Dono do STOP e Caçador de Farsante', () async {
      final store = ProgressaoStore.memoria(
        relogio: () => DateTime(2026, 12, 19, 20),
      );
      for (var i = 0; i < 3; i++) {
        await store.registrarPartida(jogoId: 'stop', venceu: true);
        await store.registrarPartida(jogoId: 'impostor', venceu: true);
      }
      final nomes = store.titulosDesbloqueados.map((t) => t.nome);
      expect(nomes, contains('Dono do STOP'));
      expect(nomes, contains('Caçador de Farsante'));
      // 2 jogos diferentes ainda não é Turista dos Jogos (pede 4).
      expect(nomes, isNot(contains('Turista dos Jogos')));
    });

    test('catálogo tem lista criativa e ids únicos', () {
      expect(catalogoTitulos.length, greaterThanOrEqualTo(20));
      expect(
        catalogoTitulos.map((titulo) => titulo.id).toSet().length,
        catalogoTitulos.length,
      );
      for (final titulo in catalogoTitulos) {
        expect(titulo.nome, isNotEmpty);
        expect(titulo.descricao, isNotEmpty);
      }
    });
  });

  group('persistência', () {
    test('salva e recarrega missões, sequência, títulos e equipado', () async {
      final hoje = dataComMissao('jogar-1');
      final store = ProgressaoStore.memoria(relogio: () => hoje);
      await store.registrarPartida(jogoId: 'stop', venceu: true, pontos: 90);
      await store.resgatar('jogar-1');
      await store.equiparTitulo('pe-quente');

      final recarregado = await ProgressaoStore.carregar(relogio: () => hoje);
      expect(recarregado.partidasTotais, 1);
      expect(recarregado.vitoriasTotais, 1);
      expect(recarregado.sequenciaAtual(), 1);
      expect(recarregado.tituloEquipado!.id, 'pe-quente');
      expect(
        recarregado
            .missoesDeHoje()
            .firstWhere((item) => item.missao.id == 'jogar-1')
            .resgatada,
        isTrue,
      );
      expect(await recarregado.resgatar('jogar-1'), 0);
    });

    test('lixo salvo e campos com tipo errado não quebram', () async {
      SharedPreferences.setMockInitialValues({
        ProgressaoStore.chavePrefs: 'lixo{{{',
      });
      final depoisDoLixo = await ProgressaoStore.carregar();
      expect(depoisDoLixo.partidasTotais, 0);
      expect(depoisDoLixo.missoesDeHoje().length, 3);

      SharedPreferences.setMockInitialValues({
        ProgressaoStore.chavePrefs: jsonEncode({
          'versao': 99,
          'partidasTotais': 'muitas',
          'sequencia': -5,
          'titulosDesbloqueados': ['pe-quente', 'titulo-inventado', 42],
          'tituloEquipadoId': 'titulo-inventado',
          'ultimoDiaJogado': 'não é data',
        }),
      });
      final tolerante = await ProgressaoStore.carregar();
      expect(tolerante.partidasTotais, 0);
      expect(tolerante.sequenciaAtual(), 0);
      // Título gravado vale mesmo sem o critério; inventado sai e o
      // equipado inválido é limpo.
      expect(tolerante.temTitulo('pe-quente'), isTrue);
      expect(tolerante.temTitulo('titulo-inventado'), isFalse);
      expect(tolerante.tituloEquipado, isNull);
    });
  });
}
