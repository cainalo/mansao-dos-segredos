/// QR da sala (ambiente da noite) inteiro, sem rolagem nem corte:
/// captura do Cainã em 2026-12-19 mostrou o QR cortado embaixo.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:mansao_dos_segredos/ui/brand.dart';
import 'package:mansao_dos_segredos/ui/host_room_screen.dart';

void main() {
  const tamanhos = <Size>[
    Size(360, 800),
    Size(390, 844),
    Size(412, 915),
    Size(360, 640),
    Size(844, 390),
    Size(800, 360),
    Size(915, 412),
  ];

  for (final tamanho in tamanhos) {
    testWidgets('QR inteiro em ${tamanho.width}x${tamanho.height}', (
      tester,
    ) async {
      tester.view.physicalSize = tamanho * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final deitado = tamanho.width > tamanho.height;
      await tester.pumpWidget(
        MaterialApp(
          theme: turmoraTheme(),
          home: Scaffold(
            backgroundColor: TurmoraColors.background,
            body: Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                height: tamanho.height * (deitado ? 0.96 : 0.94),
                child: const QrSalaFolha(
                  code: 'WEQV',
                  joinData: 'http://192.168.0.10:8765/join?code=WEQV',
                  installData: 'http://192.168.0.10:8765/install?code=WEQV',
                  hostIp: '192.168.0.10',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.text('A turma entra por aqui'), findsOneWidget);
      expect(find.text('WEQV'), findsOneWidget);
      expect(find.text('Entrar na sala'), findsOneWidget);
      expect(find.text('Instalar o app'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsNothing);
      final qr = tester.getRect(find.byType(QrImageView).last);
      expect(qr.top, greaterThanOrEqualTo(0));
      expect(qr.left, greaterThanOrEqualTo(0));
      expect(qr.bottom, lessThanOrEqualTo(tamanho.height));
      expect(qr.right, lessThanOrEqualTo(tamanho.width));
      expect(qr.width, greaterThanOrEqualTo(140));
      // Trocar para o QR de instalação também cabe.
      await tester.tap(find.text('Instalar o app'));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      final qrInstalar = tester.getRect(find.byType(QrImageView).last);
      expect(qrInstalar.bottom, lessThanOrEqualTo(tamanho.height));
    });
  }
}
