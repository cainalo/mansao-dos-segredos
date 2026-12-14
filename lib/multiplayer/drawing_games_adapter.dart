/// Jogos de desenho da Turmora. Os traços são enviados como coordenadas
/// vetoriais normalizadas, para cada celular reconstruir o mesmo desenho.
library;

import 'dart:math';

import 'room.dart';

class _DrawingCard {
  const _DrawingCard(this.category, this.word);
  final String category;
  final String word;
}

typedef DrawingStrokes = List<Map<String, Object?>>;

DrawingStrokes _readStrokes(Object? raw) {
  if (raw is! List) return [];
  final strokes = <Map<String, Object?>>[];
  var pointCount = 0;
  for (final rawStroke in raw.take(40)) {
    final sourcePoints = rawStroke is Map
        ? rawStroke['points']
        : rawStroke;
    if (sourcePoints is! List) continue;
    final points = <List<double>>[];
    for (final rawPoint in sourcePoints) {
      if (rawPoint is! List || rawPoint.length < 2) continue;
      final x = rawPoint[0];
      final y = rawPoint[1];
      if (x is! num || y is! num) continue;
      points.add([x.toDouble().clamp(0.0, 1.0).toDouble(), y.toDouble().clamp(0.0, 1.0).toDouble()]);
      pointCount++;
      if (pointCount >= 700) break;
    }
    if (points.isNotEmpty) {
      final rawColor = rawStroke is Map ? rawStroke['color'] : null;
      final rawWidth = rawStroke is Map ? rawStroke['width'] : null;
      strokes.add({
        'points': points,
        'color': rawColor is int ? rawColor : 0xFF292147,
        'width': rawWidth is num ? rawWidth.toDouble().clamp(1.0, 18.0).toDouble() : 4.2,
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

String _normaliseDrawingText(String value) => value.toLowerCase()
    .replaceAll('á', 'a').replaceAll('à', 'a').replaceAll('ã', 'a').replaceAll('â', 'a')
    .replaceAll('é', 'e').replaceAll('ê', 'e').replaceAll('í', 'i')
    .replaceAll('ó', 'o').replaceAll('ô', 'o').replaceAll('õ', 'o')
    .replaceAll('ú', 'u').replaceAll('ç', 'c')
    .replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

/// Um participante desenha uma palavra secreta; os demais tentam adivinhar.
class DesenhoRelampagoAdapter extends GameAdapter {
  DesenhoRelampagoAdapter({Random? random}) : _random = random ?? Random.secure();

  static const int attemptsPerPlayer = 3;
  static const List<_DrawingCard> _bank = [
    _DrawingCard('Animais', 'tartaruga'), _DrawingCard('Comida', 'hambúrguer'),
    _DrawingCard('Natureza', 'vulcão'), _DrawingCard('Objetos', 'guarda-chuva'),
    _DrawingCard('Transportes', 'helicóptero'), _DrawingCard('Profissões', 'astronauta'),
    _DrawingCard('Esportes', 'basquete'), _DrawingCard('Lugares', 'castelo'),
    _DrawingCard('Comida', 'abacaxi'), _DrawingCard('Animais', 'polvo'),
    _DrawingCard('Objetos', 'ampulheta'), _DrawingCard('Natureza', 'cachoeira'),
    _DrawingCard('Transportes', 'bicicleta'), _DrawingCard('Profissões', 'bombeiro'),
    _DrawingCard('Esportes', 'surfe'), _DrawingCard('Lugares', 'farol'),
    _DrawingCard('Animais', 'girafa'), _DrawingCard('Comida', 'pipoca'),
    _DrawingCard('Objetos', 'binóculo'), _DrawingCard('Natureza', 'girassol'),
    _DrawingCard('Transportes', 'submarino'), _DrawingCard('Profissões', 'mágico'),
    _DrawingCard('Esportes', 'boliche'), _DrawingCard('Lugares', 'pirâmide'),
  ];

  final Random _random;
  final List<String> _players = [];
  final Map<String, String> _names = {};
  final Map<String, int> _scores = {};
  final Map<String, List<String>> _guesses = {};
  final Set<String> _continued = {};
  List<_DrawingCard> _deck = [];
  DrawingStrokes _strokes = [];
  String? _hostId;
  String? _winnerId;
  int _round = 0;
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
  _DrawingCard get _card => _deck[_round];

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(players.length, 'players', 'O jogo aceita de 2 a 12 jogadores.');
    }
    _players
      ..clear()
      ..addAll(players.map((player) => player.id));
    _names
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _hostId = players.firstWhere((player) => player.isHost, orElse: () => players.first).id;
    _reset();
  }

  void _reset() {
    _deck = List<_DrawingCard>.from(_bank)..shuffle(_random);
    _scores
      ..clear()
      ..addEntries(_players.map((id) => MapEntry(id, 0)));
    _guesses.clear();
    _continued.clear();
    _strokes = [];
    _winnerId = null;
    _round = 0;
    _phase = 'drawing';
  }

  bool get _allGuessersExhausted => _players.where((id) => id != _drawerId)
      .every((id) => (_guesses[id]?.length ?? 0) >= attemptsPerPlayer);

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_players.contains(playerId)) return {'gameId': gameId, 'phase': 'unavailable'};
    final drawer = playerId == _drawerId;
    final reveal = _phase == 'reveal' || _phase == 'finished';
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round + 1,
      'totalRounds': _players.length,
      'drawerName': _names[_drawerId],
      'isDrawer': drawer,
      'category': _card.category,
      'word': drawer || reveal ? _card.word : null,
      'strokes': _phase == 'guessing' || reveal ? _strokes : const [],
      'canSubmitDrawing': drawer && _phase == 'drawing',
      'canGuess': !drawer && _phase == 'guessing' && (_guesses[playerId]?.length ?? 0) < attemptsPerPlayer,
      'myAttempts': _guesses[playerId]?.length ?? 0,
      'attemptsPerPlayer': attemptsPerPlayer,
      'myGuesses': List<String>.from(_guesses[playerId] ?? const []),
      'allGuesses': reveal ? [
        for (final id in _players)
          for (final guess in _guesses[id] ?? const [])
            {'name': _names[id], 'text': guess},
      ] : const [],
      'winnerName': _winnerId == null ? null : _names[_winnerId],
      'scores': [
        for (final id in _players)
          {'id': id, 'name': _names[id], 'score': _scores[id] ?? 0},
      ],
      'canContinue': _phase == 'reveal' && !_continued.contains(playerId),
      'isHost': playerId == _hostId,
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.contains(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'enviar_desenho':
        if (_phase != 'drawing' || playerId != _drawerId) return 'Só quem recebeu a palavra pode desenhar.';
        final strokes = _readStrokes(action['strokes']);
        if (!_validStrokes(strokes)) return 'Faça ao menos um traço antes de enviar.';
        _strokes = strokes;
        _phase = 'guessing';
        return null;
      case 'chute':
        if (_phase != 'guessing' || playerId == _drawerId) return 'A fase de palpites não está aberta para você.';
        final attempts = _guesses.putIfAbsent(playerId, () => <String>[]);
        if (attempts.length >= attemptsPerPlayer) return 'Você já usou suas tentativas nesta rodada.';
        final guess = _normaliseDrawingText(action['text'] as String? ?? '');
        if (guess.isEmpty || guess.length > 60) return 'Digite um palpite de 1 a 60 caracteres.';
        attempts.add(guess);
        if (guess == _normaliseDrawingText(_card.word)) {
          _winnerId = playerId;
          _scores[playerId] = (_scores[playerId] ?? 0) + 2;
          _scores[_drawerId] = (_scores[_drawerId] ?? 0) + 1;
          _phase = 'reveal';
        } else if (_allGuessersExhausted) {
          _scores[_drawerId] = (_scores[_drawerId] ?? 0) + 2;
          _phase = 'reveal';
        }
        return null;
      case 'continuar':
        if (_phase != 'reveal') return 'A rodada ainda não terminou.';
        if (!_continued.add(playerId)) return 'Você já confirmou que deseja continuar.';
        if (_continued.length == _players.length) {
          if (_round + 1 >= _players.length) {
            _phase = 'finished';
          } else {
            _round++;
            _strokes = [];
            _guesses.clear();
            _continued.clear();
            _winnerId = null;
            _phase = 'drawing';
          }
        }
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

/// Telefone sem fio ilustrado: frase, desenho, interpretação, desenho...
/// Cada etapa vai para o próximo participante; a cadeia inteira só aparece
/// quando a última contribuição é concluída.
class TelefoneDesenhadoAdapter extends GameAdapter {
  TelefoneDesenhadoAdapter();

  final List<String> _players = [];
  final Map<String, String> _names = {};
  final List<Map<String, Object?>> _steps = [];
  String? _hostId;
  int _turn = 0;
  int _maxTurns = 0;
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

  String get _task => _turn == 0 ? 'write' : _turn.isOdd ? 'draw' : 'guess';
  String? get _currentId => _players.isEmpty ? null : _players[_turn % _players.length];

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(players.length, 'players', 'Telefone Desenhado aceita de 3 a 12 jogadores.');
    }
    _players
      ..clear()
      ..addAll(players.map((player) => player.id));
    _names
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _hostId = players.firstWhere((player) => player.isHost, orElse: () => players.first).id;
    _maxTurns = players.length * 2;
    _steps.clear();
    _turn = 0;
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

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_players.contains(playerId)) return {'gameId': gameId, 'phase': 'unavailable'};
    final isTurn = !_finished && _currentId == playerId;
    final task = _finished ? 'finished' : _task;
    final previous = _steps.isEmpty ? null : _copyStep(_steps.last);
    return {
      'gameId': gameId,
      'phase': task,
      'turn': _turn + 1,
      'maxTurns': _maxTurns,
      'currentPlayer': _currentId == null ? null : _names[_currentId],
      'yourTurn': isTurn,
      'task': task,
      'previousStep': isTurn ? previous : null,
      'story': _finished ? _steps.map(_copyStep).toList() : const [],
      'isHost': playerId == _hostId,
    };
  }

  void _advance(Map<String, Object?> step) {
    _steps.add(step);
    _turn++;
    if (_turn >= _maxTurns) _finished = true;
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.contains(playerId)) return 'Você não está nesta partida.';
    if (_finished || playerId != _currentId) return 'Ainda não é sua vez.';
    switch (_task) {
      case 'write':
        if (action['kind'] != 'escrever') return 'Escreva a frase inicial para começar.';
        final text = (action['text'] as String? ?? '').trim();
        if (text.isEmpty || text.length > 110) return 'Escreva uma frase de 1 a 110 caracteres.';
        _advance({'type': 'text', 'author': _names[playerId], 'text': text});
        return null;
      case 'draw':
        if (action['kind'] != 'desenhar') return 'Esta etapa pede um desenho.';
        final strokes = _readStrokes(action['strokes']);
        if (!_validStrokes(strokes)) return 'Faça ao menos um traço antes de enviar.';
        _advance({'type': 'drawing', 'author': _names[playerId], 'strokes': strokes});
        return null;
      case 'guess':
        if (action['kind'] != 'descrever') return 'Esta etapa pede uma interpretação em texto.';
        final text = (action['text'] as String? ?? '').trim();
        if (text.isEmpty || text.length > 110) return 'Escreva uma interpretação de 1 a 110 caracteres.';
        _advance({'type': 'text', 'author': _names[playerId], 'text': text});
        return null;
      default:
        return 'A cadeia já terminou.';
    }
  }
}
