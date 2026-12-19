/// Adaptador da **Mímica** para a sala multiplayer.
///
/// Liga o motor puro ([MimicaGame]) ao contrato [GameAdapter]: o
/// anfitrião é a autoridade e um relógio interno de 250 ms fecha a
/// atuação por tempo e avisa a sala a cada segundo (contagem
/// regressiva) ou virada de fase/vez/palpite/confirmação.
///
/// Tempo só atuando (regra da casa): preparo espera o ator tocar
/// "começar" e a revelação só passa quando todo mundo confirmar.
/// Se o ator cair, a vez pula ([setConnected] avisa o motor).
///
/// Ações de rede: `comecar`, `palpite` (`texto`), `passar`,
/// `desistir`, `confirmar`, `avancar` (emergência do anfitrião) e
/// `revanche`/`jogar_de_novo` (anfitrião, no pódio).
library;

import 'dart:async';
import 'dart:math';

import '../game/mimica_engine.dart';
import '../game/party_common.dart';
import '../game/stop_solo.dart' show stopCorIndice, stopPersonagemIndice;
import 'room.dart';

class MimicaAdapter extends GameAdapter {
  MimicaAdapter({
    this.config = const MimicaConfig(),
    this._seed,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Configuração montada pelo anfitrião por etapas.
  final MimicaConfig config;
  final int? _seed;
  final DateTime Function() _clock;

  MimicaGame? _game;
  Timer? _timer;
  int _lastSeconds = -1;
  String _lastKey = '';

  @override
  String get gameId => 'mimica';

  @override
  String get title => 'CORPO FALA';

  @override
  int get minPlayers => 3;

  @override
  int get maxPlayers => 12;

  @override
  bool get isFinished => _game?.isFinished ?? false;

  /// Motor atual (testes/diagnóstico); `null` antes de começar.
  MimicaGame? get game => _game;

  @override
  void start(List<RoomPlayer> players) {
    _timer?.cancel();
    final host = players.firstWhere(
      (p) => p.isHost,
      orElse: () => players.first,
    );
    final now = _clock();
    _game = MimicaGame(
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

  String _stateKey(MimicaGame game) =>
      '${game.fase}-${game.volta}-${game.atorId}-'
      '${game.palavraAtual?.palavra}-${game.passesRestantes}-'
      '${game.palpites.length}-${game.confirmados.join(',')}';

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
        'meuId': playerId,
        'isHost': false,
        'rodada': 0,
        'totalRodadas': config.sanitized().voltas,
        'jogadores': const [],
        'placar': const [],
        'confirmados': const <String>[],
        'euConfirmei': false,
        'segundosRestantes': 0,
        'tempoDaFase': 0,
        'configuracao': config.toJson(),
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
    if ((action['kind'] == 'revanche' || action['kind'] == 'jogar_de_novo') &&
        !game.isFinished) {
      _startClock();
    }
    _lastSeconds = game.secondsLeft(now);
    _lastKey = _stateKey(game);
    return null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    onStateChanged = null;
  }
}
