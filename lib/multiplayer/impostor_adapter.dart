/// Adaptador do **Impostor** para a sala multiplayer.
///
/// Liga o motor puro ([ImpostorGame]) ao contrato [GameAdapter]: o
/// anfitrião é a autoridade e um relógio interno de 250ms fecha
/// **só** o que tem tempo (pista da vez e chute), avisando a sala a
/// cada segundo ou virada de fase/vez/confirmações. Discussão,
/// revelação e placar avançam pela confirmação de todos, sem
/// relógio empurrando (regra da casa).
///
/// Ações de rede (`kind`/`tipo` iguais): `pista` (texto, uma palavra),
/// `confirmar`, `votar` (alvoId), `chute` (texto), `fala` (texto,
/// discussão), `cena_aberta`/`cena_fechada` (explicação pausa o
/// relógio) e `revanche` (só anfitrião, no pódio).
///
/// Presença: [setConnected] avisa o motor — desconectado não trava
/// pista, confirmação, voto nem chute, e volta com o estado que tinha.
library;

import 'dart:async';
import 'dart:math';

import '../game/impostor_engine.dart';
import '../game/party_common.dart';
import '../game/stop_solo.dart' show stopCorIndice, stopPersonagemIndice;
import 'room.dart';

class ImpostorAdapter extends GameAdapter {
  ImpostorAdapter({
    this.config = const ImpostorConfig(),
    this._seed,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ImpostorConfig config;
  final int? _seed;
  final DateTime Function() _clock;

  ImpostorGame? _game;
  Timer? _timer;
  int _lastSeconds = -1;
  String _lastKey = '';

  @override
  String get gameId => 'impostor';

  @override
  String get title => 'Impostor';

  @override
  int get minPlayers => 4;

  @override
  int get maxPlayers => 12;

  @override
  bool get isFinished => _game?.isFinished ?? false;

  /// Motor atual (testes/diagnóstico); `null` antes de começar.
  ImpostorGame? get game => _game;

  @override
  void start(List<RoomPlayer> players) {
    _timer?.cancel();
    final host = players.firstWhere(
      (p) => p.isHost,
      orElse: () => players.first,
    );
    final now = _clock();
    _game = ImpostorGame(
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

  String _stateKey(ImpostorGame game) =>
      '${game.fase}-${game.rodada}-${game.vezDe ?? ''}-'
      '${game.pistasDadas.length}-${game.confirmados.join(',')}';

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
        'totalRodadas': config.sanitized().rodadas,
        'configuracao': config.sanitized().toJson(),
        'jogadores': const [],
        'placar': const [],
        'confirmados': const <String>[],
        'euConfirmei': false,
      };
    }
    return game.viewFor(playerId, _clock());
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    final game = _game;
    if (game == null) return 'A partida ainda não começou.';
    final now = _clock();
    final tipo = action['kind'] ?? action['tipo'];
    final erro = game.handleAction(playerId, {
      ...action,
      'kind': tipo,
      'tipo': tipo,
    }, now);
    if (erro != null) return erro;
    _lastSeconds = game.secondsLeft(now);
    _lastKey = _stateKey(game);
    if (game.isFinished) {
      _timer?.cancel();
      _timer = null;
    } else if (_timer == null) {
      // Revanche religa o relógio.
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
