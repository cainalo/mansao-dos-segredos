/// Adaptador do **Stop** para a sala multiplayer.
///
/// Liga o motor puro ([StopGame]) ao contrato [GameAdapter]: o
/// anfitrião é a autoridade e um relógio interno fecha **só a
/// escrita** por tempo/graça, avisando a sala a cada segundo
/// (contagem regressiva) ou virada de fase/categoria/confirmações.
///
/// **Tempo só na hora de responder** (regra geral da Turmora,
/// 2026-12-17): validação (categoria por categoria) e placar da
/// rodada não avançam por tempo nem só pelo anfitrião — cada
/// jogador manda `confirmar` e a etapa só passa quando todos os
/// conectados confirmarem. A visão repassa `confirmados` (ids),
/// `euConfirmei` e `todosConfirmaram` para a tela mostrar quem já
/// confirmou.
///
/// Ações de rede: `resposta` (categoriaId + texto), `stop`
/// (aliases `enviar`/`enviar_respostas`: enviar é enviar — trava as
/// respostas do autor de vez, sem confirmação geral da escrita;
/// `resposta` depois da trava volta com o erro do motor),
/// `voto_validacao` (alvoId + categoriaId + vale), `confirmar`
/// (validação/placar: vi/votei, pode passar), `avancar` (só o
/// anfitrião, saída de emergência), `cena_aberta`/`cena_fechada`
/// (cena explicativa pausa o relógio para a turma toda) e
/// `revanche`/`jogar_de_novo` (só o anfitrião, no pódio).
///
/// **Personalização ampla e categorias da turma**: a [config] do
/// anfitrião viaja inteira para a sala (categorias prontas
/// escolhidas, categorias da turma guardadas, mistura com o banco,
/// rodadas, tempo, categorias por rodada, tema/modo e letras
/// difíceis — ver [StopConfig.toJson] em `configuracao` na visão).
/// Convidados **sugerem** categorias com a ação
/// `sugerir_categoria` (nome em `nome`/`texto`): antes de a partida
/// começar, o adaptador guarda as sugestões do lobby e o anfitrião
/// aprova/recusa (`aprovar_categoria`/`recusar_categoria` com
/// `sugestaoId`); aprovadas entram na lista final da partida e as
/// pendentes são importadas para o motor, onde o anfitrião ainda
/// pode decidir (vale da próxima rodada). Durante a partida vale o
/// mesmo trio de ações, direto no motor. A visão expõe `sugestoes`,
/// `categoriasDaPartida`, `categoriasTurma` e
/// `categoriasEscolhidasIds` antes e durante o jogo. Para decidir
/// no lobby o adaptador precisa saber quem é o anfitrião: passe
/// [StopAdapter.hostId] ou chame [StopAdapter.definirAnfitriao]
/// quando a sala for criada (a sala hoje bloqueia ações no lobby —
/// rotear `sugerir_categoria`/`aprovar_categoria`/
/// `recusar_categoria` no lobby é o passo que falta fora daqui).
///
/// Presença: quem cuida da rede chama [setConnected] quando um
/// jogador cair ou reconectar — desconectado não trava o relógio,
/// nem segura a cena explicativa, nem a confirmação da etapa (se
/// todos os restantes já confirmaram, avança na queda) e volta
/// para a partida com as respostas e votos que já tinha.
library;

import 'dart:async';
import 'dart:math';

import '../data/stop_categories.dart';
import '../game/stop_engine.dart';
import '../game/stop_solo.dart' show stopCorIndice, stopPersonagemIndice;
import 'room.dart';

class StopAdapter extends GameAdapter {
  StopAdapter({
    this.config = const StopConfig(),
    this._seed,
    DateTime Function()? clock,
    this._categorias,
    this._letras,
    String? hostId,
  }) : _clock = clock ?? DateTime.now,
       _hostIdLobby = hostId;

  /// Configuração montada pelo anfitrião (personalização ampla:
  /// prontas escolhidas + categorias da turma + mistura/tempo/
  /// rodadas/tema/letras difíceis).
  final StopConfig config;
  final int? _seed;

  /// Relógio injetável: em produção é o do sistema; nos testes, um
  /// relógio falso deixa o tempo da fase determinístico.
  final DateTime Function() _clock;

  final List<StopCategoria>? _categorias;
  final List<String>? _letras;

  StopGame? _game;
  Timer? _timer;

  /// Anfitrião conhecido antes de a partida começar (para decidir
  /// sugestões no lobby); confirmado de verdade em [start].
  String? _hostIdLobby;

  /// Sugestões de categoria feitas no lobby, em ordem de chegada.
  final List<StopSugestaoCategoria> _sugestoesLobby = [];
  int _sugestaoLobbySeq = 0;

  /// Avisa quem é o anfitrião antes de a partida começar, para ele
  /// poder aprovar/recusar sugestões ainda no lobby.
  @override
  void definirAnfitriao(String hostId) => _hostIdLobby = hostId;

  /// No lobby já dá para sugerir categoria e o anfitrião decidir.
  @override
  Set<String> get lobbyActionKinds => const {
    'sugerir_categoria',
    'aprovar_categoria',
    'recusar_categoria',
  };

  /// Configuração efetiva: a do anfitrião + categorias da turma
  /// aprovadas no lobby.
  StopConfig get configEfetiva {
    final aprovadas = [
      for (final sugestao in _sugestoesLobby)
        if (sugestao.aprovada)
          StopCategoriaTurma(
            id: idCategoriaTurma(sugestao.nome),
            nome: sugestao.nome,
            autorId: sugestao.autorId,
          ),
    ];
    if (aprovadas.isEmpty) return config.sanitized();
    return config
        .copyWith(categoriasTurma: [...config.categoriasTurma, ...aprovadas])
        .sanitized();
  }

  List<RoomPlayer> _players = const [];
  int _lastSeconds = -1;
  String _lastKey = '';

  @override
  String get gameId => 'stop';

  @override
  String get title => 'Stop';

  /// Na sala são 3 a 12 (o motor aceita 2 para o solo com 1 bot).
  @override
  int get minPlayers => 3;

  @override
  int get maxPlayers => StopGame.maxJogadores;

  @override
  bool get isFinished => _game?.isFinished ?? false;

  /// Motor atual (para testes e diagnóstico); `null` antes de começar.
  StopGame? get game => _game;

  @override
  void start(List<RoomPlayer> players) {
    _timer?.cancel();
    _players = List.of(players);
    final host = players.firstWhere(
      (p) => p.isHost,
      orElse: () => players.first,
    );
    final now = _clock();
    _hostIdLobby = host.id;
    _game = StopGame(
      config: configEfetiva,
      jogadores: [
        for (final player in players)
          StopJogador(
            id: player.id,
            nome: player.name,
            personagem: stopPersonagemIndice(player.avatarId),
            cor: stopCorIndice(player.corId),
          ),
      ],
      hostId: host.id,
      seed: _seed ?? Random().nextInt(1 << 31),
      categorias: _categorias,
      letras: _letras,
    );
    // Sugestões pendentes do lobby vão para o motor: o anfitrião
    // ainda pode aprovar e a categoria entra na próxima rodada.
    for (final sugestao in _sugestoesLobby) {
      if (sugestao.pendente) {
        _game!.importarSugestaoCategoria(
          nome: sugestao.nome,
          autorId: sugestao.autorId,
        );
      }
    }
    // Quem já entra desconectado não segura a primeira fase.
    for (final player in players) {
      if (!player.connected) _game!.setConnected(player.id, false, now);
    }
    _game!.start(now);
    _lastSeconds = -1;
    _lastKey = '';
    _startClock();
  }

  void _startClock() {
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _onTick(),
    );
  }

  String _stateKey(StopGame game) =>
      '${game.fase.name}-${game.rodada}-${game.validacaoIndice}-'
      '${game.stopPor ?? ''}-${game.confirmados.join(',')}-'
      '${game.sugestoes.map((s) => '${s.id}:${s.status}').join(',')}';

  void _onTick() {
    final game = _game;
    if (game == null) return;
    final now = _clock();
    final changed = game.tick(now);
    final seconds = game.secondsLeft(now);
    final key = _stateKey(game);
    if (changed || seconds != _lastSeconds || key != _lastKey) {
      _lastSeconds = seconds;
      _lastKey = key;
      onStateChanged?.call();
    }
    if (game.isFinished) {
      // Pódio não precisa de relógio; a revanche religa.
      _timer?.cancel();
      _timer = null;
    }
  }

  /// Presença vinda da rede: desconectar solta a cena explicativa e
  /// pode fechar a fase na hora, então a sala é avisada.
  @override
  void setConnected(String playerId, bool connected) {
    final game = _game;
    if (game == null) return;
    final now = _clock();
    if (!game.setConnected(playerId, connected, now)) return;
    _lastSeconds = game.secondsLeft(now);
    _lastKey = _stateKey(game);
    onStateChanged?.call();
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final game = _game;
    if (game == null) {
      final efetiva = configEfetiva;
      final pool = stopPoolCategorias(efetiva, injetadas: _categorias);
      bool daTurma(String id) => efetiva.categoriasTurma.any((c) => c.id == id);
      return {
        'gameId': gameId,
        'fase': 'aguardando',
        'minJogadores': minPlayers,
        'maxJogadores': maxPlayers,
        'totalJogadores': 0,
        'totalRodadas': efetiva.rodadas,
        'tema': efetiva.tema,
        'configuracao': efetiva.toJson(),
        'categorias': const [],
        'categoriasDaPartida': [
          for (final categoria in pool)
            {
              'id': categoria.id,
              'nome': categoria.nome,
              'daTurma': daTurma(categoria.id),
              'autorId': efetiva.categoriasTurma
                  .where((c) => c.id == categoria.id)
                  .firstOrNull
                  ?.autorId,
            },
        ],
        'categoriasTurma': [
          for (final categoria in efetiva.categoriasTurma) categoria.toJson(),
        ],
        'categoriasEscolhidasIds': efetiva.categoriasEscolhidasIds,
        'incluirCategoriasDoBanco': efetiva.incluirCategoriasDoBanco,
        'sugestoes': [
          for (final sugestao in _sugestoesLobby)
            {
              'id': sugestao.id,
              'nome': sugestao.nome,
              'autorId': sugestao.autorId,
              'autorNome': null,
              'status': sugestao.status,
              'minha': sugestao.autorId == playerId,
              'possoDecidir': playerId == _hostIdLobby && sugestao.pendente,
            },
        ],
        'souAnfitriao': playerId == _hostIdLobby,
        'anfitriaoId': _hostIdLobby,
        'minhasRespostas': const {},
        'validacaoRespostas': const [],
        'placar': const [],
        'jogadores': const [],
        'confirmados': const <String>[],
        'euConfirmei': false,
        'todosConfirmaram': false,
      };
    }
    final view = Map<String, Object?>.of(game.viewFor(playerId, _clock()));
    // Confirmações da etapa atual, explícitas para a tela (o motor
    // já expõe; aqui fica garantido no contrato da sala).
    view['confirmados'] = game.confirmados;
    view['euConfirmei'] = game.confirmou(playerId);
    view['todosConfirmaram'] = game.todosConfirmaram;
    // Respostas reveladas ganham avatar/cor do autor (a sala já
    // enriquece jogadores/placar/perfils; a validação é do Stop).
    final byId = {for (final player in _players) player.id: player};
    final validacao = view['validacaoRespostas'];
    if (validacao is List) {
      view['validacaoRespostas'] = [
        for (final entry in validacao)
          if (entry is Map)
            {
              for (final field in entry.entries)
                field.key.toString(): field.value,
              'avatarId': byId[entry['jogadorId']]?.avatarId ?? 'raposa',
              'corId': byId[entry['jogadorId']]?.corId ?? 'amarelo',
            }
          else
            entry,
      ];
    }
    return view;
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    final game = _game;
    if (game == null) return _acaoLobby(playerId, action);
    final now = _clock();
    // Ações vêm da rede: tipo inesperado vira valor vazio (erro
    // legível do motor), nunca uma exceção que derruba o anfitrião.
    final categoriaId = action['categoriaId'];
    // A tela manda `jogadorId` como alvo e pode omitir a categoria
    // (vale a que está em validação).
    final alvoId = action['alvoId'] ?? action['jogadorId'];
    final categoriaVoto = categoriaId is String
        ? categoriaId
        : (game.fase == StopFase.validacao
              ? game.categoriasRodada[game.validacaoIndice].id
              : '');
    final texto = action['texto'];
    final ok = switch (action['kind']) {
      'resposta' => game.submitAnswer(
        playerId,
        categoriaId is String ? categoriaId : '',
        texto is String ? texto : '',
        now,
      ),
      'stop' || 'enviar' || 'enviar_respostas' => game.callStop(playerId, now),
      'voto_validacao' || 'votar' => game.voteValidation(
        playerId,
        alvoId is String ? alvoId : '',
        categoriaVoto,
        action['vale'] == true,
        now,
      ),
      'confirmar' => game.confirm(playerId, now),
      'sugerir_categoria' => game.sugerirCategoria(
        playerId,
        action['nome'] is String
            ? action['nome'] as String
            : (texto is String ? texto : ''),
      ),
      'aprovar_categoria' => game.aprovarSugestao(
        playerId,
        action['sugestaoId'] is String ? action['sugestaoId'] as String : '',
      ),
      'recusar_categoria' => game.recusarSugestao(
        playerId,
        action['sugestaoId'] is String ? action['sugestaoId'] as String : '',
      ),
      'avancar' => game.advance(playerId, now),
      'cena_aberta' => game.setSceneOpen(playerId, true, now),
      'cena_fechada' => game.setSceneOpen(playerId, false, now),
      'revanche' || 'jogar_de_novo' => _revanche(playerId, now),
      _ => false,
    };
    if (!ok) {
      return game.ultimoErro ?? 'Ação não permitida agora.';
    }
    _lastSeconds = game.secondsLeft(now);
    _lastKey = _stateKey(game);
    return null;
  }

  /// Ações antes de a partida começar (lobby): sugerir categoria e
  /// o anfitrião decidir. Devolve erro legível ou `null` se ok.
  String? _acaoLobby(String playerId, Map<String, Object?> action) {
    final nomeBruto = action['nome'] ?? action['texto'];
    switch (action['kind']) {
      case 'sugerir_categoria':
        final limpo = sanitizarNomeCategoriaTurma(
          nomeBruto is String ? nomeBruto : '',
        );
        if (limpo == null) {
          return 'Nome de categoria precisa de 2 a '
              '$maxNomeCategoriaTurma caracteres, com pelo menos '
              'uma letra.';
        }
        final chave = normalizarRespostaStop(limpo);
        final jaExiste =
            stopPoolCategorias(
              configEfetiva,
              injetadas: _categorias,
            ).any((c) => normalizarRespostaStop(c.nome) == chave) ||
            _sugestoesLobby.any(
              (s) =>
                  s.status != 'recusada' &&
                  normalizarRespostaStop(s.nome) == chave,
            );
        if (jaExiste) return 'Essa categoria já está na partida.';
        if (_sugestoesLobby
                .where((s) => s.autorId == playerId && s.pendente)
                .length >=
            StopGame.maxSugestoesPendentesPorJogador) {
          return 'Você já tem '
              '${StopGame.maxSugestoesPendentesPorJogador} sugestões '
              'esperando o anfitrião.';
        }
        _sugestoesLobby.add(
          StopSugestaoCategoria(
            id: 'sug${++_sugestaoLobbySeq}',
            nome: limpo,
            autorId: playerId,
            // Sugestão do próprio anfitrião entra direto na lista.
            status: playerId == _hostIdLobby ? 'aprovada' : 'pendente',
          ),
        );
        onStateChanged?.call();
        return null;
      case 'aprovar_categoria':
      case 'recusar_categoria':
        if (_hostIdLobby == null) {
          return 'O anfitrião ainda não foi identificado nesta sala.';
        }
        if (playerId != _hostIdLobby) {
          return 'Só o anfitrião decide as sugestões.';
        }
        final sugestaoId = action['sugestaoId'];
        final indice = _sugestoesLobby.indexWhere(
          (s) => s.id == sugestaoId && s.pendente,
        );
        if (indice < 0) {
          return 'Essa sugestão não está esperando decisão.';
        }
        final sugestao = _sugestoesLobby[indice];
        _sugestoesLobby[indice] = StopSugestaoCategoria(
          id: sugestao.id,
          nome: sugestao.nome,
          autorId: sugestao.autorId,
          status: action['kind'] == 'aprovar_categoria'
              ? 'aprovada'
              : 'recusada',
        );
        onStateChanged?.call();
        return null;
      default:
        return 'A partida ainda não começou.';
    }
  }

  bool _revanche(String playerId, DateTime now) {
    final game = _game!;
    if (!game.isFinished) return false;
    if (playerId != game.hostId) return false;
    game.restart(now);
    _startClock();
    return true;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    onStateChanged = null;
  }
}
