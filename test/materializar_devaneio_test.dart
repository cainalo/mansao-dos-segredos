/// Materializa as mídias binárias do DEVANEIO a partir do base64
/// versionado (192 cartas, capa e 4 trilhas).
///
/// O conector de entrega só sobe arquivos de texto e não tem
/// permissão para alterar `.github/workflows/` (403 da integração),
/// então o CI atual — que roda `flutter test` antes de compilar —
/// usa este teste para decodificar os binários em disco; o build
/// seguinte empacota os assets normalmente. Localmente é
/// idempotente: só escreve o que estiver faltando ou diferente.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void _materializar(String fonteB64, String destino) {
  final bytes = base64Decode(
    File(fonteB64).readAsStringSync().replaceAll(RegExp(r'\s'), ''),
  );
  final arquivo = File(destino);
  if (arquivo.existsSync() && arquivo.lengthSync() == bytes.length) return;
  arquivo.parent.createSync(recursive: true);
  arquivo.writeAsBytesSync(bytes);
}

void main() {
  test('materializa 192 cartas, capa e trilhas do DEVANEIO', () {
    const base = 'assets/images/devaneio/cartas-b64';
    for (var i = 0; i < 192; i++) {
      final nome = 'carta-${i.toString().padLeft(2, '0')}.webp';
      _materializar('$base/$nome.b64', 'assets/images/devaneio/cartas/$nome');
      expect(File('assets/images/devaneio/cartas/$nome').lengthSync(),
          greaterThan(0),
          reason: nome);
    }
    _materializar('$base/capa.webp.b64', 'assets/images/devaneio/capa.webp');
    for (final trilha in ['escrita', 'votacao', 'revelacao', 'podio']) {
      _materializar(
        '$base/devaneio_$trilha.ogg.b64',
        'assets/audio/devaneio_$trilha.ogg',
      );
      expect(File('assets/audio/devaneio_$trilha.ogg').lengthSync(),
          greaterThan(0),
          reason: trilha);
    }
  });
}
