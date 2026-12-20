/// Protocolo JSON do multiplayer local (sala na rede Wi-Fi).
///
/// O celular do anfitrião é a autoridade: convidados enviam intenções
/// (`join`, `ready`, `action`, `ping`) e recebem `welcome`, `lobby`,
/// `state` (a visão secreta de cada jogador) e `error`. Todas as
/// mensagens são objetos JSON com o campo `type`.
///
/// Personalização: o `join` carrega `avatarId`, `corId` e `estilo` do
/// perfil do jogador (ver `lib/ui/player_avatar.dart`); o lobby e a
/// visão do jogo devolvem os campos por jogador. Clientes antigos, sem
/// perfil, entram com [defaultAvatarId]/[defaultCorId]/[defaultEstilo]
/// — QRs antigos continuam valendo, pois o perfil não viaja no QR.
///
/// Compatibilidade do `estilo` (acessório, expressão, pose, fundo,
/// moldura, animação, pele/cabelo/roupa codificados numa String
/// compacta, ex.: `v2|ac=oculos|ex=feliz|fu=confete|an=pulo|...`):
/// cliente antigo sem o campo entra normal, com o estilo padrão;
/// cliente novo com anfitrião antigo manda o campo e o anfitrião
/// simplesmente o ignora (só lê os campos que conhece), então o
/// jogador entra sem o estilo personalizado, sem erro.
///
/// Ambiente da noite (4.5.0): a mesma sala/QR sustenta a noite
/// inteira. Convidado manda `ambiente_acao` (`{acao, ...}`), o
/// anfitrião aplica no modelo e distribui `ambiente_estado`
/// (`{ambiente: ...}`) a cada mudança; ao começar um jogo da fila,
/// manda `ambiente_iniciar_jogo` (`{jogoId, configuracao, itens}`)
/// seguido do `started`/`state` normais daquele jogo. Cliente
/// antigo não conhece os tipos novos e os ignora (o `tryDecode`
/// dele devolve `null`), mas continua entrando na sala, marcando
/// pronto e jogando cada partida pelos `lobby`/`state` de sempre —
/// só não vota no ambiente.
library;

import 'dart:convert';
import 'dart:math';

/// Personagem padrão de quem entra sem perfil (cliente antigo).
const String defaultAvatarId = 'raposa';

/// Cor padrão de quem entra sem perfil (cliente antigo).
const String defaultCorId = 'amarelo';

/// Estilo personalizado padrão: vazio = avatar sem personalização
/// extra (cliente antigo ou jogador que não personalizou).
const String defaultEstilo = '';

/// Tamanho máximo do `estilo` codificado que viaja no fio.
const int maxEstiloLength = 160;

/// Sanitiza o `estilo` vindo da rede (ou do perfil local): só
/// caracteres seguros `[a-z0-9|=_-]`, até [maxEstiloLength]
/// caracteres. Qualquer outra coisa — não-String, espaço, maiúscula,
/// acento, símbolo ou texto longo demais — vira [defaultEstilo]:
/// estilo inválido nunca derruba a entrada na sala, só cai no padrão.
/// Quem decodifica de verdade é o `AvatarStyle.decode` da tela; aqui
/// só garantimos que o fio carrega uma String curta e segura.
String sanitizeEstilo(Object? value) {
  if (value is! String) return defaultEstilo;
  final estilo = value.trim();
  if (estilo.isEmpty || estilo.length > maxEstiloLength) {
    return defaultEstilo;
  }
  if (!RegExp(r'^[a-z0-9|=_-]+$').hasMatch(estilo)) return defaultEstilo;
  return estilo;
}

/// Normaliza um id de perfil vindo da rede: só letras minúsculas,
/// números, `-` e `_`, até 32 caracteres. Vazio ou fora do formato
/// vira [fallback]. Ids bem-formados mas desconhecidos são preservados
/// (um cliente mais novo pode conhecer um personagem que este ainda
/// não desenha; a tela cai no padrão ao exibir).
String normalizeProfileId(Object? value, {required String fallback}) {
  if (value is! String) return fallback;
  final id = value.trim().toLowerCase();
  if (id.isEmpty || id.length > 32) return fallback;
  if (!RegExp(r'^[a-z0-9_-]+$').hasMatch(id)) return fallback;
  return id;
}

/// Mensagem de entrada do convidado, com o perfil personalizado.
ProtocolMessage joinMessage({
  required String name,
  required String code,
  String? token,
  String? avatarId,
  String? corId,
  String? estilo,
}) => ProtocolMessage(MsgType.join, {
  'name': name,
  'code': code,
  'token': ?token,
  'avatarId': normalizeProfileId(avatarId, fallback: defaultAvatarId),
  'corId': normalizeProfileId(corId, fallback: defaultCorId),
  // Sempre presente ('' = padrão): anfitrião antigo ignora o campo,
  // anfitrião novo distingue "sem estilo" de cliente antigo sem campo
  // na reconexão (ver Room.join).
  'estilo': sanitizeEstilo(estilo),
});

/// Ação do convidado no ambiente da noite. [acao] é o nome da
/// ação (`votar_jogo`, `confirmar_itens`, `personagem`...) e
/// [campos] os dados dela — o anfitrião valida tudo no modelo.
ProtocolMessage ambienteAcaoMessage(
  String acao, [
  Map<String, Object?> campos = const {},
]) => ProtocolMessage(MsgType.ambienteAcao, {'acao': acao, ...campos});

/// Estado do ambiente distribuído pelo anfitrião a cada mudança.
ProtocolMessage ambienteEstadoMessage(Map<String, Object?> ambiente) =>
    ProtocolMessage(MsgType.ambienteEstado, {'ambiente': ambiente});

/// Aviso de que um jogo da fila vai começar, já configurado pela
/// votação da turma. O `started`/`state` do jogo vêm logo depois.
ProtocolMessage ambienteIniciarJogoMessage({
  required String jogoId,
  required Map<String, Object?> configuracao,
  required List<String> itens,
}) => ProtocolMessage(MsgType.ambienteIniciarJogo, {
  'jogoId': jogoId,
  'configuracao': configuracao,
  'itens': itens,
});

/// Porta fixa do servidor local do anfitrião.
const int multiplayerPort = 8765;

/// O servidor HTTP do anfitrião também hospeda a página de instalação
/// e o APK incluído no próprio aplicativo. Tudo funciona na rede Wi-Fi local.
String installUrl({
  required String host,
  String? code,
  int port = multiplayerPort,
}) => _roomUrl(host: host, code: code, path: '/install', port: port);

/// QR de entrada: o leitor interno do aplicativo interpreta esta URL e
/// conecta diretamente à sala. É distinto do QR /install.
String joinUrl({
  required String host,
  required String code,
  int port = multiplayerPort,
}) => _roomUrl(host: host, code: code, path: '/join', port: port);

String _roomUrl({
  required String host,
  required String? code,
  required String path,
  required int port,
}) => Uri(
  scheme: 'http',
  host: host,
  port: port,
  path: path,
  queryParameters: code == null || code.trim().isEmpty
      ? null
      : {'code': code.trim().toUpperCase()},
).toString();

/// Tipos de mensagem do protocolo.
abstract final class MsgType {
  // Convidado → anfitrião.
  static const join = 'join';
  static const ready = 'ready';
  static const start = 'start';
  static const action = 'action';
  static const ping = 'ping';
  static const leave = 'leave';

  /// Ação no ambiente da noite (`{acao: 'votar_jogo', ...}`).
  static const ambienteAcao = 'ambiente_acao';

  // Anfitrião → convidado.
  static const welcome = 'welcome';
  static const lobby = 'lobby';
  static const started = 'started';
  static const state = 'state';
  static const error = 'error';
  static const pong = 'pong';

  /// Estado completo do ambiente da noite (`{ambiente: {...}}`).
  static const ambienteEstado = 'ambiente_estado';

  /// Um jogo da fila vai começar (`{jogoId, configuracao, itens}`).
  static const ambienteIniciarJogo = 'ambiente_iniciar_jogo';

  static const known = {
    join,
    ready,
    start,
    action,
    ping,
    leave,
    ambienteAcao,
    welcome,
    lobby,
    started,
    state,
    error,
    pong,
    ambienteEstado,
    ambienteIniciarJogo,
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
    if (uri.host.isEmpty || uri.path != '/join') return null;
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
