/// BAIXAR APP nunca cai no GitHub: o QR da home aponta para a
/// página própria servida pelo celular anfitrião na Wi-Fi, e o
/// download entrega o APK embutido (celular e tablet).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:mansao_dos_segredos/multiplayer/protocol.dart';
import 'package:mansao_dos_segredos/ui/brand.dart';
import 'package:mansao_dos_segredos/ui/home_screen.dart';

void main() {
  test('QR de instalação avulso é endereço local /install', () {
    final url = installUrl(host: '192.168.0.10', port: 8765);
    expect(url, 'http://192.168.0.10:8765/install');
    expect(url, isNot(contains('github')));
    // Com sala, o código continua viajando no QR.
    expect(
      installUrl(host: '192.168.0.10', code: 'weqv'),
      'http://192.168.0.10:8765/install?code=WEQV',
    );
  });

  test('home não codifica página externa no QR de baixar', () {
    final home = File('lib/ui/home_screen.dart').readAsStringSync();
    expect(home, isNot(contains('github.com')));
    expect(home, contains('TurmoraInstallServer'));
    expect(home, contains('installUrl(host: ip'));
  });

  for (final tamanho in const [
    Size(390, 844),
    Size(360, 800),
    Size(844, 390),
    Size(1180, 820), // tablet deitado
    Size(820, 1180), // tablet em pé
  ]) {
    testWidgets(
      'diálogo BAIXAR APP cabe em ${tamanho.width}x${tamanho.height}',
      (tester) async {
        tester.view.physicalSize = tamanho * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: turmoraTheme(),
            home: const Scaffold(
              backgroundColor: TurmoraColors.background,
              body: BaixarTurmoraDialog(
                installData: 'http://192.168.0.10:8765/install',
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.text('Compartilhe o aplicativo'), findsOneWidget);
        expect(find.textContaining('tablet'), findsOneWidget);
        final dialog = tester.widget<BaixarTurmoraDialog>(
          find.byType(BaixarTurmoraDialog),
        );
        expect(dialog.installData, 'http://192.168.0.10:8765/install');
        expect(dialog.installData, isNot(contains('github')));
        final rect = tester.getRect(find.byType(QrImageView));
        expect(rect.bottom, lessThanOrEqualTo(tamanho.height));
        expect(rect.right, lessThanOrEqualTo(tamanho.width));
      },
    );
  }

  testWidgets('sem rede local, avisa e não mostra QR externo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: turmoraTheme(),
        home: const Scaffold(
          backgroundColor: TurmoraColors.background,
          body: BaixarTurmoraDialog(installData: null),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(QrImageView), findsNothing);
    expect(find.textContaining('Wi-Fi'), findsWidgets);
  });
}
