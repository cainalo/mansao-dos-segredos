/// Servidor local do anfitrião: HTTP + WebSocket na rede Wi-Fi.
///
/// O celular do anfitrião escuta na porta [multiplayerPort], serve uma
/// página simples para quem escaneia o QR code sem ter o app (com link
/// para baixar o jogo e o código da sala) e coordena a sala como
/// autoridade: valida entradas e ações e envia a cada jogador só a sua
/// visão do jogo.
library;

import 'dart:async';
import 'dart:io';

import 'protocol.dart';
import 'room.dart';

class HostServer {
  HostServer({required this.room, this.port = multiplayerPort});

  final Room room;
  final int port;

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
    if (result.ok) _broadcastStates();
    _notify();
    return result;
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
      // Página de entrada para quem escaneia o QR sem ter o app.
      request.response.headers.contentType = ContentType(
        'text',
        'html',
        charset: 'utf-8',
      );
      request.response.write(_landingPage());
      await request.response.close();
    } catch (_) {
      // Uma requisição quebrada não pode derrubar a sala.
      try {
        await request.response.close();
      } catch (_) {}
    }
  }

  String _landingPage() =>
      '''
<!DOCTYPE html>
<html lang="pt-BR">
<head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>A Mansão dos Segredos — sala ${room.code}</title></head>
<body style="font-family: Georgia, serif; background: #120a08; color: #f6edd8;
             text-align: center; padding: 40px 20px;">
  <h1>A Mansão dos Segredos</h1>
  <p>Você foi convidado para uma sala de jogos de festa.</p>
  <p style="font-size: 20px;">Código da sala:
     <strong style="letter-spacing: 4px;">${room.code}</strong></p>
  <p>1. Baixe e instale o jogo.<br>
     2. Abra o app e toque em <em>Entrar na sala</em>.<br>
     3. Escaneie o QR code do anfitrião ou digite o código acima.</p>
  <p><a href="$downloadUrl"
        style="display: inline-block; background: #6e1423; color: #f6edd8;
               border: 1px solid #c9a227; border-radius: 999px;
               padding: 14px 28px; text-decoration: none;">
     Baixar o jogo</a></p>
</body></html>''';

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
            _notify();
          case MsgType.ping:
            _send(socket, const ProtocolMessage(MsgType.pong));
          case MsgType.leave:
            if (playerId != null) {
              room.leave(playerId!);
              _sockets.remove(playerId);
              _broadcastLobby();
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
    _broadcast(ProtocolMessage(MsgType.lobby, room.lobbyJson()));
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
