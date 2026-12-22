/// Turno do GOLPE em duas frentes (pedido do Cainã): ações
/// normais diretas e botão **Usar uma carta**, que mostra todas
/// as cartas em jogo para alegar — inclusive blefando — e só
/// então as ações da carta escolhida.
library;

import 'package:flutter/services.dart' show EventChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/golpe_engine.dart';
import 'package:mansao_dos_segredos/game/party_common.dart';
import 'package:mansao_dos_segredos/ui/brand.dart';
import 'package:mansao_dos_segredos/ui/golpe_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _agora = DateTime(2026, 12, 22, 15);

GolpeGame _jogo({GolpeConfig config = const GolpeConfig()}) {
  final game = GolpeGame(
    config: config,
    jogadores: [
      for (var i = 0; i < 4; i++)
        PartyJogador(id: 'p$i', nome: 'Jogador $i', personagem: i, cor: i),
    ],
    hostId: 'p0',
    seed: 7,
  );
  game.start(_agora);
  for (var i = 0; i < 4; i++) {
    game.handleAction('p$i', {'kind': 'confirmar'}, _agora);
  }
  final ator = game.atorId!;
  game.estadoDe(ator)!.cartas
    ..clear()
    ..addAll(['capitao', 'condessa']);
  game.estadoDe(ator)!.moedas = 7;
  return game;
}

Future<void> _abrir(
  WidgetTester tester,
  GolpeGame game,
  List<Map<String, Object?>> acoes, {
  Size tamanho = const Size(390, 844),
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: turmoraTheme(),
      home: GolpeView(
        view: game.viewFor(game.atorId!, _agora),
        isHost: game.atorId == 'p0',
        onAction: acoes.add,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          const EventChannel('xyz.luan/audioplayers.global/events'),
          MockStreamHandler.inline(onListen: (args, events) {}),
        );
  });

  testWidgets('turno mostra só ações normais e o botão Usar uma carta', (
    tester,
  ) async {
    final acoes = <Map<String, Object?>>[];
    await _abrir(tester, _jogo(), acoes);

    expect(
      find.text('Ações normais — sem usar carta nenhuma.'),
      findsOneWidget,
    );
    expect(find.text('Renda'), findsOneWidget);
    expect(find.text('Ajuda Externa'), findsOneWidget);
    expect(find.text('Golpe de Estado'), findsOneWidget);
    expect(find.text('Usar uma carta'), findsOneWidget);
    // Nenhuma ação de carta solta na tela inicial do turno.
    expect(find.text('Taxar'), findsNothing);
    expect(find.text('Assassinar'), findsNothing);
    expect(find.text('Extorquir'), findsNothing);
    expect(find.text('Trocar'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Usar uma carta mostra todas, inclusive para blefar', (
    tester,
  ) async {
    final acoes = <Map<String, Object?>>[];
    await _abrir(tester, _jogo(), acoes);

    await tester.tap(find.text('Usar uma carta'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Qual carta você vai alegar?'), findsOneWidget);
    expect(
      find.text('Pode escolher qualquer uma — mesmo blefando.'),
      findsOneWidget,
    );
    for (final papel in [
      'duque',
      'assassino',
      'capitao',
      'embaixador',
      'condessa',
    ]) {
      expect(find.byKey(ValueKey('golpe-carta-$papel')), findsOneWidget);
    }
    expect(find.text('SUA'), findsNWidgets(2));
    expect(find.text('BLEFE'), findsNWidgets(3));

    // Duque não está na mão: escolher é blefe, e a ação dele
    // aparece só depois de escolher a carta.
    await tester.tap(find.byKey(const ValueKey('golpe-carta-duque')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Blefe: você alega ser Duque'), findsOneWidget);
    expect(find.text('Taxar'), findsOneWidget);
    expect(find.text('Bloqueia Ajuda Externa'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('golpe-acao-taxar')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Declarar: Taxar'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(acoes.last['acao'], 'taxar');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ação de carta com alvo volta para a carta, não para a lista', (
    tester,
  ) async {
    final acoes = <Map<String, Object?>>[];
    await _abrir(tester, _jogo(), acoes);

    await tester.tap(find.text('Usar uma carta'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('golpe-carta-capitao')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Você alega ser Capitão'), findsOneWidget);
    expect(find.text('Extorquir'), findsOneWidget);
    expect(find.text('Bloqueia Extorsão'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('golpe-acao-extorquir')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Capitão · Extorquir: quem é o alvo?'), findsOneWidget);
    await tester.tap(find.text('Voltar à carta'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Você alega ser Capitão'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Inquisidor tem Trocar e Examinar; Condessa só bloqueia', (
    tester,
  ) async {
    final acoes = <Map<String, Object?>>[];
    await _abrir(
      tester,
      _jogo(config: const GolpeConfig(slotEmbaixador: 'inquisidor')),
      acoes,
    );

    await tester.tap(find.text('Usar uma carta'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('golpe-carta-inquisidor')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      find.byKey(const ValueKey('golpe-acao-trocar_inquisidor')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('golpe-acao-examinar')), findsOneWidget);

    await tester.tap(find.text('Cartas'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('golpe-carta-condessa')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('Sem ação no seu turno.'), findsOneWidget);
    expect(find.text('Bloqueia Assassinato'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('escolha de carta cabe deitada sem estourar', (tester) async {
    final acoes = <Map<String, Object?>>[];
    await _abrir(tester, _jogo(), acoes, tamanho: const Size(844, 390));
    await tester.tap(find.text('Usar uma carta'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Qual carta você vai alegar?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
