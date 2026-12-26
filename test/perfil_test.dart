/// Testes do PERFIL: banco de cartas com 20 dicas, ficha
/// completa de quem lê num celular só, registro no catálogo,
/// guia, trilhas e telas em pé sem corte.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/perfil_content.dart';
import 'package:mansao_dos_segredos/data/perfil_dicas.dart';
import 'package:mansao_dos_segredos/game/perfil_engine.dart';
import 'package:mansao_dos_segredos/services/sound_service.dart';
import 'package:mansao_dos_segredos/ui/capa_jogo.dart';
import 'package:mansao_dos_segredos/ui/game_guide.dart';
import 'package:mansao_dos_segredos/ui/perfil_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('banco de cartas', () {
    test('400 cartas, 100 por categoria, dificuldades equilibradas', () {
      expect(perfilCartas.length, 400);
      for (final categoria in PerfilCategoria.values) {
        final cartas = perfilCartas
            .where((c) => c.categoria == categoria)
            .toList();
        expect(cartas.length, 100, reason: categoria.name);
        for (final dificuldade in PerfilDificuldade.values) {
          expect(
            cartas.where((c) => c.dificuldade == dificuldade).length,
            dificuldade == PerfilDificuldade.facil ? 34 : 33,
            reason: '${categoria.name}/${dificuldade.name}',
          );
        }
      }
    });

    test('toda carta tem 20 dicas, sem repetir dica na mesma carta', () {
      for (final carta in perfilCartas) {
        final dicas = perfilDicasDaCarta(carta);
        expect(dicas.length, 20, reason: carta.id);
        expect(dicas.toSet().length, 20, reason: carta.id);
        expect(dicas.every((d) => d.trim().isNotEmpty), isTrue);
      }
    });

    test('20 números por carta: 14 dicas e 6 instruções misturadas', () {
      for (final carta in perfilCartas) {
        final itens = perfilItensDaCarta(carta);
        expect(itens.length, 20, reason: carta.id);
        expect(
          itens.map((i) => i.numero).toList(),
          List.generate(20, (i) => i + 1),
        );
        expect(itens.where((i) => i.ehInstrucao).length, 6, reason: carta.id);
        expect(itens.where((i) => !i.ehInstrucao).length, 14, reason: carta.id);
        // Instruções fixas por carta, como na carta física.
        expect(
          perfilItensDaCarta(carta).map((i) => i.texto).toList(),
          itens.map((i) => i.texto).toList(),
        );
      }
      // Posições variam entre cartas, sem padrão único.
      final padroes = {
        for (final carta in perfilCartas)
          perfilItensDaCarta(carta)
              .where((i) => i.ehInstrucao)
              .map((i) => i.numero)
              .join(','),
      };
      expect(padroes.length, greaterThan(60));
    });

    test('ids únicos e resposta preenchida', () {
      expect(perfilCartas.map((c) => c.id).toSet().length, 400);
      expect(perfilCartas.every((c) => c.resposta.trim().isNotEmpty), isTrue);
      expect(
        perfilCartas
            .map((c) => perfilNormalizarPalpite(c.resposta))
            .toSet()
            .length,
        400,
      );
    });

    test('toda carta tem imagem da resposta versionada, sem repetir', () {
      // Confere o base64 versionado: em checkout limpo (CI) o
      // .webp só nasce quando o teste de materialização roda, e
      // a ordem dos arquivos de teste não é garantida.
      final vistos = <int>{};
      for (final carta in perfilCartas) {
        final arquivo = File(
          'assets/images/perfil/midia-b64/respostas/${carta.imagem}.b64',
        );
        expect(arquivo.existsSync(), isTrue, reason: carta.imagem);
        expect(arquivo.lengthSync(), greaterThan(4000), reason: carta.imagem);
        // Nenhuma imagem repetida entre cartas (hash FNV dos bytes).
        var hash = 0x811c9dc5;
        for (final byte in arquivo.readAsBytesSync()) {
          hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
        }
        expect(vistos.add(hash), isTrue, reason: carta.imagem);
      }
      expect(vistos.length, 400);
    });
  });

  group('registro no app', () {
    test('catálogo, guia e trilhas do PERFIL registrados', () {
      expect(JogoTurmora.values.length, 9);
      expect(JogoTurmora.perfil.nome, 'PERFIL');
      expect(JogoTurmora.perfil.slug, 'perfil');
      expect(gameGuideBySlug('perfil'), perfilGuide);
      expect(perfilGuide.capa, 'assets/images/perfil/capa.webp');
      for (final momento in [
        MomentoSonoro.escrita,
        MomentoSonoro.votacao,
        MomentoSonoro.revelacao,
        MomentoSonoro.podio,
      ]) {
        expect(
          ServicoDeSom.arquivoTrilha('perfil', momento),
          isNotNull,
          reason: '$momento',
        );
      }
    });

    test('configuração padrão é a ficha de 20 dicas', () {
      const config = PerfilConfig();
      expect(config.sanitized().dicasPorCarta, 20);
      expect(config.sanitized().categorias.length, 4);
      expect(PerfilConfig.fromJson(config.toJson()).dicasPorCarta, 20);
    });
  });

  group('telas em pé', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<void> pumpEmPe(WidgetTester tester, Widget tela) async {
      tester.view.physicalSize = const Size(390, 844) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(debugShowCheckedModeBanner: false, home: tela),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('configuração do baralho abre sem corte', (tester) async {
      await pumpEmPe(tester, const PerfilSetupScreen());
      expect(find.text('PERFIL'), findsOneWidget);
      expect(find.textContaining('Pegar o baralho'), findsOneWidget);
      expect(find.text('Pessoa'), findsOneWidget);
      expect(find.text('Ano'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('carta completa: categoria, resposta e dicas', (tester) async {
      await pumpEmPe(
        tester,
        const PerfilCartasScreen(config: PerfilConfig(), seed: 7),
      );
      // Frente da carta: imagem, categoria e resposta.
      expect(find.textContaining('Toque para virar'), findsOneWidget);
      expect(find.textContaining('usadas 0'), findsOneWidget);
      expect(find.textContaining('Acertou! Próxima carta'), findsOneWidget);
      // Toque vira a carta: as 20 dicas/instruções, sem rolagem.
      await tester.tapAt(const Offset(195, 360));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsWidgets);
      expect(find.text('20'), findsOneWidget);
      expect(find.byType(ListView), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('próxima carta troca a ficha sem repetir', (tester) async {
      await pumpEmPe(
        tester,
        const PerfilCartasScreen(config: PerfilConfig(), seed: 7),
      );
      expect(find.textContaining('Carta 1 de'), findsOneWidget);
      await tester.tap(find.textContaining('Acertou! Próxima carta'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Carta 2 de'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
