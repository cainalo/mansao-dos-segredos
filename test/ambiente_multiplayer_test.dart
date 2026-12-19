/// Ambiente da noite ligado ao multiplayer por QR (4.5.0):
/// protocolo, tradução da configuração votada, noite completa na
/// sala (votação → fila → configuração → jogo → placar → próximo),
/// reconexão sem perder estado e compatibilidade com cliente
/// antigo.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/data/complete_frase_phrases.dart';
import 'package:mansao_dos_segredos/data/stop_categories.dart';
import 'package:mansao_dos_segredos/game/ambiente_noite.dart';
import 'package:mansao_dos_segredos/game/complete_frase_engine.dart';
import 'package:mansao_dos_segredos/game/desenho_engine.dart';
import 'package:mansao_dos_segredos/game/impostor_engine.dart';
import 'package:mansao_dos_segredos/game/mimica_engine.dart';
import 'package:mansao_dos_segredos/game/quem_sou_eu_engine.dart';
import 'package:mansao_dos_segredos/multiplayer/ambiente_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/complete_frase_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/desenho_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/guest_client.dart';
import 'package:mansao_dos_segredos/multiplayer/host_server.dart';
import 'package:mansao_dos_segredos/multiplayer/impostor_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/mimica_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/protocol.dart';
import 'package:mansao_dos_segredos/multiplayer/quem_sou_eu_adapter.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';
import 'package:mansao_dos_segredos/multiplayer/stop_adapter.dart';

AmbienteNoite _ambiente() => AmbienteNoite(
  anfitriao: JogadorAmbiente(id: 'temp', nome: 'Anfitrião'),
  semente: 42,
);

Room _sala(AmbienteNoiteAdapter adapter) => Room(
  code: 'NOITE1',
  hostName: 'Anfitrião',
  adapter: adapter,
  maxPlayers: 12,
);

List<RoomPlayer> _entrar(Room room, List<String> nomes) {
  final jogadores = <RoomPlayer>[];
  for (final nome in nomes) {
    final result = room.join(
      name: nome,
      code: 'NOITE1',
      avatarId: 'raposa',
      corId: 'azul',
    );
    expect(result.ok, isTrue, reason: result.errorMessage);
    jogadores.add(result.player!);
  }
  return jogadores;
}

String? _acao(Room room, String playerId, Map<String, Object?> acao) {
  final result = room.act(playerId, {'kind': 'ambiente_acao', ...acao});
  return result.ok ? null : result.errorMessage;
}

void main() {
  group('protocolo do ambiente', () {
    test('mensagens novas codificam e decodificam', () {
      final acao = ambienteAcaoMessage('votar_jogo', {'jogoId': 'stop'});
      final lida = ProtocolMessage.tryDecode(acao.encode())!;
      expect(lida.type, MsgType.ambienteAcao);
      expect(lida.stringField('acao'), 'votar_jogo');
      expect(lida.stringField('jogoId'), 'stop');

      final estado = ambienteEstadoMessage({'fase': 'catalogo'});
      expect(
        ProtocolMessage.tryDecode(estado.encode())!.type,
        MsgType.ambienteEstado,
      );

      final iniciar = ambienteIniciarJogoMessage(
        jogoId: 'stop',
        configuracao: {'rodadas': 2},
        itens: ['cidade', 'animal'],
      );
      final lido = ProtocolMessage.tryDecode(iniciar.encode())!;
      expect(lido.type, MsgType.ambienteIniciarJogo);
      expect(lido.stringField('jogoId'), 'stop');
    });

    test('cliente antigo ignora tipos que não conhece', () {
      // Um cliente de versão anterior decodifica com a lista de
      // tipos da época dele: o tipo novo simplesmente não existe
      // para ele e a mensagem é descartada, sem quebrar a sala.
      final futura = jsonEncode({
        'type': 'ambiente_estado',
        'ambiente': {'fase': 'catalogo'},
      });
      expect(MsgType.known.contains('ambiente_estado'), isTrue);
      expect(ProtocolMessage.tryDecode('{"type":"tipo_do_futuro"}'), isNull);
      expect(ProtocolMessage.tryDecode(futura), isNotNull);
      expect(ProtocolMessage.tryDecode('não é json'), isNull);
    });
  });

  group('tradução da configuração votada', () {
    const geral = ConfiguracaoGeralAmbiente(
      rodadas: 2,
      tempoSegundos: 75,
      modo: 'classico',
    );

    test('STOP: 8 categorias votadas são o conjunto da partida', () {
      final itens = [
        'nome_de_pessoa',
        'cidade',
        'animal',
        'comida',
        'fruta',
        'filme',
        'cor',
        'esporte',
      ];
      final adapter =
          criarAdaptadorJogoNoite('stop', geral, itens) as StopAdapter;
      expect(adapter.config.categoriasEscolhidasIds, itens);
      expect(adapter.config.categoriasPorRodada, 6);
      expect(adapter.config.rodadas, 2);
      expect(adapter.config.segundosEscrita, 75);
      expect(adapter.motivoNaoComecar, isNull);
    });

    test('REMATE: categorias temáticas filtram o banco', () {
      final adapter = criarAdaptadorJogoNoite('ultima-palavra', geral, [
        'Cotidiano',
        'Comida',
        'Polêmicas leves',
      ]) as CompleteFraseAdapter;
      expect(adapter.config.categorias, [
        'Cotidiano',
        'Comida',
        'Polêmicas leves',
      ]);
      expect(adapter.config.rounds, 2);
      expect(adapter.config.writeSeconds, 75);
      expect(adapter.config.modo, FraseConfig.modoClassico);
    });

    test('RABISCO, FARSANTE, CORPO FALA e CODINOME recebem os itens', () {
      final desenho = criarAdaptadorJogoNoite('desenho', geral, [
        'animais',
        'cenas',
      ]) as DesenhoAdapter;
      expect(desenho.config.categorias, ['animais', 'cenas']);
      expect(desenho.config.comprimento, 'media');

      final impostor = criarAdaptadorJogoNoite('impostor', geral, [
        'animais',
        'praia',
      ]) as ImpostorAdapter;
      expect(impostor.config.categoriasIds, ['animais', 'praia']);
      expect(impostor.config.rodadas, 2);
      expect(impostor.config.tempoPista, 60);

      final mimica = criarAdaptadorJogoNoite('mimica', geral, [
        'acoes',
        'animais',
      ]) as MimicaAdapter;
      expect(mimica.config.categorias, ['acoes', 'animais']);
      expect(mimica.config.voltas, 2);
      expect(mimica.config.segundosPorVez, 60);

      final codinome = criarAdaptadorJogoNoite('quem-sou-eu', geral, [
        'animais',
        'contos',
      ]) as QuemSouEuAdapter;
      expect(codinome.config.categorias, ['animais', 'contos']);
      expect(codinome.config.rodadas, 2);
      expect(codinome.config.segundosVez, 75);
    });

    test('itens padrão são ids reais de cada banco', () {
      final stopIds = {for (final c in stopCategorias) c.id};
      for (final item in itensConfigPadrao('stop')) {
        expect(stopIds, contains(item.id), reason: item.id);
      }
      expect(quantidadeItensPadrao('stop'), 8);
      for (final item in itensConfigPadrao('ultima-palavra')) {
        expect(fraseCategorias, contains(item.id), reason: item.id);
      }
      for (final jogo in ['desenho', 'impostor', 'mimica', 'quem-sou-eu']) {
        expect(itensConfigPadrao(jogo), isNotEmpty, reason: jogo);
      }
      // Configs reais aceitam os itens votados sem sanitizar fora.
      expect(
        DesenhoConfig(
          categorias: [for (final i in itensConfigPadrao('desenho')) i.id],
        ).categorias.length,
        itensConfigPadrao('desenho').length,
      );
      expect(
        ImpostorConfig(
          categoriasIds: [for (final i in itensConfigPadrao('impostor')) i.id],
        ).categoriasIds.length,
        itensConfigPadrao('impostor').length,
      );
      expect(
        MimicaConfig(
          categorias: [for (final i in itensConfigPadrao('mimica')) i.id],
        ).categorias.length,
        itensConfigPadrao('mimica').length,
      );
      expect(
        QuemSouEuConfig(
          categorias: [for (final i in itensConfigPadrao('quem-sou-eu')) i.id],
        ).categorias.length,
        itensConfigPadrao('quem-sou-eu').length,
      );
    });
  });

  group('noite completa na sala', () {
    test('votação, fila, configuração, jogo, placar e próximo', () {
      final ambiente = _ambiente();
      final adapter = AmbienteNoiteAdapter(ambiente: ambiente);
      final room = _sala(adapter);
      adapter.sincronizarJogadores(room.players);
      final convidados = _entrar(room, ['Bia', 'Caio', 'Duda']);
      final todos = [room.host, ...convidados];

      // Anfitrião já está no ambiente; convidados também.
      expect(ambiente.jogadores.length, 4);
      expect(ambiente.anfitriao!.id, room.host.id);

      // Montar personagem depois de entrar.
      room.updateProfile(
        convidados.first.id,
        name: 'Bia',
        avatarId: 'panda',
        corId: 'verde',
        estilo: 'v2|ac=coroa',
      );
      expect(ambiente.jogadorPorId(convidados.first.id)!.avatarId, 'panda');

      // Convidado não abre o catálogo; anfitrião abre.
      expect(
        _acao(room, convidados.first.id, {'acao': 'abrir_catalogo'}),
        isNotNull,
      );
      expect(_acao(room, room.host.id, {'acao': 'abrir_catalogo'}), isNull);
      expect(ambiente.fase, FaseAmbiente.catalogo);

      // Todos votam: STOP em primeiro, depois REMATE e RABISCO
      // (votos desempatados de propósito).
      final votosPorJogador = [
        ['stop', 'ultima-palavra', 'desenho'],
        ['stop', 'ultima-palavra', 'desenho'],
        ['stop', 'ultima-palavra', 'impostor'],
        ['stop', 'mimica', 'quem-sou-eu'],
      ];
      for (var i = 0; i < todos.length; i++) {
        final jogador = todos[i];
        for (final jogo in votosPorJogador[i]) {
          expect(
            _acao(room, jogador.id, {'acao': 'votar_jogo', 'jogoId': jogo}),
            isNull,
          );
        }
        expect(_acao(room, jogador.id, {'acao': 'confirmar_jogos'}), isNull);
      }
      expect(ambiente.votacaoJogosCompleta, isTrue);
      expect(_acao(room, room.host.id, {'acao': 'fechar_jogos'}), isNull);
      expect(ambiente.mostrarResultadoJogos, isTrue);
      expect(ambiente.fila.first, 'stop');
      expect(_acao(room, room.host.id, {'acao': 'ver_fila'}), isNull);
      expect(ambiente.mostrarResultadoJogos, isFalse);

      // Configuração compartilhada do STOP: geral do anfitrião,
      // 8 categorias votadas por cada um.
      expect(
        _acao(room, room.host.id, {'acao': 'iniciar_configuracao'}),
        isNull,
      );
      expect(ambiente.etapaConfiguracao, 0);
      expect(
        _acao(room, room.host.id, {
          'acao': 'definir_geral',
          'rodadas': 1,
          'tempoSegundos': 60,
          'modo': 'classico',
        }),
        isNull,
      );
      expect(ambiente.quantidadeItens, 8);
      expect(
        _acao(room, room.host.id, {'acao': 'avancar_etapa', 'etapa': 1}),
        isNull,
      );
      final categorias = [
        'nome_de_pessoa',
        'cidade',
        'animal',
        'comida',
        'fruta',
        'filme',
        'cor',
        'esporte',
      ];
      for (final jogador in todos) {
        for (final categoria in categorias) {
          expect(
            _acao(room, jogador.id, {
              'acao': 'votar_item',
              'itemId': categoria,
            }),
            isNull,
          );
        }
        expect(_acao(room, jogador.id, {'acao': 'confirmar_itens'}), isNull);
      }
      expect(_acao(room, room.host.id, {'acao': 'fechar_itens'}), isNull);
      expect(ambiente.etapaConfiguracao, 2);
      expect(ambiente.itensSelecionados.toSet(), categorias.toSet());

      // Começa o jogo da fila na mesma sala.
      expect(_acao(room, room.host.id, {'acao': 'comecar_jogo'}), isNull);
      final inicio = room.startAmbienteGame(room.host.id);
      expect(inicio.ok, isTrue, reason: inicio.errorMessage);
      expect(room.phase, RoomPhase.playing);
      expect(adapter.jogoAtual, isA<StopAdapter>());
      final visao = room.adapter.viewFor(convidados.first.id);
      expect(visao['gameId'], 'stop');
      expect((visao['ambienteNoite'] as Map)['jogoAtualId'], 'stop');

      // Revanche direta no pódio é recusada: vota-se no ambiente.
      expect(room.act(room.host.id, {'kind': 'revanche'}).ok, isFalse);

      // Joga o STOP até o fim pelas ações reais.
      room.act(room.host.id, {'kind': 'cena_fechada'});
      for (final jogador in todos) {
        room.act(jogador.id, {'kind': 'stop'});
      }
      var voltas = 0;
      while (!adapter.jogoAtual!.isFinished && voltas < 40) {
        voltas++;
        // Saída de emergência do anfitrião pula a graça da escrita
        // (tempo real) e as confirmações fecham validação/placar.
        room.act(room.host.id, {'kind': 'avancar'});
        for (final jogador in todos) {
          room.act(jogador.id, {'kind': 'confirmar'});
        }
      }
      expect(adapter.jogoAtual!.isFinished, isTrue);
      expect(adapter.jogoAmbienteTerminado, isTrue);

      // Volta ao ambiente: placar da noite registrado, sala reabre.
      final volta = room.voltarAoAmbiente(room.host.id);
      expect(volta.ok, isTrue, reason: volta.errorMessage);
      expect(room.phase, RoomPhase.lobby);
      expect(ambiente.fase, FaseAmbiente.entreJogos);
      expect(ambiente.historico.single.jogoId, 'stop');
      expect(ambiente.historico.single.itensSelecionados.length, 8);
      expect(adapter.jogoAtual, isNull);

      // Voto do próximo passo: revanche do STOP.
      for (final jogador in todos) {
        expect(
          _acao(room, jogador.id, {
            'acao': 'votar_proximo',
            'passo': ProximoPassoAmbiente.revanche,
          }),
          isNull,
        );
        expect(_acao(room, jogador.id, {'acao': 'confirmar_proximo'}), isNull);
      }
      expect(_acao(room, room.host.id, {'acao': 'fechar_proximo'}), isNull);
      expect(ambiente.fila.first, 'stop');
      expect(ambiente.fase, FaseAmbiente.fila);
    });

    test('mínimo do jogo trava o início com motivo claro', () {
      final ambiente = _ambiente();
      final adapter = AmbienteNoiteAdapter(ambiente: ambiente);
      final room = _sala(adapter);
      adapter.sincronizarJogadores(room.players);
      final convidados = _entrar(room, ['Bia', 'Caio']);
      // FARSANTE pede 4; só há 3 conectados.
      ambiente.fila = ['impostor'];
      ambiente.fase = FaseAmbiente.fila;
      expect(
        _acao(room, room.host.id, {'acao': 'iniciar_configuracao'}),
        isNull,
      );
      for (final jogador in [room.host, ...convidados]) {
        for (final item in ambiente.itensConfig.take(
          ambiente.quantidadeItens,
        )) {
          _acao(room, jogador.id, {'acao': 'votar_item', 'itemId': item.id});
        }
        _acao(room, jogador.id, {'acao': 'confirmar_itens'});
      }
      _acao(room, room.host.id, {'acao': 'fechar_itens'});
      expect(_acao(room, room.host.id, {'acao': 'comecar_jogo'}), isNull);
      final inicio = room.startAmbienteGame(room.host.id);
      expect(inicio.ok, isFalse);
      expect(inicio.errorMessage, contains('pelo menos 4'));
      // Cancela e volta para o resultado da configuração, com
      // tempo/rodadas/itens preservados: tentar de novo é um
      // toque em Começar, sem refazer a configuração.
      final itensAntes = List.of(ambiente.itensSelecionados);
      expect(_acao(room, room.host.id, {'acao': 'cancelar_jogo'}), isNull);
      expect(ambiente.fase, FaseAmbiente.configuracao);
      expect(ambiente.etapaConfiguracao, 2);
      expect(ambiente.itensSelecionados, itensAntes);
      expect(adapter.jogoAtual, isNull);
    });

    test('reconexão no ambiente e no jogo sem perder estado', () {
      final ambiente = _ambiente();
      final adapter = AmbienteNoiteAdapter(ambiente: ambiente);
      final room = _sala(adapter);
      adapter.sincronizarJogadores(room.players);
      final convidados = _entrar(room, ['Bia', 'Caio', 'Duda']);
      final bia = convidados.first;
      _acao(room, room.host.id, {'acao': 'abrir_catalogo'});
      _acao(room, bia.id, {'acao': 'votar_jogo', 'jogoId': 'stop'});

      // Caiu no meio da votação: voto fica, presença marca fora.
      room.disconnect(bia.id);
      expect(ambiente.jogadorPorId(bia.id)!.conectado, isFalse);
      expect(ambiente.urnaJogos!.votosDe(bia.id), contains('stop'));

      // Volta com o token: mesmo jogador, voto intacto.
      final volta = room.join(name: 'Bia', code: 'NOITE1', token: bia.token);
      expect(volta.ok, isTrue, reason: volta.errorMessage);
      expect(volta.player!.id, bia.id);
      expect(ambiente.jogadorPorId(bia.id)!.conectado, isTrue);
      expect(ambiente.urnaJogos!.votosDe(bia.id), contains('stop'));

      // Quem chega entre jogos entra direto para a próxima votação.
      ambiente.fase = FaseAmbiente.entreJogos;
      final novo = room.join(name: 'Enzo', code: 'NOITE1');
      expect(novo.ok, isTrue, reason: novo.errorMessage);
      expect(ambiente.jogadorPorId(novo.player!.id), isNotNull);
    });
  });

  group('servidor e cliente do ambiente', () {
    test('convidado vota pelo fio e recebe o estado da noite', () async {
      final ambiente = _ambiente();
      final adapter = AmbienteNoiteAdapter(ambiente: ambiente);
      final room = _sala(adapter);
      final server = HostServer(room: room, port: 0);
      await server.start();
      addTearDown(server.stop);

      final client = GuestClient(
        target: JoinTarget(
          host: '127.0.0.1',
          port: server.actualPort,
          code: 'NOITE1',
        ),
        name: 'Bia',
        avatarId: 'raposa',
        corId: 'azul',
      );
      addTearDown(client.leave);
      final estados = <ProtocolMessage>[];
      final sub = client.messages.listen((m) {
        if (m.type == MsgType.ambienteEstado) estados.add(m);
      });
      addTearDown(sub.cancel);
      await client.connect();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(client.playerId, isNotNull);
      expect(estados, isNotEmpty);
      expect(ambiente.jogadores.length, 2);

      // Anfitrião abre o catálogo; convidado vota pelo fio.
      expect(server.hostAmbienteAction({'acao': 'abrir_catalogo'}).ok, isTrue);
      client.sendAmbienteAction('votar_jogo', {'jogoId': 'stop'});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(ambiente.urnaJogos!.votosDe(client.playerId!), contains('stop'));
      final ultimo = AmbienteNoite.fromJson(
        estados.last.mapField('ambiente')!,
      )!;
      expect(ultimo.fase, FaseAmbiente.catalogo);
      expect(ultimo.urnaJogos!.votosDe(client.playerId!), contains('stop'));

      // Personagem montado dentro do ambiente chega à sala.
      client.atualizarPersonagem(
        nome: 'Bia',
        avatarId: 'panda',
        corId: 'verde',
        estilo: 'v2|ac=coroa',
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(room.playerById(client.playerId!)!.avatarId, 'panda');
      expect(ambiente.jogadorPorId(client.playerId!)!.avatarId, 'panda');
    });

    test('cliente antigo entra, marca pronto e não quebra a sala', () async {
      final ambiente = _ambiente();
      final adapter = AmbienteNoiteAdapter(ambiente: ambiente);
      final room = _sala(adapter);
      final server = HostServer(room: room, port: 0);
      await server.start();
      addTearDown(server.stop);

      // Cliente "antigo": WebSocket cru, só conhece join/ready e
      // ignora qualquer tipo de mensagem que não reconhece.
      final socket = await WebSocket.connect(
        'ws://127.0.0.1:${server.actualPort}/ws',
      );
      addTearDown(() => socket.close());
      final recebidas = <Map<String, Object?>>[];
      final sub = socket.listen((data) {
        if (data is String) {
          final decoded = jsonDecode(data);
          if (decoded is Map) {
            recebidas.add(decoded.cast<String, Object?>());
          }
        }
      });
      addTearDown(sub.cancel);
      socket.add(
        jsonEncode({
          'type': 'join',
          'name': 'Antigo',
          'code': 'NOITE1',
          'avatarId': 'gato',
          'corId': 'azul',
        }),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(
        recebidas.map((m) => m['type']),
        containsAll(['welcome', 'lobby']),
      );
      // Tipo do futuro vindo do cliente antigo: ignorado.
      socket.add(jsonEncode({'type': 'tipo_do_futuro', 'x': 1}));
      socket.add(jsonEncode({'type': 'ready', 'ready': true}));
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final antigo = room.players.firstWhere((p) => p.name == 'Antigo');
      expect(antigo.ready, isTrue);
      // O anfitrião conduz a noite; o cliente antigo recebe
      // ambiente_estado (que ele ignora) e continua na sala.
      expect(server.hostAmbienteAction({'acao': 'abrir_catalogo'}).ok, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(recebidas.map((m) => m['type']), contains('lobby'));
      expect(ambiente.jogadorPorId(antigo.id), isNotNull);
    });
  });
}
