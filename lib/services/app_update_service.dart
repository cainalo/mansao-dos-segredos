/// Verifica releases oficiais da Turmora e instala o APK pelo instalador
/// nativo do Android, preservando a assinatura da aplicação.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.releaseName,
    required this.downloadUri,
    required this.apkSize,
  });
  final String version;
  final String releaseName;
  final Uri downloadUri;
  final int apkSize;
}

enum ApkInstallResult { launched, permissionRequired }

class AppUpdateService {
  static const _releaseApi =
      'https://api.github.com/repos/cainalo/mansao-dos-segredos/releases/latest';
  static const _channel = MethodChannel('turmora/update_installer');

  Future<AppUpdate?> checkForUpdate() async {
    if (!Platform.isAndroid) return null;
    final installed = await PackageInfo.fromPlatform();
    final current = '${installed.version}+${installed.buildNumber}';
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(_releaseApi));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.userAgentHeader, 'Turmora-Android-Updater');
      final response = await request.close().timeout(
        const Duration(seconds: 25),
      );
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'O servidor de atualizações respondeu ${response.statusCode}.',
        );
      }
      final payload = jsonDecode(
        await utf8.decoder.bind(response).join(),
      ) as Map<String, dynamic>;
      final description = payload['body'] as String? ?? '';
      final match = RegExp(
        r'Turmora-Version:\s*(\d+\.\d+\.\d+\+\d+)',
        caseSensitive: false,
      ).firstMatch(description);
      if (match == null) return null;
      final latest = match.group(1)!;
      if (_compareVersions(latest, current) <= 0) return null;

      final assets = (payload['assets'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) => item.map((key, value) => MapEntry(key.toString(), value)),
          )
          .toList();
      Map<String, Object?>? apk;
      for (final asset in assets) {
        if (asset['name'] == 'Turmora.apk') {
          apk = asset;
          break;
        }
      }
      if (apk == null) {
        throw const FormatException(
          'A release mais recente ainda não contém o APK.',
        );
      }
      final uri = Uri.tryParse(apk['browser_download_url'] as String? ?? '');
      if (uri == null || uri.scheme != 'https' || uri.host != 'github.com') {
        throw const FormatException('O endereço do APK não é válido.');
      }
      return AppUpdate(
        version: latest,
        releaseName: payload['name'] as String? ?? 'Atualização Turmora',
        downloadUri: uri,
        apkSize: apk['size'] as int? ?? 0,
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<File> downloadApk(
    AppUpdate update, {
    required void Function(double progress) onProgress,
  }) async {
    final directory = await getTemporaryDirectory();
    final updateDirectory = Directory('${directory.path}/updates');
    await updateDirectory.create(recursive: true);
    final file = File('${updateDirectory.path}/Turmora-update.apk');
    if (await file.exists()) await file.delete();

    final client = HttpClient();
    try {
      final request = await client.getUrl(update.downloadUri);
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'Turmora-Android-Updater',
      );
      final response = await request.close().timeout(
        const Duration(seconds: 45),
      );
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'Não foi possível baixar o APK (${response.statusCode}).',
        );
      }
      final total = response.contentLength;
      var received = 0;
      final sink = file.openWrite();
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) {
            onProgress((received / total).clamp(0.0, 1.0).toDouble());
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      if (!await file.exists() || await file.length() == 0) {
        throw const FileSystemException(
          'O arquivo de atualização ficou vazio.',
        );
      }
      onProgress(1);
      return file;
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  Future<ApkInstallResult> installApk(File apk) async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('A instalação direta está disponível no Android.');
    }
    final canInstall =
        await _channel.invokeMethod<bool>('canInstallApk') ?? false;
    if (!canInstall) {
      await _channel.invokeMethod<void>('openInstallPermission');
      return ApkInstallResult.permissionRequired;
    }
    await _channel.invokeMethod<bool>('installApk', {'path': apk.path});
    return ApkInstallResult.launched;
  }

  static int _compareVersions(String left, String right) {
    List<int> parse(String version) {
      final parts = version.split('+');
      final numbers = parts.first
          .split('.')
          .map((part) => int.parse(part))
          .toList();
      while (numbers.length < 3) {
        numbers.add(0);
      }
      numbers.add(parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0);
      return numbers;
    }

    final a = parse(left);
    final b = parse(right);
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return a[index].compareTo(b[index]);
    }
    return 0;
  }
}
