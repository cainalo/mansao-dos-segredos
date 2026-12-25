import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mansao_dos_segredos/ui/complete_frase_screen.dart';
import 'package:mansao_dos_segredos/services/sound_service.dart';
import 'package:mansao_dos_segredos/ui/home_screen.dart';

/// Home enxuta (feedback do Cainã, 2026-12-17): o card do jogo é
/// menor, a capa ocupa o card inteiro e só aparecem o nome do jogo e
/// a quantidade de jogadores. Sem descrição, sem chips de Wi-Fi /
/// cada um no seu celular / modo sozinho. Um botãozinho de "como
/// jogar" no canto abre o guia sem entrar no jogo; tocar no card
/// continua abrindo a tela do jogo.

Future<void> _abrirHome(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
  tester.view.physicalSize = const Size(480, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: TurmoraHomeScreen()));
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump(const Duration(milliseconds: 800));
}

void main() {
  group('home: card do jogo menor e limpo', () {
    testWidgets('card mostra só nome e jogadores, sem descrição nem chips', (
      tester,
    ) async {
      await _abrirHome(tester);

      // Nome criativo + subtítulo descritivo + quantidade de
      // jogadores (solo 1 humano + bots; sala 3–12).
      expect(find.text('REMATE'), findsOneWidget);
      expect(find.text('complete a frase'), findsOneWidget);
      expect(find.text('1 a 12 jogadores'), findsNWidgets(9)); // nove jogos

      // Nada da descrição nem dos chips antigos.
      expect(find.textContaining('duas frases secretas'), findsNothing);
      expect(find.textContaining('um contra um'), findsNothing);
      expect(find.text('3–12 jogadores'), findsNothing);
      expect(find.text('Cada um no seu celular'), findsNothing);
      expect(find.text('Tem modo sozinho'), findsNothing);
      expect(find.textContaining('CRIATIVIDADE'), findsNothing);
      expect(find.textContaining('Complete. Surpreenda'), findsNothing);
      expect(find.textContaining('Novos jogos chegam'), findsNothing);

      // Marca, perfil e botão de como jogar continuam acessíveis.
      expect(find.text('Jogos da turma'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Seu personagem')), findsWidgets);
      expect(find.byTooltip('Como jogar'), findsNWidgets(9));
    });

    testWidgets('botão como jogar abre o guia sem entrar no jogo', (
      tester,
    ) async {
      await _abrirHome(tester);

      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byTooltip('Como jogar').first);
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));

      // Guia aberto (objetivo do jogo) e tela do jogo NÃO aberta.
      expect(find.textContaining('Vencer confrontos'), findsOneWidget);
      expect(find.byType(CompleteFraseSetupScreen), findsNothing);
    });

    testWidgets('tocar no card abre a capa e o toque entra no jogo', (
      tester,
    ) async {
      await _abrirHome(tester);

      await tester.tap(find.text('REMATE'));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));

      // 4.4.0: capa do jogo primeiro; toque em Entrar abre a tela
      // do jogo (com o guia de primeira vez por cima, pulável).
      expect(find.text('Entrar'), findsOneWidget);
      await tester.tap(find.text('Entrar'));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));
      if (find.text('Pular').evaluate().isNotEmpty) {
        await tester.tap(find.text('Pular'));
        await tester.pump(const Duration(milliseconds: 800));
      }

      expect(find.byType(CompleteFraseSetupScreen), findsOneWidget);

      // Volta para a home; no ambiente de teste o canal de áudio não
      // responde e o timer do fade de som ficaria pendente, então
      // definir o volume (que cancela o fade) encerra o teste limpo.
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pump(const Duration(seconds: 2));
      // Sem await: a resposta do canal de áudio nunca chega no teste,
      // mas o cancelamento do fade acontece antes dela.
      ServicoDeSom.instancia.definirVolume(0.7).ignore();
      await tester.pump(const Duration(seconds: 3));
    });
  });
}
