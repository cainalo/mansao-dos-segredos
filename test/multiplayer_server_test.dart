import 'dart:async';
import 'dart:io';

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

void main() {
  test('anfitrião e convidado sincronizam lobby, início e ações', () async {
    final room = Room(code: 'ABCD', hostName: 'Anfitrião');
    final server = HostServer(room: room, port: 0);
    await server.start();
    addTearDown(server.stop);
    final target = JoinTarget(
      host: '127.0.0.1',
      port: server.actualPort,
      code: 'ABCD',
    );

    // Página de entrada para quem escaneia o QR sem o app.
    final http = HttpClient();
    final request = await http.get('127.0.0.1', server.actualPort, '/join');
    final response = await request.close();
    final page = await response
        .transform(const SystemEncoding().decoder)
        .join();
    expect(page, contains('Turmora'));
    expect(page, contains('ABCD'));
    expect(page, isNot(contains('github.com')));
    if (hasInstallPageUrl) {
      expect(page, contains(installPageUrl));
    } else {
      expect(page, contains('Página oficial de instalação'));
    }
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
