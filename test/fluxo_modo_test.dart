import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mansao_dos_segredos/ui/complete_frase_screen.dart';
import 'package:mansao_dos_segredos/ui/desenho_screen.dart';
import 'package:mansao_dos_segredos/ui/impostor_screen.dart';
import 'package:mansao_dos_segredos/ui/join_room_screen.dart';
import 'package:mansao_dos_segredos/ui/mimica_screen.dart';
import 'package:mansao_dos_segredos/ui/party_common.dart';
import 'package:mansao_dos_segredos/ui/quem_sou_eu_screen.dart';
import 'package:mansao_dos_segredos/ui/stop_screen.dart';

/// Fluxo invertido (pedido do Cainã, 2026-12-19): ao abrir um
/// jogo, a primeira decisão é como jogar — sozinho, criar sala ou
/// entrar numa sala. Só depois vem a configuração da partida, e o
/// resumo mostra só a ação do modo escolhido. Trocar modo volta à
/// escolha sem perder a configuração.
void main() {
  final jogos = <String, Widget>{
    'Complete a frase': const CompleteFraseSetupScreen(),
    'Stop': const StopSetupScreen(),
    'Desenho': const DesenhoSetupScreen(),
    'Impostor': const ImpostorSetupScreen(),
    'Mímica': const MimicaSetupScreen(),
    'Quem sou eu?': const QuemSouEuSetupScreen(),
  };

  Future<void> abrir(WidgetTester tester, Widget tela) async {
    SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
    tester.view.physicalSize = const Size(480, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: tela));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> tocar(WidgetTester tester, String texto) async {
    final finder = find.text(texto);
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(finder, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
  }

  for (final jogo in jogos.entries) {
    group(jogo.key, () {
      testWidgets('abre decidindo o modo, sem configurar antes', (
        tester,
      ) async {
        await abrir(tester, jogo.value);

        expect(find.byType(EscolhaModoDeJogo), findsOneWidget);
        expect(find.text('Como você quer jogar?'), findsOneWidget);
        expect(find.text('Jogar sozinho (simulado)'), findsOneWidget);
        expect(find.text('Criar sala'), findsOneWidget);
        expect(find.text('Entrar numa sala'), findsOneWidget);
        // Nada de configuração nem de ação final antes de decidir.
        expect(find.textContaining('Continuar'), findsNothing);
        expect(find.text('Criar sala e mostrar QR codes'), findsNothing);
      });

      testWidgets('criar sala leva à configuração, trocar modo volta', (
        tester,
      ) async {
        await abrir(tester, jogo.value);
        await tocar(tester, 'Criar sala');

        expect(find.byType(EscolhaModoDeJogo), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Text &&
                (w.data?.toLowerCase().contains('continuar') ?? false),
          ),
          findsWidgets,
        );

        // Trocar modo (ou Voltar na etapa 0) retorna à escolha.
        final trocar = find.text('Trocar modo de jogo');
        if (trocar.evaluate().isNotEmpty) {
          await tocar(tester, 'Trocar modo de jogo');
        } else {
          await tocar(tester, 'Voltar');
        }
        expect(find.byType(EscolhaModoDeJogo), findsOneWidget);

        // E dá para decidir de novo, agora solo, sem travar.
        await tocar(tester, 'Jogar sozinho (simulado)');
        expect(find.byType(EscolhaModoDeJogo), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Text &&
                (w.data?.toLowerCase().contains('continuar') ?? false),
          ),
          findsWidgets,
        );
      });

      testWidgets('entrar numa sala vai direto, sem configurar', (
        tester,
      ) async {
        await abrir(tester, jogo.value);
        await tocar(tester, 'Entrar numa sala');

        expect(find.byType(JoinRoomScreen), findsOneWidget);
      });
    });
  }
}
