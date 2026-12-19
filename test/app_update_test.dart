import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mansao_dos_segredos/services/app_update_service.dart';
import 'package:mansao_dos_segredos/ui/update_modal.dart';

/// Atualização bloqueante + tour de novidades (regra do Cainã,
/// 2026-12-17): havendo atualização, modal em tela cheia sem
/// fechar/pular e app bloqueado até atualizar; depois de atualizar,
/// tour do que mudou uma única vez. Sem atualização, nada bloqueia.
void main() {
  group('comparação de versões', () {
    test('iguais, mais nova e mais antiga', () {
      expect(AppUpdateService.compareVersions('3.6.0+29', '3.6.0+29'), 0);
      expect(
        AppUpdateService.compareVersions('3.6.0+29', '3.5.0+28'),
        greaterThan(0),
      );
      expect(
        AppUpdateService.compareVersions('3.5.9+99', '3.6.0+1'),
        lessThan(0),
      );
      expect(
        AppUpdateService.compareVersions('4.0.0', '3.9.9+99'),
        greaterThan(0),
      );
      expect(
        AppUpdateService.compareVersions('3.6.1', '3.6.0'),
        greaterThan(0),
      );
    });

    test('build desempata e formatos tolerantes não quebram', () {
      expect(
        AppUpdateService.compareVersions('3.6.0+30', '3.6.0+29'),
        greaterThan(0),
      );
      expect(AppUpdateService.compareVersions('v3.6.0', '3.6.0+0'), 0);
      expect(AppUpdateService.compareVersions('3.6', '3.6.0'), 0);
      expect(AppUpdateService.compareVersions('lixo', '3.6.0'), lessThan(0));
    });

    test('4.1.1+37 é atualização do build 505 e da 4.1.0+36', () {
      // Teste do ChatGPT restaurado e atualizado (2026-12-19): a
      // reconciliação Muse × ChatGPT subiu para 4.1.1+37 para o app
      // instalado (4.0.1+36 do build 505, ou 4.1.0+36) detectar a
      // atualização e o CI não rejeitar versão duplicada.
      expect(
        AppUpdateService.compareVersions('4.1.1+37', '4.0.1+36'),
        greaterThan(0),
      );
      expect(
        AppUpdateService.compareVersions('4.1.1+37', '4.1.0+36'),
        greaterThan(0),
      );
      expect(AppUpdateService.compareVersions('4.0.0+35', '4.0.0+35'), 0);
    });

    test('versão mínima da sala (gancho)', () {
      expect(
        AppUpdateService.versaoAtendeMinimo('3.6.0+29', '3.6.0+29'),
        isTrue,
      );
      expect(
        AppUpdateService.versaoAtendeMinimo('3.7.0+30', '3.6.0+29'),
        isTrue,
      );
      expect(
        AppUpdateService.versaoAtendeMinimo('3.5.0+28', '3.6.0+29'),
        isFalse,
      );
    });

    test('resumo e imagem saem do texto da release', () {
      const body = '''
Turmora-Version: 3.7.0+30
Turmora-Image: https://example.com/capa.png

## Novidades
- **Stop!** chegou ao catálogo.
- Correções de som.
''';
      expect(
        AppUpdateService.resumoDaRelease(body),
        'Novidades Stop! chegou ao catálogo. Correções de som.',
      );
      expect(
        AppUpdateService.imagemDaRelease(body),
        'https://example.com/capa.png',
      );
      expect(
        AppUpdateService.resumoDaRelease('Turmora-Version: 3.7.0+30'),
        isNull,
      );
      expect(AppUpdateService.imagemDaRelease('sem imagem'), isNull);
      expect(
        AppUpdateService.imagemDaRelease('Turmora-Image: http://inseguro'),
        isNull,
      );
    });
  });

  group('tour de novidades: decisão', () {
    test('após atualizar de 3.5 para 3.6, mostra o tour do Stop', () {
      final paginas = paginasTourPendentes(
        versaoInstalada: '3.6.0+29',
        ultimaVersaoVista: '3.5.0+28',
      );
      expect(paginas, isNotEmpty);
      expect(paginas.first.titulo, contains('Stop'));
    });

    test('mesma versão já vista não repete', () {
      expect(
        paginasTourPendentes(
          versaoInstalada: '3.6.0+29',
          ultimaVersaoVista: '3.6.0+29',
        ),
        isEmpty,
      );
    });

    test('sem registro anterior mostra só o tour da versão instalada', () {
      expect(
        paginasTourPendentes(
          versaoInstalada: '3.6.0+29',
          ultimaVersaoVista: null,
        ),
        isNotEmpty,
      );
      // Instalação nova numa versão futura sem tour próprio: nada.
      expect(
        paginasTourPendentes(
          versaoInstalada: '9.9.9+1',
          ultimaVersaoVista: null,
        ),
        isEmpty,
      );
    });

    test('downgrade e versão sem conteúdo não mostram tour', () {
      expect(
        paginasTourPendentes(
          versaoInstalada: '3.5.0+28',
          ultimaVersaoVista: '3.6.0+29',
        ),
        isEmpty,
      );
      // 3.6.1 e 3.6.2 têm tour próprio; versão sem conteúdo não mostra.
      expect(
        paginasTourPendentes(
          versaoInstalada: '3.6.1+30',
          ultimaVersaoVista: '3.6.0+29',
        ),
        isNotEmpty,
      );
      expect(
        paginasTourPendentes(
          versaoInstalada: '3.6.2+31',
          ultimaVersaoVista: '3.6.1+30',
        ),
        isNotEmpty,
      );
      expect(
        paginasTourPendentes(
          versaoInstalada: '3.6.3+32',
          ultimaVersaoVista: '3.6.2+31',
        ),
        isEmpty,
      );
    });

    test('tour 3.6.2 conta o ajuste do Complete a frase', () {
      final paginas = paginasTourPendentes(
        versaoInstalada: '3.6.2+31',
        ultimaVersaoVista: '3.6.1+30',
      );
      final texto = paginas.map((p) => '${p.titulo} ${p.texto}').join(' ');
      // Confrontos deitados + regras novas do Cainã (2026-12-17).
      expect(texto, contains('deitados'));
      expect(texto, contains('só corre enquanto você escreve'));
      expect(texto, contains('todo mundo confirmar'));
      expect(texto, contains('Enviou, travou'));
      expect(texto, contains('não dá para editar depois'));
      expect(texto, contains('cores voltaram'));
      expect(texto, contains('cards coloridos'));
    });

    test('pular da 3.6.1 para a 4.0.0 mostra tudo em ordem, sem perder '
        'as páginas dos jogos da noite', () {
      final paginas = paginasTourPendentes(
        versaoInstalada: '4.0.0+35',
        ultimaVersaoVista: '3.6.1+30',
      );
      final titulos = paginas.map((p) => p.titulo).toList();
      // Primeiro o ajuste do Complete a frase (3.6.2)...
      expect(titulos.first, contains('Confrontos deitados'));
      // ...depois cada jogo da noite, na ordem das versões.
      final ordem = [
        titulos.indexWhere((t) => t.contains('Desenho')),
        titulos.indexWhere((t) => t.contains('Impostor')),
        titulos.indexWhere((t) => t.contains('Mímica')),
        titulos.indexWhere((t) => t.contains('Quem sou eu')),
      ];
      expect(ordem, everyElement(greaterThan(0)));
      expect(ordem, orderedEquals([...ordem]..sort()));
      // Nenhuma página da noite foi removida.
      for (final versao in ['3.7.0', '3.8.0', '3.9.0', '4.0.0']) {
        expect(tourPorVersao[versao], isNotEmpty, reason: versao);
      }
    });

    test('persistência: aparece uma vez após atualizar e não repete', () async {
      SharedPreferences.setMockInitialValues({
        chaveUltimaVersaoVista: '3.5.0+28',
      });
      final prefs = await SharedPreferences.getInstance();

      final primeira = await tourPendente(
        versaoInstalada: '3.6.0+29',
        prefs: prefs,
      );
      expect(primeira, isNotNull);
      // Ainda não concluiu: continua pendente (fechar no meio volta).
      expect(
        await tourPendente(versaoInstalada: '3.6.0+29', prefs: prefs),
        isNotNull,
      );

      await marcarTourVisto('3.6.0+29', prefs: prefs);
      expect(
        await tourPendente(versaoInstalada: '3.6.0+29', prefs: prefs),
        isNull,
      );
    });

    test(
      'versão sem tour registra a vista para a próxima atualização',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        expect(
          await tourPendente(versaoInstalada: '9.9.9+1', prefs: prefs),
          isNull,
        );
        expect(prefs.getString(chaveUltimaVersaoVista), '9.9.9+1');
      },
    );
  });

  group('modal bloqueante', () {
    final update = AppUpdate(
      version: '3.7.0+30',
      releaseName: 'Turmora 3.7.0 — novidades',
      downloadUri: Uri.parse('https://github.com/exemplo/Turmora.apk'),
      apkSize: 140 * 1024 * 1024,
      summary: 'Stop! chegou ao catálogo.',
    );

    Future<void> abrirModal(
      WidgetTester tester, {
      required BaixarApkAtualizacao baixar,
      required InstalarApkAtualizacao instalar,
    }) async {
      tester.view.physicalSize = const Size(480, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => mostrarModalAtualizacaoBloqueante(
                    context,
                    update: update,
                    baixar: baixar,
                    instalar: instalar,
                  ),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    testWidgets('aparece com imagem, versão e resumo, sem fechar/pular', (
      tester,
    ) async {
      await abrirModal(
        tester,
        baixar: (_, {required onProgress}) async => File('/tmp/x.apk'),
        instalar: (_) async => ApkInstallResult.launched,
      );

      expect(find.byType(ModalAtualizacaoBloqueante), findsOneWidget);
      expect(find.text('ATUALIZAÇÃO DISPONÍVEL'), findsOneWidget);
      expect(find.textContaining('3.7.0'), findsWidgets);
      expect(find.text('Stop! chegou ao catálogo.'), findsOneWidget);
      expect(find.textContaining('Baixar e atualizar'), findsOneWidget);
      // Sem saída: nada de Depois/Fechar/Pular.
      expect(find.text('Depois'), findsNothing);
      expect(find.text('Fechar'), findsNothing);
      expect(find.textContaining('Pular'), findsNothing);
    });

    testWidgets('não fecha no voltar nem tocando fora', (tester) async {
      await abrirModal(
        tester,
        baixar: (_, {required onProgress}) async => File('/tmp/x.apk'),
        instalar: (_) async => ApkInstallResult.launched,
      );

      // Toque fora (canto da tela/barrier).
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byType(ModalAtualizacaoBloqueante), findsOneWidget);

      // Voltar do Android.
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      await navigator.maybePop();
      await tester.pumpAndSettle();
      expect(find.byType(ModalAtualizacaoBloqueante), findsOneWidget);
    });

    testWidgets('baixar mostra progresso e abre o instalador', (tester) async {
      var instalou = false;
      await abrirModal(
        tester,
        baixar: (_, {required onProgress}) async {
          onProgress(0.5);
          onProgress(1);
          return File('/tmp/Turmora-update.apk');
        },
        instalar: (_) async {
          instalou = true;
          return ApkInstallResult.launched;
        },
      );

      await tester.tap(find.textContaining('Baixar e atualizar'));
      await tester.pumpAndSettle();

      expect(instalou, isTrue);
      expect(find.textContaining('Confirme a instalação'), findsOneWidget);
      expect(find.text('Abrir o instalador novamente'), findsOneWidget);
      // Continua bloqueado até atualizar de verdade.
      expect(find.byType(ModalAtualizacaoBloqueante), findsOneWidget);
    });

    testWidgets(
      'falha no download mostra erro e tentar de novo, sem desbloquear',
      (tester) async {
        var tentativas = 0;
        await abrirModal(
          tester,
          baixar: (_, {required onProgress}) async {
            tentativas++;
            if (tentativas == 1) throw const SocketException('sem rede');
            onProgress(1);
            return File('/tmp/Turmora-update.apk');
          },
          instalar: (_) async => ApkInstallResult.launched,
        );

        await tester.tap(find.textContaining('Baixar e atualizar'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('download não foi concluído'),
          findsOneWidget,
        );
        expect(find.text('Tentar de novo'), findsOneWidget);
        expect(find.byType(ModalAtualizacaoBloqueante), findsOneWidget);

        await tester.tap(find.text('Tentar de novo'));
        await tester.pumpAndSettle();
        expect(tentativas, 2);
        expect(find.textContaining('Confirme a instalação'), findsOneWidget);
      },
    );

    testWidgets(
      'falha no instalador mostra erro e tentar de novo sem baixar de novo '
      'nem desbloquear',
      (tester) async {
        var downloads = 0;
        var chamadasInstalador = 0;
        await abrirModal(
          tester,
          baixar: (_, {required onProgress}) async {
            downloads++;
            onProgress(1);
            return File('/tmp/Turmora-update.apk');
          },
          instalar: (_) async {
            chamadasInstalador++;
            if (chamadasInstalador == 1) {
              throw StateError('instalador indisponível');
            }
            return ApkInstallResult.launched;
          },
        );

        await tester.tap(find.textContaining('Baixar e atualizar'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Não foi possível abrir o instalador'),
          findsOneWidget,
        );
        expect(find.text('Tentar de novo'), findsOneWidget);
        // Erro não desbloqueia: modal continua na tela, sem saída.
        expect(find.byType(ModalAtualizacaoBloqueante), findsOneWidget);
        expect(find.text('Depois'), findsNothing);
        expect(find.text('Fechar'), findsNothing);

        await tester.tap(find.text('Tentar de novo'));
        await tester.pumpAndSettle();
        // O APK já tinha baixado: tenta só o instalador, sem baixar tudo.
        expect(downloads, 1);
        expect(chamadasInstalador, 2);
        expect(find.textContaining('Confirme a instalação'), findsOneWidget);
        expect(find.byType(ModalAtualizacaoBloqueante), findsOneWidget);
      },
    );

    testWidgets('permissão do Android é explicada e dá para concluir', (
      tester,
    ) async {
      var chamadasInstalador = 0;
      await abrirModal(
        tester,
        baixar: (_, {required onProgress}) async {
          onProgress(1);
          return File('/tmp/Turmora-update.apk');
        },
        instalar: (_) async {
          chamadasInstalador++;
          return chamadasInstalador == 1
              ? ApkInstallResult.permissionRequired
              : ApkInstallResult.launched;
        },
      );

      await tester.tap(find.textContaining('Baixar e atualizar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('pediu permissão'), findsOneWidget);
      expect(find.text('Já permiti, instalar agora'), findsOneWidget);

      await tester.tap(find.text('Já permiti, instalar agora'));
      await tester.pumpAndSettle();
      expect(chamadasInstalador, 2);
      expect(find.textContaining('Confirme a instalação'), findsOneWidget);
    });
  });

  group('tour na tela', () {
    Future<void> abrirApp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(480, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => mostrarTourSePendente(
                    context,
                    versaoInstalada: '3.6.0+29',
                  ),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('após atualizar aparece, avança no toque e conclui uma vez', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        chaveUltimaVersaoVista: '3.5.0+28',
      });
      await abrirApp(tester);
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      expect(find.byType(TourNovidades), findsOneWidget);
      expect(find.textContaining('Stop'), findsWidgets);

      // Avança tocando na tela até a última página e conclui.
      final total = tourPorVersao['3.6.0']!.length;
      for (var i = 0; i < total - 1; i++) {
        await tester.tap(find.text('Próximo'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Começar a jogar'), findsOneWidget);
      await tester.tap(find.text('Começar a jogar'));
      await tester.pumpAndSettle();
      expect(find.byType(TourNovidades), findsNothing);

      // Segunda abertura: não repete.
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.byType(TourNovidades), findsNothing);
    });

    testWidgets('sem atualização (versão já vista) nada bloqueia', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        chaveUltimaVersaoVista: '3.6.0+29',
      });
      await abrirApp(tester);
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.byType(TourNovidades), findsNothing);
      expect(find.byType(ModalAtualizacaoBloqueante), findsNothing);
      expect(find.text('abrir'), findsOneWidget);
    });
  });
}
