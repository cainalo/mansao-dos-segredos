// ignore_for_file: invalid_use_of_visible_for_testing_member
/// Prints do DEVANEIO para conferência visual de cada tela,
/// sempre em pé (390x844): mão e votação são carrosséis de
/// cartas grandes passando para o lado. Rode com
/// --update-goldens; os PNGs saem
/// em ~/workspace/mansao-dos-segredos-apk/prints-dixit/.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show EventChannel, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/devaneio_content.dart';
import 'package:mansao_dos_segredos/game/devaneio_engine.dart';
import 'package:mansao_dos_segredos/game/party_common.dart';
import 'package:mansao_dos_segredos/ui/brand.dart';
import 'package:mansao_dos_segredos/ui/capa_jogo.dart';
import 'package:mansao_dos_segredos/ui/devaneio_screen.dart';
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

final _agora = DateTime(2026, 12, 22, 3);

DevaneioGame _jogo({int jogadores = 6, int seed = 7}) {
  final game = DevaneioGame(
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
            'Enzo',
            'Valen',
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

void _confirmarTodos(DevaneioGame game) {
  for (final j in game.jogadores) {
    game.handleAction(j.id, {'kind': 'confirmar'}, _agora);
  }
}

void _ateVotacao(DevaneioGame game) {
  _confirmarTodos(game);
  final narrador = game.narradorId!;
  game.handleAction(narrador, {
    'kind': 'dar_dica',
    'cartaId': game.maoDe(narrador).first.id,
    'dica': 'Onde a saudade mora',
  }, _agora);
  for (final j in game.jogadores) {
    if (j.id != narrador) {
      game.handleAction(j.id, {
        'kind': 'escolher_carta',
        'cartaId': game.maoDe(j.id).first.id,
      }, _agora);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // A home liga a trilha ao abrir; no print não há plugin de áudio.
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
        '../../../mansao-dos-segredos-apk/prints-dixit/$nome.png',
      ),
    );
  }

  testWidgets('home com 7 jogos', (tester) async {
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
      CapaJogoScreen(jogo: JogoTurmora.devaneio, onEntrar: () {}),
      const Size(390, 844),
    );
  });

  testWidgets('escolha de modo e configuração', (tester) async {
    await printTela(
      tester,
      '03-modo',
      const DevaneioSetupScreen(),
      const Size(390, 844),
    );
    await printTela(
      tester,
      '04-config-meta',
      const DevaneioSetupScreen(
        key: ValueKey('config'),
        modoInicial: ModoDeJogo.solo,
      ),
      const Size(390, 844),
    );
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Continuar'));
      await tester.pump(const Duration(milliseconds: 350));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-dixit/04b-config-mundos.png',
      ),
    );
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Continuar'));
      await tester.pump(const Duration(milliseconds: 350));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-dixit/04c-config-resumo.png',
      ),
    );
  });

  testWidgets('cartas do baralho', (tester) async {
    await printTela(
      tester,
      '05-cartas',
      Scaffold(
        backgroundColor: const Color(0xFF141033),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GridView.count(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.72,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var i = 0; i < 12; i++)
                  DevaneioCartaArte(
                    carta:
                        devaneioBaralho[(i * 8 + 3) % devaneioBaralho.length],
                  ),
              ],
            ),
          ),
        ),
      ),
      const Size(390, 844),
    );
  });

  testWidgets('explicação e dica do narrador', (tester) async {
    final game = _jogo();
    await printTela(
      tester,
      '06-explicacao',
      DevaneioView(
        view: game.viewFor(game.narradorId!, _agora),
        isHost: true,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
    _confirmarTodos(game);
    await printTela(
      tester,
      '07-dica-narrador',
      DevaneioView(
        view: game.viewFor(game.narradorId!, _agora),
        isHost: true,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
    final outro = game.jogadores.firstWhere((j) => j.id != game.narradorId);
    await printTela(
      tester,
      '08-dica-esperando',
      DevaneioView(
        view: game.viewFor(outro.id, _agora),
        isHost: false,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
  });

  testWidgets('escolha da isca', (tester) async {
    final game = _jogo();
    _confirmarTodos(game);
    final narrador = game.narradorId!;
    game.handleAction(narrador, {
      'kind': 'dar_dica',
      'cartaId': game.maoDe(narrador).first.id,
      'dica': 'Onde a saudade mora',
    }, _agora);
    final outro = game.jogadores.firstWhere((j) => j.id != narrador);
    await printTela(
      tester,
      '09-escolha',
      DevaneioView(
        view: game.viewFor(outro.id, _agora),
        isHost: false,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
  });

  testWidgets('votação e revelação verticais (12 jogadores)', (tester) async {
    final game = _jogo(jogadores: 12, seed: 9);
    _ateVotacao(game);
    final votante = game.jogadores.firstWhere((j) => j.id != game.narradorId);
    await printTela(
      tester,
      '10-votacao',
      DevaneioView(
        view: game.viewFor(votante.id, _agora),
        isHost: false,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
    // Passa uma carta para o lado: central muda, vizinhas espiam.
    await tester.drag(find.byType(PageView), const Offset(-320, 0));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../mansao-dos-segredos-apk/prints-dixit/10b-votacao-passando.png',
      ),
    );
    var i = 0;
    for (final j in game.jogadores) {
      if (j.id == game.narradorId) continue;
      game.handleAction(j.id, {
        'kind': 'votar',
        'cartaId': i++ < 5
            ? game.cartaNarradorId
            : game.escolhaDe(
                game.jogadores.firstWhere((x) => x.id != game.narradorId).id,
              ),
      }, _agora);
    }
    // Quem votou na própria isca foi recusado; completa os votos.
    for (final j in game.jogadores) {
      if (j.id != game.narradorId && game.votoDe(j.id) == null) {
        game.handleAction(j.id, {
          'kind': 'votar',
          'cartaId': game.cartaNarradorId,
        }, _agora);
      }
    }
    await printTela(
      tester,
      '11-revelacao',
      DevaneioView(
        view: game.viewFor(votante.id, _agora),
        isHost: false,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
  });

  testWidgets('pódio vertical', (tester) async {
    final game = DevaneioGame(
      config: const DevaneioConfig(metaPontos: 20, rodadasMaximas: 4),
      jogadores: [
        for (var i = 0; i < 6; i++)
          PartyJogador(
            id: 'p$i',
            nome: ['Cainã', 'Bia', 'Rafa', 'Lulu', 'Theo', 'Maju'][i],
            personagem: i,
            cor: i,
          ),
      ],
      hostId: 'p0',
      seed: 3,
    );
    game.start(_agora);
    game.jogadores[0].pontos = 31;
    game.jogadores[1].pontos = 27;
    game.jogadores[2].pontos = 22;
    game.jogadores[3].pontos = 18;
    game.jogadores[4].pontos = 12;
    game.jogadores[5].pontos = 9;
    game.fase = 'fim';
    await printTela(
      tester,
      '12-podio',
      DevaneioView(
        view: game.viewFor('p0', _agora),
        isHost: true,
        onAction: (_) {},
      ),
      const Size(390, 844),
    );
    // Fecha a folha de celebração para conferir o pódio/placar.
    if (find.text('Continuar').evaluate().isNotEmpty) {
      await tester.tap(find.text('Continuar'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../../../mansao-dos-segredos-apk/prints-dixit/12b-podio-placar.png',
        ),
      );
    }
  });
}
