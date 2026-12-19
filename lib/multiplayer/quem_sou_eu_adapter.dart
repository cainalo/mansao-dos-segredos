/// Adaptador do **Quem sou eu?** para a sala multiplayer.
///
/// Liga o motor puro ([QuemSouEuGame]) ao contrato [GameAdapter]:
/// o anfitrião é a autoridade e um relógio interno fecha **só a
/// vez** por tempo (quando ligado), avisando a sala a cada segundo
/// da contagem ou virada de fase/vez/votos/confirmações. Resposta
/// da turma e revelação avançam por voto/confirmação de todos —
/// nunca por tempo.
///
/// A visão de cada jogador preserva o segredo: a própria identidade
/// não viaja para o celular do dono antes de ele acertar ou da
/// revelação (o motor garante; aqui nada é acrescentado que vaze).
///
/// Presença: quem cuida da rede chama [setConnected] quando um
/// jogador cair ou reconectar — desconectado pula a vez, não segura
/// voto nem confirmação, e volta para a partida com o histórico
/// que já tinha.
library;

import 'dart:async';
import 'dart:math';

import '../game/party_common.dart';
import '../game/quem_sou_eu_engine.dart';
// Índices de personagem/cor do catálogo de personalização (a mesma
// ordem de `playerAvatarOptions`/`playerColorOptions`).
import '../game/stop_solo.dart' show stopCorIndice, stopPersonagemIndice;
import 'room.dart';

class QuemSouEuAdapter extends GameAdapter {
  QuemSouEuAdapter({
    this.config = const QuemSouEuConfig(),
    this._seed,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Configuração montada pelo anfitrião (rodadas, categorias,
  /// teto de perguntas, tempo da vez, pergunta livre e identidades
  /// da turma).
  final QuemSouEuConfig config;
  final int? _seed;

  /// Relógio injetável: em produção é o do sistema; nos testes, um
  /// relógio falso deixa o tempo da vez determinístico.
  final DateTime Function() _clock;

  QuemSouEuGame? _game;
  Timer? _timer;
  int _lastSeconds = -1;
  String _lastKey = '';

  @override
  String get gameId => 'quem-sou-eu';

  @override
  String get title => 'Quem sou eu?';

  @override
  int get minPlayers => 3;

  @override
  int get maxPlayers => 12;

  @override
  bool get isFinished => _game?.isFinished ?? false;

  /// Motor atual (para testes e diagnóstico); `null` antes de começar.
  QuemSouEuGame? get game => _game;

  @override
  void start(List<RoomPlayer> players) {
    _timer?.cancel();
    final host = players.firstWhere(
      (p) => p.isHost,
      orElse: () => players.first,
    );
    final now = _clock();
    _game = QuemSouEuGame(
      config: config,
      jogadores: [
        for (final player in players)
          PartyJogador(
            id: player.id,
            nome: player.name,
            personagem: stopPersonagemIndice(player.avatarId),
            cor: stopCorIndice(player.corId),
            estilo: player.estilo,
          ),
      ],
      hostId: host.id,
      seed: _seed ?? Random().nextInt(1 << 31),
    );
    // Quem já entra desconectado não segura a primeira vez.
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

  String _stateKey(QuemSouEuGame game, DateTime now) {
    final view = game.viewFor(game.hostId, now);
    final pergunta = view['perguntaAtual'];
    final votaram = pergunta is Map ? '${pergunta['votaram']}' : '';
    final historicos = [
      for (final jogador in (view['jogadores'] as List))
        if (jogador is Map) (jogador['historico'] as List).length,
    ].join('.');
    return '${game.fase.name}-${game.rodada}-${game.vezDe}-'
        '${game.confirmados.join(',')}-$votaram-$historicos';
  }

  void _onTick() {
    final game = _game;
    if (game == null) return;
    final now = _clock();
    final changed = game.tick(now);
    final seconds = game.secondsLeft(now);
    final key = _stateKey(game, now);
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

  /// Presença vinda da rede: desconectar pode passar a vez, fechar
  /// a votação da pergunta livre ou a revelação — a sala é avisada.
  @override
  void setConnected(String playerId, bool connected) {
    final game = _game;
    if (game == null) return;
    final now = _clock();
    if (!game.setConnected(playerId, connected, now)) return;
    _lastSeconds = game.secondsLeft(now);
    _lastKey = _stateKey(game, now);
    onStateChanged?.call();
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final game = _game;
    if (game == null) {
      final efetiva = config.sanitized();
      return {
        'gameId': gameId,
        'fase': 'aguardando',
        'rodada': 1,
        'totalRodadas': efetiva.rodadas,
        'meuId': playerId,
        'isHost': false,
        'configuracao': efetiva.toJson(),
        'jogadores': const [],
        'placar': const [],
        'confirmados': const <String>[],
        'euConfirmei': false,
        'todosConfirmaram': false,
        'segundosRestantes': 0,
        'tempoDaFase': 0,
        'vezDe': null,
        'minhaVez': false,
        'perguntaAtual': null,
        'revelacao': const [],
      };
    }
    return game.viewFor(playerId, _clock());
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    final game = _game;
    if (game == null) return 'A partida ainda não começou.';
    final now = _clock();
    final erro = game.handleAction(playerId, action, now);
    if (erro != null) return erro;
    if (game.isFinished) {
      _timer?.cancel();
      _timer = null;
    } else if (_timer == null) {
      // Revanche depois do pódio: religa o relógio da vez.
      _startClock();
    }
    _lastSeconds = game.secondsLeft(now);
    _lastKey = _stateKey(game, now);
    return null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    onStateChanged = null;
  }
}
