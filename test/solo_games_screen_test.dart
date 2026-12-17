import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mansao_dos_segredos/ui/solo_classics_screen.dart';
import 'package:mansao_dos_segredos/ui/solo_games_screen.dart';

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('catálogo solo apresenta três campanhas maduras', (tester) async {
    _phone(tester);

    await tester.pumpWidget(const MaterialApp(home: SoloGamesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Dossiê Véspera'), findsOneWidget);
    expect(find.text('Linha de Ruptura'), findsOneWidget);
    expect(find.text('Conselho de Ferro'), findsOneWidget);
    expect(find.text('Memória'), findsNothing);
    expect(find.text('Palavras'), findsNothing);
  });

  testWidgets('dossiê abre numa etapa por vez e avança pelas etapas', (
    tester,
  ) async {
    _phone(tester);

    await tester.pumpWidget(const MaterialApp(home: SoloGamesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dossiê Véspera'));
    await tester.pumpAndSettle();

    // Etapa 1: só a cena, a pergunta e os locais — nada de parede de painéis.
    expect(find.text('A morte no arquivo'), findsOneWidget);
    expect(find.text('Onde você procura primeiro?'), findsOneWidget);
    expect(find.text('Portaria e controle de acesso'), findsOneWidget);
    expect(find.text('Helena Vilar'), findsNothing);

    // Examinar um local mostra o resultado em destaque.
    await tester.tap(find.text('Portaria e controle de acesso'));
    await tester.pumpAndSettle();
    expect(find.text('PROVAS ENCONTRADAS'), findsOneWidget);
    expect(find.textContaining('Registro de credenciais'), findsOneWidget);

    // Etapa 2: provas recolhidas.
    await tester.scrollUntilVisible(find.text('Continuar: Provas'), 200);
    await tester.tap(find.text('Continuar: Provas'));
    await tester.pumpAndSettle();
    expect(find.text('Quais provas se ligam?'), findsOneWidget);
    expect(find.text('Registro de credenciais'), findsOneWidget);

    // Etapa 3: depoimentos.
    await tester.scrollUntilVisible(find.text('Continuar: Depoimentos'), 200);
    await tester.tap(find.text('Continuar: Depoimentos'));
    await tester.pumpAndSettle();
    expect(find.text('Quem você interroga?'), findsOneWidget);
    expect(find.text('Helena Vilar'), findsOneWidget);

    // Etapa 4: acusação com requisitos e perguntas em cards.
    await tester.scrollUntilVisible(find.text('Continuar: Acusação'), 200);
    await tester.tap(find.text('Continuar: Acusação'));
    await tester.pumpAndSettle();
    expect(find.text('Quem é o responsável?'), findsOneWidget);
    expect(find.textContaining('Provas recolhidas'), findsOneWidget);
    expect(find.text('Complete a investigação para acusar'), findsOneWidget);
  });

  testWidgets('linha de ruptura mostra uma decisão e detalhes sob demanda', (
    tester,
  ) async {
    _phone(tester);

    await tester.pumpWidget(const MaterialApp(home: SoloGamesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Linha de Ruptura'));
    await tester.pumpAndSettle();

    expect(find.text('A transmissão precisa voltar.'), findsOneWidget);
    expect(find.text('DIA 1 DE 10'), findsOneWidget);
    expect(find.text('O que você faz agora?'), findsOneWidget);
    expect(find.text('Vasculhar destroços'), findsOneWidget);
    expect(find.text('Reparar transmissor'), findsOneWidget);
    // Números completos não ocupam a tela: ficam na folha de detalhes.
    expect(find.textContaining('consomem-se 2 de água'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Ver condição, regras e diário'),
      200,
    );
    await tester.tap(find.text('Ver condição, regras e diário'));
    await tester.pumpAndSettle();
    expect(find.text('Condição da expedição'), findsOneWidget);
    expect(find.textContaining('consomem-se 2 de água'), findsOneWidget);
  });

  testWidgets('conselho mostra a crise do ano e o reino sob demanda', (
    tester,
  ) async {
    _phone(tester);

    await tester.pumpWidget(const MaterialApp(home: SoloGamesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Conselho de Ferro'));
    await tester.pumpAndSettle();

    expect(
      find.text('Um reino não se governa apenas pela força.'),
      findsOneWidget,
    );
    expect(find.text('ANO 1 DE 8'), findsOneWidget);
    expect(find.text('A fronteira em chamas'), findsOneWidget);
    expect(find.text('Enviar emissários'), findsOneWidget);
    expect(find.text('Reforçar a fronteira'), findsOneWidget);
    // Metas completas ficam na folha de detalhes.
    expect(find.textContaining('instabilidade abaixo de 75'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Ver o reino, as metas e a crônica'),
      200,
    );
    await tester.tap(find.text('Ver o reino, as metas e a crônica'));
    await tester.pumpAndSettle();
    expect(find.text('O reino em números'), findsOneWidget);
    expect(find.textContaining('instabilidade abaixo de 75'), findsOneWidget);
  });

  testWidgets('memória tem cena, progresso de pares e tabuleiro limpo', (
    tester,
  ) async {
    _phone(tester);

    await tester.pumpWidget(const MaterialApp(home: SoloMemoryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Encontre os pares.'), findsOneWidget);
    expect(find.text('6 pares'), findsOneWidget);
    expect(find.text('0/6'), findsOneWidget);
    expect(find.text('MOVIMENTOS'), findsOneWidget);
    expect(find.text('PARES ENCONTRADOS'), findsOneWidget);
  });
}
