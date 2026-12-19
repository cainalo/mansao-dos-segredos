/// Cliente do convidado: conecta no celular do anfitrião pela rede Wi-Fi,
/// entra na sala, mantém ping e reconecta com o token guardado.
library;

import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'protocol.dart';

/// Estado da conexão do convidado, para a interface reagir.
enum GuestConnection { connecting, connected, disconnected, failed }

class GuestClient {
  GuestClient({
    required this.target,
    required this.name,
    this.token,
    String? avatarId,
    String? corId,
    String? estilo,
  }) : avatarId = normalizeProfileId(avatarId, fallback: defaultAvatarId),
       corId = normalizeProfileId(corId, fallback: defaultCorId),
       estilo = sanitizeEstilo(estilo);

  final JoinTarget target;
  final String name;

  /// Personagem, cor e estilo do perfil, enviados no `join` (e de
  /// novo na reconexão, para a sala manter o perfil atual).
  final String avatarId;
  final String corId;
  final String estilo;

  /// Token de reconexão recebido no `welcome` (guardado pelo app).
  String? token;
  String? playerId;
  bool isHost = false;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _pingTimer;
  bool _closedByUser = false;

  final _messages = StreamController<ProtocolMessage>.broadcast();
  final _connection = StreamController<GuestConnection>.broadcast();

  Stream<ProtocolMessage> get messages => _messages.stream;
  Stream<GuestConnection> get connection => _connection.stream;

  Future<void> connect() async {
    _closedByUser = false;
    _connection.add(GuestConnection.connecting);
    try {
      final channel = WebSocketChannel.connect(Uri.parse(target.webSocketUrl));
      _channel = channel;
      await channel.ready;
    } catch (_) {
      _connection.add(GuestConnection.failed);
      return;
    }
    _subscription = _channel!.stream.listen(
      (raw) {
        final message = ProtocolMessage.tryDecode(raw);
        if (message == null) return;
        if (message.type == MsgType.welcome) {
          playerId = message.stringField('playerId');
          token = message.stringField('token') ?? token;
          isHost = message.boolField('isHost') ?? false;
          _connection.add(GuestConnection.connected);
        }
        _messages.add(message);
      },
      onDone: () {
        _pingTimer?.cancel();
        if (!_closedByUser) _connection.add(GuestConnection.disconnected);
      },
      onError: (_) {
        _pingTimer?.cancel();
        if (!_closedByUser) _connection.add(GuestConnection.failed);
      },
      cancelOnError: true,
    );
    _send(
      joinMessage(
        name: name,
        code: target.code,
        token: token,
        avatarId: avatarId,
        corId: corId,
        estilo: estilo,
      ),
    );
    _pingTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _send(const ProtocolMessage(MsgType.ping));
    });
  }

  /// Reconecta na mesma sala com o token (mesmo jogador, mesmo papel).
  Future<void> reconnect() async {
    await _subscription?.cancel();
    _pingTimer?.cancel();
    try {
      await _channel?.sink.close();
    } catch (_) {}
    await connect();
  }

  void setReady(bool ready) =>
      _send(ProtocolMessage(MsgType.ready, {'ready': ready}));

  void sendAction(Map<String, Object?> action) =>
      _send(ProtocolMessage(MsgType.action, {'action': action}));

  Future<void> leave() async {
    _closedByUser = true;
    _send(const ProtocolMessage(MsgType.leave));
    _pingTimer?.cancel();
    await _subscription?.cancel();
    try {
      await _channel?.sink.close();
    } catch (_) {}
  }

  void _send(ProtocolMessage message) {
    try {
      _channel?.sink.add(message.encode());
    } catch (_) {
      // Conexão caída: o onDone/onError avisa a interface.
    }
  }
}
