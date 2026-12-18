/// Verifica releases oficiais da Turmora e instala o APK pelo instalador
/// nativo do Android, preservando a assinatura da aplicação.
///
/// Regra geral do Cainã (2026-12-17): havendo atualização disponível, o
/// app mostra um modal bloqueante (ver `lib/ui/update_modal.dart`) e só
/// volta a ser utilizável depois de baixar e atualizar; na primeira
/// abertura após atualizar, um tour mostra o que mudou. Sem internet ou
/// sem como verificar, nada bloqueia — nunca se inventa uma atualização.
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
    this.summary,
    this.imageUrl,
  });

  /// Versão nova no formato `x.y.z+build` (linha `Turmora-Version:` da
  /// release oficial).
  final String version;
  final String releaseName;
  final Uri downloadUri;
  final int apkSize;

  /// Resumo curto do que muda, extraído do texto da release quando ele
  /// traz algo legível além das linhas de controle. `null` quando a
  /// release não descreve as novidades.
  final String? summary;

  /// Imagem opcional da atualização (linha `Turmora-Image: <url https>`
  /// na release). Sem ela, o modal usa uma capa do próprio app.
  final String? imageUrl;
}

enum ApkInstallResult { launched, permissionRequired }

class AppUpdateService {
  static const _releaseApi =
      'https://api.github.com/repos/cainalo/mansao-dos-segredos/releases/latest';
  static const _channel = MethodChannel('turmora/update_installer');

  /// Versão instalada no formato `x.y.z+build`, ou `null` quando não
  /// dá para ler (ex.: ambiente de teste sem o plugin). Quem chama
  /// trata `null` como "não sei" e não bloqueia nem mostra tour.
  Future<String?> installedVersion() async {
    try {
      final installed = await PackageInfo.fromPlatform();
      if (installed.version.trim().isEmpty) return null;
      return '${installed.version}+${installed.buildNumber}';
    } catch (_) {
      return null;
    }
  }

  /// Compara duas versões `x.y.z+build` (o `+build` e um `v` inicial
  /// são opcionais). Retorna negativo se [left] é mais antiga, zero se
  /// iguais e positivo se [left] é mais nova. Partes não numéricas
  /// contam como zero, para nunca quebrar a abertura do app.
  static int compareVersions(String left, String right) {
    List<int> parse(String version) {
      var text = version.trim();
      if (text.startsWith('v') || text.startsWith('V')) {
        text = text.substring(1);
      }
      final parts = text.split('+');
      final numbers = parts.first
          .split('.')
          .map((part) => int.tryParse(part.trim()) ?? 0)
          .toList();
      while (numbers.length < 3) {
        numbers.add(0);
      }
      numbers.add(parts.length > 1 ? int.tryParse(parts[1].trim()) ?? 0 : 0);
      return numbers;
    }

    final a = parse(left);
    final b = parse(right);
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return a[index].compareTo(b[index]);
    }
    return 0;
  }

  /// A versão instalada atende à mínima exigida?
  ///
  /// Gancho para a sala multiplayer: quando o anfitrião roda uma versão
  /// mais nova e a sala passa a exigir uma versão mínima, a tela de
  /// entrar na sala pode consultar isto antes de conectar e, se não
  /// atender, mostrar o mesmo modal bloqueante de atualização
  /// (`mostrarModalAtualizacaoBloqueante`) em vez de deixar a pessoa
  /// entrar numa partida incompatível. A ligação na sala não foi feita
  /// nesta frente para não conflitar com a integração do Stop; a
  /// comparação já está pronta e testada.
  static bool versaoAtendeMinimo(String instalada, String minima) =>
      compareVersions(instalada, minima) >= 0;

  /// Extrai um resumo curto e legível do texto da release: ignora as
  /// linhas de controle (`Turmora-Version:`, `Turmora-Image:`), títulos
  /// e marcação Markdown simples, e junta as primeiras linhas de texto
  /// até um limite confortável para o modal. `null` se não sobrar nada.
  static String? resumoDaRelease(String body) {
    final linhas = <String>[];
    for (final raw in body.split('\n')) {
      var linha = raw.trim();
      if (linha.isEmpty) continue;
      if (RegExp(
        r'^Turmora-(Version|Image):',
        caseSensitive: false,
      ).hasMatch(linha)) {
        continue;
      }
      linha = linha
          .replaceFirst(RegExp(r'^#{1,6}\s*'), '')
          .replaceFirst(RegExp(r'^[-*•]\s+'), '')
          .replaceAll('**', '')
          .replaceAll('__', '')
          .replaceAll('`', '')
          .trim();
      if (linha.isEmpty) continue;
      linhas.add(linha);
      if (linhas.join(' ').length >= 220) break;
    }
    if (linhas.isEmpty) return null;
    var resumo = linhas.join(' ');
    if (resumo.length > 280) {
      resumo = '${resumo.substring(0, 277).trimRight()}…';
    }
    return resumo;
  }

  /// URL da imagem da atualização, se a release trouxer uma linha
  /// `Turmora-Image: https://...` válida.
  static String? imagemDaRelease(String body) {
    final match = RegExp(
      r'Turmora-Image:\s*(\S+)',
      caseSensitive: false,
    ).firstMatch(body);
    final url = match?.group(1);
    if (url == null) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return null;
    return url;
  }

  Future<AppUpdate?> checkForUpdate() async {
    if (!Platform.isAndroid) return null;
    final current = await installedVersion();
    if (current == null) return null;
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(_releaseApi));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.userAgentHeader, 'Turmora-Android-Updater')
        ..set(HttpHeaders.cacheControlHeader, 'no-cache');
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
      if (compareVersions(latest, current) <= 0) return null;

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
        summary: resumoDaRelease(description),
        imageUrl: imagemDaRelease(description),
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
}
