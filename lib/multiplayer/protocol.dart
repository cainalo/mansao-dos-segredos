/// Protocolo JSON do multiplayer local (sala na rede Wi-Fi).
///
/// O celular do anfitrião é a autoridade: convidados enviam intenções
/// (`join`, `ready`, `action`, `ping`) e recebem `welcome`, `lobby`,
/// `state` (a visão secreta de cada jogador) e `error`. Todas as
/// mensagens são objetos JSON com o campo `type`.
library;

import 'dart:convert';
import 'dart:math';

/// Porta fixa do servidor local do anfitrião.
const int multiplayerPort = 8765;

/// Página pública e própria de instalação da Turmora.
/// Definida no build pela variável TURMORA_INSTALL_URL; nunca aponta para
/// a página de releases do GitHub. O QR de instalação fica oculto enquanto
/// o endereço público ainda não estiver configurado.
const String installPageUrl = String.fromEnvironment('TURMORA_INSTALL_URL');

bool get hasInstallPageUrl {
  final uri = Uri.tryParse(installPageUrl);
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.path.isNotEmpty;
}

/// Tipos de mensagem do protocolo.
abstract final class MsgType {
  // Convidado → anfitrião.
  static const join = 'join';
  static const ready = 'ready';
  static const start = 'start';
  static const action = 'action';
  static const ping = 'ping';
  static const leave = 'leave';

  // Anfitrião → convidado.
  static const welcome = 'welcome';
  static const lobby = 'lobby';
  static const started = 'started';
  static const state = 'state';
  static const error = 'error';
  static const pong = 'pong';

  static const known = {
    join,
    ready,
    start,
    action,
    ping,
    leave,
    welcome,
    lobby,
    started,
    state,
    error,
    pong,
  };
}

/// Uma mensagem do protocolo, já decodificada e validada no básico.
class ProtocolMessage {
  const ProtocolMessage(this.type, [this.fields = const {}]);

  final String type;
  final Map<String, Object?> fields;

  Object? operator [](String key) => fields[key];

  String? stringField(String key) {
    final value = fields[key];
    return value is String ? value : null;
  }

  bool? boolField(String key) {
    final value = fields[key];
    return value is bool ? value : null;
  }

  Map<String, Object?>? mapField(String key) {
    final value = fields[key];
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  String encode() => jsonEncode({'type': type, ...fields});

  /// Decodifica uma mensagem recebida; retorna `null` se for inválida
  /// (não é JSON, não é objeto, sem `type` conhecido).
  static ProtocolMessage? tryDecode(Object? raw) {
    if (raw is! String) return null;
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;
    final type = decoded['type'];
    if (type is! String || !MsgType.known.contains(type)) return null;
    final fields = <String, Object?>{};
    for (final entry in decoded.entries) {
      if (entry.key == 'type') continue;
      fields[entry.key.toString()] = entry.value;
    }
    return ProtocolMessage(type, fields);
  }

  @override
  String toString() => 'ProtocolMessage($type, $fields)';
}

/// Código curto da sala: 4 caracteres sem ambiguidade visual (sem 0/O, 1/I).
String generateRoomCode([Random? random]) {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rng = random ?? Random.secure();
  return List.generate(4, (_) => alphabet[rng.nextInt(alphabet.length)]).join();
}

/// Token de reconexão de um jogador.
String generateToken([Random? random]) {
  final rng = random ?? Random.secure();
  return List.generate(
    24,
    (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[rng.nextInt(36)],
  ).join();
}

/// Conteúdo do QR code de entrada na sala.
///
/// É uma URL HTTP do próprio anfitrião: se o amigo escanear com a câmera
/// do celular antes de ter o app, cai numa página do anfitrião com o link
/// para baixar o jogo e o código da sala. Dentro do app, o leitor de QR
/// interpreta a mesma URL e conecta direto.
String joinUrl({
  required String host,
  required String code,
  int port = multiplayerPort,
}) {
  return 'http://$host:$port/join?code=${code.toUpperCase()}';
}

/// Dados de entrada extraídos de um QR code (ou digitados manualmente).
class JoinTarget {
  const JoinTarget({
    required this.host,
    required this.port,
    required this.code,
  });

  final String host;
  final int port;
  final String code;

  String get webSocketUrl => 'ws://$host:$port/ws';

  @override
  bool operator ==(Object other) =>
      other is JoinTarget &&
      other.host == host &&
      other.port == port &&
      other.code == code;

  @override
  int get hashCode => Object.hash(host, port, code);

  @override
  String toString() => 'JoinTarget($host:$port, $code)';
}

/// Interpreta o conteúdo de um QR code de entrada. Aceita a URL HTTP do
/// anfitrião (`http://192.168.0.10:8765/join?code=ABCD`) e o esquema
/// próprio (`mansao://join?host=192.168.0.10&port=8765&code=ABCD`).
JoinTarget? parseJoinTarget(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null) return null;
  final code = (uri.queryParameters['code'] ?? '').trim().toUpperCase();
  if (code.isEmpty) return null;
  if (uri.scheme == 'http' || uri.scheme == 'https') {
    if (uri.host.isEmpty) return null;
    return JoinTarget(
      host: uri.host,
      port: uri.hasPort ? uri.port : multiplayerPort,
      code: code,
    );
  }
  if (uri.scheme == 'mansao') {
    final host = (uri.queryParameters['host'] ?? '').trim();
    if (host.isEmpty) return null;
    final port =
        int.tryParse(uri.queryParameters['port'] ?? '') ?? multiplayerPort;
    return JoinTarget(host: host, port: port, code: code);
  }
  return null;
}
