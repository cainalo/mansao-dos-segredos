// ignore_for_file: invalid_use_of_visible_for_testing_member
/// Prints da casca nova da Turmora (linguagem do Dabar: fundo
/// caverna fixo, topo flutuante, barra inferior de ícones,
/// páginas arrastando para o lado). Rode com --update-goldens;
/// os PNGs saem em
/// ~/workspace/mansao-dos-segredos-apk/prints-turmora-dabar/.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show EventChannel, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/devaneio_engine.dart';
import 'package:mansao_dos_segredos/game/golpe_engine.dart';
import 'package:mansao_dos_segredos/game/party_common.dart';
import 'package:mansao_dos_segredos/ui/brand.dart';
import 'package:mansao_dos_segredos/ui/capa_jogo.dart';
import 'package:mansao_dos_segredos/ui/devaneio_screen.dart';
import 'package:mansao_dos_segredos/ui/game_guide.dart';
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



DevaneioGame _jogoDevaneio() {
  final game = DevaneioGame(
    jogadores: [
      for (var i = 0; i < 6; i++)
        PartyJogador(id: 'p$i', nome: 'Jogador $i', personagem: i, cor: i),
    ],
    hostId: 'p0',
    seed: 7,
  );
  game.start(_agora);
  for (final j in game.jogadores) {
    game.handleAction(j.id, {'kind': 'confirmar'}, _agora);
  }
  return game;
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
        '../../../mansao-dos-segredos-apk/prints-turmora-dabar/$nome.png',
      ),
    );
  }

  Future<void> printPaginaHome(
    WidgetTester tester,
    String nome,
    IconData icone,
  ) async {
    await printTela(
      tester,
      'tmp-$nome',
      const TurmoraHomeScreen(key: ValueKey('home')),
      const Size(390, 844),
    );
    await tester.tap(find.byIcon(icone).last);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-turmora-dabar/$nome.png',
      ),
    );
  }

  testWidgets('home jogos em pé e deitada', (tester) async {
    await printTela(
      tester,
      '00-home-jogos',
      const TurmoraHomeScreen(),
      const Size(390, 844),
    );
    // Meio da rolagem: card passando por baixo do topo flutuante
    // (só perfil | logo | configurações) e da barra inferior,
    // sem corte, com degradê de sombra em cima e embaixo.
    await tester.drag(find.byType(ListView).first, const Offset(0, -430));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-turmora-dabar/'
        '00d-home-rolando-sob-casca.png',
      ),
    );
    // Cards grandes: a página rola e os últimos jogos aparecem.
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-turmora-dabar/'
        '00c-home-rolando.png',
      ),
    );
    await printTela(
      tester,
      '00b-home-deitada',
      const TurmoraHomeScreen(key: ValueKey('deitada')),
      const Size(844, 390),
    );
  });

  testWidgets('páginas da casca', (tester) async {
    await printPaginaHome(tester, '01-noite', Icons.groups_rounded);
    await printPaginaHome(
      tester,
      '02-ranking-loja',
      Icons.emoji_events_rounded,
    );
    await printPaginaHome(tester, '03-missoes', Icons.flag_rounded);
    await printPaginaHome(tester, '04-perfil', Icons.person_rounded);
  });

  testWidgets('capa e guia do GOLPE', (tester) async {
    await printTela(
      tester,
      '05-capa-golpe',
      CapaJogoScreen(jogo: JogoTurmora.golpe, onEntrar: () {}),
      const Size(390, 844),
    );
    await printTela(
      tester,
      '06-guia-golpe',
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showGameGuide(context, golpeGuide),
              child: const Text('abrir guia'),
            ),
          ),
        ),
      ),
      const Size(390, 844),
    );
    await tester.tap(find.text('abrir guia'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-turmora-dabar/06-guia-golpe.png',
      ),
    );
  });

  testWidgets('configuração GOLPE expansões e Reforma', (tester) async {
    await printTela(
      tester,
      '07-config-golpe-expansoes',
      const GolpeSetupScreen(
        modoInicial: ModoDeJogo.solo,
        configInicial: GolpeConfig(
          slotDuque: 'burocrata',
          slotEmbaixador: 'socialista',
          reforma: true,
        ),
      ),
      const Size(390, 844),
    );
  });

  testWidgets('DEVANEIO só vertical', (tester) async {
    final game = _jogoDevaneio();
    await printTela(
      tester,
      '08-devaneio-vertical',
      DevaneioView(
        view: game.viewFor(game.narradorId!, _agora),
        isHost: true,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
  });
}
