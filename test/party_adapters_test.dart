// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/cidade_dorme_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/party_adapters.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

List<RoomPlayer> samplePlayers(int count) => [
      for (var index = 0; index < count; index++)
        RoomPlayer(
          id: 'p' + (index + 1).toString(),
          name: 'Pessoa ' + (index + 1).toString(),
          token: 'token-' + (index + 1).toString(),
          isHost: index == 0,
          ready: true,
        ),
    ];

void main() {
  group('Cidade Dorme multiplayer', () {
    test('entrega papel privado sem revelar papéis dos vivos na visão pública', () {
      final adapter = CidadeDormeAdapter();
      final players = samplePlayers(4);
      adapter.start(players);

      for (final player in players) {
        final view = adapter.viewFor(player.id);
        expect(view['gameId'], 'cidade-dorme');
        expect(view['role'], isA<String>());
        final public = Map<String, Object?>.from(view['public'] as Map);
        final publicPlayers = (public['players'] as List)
            .map((item) => Map<String, Object?>.from(item as Map))
            .toList();
        expect(publicPlayers, hasLength(4));
        expect(publicPlayers.every((item) => item['alive'] == true), isTrue);
        expect(publicPlayers.every((item) => !item.containsKey('role')), isTrue);
      }
    });
    test('qualquer participante vivo pode abrir a votação', () {
      final adapter = CidadeDormeAdapter();
      final players = samplePlayers(4);
      adapter.start(players);

      for (final player in players) {
        final view = adapter.viewFor(player.id);
        if (view['nightActor'] != true) continue;
        final options = (view['nightOptions'] as List)
            .whereType<Map>()
            .map((item) => item.map((key, value) => MapEntry(key.toString(), value)))
            .toList();
        expect(options, isNotEmpty);
        final option = options.first;
        expect(
          adapter.handleAction(player.id, {
            'kind': 'acao_noite',
            'action': option['action'],
            'targetId': option['targetId'],
          }),
          isNull,
        );
      }

      final public = Map<String, Object?>.from(
        adapter.viewFor('p2')['public'] as Map,
      );
      expect(public['phase'], 'day');
      final aliveNonHost = (public['players'] as List)
          .whereType<Map>()
          .where((player) =>
              player['alive'] == true && player['id'] != 'p1')
          .first;

      expect(
        adapter.handleAction(
          aliveNonHost['id'] as String,
          {'kind': 'iniciar_votacao'},
        ),
        isNull,
      );
      expect(
        adapter.viewFor(aliveNonHost['id'] as String)['phase'],
        'voting',
      );
    });
  });

  group('Infiltrado', () {
    test('distribui palavras privadas, recolhe pistas e resolve palpite final', () {
      final adapter = InfiltradoAdapter();
      final players = samplePlayers(4);
      adapter.start(players);

      final spy = players.firstWhere(
        (player) => adapter.viewFor(player.id)['isInfiltrator'] == true,
      );
      final groupPlayer = players.firstWhere((player) => player.id != spy.id);
      final groupWord = adapter.viewFor(groupPlayer.id)['word'] as String;

      expect(adapter.viewFor(spy.id).containsKey('groupWord'), isFalse);
      expect(adapter.viewFor(groupPlayer.id)['word'], isNotEmpty);
      expect(adapter.viewFor(spy.id)['word'], isNot(groupWord));

      for (final player in players) {
        expect(
          adapter.handleAction(player.id, {
            'kind': 'clue',
            'text': 'Uma pista discreta ' + player.name,
          }),
          isNull,
        );
      }
      expect(adapter.viewFor(groupPlayer.id)['phase'], 'votes');

      for (final player in players) {
        final target = player.id == spy.id ? groupPlayer.id : spy.id;
        expect(
          adapter.handleAction(player.id, {'kind': 'vote', 'targetId': target}),
          isNull,
        );
      }

      expect(adapter.viewFor(spy.id)['phase'], 'guess');
      expect(adapter.viewFor(spy.id)['canGuess'], isTrue);
      expect(
        adapter.handleAction(spy.id, {'kind': 'guess', 'text': groupWord}),
        isNull,
      );
      expect(adapter.isFinished, isTrue);
      expect(adapter.viewFor(spy.id)['winner'], 'infiltrado');
    });
  });

  group('Contagem Silenciosa', () {
    test('premia alternância e reinicia a sequência quando uma pessoa repete', () {
      final adapter = ContagemSilenciosaAdapter();
      final players = samplePlayers(2);
      adapter.start(players);

      expect(
        adapter.handleAction('p1', {'kind': 'next_number', 'number': 1}),
        isNull,
      );
      expect(adapter.viewFor('p2')['count'], 1);

      expect(
        adapter.handleAction('p2', {'kind': 'next_number', 'number': 2}),
        isNull,
      );
      expect(adapter.viewFor('p1')['count'], 2);

      expect(
        adapter.handleAction('p2', {'kind': 'next_number', 'number': 3}),
        isNull,
      );
      expect(adapter.viewFor('p1')['count'], 0);
      expect(adapter.viewFor('p1')['failures'], 1);
      expect(adapter.isFinished, isFalse);
    });
  });

  group('História em Cadeia', () {
    test('alterna turnos entre celulares e encerra no limite combinado', () {
      final adapter = HistoriaEmCadeiaAdapter();
      final players = samplePlayers(3);
      adapter.start(players);

      expect(adapter.viewFor('p1')['yourTurn'], isTrue);
      expect(adapter.viewFor('p2')['yourTurn'], isFalse);

      for (var turn = 0; turn < 6; turn++) {
        final currentPlayerId = 'p' + ((turn % 3) + 1).toString();
        expect(
          adapter.handleAction(currentPlayerId, {
            'kind': 'story_word',
            'text': 'Trecho número $turn',
          }),
          isNull,
        );
      }

      expect(adapter.isFinished, isTrue);
      expect(adapter.viewFor('p1')['story'], hasLength(6));
    });

    test('não aceita contribuição fora da vez', () {
      final adapter = HistoriaEmCadeiaAdapter();
      adapter.start(samplePlayers(3));
      expect(
        adapter.handleAction('p2', {'kind': 'story_word', 'text': 'Invasão'}),
        isNotNull,
      );
    });
  });
}
