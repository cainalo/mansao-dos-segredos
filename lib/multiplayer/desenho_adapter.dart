/// Adaptador do **Desenho** para a sala multiplayer.
///
/// Liga o motor puro ([DesenhoGame]) ao contrato [GameAdapter]: o
/// anfitrião é a autoridade e um relógio interno de 250 ms fecha
/// **só as etapas de responder** por tempo (tema/desenho/palpite),
/// avisando a sala a cada segundo (contagem regressiva) ou virada
/// de fase/passo/revelação/confirmações. Revelação, votação e
/// placar avançam pela confirmação de todos (regra da casa).
///
/// Ações de rede (repassadas ao motor, com `kind`/`tipo` iguais):
/// `escolher_tema`, `enviar_desenho`, `enviar_palpite`, `votar`,
/// `confirmar`, `cena_aberta`/`cena_fechada` (explicação pausa o
/// relógio), `avancar` (emergência do anfitrião) e `revanche`
/// (só o anfitrião, no pódio).
///
/// Presença: quem cuida da rede chama [setConnected]; desconectado
/// não trava prazo nem confirmação e volta com o que já tinha.
library;

import 'dart:async';
import 'dart:math';

import '../game/desenho_engine.dart';
import '../game/party_common.dart';
import '../game/stop_solo.dart' show stopCorIndice, stopPersonagemIndice;
import 'room.dart';

class DesenhoAdapter extends GameAdapter {
  DesenhoAdapter({
    this.config = const DesenhoConfig(),
    this._seed,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Configuração montada pelo anfitrião por etapas.
  final DesenhoConfig config;
  final int? _seed;

  /// Relógio injetável (testes usam relógio falso).
  final DateTime Function() _clock;

  DesenhoGame? _game;
  Timer? _timer;
  int _lastSeconds = -1;
  String _lastKey = '';

  @override
  String get gameId => 'desenho';

  @override
  String get title => 'Desenho';

  @override
  int get minPlayers => 3;

  @override
  int get maxPlayers => 12;

  @override
  bool get isFinished => _game?.isFinished ?? false;

  /// Motor atual (testes/diagnóstico); `null` antes de começar.
  DesenhoGame? get game => _game;

  @override
  void start(List<RoomPlayer> players) {
    _timer?.cancel();
    final host = players.firstWhere(
      (p) => p.isHost,
      orElse: () => players.first,
    );
    final now = _clock();
    _game = DesenhoGame(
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

  String _stateKey(DesenhoGame game) =>
      '${game.fase}-${game.partida}-${game.passoAtual}-'
      '${game.correnteAtual}-${game.passoRevelado}-'
      '${game.confirmados.join(',')}';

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
      _timer?.cancel();
      _timer = null;
    }
  }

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
      return {
        'gameId': gameId,
        'fase': 'aguardando',
        'minJogadores': minPlayers,
        'maxJogadores': maxPlayers,
        'configuracao': config.sanitized().toJson(),
        'jogadores': const [],
        'placar': const [],
        'confirmados': const <String>[],
        'euConfirmei': false,
        'segundosRestantes': 0,
        'tempoDaFase': 0,
      };
    }
    // O relógio interno mantém a visão fresca; tocar o tick aqui
    // garante segundosRestantes certos mesmo entre os 250 ms.
    game.tick(_clock());
    return game.viewFor(playerId);
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    final game = _game;
    if (game == null) return 'A partida ainda não começou.';
    final now = _clock();
    final erro = game.handleAction(playerId, action, now);
    if (erro != null) return erro;
    _lastSeconds = game.secondsLeft(now);
    _lastKey = _stateKey(game);
    if (game.isFinished) {
      _timer?.cancel();
      _timer = null;
    } else if (_timer == null) {
      // Revanche depois do pódio: religa o relógio.
      _startClock();
    }
    return null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    onStateChanged = null;
  }
}
