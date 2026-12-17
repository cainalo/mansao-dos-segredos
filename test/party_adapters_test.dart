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
    test(
      'entrega papel privado sem revelar papéis dos vivos na visão pública',
      () {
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
          expect(
            publicPlayers.every((item) => !item.containsKey('role')),
            isTrue,
          );
        }
      },
    );
    test('qualquer participante vivo pode abrir a votação', () {
      final adapter = CidadeDormeAdapter();
      final players = samplePlayers(4);
      adapter.start(players);

      for (final player in players) {
        final view = adapter.viewFor(player.id);
        if (view['nightActor'] != true) continue;
        final options = (view['nightOptions'] as List)
            .whereType<Map>()
            .map(
              (item) =>
                  item.map((key, value) => MapEntry(key.toString(), value)),
            )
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
          .where((player) => player['alive'] == true && player['id'] != 'p1')
          .first;

      expect(
        adapter.handleAction(aliveNonHost['id'] as String, {
          'kind': 'iniciar_votacao',
        }),
        isNull,
      );
      expect(adapter.viewFor(aliveNonHost['id'] as String)['phase'], 'voting');
    });
  });

  group('Infiltrado', () {
    test(
      'distribui palavras privadas, recolhe pistas e resolve palpite final',
      () {
        final adapter = InfiltradoAdapter();
        final players = samplePlayers(4);
        adapter.start(players);

        // Ninguém sabe quem é o infiltrado — nem ele. O teste o encontra
        // pela palavra diferente, como um observador externo faria.
        final words = {
          for (final player in players)
            player.id: adapter.viewFor(player.id)['word'] as String,
        };
        final groupWord = words.values.firstWhere(
          (word) => words.values.where((w) => w == word).length > 1,
        );
        final spy = players.firstWhere(
          (player) => words[player.id] != groupWord,
        );
        final groupPlayer = players.firstWhere((player) => player.id != spy.id);
        expect(adapter.viewFor(spy.id).containsKey('isInfiltrator'), isFalse);

        expect(adapter.viewFor(spy.id).containsKey('groupWord'), isFalse);
        expect(adapter.viewFor(groupPlayer.id)['word'], isNotEmpty);
        expect(adapter.viewFor(spy.id)['word'], isNot(groupWord));

        for (final player in players) {
          expect(
            adapter.handleAction(player.id, {
              'kind': 'clue',
              'text': 'pista ' + player.name.split(' ').first,
            }),
            isNull,
          );
        }
        expect(adapter.viewFor(groupPlayer.id)['phase'], 'votes');

        for (final player in players) {
          final target = player.id == spy.id ? groupPlayer.id : spy.id;
          expect(
            adapter.handleAction(player.id, {
              'kind': 'vote',
              'targetId': target,
            }),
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
      },
    );
  });

  group('Contagem Silenciosa', () {
    test(
      'premia alternância e reinicia a sequência quando uma pessoa repete',
      () {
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
        expect(adapter.viewFor('p1')['best'], 2);
        expect(adapter.isFinished, isFalse);
      },
    );

    test('toque duplo e número atrasado não punem, mas colisão derruba', () {
      final adapter = ContagemSilenciosaAdapter();
      adapter.start(samplePlayers(3));

      expect(
        adapter.handleAction('p1', {'kind': 'next_number', 'number': 1}),
        isNull,
      );
      // Toque duplo de quem acabou de contar: ignorado.
      expect(
        adapter.handleAction('p1', {'kind': 'next_number', 'number': 1}),
        isNull,
      );
      expect(adapter.viewFor('p2')['count'], 1);
      expect(adapter.viewFor('p2')['failures'], 0);

      expect(
        adapter.handleAction('p2', {'kind': 'next_number', 'number': 2}),
        isNull,
      );
      // Número atrasado da rede: avisa sem derrubar a sequência.
      expect(
        adapter.handleAction('p3', {'kind': 'next_number', 'number': 1}),
        isNotNull,
      );
      expect(adapter.viewFor('p1')['count'], 2);
      expect(adapter.viewFor('p1')['failures'], 0);

      // Outra pessoa tentando o mesmo número que acabou de entrar: colisão.
      expect(
        adapter.handleAction('p3', {'kind': 'next_number', 'number': 2}),
        isNull,
      );
      expect(adapter.viewFor('p1')['count'], 0);
      expect(adapter.viewFor('p1')['failures'], 1);
      expect(adapter.viewFor('p1')['best'], 2);
    });

    test('alvo é vencível e vencer sobe o nível', () {
      final adapter = ContagemSilenciosaAdapter();
      adapter.start(samplePlayers(12));
      expect(adapter.viewFor('p1')['target'], 24);

      final small = ContagemSilenciosaAdapter();
      small.start(samplePlayers(2));
      expect(small.viewFor('p1')['target'], 10);
      expect(small.viewFor('p1')['level'], 1);

      for (var number = 1; number <= 10; number++) {
        final playerId = number.isOdd ? 'p1' : 'p2';
        expect(
          small.handleAction(playerId, {
            'kind': 'next_number',
            'number': number,
          }),
          isNull,
        );
      }
      expect(small.isFinished, isTrue);
      expect(small.handleAction('p2', {'kind': 'jogar_de_novo'}), isNotNull);
      expect(small.handleAction('p1', {'kind': 'jogar_de_novo'}), isNull);
      expect(small.viewFor('p1')['level'], 2);
      expect(small.viewFor('p1')['target'], 14);
      expect(small.viewFor('p1')['count'], 0);
      expect(small.viewFor('p1')['best'], 10);
    });
  });

  group('História em Cadeia', () {
    test('alterna turnos entre celulares e encerra no limite combinado', () {
      final adapter = HistoriaEmCadeiaAdapter();
      final players = samplePlayers(3);
      adapter.start(players);

      expect(adapter.viewFor('p1')['yourTurn'], isTrue);
      expect(adapter.viewFor('p2')['yourTurn'], isFalse);
      expect(adapter.viewFor('p1')['opening'], isA<String>());
      expect((adapter.viewFor('p1')['opening'] as String).isNotEmpty, isTrue);
      expect(adapter.viewFor('p1')['storyTitle'], isNull);

      for (var turn = 0; turn < 6; turn++) {
        final currentPlayerId = 'p' + ((turn % 3) + 1).toString();
        // A carta de reviravolta só aparece para quem escreve o meio.
        final view = adapter.viewFor(currentPlayerId);
        if (turn == 3) {
          expect(view['twist'], isA<String>());
          expect(adapter.viewFor('p2')['twist'], isNull);
        } else {
          expect(view['twist'], isNull);
        }
        expect(view['isFinalTurn'], turn == 5);
        expect(
          adapter.handleAction(currentPlayerId, {
            'kind': 'story_word',
            'text': 'Trecho número $turn da história',
          }),
          isNull,
        );
      }

      expect(adapter.isFinished, isTrue);
      expect(adapter.viewFor('p1')['story'], hasLength(6));
      expect(adapter.viewFor('p1')['storyTitle'], isA<String>());
    });

    test('não aceita contribuição fora da vez nem trecho curto demais', () {
      final adapter = HistoriaEmCadeiaAdapter();
      adapter.start(samplePlayers(3));
      expect(
        adapter.handleAction('p2', {'kind': 'story_word', 'text': 'Invasão'}),
        isNotNull,
      );
      expect(
        adapter.handleAction('p1', {'kind': 'story_word', 'text': 'oi'}),
        isNotNull,
      );
    });

    test('jogar de novo gira quem abre a história', () {
      final adapter = HistoriaEmCadeiaAdapter();
      adapter.start(samplePlayers(3));
      for (var turn = 0; turn < 6; turn++) {
        final currentPlayerId = 'p' + ((turn % 3) + 1).toString();
        adapter.handleAction(currentPlayerId, {
          'kind': 'story_word',
          'text': 'Trecho número $turn da história',
        });
      }
      expect(adapter.isFinished, isTrue);
      expect(adapter.handleAction('p2', {'kind': 'jogar_de_novo'}), isNotNull);
      expect(adapter.handleAction('p1', {'kind': 'jogar_de_novo'}), isNull);
      expect(adapter.viewFor('p2')['yourTurn'], isTrue);
      expect(adapter.viewFor('p1')['story'], isEmpty);
    });
  });
}
