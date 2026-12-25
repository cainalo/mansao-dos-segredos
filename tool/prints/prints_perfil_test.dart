// ignore_for_file: invalid_use_of_visible_for_testing_member
/// Prints do PERFIL para conferência visual, sempre em pé
/// (390x844): configuração do baralho e ficha completa de
/// quem lê. Rode com --update-goldens; os PNGs saem em
/// ~/workspace/mansao-dos-segredos-apk/prints-perfil/.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show EventChannel, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/perfil_engine.dart';
import 'package:mansao_dos_segredos/ui/brand.dart';
import 'package:mansao_dos_segredos/ui/capa_jogo.dart';
import 'package:mansao_dos_segredos/ui/perfil_screen.dart';
import 'package:mansao_dos_segredos/ui/home_screen.dart';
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
        '../../../mansao-dos-segredos-apk/prints-perfil/$nome.png',
      ),
    );
  }

  testWidgets('home com 9 jogos', (tester) async {
    await printTela(
      tester,
      '00-home',
      const TurmoraHomeScreen(),
      const Size(390, 844),
    );
  });

  testWidgets('capa em pé', (tester) async {
    await printTela(
      tester,
      '01-capa-em-pe',
      CapaJogoScreen(jogo: JogoTurmora.perfil, onEntrar: () {}),
      const Size(390, 844),
    );
  });

  testWidgets('configuração do baralho', (tester) async {
    await printTela(
      tester,
      '02-config-baralho',
      const PerfilSetupScreen(),
      const Size(390, 844),
    );
  });

  testWidgets('ficha completa de quem lê', (tester) async {
    await printTela(
      tester,
      '03-ficha-completa',
      const PerfilCartasScreen(config: PerfilConfig(), seed: 7),
      const Size(390, 844),
    );
    // Marca as três primeiras dicas como lidas.
    for (final numero in ['1', '2', '3']) {
      await tester.tap(find.text(numero).first);
      await tester.pump(const Duration(milliseconds: 250));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-perfil/04-dicas-lidas.png',
      ),
    );
    // Rola a lista até as últimas dicas.
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pump(const Duration(milliseconds: 900));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-perfil/05-ultimas-dicas.png',
      ),
    );
    // Próxima carta: passa o celular, ficha nova sem repetir.
    await tester.tap(find.textContaining('Acertou! Próxima carta'));
    await tester.pump(const Duration(milliseconds: 900));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-perfil/06-proxima-carta.png',
      ),
    );
  });
}
