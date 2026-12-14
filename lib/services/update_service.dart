/// Consulta a última versão publicada e oferece o APK oficial da Turmora.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class TurmoraUpdate {
  const TurmoraUpdate({
    required this.currentVersion,
    required this.latestVersion,
    required this.downloadUrl,
    required this.releaseUrl,
    required this.releaseName,
  });

  final String currentVersion;
  final String latestVersion;
  final String downloadUrl;
  final String releaseUrl;
  final String releaseName;

  bool get available => _compareVersions(latestVersion, currentVersion) > 0;

  static Future<TurmoraUpdate?> check() async {
    final info = await PackageInfo.fromPlatform();
    final response = await http.get(
      Uri.parse('https://api.github.com/repos/cainalo/mansao-dos-segredos/releases/latest'),
      headers: const {
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      },
    ).timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw Exception('Não foi possível consultar as atualizações.');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final body = data['body'] as String? ?? '';
    final match = RegExp(r'App version:\s*([0-9]+\.[0-9]+\.[0-9]+(?:\+[0-9]+)?)')
        .firstMatch(body);
    if (match == null) return null;

    final assets = (data['assets'] as List? ?? const [])
        .whereType<Map<String, dynamic>>();
    String? apk;
    for (final asset in assets) {
      if ((asset['name'] as String? ?? '').toLowerCase() == 'turmora.apk') {
        apk = asset['browser_download_url'] as String?;
        break;
      }
    }
    if (apk == null) return null;

    return TurmoraUpdate(
      currentVersion: info.version,
      latestVersion: match.group(1)!,
      downloadUrl: apk,
      releaseUrl: data['html_url'] as String? ?? '',
      releaseName: data['name'] as String? ?? 'Nova versão da Turmora',
    );
  }

  static int _compareVersions(String a, String b) {
    List<int> parts(String value) => value
        .split('+')
        .first
        .split('.')
        .map((part) => int.tryParse(part) ?? 0)
        .toList();
    final left = parts(a);
    final right = parts(b);
    for (var i = 0; i < 3; i++) {
      final x = i < left.length ? left[i] : 0;
      final y = i < right.length ? right[i] : 0;
      if (x != y) return x.compareTo(y);
    }
    return 0;
  }

  Future<bool> download() => launchUrl(
        Uri.parse(downloadUrl),
        mode: LaunchMode.externalApplication,
      );
}
