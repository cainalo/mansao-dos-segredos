/// Integração do redesign 4.1.0: Desenho, Impostor, Mímica e Quem
/// sou eu? com estilo próprio na home (card limpo, capa inteira, cor
/// de destaque do jogo), no guia "Como jogar" (identidade do guia),
/// nas trilhas (arquivo próprio por jogo/momento, em canal de mídia)
/// e no tour de atualização da 4.1.0.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mansao_dos_segredos/services/sound_service.dart';
import 'package:mansao_dos_segredos/ui/game_guide.dart';
import 'package:mansao_dos_segredos/ui/home_screen.dart';
import 'package:mansao_dos_segredos/ui/update_modal.dart';

void main() {
  group('identidade visual dos 4 jogos (home + guia)', () {
    test('cada jogo tem destaque/fundo próprios, sem molde genérico', () {
      // Desenho: verde-petróleo/guache de ateliê.
      expect(desenhoGuide.identidade.fundo, const Color(0xFF14332E));
      expect(desenhoGuide.identidade.destaque, const Color(0xFF2AA198));
      // Impostor: noir preto/vermelho/dourado.
      expect(impostorGuide.identidade.fundo, const Color(0xFF0C0906));
      expect(impostorGuide.identidade.destaque, const Color(0xFFC1272D));
      expect(
        impostorGuide.identidade.destaqueSecundario,
        const Color(0xFFD9A441),
      );
      // Mímica: bordô/dourado de teatro.
      expect(mimicaGuide.identidade.fundoClaro, const Color(0xFF7A0E22));
      expect(mimicaGuide.identidade.destaque, const Color(0xFFA81C34));
      expect(
        mimicaGuide.identidade.destaqueSecundario,
        const Color(0xFFE3B341),
      );
      // Quem sou eu?: verde-gaveta do arquivo.
      expect(quemSouEuGuide.identidade.destaque, const Color(0xFF177E70));

      final destaques = {
        desenhoGuide.identidade.destaque,
        impostorGuide.identidade.destaque,
        mimicaGuide.identidade.destaque,
        quemSouEuGuide.identidade.destaque,
      };
      expect(destaques.length, 4);
      for (final guide in [
        desenhoGuide,
        impostorGuide,
        mimicaGuide,
        quemSouEuGuide,
      ]) {
        expect(guide.identidade.acentos, isNotEmpty, reason: guide.slug);
        expect(File(guide.capa).existsSync(), isTrue, reason: guide.capa);
      }
    });

    testWidgets('guia abre na identidade do jogo, sem cores passadas', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () => showGameGuide(context, impostorGuide),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.text('COMO JOGAR'), findsOneWidget);
      expect(find.text('IMPOSTOR'), findsOneWidget);
      expect(find.text(impostorGuide.objective), findsOneWidget);
    });

    testWidgets('home: cards limpos dos 4 jogos, só nome + jogadores', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'turmora_som_mudo': true});
      tester.view.physicalSize = const Size(480, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: TurmoraHomeScreen()));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));

      for (final nome in ['Desenho', 'Impostor', 'Mímica', 'Quem sou eu?']) {
        await tester.ensureVisible(find.text(nome));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(nome), findsOneWidget, reason: nome);
      }
      expect(find.text('1 a 12 jogadores'), findsNWidgets(6));
      expect(find.byTooltip('Como jogar'), findsNWidgets(6));
      // Capas novas dos 4 jogos ocupando os cards.
      for (final capa in [
        'assets/images/desenho/capa.webp',
        'assets/images/impostor/capa.webp',
        'assets/images/mimica/capa.webp',
        'assets/images/quem-sou-eu/capa.webp',
      ]) {
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName == capa,
          ),
          findsOneWidget,
          reason: capa,
        );
      }
    });
  });

  group('trilhas próprias em canal de mídia', () {
    test('16 arquivos distintos, um por jogo/momento, todos existem', () {
      final arquivos = <String>{};
      for (final jogo in [
        ServicoDeSom.jogoDesenho,
        ServicoDeSom.jogoImpostor,
        ServicoDeSom.jogoMimica,
        ServicoDeSom.jogoQuemSouEu,
      ]) {
        for (final momento in [
          MomentoSonoro.escrita,
          MomentoSonoro.votacao,
          MomentoSonoro.revelacao,
          MomentoSonoro.podio,
        ]) {
          final arquivo = ServicoDeSom.arquivoTrilha(jogo, momento);
          expect(arquivo, isNotNull, reason: '$jogo/$momento');
          arquivos.add(arquivo!);
          final file = File('assets/$arquivo');
          expect(file.existsSync(), isTrue, reason: arquivo);
          expect(file.lengthSync(), greaterThan(50000), reason: arquivo);
        }
      }
      expect(arquivos.length, 16);
      // Canal de mídia, não toque (conferido também em sound_service_test).
      expect(
        ServicoDeSom.contextoAndroidMidia.usageType.name,
        contains('media'),
      );
    });
  });

  group('tour 4.1.0 e modal bloqueante', () {
    test('quem vem da 4.0.0 vê o tour do visual próprio', () {
      final paginas = paginasTourPendentes(
        versaoInstalada: '4.1.0+36',
        ultimaVersaoVista: '4.0.0+35',
      );
      expect(paginas.length, tourPorVersao['4.1.0']!.length);
      final texto = paginas.map((p) => '${p.titulo} ${p.texto}').join(' ');
      for (final trecho in [
        'Desenho',
        'ateliê',
        'Impostor',
        'noir',
        'Mímica',
        'teatro',
        'Quem sou eu?',
        'arquivo',
        'carimbos',
      ]) {
        expect(texto, contains(trecho), reason: trecho);
      }
      for (final pagina in paginas) {
        expect(pagina.imagem, isNotNull);
        expect(File(pagina.imagem!).existsSync(), isTrue);
      }
      // Mesma versão já vista não repete.
      expect(
        paginasTourPendentes(
          versaoInstalada: '4.1.0+36',
          ultimaVersaoVista: '4.1.0+36',
        ),
        isEmpty,
      );
    });

    test('versão do pubspec é 4.1.1+37, maior que 4.0.1+36 e 4.1.0+36', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('version: 4.1.1+37'));
    });
  });
}
