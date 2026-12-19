/// Testes do ranking geral + moedas + loja + coleção (frente B).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mansao_dos_segredos/game/ranking_loja.dart';
import 'package:mansao_dos_segredos/ui/brand.dart';
import 'package:mansao_dos_segredos/ui/ranking_loja_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('fórmulas', () {
    test('pontos de ranking normalizam por colocação', () {
      expect(pontosDeRanking(colocacao: 1, pontos: 0), 100);
      expect(pontosDeRanking(colocacao: 2, pontos: 50), 85);
      expect(pontosDeRanking(colocacao: 12, pontos: 999), 25);
    });

    test('moedas da partida: vencedor leva bem mais que o último', () {
      final vencedor = moedasDaPartida(colocacao: 1, pontos: 80);
      final ultimo = moedasDaPartida(colocacao: 8, pontos: 5);
      expect(vencedor, 58);
      expect(ultimo, 19);
      expect(vencedor, greaterThan(ultimo * 2));
    });

    test('preços coerentes com o ganho por partida', () {
      final vendaveis = catalogoLoja.where((item) => item.vendavel);
      expect(vendaveis.length, greaterThanOrEqualTo(18));
      // Item mais barato sai em até ~4 partidas medianas (~30 moedas).
      final maisBarato = vendaveis
          .map((item) => item.preco!)
          .reduce((a, b) => a < b ? a : b);
      expect(maisBarato, lessThanOrEqualTo(120));
      // Nada custa mais que ~30 partidas boas: sem grind infinito.
      final maisCaro = vendaveis
          .map((item) => item.preco!)
          .reduce((a, b) => a > b ? a : b);
      expect(maisCaro, lessThanOrEqualTo(900));
      // Especiais de marco não vendem.
      for (final item in catalogoLoja.where(
        (item) => item.categoria == ItemCategoria.especial,
      )) {
        expect(item.vendavel, isFalse, reason: item.id);
      }
    });
  });

  group('ranking', () {
    test('bots nascem no ranking marcados como bots', () {
      final store = RankingLojaStore.memoria();
      final ranking = store.ranking();
      expect(ranking.length, 8);
      expect(ranking.every((perfil) => perfil.ehBot), isTrue);
      expect(ranking.first.nome, 'Luca');
      // Ordenado do maior para o menor.
      for (var i = 1; i < ranking.length; i++) {
        expect(
          ranking[i - 1].pontosTotais,
          greaterThanOrEqualTo(ranking[i].pontosTotais),
        );
      }
    });

    test('registrar resultado soma pontos por jogo e no geral', () async {
      final store = RankingLojaStore.memoria(comBotsIniciais: false);
      final registro = await store.registrarResultado(
        jogoId: 'stop',
        participantes: const [
          ParticipanteResultado(
            nome: 'Cainã',
            avatarId: 'raposa',
            corId: 'azul',
            pontos: 120,
            colocacao: 1,
            ehLocal: true,
          ),
          ParticipanteResultado(
            nome: 'Luna',
            pontos: 90,
            colocacao: 2,
            ehBot: true,
          ),
          ParticipanteResultado(nome: 'Visitante', pontos: 40, colocacao: 3),
        ],
      );
      final eu = store.perfil('cainã')!;
      expect(eu.pontosNoJogo('stop'), 120); // 100 + bônus teto 20
      expect(eu.pontosTotais, 120);
      expect(eu.partidas, 1);
      expect(eu.vitorias, 1);
      expect(registro.pontosRankingGanhos, 120);
      // Moedas só para o local: partida 60 + marcos 30 (1ª partida)
      // + 50 (1ª vitória).
      expect(registro.moedasGanhas, 140);
      expect(eu.moedas, 140);
      expect(store.perfil('Visitante')!.moedas, 0);
      expect(store.perfil('Luna')!.ehBot, isTrue);
      expect(store.perfil('Luna')!.moedas, 0);

      await store.registrarResultado(
        jogoId: 'complete-frase',
        participantes: const [
          ParticipanteResultado(nome: 'Cainã', pontos: 30, ehLocal: true),
          ParticipanteResultado(nome: 'Luna', pontos: 35, ehBot: true),
        ],
      );
      // Colocação derivada dos pontos: Cainã ficou em 2º.
      expect(eu.pontosNoJogo('complete-frase'), 81); // 75 + 6
      expect(eu.pontosTotais, 201);
      expect(store.ranking().first.nome, 'Cainã');
      expect(store.ranking(jogoId: 'stop').length, 3);
      expect(store.ranking(jogoId: 'desenho'), isEmpty);
    });

    test('marco de primeira vitória desbloqueia troféu uma vez só', () async {
      final store = RankingLojaStore.memoria(comBotsIniciais: false);
      Future<RegistroPartida> vencer() => store.registrarResultado(
        jogoId: 'impostor',
        participantes: const [
          ParticipanteResultado(nome: 'Ana', pontos: 10, ehLocal: true),
        ],
      );
      final primeira = await vencer();
      expect(
        primeira.itensNovos.map((item) => item.id),
        contains('esp-primeira-vitoria'),
      );
      expect(store.perfil('Ana')!.temItem('esp-primeira-vitoria'), isTrue);
      final segunda = await vencer();
      expect(segunda.itensNovos, isEmpty);
      expect(
        segunda.marcosNovos.map((marco) => marco.id),
        isNot(contains('primeira-vitoria')),
      );
    });
  });

  group('loja e coleção', () {
    test('comprar debita, equipa e recusa sem saldo/repetido', () async {
      final store = RankingLojaStore.memoria(comBotsIniciais: false);
      final eu = store.garantirPerfil('Cainã')..moedas = 200;

      expect(
        await store.comprar('Cainã', 'ac-coroa'),
        CompraResultado.semMoedas,
      );
      expect(eu.moedas, 200);

      expect(await store.comprar('Cainã', 'ac-flor'), CompraResultado.ok);
      expect(eu.moedas, 120);
      expect(eu.temItem('ac-flor'), isTrue);
      expect(eu.estaEquipado('ac-flor'), isTrue); // compra já equipa

      expect(await store.comprar('Cainã', 'ac-flor'), CompraResultado.jaTem);
      expect(
        await store.comprar('Cainã', 'esp-veterano'),
        CompraResultado.naoVendavel,
      );
      expect(
        await store.comprar('Cainã', 'nao-existe'),
        CompraResultado.desconhecido,
      );
      expect(eu.moedas, 120);
    });

    test('equipar troca a categoria e desequipar volta ao padrão', () async {
      final store = RankingLojaStore.memoria(comBotsIniciais: false);
      store.garantirPerfil('Cainã').moedas = 1000;
      await store.comprar('Cainã', 'ac-flor');
      await store.comprar('Cainã', 'ac-oculos-sol');
      final eu = store.perfil('Cainã')!;
      expect(eu.estaEquipado('ac-oculos-sol'), isTrue);
      expect(eu.estaEquipado('ac-flor'), isFalse);

      expect(await store.equipar('Cainã', 'ac-flor'), isTrue);
      expect(eu.estaEquipado('ac-flor'), isTrue);
      expect(await store.equipar('Cainã', 'mo-anel-ouro'), isFalse);
      expect(await store.desequipar('Cainã', 'ac-flor'), isTrue);
      expect(eu.equipados, isEmpty);
      expect(store.colecao('Cainã').length, 2);
    });

    test('estiloComEquipados aplica os itens sobre o encode', () async {
      final store = RankingLojaStore.memoria(comBotsIniciais: false);
      store.garantirPerfil('Cainã').moedas = 2000;
      await store.comprar('Cainã', 'ac-coroa');
      await store.comprar('Cainã', 'fu-estrelas');
      const base =
          'v2|ac=nenhum|ex=feliz|po=reto|fu=confete|mo=circulo'
          '|an=parado|pe=2|ca=castanho|ro=azul';
      final estilo = store.estiloComEquipados('Cainã', base);
      expect(estilo, contains('ac=coroa'));
      expect(estilo, contains('fu=estrelas'));
      expect(estilo, contains('ex=feliz')); // resto preservado
      expect(store.estiloComEquipados('Ninguém', base), base);
    });
  });

  group('persistência', () {
    test('salva e recarrega ranking, moedas e coleção', () async {
      final store = RankingLojaStore.memoria(comBotsIniciais: false);
      await store.registrarResultado(
        jogoId: 'stop',
        participantes: const [
          ParticipanteResultado(
            nome: 'Cainã',
            avatarId: 'raposa',
            corId: 'azul',
            pontos: 100,
            colocacao: 1,
            ehLocal: true,
          ),
        ],
      );
      await store.comprar('Cainã', 'fu-listras');

      final recarregado = await RankingLojaStore.carregar();
      final eu = recarregado.perfil('Cainã')!;
      expect(eu.pontosTotais, 120);
      expect(eu.moedas, 140 - 90);
      expect(eu.temItem('fu-listras'), isTrue);
      expect(eu.estaEquipado('fu-listras'), isTrue);
      expect(eu.temItem('esp-primeira-vitoria'), isTrue);
    });

    test('primeira carga semeia bots; lixo salvo não quebra', () async {
      final primeira = await RankingLojaStore.carregar();
      expect(primeira.ranking().length, 8);
      SharedPreferences.setMockInitialValues({
        RankingLojaStore.chavePrefs: 'lixo{{{',
      });
      final depoisDoLixo = await RankingLojaStore.carregar();
      expect(depoisDoLixo.ranking(), isNotEmpty);
    });
  });

  group('telas', () {
    Future<RankingLojaStore> storeComJogador() async {
      final store = RankingLojaStore.memoria();
      await store.registrarResultado(
        jogoId: 'complete-frase',
        participantes: const [
          ParticipanteResultado(
            nome: 'Cainã',
            avatarId: 'raposa',
            corId: 'azul',
            pontos: 60,
            colocacao: 1,
            ehLocal: true,
          ),
          ParticipanteResultado(
            nome: 'Luna',
            avatarId: 'raposa',
            corId: 'laranja',
            pontos: 40,
            colocacao: 2,
            ehBot: true,
          ),
        ],
      );
      store.perfil('Cainã')!.moedas = 500;
      return store;
    }

    Widget app(RankingLojaStore store, RankingLojaAba aba) {
      return MaterialApp(
        theme: turmoraTheme(),
        home: RankingLojaScreen(
          nomeJogador: 'Cainã',
          avatarId: 'raposa',
          corId: 'azul',
          abaInicial: aba,
          store: store,
        ),
      );
    }

    testWidgets('ranking mostra bots marcados e o jogador', (tester) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(await storeComJogador(), RankingLojaAba.ranking),
      );
      await tester.pump();
      expect(find.text('Ranking'), findsWidgets);
      expect(find.text('BOT'), findsWidgets);
      // O jogador começa atrás dos bots semeados: está na página 2.
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pump();
      expect(find.text('VOCÊ'), findsOneWidget);
      expect(find.text('500'), findsOneWidget); // saldo de moedas
      expect(tester.takeException(), isNull);
    });

    testWidgets('loja compra pelo diálogo e coleção equipa', (tester) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final store = await storeComJogador();
      await tester.pumpWidget(app(store, RankingLojaAba.loja));
      await tester.pump();
      expect(find.text('Flor no cabelo'), findsOneWidget);

      await tester.tap(find.text('80'));
      await tester.pumpAndSettle();
      expect(find.text('Comprar e equipar'), findsOneWidget);
      await tester.tap(find.text('Comprar e equipar'));
      await tester.pumpAndSettle();
      expect(store.perfil('Cainã')!.temItem('ac-flor'), isTrue);
      expect(store.perfil('Cainã')!.moedas, 420);
      expect(find.text('Equipado'), findsOneWidget);

      await tester.tap(find.text('Coleção'));
      await tester.pumpAndSettle();
      expect(find.textContaining('itens'), findsWidgets);
      expect(find.text('Flor no cabelo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
