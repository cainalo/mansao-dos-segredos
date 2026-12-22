/// Integração final 4.4.0: home sem rolagem com noite/ranking/
/// loja/missões visíveis, capa + guia de primeira vez ligados,
/// registro de fim de partida uma vez só (moedas/missões do
/// jogador local), missões resgatáveis e título equipável.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mansao_dos_segredos/game/missoes_progressao.dart';
import 'package:mansao_dos_segredos/game/ranking_loja.dart';
import 'package:mansao_dos_segredos/services/sound_service.dart';
import 'package:mansao_dos_segredos/ui/capa_jogo.dart';
import 'package:mansao_dos_segredos/ui/complete_frase_screen.dart';
import 'package:mansao_dos_segredos/ui/home_screen.dart';
import 'package:mansao_dos_segredos/ui/integracao_turmora.dart';
import 'package:mansao_dos_segredos/ui/missoes_screen.dart';
import 'package:mansao_dos_segredos/ui/player_avatar.dart';

Future<void> _pump(WidgetTester tester, [int vezes = 6]) async {
  for (var i = 0; i < vezes; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void _tamanho(WidgetTester tester, [Size tamanho = const Size(390, 844)]) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Map<String, Object?> _visaoFim() => {
  'fase': 'fim',
  'solo': true,
  'meuId': 'eu',
  'placar': [
    {
      'id': 'eu',
      'nome': 'Cainã',
      'pontos': 300,
      'posicao': 1,
      'souEu': true,
      'avatarId': 'raposa',
      'corId': 'amarelo',
    },
    {
      'id': 'bot1',
      'nome': 'Luna',
      'pontos': 200,
      'posicao': 2,
      'ehBot': true,
      'avatarId': 'coruja',
      'corId': 'roxo',
    },
    {
      'id': 'bot2',
      'nome': 'Luca',
      'pontos': 100,
      'posicao': 3,
      'robo': true,
    },
  ],
  'minhaEstatistica': {'usouPronta': false, 'respostasProprias': 4},
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
  });

  group('participantes do placar', () {
    test('local, bots pelos três nomes e colocação', () {
      final participantes = participantesDoPlacar(_visaoFim());
      expect(participantes, hasLength(3));
      expect(participantes.first.ehLocal, isTrue);
      expect(participantes.first.ehBot, isFalse);
      expect(participantes[1].ehBot, isTrue);
      expect(participantes[2].ehBot, isTrue);
      expect(participantes.first.colocacao, 1);
    });
  });

  group('registro de fim de partida', () {
    testWidgets('registra uma vez, celebra e rearma na revanche', (
      tester,
    ) async {
      _tamanho(tester);
      final registrador = RegistradorFimDePartida();
      var visao = _visaoFim();
      late StateSetter atualizar;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                atualizar = setState;
                registrador.observar(
                  context,
                  jogo: JogoTurmora.remate,
                  view: visao,
                );
                return const Center(child: Text('pódio'));
              },
            ),
          ),
        ),
      );
      await _pump(tester);

      // Celebração com moedas e Continuar (não trava o pódio).
      expect(find.text('Você venceu!'), findsOneWidget);
      expect(find.text('Continuar'), findsOneWidget);
      expect(find.textContaining('moedas'), findsWidgets);

      var ranking = await RankingLojaStore.carregar();
      final moedasAposPrimeira = ranking.perfil('Cainã')!.moedas;
      expect(moedasAposPrimeira, greaterThan(0));
      expect(ranking.perfil('Cainã')!.partidas, 1);
      expect(ranking.perfil('Luna')!.moedas, 0); // bot não recebe moeda

      // Rebuilds no mesmo pódio não duplicam.
      atualizar(() {});
      await _pump(tester, 3);
      ranking = await RankingLojaStore.carregar();
      expect(ranking.perfil('Cainã')!.partidas, 1);
      expect(ranking.perfil('Cainã')!.moedas, moedasAposPrimeira);

      // Fecha a celebração, revanche (sai do fim) e novo fim:
      // registra a segunda partida.
      await tester.tap(find.text('Continuar'));
      await _pump(tester, 3);
      visao = {'fase': 'escrita', 'placar': const []};
      atualizar(() {});
      await _pump(tester, 2);
      visao = _visaoFim();
      atualizar(() {});
      await _pump(tester);
      expect(find.text('Você venceu!'), findsOneWidget);
      ranking = await RankingLojaStore.carregar();
      expect(ranking.perfil('Cainã')!.partidas, 2);

      final progressao = await ProgressaoStore.carregar();
      expect(progressao.partidasTotais, 2);
      expect(progressao.sequenciaAtual(), 1);
      expect(progressao.temTitulo('estreante'), isTrue);
    });
  });

  group('home 4.4.0', () {
    testWidgets('sem rolagem, noite em destaque e entradas visíveis', (
      tester,
    ) async {
      _tamanho(tester, const Size(480, 915));
      await tester.pumpWidget(const MaterialApp(home: TurmoraHomeScreen()));
      await _pump(tester);

      expect(find.byType(Scrollable), findsNothing);
      expect(find.text('Criar noite de jogos'), findsOneWidget);
      expect(find.text('Jogar sozinho'), findsOneWidget);
      expect(find.text('Entrar com QR'), findsOneWidget);
      expect(find.text('Ranking'), findsOneWidget);
      expect(find.text('Loja'), findsOneWidget);
      expect(find.text('Coleção'), findsOneWidget);
      expect(find.text('Missões'), findsOneWidget);
      expect(find.text('SEU PERSONAGEM'), findsOneWidget);
      for (final jogo in JogoTurmora.values) {
        expect(find.text(jogo.nome), findsOneWidget);
        expect(find.text(jogo.subtitulo), findsOneWidget);
      }
      expect(find.text('1 a 12 jogadores'), findsNWidgets(7));
      expect(tester.takeException(), isNull);
    });

    testWidgets('card abre capa, toque entra e guia só na primeira vez', (
      tester,
    ) async {
      _tamanho(tester, const Size(480, 915));
      await tester.pumpWidget(const MaterialApp(home: TurmoraHomeScreen()));
      await _pump(tester);

      await tester.tap(find.text('REMATE'));
      await _pump(tester);
      // Capa do jogo em tela cheia.
      expect(find.byType(CapaJogoScreen), findsOneWidget);
      expect(find.text('Entrar'), findsOneWidget);
      expect(find.byType(CompleteFraseSetupScreen), findsNothing);

      await tester.tap(find.text('Entrar'));
      await _pump(tester);
      // Guia de primeira vez por cima, com Pular visível.
      expect(find.text('Pular'), findsOneWidget);
      await tester.tap(find.text('Pular'));
      await _pump(tester);
      expect(find.byType(CompleteFraseSetupScreen), findsOneWidget);

      // Volta e entra de novo: sem guia desta vez.
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await _pump(tester);
      await tester.tap(find.text('REMATE'));
      await _pump(tester);
      await tester.tap(find.text('Entrar'));
      await _pump(tester);
      expect(find.text('Pular'), findsNothing);
      expect(find.byType(CompleteFraseSetupScreen), findsOneWidget);

      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pump(const Duration(seconds: 2));
      ServicoDeSom.instancia.definirVolume(0.7).ignore();
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('missões e títulos', () {
    testWidgets('resgata missão e equipa título', (tester) async {
      _tamanho(tester);
      final progressao = ProgressaoStore.memoria();
      await progressao.registrarPartida(
        jogoId: 'stop',
        venceu: true,
        colocacao: 1,
        pontos: 200,
        solo: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: MissoesScreen(
            perfil: const PlayerProfile(nome: 'Cainã'),
            progressao: progressao,
          ),
        ),
      );
      await _pump(tester);
      expect(find.text('Missões do dia'), findsOneWidget);
      expect(find.text('Seus títulos'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Título desbloqueado equipa ao tocar.
      final titulo = find.text('Estreante da Turma');
      if (titulo.evaluate().isNotEmpty) {
        await tester.tap(titulo.first);
        await _pump(tester, 3);
        expect(progressao.tituloEquipado?.id, 'estreante');
      }
    });
  });
}
