import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/dupla_games_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

({Room room, RoomPlayer guest}) makeDuoRoom(GameAdapter adapter) {
  final room = Room(
    code: 'DUO2',
    hostName: 'Ana',
    adapter: adapter,
    maxPlayers: adapter.maxPlayers,
  );
  final guest = room.join(name: 'Bia', code: 'DUO2').player!;
  room.setReady(guest.id, true);
  return (room: room, guest: guest);
}

void main() {
  group('Sintonia', () {
    test('aceita até oito participantes e limita a sala', () {
      final adapter = SintoniaAdapter();
      final (:room, :guest) = makeDuoRoom(adapter);
      expect(room.minPlayers, 2);
      expect(room.maxPlayers, 8);
      expect(room.canStart, isTrue);
      for (var index = 3; index <= 8; index++) {
        expect(room.join(name: 'Pessoa $index', code: 'DUO2').ok, isTrue);
      }
      expect(room.join(name: 'Pessoa 9', code: 'DUO2').errorCode, 'sala_cheia');
      // Limpe os convidados extras antes de começar, usando uma sala nova de teste.
      final playable = Room(
        code: 'DUP3',
        hostName: 'Ana',
        adapter: SintoniaAdapter(),
      );
      final second = playable.join(name: 'Bia', code: 'DUP3').player!;
      playable.setReady(second.id, true);
      expect(playable.start(playable.host.id).ok, isTrue);
      expect(room.start(room.host.id).ok, isFalse);
      adapter.dispose();
    });

    test('esconde a escolha do parceiro até os dois responderem', () {
      final adapter = SintoniaAdapter();
      final (:room, :guest) = makeDuoRoom(adapter);
      room.start(room.host.id);
      expect(
        room.act(room.host.id, {'kind': 'responder', 'choice': 2}).ok,
        isTrue,
      );
      final hostView = adapter.viewFor(room.host.id);
      final guestView = adapter.viewFor(guest.id);
      expect(hostView['phase'], 'answering');
      expect(hostView['myAnswer'], 2);
      expect(guestView['partnerAnswered'], isTrue);
      expect(guestView['partnerAnswer'], isNull);
      expect(room.act(guest.id, {'kind': 'responder', 'choice': 2}).ok, isTrue);
      expect(adapter.viewFor(room.host.id)['phase'], 'reveal');
      expect(adapter.viewFor(room.host.id)['partnerAnswer'], 2);
      expect(adapter.viewFor(guest.id)['matches'], 1);
      expect(room.act(room.host.id, {'kind': 'continuar'}).ok, isTrue);
      expect(adapter.viewFor(room.host.id)['phase'], 'reveal');
      expect(room.act(guest.id, {'kind': 'continuar'}).ok, isTrue);
      expect(adapter.viewFor(room.host.id)['round'], 2);
      expect(adapter.viewFor(room.host.id)['phase'], 'answering');
      adapter.dispose();
    });

    test('conclui seis perguntas e permite reinício pelo anfitrião', () {
      final adapter = SintoniaAdapter();
      final (:room, :guest) = makeDuoRoom(adapter);
      room.start(room.host.id);
      for (var round = 0; round < SintoniaAdapter.totalRounds; round++) {
        expect(
          room.act(room.host.id, {'kind': 'responder', 'choice': 1}).ok,
          isTrue,
        );
        expect(
          room.act(guest.id, {'kind': 'responder', 'choice': 1}).ok,
          isTrue,
        );
        expect(room.act(room.host.id, {'kind': 'continuar'}).ok, isTrue);
        expect(room.act(guest.id, {'kind': 'continuar'}).ok, isTrue);
      }
      expect(adapter.isFinished, isTrue);
      expect(room.phase, RoomPhase.finished);
      expect(room.act(guest.id, {'kind': 'jogar_de_novo'}).ok, isFalse);
      expect(room.act(room.host.id, {'kind': 'jogar_de_novo'}).ok, isTrue);
      expect(room.phase, RoomPhase.playing);
      expect(adapter.viewFor(room.host.id)['round'], 1);
      adapter.dispose();
    });
  });

  group('Duelo de Pistas', () {
    test('a palavra secreta só aparece para quem dá a pista', () {
      final adapter = DueloPistasAdapter(random: Random(8));
      final (:room, :guest) = makeDuoRoom(adapter);
      room.start(room.host.id);
      final hostView = adapter.viewFor(room.host.id);
      final guestView = adapter.viewFor(guest.id);
      expect(hostView['isClueGiver'], isTrue);
      expect(hostView['word'], isNotNull);
      expect(guestView['isClueGiver'], isFalse);
      expect(guestView['word'], isNull);
      final secret = hostView['word'] as String;
      expect(
        room.act(room.host.id, {
          'kind': 'pista',
          'text': 'Lembra uma aventura',
        }).ok,
        isTrue,
      );
      expect(adapter.viewFor(guest.id)['clue'], 'Lembra uma aventura');
      expect(room.act(guest.id, {'kind': 'chute', 'text': secret}).ok, isTrue);
      expect(adapter.viewFor(guest.id)['roundResult'], 'correct');
      expect(adapter.viewFor(guest.id)['word'], secret);
      expect(adapter.viewFor(guest.id)['myScore'], 3);
      expect(adapter.viewFor(room.host.id)['myScore'], 2);
      expect(room.act(room.host.id, {'kind': 'continuar'}).ok, isTrue);
      expect(room.act(guest.id, {'kind': 'continuar'}).ok, isTrue);
      expect(adapter.viewFor(guest.id)['round'], 2);
      expect(adapter.viewFor(guest.id)['isClueGiver'], isTrue);
      expect(adapter.viewFor(room.host.id)['word'], isNull);
      adapter.dispose();
    });

    test('três erros encerram a rodada e pista impossível não pontua', () {
      final adapter = DueloPistasAdapter(random: Random(4));
      final (:room, :guest) = makeDuoRoom(adapter);
      room.start(room.host.id);
      expect(
        room.act(room.host.id, {
          'kind': 'pista',
          'text': 'Uma pista qualquer',
        }).ok,
        isTrue,
      );
      for (final guess in ['erro um', 'erro dois', 'erro tres']) {
        expect(room.act(guest.id, {'kind': 'chute', 'text': guess}).ok, isTrue);
      }
      expect(adapter.viewFor(room.host.id)['phase'], 'reveal');
      expect(adapter.viewFor(room.host.id)['roundResult'], 'missed');
      expect(adapter.viewFor(room.host.id)['myScore'], 0);
      adapter.dispose();
    });
  });
}
