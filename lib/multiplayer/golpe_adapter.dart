/// Adaptador do **GOLPE** para a sala multiplayer.
///
/// Liga o motor puro ([GolpeGame]) ao contrato [GameAdapter]:
/// o anfitrião é a autoridade. SEM TEMPO: nenhuma fase avança
/// por relógio — turno espera a ação, contestação espera todos
/// contestarem ou passarem, bloqueio espera quem pode bloquear,
/// e cada pendência espera o dono. Desconectado/eliminado não
/// trava.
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
  }


  @override
  void setConnected(String playerId, bool connected) {
    final game = _game;
    if (game == null) return;
    final now = _clock();
    if (!game.setConnected(playerId, connected, now)) return;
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
        'etapaJanela': '',
        'passaram': const <String>[],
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
    onStateChanged?.call();
    return null;
  }

  @override
  void dispose() {
    onStateChanged = null;
  }
}
