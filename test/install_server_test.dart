/// Servidor local de instalação da Turmora: página própria e APK
/// embutido na Wi-Fi, sem reserva externa.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:mansao_dos_segredos/multiplayer/install_server.dart';

Future<(int, String, HttpHeaders)> _get(
  int port,
  String path, {
  Map<String, String> headers = const {},
}) async {
  final http = HttpClient();
  try {
    final request = await http.get('127.0.0.1', port, path);
    headers.forEach(request.headers.set);
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    return (response.statusCode, body, response.headers);
  } finally {
    http.close(force: true);
  }
}

void main() {
  test('servidor avulso serve página própria e APK local', () async {
    final server = TurmoraInstallServer(
      installerApk: Uint8List.fromList([
        0x54,
        0x55,
        0x52,
        0x4d,
        0x4f,
        0x52,
        0x41,
      ]),
      port: 0,
    );
    await server.start();
    addTearDown(server.stop);

    final (status, page, _) = await _get(server.actualPort, '/install');
    expect(status, HttpStatus.ok);
    expect(page, contains('TURMORA'));
    expect(page, contains('Baixar APK da Turmora'));
    expect(page, contains('href="/download"'));
    expect(page, contains('width=device-width'));
    expect(page, contains('min(92vw,560px)')); // celular e tablet
    expect(page, isNot(contains('github.com')));
    expect(page, isNot(contains('Código da sala')));

    final http = HttpClient();
    addTearDown(() => http.close(force: true));
    final request = await http.get('127.0.0.1', server.actualPort, '/download');
    final response = await request.close();
    expect(response.statusCode, HttpStatus.ok);
    expect(
      response.headers.contentType?.mimeType,
      'application/vnd.android.package-archive',
    );
    expect(response.headers.value(HttpHeaders.acceptRangesHeader), 'bytes');
    final bytes = await response.fold<List<int>>(
      <int>[],
      (all, chunk) => all..addAll(chunk),
    );
    expect(bytes, [0x54, 0x55, 0x52, 0x4d, 0x4f, 0x52, 0x41]);

    // Retomada do download no tablet: Range devolve só o trecho.
    final rangeRequest = await http.get(
      '127.0.0.1',
      server.actualPort,
      '/download',
    );
    rangeRequest.headers.set(HttpHeaders.rangeHeader, 'bytes=4-');
    final rangeResponse = await rangeRequest.close();
    expect(rangeResponse.statusCode, HttpStatus.partialContent);
    expect(
      rangeResponse.headers.value(HttpHeaders.contentRangeHeader),
      'bytes 4-6/7',
    );
    final tail = await rangeResponse.fold<List<int>>(
      <int>[],
      (all, chunk) => all..addAll(chunk),
    );
    expect(tail, [0x4f, 0x52, 0x41]);
  });

  test(
    'porta padrão ocupada cai para porta local livre, não externa',
    () async {
      final ocupante = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => ocupante.close(force: true));
      final server = TurmoraInstallServer(
        installerApk: Uint8List.fromList([1, 2, 3]),
        port: ocupante.port,
      );
      await server.start();
      addTearDown(server.stop);
      expect(server.actualPort, isNot(ocupante.port));
      final (status, page, _) = await _get(server.actualPort, '/install');
      expect(status, HttpStatus.ok);
      expect(page, contains('TURMORA'));
    },
  );
}
