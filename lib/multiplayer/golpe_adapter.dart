/// Adaptador do **GOLPE** para a sala multiplayer.
///
/// Liga o motor puro ([GolpeGame]) ao contrato [GameAdapter]:
/// o anfitrião é a autoridade e um relógio interno de 250 ms
/// resolve as etapas de responder vencidas (turno, janelas e
/// pendência) e avisa a sala a cada segundo ou virada de estado.
/// Explicação e resultado não têm relógio — esperam confirmação
/// (regra da casa); desconectado/eliminado não trava.
///
/// Ações de rede: `confirmar`, `agir` (`acao`, `alvoId?`),
/// `passar`, `contestar`, `bloquear` (`papel`),
/// `perder_influencia` (`indice`), `trocar` (`manter`),
/// `examinar_escolher` (`indice`), `examinar_decidir` (`forcar`),
/// `desordem_alvo` (`indice`), `desordem` (`manter`,
/// `devolverAlvo`), `compartilhar_escolher` (`moeda` ou
/// `indice`), `compartilhar_juntar` (`indice`),
/// `compartilhar_ficar` (`indice`), `avancar` (emergência do
/// anfitrião) e `revanche` (anfitrião, no fim).
library;

import 'dart:async';
import 'dart:math';

import '../game/golpe_engine.dart';
import '../game/party_common.dart';
import '../game/stop_solo.dart' show stopCorIndice, stopPersonagemIndice;
import 'room.dart';

class GolpeAdapter extends GameAdapter {
  GolpeAdapter({
    this.config = const GolpeConfig(),
    this._seed,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final GolpeConfig config;
  final int? _seed;
  final DateTime Function() _clock;

  GolpeGame? _game;
  Timer? _timer;
  int _lastSeconds = -1;
  String _lastKey = '';

  @override
  String get gameId => 'golpe';

  @override
  String get title => 'GOLPE';

  @override
  int get minPlayers => 3;

  @override
  int get maxPlayers => 10;

  @override
  bool get isFinished => _game?.isFinished ?? false;

  GolpeGame? get game => _game;

  @override
  void start(List<RoomPlayer> players) {
    _timer?.cancel();
    final host = players.firstWhere(
      (p) => p.isHost,
      orElse: () => players.first,
    );
    final now = _clock();
    _game = GolpeGame(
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

  String _stateKey(GolpeGame game) =>
      '${game.chaveEstado}-${game.confirmados.join(',')}-'
      '${game.passaram.join(',')}';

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
        'rodada': 0,
        'meuId': playerId,
        'isHost': false,
        'jogadores': const [],
        'minhasCartas': const [],
        'atorId': null,
        'acaoAtual': null,
        'bloqueio': null,
        'confirmados': const <String>[],
        'euConfirmei': false,
        'segundosRestantes': 0,
        'tempoDaFase': 0,
        'possoAgir': false,
        'acoesPossiveis': const [],
        'alvosPossiveis': const [],
        'possoContestar': false,
        'possoBloquearCom': const [],
        'jaPassei': false,
        'pendencia': null,
        'opcoesTroca': const [],
        'espiado': null,
        'historico': const [],
        'ultimoResultado': '',
        'placar': const [],
        'vencedorId': null,
        'configuracao': config.toJson(),
        'totalRodadas': 0,
        'metaPontos': 0,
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
    onStateChanged?.call();
    return null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    onStateChanged = null;
  }
}
