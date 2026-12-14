/// Dois jogos de festa pensados especificamente para uma dupla.
/// Cada pessoa recebe apenas a sua própria visão no celular.
library;

import 'dart:math';
import 'room.dart';

class _SintoniaQuestion {
  const _SintoniaQuestion(this.prompt, this.options);
  final String prompt;
  final List<String> options;
}

/// Jogo cooperativo: os dois respondem sem ver a escolha do parceiro.
class SintoniaAdapter extends GameAdapter {
  static const int totalRounds = 6;
  static const List<_SintoniaQuestion> _questions = [
    _SintoniaQuestion('Uma noite livre combina mais com...', ['Filme e cobertor', 'Passeio sem destino', 'Jogos e risadas', 'Cozinhar algo novo']),
    _SintoniaQuestion('Para resolver um imprevisto, você prefere...', ['Planejar com calma', 'Improvisar na hora', 'Pedir uma opinião', 'Transformar em piada']),
    _SintoniaQuestion('Qual presente surpreenderia mais?', ['Uma viagem', 'Uma lembrança feita à mão', 'Um jantar especial', 'Algo que eu queria há tempos']),
    _SintoniaQuestion('Se pudessem viajar amanhã, escolheriam...', ['Praia e descanso', 'Montanha e natureza', 'Cidade movimentada', 'Interior tranquilo']),
    _SintoniaQuestion('Num desafio em equipe, você seria quem...', ['Lidera a estratégia', 'Anima o grupo', 'Observa os detalhes', 'Resolve os problemas']),
    _SintoniaQuestion('O melhor jeito de comemorar uma vitória é...', ['Fazer uma festa', 'Comer algo gostoso', 'Guardar uma foto', 'Planejar a próxima aventura']),
  ];

  final Map<String, int> _answers = {};
  final Set<String> _continued = {};
  final Map<String, int> _scores = {};
  List<String> _playerIds = [];
  final Map<String, String> _playerNames = {};
  String? _hostId;
  int _roundIndex = 0;
  int _matches = 0;
  int _roundMatchedPlayers = 0;
  String _phase = 'answering';

  @override
  String get gameId => 'sintonia';
  @override
  String get title => 'Sintonia';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 8;
  @override
  bool get isFinished => _phase == 'finished';

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(players.length, 'players', 'Sintonia aceita de 2 a 8 jogadores.');
    }
    _playerIds = players.map((player) => player.id).toList();
    _playerNames
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _hostId = players.firstWhere((player) => player.isHost, orElse: () => players.first).id;
    _reset();
  }

  void _reset() {
    _answers.clear();
    _continued.clear();
    _scores
      ..clear()
      ..addEntries(_playerIds.map((id) => MapEntry(id, 0)));
    _roundIndex = 0;
    _matches = 0;
    _roundMatchedPlayers = 0;
    _phase = 'answering';
  }

  void _resolveAnswers() {
    final counts = <int, int>{};
    for (final answer in _answers.values) {
      counts[answer] = (counts[answer] ?? 0) + 1;
    }
    final matchingChoices = counts.entries.where((entry) => entry.value >= 2).map((entry) => entry.key).toSet();
    _roundMatchedPlayers = _answers.entries.where((entry) => matchingChoices.contains(entry.value)).length;
    if (_roundMatchedPlayers > 0) {
      _matches++;
      for (final entry in _answers.entries) {
        if (matchingChoices.contains(entry.value)) {
          _scores[entry.key] = (_scores[entry.key] ?? 0) + 1;
        }
      }
    }
    _phase = 'reveal';
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_playerIds.contains(playerId)) return {'gameId': gameId, 'phase': 'unavailable'};
    final partnerId = _playerIds.firstWhere((id) => id != playerId);
    final question = _questions[_roundIndex];
    final revealed = _phase == 'reveal' || _phase == 'finished';
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _roundIndex + 1,
      'totalRounds': totalRounds,
      'prompt': question.prompt,
      'options': question.options,
      'hasAnswered': _answers.containsKey(playerId),
      'myAnswer': _answers[playerId],
      'answeredCount': _answers.length,
      'playerCount': _playerIds.length,
      'partnerAnswered': _answers.containsKey(partnerId),
      'partnerAnswer': revealed ? _answers[partnerId] : null,
      'partnerName': partnerId,
      'matches': _matches,
      'matchedPlayers': revealed ? _roundMatchedPlayers : null,
      'myScore': _scores[playerId] ?? 0,
      'partnerScore': _scores[partnerId] ?? 0,
      'players': [
        for (final id in _playerIds)
          {
            'id': id,
            'name': id == playerId ? 'Você' : _playerNames[id],
            'score': _scores[id] ?? 0,
            if (revealed) 'answer': _answers[id],
          },
      ],
      'allAnswers': revealed ? [
        for (final id in _playerIds)
          {'id': id, 'name': _playerNames[id], 'answer': _answers[id], 'score': _scores[id] ?? 0},
      ] : const [],
      'canContinue': _phase == 'reveal' && !_continued.contains(playerId),
      'hasContinued': _continued.contains(playerId),
      'isHost': playerId == _hostId,
      'result': _phase == 'finished' ? 'O grupo encontrou sintonia em $_matches de $totalRounds perguntas.' : null,
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_playerIds.contains(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'responder':
        if (_phase != 'answering') return 'Esta pergunta já foi encerrada.';
        if (_answers.containsKey(playerId)) return 'Você já respondeu esta pergunta.';
        final choice = action['choice'];
        if (choice is! int || choice < 0 || choice >= _questions[_roundIndex].options.length) {
          return 'Escolha uma das opções apresentadas.';
        }
        _answers[playerId] = choice;
        if (_answers.length == _playerIds.length) _resolveAnswers();
        return null;
      case 'continuar':
        if (_phase != 'reveal') return 'A revelação ainda não está disponível.';
        if (_continued.contains(playerId)) return 'Você já confirmou que deseja continuar.';
        _continued.add(playerId);
        if (_continued.length == _playerIds.length) {
          if (_roundIndex + 1 >= totalRounds) {
            _phase = 'finished';
          } else {
            _roundIndex++;
            _answers.clear();
            _continued.clear();
            _roundMatchedPlayers = 0;
            _phase = 'answering';
          }
        }
        return null;
      case 'jogar_de_novo':
        if (!isFinished) return 'A partida ainda não terminou.';
        if (playerId != _hostId) return 'Só o anfitrião pode reiniciar a partida.';
        _reset();
        return null;
      default:
        return 'Ação desconhecida.';
    }
  }
}

class _ClueCard {
  const _ClueCard(this.category, this.word);
  final String category;
  final String word;
}

/// Jogo competitivo de palavras: os papéis se alternam a cada rodada.
class DueloPistasAdapter extends GameAdapter {
  DueloPistasAdapter({Random? random}) : _random = random ?? Random();

  static const int totalRounds = 8;
  static const int maxAttempts = 3;
  static const List<_ClueCard> _wordBank = [
    _ClueCard('Comida', 'abacaxi'),
    _ClueCard('Objeto', 'travesseiro'),
    _ClueCard('Natureza', 'cachoeira'),
    _ClueCard('Música', 'violão'),
    _ClueCard('Comida', 'pipoca'),
    _ClueCard('Transporte', 'bicicleta'),
    _ClueCard('Natureza', 'girassol'),
    _ClueCard('Objeto', 'geladeira'),
    _ClueCard('Profissão', 'astronauta'),
    _ClueCard('Clima', 'tempestade'),
    _ClueCard('Comida', 'chocolate'),
    _ClueCard('Cidade', 'farol'),
    _ClueCard('Comida', 'panqueca'),
    _ClueCard('Animal', 'tartaruga'),
    _ClueCard('Objeto', 'binóculo'),
    _ClueCard('Natureza', 'vulcão'),
  ];

  final Random _random;
  final Map<String, int> _scores = {};
  final Set<String> _continued = {};
  final Map<String, List<String>> _guesses = {};
  List<String> _playerIds = [];
  final Map<String, String> _playerNames = {};
  List<_ClueCard> _deck = [];
  String? _hostId;
  String? _clue;
  String? _roundResult;
  String? _winnerId;
  int _roundIndex = 0;
  String _phase = 'clue';

  String get _giverId => _playerIds[_roundIndex % _playerIds.length];
  _ClueCard get _card => _deck[_roundIndex];
  List<String> get _guessers => _playerIds.where((id) => id != _giverId).toList();
  bool get _allGuessersExhausted => _guessers.every((id) => (_guesses[id]?.length ?? 0) >= maxAttempts);

  @override
  String get gameId => 'duelo-de-pistas';
  @override
  String get title => 'Duelo de Pistas';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 8;
  @override
  bool get isFinished => _phase == 'finished';

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(players.length, 'players', 'Duelo de Pistas aceita de 2 a 8 jogadores.');
    }
    _playerIds = players.map((player) => player.id).toList();
    _playerNames
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _hostId = players.firstWhere((player) => player.isHost, orElse: () => players.first).id;
    _reset();
  }

  void _reset() {
    _deck = List<_ClueCard>.from(_wordBank)..shuffle(_random);
    _scores
      ..clear()
      ..addEntries(_playerIds.map((id) => MapEntry(id, 0)));
    _continued.clear();
    _guesses.clear();
    _roundIndex = 0;
    _clue = null;
    _roundResult = null;
    _winnerId = null;
    _phase = 'clue';
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_playerIds.contains(playerId)) return {'gameId': gameId, 'phase': 'unavailable'};
    final isGiver = playerId == _giverId;
    final partnerId = _playerIds.firstWhere((id) => id != playerId);
    final revealed = _phase == 'reveal' || _phase == 'finished';
    final ownGuesses = _guesses[playerId] ?? const <String>[];
    final allGuesses = [
      for (final id in _playerIds)
        for (final guess in _guesses[id] ?? const <String>[])
          {'name': _playerNames[id], 'text': guess},
    ];
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _roundIndex + 1,
      'totalRounds': totalRounds,
      'category': _card.category,
      'isClueGiver': isGiver,
      'word': (isGiver && _phase != 'finished') || revealed ? _card.word : null,
      'clue': _phase == 'guess' || revealed ? _clue : null,
      'attemptsUsed': ownGuesses.length,
      'attemptsLeft': maxAttempts - ownGuesses.length,
      'guesses': revealed ? allGuesses.map((entry) => entry['text'] as String).toList() : const <String>[],
      'allGuesses': revealed ? allGuesses : const [],
      'roundResult': revealed ? _roundResult : null,
      'winnerName': _winnerId == null ? null : _playerNames[_winnerId],
      'myScore': _scores[playerId] ?? 0,
      'partnerScore': _scores[partnerId] ?? 0,
      'scores': [
        for (final id in _playerIds)
          {'id': id, 'name': _playerNames[id], 'score': _scores[id] ?? 0},
      ],
      'canGuess': _phase == 'guess' && !isGiver && ownGuesses.length < maxAttempts,
      'canContinue': _phase == 'reveal' && !_continued.contains(playerId),
      'hasContinued': _continued.contains(playerId),
      'isHost': playerId == _hostId,
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_playerIds.contains(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'pista':
        if (_phase != 'clue' || playerId != _giverId) {
          return 'Só quem recebeu a palavra secreta pode enviar a pista agora.';
        }
        final clue = (action['text'] as String? ?? '').trim();
        if (clue.isEmpty || clue.length > 60) return 'Escreva uma pista de 1 a 60 caracteres.';
        if (_normalise(clue).contains(_normalise(_card.word))) {
          return 'A pista não pode entregar a palavra secreta.';
        }
        _clue = clue;
        _phase = 'guess';
        return null;
      case 'chute':
        if (_phase != 'guess' || playerId == _giverId) {
          return 'Você não está na vez de adivinhar.';
        }
        final guesses = _guesses.putIfAbsent(playerId, () => <String>[]);
        if (guesses.length >= maxAttempts) return 'Você já usou suas três tentativas.';
        final guess = (action['text'] as String? ?? '').trim();
        if (guess.isEmpty || guess.length > 50) return 'Digite um palpite de 1 a 50 caracteres.';
        guesses.add(guess);
        if (_normalise(guess) == _normalise(_card.word)) {
          _winnerId = playerId;
          _roundResult = 'correct';
          _scores[playerId] = (_scores[playerId] ?? 0) + 2;
          _scores[_giverId] = (_scores[_giverId] ?? 0) + 1;
          _phase = 'reveal';
        } else if (_allGuessersExhausted) {
          _roundResult = 'missed';
          _scores[_giverId] = (_scores[_giverId] ?? 0) + 2;
          _phase = 'reveal';
        }
        return null;
      case 'continuar':
        if (_phase != 'reveal') return 'Esta rodada ainda não terminou.';
        if (_continued.contains(playerId)) return 'Você já confirmou que deseja continuar.';
        _continued.add(playerId);
        if (_continued.length == _playerIds.length) {
          if (_roundIndex + 1 >= totalRounds) {
            _phase = 'finished';
          } else {
            _roundIndex++;
            _clue = null;
            _roundResult = null;
            _winnerId = null;
            _guesses.clear();
            _continued.clear();
            _phase = 'clue';
          }
        }
        return null;
      case 'jogar_de_novo':
        if (!isFinished) return 'A partida ainda não terminou.';
        if (playerId != _hostId) return 'Só o anfitrião pode reiniciar a partida.';
        _reset();
        return null;
      default:
        return 'Ação desconhecida.';
    }
  }

  static String _normalise(String value) => value.toLowerCase()
      .replaceAll('á', 'a').replaceAll('à', 'a').replaceAll('ã', 'a').replaceAll('â', 'a')
      .replaceAll('é', 'e').replaceAll('ê', 'e').replaceAll('í', 'i')
      .replaceAll('ó', 'o').replaceAll('ô', 'o').replaceAll('õ', 'o')
      .replaceAll('ú', 'u').replaceAll('ç', 'c')
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}
