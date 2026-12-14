/// Jogos de grupo da Turmora: quiz em equipes, mímica e Stop.
library;

import 'dart:math';

import 'room.dart';

class _QuizQuestion {
  const _QuizQuestion(this.prompt, this.options, this.answer, this.explanation);
  final String prompt;
  final List<String> options;
  final int answer;
  final String explanation;
}

/// Quiz de resposta rápida em duas equipes. Cada pessoa responde no próprio
/// aparelho; o primeiro acerto de cada equipe garante o ponto da rodada.
class QuizEmEquipeAdapter extends GameAdapter {
  QuizEmEquipeAdapter({Random? random}) : _random = random ?? Random.secure();

  static const int totalRounds = 8;
  static const List<_QuizQuestion> _bank = [
    _QuizQuestion('Qual é o maior planeta do Sistema Solar?', ['Terra', 'Saturno', 'Júpiter', 'Netuno'], 2, 'Júpiter é o maior planeta do Sistema Solar.'),
    _QuizQuestion('Qual destes animais é um mamífero que põe ovos?', ['Morcego', 'Ornitorrinco', 'Lontra', 'Coala'], 1, 'O ornitorrinco é um mamífero monotremado.'),
    _QuizQuestion('Quantos lados tem um octógono?', ['Seis', 'Sete', 'Oito', 'Nove'], 2, 'Um octógono tem oito lados.'),
    _QuizQuestion('Qual é a capital de Portugal?', ['Porto', 'Coimbra', 'Faro', 'Lisboa'], 3, 'Lisboa é a capital portuguesa.'),
    _QuizQuestion('Qual instrumento mede a pressão atmosférica?', ['Termômetro', 'Barômetro', 'Higrômetro', 'Anemômetro'], 1, 'O barômetro mede a pressão atmosférica.'),
    _QuizQuestion('Em qual continente fica o Egito?', ['Ásia', 'Europa', 'África', 'Oceania'], 2, 'O Egito fica no nordeste da África.'),
    _QuizQuestion('Qual é o resultado de 12 × 8?', ['86', '92', '96', '108'], 2, '12 multiplicado por 8 é igual a 96.'),
    _QuizQuestion('Qual destes é um instrumento de cordas?', ['Flauta', 'Clarinete', 'Trompete', 'Violoncelo'], 3, 'O violoncelo é um instrumento de cordas friccionadas.'),
    _QuizQuestion('Qual oceano banha a costa leste do Brasil?', ['Pacífico', 'Atlântico', 'Índico', 'Ártico'], 1, 'A costa brasileira é banhada pelo Oceano Atlântico.'),
    _QuizQuestion('Qual é a unidade básica de informação digital?', ['Byte', 'Bit', 'Pixel', 'Hertz'], 1, 'Bit é a menor unidade de informação digital.'),
    _QuizQuestion('Qual destes países tem formato aproximado de uma bota?', ['Grécia', 'Itália', 'Croácia', 'Noruega'], 1, 'A península Itálica é frequentemente comparada a uma bota.'),
    _QuizQuestion('Qual é o processo pelo qual plantas produzem alimento usando luz?', ['Fermentação', 'Respiração', 'Fotossíntese', 'Evaporação'], 2, 'A fotossíntese converte energia luminosa em energia química.'),
  ];

  final Random _random;
  final List<String> _players = [];
  final Map<String, String> _names = {};
  final Map<String, int> _answers = {};
  final Set<String> _continued = {};
  final Set<int> _scoredTeams = {};
  final Map<String, int> _personalScores = {};
  List<_QuizQuestion> _deck = [];
  String? _hostId;
  int _round = 0;
  int _sunScore = 0;
  int _moonScore = 0;
  String _phase = 'answering';

  @override
  String get gameId => 'quiz-equipes';
  @override
  String get title => 'Quiz em Equipe';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 12;
  @override
  bool get isFinished => _phase == 'finished';

  int _teamOf(String playerId) => _players.indexOf(playerId).isEven ? 0 : 1;
  String _teamName(int team) => team == 0 ? 'Equipe Sol' : 'Equipe Lua';

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(players.length, 'players', 'O quiz aceita de 2 a 12 jogadores.');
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
    _deck = List<_QuizQuestion>.from(_bank)..shuffle(_random);
    _answers.clear();
    _continued.clear();
    _scoredTeams.clear();
    _personalScores
      ..clear()
      ..addEntries(_players.map((id) => MapEntry(id, 0)));
    _round = 0;
    _sunScore = 0;
    _moonScore = 0;
    _phase = 'answering';
  }

  bool get _allDone => _players.every((id) => _scoredTeams.contains(_teamOf(id)) || _answers.containsKey(id));

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_players.contains(playerId)) return {'gameId': gameId, 'phase': 'unavailable'};
    final question = _deck[_round];
    final reveal = _phase == 'reveal' || _phase == 'finished';
    final team = _teamOf(playerId);
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round + 1,
      'totalRounds': totalRounds,
      'prompt': question.prompt,
      'options': question.options,
      'team': _teamName(team),
      'teamIndex': team,
      'hasAnswered': _answers.containsKey(playerId),
      'myAnswer': _answers[playerId],
      'canAnswer': _phase == 'answering' && !_answers.containsKey(playerId) && !_scoredTeams.contains(team),
      'answeredCount': _answers.length,
      'playerCount': _players.length,
      'sunScore': _sunScore,
      'moonScore': _moonScore,
      'personalScore': _personalScores[playerId] ?? 0,
      'scoredTeams': _scoredTeams.toList(),
      'correctAnswer': reveal ? question.answer : null,
      'explanation': reveal ? question.explanation : null,
      'answers': reveal ? [
        for (final id in _players)
          if (_answers.containsKey(id))
            {'name': _names[id], 'team': _teamName(_teamOf(id)), 'choice': _answers[id], 'correct': _answers[id] == question.answer},
      ] : const [],
      'canContinue': _phase == 'reveal' && !_continued.contains(playerId),
      'hasContinued': _continued.contains(playerId),
      'isHost': playerId == _hostId,
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.contains(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'responder':
        if (_phase != 'answering') return 'A pergunta já foi encerrada.';
        final team = _teamOf(playerId);
        if (_scoredTeams.contains(team)) return 'Sua equipe já garantiu o ponto desta pergunta.';
        if (_answers.containsKey(playerId)) return 'Você já respondeu esta pergunta.';
        final choice = action['choice'];
        if (choice is! int || choice < 0 || choice >= _deck[_round].options.length) return 'Escolha uma das alternativas.';
        _answers[playerId] = choice;
        if (choice == _deck[_round].answer) {
          _scoredTeams.add(team);
          _personalScores[playerId] = (_personalScores[playerId] ?? 0) + 1;
          if (team == 0) {
            _sunScore++;
          } else {
            _moonScore++;
          }
        }
        if (_allDone) _phase = 'reveal';
        return null;
      case 'continuar':
        if (_phase != 'reveal') return 'A revelação ainda não está disponível.';
        if (!_continued.add(playerId)) return 'Você já confirmou que deseja continuar.';
        if (_continued.length == _players.length) {
          if (_round + 1 >= totalRounds) {
            _phase = 'finished';
          } else {
            _round++;
            _answers.clear();
            _continued.clear();
            _scoredTeams.clear();
            _phase = 'answering';
          }
        }
        return null;
      case 'jogar_de_novo':
        if (playerId != _hostId) return 'Só o anfitrião pode reiniciar.';
        if (!isFinished) return 'O quiz ainda está em andamento.';
        _reset();
        return null;
      default:
        return 'Ação desconhecida.';
    }
  }
}

class _MimeCard {
  const _MimeCard(this.category, this.word);
  final String category;
  final String word;
}

/// Mímica de celular: só o ator vê a palavra; todos os demais tentam adivinhar.
class MimicaRelampagoAdapter extends GameAdapter {
  MimicaRelampagoAdapter({Random? random}) : _random = random ?? Random.secure();

  static const int maxAttemptsPerPlayer = 2;
  static const List<_MimeCard> _bank = [
    _MimeCard('Animais', 'pinguim'), _MimeCard('Ações', 'escovar os dentes'),
    _MimeCard('Profissões', 'maestro'), _MimeCard('Esportes', 'nadar'),
    _MimeCard('Objetos', 'abrir um guarda-chuva'), _MimeCard('Animais', 'canguru'),
    _MimeCard('Ações', 'andar na lua'), _MimeCard('Profissões', 'bombeiro'),
    _MimeCard('Filmes', 'super-herói voando'), _MimeCard('Esportes', 'jogar boliche'),
    _MimeCard('Ações', 'fazer bolo'), _MimeCard('Animais', 'caranguejo'),
    _MimeCard('Objetos', 'tirar uma selfie'), _MimeCard('Profissões', 'mágico'),
    _MimeCard('Ações', 'perder o ônibus'), _MimeCard('Esportes', 'jogar tênis'),
    _MimeCard('Animais', 'girafa'), _MimeCard('Ações', 'montar a cavalo'),
  ];

  final Random _random;
  final List<String> _players = [];
  final Map<String, String> _names = {};
  final Map<String, int> _scores = {};
  final Map<String, List<String>> _guesses = {};
  final Set<String> _continued = {};
  List<_MimeCard> _deck = [];
  String? _hostId;
  String? _winnerId;
  int _round = 0;
  String _phase = 'acting';

  @override
  String get gameId => 'mimica-relampago';
  @override
  String get title => 'Mímica Relâmpago';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 12;
  @override
  bool get isFinished => _phase == 'finished';

  String get _actorId => _players[_round % _players.length];
  _MimeCard get _card => _deck[_round];

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(players.length, 'players', 'A mímica aceita de 2 a 12 jogadores.');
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
    _deck = List<_MimeCard>.from(_bank)..shuffle(_random);
    _scores
      ..clear()
      ..addEntries(_players.map((id) => MapEntry(id, 0)));
    _guesses.clear();
    _continued.clear();
    _winnerId = null;
    _round = 0;
    _phase = 'acting';
  }

  bool get _allGuessersExhausted => _players.where((id) => id != _actorId)
      .every((id) => (_guesses[id]?.length ?? 0) >= maxAttemptsPerPlayer);

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_players.contains(playerId)) return {'gameId': gameId, 'phase': 'unavailable'};
    final actor = playerId == _actorId;
    final reveal = _phase == 'reveal' || _phase == 'finished';
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round + 1,
      'totalRounds': _players.length,
      'actorName': _names[_actorId],
      'isActor': actor,
      'category': _card.category,
      'word': (actor || reveal) ? _card.word : null,
      'myAttempts': _guesses[playerId]?.length ?? 0,
      'attemptsPerPlayer': maxAttemptsPerPlayer,
      'canStart': actor && _phase == 'acting',
      'canGuess': !actor && _phase == 'guessing' && (_guesses[playerId]?.length ?? 0) < maxAttemptsPerPlayer,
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
      case 'iniciar_mimica':
        if (_phase != 'acting' || playerId != _actorId) return 'Só quem recebeu a palavra pode começar a mímica.';
        _phase = 'guessing';
        return null;
      case 'chute':
        if (_phase != 'guessing' || playerId == _actorId) return 'A fase de palpites não está aberta para você.';
        final attempts = _guesses.putIfAbsent(playerId, () => <String>[]);
        if (attempts.length >= maxAttemptsPerPlayer) return 'Você já usou suas tentativas nesta rodada.';
        final guess = _normalise(action['text'] as String? ?? '');
        if (guess.isEmpty || guess.length > 60) return 'Digite um palpite de 1 a 60 caracteres.';
        attempts.add(guess);
        if (guess == _normalise(_card.word)) {
          _winnerId = playerId;
          _scores[playerId] = (_scores[playerId] ?? 0) + 2;
          _scores[_actorId] = (_scores[_actorId] ?? 0) + 1;
          _phase = 'reveal';
        } else if (_allGuessersExhausted) {
          _scores[_actorId] = (_scores[_actorId] ?? 0) + 2;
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
            _guesses.clear();
            _continued.clear();
            _winnerId = null;
            _phase = 'acting';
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

  static String _normalise(String value) => value.toLowerCase()
      .replaceAll('á', 'a').replaceAll('à', 'a').replaceAll('ã', 'a').replaceAll('â', 'a')
      .replaceAll('é', 'e').replaceAll('ê', 'e').replaceAll('í', 'i')
      .replaceAll('ó', 'o').replaceAll('ô', 'o').replaceAll('õ', 'o')
      .replaceAll('ú', 'u').replaceAll('ç', 'c')
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

/// Stop/Adedonha em sala. A primeira pessoa que aperta STOP encerra
/// imediatamente as respostas de todos os aparelhos.
class StopDaTurmaAdapter extends GameAdapter {
  StopDaTurmaAdapter({Random? random}) : _random = random ?? Random.secure();

  static const int totalRounds = 5;
  static const List<String> categories = ['Nome', 'Cidade', 'Animal', 'Comida', 'Objeto'];
  static const String _letters = 'ABCDEFGHJKLMNPRSTUV';

  final Random _random;
  final List<String> _players = [];
  final Map<String, String> _names = {};
  final Map<String, int> _scores = {};
  final Map<String, Map<String, String>> _submissions = {};
  final Map<String, Map<String, String>> _drafts = {};
  final Set<String> _continued = {};
  String? _hostId;
  String? _stopperId;
  int _round = 0;
  String _letter = 'A';
  String _phase = 'writing';

  @override
  String get gameId => 'stop-da-turma';
  @override
  String get title => 'Stop da Turma';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 12;
  @override
  bool get isFinished => _phase == 'finished';

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(players.length, 'players', 'Stop aceita de 2 a 12 jogadores.');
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
    _scores
      ..clear()
      ..addEntries(_players.map((id) => MapEntry(id, 0)));
    _submissions.clear();
    _drafts
      ..clear()
      ..addEntries(_players.map((id) => MapEntry(id, {for (final category in categories) category: ''})));
    _continued.clear();
    _stopperId = null;
    _round = 0;
    _letter = _drawLetter();
    _phase = 'writing';
  }

  String _drawLetter() => _letters[_random.nextInt(_letters.length)];

  Map<String, String> _cleanAnswers(Object? value) {
    final source = value is Map ? value : const {};
    return {
      for (final category in categories)
        category: _limitAnswer(source[category]),
    };
  }

  String _limitAnswer(Object? value) {
    final text = value is String ? value.trim() : '';
    return text.length > 30 ? text.substring(0, 30) : text;
  }

  String _normalise(String value) => value.toLowerCase()
      .replaceAll('á', 'a').replaceAll('à', 'a').replaceAll('ã', 'a').replaceAll('â', 'a')
      .replaceAll('é', 'e').replaceAll('ê', 'e').replaceAll('í', 'i')
      .replaceAll('ó', 'o').replaceAll('ô', 'o').replaceAll('õ', 'o')
      .replaceAll('ú', 'u').replaceAll('ç', 'c').trim();

  bool _valid(String value) => value.isNotEmpty && _normalise(value).startsWith(_letter.toLowerCase());

  void _scoreRound() {
    for (final category in categories) {
      final entries = <String, List<String>>{};
      for (final id in _players) {
        final value = _submissions[id]?[category] ?? '';
        if (_valid(value)) {
          final key = _normalise(value);
          entries.putIfAbsent(key, () => []).add(id);
        }
      }
      for (final entry in entries.entries) {
        final points = entry.value.length > 1 ? 5 : 10;
        for (final id in entry.value) {
          _scores[id] = (_scores[id] ?? 0) + points;
        }
      }
    }
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_players.contains(playerId)) return {'gameId': gameId, 'phase': 'unavailable'};
    final reveal = _phase == 'reveal' || _phase == 'finished';
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round + 1,
      'totalRounds': totalRounds,
      'letter': _letter,
      'categories': categories,
      'myAnswers': _drafts[playerId] ?? {for (final item in categories) item: ''},
      'hasStopped': _submissions.containsKey(playerId),
      'stopperName': _stopperId == null ? null : _names[_stopperId],
      'submittedCount': _submissions.length,
      'playerCount': _players.length,
      'submissions': reveal ? [
        for (final id in _players)
          {'name': _names[id], 'answers': _submissions[id] ?? {for (final item in categories) item: ''}, 'score': _scores[id] ?? 0},
      ] : const [],
      'scores': [
        for (final id in _players)
          {'name': _names[id], 'score': _scores[id] ?? 0},
      ],
      'canContinue': _phase == 'reveal' && !_continued.contains(playerId),
      'isHost': playerId == _hostId,
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.contains(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'rascunho':
        if (_phase != 'writing') return 'A rodada já foi encerrada.';
        if (_submissions.containsKey(playerId)) return 'A rodada já foi encerrada.';
        _drafts[playerId] = _cleanAnswers(action['answers']);
        return null;
      case 'parar':
        if (_phase != 'writing') return 'Esta rodada já foi encerrada.';
        if (_submissions.containsKey(playerId)) return 'Você já enviou suas respostas.';
        final answers = _cleanAnswers(action['answers'] ?? _drafts[playerId]);
        if (categories.any((category) => answers[category]!.isEmpty)) return 'Preencha todas as categorias antes de apertar STOP.';
        _drafts[playerId] = answers;
        _submissions
          ..clear()
          ..addEntries(_players.map((id) => MapEntry(id, Map<String, String>.from(_drafts[id] ?? {for (final category in categories) category: ''}))));
        _stopperId = playerId;
        _scoreRound();
        _phase = 'reveal';
        return null;
      case 'continuar':
        if (_phase != 'reveal') return 'A rodada ainda não terminou.';
        if (!_continued.add(playerId)) return 'Você já confirmou que deseja continuar.';
        if (_continued.length == _players.length) {
          if (_round + 1 >= totalRounds) {
            _phase = 'finished';
          } else {
            _round++;
            _submissions.clear();
            _drafts
              ..clear()
              ..addEntries(_players.map((id) => MapEntry(id, {for (final category in categories) category: ''})));
            _continued.clear();
            _stopperId = null;
            _letter = _drawLetter();
            _phase = 'writing';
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
