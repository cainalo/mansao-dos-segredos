/// Servidor local do anfitrião: HTTP + WebSocket na rede Wi-Fi.
///
/// O próprio celular serve a página /install e o APK incluído no aplicativo.
/// O QR /join permanece separado e conecta o leitor interno diretamente à
/// sala. A instalação durante a partida não depende de internet ou domínio
/// público. O anfitrião também coordena a sala como autoridade do jogo.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'protocol.dart';
import 'room.dart';

class HostServer {
  HostServer({
    required this.room,
    this.port = multiplayerPort,
    Uint8List? installerApk,
  }) : _installerApk = installerApk == null
           ? null
           : Uint8List.fromList(installerApk) {
    // Ambiente da noite: o anfitrião já entra no modelo.
    room.adapter.definirCodigoSala(room.code);
    room.adapter.sincronizarJogadores(room.players);
  }

  final Room room;
  final int port;
  final Uint8List? _installerApk;

  bool get hasInstallerApk => _installerApk?.isNotEmpty ?? false;

  HttpServer? _server;
  final Map<String, WebSocket> _sockets = {};
  final _changes = StreamController<void>.broadcast();

  /// Avisa a interface do anfitrião quando lobby/estado mudam.
  Stream<void> get changes => _changes.stream;

  bool get isRunning => _server != null;

  /// Porta efetivamente escutando (útil em testes com porta 0).
  int get actualPort => _server?.port ?? port;

  Future<void> start() async {
    if (_server != null) return;
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    _server = server;
    server.listen(_handleRequest);
  }

  Future<void> stop() async {
    room.adapter.dispose();
    for (final socket in _sockets.values) {
      await socket.close();
    }
    _sockets.clear();
    await _server?.close(force: true);
    _server = null;
  }

  /// Liga o aviso de mudança por tempo do jogo (fases cronometradas):
  /// retransmite as visões e o lobby para todos os celulares.
  void _wireAdapter() {
    room.adapter.onStateChanged = () {
      room.syncPhase();
      _broadcastStates();
      _broadcastLobby();
      if (room.adapter.jogoAmbienteTerminado) {
        _broadcastAmbienteEstado();
      }
      _notify();
    };
  }

  // --- Ações locais do anfitrião (ele também é jogador) ---

  RoomResult startGame() {
    final result = room.start(room.host.id);
    if (result.ok) {
      _wireAdapter();
      _broadcast(const ProtocolMessage(MsgType.started, {}));
      _broadcastLobby();
      _broadcastStates();
    }
    _notify();
    return result;
  }

  RoomResult hostAct(Map<String, Object?> action) {
    final result = room.act(room.host.id, action);
    if (result.ok) {
      _broadcastStates();
      if (room.adapter.isAmbienteNoite) {
        _broadcastLobby();
        _broadcastAmbienteEstado();
      }
    }
    _notify();
    return result;
  }

  /// Esta sala é o ambiente da noite?
  bool get isAmbiente => room.adapter.isAmbienteNoite;

  /// Ação do anfitrião no ambiente (abrir catálogo, fechar
  /// votação, começar o jogo da fila, voltar do pódio...).
  /// Começar um jogo prepara o adaptador configurado, inicia a
  /// partida na mesma sala e avisa todo mundo
  /// (`ambiente_iniciar_jogo` + `started` + `state`).
  RoomResult hostAmbienteAction(Map<String, Object?> action) {
    final acao = action['acao'];
    if (acao == 'voltar_ambiente') {
      final result = room.voltarAoAmbiente(room.host.id);
      if (result.ok) {
        _broadcastLobby();
        _broadcastAmbienteEstado();
      }
      _notify();
      return result;
    }
    final result = room.act(room.host.id, {'kind': 'ambiente_acao', ...action});
    if (!result.ok) {
      _notify();
      return result;
    }
    if (acao == 'comecar_jogo') {
      final inicio = room.startAmbienteGame(room.host.id);
      if (!inicio.ok) {
        // Não deu para começar (gente de menos etc.): cancela no
        // ambiente e volta para a fila, sem travar a noite.
        room.act(room.host.id, {
          'kind': 'ambiente_acao',
          'acao': 'cancelar_jogo',
        });
        _broadcastLobby();
        _broadcastAmbienteEstado();
        _notify();
        return inicio;
      }
      _wireAdapter();
      final ambiente = room.adapter.ambienteJson ?? const {};
      _broadcast(
        ambienteIniciarJogoMessage(
          jogoId: '${ambiente['jogoAtualId'] ?? ''}',
          configuracao:
              (ambiente['configuracaoAtual'] as Map?)?.map(
                (k, v) => MapEntry(k.toString(), v),
              ) ??
              const {},
          itens: [
            for (final item in (ambiente['itensSelecionados'] as List? ?? []))
              if (item is String) item,
          ],
        ),
      );
      _broadcast(const ProtocolMessage(MsgType.started, {}));
      _broadcastStates();
    }
    _broadcastLobby();
    _broadcastAmbienteEstado();
    _notify();
    return result;
  }

  /// Redistribui o estado do ambiente (ex.: anfitrião montou o
  /// personagem e a turma precisa ver).
  void broadcastAmbiente() {
    _broadcastLobby();
    _broadcastAmbienteEstado();
    _notify();
  }

  void _broadcastAmbienteEstado() {
    final ambiente = room.adapter.ambienteJson;
    if (ambiente == null) return;
    _broadcast(ambienteEstadoMessage(ambiente));
  }

  // --- HTTP ---

  Future<void> _handleRequest(HttpRequest request) async {
    try {
      if (request.uri.path == '/ws') {
        if (!WebSocketTransformer.isUpgradeRequest(request)) {
          request.response.statusCode = HttpStatus.badRequest;
          await request.response.close();
          return;
        }
        final socket = await WebSocketTransformer.upgrade(request);
        _handleSocket(socket);
        return;
      }
      if (request.uri.path == '/download') {
        await _serveInstaller(request);
        return;
      }
      if (request.uri.path == '/' ||
          request.uri.path == '/install' ||
          request.uri.path == '/join') {
        request.response.headers.contentType = ContentType(
          'text',
          'html',
          charset: 'utf-8',
        );
        request.response.headers.set(
          HttpHeaders.cacheControlHeader,
          'no-store',
        );
        request.response.write(
          _landingPage(installation: request.uri.path != '/join'),
        );
        await request.response.close();
        return;
      }
      request.response.statusCode = HttpStatus.notFound;
      request.response.headers.contentType = ContentType.text;
      request.response.write('Página não encontrada.');
      await request.response.close();
    } catch (_) {
      // Uma requisição quebrada não pode derrubar a sala.
      try {
        await request.response.close();
      } catch (_) {}
    }
  }

  Future<void> _serveInstaller(HttpRequest request) async {
    final apk = _installerApk;
    if (apk == null || apk.isEmpty) {
      request.response.statusCode = HttpStatus.serviceUnavailable;
      request.response.headers.contentType = ContentType.text;
      request.response.write(
        'O pacote de instalação offline não está disponível neste build.',
      );
      await request.response.close();
      return;
    }

    request.response.headers.contentType = ContentType(
      'application',
      'vnd.android.package-archive',
    );
    request.response.headers.set(
      'content-disposition',
      'attachment; filename="Turmora.apk"',
    );
    request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    request.response.headers.set(HttpHeaders.contentLengthHeader, apk.length);
    request.response.add(apk);
    await request.response.close();
  }

  String _landingPage({required bool installation}) {
    final code = room.code;
    final downloadUrl = '/download?code=${Uri.encodeQueryComponent(code)}';
    final installUrl = '/install?code=${Uri.encodeQueryComponent(code)}';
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
    final instructions = installation
        ? '''
  <ol>
    <li>Toque em “Baixar APK da Turmora”.</li>
    <li>Quando o download terminar, abra o arquivo Turmora.apk.</li>
    <li>Autorize a instalação desta fonte, caso o Android solicite, e conclua.</li>
    <li>Abra a Turmora e escaneie o QR “Entrar na sala” que está no celular do anfitrião.</li>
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
  main{width:min(100%,470px);padding:28px;border-radius:28px;
       background:#2a2050ee;border:1px solid #ffffff30;box-shadow:0 24px 65px #0006;
       text-align:center}
  .mark{width:62px;height:62px;margin:0 auto 14px;border-radius:19px;
        display:grid;place-items:center;background:#211744;color:#ffc83d;font-size:32px}
  h1{font-size:25px;margin:0;letter-spacing:.04em}
  .muted{color:#c8c0dd;line-height:1.55;font-size:14px}
  .small{font-size:12px}
  .code-label{margin:24px 0 7px;color:#c8c0dd;font-size:12px;text-transform:uppercase;
              letter-spacing:.12em;font-weight:800}
  .code{margin:0 0 18px;padding:17px;border-radius:18px;background:#ffffff0c;
        border:1px solid #ffffff25;font-size:34px;letter-spacing:.3em;font-weight:900}
  .button{display:block;padding:17px 18px;margin:20px 0 10px;border-radius:16px;
          color:#21183e;background:#ffc83d;text-decoration:none;font-weight:900;font-size:16px}
  .secondary{display:inline-block;margin-top:10px;color:#ffc83d;font-weight:800}
  .notice{padding:14px;border-radius:14px;background:#ffca3a18;border:1px solid #ffc83d66;
          color:#ffe5a0;font-size:13px;line-height:1.5}
  ol{text-align:left;color:#c8c0dd;line-height:1.75;font-size:13px;padding-left:23px}
  footer{margin-top:24px;color:#a9a0c4;font-size:11px}
</style>
</head>
<body>
<main>
  <div class="mark">✦</div>
  <h1>TURMORA</h1>
  <p class="muted">$intro</p>
  <p class="code-label">Código da sala</p>
  <div class="code">$code</div>
  $primaryAction
  $instructions
  <footer>Todos os participantes precisam estar na mesma rede Wi-Fi.</footer>
</main>
</body>
</html>''';
  }

  // --- WebSocket ---

  void _handleSocket(WebSocket socket) {
    String? playerId;
    socket.listen(
      (raw) {
        final message = ProtocolMessage.tryDecode(raw);
        if (message == null) {
          _send(
            socket,
            _error('mensagem_invalida', 'Mensagem não reconhecida.'),
          );
          return;
        }
        switch (message.type) {
          case MsgType.join:
            final result = room.join(
              name: message.stringField('name') ?? '',
              code: message.stringField('code') ?? '',
              token: message.stringField('token'),
              avatarId: message.stringField('avatarId'),
              corId: message.stringField('corId'),
              // Cliente antigo não manda estilo: null preserva o
              // guardado na reconexão e vira padrão na entrada nova.
              estilo: message.stringField('estilo'),
            );
            if (!result.ok) {
              _send(socket, _error(result.errorCode!, result.errorMessage!));
              return;
            }
            final player = result.player!;
            playerId = player.id;
            _sockets[player.id]?.close();
            _sockets[player.id] = socket;
            _send(
              socket,
              ProtocolMessage(MsgType.welcome, {
                'playerId': player.id,
                'token': player.token,
                'roomCode': room.code,
                'isHost': player.isHost,
              }),
            );
            _broadcastLobby();
            _broadcastAmbienteEstado();
            if (room.phase != RoomPhase.lobby) _sendState(player.id);
            _notify();
          case MsgType.ready:
            if (playerId == null) return _sendNotJoined(socket);
            final result = room.setReady(
              playerId!,
              message.boolField('ready') ?? false,
            );
            if (!result.ok) {
              _send(socket, _error(result.errorCode!, result.errorMessage!));
              return;
            }
            _broadcastLobby();
            _broadcastAmbienteEstado();
            _notify();
          case MsgType.start:
            // Convidados não iniciam: a sala rejeita quem não é anfitrião.
            if (playerId == null) return _sendNotJoined(socket);
            final result = room.start(playerId!);
            if (!result.ok) {
              _send(socket, _error(result.errorCode!, result.errorMessage!));
              return;
            }
            _wireAdapter();
            _broadcast(const ProtocolMessage(MsgType.started, {}));
            _broadcastLobby();
            _broadcastStates();
            _notify();
          case MsgType.action:
            if (playerId == null) return _sendNotJoined(socket);
            final action = message.mapField('action');
            if (action == null) {
              _send(socket, _error('acao_invalida', 'Ação malformada.'));
              return;
            }
            final result = room.act(playerId!, action);
            if (!result.ok) {
              _send(socket, _error(result.errorCode!, result.errorMessage!));
              return;
            }
            _broadcastStates();
            if (room.adapter.isAmbienteNoite) {
              _broadcastLobby();
              _broadcastAmbienteEstado();
            }
            _notify();
          case MsgType.ambienteAcao:
            if (playerId == null) return _sendNotJoined(socket);
            final acao = message.stringField('acao');
            if (acao == null) {
              _send(socket, _error('acao_invalida', 'Ação malformada.'));
              return;
            }
            // Personagem montado dentro do ambiente também atualiza
            // o perfil da sala (para os jogos mostrarem o novo).
            if (acao == 'personagem') {
              room.updateProfile(
                playerId!,
                name: message.stringField('nome'),
                avatarId: message.stringField('avatarId'),
                corId: message.stringField('corId'),
                estilo: message.stringField('estilo'),
              );
            }
            final result = room.act(playerId!, {
              'kind': 'ambiente_acao',
              ...message.fields,
            });
            if (!result.ok) {
              _send(socket, _error(result.errorCode!, result.errorMessage!));
              return;
            }
            if (acao == 'pronto') {
              room.setReady(playerId!, message.boolField('pronto') != false);
            }
            _broadcastLobby();
            _broadcastAmbienteEstado();
            _notify();
          case MsgType.ping:
            _send(socket, const ProtocolMessage(MsgType.pong));
          case MsgType.leave:
            if (playerId != null) {
              room.leave(playerId!);
              _sockets.remove(playerId);
              _broadcastLobby();
              _broadcastAmbienteEstado();
              _notify();
            }
            socket.close();
          default:
            _send(
              socket,
              _error('mensagem_invalida', 'Mensagem não reconhecida.'),
            );
        }
      },
      onDone: () {
        if (playerId != null && _sockets[playerId] == socket) {
          _sockets.remove(playerId);
          room.disconnect(playerId!);
          _broadcastLobby();
          _broadcastAmbienteEstado();
          _notify();
        }
      },
      onError: (_) {},
      cancelOnError: true,
    );
  }

  ProtocolMessage _error(String code, String message) =>
      ProtocolMessage(MsgType.error, {'code': code, 'message': message});

  void _sendNotJoined(WebSocket socket) =>
      _send(socket, _error('nao_entrou', 'Entre na sala antes de jogar.'));

  void _send(WebSocket socket, ProtocolMessage message) {
    try {
      socket.add(message.encode());
    } catch (_) {
      // Socket já fechado; a desconexão é tratada no onDone.
    }
  }

  void _broadcast(ProtocolMessage message) {
    for (final socket in _sockets.values) {
      _send(socket, message);
    }
  }

  void _broadcastLobby() {
    // Cada celular recebe o lobby com a sua parte do jogo
    // (extraJogo): a própria sugestão, o que pode decidir etc.
    for (final entry in _sockets.entries) {
      _send(
        entry.value,
        ProtocolMessage(MsgType.lobby, room.lobbyJson(playerId: entry.key)),
      );
    }
  }

  void _sendState(String playerId) {
    final socket = _sockets[playerId];
    if (socket == null) return;
    _send(
      socket,
      ProtocolMessage(MsgType.state, {'view': room.adapter.viewFor(playerId)}),
    );
  }

  void _broadcastStates() {
    for (final player in room.players) {
      if (!player.isHost) _sendState(player.id);
    }
  }

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }
}
