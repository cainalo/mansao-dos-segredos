import 'package:flutter_test/flutter_test.dart';
import 'package:mansao_dos_segredos/multiplayer/room.dart';

Room makeRoom() =>
    Room(code: 'ABCD', hostName: 'Anfitrião', adapter: _FakeAdapter());

/// Adaptador mínimo só para testar a sala/servidor sem depender de um
/// jogo concreto: cada jogador toca para somar pontos.
class _FakeAdapter extends GameAdapter {
  final Map<String, int> _taps = {};
  final Map<String, String> _names = {};
  String? _lastTapBy;

  /// Presenças avisadas pela sala, na ordem: `(id, conectado)`.
  final List<(String, bool)> presence = [];

  @override
  void setConnected(String playerId, bool connected) {
    presence.add((playerId, connected));
  }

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
  Map<String, Object?> lobbyViewFor(String playerId) => {
    'sugestoes': [
      {'autorId': 'p2', 'nome': 'Categoria da Ana'},
    ],
  };

  @override
  Map<String, Object?> viewFor(String playerId) => {
    'gameId': gameId,
    'seusToques': _taps[playerId] ?? 0,
    'ultimoToqueDe': _lastTapBy == null ? null : _names[_lastTapBy],
    'jogadores': [
      for (final entry in _taps.entries)
        {'id': entry.key, 'nome': _names[entry.key]},
    ],
    'placar': [
      for (final entry in _taps.entries)
        {'id': entry.key, 'nome': _names[entry.key], 'toques': entry.value},
      {'id': 'robo', 'nome': 'Robô', 'toques': 1, 'robo': true},
    ],
    'resultados': [
      for (final entry in _taps.entries)
        {'autorId': entry.key, 'autor': _names[entry.key], 'texto': 'oi'},
      {'autorId': 'robo', 'autor': 'Robô', 'texto': 'bip', 'robo': true},
    ],
    'confrontoAtual': {
      'etapa': 'votacao',
      'respostas': [
        {'id': 'r1', 'texto': 'anônima'},
        {'id': 'r2', 'texto': 'revelada', 'autorId': 'p2'},
      ],
    },
    'confirmacao': {
      'confirmados': [
        {'id': 'p1', 'nome': _names['p1']},
      ],
      'faltam': [
        {'id': 'p2', 'nome': _names['p2']},
      ],
    },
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

  group('sala: perfil do jogador', () {
    test('anfitrião e convidado levam avatar e cor ao lobby', () {
      final room = Room(
        code: 'ABCD',
        hostName: 'Anfitrião',
        adapter: _FakeAdapter(),
        hostAvatarId: 'mago',
        hostCorId: 'roxo',
      );
      final ana = room
          .join(name: 'Ana', code: 'ABCD', avatarId: 'coruja', corId: 'rosa')
          .player!;
      expect(room.host.avatarId, 'mago');
      expect(room.host.corId, 'roxo');
      expect(ana.avatarId, 'coruja');
      expect(ana.corId, 'rosa');

      final players = room.lobbyJson()['players']! as List;
      final hostJson = players.first as Map;
      final anaJson = players.last as Map;
      expect(hostJson['avatarId'], 'mago');
      expect(hostJson['corId'], 'roxo');
      expect(anaJson['avatarId'], 'coruja');
      expect(anaJson['corId'], 'rosa');
    });

    test('sem perfil entram os padrões; id malformado também', () {
      final room = makeRoom();
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      expect(ana.avatarId, 'raposa');
      expect(ana.corId, 'amarelo');
      final beto = room
          .join(name: 'Beto', code: 'ABCD', avatarId: '!!', corId: '')
          .player!;
      expect(beto.avatarId, 'raposa');
      expect(beto.corId, 'amarelo');
    });

    test('visão do jogo traz avatar/cor em jogadores, placar e resultados', () {
      final room = Room(
        code: 'ABCD',
        hostName: 'Anfitrião',
        adapter: _FakeAdapter(),
        hostAvatarId: 'pirata',
        hostCorId: 'vermelho',
      );
      final ana = room
          .join(name: 'Ana', code: 'ABCD', avatarId: 'sapo', corId: 'verde')
          .player!;
      room.setReady(ana.id, true);
      room.start(room.host.id);

      final view = room.adapter.viewFor(ana.id);
      final jogadores = view['jogadores']! as List;
      final anaJson =
          jogadores.firstWhere((j) => (j as Map)['id'] == ana.id) as Map;
      expect(anaJson['avatarId'], 'sapo');
      expect(anaJson['corId'], 'verde');

      final placar = view['placar']! as List;
      final hostPlacar =
          placar.firstWhere((j) => (j as Map)['id'] == room.host.id) as Map;
      expect(hostPlacar['avatarId'], 'pirata');
      expect(hostPlacar['corId'], 'vermelho');
      final roboPlacar =
          placar.firstWhere((j) => (j as Map)['robo'] == true) as Map;
      expect(roboPlacar['avatarId'], 'robo');

      final resultados = view['resultados']! as List;
      final anaResultado =
          resultados.firstWhere((r) => (r as Map)['autorId'] == ana.id) as Map;
      expect(anaResultado['autorAvatarId'], 'sapo');
      expect(anaResultado['autorCorId'], 'verde');

      final perfis = view['perfis']! as Map;
      expect((perfis[ana.id] as Map)['avatarId'], 'sapo');
      expect((perfis[room.host.id] as Map)['corId'], 'vermelho');
    });

    test('estilo viaja no lobby, perfis, jogadores, placar e resultados', () {
      const estiloHost = 'v2|ac=coroa|fu=raios|mo=anel-ouro|an=pulo';
      const estiloAna = 'v2|ac=laco|fu=bolinhas|mo=anel-prata|an=aceno';
      final room = Room(
        code: 'ABCD',
        hostName: 'Anfitrião',
        adapter: _FakeAdapter(),
        hostAvatarId: 'pirata',
        hostCorId: 'vermelho',
        hostEstilo: estiloHost,
      );
      final ana = room
          .join(
            name: 'Ana',
            code: 'ABCD',
            avatarId: 'sapo',
            corId: 'verde',
            estilo: estiloAna,
          )
          .player!;
      expect(room.host.estilo, estiloHost);
      expect(ana.estilo, estiloAna);

      final players = room.lobbyJson(playerId: ana.id)['players']! as List;
      expect((players.first as Map)['estilo'], estiloHost);
      expect((players.last as Map)['estilo'], estiloAna);
      final extra = room.lobbyJson(playerId: ana.id)['extraJogo']! as Map;
      final sugestao = (extra['sugestoes']! as List).first as Map;
      expect(sugestao['autorEstilo'], estiloAna);

      room.setReady(ana.id, true);
      room.start(room.host.id);
      final view = room.adapter.viewFor(ana.id);
      final jogadores = view['jogadores']! as List;
      expect(
        (jogadores.firstWhere((j) => (j as Map)['id'] == ana.id)
            as Map)['estilo'],
        estiloAna,
      );
      final placar = view['placar']! as List;
      expect(
        (placar.firstWhere((j) => (j as Map)['id'] == room.host.id)
            as Map)['estilo'],
        estiloHost,
      );
      expect(
        (placar.firstWhere((j) => (j as Map)['robo'] == true) as Map)['estilo'],
        '',
      );
      final resultados = view['resultados']! as List;
      expect(
        (resultados.firstWhere((r) => (r as Map)['autorId'] == ana.id)
            as Map)['autorEstilo'],
        estiloAna,
      );
      final perfis = view['perfis']! as Map;
      expect((perfis[ana.id] as Map)['estilo'], estiloAna);
      expect((perfis[room.host.id] as Map)['estilo'], estiloHost);

      // Confronto: resposta anônima não ganha estilo do autor (ele é
      // único e entregaria quem escreveu); a revelada ganha.
      final confronto = view['confrontoAtual']! as Map;
      final respostas = confronto['respostas']! as List;
      expect((respostas[0] as Map)['autorEstilo'], isNull);
      expect((respostas[1] as Map)['autorEstilo'], estiloAna);

      final confirmacao = view['confirmacao']! as Map;
      expect(
        ((confirmacao['confirmados']! as List).first as Map)['estilo'],
        estiloHost,
      );
      expect(
        ((confirmacao['faltam']! as List).first as Map)['estilo'],
        estiloAna,
      );
    });

    test('cliente antigo sem estilo entra com o padrão', () {
      final room = makeRoom();
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      expect(ana.estilo, '');
      final beto = room
          .join(name: 'Beto', code: 'ABCD', estilo: 'inválido!')
          .player!;
      expect(beto.estilo, '');
      final players = room.lobbyJson()['players']! as List;
      expect((players.last as Map)['estilo'], '');
    });

    test(
      'reconexão atualiza o estilo, limpa com vazio e preserva sem campo',
      () {
        final room = makeRoom();
        final ana = room
            .join(name: 'Ana', code: 'ABCD', estilo: 'v2|ac=bone|an=pulo')
            .player!;
        room.disconnect(ana.id);
        // Cliente antigo reconectando (sem o campo): preserva.
        room.join(name: 'Ana', code: 'ABCD', token: ana.token);
        expect(ana.estilo, 'v2|ac=bone|an=pulo');

        room.disconnect(ana.id);
        room.join(
          name: 'Ana',
          code: 'ABCD',
          token: ana.token,
          estilo: 'v2|ac=coroa|an=giro',
        );
        expect(ana.estilo, 'v2|ac=coroa|an=giro');

        room.disconnect(ana.id);
        // Jogador tirou a personalização: '' presente limpa o estilo.
        room.join(name: 'Ana', code: 'ABCD', token: ana.token, estilo: '');
        expect(ana.estilo, '');
      },
    );

    test('reconexão preserva o perfil e aceita perfil atualizado', () {
      final room = makeRoom();
      final ana = room
          .join(name: 'Ana', code: 'ABCD', avatarId: 'gato', corId: 'azul')
          .player!;
      room.disconnect(ana.id);
      final back = room.join(name: 'Ana', code: 'ABCD', token: ana.token);
      expect(back.player!.avatarId, 'gato');
      expect(back.player!.corId, 'azul');

      room.disconnect(ana.id);
      final updated = room.join(
        name: 'Ana',
        code: 'ABCD',
        token: ana.token,
        avatarId: 'chef',
        corId: 'laranja',
      );
      expect(updated.player!.avatarId, 'chef');
      expect(updated.player!.corId, 'laranja');
    });
  });

  group('sala: presença ligada ao jogo', () {
    test('queda, reconexão e saída em partida avisam o adaptador', () {
      final adapter = _FakeAdapter();
      final room = Room(code: 'ABCD', hostName: 'Anfitrião', adapter: adapter);
      final ana = room.join(name: 'Ana', code: 'ABCD').player!;
      room.setReady(ana.id, true);
      room.start(room.host.id);

      room.disconnect(ana.id);
      room.join(name: 'Ana', code: 'ABCD', token: ana.token);
      room.leave(ana.id);

      expect(adapter.presence, [
        (ana.id, false),
        (ana.id, true),
        (ana.id, false),
      ]);
    });
  });
}
