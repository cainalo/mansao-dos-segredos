/// Jogos de desenho da Turmora. Os traços são enviados como coordenadas
/// vetoriais normalizadas, para cada celular reconstruir o mesmo desenho.
library;

import 'dart:async';
import 'dart:math';

import 'relampago_cards.dart';
import 'room.dart';

typedef DrawingStrokes = List<Map<String, Object?>>;

DrawingStrokes _readStrokes(Object? raw) {
  if (raw is! List) return [];
  final strokes = <Map<String, Object?>>[];
  var pointCount = 0;
  for (final rawStroke in raw.take(40)) {
    final sourcePoints = rawStroke is Map ? rawStroke['points'] : rawStroke;
    if (sourcePoints is! List) continue;
    final points = <List<double>>[];
    for (final rawPoint in sourcePoints) {
      if (rawPoint is! List || rawPoint.length < 2) continue;
      final x = rawPoint[0];
      final y = rawPoint[1];
      if (x is! num || y is! num) continue;
      points.add([
        x.toDouble().clamp(0.0, 1.0).toDouble(),
        y.toDouble().clamp(0.0, 1.0).toDouble(),
      ]);
      pointCount++;
      if (pointCount >= 700) break;
    }
    if (points.isNotEmpty) {
      final rawColor = rawStroke is Map ? rawStroke['color'] : null;
      final rawWidth = rawStroke is Map ? rawStroke['width'] : null;
      strokes.add({
        'points': points,
        'color': rawColor is int ? rawColor : 0xFF292147,
        'width': rawWidth is num
            ? rawWidth.toDouble().clamp(1.0, 18.0).toDouble()
            : 4.2,
      });
    }
    if (pointCount >= 700) break;
  }
  return strokes;
}

bool _validStrokes(DrawingStrokes strokes) => strokes.any((stroke) {
  final points = stroke['points'];
  return points is List && points.length >= 2;
});

/// Um participante desenha uma palavra secreta; os demais tentam
/// adivinhar em 60 segundos depois que o desenho é enviado. Acerto
/// rápido vale mais para quem adivinha e o desenhista só pontua quando
/// o grupo acerta — desenho impossível não rende ponto.
class DesenhoRelampagoAdapter extends GameAdapter {
  DesenhoRelampagoAdapter({Random? random, DateTime Function()? clock})
    : _random = random ?? Random.secure(),
      _clock = clock ?? DateTime.now;

  /// Tempo da fase de palpites (o desenho em si não é cronometrado:
  /// os traços moram no celular do desenhista até o envio).
  static const int guessingSeconds = 60;
  static const int fastGuessSeconds = 20;
  static const int fastGuessPoints = 3;
  static const int guessPoints = 2;
  static const int drawerPoints = 2;
  static const int attemptsPerPlayer = 3;

  /// Duas voltas completas com até 6 pessoas; acima disso, uma volta.
  static int totalRoundsFor(int playerCount) =>
      playerCount <= 6 ? playerCount * 2 : playerCount;

  final Random _random;
  final DateTime Function() _clock;
  final List<String> _players = [];
  final Map<String, String> _names = {};
  final Map<String, int> _scores = {};
  final Map<String, List<String>> _guesses = {};
  final Set<String> _continued = {};
  List<RelampagoCard> _deck = [];
  DrawingStrokes _strokes = [];
  Timer? _timer;
  DateTime? _deadline;
  DateTime? _guessingStartedAt;
  String? _hostId;
  String? _winnerId;
  int _round = 0;
  int _deckIndex = 0;
  int _lastSeconds = -1;
  bool _swapped = false;
  bool _timedOut = false;
  bool _gaveUp = false;
  int _winnerPoints = 0;
  String _phase = 'drawing';

  @override
  String get gameId => 'desenho-relampago';
  @override
  String get title => 'Desenho Relâmpago';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 12;
  @override
  bool get isFinished => _phase == 'finished';

  String get _drawerId => _players[_round % _players.length];
  RelampagoCard get _card => _deck[_deckIndex];
  int get _totalRounds => totalRoundsFor(_players.length);

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(
        players.length,
        'players',
        'O jogo aceita de 2 a 12 jogadores.',
      );
    }
    _players
      ..clear()
      ..addAll(players.map((player) => player.id));
    _names
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _hostId = players
        .firstWhere((player) => player.isHost, orElse: () => players.first)
        .id;
    _reset();
  }

  void _reset() {
    _timer?.cancel();
    _timer = null;
    _deck = shuffledRelampagoDeck(desenhoBank, _random);
    _scores
      ..clear()
      ..addEntries(_players.map((id) => MapEntry(id, 0)));
    _guesses.clear();
    _continued.clear();
    _strokes = [];
    _deadline = null;
    _guessingStartedAt = null;
    _winnerId = null;
    _round = 0;
    _deckIndex = 0;
    _swapped = false;
    _timedOut = false;
    _gaveUp = false;
    _winnerPoints = 0;
    _phase = 'drawing';
  }

  bool get _allGuessersExhausted => _players
      .where((id) => id != _drawerId)
      .every((id) => (_guesses[id]?.length ?? 0) >= attemptsPerPlayer);

  int? get _secondsLeft {
    final deadline = _deadline;
    if (_phase != 'guessing' || deadline == null) return null;
    final left = deadline.difference(_clock()).inMilliseconds;
    return left <= 0 ? 0 : (left / 1000).ceil();
  }

  bool _expireIfNeeded() {
    if (_phase != 'guessing' || _deadline == null) return false;
    if (_clock().isBefore(_deadline!)) return false;
    _timedOut = true;
    _finishRound();
    return true;
  }

  void _finishRound() {
    _phase = 'reveal';
    _deadline = null;
    _timer?.cancel();
    _timer = null;
  }

  void _startClock() {
    _guessingStartedAt = _clock();
    _deadline = _guessingStartedAt!.add(
      const Duration(seconds: guessingSeconds),
    );
    _lastSeconds = guessingSeconds;
    if (onStateChanged == null) return;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final expired = _expireIfNeeded();
      final seconds = _secondsLeft ?? -1;
      if (expired || seconds != _lastSeconds) {
        _lastSeconds = seconds;
        onStateChanged?.call();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    onStateChanged = null;
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_players.contains(playerId)) {
      return {'gameId': gameId, 'phase': 'unavailable'};
    }
    _expireIfNeeded();
    final drawer = playerId == _drawerId;
    final reveal = _phase == 'reveal' || _phase == 'finished';
    final myGuesses = _guesses[playerId] ?? const <String>[];
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round + 1,
      'totalRounds': _totalRounds,
      'drawerName': _names[_drawerId],
      'isDrawer': drawer,
      'category': _card.category,
      'level': _card.levelLabel,
      'word': drawer || reveal ? _card.word : null,
      'tip': drawer && _phase == 'drawing' ? _card.performerTip : null,
      'strokes': _phase == 'guessing' || reveal ? _strokes : const [],
      'canSubmitDrawing': drawer && _phase == 'drawing',
      'canSwap': drawer && _phase == 'drawing' && !_swapped,
      'canGiveUp':
          (_phase == 'drawing' || _phase == 'guessing') &&
          (drawer || playerId == _hostId),
      'canGuess':
          !drawer &&
          _phase == 'guessing' &&
          myGuesses.length < attemptsPerPlayer,
      'myAttempts': myGuesses.length,
      'attemptsPerPlayer': attemptsPerPlayer,
      'myGuesses': List<String>.from(myGuesses),
      'myLastFeedback': !drawer && myGuesses.isNotEmpty && _phase == 'guessing'
          ? guessFeedback(myGuesses.last, _card)
          : null,
      'secondsLeft': _secondsLeft,
      'guessingSeconds': guessingSeconds,
      'timedOut': _timedOut,
      'gaveUp': _gaveUp,
      'allGuesses': reveal
          ? [
              for (final id in _players)
                for (final guess in _guesses[id] ?? const [])
                  {'name': _names[id], 'text': guess},
            ]
          : const [],
      'winnerName': _winnerId == null ? null : _names[_winnerId],
      'winnerPoints': _winnerPoints,
      'drawerPoints': _winnerId == null ? 0 : drawerPoints,
      'scores': [
        for (final id in _players)
          {'id': id, 'name': _names[id], 'score': _scores[id] ?? 0},
      ],
      'canContinue': _phase == 'reveal' && !_continued.contains(playerId),
      'continuedCount': _continued.length,
      'playerCount': _players.length,
      'canForceContinue': _phase == 'reveal' && playerId == _hostId,
      'isHost': playerId == _hostId,
    };
  }

  void _advance() {
    if (_round + 1 >= _totalRounds) {
      _phase = 'finished';
      return;
    }
    _round++;
    _deckIndex++;
    _strokes = [];
    _guesses.clear();
    _continued.clear();
    _winnerId = null;
    _swapped = false;
    _timedOut = false;
    _gaveUp = false;
    _winnerPoints = 0;
    _phase = 'drawing';
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.contains(playerId)) return 'Você não está nesta partida.';
    _expireIfNeeded();
    switch (action['kind']) {
      case 'trocar_carta':
        if (_phase != 'drawing' || playerId != _drawerId) {
          return 'Só quem recebeu a palavra pode trocar a carta.';
        }
        if (_swapped) return 'Você já trocou a carta nesta rodada.';
        _swapped = true;
        _deckIndex++;
        return null;
      case 'enviar_desenho':
        if (_phase != 'drawing' || playerId != _drawerId) {
          return 'Só quem recebeu a palavra pode desenhar.';
        }
        final strokes = _readStrokes(action['strokes']);
        if (!_validStrokes(strokes)) {
          return 'Faça ao menos um traço antes de enviar.';
        }
        _strokes = strokes;
        _phase = 'guessing';
        _startClock();
        return null;
      case 'desistir':
        if (_phase != 'drawing' && _phase != 'guessing') {
          return 'A rodada não está em andamento.';
        }
        if (playerId != _drawerId && playerId != _hostId) {
          return 'Só o desenhista ou o anfitrião podem encerrar a rodada.';
        }
        _gaveUp = true;
        _finishRound();
        return null;
      case 'chute':
        if (_phase != 'guessing' || playerId == _drawerId) {
          return 'A fase de palpites não está aberta para você.';
        }
        final attempts = _guesses.putIfAbsent(playerId, () => <String>[]);
        if (attempts.length >= attemptsPerPlayer) {
          return 'Você já usou suas tentativas nesta rodada.';
        }
        final raw = (action['text'] as String? ?? '').trim();
        final guess = normaliseGuess(raw);
        if (guess.isEmpty || raw.length > 60) {
          return 'Digite um palpite de 1 a 60 caracteres.';
        }
        if (attempts.any((previous) => normaliseGuess(previous) == guess)) {
          return 'Você já tentou esse palpite — ele não gastou sua tentativa.';
        }
        attempts.add(raw);
        if (guessMatchesCard(raw, _card)) {
          final elapsed = _guessingStartedAt == null
              ? guessingSeconds
              : _clock().difference(_guessingStartedAt!).inSeconds;
          _winnerId = playerId;
          _winnerPoints = elapsed <= fastGuessSeconds
              ? fastGuessPoints
              : guessPoints;
          _scores[playerId] = (_scores[playerId] ?? 0) + _winnerPoints;
          _scores[_drawerId] = (_scores[_drawerId] ?? 0) + drawerPoints;
          _finishRound();
        } else if (_allGuessersExhausted) {
          _finishRound();
        }
        return null;
      case 'continuar':
        if (_phase != 'reveal') return 'A rodada ainda não terminou.';
        if (!_continued.add(playerId)) {
          return 'Você já confirmou que deseja continuar.';
        }
        if (_continued.length == _players.length) _advance();
        return null;
      case 'forcar_continuar':
        if (_phase != 'reveal') return 'A rodada ainda não terminou.';
        if (playerId != _hostId) {
          return 'Só o anfitrião pode avançar sem esperar todo mundo.';
        }
        _advance();
        return null;
      case 'jogar_de_novo':
        if (playerId != _hostId) return 'Só o anfitrião pode reiniciar.';
        if (!isFinished) return 'A partida ainda está em andamento.';
        _reset();
        return null;
      default:
        return 'Ação desconhecida.';
    }
  }
}

/// Telefone sem fio ilustrado em cadeias paralelas: cada pessoa abre
/// a própria cadeia com uma frase e, a cada rodada, todo mundo age ao
/// mesmo tempo — desenha a frase que recebeu ou interpreta o desenho.
/// As cadeias giram de celular em celular e o álbum completo só é
/// revelado no fim. Ninguém fica só esperando a vez dos outros.
class TelefoneDesenhadoAdapter extends GameAdapter {
  TelefoneDesenhadoAdapter({Random? random})
    : _random = random ?? Random.secure();

  final Random _random;

  /// Frases-semente para quem trava diante da tela em branco.
  static const List<String> _suggestions = [
    'Um pato astronauta perdeu o ônibus para a Lua.',
    'A vovó venceu o campeonato de skate da vizinhança.',
    'Um robô apaixonado aprendeu a fazer brigadeiro.',
    'O gato prefeito inaugurou uma piscina de leite.',
    'Um pirata trocou o tesouro por um mapa do tesouro maior.',
    'A girafa de pescoço curto comprou uma escada nova.',
    'Um dragão vegetariano abriu uma pizzaria no vulcão.',
    'O carteiro entregou uma carta para o próprio passado.',
    'Uma baleia pediu um guarda-chuva emprestado na praia.',
    'O espantalho ganhou um concurso de dança no milharal.',
    'Um canguru carteiro guarda as encomendas na bolsa.',
    'A tartaruga campeã chegou antes do despertador tocar.',
  ];

  final List<String> _players = [];
  final Map<String, String> _names = {};

  /// Uma cadeia por jogador (índice do dono), na ordem das rodadas.
  final List<List<Map<String, Object?>>> _chains = [];

  /// Envios da rodada atual, aguardando todo mundo para virar a página.
  final Map<String, Map<String, Object?>> _pending = {};
  String? _hostId;
  int _round = 0;
  int _suggestionSeed = 0;
  int _maxRounds = 0;
  bool _finished = false;

  @override
  String get gameId => 'telefone-desenhado';
  @override
  String get title => 'Telefone Desenhado';
  @override
  int get minPlayers => 3;
  @override
  int get maxPlayers => 12;
  @override
  bool get isFinished => _finished;

  String get _task => _round == 0
      ? 'write'
      : _round.isOdd
      ? 'draw'
      : 'guess';

  /// Rodadas sempre ímpares para a cadeia terminar numa interpretação
  /// (a frase final é a punchline da revelação) e no máximo sete,
  /// para turmas grandes não passarem a noite numa cadeia só.
  static int roundsFor(int players) {
    final natural = players.isOdd ? players : players + 1;
    return natural > 7 ? 7 : natural;
  }

  /// Cadeia que o jogador segura nesta rodada: ela anda uma casa por
  /// rodada, então ninguém recebe de volta o que acabou de fazer.
  int _chainFor(String playerId) {
    final index = _players.indexOf(playerId);
    final count = _players.length;
    return ((index - _round) % count + count) % count;
  }

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(
        players.length,
        'players',
        'Telefone Desenhado aceita de 3 a 12 jogadores.',
      );
    }
    _players
      ..clear()
      ..addAll(players.map((player) => player.id));
    _names
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _hostId = players
        .firstWhere((player) => player.isHost, orElse: () => players.first)
        .id;
    _maxRounds = roundsFor(players.length);
    _beginMatch();
  }

  void _beginMatch() {
    _chains
      ..clear()
      ..addAll([
        for (var i = 0; i < _players.length; i++) <Map<String, Object?>>[],
      ]);
    _pending.clear();
    _round = 0;
    _suggestionSeed = _random.nextInt(_suggestions.length);
    _finished = false;
  }

  Object? _deepCopy(Object? value) {
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _deepCopy(entry.value),
      };
    }
    if (value is List) return value.map(_deepCopy).toList();
    return value;
  }

  Map<String, Object?> _copyStep(Map<String, Object?> step) => {
    for (final entry in step.entries) entry.key: _deepCopy(entry.value),
  };

  List<String> _suggestionsFor(String playerId) {
    final index = _players.indexOf(playerId);
    final start = (_suggestionSeed + index * 3) % _suggestions.length;
    return [
      for (var offset = 0; offset < 3; offset++)
        _suggestions[(start + offset * 4) % _suggestions.length],
    ];
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_players.contains(playerId)) {
      return {'gameId': gameId, 'phase': 'unavailable'};
    }
    final submitted = _pending.containsKey(playerId);
    final chain = _chains[_chainFor(playerId)];
    return {
      'gameId': gameId,
      'phase': _finished ? 'finished' : _task,
      'task': _finished ? 'finished' : _task,
      'round': _finished ? _maxRounds : _round + 1,
      'maxRounds': _maxRounds,
      // Compatibilidade com telas antigas que liam turno/total.
      'turn': _finished ? _maxRounds : _round + 1,
      'maxTurns': _maxRounds,
      'yourTurn': !_finished && !submitted,
      'submitted': submitted,
      'submittedCount': _pending.length,
      'totalPlayers': _players.length,
      'waitingFor': [
        for (final id in _players)
          if (!_pending.containsKey(id)) _names[id],
      ],
      // Só a etapa anterior da cadeia que está na sua mão, e só até enviar.
      'previousStep': !_finished && !submitted && chain.isNotEmpty
          ? _copyStep(chain.last)
          : null,
      'suggestions': _round == 0 && !submitted
          ? _suggestionsFor(playerId)
          : const <String>[],
      'chains': _finished
          ? [
              for (var i = 0; i < _chains.length; i++)
                {
                  'owner': _names[_players[i]],
                  'steps': _chains[i].map(_copyStep).toList(),
                },
            ]
          : const [],
      'isHost': playerId == _hostId,
    };
  }

  void _submit(String playerId, Map<String, Object?> step) {
    _pending[playerId] = step;
    if (_pending.length < _players.length) return;
    // Todo mundo enviou: cada contribuição entra na sua cadeia e a
    // rodada vira para todos ao mesmo tempo.
    for (final id in _players) {
      _chains[_chainFor(id)].add(_pending[id]!);
    }
    _pending.clear();
    _round++;
    if (_round >= _maxRounds) _finished = true;
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.contains(playerId)) return 'Você não está nesta partida.';

    if (action['kind'] == 'jogar_de_novo') {
      if (playerId != _hostId) {
        return 'Só o anfitrião pode começar outra partida.';
      }
      _beginMatch();
      return null;
    }

    if (_finished) return 'A cadeia já terminou.';
    if (_pending.containsKey(playerId)) {
      return 'Você já enviou nesta rodada. Aguarde a turma.';
    }
    switch (_task) {
      case 'write':
        if (action['kind'] != 'escrever') {
          return 'Escreva a frase inicial da sua cadeia.';
        }
        final text = (action['text'] as String? ?? '').trim();
        if (text.length < 3 || text.length > 110) {
          return 'Escreva uma frase de 3 a 110 caracteres.';
        }
        _submit(playerId, {
          'type': 'text',
          'author': _names[playerId],
          'text': text,
        });
        return null;
      case 'draw':
        if (action['kind'] != 'desenhar') return 'Esta rodada pede um desenho.';
        final strokes = _readStrokes(action['strokes']);
        if (!_validStrokes(strokes)) {
          return 'Faça ao menos um traço antes de enviar.';
        }
        _submit(playerId, {
          'type': 'drawing',
          'author': _names[playerId],
          'strokes': strokes,
        });
        return null;
      case 'guess':
        if (action['kind'] != 'descrever') {
          return 'Esta rodada pede uma interpretação em texto.';
        }
        final text = (action['text'] as String? ?? '').trim();
        if (text.length < 3 || text.length > 110) {
          return 'Escreva uma interpretação de 3 a 110 caracteres.';
        }
        _submit(playerId, {
          'type': 'text',
          'author': _names[playerId],
          'text': text,
        });
        return null;
      default:
        return 'A cadeia já terminou.';
    }
  }
}
