/// Materializa as mídias binárias do GOLPE e o fundo caverna da
/// Turmora a partir do base64 versionado (capa, 10 personagens,
/// 4 trilhas e fundo), no mesmo esquema do DEVANEIO: o conector
/// de entrega só sobe texto, então o CI roda este teste antes de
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
  test('materializa capa, personagens, trilhas e fundo caverna', () {
    const base = 'assets/images/golpe/midia-b64';
    _materializar('$base/capa.webp.b64', 'assets/images/golpe/capa.webp');
    for (final papel in [
      'duque',
      'assassino',
      'capitao',
      'embaixador',
      'condessa',
      'inquisidor',
      'especulador',
      'burocrata',
      'bobo',
      'socialista',
    ]) {
      _materializar(
        '$base/$papel.webp.b64',
        'assets/images/golpe/papeis/$papel.webp',
      );
      expect(
        File('assets/images/golpe/papeis/$papel.webp').lengthSync(),
        greaterThan(0),
        reason: papel,
      );
    }
    for (final trilha in ['escrita', 'votacao', 'revelacao', 'podio']) {
      _materializar(
        '$base/golpe_$trilha.ogg.b64',
        'assets/audio/golpe_$trilha.ogg',
      );
      expect(
        File('assets/audio/golpe_$trilha.ogg').lengthSync(),
        greaterThan(0),
        reason: trilha,
      );
    }
    _materializar(
      'assets/images/turmora/midia-b64/fundo-caverna.webp.b64',
      'assets/images/turmora/fundo-caverna.webp',
    );
    expect(
      File('assets/images/turmora/fundo-caverna.webp').lengthSync(),
      greaterThan(0),
    );
    // Logo opção 4 (redemoinho com T) escolhida pelo Cainã:
    // logo no app, ícone adaptativo e mipmaps legados.
    const logoBase = 'assets/images/turmora/midia-b64';
    _materializar(
      '$logoBase/logo-redemoinho.webp.b64',
      'assets/images/turmora/logo-redemoinho.webp',
    );
    _materializar(
      '$logoBase/turmora_logo_foreground.png.b64',
      'android/app/src/main/res/drawable/turmora_logo_foreground.png',
    );
    for (final densidade in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      _materializar(
        '$logoBase/ic_launcher-$densidade.png.b64',
        'android/app/src/main/res/mipmap-$densidade/ic_launcher.png',
      );
    }
    expect(
      File('assets/images/turmora/logo-redemoinho.webp').lengthSync(),
      greaterThan(0),
    );
  });
}
