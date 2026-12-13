import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

Room makeRoom() => Room(code: 'ABCD', hostName: 'Anfitrião');

void main() {
  group('sala: entrada', () {
    test('anfitrião já entra pronto e convidado entra no lobby', () {
      final room = makeRoom();
      expect(room.host.ready, isTrue);
      final result = room.join(name: 'Ana', code: 'abcd');
      expect(result.ok, isTrue);
      expect(room.players.length, 2);
      expect(result.player!.ready, isFalse);
    });

    test('código errado é rejeitado', () {
      final room = makeRoom();
      final result = room.join(name: 'Ana', code: 'XXXX');
      expect(result.ok, isFalse);
      expect(result.errorCode, 'codigo_invalido');
      expect(room.players.length, 1);
    });

    test('nome duplicado e nome inválido são rejeitados', () {
      final room = makeRoom();
      room.join(name: 'Ana', code: 'ABCD');
      expect(room.join(name: 'ana', code: 'ABCD').errorCode, 'nome_duplicado');
      expect(room.join(name: '  ', code: 'ABCD').errorCode, 'nome_invalido');
    });

    test('limite de 12 jogadores', () {
      final room = makeRoom();
      for (var i = 0; i < 11; i++) {
        expect(room.join(name: 'Jogador $i', code: 'ABCD').ok, isTrue);
      }
      final result = room.join(name: 'Extra', code: 'ABCD');
      expect(result.ok, isFalse);
      expect(result.errorCode, 'sala_cheia');
    });

    test('lobby transmitido não vaza tokens', () {
      final room = makeRoom();
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      final lobby = room.lobbyJson().toString();
      expect(lobby.contains(ana.token), isFalse);
      expect(lobby.contains(room.host.token), isFalse);
    });
  });

  group('sala: prontidão e início', () {
    test('só começa com gente suficiente e todos prontos', () {
      final room = makeRoom();
      expect(room.canStart, isFalse);
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      expect(room.canStart, isFalse);
      room.setReady(ana.id, true);
      expect(room.canStart, isTrue);
    });

    test('convidado não pode iniciar; anfitrião pode', () {
      final room = makeRoom();
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      room.setReady(ana.id, true);
      expect(room.start(ana.id).errorCode, 'so_anfitriao');
      expect(room.start(room.host.id).ok, isTrue);
      expect(room.phase, RoomPhase.playing);
    });

    test('jogador novo não entra com a partida iniciada', () {
      final room = makeRoom();
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      room.setReady(ana.id, true);
      room.start(room.host.id);
      final result = room.join(name: 'Beto', code: 'ABCD');
      expect(result.errorCode, 'partida_iniciada');
    });
  });

  group('sala: ações e adaptador', () {
    test('ação roteia ao adaptador e visão é por jogador', () {
      final room = makeRoom();
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      room.setReady(ana.id, true);
      room.start(room.host.id);

      expect(room.act(ana.id, {'kind': 'toque'}).ok, isTrue);
      expect(room.act(ana.id, {'kind': 'toque'}).ok, isTrue);
      expect(room.act(room.host.id, {'kind': 'toque'}).ok, isTrue);

      final anaView = room.adapter.viewFor(ana.id);
      final hostView = room.adapter.viewFor(room.host.id);
      expect(anaView['seusToques'], 2);
      expect(hostView['seusToques'], 1);
      expect(anaView['ultimoToqueDe'], 'Anfitrião');
    });

    test('ação inválida e ação fora da partida são rejeitadas', () {
      final room = makeRoom();
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      expect(room.act(ana.id, {'kind': 'toque'}).errorCode, 'fora_da_partida');
      room.setReady(ana.id, true);
      room.start(room.host.id);
      expect(room.act(ana.id, {'kind': 'outra'}).errorCode, 'acao_invalida');
      expect(
        room.act('ninguem', {'kind': 'toque'}).errorCode,
        'jogador_desconhecido',
      );
    });
  });

  group('sala: desconexão e reconexão', () {
    test('reconecta com token como o mesmo jogador, mesmo em partida', () {
      final room = makeRoom();
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      room.setReady(ana.id, true);
      room.start(room.host.id);
      room.act(ana.id, {'kind': 'toque'});

      room.disconnect(ana.id);
      expect(ana.connected, isFalse);
      expect(room.act(ana.id, {'kind': 'toque'}).ok, isFalse);

      final back = room.join(name: 'Ana', code: 'ABCD', token: ana.token);
      expect(back.ok, isTrue);
      expect(back.player!.id, ana.id);
      expect(ana.connected, isTrue);
      expect(room.adapter.viewFor(ana.id)['seusToques'], 1);
    });

    test('token errado não reconecta nem duplica jogador em partida', () {
      final room = makeRoom();
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      room.setReady(ana.id, true);
      room.start(room.host.id);
      final result = room.join(name: 'Ana', code: 'ABCD', token: 'token-falso');
      expect(result.ok, isFalse);
      expect(room.players.length, 2);
    });

    test('saída no lobby remove; desconectado não trava o início', () {
      final room = makeRoom();
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      final beto = room.join(name: 'Beto', code: 'ABCD').player!;
      room.setReady(ana.id, true);
      room.leave(beto.id);
      expect(room.players.length, 2);
      expect(room.canStart, isTrue);
    });
  });
}
