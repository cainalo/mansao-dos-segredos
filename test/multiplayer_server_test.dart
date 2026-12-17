import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/guest_client.dart';
import 'package:mansao_dos_segredos/multiplayer/host_server.dart';
import 'package:mansao_dos_segredos/multiplayer/protocol.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

/// Espera a próxima mensagem do tipo pedido (com limite de tempo).
Future<ProtocolMessage> nextOfType(
  Stream<ProtocolMessage> stream,
  String type,
) {
  return stream
      .firstWhere((m) => m.type == type)
      .timeout(const Duration(seconds: 5));
}

/// Adaptador mínimo só para testar a sala/servidor sem depender de um
/// jogo concreto: cada jogador toca para somar pontos.
class _FakeAdapter extends GameAdapter {
  final Map<String, int> _taps = {};
  final Map<String, String> _names = {};
  String? _lastTapBy;

  @override
  String get gameId => 'fake';

  @override
  String get title => 'Jogo de teste';

  @override
  int get minPlayers => 2;

  @override
  int get maxPlayers => 12;

  @override
  bool get isFinished => false;

  @override
  void start(List<RoomPlayer> players) {
    _taps.clear();
    _names.clear();
    _lastTapBy = null;
    for (final player in players) {
      _taps[player.id] = 0;
      _names[player.id] = player.name;
    }
  }

  @override
  Map<String, Object?> viewFor(String playerId) => {
    'gameId': gameId,
    'seusToques': _taps[playerId] ?? 0,
    'ultimoToqueDe': _lastTapBy == null ? null : _names[_lastTapBy],
    'placar': [
      for (final entry in _taps.entries)
        {'nome': _names[entry.key], 'toques': entry.value},
    ],
  };

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_taps.containsKey(playerId)) return 'Você não está nesta partida.';
    if (action['kind'] != 'toque') return 'Ação desconhecida.';
    _taps[playerId] = (_taps[playerId] ?? 0) + 1;
    _lastTapBy = playerId;
    return null;
  }
}

void main() {
  test('convidado envia avatar e cor no join', () async {
    // Servidor cru só para capturar a mensagem de entrada do cliente.
    final http = await HttpServer.bind('127.0.0.1', 0);
    addTearDown(() => http.close(force: true));
    final captured = Completer<ProtocolMessage>();
    http.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      socket.listen((raw) {
        final message = ProtocolMessage.tryDecode(raw);
        if (message != null && !captured.isCompleted) {
          captured.complete(message);
        }
      });
    });

    final ana = GuestClient(
      target: JoinTarget(host: '127.0.0.1', port: http.port, code: 'ABCD'),
      name: 'Ana',
      avatarId: 'fantasma',
      corId: 'turquesa',
    );
    await ana.connect();
    final join = await captured.future.timeout(const Duration(seconds: 5));
    expect(join.type, MsgType.join);
    expect(join.stringField('avatarId'), 'fantasma');
    expect(join.stringField('corId'), 'turquesa');
    await ana.leave();
  });

  test('lobby transmitido traz o perfil do anfitrião', () async {
    final room = Room(
      code: 'ABCD',
      hostName: 'Anfitrião',
      adapter: _FakeAdapter(),
      hostAvatarId: 'astronauta',
      hostCorId: 'azul',
    );
    final server = HostServer(room: room, port: 0);
    await server.start();
    addTearDown(server.stop);

    final ana = GuestClient(
      target: JoinTarget(
        host: '127.0.0.1',
        port: server.actualPort,
        code: 'ABCD',
      ),
      name: 'Ana',
      avatarId: 'estrela',
      corId: 'rosa',
    );
    final lobby = nextOfType(ana.messages, MsgType.lobby);
    await ana.connect();
    final players = (await lobby).fields['players']! as List;
    final host = players.firstWhere((p) => (p as Map)['isHost'] == true) as Map;
    expect(host['avatarId'], 'astronauta');
    expect(host['corId'], 'azul');
    await ana.leave();
  });

  test('sem APK embutido, download local informa indisponibilidade', () async {
    final server = HostServer(
      room: Room(code: 'WXYZ', hostName: 'Anfitrião', adapter: _FakeAdapter()),
      port: 0,
    );
    await server.start();
    addTearDown(server.stop);
    expect(server.hasInstallerApk, isFalse);

    final http = HttpClient();
    final request = await http.get('127.0.0.1', server.actualPort, '/download');
    final response = await request.close();
    final message = await response
        .transform(const SystemEncoding().decoder)
        .join();
    expect(response.statusCode, HttpStatus.serviceUnavailable);
    expect(message, contains('pacote de instalação offline'));
    http.close();
  });

  test('anfitrião e convidado sincronizam lobby, início e ações', () async {
    final room = Room(
      code: 'ABCD',
      hostName: 'Anfitrião',
      adapter: _FakeAdapter(),
    );
    final server = HostServer(
      room: room,
      port: 0,
      installerApk: Uint8List.fromList([0x54, 0x55, 0x52, 0x4d]),
    );
    await server.start();
    addTearDown(server.stop);
    final target = JoinTarget(
      host: '127.0.0.1',
      port: server.actualPort,
      code: 'ABCD',
    );

    // Página própria de instalação local, com o código da sala e o APK servido pelo anfitrião.
    final http = HttpClient();
    final installRequest = await http.get(
      '127.0.0.1',
      server.actualPort,
      '/install?code=ABCD',
    );
    final installResponse = await installRequest.close();
    final installPage = await installResponse
        .transform(const SystemEncoding().decoder)
        .join();
    expect(installResponse.statusCode, HttpStatus.ok);
    expect(installPage, contains('Turmora'));
    expect(installPage, contains('ABCD'));
    expect(installPage, contains('/download?code=ABCD'));
    expect(installPage, contains('Baixar APK da Turmora'));
    expect(installPage, contains('mesma rede Wi-Fi'));
    expect(installPage, isNot(contains('github.com')));
    expect(installPage, isNot(contains('netlify')));

    // O QR /join permanece separado e é interpretado pelo leitor do app.
    final joinRequest = await http.get(
      '127.0.0.1',
      server.actualPort,
      '/join?code=ABCD',
    );
    final joinResponse = await joinRequest.close();
    final joinPage = await joinResponse
        .transform(const SystemEncoding().decoder)
        .join();
    expect(joinResponse.statusCode, HttpStatus.ok);
    expect(joinPage, contains('Entre na sala'));
    expect(joinPage, contains('ABCD'));
    expect(joinPage, contains('/install?code=ABCD'));

    // O download responde com os bytes do APK, não com uma página externa.
    final downloadRequest = await http.get(
      '127.0.0.1',
      server.actualPort,
      '/download?code=ABCD',
    );
    final downloadResponse = await downloadRequest.close();
    expect(downloadResponse.statusCode, HttpStatus.ok);
    expect(
      downloadResponse.headers.contentType?.mimeType,
      'application/vnd.android.package-archive',
    );
    expect(
      downloadResponse.headers.value('content-disposition'),
      contains('Turmora.apk'),
    );
    final downloadedBytes = await downloadResponse.fold<List<int>>(
      <int>[],
      (bytes, chunk) => bytes..addAll(chunk),
    );
    expect(downloadedBytes, [0x54, 0x55, 0x52, 0x4d]);
    http.close();

    // Convidado com código errado recebe erro e não entra.
    final intruso = GuestClient(
      target: JoinTarget(
        host: '127.0.0.1',
        port: server.actualPort,
        code: 'XXXX',
      ),
      name: 'Intruso',
    );
    final intrusoErro = nextOfType(intruso.messages, MsgType.error);
    await intruso.connect();
    expect((await intrusoErro).stringField('code'), 'codigo_invalido');
    await intruso.leave();
    expect(room.players.length, 1);

    // Convidada entra, marca pronto e o lobby reflete nos dois lados.
    final ana = GuestClient(target: target, name: 'Ana');
    final welcome = nextOfType(ana.messages, MsgType.welcome);
    await ana.connect();
    await welcome;
    expect(ana.playerId, isNotNull);
    expect(ana.token, isNotNull);
    expect(room.players.length, 2);

    final lobbyPronto = ana.messages.firstWhere(
      (m) =>
          m.type == MsgType.lobby &&
          (m.fields['players'] as List).any(
            (p) => p is Map && p['name'] == 'Ana' && p['ready'] == true,
          ),
    );
    ana.setReady(true);
    await lobbyPronto.timeout(const Duration(seconds: 5));
    expect(room.canStart, isTrue);

    // Anfitrião inicia; convidada recebe a visão dela e age.
    final estadoInicial = nextOfType(ana.messages, MsgType.state);
    expect(server.startGame().ok, isTrue);
    final view = (await estadoInicial).mapField('view')!;
    expect(view['seusToques'], 0);

    final estadoAposToque = ana.messages.firstWhere(
      (m) => m.type == MsgType.state && m.mapField('view')?['seusToques'] == 1,
    );
    ana.sendAction({'kind': 'toque'});
    await estadoAposToque.timeout(const Duration(seconds: 5));

    // Reconexão com token volta como a mesma jogadora, com o placar.
    final token = ana.token;
    await ana.leave();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final anaDeVolta = GuestClient(target: target, name: 'Ana', token: token);
    final welcomeDeVolta = nextOfType(anaDeVolta.messages, MsgType.welcome);
    final estadoDeVolta = nextOfType(anaDeVolta.messages, MsgType.state);
    await anaDeVolta.connect();
    await welcomeDeVolta;
    expect(anaDeVolta.playerId, ana.playerId);
    expect((await estadoDeVolta).mapField('view')?['seusToques'], 1);
    await anaDeVolta.leave();
  });
}
