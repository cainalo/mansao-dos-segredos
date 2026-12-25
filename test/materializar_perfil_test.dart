/// Materializa as mídias binárias do PERFIL a partir do base64
/// versionado (capa, 4 categorias, 400 imagens das respostas e
/// 4 trilhas), no mesmo esquema do DEVANEIO/GOLPE: o conector de
/// entrega só sobe texto, então o CI roda este teste antes de
/// compilar e os binários nascem em disco.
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
  test('materializa capa, categorias, respostas e trilhas do PERFIL', () {
    const base = 'assets/images/perfil/midia-b64';
    for (final nome in ['capa', 'pessoa', 'lugar', 'coisa', 'ano']) {
      _materializar('$base/$nome.webp.b64', 'assets/images/perfil/$nome.webp');
      expect(
        File('assets/images/perfil/$nome.webp').lengthSync(),
        greaterThan(0),
        reason: nome,
      );
    }
    for (var i = 1; i <= 400; i++) {
      final nome = 'perfil-carta-${i.toString().padLeft(2, '0')}.webp';
      _materializar(
        '$base/respostas/$nome.b64',
        'assets/images/perfil/respostas/$nome',
      );
      expect(
        File('assets/images/perfil/respostas/$nome').lengthSync(),
        greaterThan(4000),
        reason: nome,
      );
    }
    for (final trilha in ['escrita', 'votacao', 'revelacao', 'podio']) {
      _materializar(
        '$base/perfil_$trilha.ogg.b64',
        'assets/audio/perfil_$trilha.ogg',
      );
      expect(
        File('assets/audio/perfil_$trilha.ogg').lengthSync(),
        greaterThan(0),
        reason: trilha,
      );
    }
  });
}
