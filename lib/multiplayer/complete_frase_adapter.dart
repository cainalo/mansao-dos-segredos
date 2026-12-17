/// Adaptador do **Última palavra da frase** para a sala multiplayer.
///
/// Liga o motor puro ([CompleteFraseGame]) ao contrato [GameAdapter]:
/// o anfitrião é a autoridade, um relógio interno avança as fases por
/// tempo e avisa a sala a cada segundo (contagem regressiva) ou virada
/// de fase, para todos os celulares verem o mesmo cronômetro.
library;

import 'dart:async';
import 'dart:math';

import '../game/complete_frase_engine.dart';
import 'room.dart';

class CompleteFraseAdapter extends GameAdapter {
  CompleteFraseAdapter({this.config = const FraseConfig(), this._random});

  final FraseConfig config;
  final Random? _random;

  CompleteFraseGame? _game;
  Timer? _timer;
  int _lastSeconds = -1;
  FrasePhase? _lastPhase;
  int _lastRound = -1;

  @override
  String get gameId => 'complete-a-frase';

  @override
  String get title => 'Última palavra da frase';

  @override
  int get minPlayers => CompleteFraseGame.minPlayers;

  @override
  int get maxPlayers => CompleteFraseGame.maxPlayers;

  @override
  bool get isFinished => _game?.isFinished ?? false;

  @override
  void start(List<RoomPlayer> players) {
    _timer?.cancel();
    final host = players.firstWhere(
      (p) => p.isHost,
      orElse: () => players.first,
    );
    _game = CompleteFraseGame(
      players: [for (final p in players) (id: p.id, name: p.name)],
      hostId: host.id,
      config: config,
      random: _random,
    )..start(DateTime.now());
    _lastSeconds = -1;
    _lastPhase = null;
    _lastRound = -1;
    // Relógio da partida: encerra fases por tempo e mantém a contagem
    // regressiva igual em todos os celulares.
    _timer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _onTick(),
    );
  }

  void _onTick() {
    final game = _game;
    if (game == null) return;
    final now = DateTime.now();
    final changed = game.tick(now);
    final seconds = game.secondsLeft(now);
    if (changed ||
        seconds != _lastSeconds ||
        game.phase != _lastPhase ||
        game.round != _lastRound) {
      _lastSeconds = seconds;
      _lastPhase = game.phase;
      _lastRound = game.round;
      onStateChanged?.call();
    }
    if (game.isFinished) {
      // Pódio não precisa de relógio; "jogar de novo" religa.
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final game = _game;
    if (game == null) {
      return {'gameId': gameId, 'fase': 'aguardando'};
    }
    return game.viewFor(playerId, DateTime.now());
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    final game = _game;
    if (game == null) return 'A partida ainda não começou.';
    final now = DateTime.now();
    // Ações vêm da rede: tipo inesperado vira texto vazio (erro legível
    // do motor), nunca uma exceção que derruba o anfitrião.
    final texto = action['texto'];
    final respostaId = action['respostaId'];
    final error = switch (action['kind']) {
      'resposta' => game.submitAnswer(
        playerId,
        texto is String ? texto : '',
        now,
      ),
      'voto' => game.vote(
        playerId,
        respostaId is String ? respostaId : '',
        now,
      ),
      'avancar' => game.forceAdvance(playerId, now),
      'jogar_de_novo' => _playAgain(playerId, now),
      _ => 'Ação desconhecida.',
    };
    if (error == null) {
      // A ação pode ter encerrado a fase (todo mundo agiu): sincroniza
      // os marcadores do relógio para não notificar em dobro.
      _lastSeconds = game.secondsLeft(now);
      _lastPhase = game.phase;
      _lastRound = game.round;
    }
    return error;
  }

  String? _playAgain(String playerId, DateTime now) {
    final game = _game!;
    if (!game.isFinished) return 'A partida ainda não terminou.';
    if (playerId != game.hostId) {
      return 'Só o anfitrião pode começar outra partida.';
    }
    game.restart(now);
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _onTick(),
    );
    return null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    onStateChanged = null;
  }
}
