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

    test('visão antes de começar já diz o mínimo e o máximo', () {
      final adapter = CompleteFraseAdapter();
      final view = adapter.viewFor('ninguem');
      expect(view['fase'], 'aguardando');
      expect(view['minJogadores'], 3);
      expect(view['maxJogadores'], 12);
      expect(adapter.matchNumber, 0);
      adapter.dispose();
    });

    test('relógio injetável torna o tempo da fase determinístico', () async {
      var agora = DateTime(2026, 12, 17, 20);
      final adapter = CompleteFraseAdapter(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
        ),
        random: Random(3),
        clock: () => agora,
      );
      final room = Room(code: 'ABCD', hostName: 'Anfitrião', adapter: adapter);
      for (final nome in ['Ana', 'Beto']) {
        final player = room.join(name: nome, code: 'ABCD').player!;
        room.setReady(player.id, true);
      }
      expect(room.start(room.host.id).ok, isTrue);
      expect(adapter.viewFor(room.host.id)['segundosRestantes'], 60);
      expect(adapter.viewFor(room.host.id)['formato'], 'completar');
      // Sem o relógio falso andar, a fase não vira sozinha.
      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(adapter.viewFor(room.host.id)['fase'], 'escrita');
      agora = agora.add(const Duration(seconds: 61));
      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(adapter.viewFor(room.host.id)['fase'], 'votacao');
      adapter.dispose();
    });

    test('desconectado não trava e desvotar funciona pela sala', () {
      final (:room, :adapter) = makeRoom();
      expect(room.start(room.host.id).ok, isTrue);
      final cida = room.players[3];
      adapter.setConnected(cida.id, false);
      for (final player in room.players.take(3)) {
        expect(
          room.act(player.id, {
            'kind': 'resposta',
            'texto': 'resposta de ${player.name}',
          }).ok,
          isTrue,
        );
      }
      // Os três conectados responderam: votação abre sem a Cida.
      expect(adapter.viewFor(room.host.id)['fase'], 'votacao');
      final view = adapter.viewFor(room.host.id);
      final alvo = (view['respostas'] as List).cast<Map>().firstWhere(
        (r) => r['minha'] != true,
      )['id'];
      expect(
        room.act(room.host.id, {'kind': 'voto', 'respostaId': alvo}).ok,
        isTrue,
      );
      expect(room.act(room.host.id, {'kind': 'desvotar'}).ok, isTrue);
      expect(adapter.viewFor(room.host.id)['meuVoto'], isNull);
      adapter.dispose();
    });
    test('visão aguardando expõe modo, ajustes e catálogo de modos', () {
      final adapter = CompleteFraseAdapter(
        config: const FraseConfig(
          modo: 'relampago',
          roboAtivo: false,
          rodadaFinalDobro: false,
          pontosPorVoto: 10,
          bonusMaisVotada: 5,
        ),
      );
      final view = adapter.viewFor('ninguem');
      expect(view['fase'], 'aguardando');
      expect(view['modo'], 'relampago');
      expect(view['modoNome'], 'Relâmpago');
      expect(view['modoDescricao'], isNotEmpty);
      expect(view['clima'], 'misto');
      expect(view['totalRodadas'], 3);
      expect(view['roboAtivo'], isFalse);
      expect(view['rodadaFinalDobro'], isFalse);
      expect(view['pontosPorVoto'], 10);
      expect(view['bonusMaisVotada'], 5);
      final modos = (view['modosDisponiveis'] as List).cast<Map>();
      expect(modos.length, 5);
      expect(modos.map((m) => m['id']).toList(), FraseConfig.modoIds);
      for (final modo in modos) {
        expect(modo['descricao'], isNotEmpty, reason: '${modo['id']}');
      }
      final configuracao = (view['configuracao'] as Map)
          .cast<String, Object?>();
      expect(configuracao['modo'], 'relampago');
      expect(configuracao['writeSeconds'], 30);
      adapter.dispose();
    });

    test('partida pela sala com modo família, robô desligado e pontos '
        'customizados', () {
      final (:room, :adapter) = makeRoom(
        config: const FraseConfig(
          modo: 'familia',
          rounds: 1,
          writeSeconds: 600,
          voteSeconds: 600,
          resultsSeconds: 600,
          roboAtivo: false,
          pontosPorVoto: 10,
          bonusMaisVotada: 5,
        ),
      );
      expect(room.start(room.host.id).ok, isTrue);
      var view = adapter.viewFor(room.host.id);
      expect(view['modo'], 'familia');
      expect(view['clima'], 'familia');
      expect(view['roboAtivo'], isFalse);
      // Três respondem; a Cida não, e sem robô ela fica sem resposta.
      for (final player in room.players.take(3)) {
        expect(
          room.act(player.id, {
            'kind': 'resposta',
            'texto': 'resposta de ${player.name}',
          }).ok,
          isTrue,
        );
      }
      expect(room.act(room.host.id, {'kind': 'avancar'}).ok, isTrue);
      view = adapter.viewFor(room.host.id);
      expect(view['fase'], 'votacao');
      expect((view['respostas'] as List).length, 3);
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
      view = adapter.viewFor(room.host.id);
      expect(view['fase'], 'resultados');
      final resultados = (view['resultados'] as List).cast<Map>();
      expect(resultados.length, 3);
      expect(resultados.any((r) => r['robo'] == true), isFalse);
      final placar = (view['placar'] as List).cast<Map>();
      expect(placar.any((e) => e['robo'] == true), isFalse);
      final regras = (view['regras'] as Map).cast<String, Object?>();
      expect(regras['modo'], 'familia');
      expect(regras['pontosPorVoto'], 10);
      expect(regras['bonusMaisVotada'], 5);
      expect((regras['modosDisponiveis'] as List).length, 5);
      adapter.dispose();
    });
  });
}
