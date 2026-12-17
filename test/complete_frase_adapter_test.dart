import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';
import 'package:mansao_dos_segredos/multiplayer/complete_frase_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

/// Sala com o Complete a frase e 4 jogadores prontos.
({Room room, CompleteFraseAdapter adapter}) makeRoom({
  FraseConfig config = const FraseConfig(
    rounds: 1,
    writeSeconds: 600,
    voteSeconds: 600,
    resultsSeconds: 600,
  ),
}) {
  final adapter = CompleteFraseAdapter(config: config, random: Random(3));
  final room = Room(code: 'ABCD', hostName: 'Anfitrião', adapter: adapter);
  for (final nome in ['Ana', 'Beto', 'Cida']) {
    final player = room.join(name: nome, code: 'ABCD').player!;
    room.setReady(player.id, true);
  }
  return (room: room, adapter: adapter);
}

void main() {
  group('complete a frase: adaptador na sala', () {
    test('sala exige pelo menos 3 jogadores para este jogo', () {
      final adapter = CompleteFraseAdapter();
      final room = Room(code: 'ABCD', hostName: 'Anfitrião', adapter: adapter);
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      room.setReady(ana.id, true);
      expect(room.canStart, isFalse);
      expect(room.start(room.host.id).errorCode, 'jogadores_insuficientes');
      adapter.dispose();
    });

    test('partida completa pela sala: escrever, votar, pódio e de novo', () {
      final (:room, :adapter) = makeRoom();
      expect(room.start(room.host.id).ok, isTrue);
      expect(room.phase, RoomPhase.playing);
      expect(adapter.viewFor(room.host.id)['gameId'], 'complete-a-frase');
      expect(adapter.viewFor(room.host.id)['fase'], 'escrita');

      for (final player in room.players) {
        final result = room.act(player.id, {
          'kind': 'resposta',
          'texto': 'resposta de ${player.name}',
        });
        expect(result.ok, isTrue, reason: player.name);
      }
      expect(adapter.viewFor(room.host.id)['fase'], 'votacao');

      // Votar na própria resposta é rejeitado pela sala.
      final view = adapter.viewFor(room.host.id);
      final respostas = (view['respostas'] as List).cast<Map>();
      final minha = respostas.firstWhere((r) => r['minha'] == true)['id'];
      expect(
        room.act(room.host.id, {'kind': 'voto', 'respostaId': minha}).ok,
        isFalse,
      );

      for (final player in room.players) {
        final v = adapter.viewFor(player.id);
        final alvo = (v['respostas'] as List).cast<Map>().firstWhere(
          (r) => r['minha'] != true,
        )['id'];
        expect(
          room.act(player.id, {'kind': 'voto', 'respostaId': alvo}).ok,
          isTrue,
        );
      }
      expect(adapter.viewFor(room.host.id)['fase'], 'resultados');

      // Anfitrião avança para o pódio; sala marca encerrada.
      expect(room.act(room.host.id, {'kind': 'avancar'}).ok, isTrue);
      expect(adapter.isFinished, isTrue);
      expect(room.phase, RoomPhase.finished);
      expect(adapter.viewFor(room.host.id)['vencedores'], isNotEmpty);

      // Convidado não reinicia; anfitrião joga de novo na mesma sala.
      final ana = room.players[1];
      expect(room.act(ana.id, {'kind': 'jogar_de_novo'}).ok, isFalse);
      expect(room.act(room.host.id, {'kind': 'jogar_de_novo'}).ok, isTrue);
      expect(room.phase, RoomPhase.playing);
      expect(adapter.viewFor(room.host.id)['fase'], 'escrita');
      expect(adapter.viewFor(room.host.id)['rodada'], 1);
      adapter.dispose();
    });

    test('ação com tipo inesperado vira erro, não exceção', () {
      final (:room, :adapter) = makeRoom();
      expect(room.start(room.host.id).ok, isTrue);
      expect(
        room.act(room.host.id, {'kind': 'resposta', 'texto': 123}).ok,
        isFalse,
      );
      expect(
        room.act(room.host.id, {'kind': 'voto', 'respostaId': 42}).ok,
        isFalse,
      );
      expect(adapter.viewFor(room.host.id)['fase'], 'escrita');
      adapter.dispose();
    });

    test('relógio do adaptador encerra a escrita por tempo e avisa', () async {
      final (:room, :adapter) = makeRoom(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 0,
          voteSeconds: 600,
          resultsSeconds: 600,
        ),
      );
      var avisos = 0;
      adapter.onStateChanged = () => avisos++;
      expect(room.start(room.host.id).ok, isTrue);
      expect(adapter.viewFor(room.host.id)['fase'], 'escrita');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(adapter.viewFor(room.host.id)['fase'], 'votacao');
      expect(avisos, greaterThan(0));
      adapter.dispose();
    });
  });
}
