// ignore_for_file: invalid_use_of_visible_for_testing_member
/// Prints do GOLPE (Coup + expansões + A Reforma, sem tempo:
/// contestação → bloqueio) para conferência visual de cada tela,
/// em pé e deitada. Rode com --update-goldens; os PNGs saem em
/// ~/workspace/mansao-dos-segredos-apk/prints-golpe/.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show EventChannel, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/golpe_engine.dart';
import 'package:mansao_dos_segredos/game/party_common.dart';
import 'package:mansao_dos_segredos/ui/brand.dart';
import 'package:mansao_dos_segredos/ui/capa_jogo.dart';
import 'package:mansao_dos_segredos/ui/golpe_screen.dart';
import 'package:mansao_dos_segredos/ui/home_screen.dart';
import 'package:mansao_dos_segredos/ui/party_common.dart' show ModoDeJogo;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _carregarFontes() async {
  final home = Platform.environment['HOME'] ?? '';
  final materialFonts =
      '$home/workspace/flutter-sdk/bin/cache/artifacts/material_fonts';
  final familias = <String, List<String>>{
    'Roboto': [
      '$materialFonts/Roboto-Regular.ttf',
      '$materialFonts/Roboto-Medium.ttf',
      '$materialFonts/Roboto-Bold.ttf',
      '$materialFonts/Roboto-Black.ttf',
      '$materialFonts/Roboto-Italic.ttf',
      '$materialFonts/Roboto-BoldItalic.ttf',
    ],
    'MaterialIcons': ['$materialFonts/MaterialIcons-Regular.otf'],
    'serif': [
      '$materialFonts/Roboto-Bold.ttf',
      '$materialFonts/Roboto-BoldItalic.ttf',
    ],
    'monospace': ['$materialFonts/Roboto-Bold.ttf'],
  };
  for (final entrada in familias.entries) {
    final loader = FontLoader(entrada.key);
    var alguma = false;
    for (final caminho in entrada.value) {
      final arquivo = File(caminho);
      if (!arquivo.existsSync()) continue;
      final bytes = await arquivo.readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
      alguma = true;
    }
    if (alguma) await loader.load();
  }
}

final _agora = DateTime(2026, 12, 22, 12);

GolpeGame _jogo({
  int jogadores = 6,
  int seed = 7,
  GolpeConfig config = const GolpeConfig(),
}) {
  final game = GolpeGame(
    config: config,
    jogadores: [
      for (var i = 0; i < jogadores; i++)
        PartyJogador(
          id: 'p$i',
          nome: [
            'Cainã',
            'Bia',
            'Rafa',
            'Lulu',
            'Theo',
            'Maju',
            'Davi',
            'Nina',
            'Caio',
            'Iris',
          ][i],
          personagem: i,
          cor: i,
        ),
    ],
    hostId: 'p0',
    seed: seed,
  );
  game.start(_agora);
  return game;
}

void _confirmarTodos(GolpeGame game) {
  for (final j in game.jogadores) {
    game.handleAction(j.id, {'kind': 'confirmar'}, _agora);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          const EventChannel('xyz.luan/audioplayers.global/events'),
          MockStreamHandler.inline(onListen: (args, events) {}),
        );
  });
  setUpAll(_carregarFontes);

  Future<void> printTela(
    WidgetTester tester,
    String nome,
    Widget tela,
    Size tamanho,
  ) async {
    tester.view.physicalSize = tamanho * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: turmoraTheme(),
        home: tela,
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-golpe/$nome.png',
      ),
    );
  }

  testWidgets('home com 8 jogos', (tester) async {
    await printTela(
      tester,
      '00-home',
      const TurmoraHomeScreen(),
      const Size(390, 844),
    );
  });

  testWidgets('capa em pé e deitada', (tester) async {
    await printTela(
      tester,
      '01-capa-em-pe',
      CapaJogoScreen(jogo: JogoTurmora.golpe, onEntrar: () {}),
      const Size(390, 844),
    );
    await printTela(
      tester,
      '02-capa-deitada',
      CapaJogoScreen(jogo: JogoTurmora.golpe, onEntrar: () {}),
      const Size(844, 390),
    );
  });

  testWidgets('escolha de modo e configuração', (tester) async {
    await printTela(
      tester,
      '03-modo',
      const GolpeSetupScreen(),
      const Size(390, 844),
    );
    await printTela(
      tester,
      '04-config-expansoes',
      const GolpeSetupScreen(
        key: ValueKey('config'),
        modoInicial: ModoDeJogo.solo,
      ),
      const Size(390, 844),
    );
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Continuar'));
      await tester.pump(const Duration(milliseconds: 350));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-golpe/04b-config-resumo.png',
      ),
    );
  });

  testWidgets('explicação e mesa do ator', (tester) async {
    final game = _jogo();
    await printTela(
      tester,
      '05-explicacao',
      GolpeView(
        view: game.viewFor('p0', _agora),
        isHost: true,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
    _confirmarTodos(game);
    final ator = game.atorId!;
    game.estadoDe(ator)!.cartas
      ..clear()
      ..addAll(['capitao', 'condessa']);
    game.estadoDe(ator)!.moedas = 7;
    await printTela(
      tester,
      '06-mesa-ator',
      GolpeView(
        key: const ValueKey('mesa-acoes-normais'),
        view: game.viewFor(ator, _agora),
        isHost: ator == 'p0',
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
    await tester.tap(find.text('Usar uma carta'));
    await tester.pump(const Duration(milliseconds: 350));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-golpe/06b-usar-uma-carta.png',
      ),
    );
    await tester.tap(find.byKey(const ValueKey('golpe-carta-duque')));
    await tester.pump(const Duration(milliseconds: 350));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-golpe/06c-carta-duque-blefe.png',
      ),
    );
    await tester.tap(find.text('Cartas'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('golpe-carta-condessa')));
    await tester.pump(const Duration(milliseconds: 350));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-golpe/06d-carta-condessa.png',
      ),
    );
    final outro = game.jogadores.firstWhere((j) => j.id != ator);
    await printTela(
      tester,
      '07-mesa-esperando',
      GolpeView(
        view: game.viewFor(outro.id, _agora),
        isHost: false,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
  });

  testWidgets(
    'fases sem tempo: contestação, bloqueio e contestação do bloqueio',
    (tester) async {
      final game = _jogo();
      _confirmarTodos(game);
      final ator = game.atorId!;
      final alvo = game.jogadores.firstWhere((j) => j.id != ator).id;
      game.estadoDe(ator)!.moedas = 5;
      game.handleAction(ator, {
        'kind': 'agir',
        'acao': 'assassinar',
        'alvoId': alvo,
      }, _agora);
      await printTela(
        tester,
        '08-fase-contestacao',
        GolpeView(
          view: game.viewFor(alvo, _agora),
          isHost: false,
          onAction: (_) {},
        ),
        const Size(390, 844),
      );
      for (final j in game.jogadores) {
        if (j.id != ator) {
          game.handleAction(j.id, {'kind': 'passar'}, _agora);
        }
      }
      await printTela(
        tester,
        '08b-fase-bloqueio',
        GolpeView(
          key: const ValueKey('fase-bloqueio'),
          view: game.viewFor(alvo, _agora),
          isHost: false,
          onAction: (_) {},
        ),
        const Size(390, 844),
      );
      game.handleAction(alvo, {
        'kind': 'bloquear',
        'papel': 'condessa',
      }, _agora);
      await printTela(
        tester,
        '08c-contestacao-bloqueio',
        GolpeView(
          key: const ValueKey('contestacao-bloqueio'),
          view: game.viewFor(ator, _agora),
          isHost: ator == 'p0',
          onAction: (_) {},
        ),
        const Size(390, 844),
      );
    },
  );

  testWidgets('janela de contestação', (tester) async {
    final game = _jogo();
    _confirmarTodos(game);
    final ator = game.atorId!;
    game.handleAction(ator, {'kind': 'agir', 'acao': 'taxar'}, _agora);
    final outro = game.jogadores.firstWhere((j) => j.id != ator);
    await printTela(
      tester,
      '08-janela-contestar',
      GolpeView(
        view: game.viewFor(outro.id, _agora),
        isHost: false,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
    await printTela(
      tester,
      '09-janela-deitada',
      GolpeView(
        view: game.viewFor(outro.id, _agora),
        isHost: false,
        onAction: (_) {},
      ),
      const Size(844, 390),
    );
  });

  testWidgets('mesa da Reforma com religiões e Asilo', (tester) async {
    final game = _jogo(
      config: const GolpeConfig(reforma: true, religiaoInicial: 'catolico'),
    );
    _confirmarTodos(game);
    final ator = game.atorId!;
    // Conversão enche o Asilo para o print mostrar o pote.
    game.handleAction(ator, {
      'kind': 'agir',
      'acao': 'conversao',
      'alvoId': ator,
    }, _agora);
    final ator2 = game.atorId!;
    await printTela(
      tester,
      '12-mesa-reforma',
      GolpeView(
        view: game.viewFor(ator2, _agora),
        isHost: ator2 == 'p0',
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
  });

  testWidgets('personagens das expansões na configuração', (tester) async {
    await printTela(
      tester,
      '13-config-personagens-expansoes',
      const GolpeSetupScreen(
        key: ValueKey('expansoes'),
        modoInicial: ModoDeJogo.solo,
        configInicial: GolpeConfig(
          slotDuque: 'especulador',
          slotEmbaixador: 'bobo',
          reforma: true,
        ),
      ),
      const Size(390, 844),
    );
    await tester.tap(find.text('Continuar'));
    await tester.pump(const Duration(milliseconds: 350));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-golpe/14-config-reforma.png',
      ),
    );
    await tester.tap(find.text('Continuar'));
    await tester.pump(const Duration(milliseconds: 350));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-golpe/15-config-mesa-sem-tempo.png',
      ),
    );
  });

  testWidgets('resultado e pódio', (tester) async {
    final game = _jogo();
    _confirmarTodos(game);
    final ator = game.atorId!;
    game.handleAction(ator, {'kind': 'agir', 'acao': 'renda'}, _agora);
    await printTela(
      tester,
      '10-resultado',
      GolpeView(
        view: game.viewFor('p0', _agora),
        isHost: true,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
    game.fase = 'fim';
    await printTela(
      tester,
      '11-podio-deitado',
      GolpeView(
        view: game.viewFor('p0', _agora),
        isHost: true,
        onAction: (_) {},
      ),
      const Size(844, 390),
    );
  });
}
