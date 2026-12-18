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
    // Estes testes jogam direto; a criação (ligada por padrão na
    // sala) tem cobertura própria em frases_criadas_test.dart.
    criacaoFrases: false,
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

List<Map> _meusDesafios(CompleteFraseAdapter adapter, String playerId) =>
    (adapter.viewFor(playerId)['meusDesafios'] as List).cast<Map>();

void _responderTodos(Room room, CompleteFraseAdapter adapter) {
  for (final player in room.players) {
    for (final desafio in _meusDesafios(adapter, player.id)) {
      if (desafio['respondido'] == true) continue;
      final itens = desafio['itens'] as int? ?? 1;
      final texto = itens > 1
          ? 'um de ${player.name}\ndois de ${player.name}\ntrês de ${player.name}'
          : 'resposta de ${player.name} em ${desafio['id']}';
      final result = room.act(player.id, {
        'kind': 'responder',
        'desafioId': desafio['id'],
        'texto': texto,
      });
      expect(result.ok, isTrue, reason: '${player.name}: ${result.errorCode}');
    }
  }
}

/// Todos confirmam para passar da etapa atual (revelação ou
/// resultados) — tempo só na hora de responder.
void _confirmarTodos(Room room) {
  for (final player in room.players) {
    final result = room.act(player.id, {'kind': 'confirmar'});
    expect(result.ok, isTrue, reason: '${player.name}: ${result.errorCode}');
  }
}

void _votarTodos(Room room, CompleteFraseAdapter adapter) {
  var guard = 0;
  while (adapter.viewFor(room.host.id)['fase'] == 'votacao' && guard++ < 100) {
    final indice = adapter.viewFor(room.host.id)['confrontoIndice'];
    final etapa = adapter.viewFor(room.host.id)['etapaConfronto'];
    if (etapa == 'revelacao') {
      // Revelação completa em cena: só passa com todos confirmando.
      expect(adapter.viewFor(room.host.id)['aguardandoConfirmacao'], isTrue);
      _confirmarTodos(room);
      continue;
    }
    for (final player in room.players) {
      final view = adapter.viewFor(player.id);
      if (view['fase'] != 'votacao' || view['confrontoIndice'] != indice) {
        break;
      }
      final confronto = view['confrontoAtual'] as Map?;
      if (confronto == null ||
          confronto['possoVotar'] != true ||
          confronto['meuVoto'] != null) {
        continue;
      }
      final alvo = ((confronto['respostas'] as List).cast<Map>()).first['id'];
      final result = room.act(player.id, {'kind': 'votar', 'answerId': alvo});
      expect(result.ok, isTrue, reason: '${player.name}: ${result.errorCode}');
    }
    if (adapter.viewFor(room.host.id)['fase'] == 'votacao' &&
        adapter.viewFor(room.host.id)['confrontoIndice'] == indice &&
        adapter.viewFor(room.host.id)['etapaConfronto'] == 'apresentacao') {
      // Apresentação é o único ritmo temporizado (3s por passo);
      // aqui o anfitrião adianta a cena para o teste não esperar.
      expect(room.act(room.host.id, {'kind': 'avancar_cena'}).ok, isTrue);
    }
  }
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

    test('antes de começar, a visão já expõe o contrato novo', () {
      final (:room, :adapter) = makeRoom();
      final view = adapter.viewFor(room.host.id);
      expect(view['fase'], 'aguardando');
      expect(view['itens'], 1);
      expect(view['meusDesafios'], isEmpty);
      expect(view['confrontoAtual'], isNull);
      expect(view['confrontosTotal'], 0);
      adapter.dispose();
    });

    test('partida completa pela sala: 2 desafios secretos, confrontos, '
        'pódio e de novo', () {
      final (:room, :adapter) = makeRoom();
      expect(room.start(room.host.id).ok, isTrue);
      expect(room.phase, RoomPhase.playing);
      final view = adapter.viewFor(room.host.id);
      expect(view['gameId'], 'complete-a-frase');
      expect(view['fase'], 'escrita');
      expect(view['totalRespostas'], 8);
      expect(_meusDesafios(adapter, room.host.id), hasLength(2));

      _responderTodos(room, adapter);
      expect(adapter.viewFor(room.host.id)['fase'], 'votacao');
      expect(adapter.viewFor(room.host.id)['confrontoIndice'], 1);
      expect(adapter.viewFor(room.host.id)['confrontosTotal'], 4);

      // Autor do confronto atual não pode votar nele.
      final autor = room.players.firstWhere((p) {
        final confronto = adapter.viewFor(p.id)['confrontoAtual'] as Map;
        return confronto['souAutor'] == true;
      });
      final confrontoAutor = adapter.viewFor(autor.id)['confrontoAtual'] as Map;
      final alvoAutor =
          ((confrontoAutor['respostas'] as List).cast<Map>()).first['id'];
      expect(
        room.act(autor.id, {'kind': 'votar', 'answerId': alvoAutor}).ok,
        isFalse,
      );

      _votarTodos(room, adapter);
      final resultados = adapter.viewFor(room.host.id);
      expect(resultados['fase'], 'resultados');
      expect((resultados['confrontos'] as List), hasLength(4));
      expect(resultados['ultimoConfronto'], isNotNull);
      expect(resultados['aguardandoConfirmacao'], isTrue);
      expect(resultados['semRelogio'], isTrue);

      // Placar só passa com todos confirmando; aí vem o pódio e a
      // sala marca encerrada.
      _confirmarTodos(room);
      expect(adapter.isFinished, isTrue);
      expect(room.phase, RoomPhase.finished);
      expect(adapter.viewFor(room.host.id)['vencedores'], isNotEmpty);

      // Jogar de novo mantém a série e volta à escrita.
      expect(room.act(room.host.id, {'kind': 'jogar_de_novo'}).ok, isTrue);
      expect(adapter.viewFor(room.host.id)['fase'], 'escrita');
      expect(adapter.viewFor(room.host.id)['partida'], 2);
      expect(_meusDesafios(adapter, room.host.id), hasLength(2));
      adapter.dispose();
    });

    test('ações antigas resposta/voto continuam funcionando', () {
      final (:room, :adapter) = makeRoom();
      expect(room.start(room.host.id).ok, isTrue);
      for (final player in room.players) {
        for (var i = 0; i < 2; i++) {
          final result = room.act(player.id, {
            'kind': 'resposta',
            'texto': 'resposta antiga de ${player.name} $i',
          });
          expect(
            result.ok,
            isTrue,
            reason: '${player.name}: ${result.errorCode}',
          );
        }
      }
      expect(adapter.viewFor(room.host.id)['fase'], 'votacao');
      var guard = 0;
      while (adapter.viewFor(room.host.id)['fase'] == 'votacao' &&
          guard++ < 100) {
        final indice = adapter.viewFor(room.host.id)['confrontoIndice'];
        if (adapter.viewFor(room.host.id)['etapaConfronto'] == 'revelacao') {
          // Revelação só passa com todos confirmando.
          _confirmarTodos(room);
          continue;
        }
        for (final player in room.players) {
          final view = adapter.viewFor(player.id);
          if (view['fase'] != 'votacao' || view['confrontoIndice'] != indice) {
            break;
          }
          final confronto = view['confrontoAtual'] as Map?;
          if (confronto?['possoVotar'] != true ||
              confronto?['meuVoto'] != null) {
            continue;
          }
          final alvo =
              ((confronto!['respostas'] as List).cast<Map>()).first['id'];
          expect(
            room.act(player.id, {'kind': 'voto', 'respostaId': alvo}).ok,
            isTrue,
          );
        }
        // Apresentação (único ritmo temporizado): o anfitrião
        // adianta a cena para o teste não esperar os 3s por passo.
        if (adapter.viewFor(room.host.id)['fase'] == 'votacao' &&
            adapter.viewFor(room.host.id)['confrontoIndice'] == indice &&
            adapter.viewFor(room.host.id)['etapaConfronto'] == 'apresentacao') {
          expect(room.act(room.host.id, {'kind': 'avancar_cena'}).ok, isTrue);
        }
      }
      expect(adapter.viewFor(room.host.id)['fase'], 'resultados');
      adapter.dispose();
    });

    test('cena aberta pausa o relógio do anfitrião', () {
      var now = DateTime(2026, 12, 17, 12);
      final adapter = CompleteFraseAdapter(
        config: const FraseConfig(
          rounds: 1,
          writeSeconds: 60,
          voteSeconds: 30,
          resultsSeconds: 15,
          criacaoFrases: false,
        ),
        random: Random(3),
        clock: () => now,
      );
      final room = Room(code: 'ABCD', hostName: 'Anfitrião', adapter: adapter);
      for (final nome in ['Ana', 'Beto']) {
        final player = room.join(name: nome, code: 'ABCD').player!;
        room.setReady(player.id, true);
      }
      expect(room.start(room.host.id).ok, isTrue);
      _responderTodos(room, adapter);
      expect(adapter.viewFor(room.host.id)['fase'], 'votacao');
      // A votação abre pela apresentação cinematográfica: frase em
      // foco por 3s, antes de qualquer voto.
      final abertura = adapter.viewFor(room.host.id);
      expect(abertura['etapaConfronto'], 'apresentacao');
      expect(abertura['passoConfronto'], 0);
      expect(abertura['tempoDaFase'], 3);
      expect(room.act(room.host.id, {'kind': 'cena_aberta'}).ok, isTrue);
      now = now.add(const Duration(minutes: 10));
      final view = adapter.viewFor(room.host.id);
      expect(view['fase'], 'votacao');
      expect(view['confrontoIndice'], 1);
      expect(view['etapaConfronto'], 'apresentacao');
      expect(view['relogioPausado'], isTrue);
      expect(
        view['segundosRestantes'],
        3,
        reason: 'congelado no passo da apresentação, sem avançar a cena',
      );
      expect(room.act(room.host.id, {'kind': 'cena_fechada'}).ok, isTrue);
      adapter.dispose();
    });
  });
}
