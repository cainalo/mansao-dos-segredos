/// Página própria de instalação da Turmora, servida pelo aparelho
/// anfitrião na rede Wi-Fi local.
///
/// Este é o único destino dos QRs de instalação: `/install` mostra a
/// página da Turmora e `/download` entrega o APK embutido no app.
/// Nunca há reserva para GitHub ou outra página externa — sem APK
/// embutido ou sem rede local, a tela do app avisa e não mostra QR.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'protocol.dart';

/// Servidor avulso do botão BAIXAR APP da home (fora de uma sala).
///
/// Tenta a porta padrão da sala; se ela já estiver ocupada, usa uma
/// porta livre e o QR nasce com a porta real. Assim o tablet sempre
/// recebe um endereço local alcançável, nunca uma página externa.
class TurmoraInstallServer {
  TurmoraInstallServer({
    required Uint8List? installerApk,
    this.port = multiplayerPort,
  }) : _installerApk = installerApk == null
           ? null
           : Uint8List.fromList(installerApk);

  final int port;
  final Uint8List? _installerApk;
  HttpServer? _server;

  bool get hasInstallerApk => _installerApk?.isNotEmpty ?? false;
  bool get isRunning => _server != null;
  int get actualPort => _server?.port ?? port;

  Future<void> start() async {
    if (_server != null) return;
    HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    } on SocketException {
      if (port == 0) rethrow;
      // Outra sala/servidor já usa a porta padrão: porta livre local,
      // ainda servida por este aparelho e refletida no QR.
      server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }
    _server = server;
    server.listen(_handleRequest);
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  Future<void> _handleRequest(HttpRequest request) async {
    try {
      if (request.uri.path == '/download') {
        await serveTurmoraInstaller(request, _installerApk);
        return;
      }
      if (request.uri.path == '/' || request.uri.path == '/install') {
        await serveTurmoraInstallPage(
          request,
          hasInstallerApk: hasInstallerApk,
        );
        return;
      }
      request.response.statusCode = HttpStatus.notFound;
      request.response.headers.contentType = ContentType.text;
      request.response.write('Página não encontrada.');
      await request.response.close();
    } catch (_) {
      try {
        await request.response.close();
      } catch (_) {}
    }
  }
}

/// Entrega a página própria da Turmora (instalação ou entrada).
Future<void> serveTurmoraInstallPage(
  HttpRequest request, {
  required bool hasInstallerApk,
  String? code,
  bool installation = true,
}) async {
  final page = turmoraInstallPage(
    hasInstallerApk: hasInstallerApk,
    code: code,
    installation: installation,
  );
  final bytes = utf8.encode(page);
  request.response.headers.contentType = ContentType(
    'text',
    'html',
    charset: 'utf-8',
  );
  request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
  request.response.headers.set(HttpHeaders.contentLengthHeader, bytes.length);
  if (request.method != 'HEAD') request.response.add(bytes);
  await request.response.close();
}

/// Entrega o APK embutido, com suporte a retomada (`Range`) para o
/// navegador do celular ou do tablet não recomeçar do zero se a
/// conexão local oscilar no meio do download.
Future<void> serveTurmoraInstaller(
  HttpRequest request,
  Uint8List? installerApk,
) async {
  final apk = installerApk;
  if (apk == null || apk.isEmpty) {
    request.response.statusCode = HttpStatus.serviceUnavailable;
    request.response.headers.contentType = ContentType.text;
    request.response.write(
      'O pacote de instalação offline não está disponível neste build.',
    );
    await request.response.close();
    return;
  }

  var start = 0;
  var end = apk.length - 1;
  final range = request.headers.value(HttpHeaders.rangeHeader);
  final match = range == null
      ? null
      : RegExp(r'^bytes=(\d*)-(\d*)$').firstMatch(range.trim());
  if (match != null &&
      (match.group(1)!.isNotEmpty || match.group(2)!.isNotEmpty)) {
    if (match.group(1)!.isEmpty) {
      final suffix = int.parse(match.group(2)!);
      start = suffix >= apk.length ? 0 : apk.length - suffix;
    } else {
      start = int.parse(match.group(1)!);
      if (match.group(2)!.isNotEmpty) {
        end = int.parse(match.group(2)!).clamp(0, apk.length - 1);
      }
    }
    if (start > end || start >= apk.length) {
      request.response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
      request.response.headers.set(
        HttpHeaders.contentRangeHeader,
        'bytes */${apk.length}',
      );
      await request.response.close();
      return;
    }
    request.response.statusCode = HttpStatus.partialContent;
    request.response.headers.set(
      HttpHeaders.contentRangeHeader,
      'bytes $start-$end/${apk.length}',
    );
  }

  final chunk = Uint8List.sublistView(apk, start, end + 1);
  request.response.headers.contentType = ContentType(
    'application',
    'vnd.android.package-archive',
  );
  request.response.headers.set(
    'content-disposition',
    'attachment; filename="Turmora.apk"',
  );
  request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
  request.response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
  request.response.headers.set(HttpHeaders.contentLengthHeader, chunk.length);
  if (request.method != 'HEAD') request.response.add(chunk);
  await request.response.close();
}

/// HTML da página própria. Sem código de sala (botão BAIXAR APP da
/// home), a página é só instalação; com código, mostra a sala e o
/// caminho de entrada. Largura responsiva para celular e tablet.
String turmoraInstallPage({
  required bool hasInstallerApk,
  String? code,
  bool installation = true,
}) {
  final roomCode = code?.trim().toUpperCase();
  final hasCode = roomCode != null && roomCode.isNotEmpty;
  final downloadUrl = hasCode
      ? '/download?code=${Uri.encodeQueryComponent(roomCode)}'
      : '/download';
  final installUrl = hasCode
      ? '/install?code=${Uri.encodeQueryComponent(roomCode)}'
      : '/install';
  final heading = installation ? 'Instale a Turmora' : 'Entre na sala';
  final intro = installation
      ? 'O aplicativo está sendo compartilhado diretamente pelo celular do anfitrião. Não é necessário acessar a internet.'
      : 'Você recebeu um convite para jogar. Use o código abaixo para entrar na sala pelo aplicativo Turmora.';
  final primaryAction = installation
      ? hasInstallerApk
            ? '''
  <a href="$downloadUrl" class="button">Baixar APK da Turmora</a>
  <p class="muted small">Download direto deste celular, pela rede Wi-Fi local.</p>'''
            : '''
  <p class="notice">Este build não contém o pacote de instalação offline. Atualize o aplicativo do anfitrião para habilitar o download local.</p>'''
      : '''
  <p class="muted">Abra a Turmora e use “Entrar na sala” para escanear o QR de entrada.</p>
  <a href="$installUrl" class="secondary">Precisa instalar a Turmora?</a>''';
  final codeBlock = hasCode
      ? '''
  <p class="code-label">Código da sala</p>
  <div class="code">$roomCode</div>'''
      : '';
  final lastInstallStep = hasCode
      ? '<li>Abra a Turmora e escaneie o QR “Entrar na sala” que está no celular do anfitrião.</li>'
      : '<li>Abra a Turmora e entre na noite de jogos pelo QR do anfitrião.</li>';
  final instructions = installation
      ? '''
  <ol>
    <li>Toque em “Baixar APK da Turmora”.</li>
    <li>Quando o download terminar, abra o arquivo Turmora.apk.</li>
    <li>Autorize a instalação desta fonte, caso o Android solicite, e conclua.</li>
    $lastInstallStep
  </ol>'''
      : '''
  <ol>
    <li>Abra o aplicativo Turmora.</li>
    <li>Toque em “Entrar na sala” e escaneie o QR de entrada.</li>
    <li>Confira se o código exibido no aplicativo é o mesmo abaixo.</li>
  </ol>''';

  return '''
<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="theme-color" content="#120d2b">
<title>Turmora · $heading</title>
<style>
  *{box-sizing:border-box}
  body{margin:0;min-height:100vh;display:grid;place-items:center;padding:22px;
       background:radial-gradient(circle at 90% 5%,#3196ff35,transparent 28rem),
       radial-gradient(circle at 5% 100%,#ff586f28,transparent 28rem),#120d2b;
       color:#fff8eb;font-family:system-ui,-apple-system,Segoe UI,sans-serif}
  main{width:min(92vw,560px);padding:clamp(24px,5vw,40px);border-radius:28px;
       background:#2a2050ee;border:1px solid #ffffff30;box-shadow:0 24px 65px #0006;
       text-align:center}
  .mark{width:62px;height:62px;margin:0 auto 14px;border-radius:19px;
        display:grid;place-items:center;background:#211744;color:#ffc83d;font-size:32px}
  h1{font-size:clamp(25px,6vw,34px);margin:0;letter-spacing:.04em}
  .muted{color:#c8c0dd;line-height:1.55;font-size:15px}
  .small{font-size:12px}
  .code-label{margin:24px 0 7px;color:#c8c0dd;font-size:12px;text-transform:uppercase;
              letter-spacing:.12em;font-weight:800}
  .code{margin:0 0 18px;padding:17px;border-radius:18px;background:#ffffff0c;
        border:1px solid #ffffff25;font-size:34px;letter-spacing:.3em;font-weight:900}
  .button{display:block;padding:17px 18px;margin:20px 0 10px;border-radius:16px;
          color:#21183e;background:#ffc83d;text-decoration:none;font-weight:900;font-size:17px}
  .secondary{display:inline-block;margin-top:10px;color:#ffc83d;font-weight:800}
  .notice{padding:14px;border-radius:14px;background:#ffca3a18;border:1px solid #ffc83d66;
          color:#ffe5a0;font-size:13px;line-height:1.5}
  ol{text-align:left;color:#c8c0dd;line-height:1.75;font-size:14px;padding-left:23px}
  footer{margin-top:24px;color:#a9a0c4;font-size:12px}
</style>
</head>
<body>
<main>
  <div class="mark">✦</div>
  <h1>TURMORA</h1>
  <p class="muted">$intro</p>
  $codeBlock
  $primaryAction
  $instructions
  <footer>Todos os participantes precisam estar na mesma rede Wi-Fi.</footer>
</main>
</body>
</html>''';
}
