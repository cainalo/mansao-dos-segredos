/// Jogos de grupo da Turmora: quiz em equipes, mímica e Stop.
library;

import 'dart:async';
import 'dart:math';

import '../game/quiz_content.dart';
import 'relampago_cards.dart';
import 'room.dart';

/// Quiz em Equipe: Equipe Sol contra Equipe Lua, cada pessoa no seu celular.
///
/// Todos recebem a mesma pergunta do banco compartilhado, com
/// [questionTime] para responder. O primeiro acerto de uma equipe marca os
/// pontos da rodada para ela e trava as respostas dos companheiros; a
/// outra equipe continua podendo marcar. O valor da pergunta começa nos
/// pontos-base (100, 125 ou 150 conforme a dificuldade, que sobe rodada a
/// rodada), ganha +25 se a equipe marcar antes da rival e perde 25 a cada
/// erro da própria equipe (mínimo de 25): chutar no escuro em turma
/// desvaloriza a pergunta, então vale pensar antes de apertar. Quem marca
/// leva os pontos também no placar pessoal. O anfitrião avança as rodadas
/// e pode encerrar a pergunta ou começar outra partida no fim.
class QuizEmEquipeAdapter extends GameAdapter {
  QuizEmEquipeAdapter({
    Random? random,
    this.questionTime = const Duration(seconds: 20),
    DateTime Function()? clock,
    this.useTimer = true,
  }) : _random = random ?? Random.secure(),
       _clock = clock ?? DateTime.now;

  final Random _random;
  final DateTime Function() _clock;

  /// Tempo para responder cada pergunta.
  final Duration questionTime;

  /// Relógio interno que encerra a pergunta e avisa a sala a cada segundo.
  /// Desligável em testes, que avançam o [clock] manualmente.
  final bool useTimer;

  static const int totalRounds = 8;
  static const int firstTeamBonus = 25;
  static const int wrongAnswerPenalty = 25;
  static const int minimumRoundValue = 25;

  final List<String> _players = [];
  final Map<String, String> _names = {};
  final Map<String, int> _answers = {};
  final Set<int> _scoredTeams = {};
  final Map<String, int> _personalScores = {};
  final List<int> _teamScores = [0, 0];
  final List<int> _wrongByTeam = [0, 0];
  final List<int> _roundPointsByTeam = [0, 0];
  List<QuizDeckEntry> _deck = [];
  String? _hostId;
  String? _scorerId;
  int _round = 0;
  String _phase = 'answering';
  DateTime? _deadline;
  Timer? _timer;
  int _lastSeconds = -1;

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
  QuizDeckEntry get _current => _deck[_round];

  int get _secondsLeft {
    final deadline = _deadline;
    if (_phase != 'answering' || deadline == null) return 0;
    final remaining = deadline.difference(_clock()).inMilliseconds;
    if (remaining <= 0) return 0;
    return (remaining / 1000).ceil();
  }

  /// Quanto a equipe ganha se acertar agora.
  int _valueFor(int team) {
    final base = _current.question.basePoints;
    final discounted = base - wrongAnswerPenalty * _wrongByTeam[team];
    final value = discounted < minimumRoundValue
        ? minimumRoundValue
        : discounted;
    final rivalScored = _scoredTeams.contains(1 - team);
    return value + (rivalScored ? 0 : firstTeamBonus);
  }

  List<String> get _winnerNames {
    if (_teamScores[0] == _teamScores[1]) {
      return [_teamName(0), _teamName(1)];
    }
    return [_teamName(_teamScores[0] > _teamScores[1] ? 0 : 1)];
  }

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(
        players.length,
        'players',
        'O quiz aceita de 2 a 12 jogadores.',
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
    _resetMatch();
  }

  void _resetMatch() {
    _deck = buildQuizDeck(count: totalRounds, random: _random);
    _personalScores
      ..clear()
      ..addEntries(_players.map((id) => MapEntry(id, 0)));
    _teamScores[0] = 0;
    _teamScores[1] = 0;
    _round = 0;
    _beginRound();
  }

  void _beginRound() {
    _answers.clear();
    _scoredTeams.clear();
    _wrongByTeam[0] = 0;
    _wrongByTeam[1] = 0;
    _roundPointsByTeam[0] = 0;
    _roundPointsByTeam[1] = 0;
    _scorerId = null;
    _phase = 'answering';
    _deadline = _clock().add(questionTime);
    _lastSeconds = _secondsLeft;
    _timer?.cancel();
    if (useTimer) {
      _timer = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _onTick(),
      );
    }
  }

  void _onTick() {
    if (_phase != 'answering') {
      _timer?.cancel();
      _timer = null;
      return;
    }
    if (_checkTimeout()) {
      onStateChanged?.call();
      return;
    }
    final seconds = _secondsLeft;
    if (seconds != _lastSeconds) {
      _lastSeconds = seconds;
      onStateChanged?.call();
    }
  }

  bool _checkTimeout() {
    final deadline = _deadline;
    if (_phase != 'answering' || deadline == null) return false;
    if (_clock().isBefore(deadline)) return false;
    _reveal();
    return true;
  }

  void _reveal() {
    _phase = 'reveal';
    _timer?.cancel();
    _timer = null;
  }

  bool get _allDone => _players.every(
    (id) => _scoredTeams.contains(_teamOf(id)) || _answers.containsKey(id),
  );

  @override
  Map<String, Object?> viewFor(String playerId) {
    _checkTimeout();
    if (!_players.contains(playerId) || _deck.isEmpty) {
      return {'gameId': gameId, 'phase': 'unavailable'};
    }
    final question = _current.question;
    final reveal = _phase == 'reveal' || _phase == 'finished';
    final team = _teamOf(playerId);
    final winners = isFinished ? _winnerNames : const <String>[];
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round + 1,
      'totalRounds': totalRounds,
      'category': _current.category,
      'difficulty': question.difficulty,
      'basePoints': question.basePoints,
      'prompt': question.prompt,
      'options': question.options,
      'secondsLeft': _secondsLeft,
      'questionSeconds': questionTime.inSeconds,
      'team': _teamName(team),
      'teamIndex': team,
      'sunMembers': [
        for (final id in _players)
          if (_teamOf(id) == 0) _names[id],
      ],
      'moonMembers': [
        for (final id in _players)
          if (_teamOf(id) == 1) _names[id],
      ],
      'hasAnswered': _answers.containsKey(playerId),
      'myAnswer': _answers[playerId],
      'canAnswer':
          _phase == 'answering' &&
          !_answers.containsKey(playerId) &&
          !_scoredTeams.contains(team),
      'myTeamValue': _phase == 'answering' && !_scoredTeams.contains(team)
          ? _valueFor(team)
          : null,
      'myTeamWrongCount': _wrongByTeam[team],
      'answeredCount': _answers.length,
      'playerCount': _players.length,
      'sunScore': _teamScores[0],
      'moonScore': _teamScores[1],
      'sunRoundPoints': reveal ? _roundPointsByTeam[0] : null,
      'moonRoundPoints': reveal ? _roundPointsByTeam[1] : null,
      'personalScore': _personalScores[playerId] ?? 0,
      'scoredTeams': _scoredTeams.toList(),
      'scorerName': reveal && _scorerId != null ? _names[_scorerId] : null,
      'correctAnswer': reveal ? question.answer : null,
      'explanation': reveal ? question.fact : null,
      'answers': reveal
          ? [
              for (final id in _players)
                if (_answers.containsKey(id))
                  {
                    'name': _names[id],
                    'team': _teamName(_teamOf(id)),
                    'choice': _answers[id],
                    'correct': _answers[id] == question.answer,
                  },
            ]
          : const [],
      'canContinue': _phase == 'reveal' && playerId == _hostId,
      'canForceReveal': _phase == 'answering' && playerId == _hostId,
      'canPlayAgain': isFinished && playerId == _hostId,
      'winners': winners,
      'isTie': winners.length > 1,
      'isHost': playerId == _hostId,
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.contains(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'responder':
        if (_checkTimeout()) return 'O tempo desta pergunta acabou.';
        if (_phase != 'answering') return 'A pergunta já foi encerrada.';
        final team = _teamOf(playerId);
        if (_scoredTeams.contains(team)) {
          return 'Sua equipe já garantiu os pontos desta pergunta.';
        }
        if (_answers.containsKey(playerId)) {
          return 'Você já respondeu esta pergunta.';
        }
        final choice = action['choice'];
        final question = _current.question;
        if (choice is! int || choice < 0 || choice >= question.options.length) {
          return 'Escolha uma das alternativas.';
        }
        _answers[playerId] = choice;
        if (choice == question.answer) {
          final points = _valueFor(team);
          _scoredTeams.add(team);
          _roundPointsByTeam[team] = points;
          _teamScores[team] += points;
          _personalScores[playerId] = (_personalScores[playerId] ?? 0) + points;
          _scorerId ??= playerId;
        } else {
          _wrongByTeam[team]++;
        }
        if (_allDone) _reveal();
        return null;
      case 'encerrar_pergunta':
        if (playerId != _hostId) {
          return 'Somente o anfitrião pode encerrar a pergunta.';
        }
        if (_phase != 'answering') return 'A pergunta já foi encerrada.';
        _reveal();
        return null;
      case 'continuar':
        if (playerId != _hostId) {
          return 'Somente o anfitrião libera a próxima pergunta.';
        }
        if (_phase != 'reveal') {
          return 'A revelação ainda não está disponível.';
        }
        if (_round + 1 >= totalRounds) {
          _phase = 'finished';
        } else {
          _round++;
          _beginRound();
        }
        return null;
      case 'jogar_de_novo':
        if (playerId != _hostId) return 'Só o anfitrião pode reiniciar.';
        if (!isFinished) return 'O quiz ainda está em andamento.';
        _resetMatch();
        return null;
      default:
        return 'Ação desconhecida.';
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    onStateChanged = null;
  }
}

/// Mímica de celular: só o ator vê a palavra; todos os demais tentam
/// adivinhar em 60 segundos. Acerto rápido vale mais para quem adivinha
/// e o ator só pontua quando o grupo acerta — mimar de forma obscura
/// nunca rende mais do que fazer o grupo descobrir.
class MimicaRelampagoAdapter extends GameAdapter {
  MimicaRelampagoAdapter({Random? random, DateTime Function()? clock})
    : _random = random ?? Random.secure(),
      _clock = clock ?? DateTime.now;

  /// Tempo da fase de palpites, igual em todos os celulares.
  static const int guessingSeconds = 60;

  /// Acertar dentro desta janela inicial vale o bônus de velocidade.
  static const int fastGuessSeconds = 20;
  static const int fastGuessPoints = 3;
  static const int guessPoints = 2;
  static const int actorPoints = 2;

  /// Com pouca gente, cada palpiteiro tem uma tentativa a mais; com a
  /// turma cheia, duas tentativas por pessoa já encerram a rodada rápido.
  static int attemptsFor(int playerCount) => playerCount <= 3 ? 3 : 2;

  /// Duas voltas completas com até 6 pessoas (todo mundo atua duas vezes);
  /// acima disso, uma volta para a partida não se arrastar.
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
  RelampagoCard get _card => _deck[_deckIndex];
  int get _totalRounds => totalRoundsFor(_players.length);
  int get _attemptsPerPlayer => attemptsFor(_players.length);

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(
        players.length,
        'players',
        'A mímica aceita de 2 a 12 jogadores.',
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
    _deck = shuffledRelampagoDeck(mimicaBank, _random);
    _scores
      ..clear()
      ..addEntries(_players.map((id) => MapEntry(id, 0)));
    _guesses.clear();
    _continued.clear();
    _deadline = null;
    _guessingStartedAt = null;
    _winnerId = null;
    _round = 0;
    _deckIndex = 0;
    _swapped = false;
    _timedOut = false;
    _gaveUp = false;
    _winnerPoints = 0;
    _phase = 'acting';
  }

  bool get _allGuessersExhausted => _players
      .where((id) => id != _actorId)
      .every((id) => (_guesses[id]?.length ?? 0) >= _attemptsPerPlayer);

  int? get _secondsLeft {
    final deadline = _deadline;
    if (_phase != 'guessing' || deadline == null) return null;
    final left = deadline.difference(_clock()).inMilliseconds;
    return left <= 0 ? 0 : (left / 1000).ceil();
  }

  /// Encerra a rodada se o relógio estourou. Chamado pelo timer da sala
  /// e, como rede de segurança, ao ler/agir (reconexão, testes).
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
    // O relógio de retransmissão só existe na sala de verdade (quando o
    // servidor ligou onStateChanged); sem ele, o vencimento é preguiçoso.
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
    final actor = playerId == _actorId;
    final reveal = _phase == 'reveal' || _phase == 'finished';
    final myGuesses = _guesses[playerId] ?? const <String>[];
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round + 1,
      'totalRounds': _totalRounds,
      'actorName': _names[_actorId],
      'isActor': actor,
      'category': _card.category,
      'level': _card.levelLabel,
      'word': (actor || reveal) ? _card.word : null,
      'tip': actor && _phase == 'acting' ? _card.performerTip : null,
      'myAttempts': myGuesses.length,
      'attemptsPerPlayer': _attemptsPerPlayer,
      'canStart': actor && _phase == 'acting',
      'canSwap': actor && _phase == 'acting' && !_swapped,
      'canGiveUp': _phase == 'guessing' && (actor || playerId == _hostId),
      'canGuess':
          !actor &&
          _phase == 'guessing' &&
          myGuesses.length < _attemptsPerPlayer,
      'myGuesses': List<String>.from(myGuesses),
      'myLastFeedback': !actor && myGuesses.isNotEmpty && _phase == 'guessing'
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
      'actorPoints': _winnerId == null ? 0 : actorPoints,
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
    _guesses.clear();
    _continued.clear();
    _winnerId = null;
    _swapped = false;
    _timedOut = false;
    _gaveUp = false;
    _winnerPoints = 0;
    _phase = 'acting';
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.contains(playerId)) return 'Você não está nesta partida.';
    _expireIfNeeded();
    switch (action['kind']) {
      case 'trocar_carta':
        if (_phase != 'acting' || playerId != _actorId) {
          return 'Só quem recebeu a palavra pode trocar a carta.';
        }
        if (_swapped) return 'Você já trocou a carta nesta rodada.';
        _swapped = true;
        _deckIndex++;
        return null;
      case 'iniciar_mimica':
        if (_phase != 'acting' || playerId != _actorId) {
          return 'Só quem recebeu a palavra pode começar a mímica.';
        }
        _phase = 'guessing';
        _startClock();
        return null;
      case 'desistir':
        if (_phase != 'guessing') return 'A rodada não está em andamento.';
        if (playerId != _actorId && playerId != _hostId) {
          return 'Só o ator ou o anfitrião podem encerrar a rodada.';
        }
        _gaveUp = true;
        _finishRound();
        return null;
      case 'chute':
        if (_phase != 'guessing' || playerId == _actorId) {
          return 'A fase de palpites não está aberta para você.';
        }
        final attempts = _guesses.putIfAbsent(playerId, () => <String>[]);
        if (attempts.length >= _attemptsPerPlayer) {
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
          _scores[_actorId] = (_scores[_actorId] ?? 0) + actorPoints;
          _finishRound();
        } else if (_allGuessersExhausted) {
          // Ninguém acertou: ninguém pontua. O ator ganha fazendo o grupo
          // descobrir, nunca escondendo a resposta.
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

/// Stop/Adedonha em sala. A primeira pessoa que completa as cinco
/// categorias com respostas válidas aperta STOP e encerra a rodada de
/// todos os aparelhos; os rascunhos dos demais valem como estão.
///
/// Regras de justiça:
/// - só pode gritar STOP quem preencheu tudo começando com a letra
///   sorteada (nada de congelar a turma com respostas inválidas);
/// - resposta única vale 10, repetida vale 5, vazia ou fora da letra
///   vale 0 — acentos, espaços e pontuação não diferenciam respostas;
/// - a letra não se repete na mesma partida e as categorias giram a
///   cada rodada, começando pelo conjunto clássico;
/// - se alguém desconectar, o anfitrião pode encerrar a rodada ou
///   avançar a revelação para a partida nunca travar.
class StopDaTurmaAdapter extends GameAdapter {
  StopDaTurmaAdapter({Random? random}) : _random = random ?? Random.secure();

  static const int totalRounds = 5;
  static const int uniquePoints = 10;
  static const int repeatedPoints = 5;

  /// Conjunto clássico da primeira rodada (também é o padrão público).
  static const List<String> categories = [
    'Nome',
    'Cidade',
    'Animal',
    'Comida',
    'Objeto',
  ];

  /// Conjuntos que giram nas rodadas seguintes: sempre cinco categorias
  /// respondíveis com qualquer letra sorteável, misturando clássicos e
  /// categorias de festa.
  static const List<List<String>> categorySets = [
    categories,
    ['Nome', 'País', 'Profissão', 'Fruta', 'Objeto'],
    ['Cidade', 'Animal', 'Cor', 'Comida', 'Filme ou série'],
    ['Nome', 'Animal', 'Esporte', 'Objeto', 'Parte do corpo'],
    ['País', 'Cidade', 'Comida', 'Profissão', 'Marca famosa'],
  ];

  /// Letras jogáveis em português: fora K, Q, W, X, Y e Z, que travam
  /// categorias inteiras e transformam a rodada em loteria.
  static const String _letters = 'ABCDEFGHIJLMNOPRSTUV';

  final Random _random;
  final List<String> _players = [];
  final Map<String, String> _names = {};
  final Map<String, int> _scores = {};
  final Map<String, Map<String, String>> _submissions = {};
  final Map<String, Map<String, String>> _drafts = {};
  final Map<String, Map<String, int>> _roundPoints = {};
  final Set<String> _continued = {};
  final Set<String> _usedLetters = {};
  String? _hostId;
  String? _stopperId;
  int _round = 0;
  String _letter = 'A';
  String _phase = 'writing';

  List<String> get _categories => categorySets[_round % categorySets.length];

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
      throw ArgumentError.value(
        players.length,
        'players',
        'Stop aceita de 2 a 12 jogadores.',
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
    _scores
      ..clear()
      ..addEntries(_players.map((id) => MapEntry(id, 0)));
    _round = 0;
    _usedLetters.clear();
    _letter = _drawLetter();
    _beginRound();
  }

  void _beginRound() {
    _submissions.clear();
    _roundPoints.clear();
    _drafts
      ..clear()
      ..addEntries(_players.map((id) => MapEntry(id, _emptyAnswers())));
    _continued.clear();
    _stopperId = null;
    _phase = 'writing';
  }

  Map<String, String> _emptyAnswers() => {
    for (final category in _categories) category: '',
  };

  String _drawLetter() {
    final pool = _letters
        .split('')
        .where((letter) => !_usedLetters.contains(letter))
        .toList();
    final letter = pool[_random.nextInt(pool.length)];
    _usedLetters.add(letter);
    return letter;
  }

  Map<String, String> _cleanAnswers(Object? value) {
    final source = value is Map ? value : const {};
    return {
      for (final category in _categories)
        category: _limitAnswer(source[category]),
    };
  }

  String _limitAnswer(Object? value) {
    final text = value is String
        ? value.trim().replaceAll(RegExp(r'\s+'), ' ')
        : '';
    return text.length > 30 ? text.substring(0, 30).trim() : text;
  }

  /// Forma comparável da resposta: sem acento, caixa, espaço nem
  /// pontuação. "Ana Maria", "anamaria" e "Ána-Maria" são a mesma
  /// resposta para fins de repetição.
  String _normalise(String value) => value
      .toLowerCase()
      .replaceAll(RegExp('[áàãâä]'), 'a')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[íìîï]'), 'i')
      .replaceAll(RegExp('[óòôõö]'), 'o')
      .replaceAll(RegExp('[úùûü]'), 'u')
      .replaceAll('ç', 'c')
      .replaceAll('ñ', 'n')
      .replaceAll(RegExp(r'[^a-z0-9]'), '');

  /// Válida = começa com a letra sorteada e tem pelo menos duas letras
  /// (uma letra solta não é resposta e não libera o STOP).
  bool _valid(String value) {
    final normalised = _normalise(value);
    return normalised.length >= 2 &&
        normalised.startsWith(_letter.toLowerCase());
  }

  bool _complete(Map<String, String> answers) =>
      _categories.every((category) => _valid(answers[category] ?? ''));

  void _closeRound(String? stopperId) {
    _submissions
      ..clear()
      ..addEntries(
        _players.map(
          (id) => MapEntry(
            id,
            Map<String, String>.from(_drafts[id] ?? _emptyAnswers()),
          ),
        ),
      );
    _stopperId = stopperId;
    _scoreRound();
    _phase = 'reveal';
  }

  void _scoreRound() {
    _roundPoints
      ..clear()
      ..addEntries(
        _players.map(
          (id) =>
              MapEntry(id, {for (final category in _categories) category: 0}),
        ),
      );
    for (final category in _categories) {
      final entries = <String, List<String>>{};
      for (final id in _players) {
        final value = _submissions[id]?[category] ?? '';
        if (_valid(value)) {
          entries.putIfAbsent(_normalise(value), () => []).add(id);
        }
      }
      for (final entry in entries.entries) {
        final points = entry.value.length > 1 ? repeatedPoints : uniquePoints;
        for (final id in entry.value) {
          _roundPoints[id]![category] = points;
          _scores[id] = (_scores[id] ?? 0) + points;
        }
      }
    }
  }

  void _advance() {
    if (_round + 1 >= totalRounds) {
      _phase = 'finished';
    } else {
      _round++;
      _letter = _drawLetter();
      _beginRound();
    }
  }

  List<String> get _winnerNames {
    if (_phase != 'finished' || _players.isEmpty) return const [];
    final best = _players.map((id) => _scores[id] ?? 0).reduce(max);
    return [
      for (final id in _players)
        if ((_scores[id] ?? 0) == best) _names[id] ?? 'Jogador',
    ];
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_players.contains(playerId)) {
      return {'gameId': gameId, 'phase': 'unavailable'};
    }
    final reveal = _phase == 'reveal' || _phase == 'finished';
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round + 1,
      'totalRounds': totalRounds,
      'letter': _letter,
      'categories': _categories,
      'myAnswers': _drafts[playerId] ?? _emptyAnswers(),
      'hasStopped': _stopperId == playerId,
      'stopperName': _stopperId == null ? null : _names[_stopperId],
      // Pressão sem vazar respostas: quantos já completaram a folha.
      'readyCount': _players
          .where((id) => _complete(_drafts[id] ?? const {}))
          .length,
      'continuedCount': _continued.length,
      'playerCount': _players.length,
      'uniquePoints': uniquePoints,
      'repeatedPoints': repeatedPoints,
      'submissions': reveal
          ? [
              for (final id in _players)
                {
                  'name': _names[id],
                  'answers': _submissions[id] ?? _emptyAnswers(),
                  'points':
                      _roundPoints[id] ??
                      {for (final item in _categories) item: 0},
                  'roundScore': (_roundPoints[id] ?? const {}).values.fold<int>(
                    0,
                    (sum, item) => sum + item,
                  ),
                  'score': _scores[id] ?? 0,
                  'isStopper': id == _stopperId,
                },
            ]
          : const [],
      'scores': [
        for (final id in _players)
          {'name': _names[id], 'score': _scores[id] ?? 0},
      ],
      'winners': _winnerNames,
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
        _drafts[playerId] = _cleanAnswers(action['answers']);
        return null;
      case 'parar':
        if (_phase != 'writing') return 'Esta rodada já foi encerrada.';
        final answers = _cleanAnswers(action['answers'] ?? _drafts[playerId]);
        if (_categories.any((category) => answers[category]!.isEmpty)) {
          return 'Preencha todas as categorias antes de apertar STOP.';
        }
        if (!_complete(answers)) {
          return 'Para gritar STOP, todas as respostas precisam começar com a letra $_letter.';
        }
        _drafts[playerId] = answers;
        _closeRound(playerId);
        return null;
      case 'encerrar':
        // Saída do anfitrião quando a rodada trava (alguém saiu ou
        // ninguém completa): vale o rascunho de cada um, sem STOP.
        if (playerId != _hostId) {
          return 'Só o anfitrião pode encerrar a rodada.';
        }
        if (_phase != 'writing') return 'Esta rodada já foi encerrada.';
        _closeRound(null);
        return null;
      case 'continuar':
        if (_phase != 'reveal') return 'A rodada ainda não terminou.';
        if (!_continued.add(playerId)) {
          return 'Você já confirmou que deseja continuar.';
        }
        if (_continued.length == _players.length) _advance();
        return null;
      case 'avancar':
        // Anfitrião destrava a revelação se alguém desconectou.
        if (playerId != _hostId) return 'Só o anfitrião pode avançar a rodada.';
        if (_phase != 'reveal') return 'A rodada ainda não terminou.';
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
