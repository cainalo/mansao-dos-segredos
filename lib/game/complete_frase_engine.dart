/// Motor puro do jogo **Complete a frase**.
///
/// Cada rodada mostra uma frase incompleta engraçada; todos escrevem a
/// continuação no próprio celular dentro do tempo, as respostas aparecem
/// embaralhadas e anônimas, e cada um vota na mais engraçada (sem votar
/// na própria). Pontos: 100 por voto recebido e bônus de 50 para a(s)
/// resposta(s) mais votada(s) da rodada, com empates dividindo o bônus
/// (todas as empatadas ganham). Na **rodada final** (partidas com mais
/// de uma rodada) os pontos valem o dobro, para a virada ser possível
/// até o fim. Quem não responde a tempo é substituído pelo **Robô da
/// Mansão**, que entra na votação como qualquer jogador — mas, para não
/// levar vantagem quando vários jogadores faltam, só a resposta do robô
/// mais votada da rodada soma pontos no placar dele.
///
/// O motor não conhece rede nem relógio do sistema: quem chama passa o
/// instante atual (`now`) nas ações e em [tick], o que deixa os testes
/// determinísticos. A visão de cada jogador ([viewFor]) nunca vaza os
/// autores durante a votação.
library;

import 'dart:math';

import '../data/complete_frase_phrases.dart';

enum FrasePhase { escrita, votacao, resultados, fim }

/// Configuração da partida, escolhida pelo anfitrião.
class FraseConfig {
  const FraseConfig({
    this.rounds = 5,
    this.writeSeconds = 60,
    this.voteSeconds = 30,
    this.resultsSeconds = 15,
  });

  final int rounds;
  final int writeSeconds;
  final int voteSeconds;

  /// Tempo da tela de resultados antes de avançar sozinha.
  final int resultsSeconds;

  /// Versão segura da configuração: valores fora do razoável (vindos de
  /// JSON antigo ou de uma tela nova) são presos a limites jogáveis em
  /// vez de quebrarem a partida. Tempos zerados continuam permitidos
  /// (fase encerra na hora), mas nunca negativos.
  FraseConfig sanitized() => FraseConfig(
    rounds: rounds.clamp(1, 20),
    writeSeconds: writeSeconds.clamp(0, 300),
    voteSeconds: voteSeconds.clamp(0, 300),
    resultsSeconds: resultsSeconds.clamp(0, 180),
  );

  Map<String, Object?> toJson() => {
    'rounds': rounds,
    'writeSeconds': writeSeconds,
    'voteSeconds': voteSeconds,
    'resultsSeconds': resultsSeconds,
  };

  factory FraseConfig.fromJson(Map<String, Object?> json) => FraseConfig(
    rounds: json['rounds'] as int? ?? 5,
    writeSeconds: json['writeSeconds'] as int? ?? 60,
    voteSeconds: json['voteSeconds'] as int? ?? 30,
    resultsSeconds: json['resultsSeconds'] as int? ?? 15,
  );
}

class FrasePlayer {
  FrasePlayer({required this.id, required this.name, this.score = 0});

  final String id;
  final String name;
  int score;
}

/// Uma resposta da rodada atual.
class FraseAnswer {
  FraseAnswer({required this.id, required this.authorId, required this.text});

  final String id;

  /// Id do jogador, ou [CompleteFraseGame.robotId] para o Robô da Mansão.
  final String authorId;
  final String text;

  /// Ids de quem votou nesta resposta.
  final Set<String> votes = {};

  /// Pontos ganhos nesta rodada (preenchido ao entrar nos resultados).
  int pointsEarned = 0;

  /// Só para respostas do robô: `true` se foi a resposta dele que somou
  /// pontos na rodada (a mais votada entre as do robô). As demais ficam
  /// com [pointsEarned] zerado mesmo recebendo votos.
  bool scoredForRobot = false;

  bool get isRobot => authorId == CompleteFraseGame.robotId;
}

class CompleteFraseGame {
  CompleteFraseGame({
    required List<({String id, String name})> players,
    required this.hostId,
    FraseConfig config = const FraseConfig(),
    Random? random,
    List<FrasePrompt>? prompts,
    List<String>? robotAnswers,
  }) : config = config.sanitized(),
       _random = random ?? Random(),
       _prompts = prompts ?? frasePrompts,
       _robotAnswers = robotAnswers ?? roboRespostas,
       players = [
         for (final p in players) FrasePlayer(id: p.id, name: p.name),
       ] {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError(
        'Complete a frase precisa de $minPlayers a $maxPlayers jogadores.',
      );
    }
  }

  static const int minPlayers = 3;
  static const int maxPlayers = 12;
  static const String robotId = 'robo';
  static const String robotName = 'Robô da Mansão';
  static const int pointsPerVote = 100;
  static const int winnerBonus = 50;
  static const int maxAnswerLength = 90;

  final String hostId;
  final FraseConfig config;
  final List<FrasePlayer> players;
  final Random _random;
  final List<FrasePrompt> _prompts;
  final List<String> _robotAnswers;

  FrasePhase phase = FrasePhase.escrita;

  /// Rodada atual, começando em 1.
  int round = 1;

  int robotScore = 0;

  FrasePrompt? _currentPrompt;
  DateTime? _deadline;

  /// Baralho de frases embaralhado (índices), sem repetição na partida.
  List<int> _deck = [];
  int _deckIndex = 0;

  /// Respostas de robô embaralhadas, sem repetição enquanto der.
  List<int> _robotDeck = [];
  int _robotDeckIndex = 0;

  /// Respostas enviadas na fase de escrita, por jogador.
  final Map<String, String> _submitted = {};

  /// Respostas da rodada em ordem embaralhada (a partir da votação).
  List<FraseAnswer> _answers = [];

  bool _started = false;

  FrasePrompt get currentPrompt => _currentPrompt!;
  bool get isFinished => phase == FrasePhase.fim;

  /// Rodada final de uma partida com mais de uma rodada: pontos em dobro.
  bool get isFinalRound => config.rounds > 1 && round >= config.rounds;

  /// Multiplicador de pontos da rodada atual (2 na final, 1 nas demais).
  int get pointsMultiplier => isFinalRound ? 2 : 1;

  /// Tempo real de votação: turmas grandes têm mais respostas para ler,
  /// então ganham 2s extras por jogador acima de 6.
  int get voteDurationSeconds =>
      config.voteSeconds + (players.length > 6 ? (players.length - 6) * 2 : 0);

  /// Tempo real dos resultados: 2s extras por jogador acima de 4 (até
  /// +16s), para dar tempo de ler autores e votos antes de avançar.
  int get resultsDurationSeconds =>
      config.resultsSeconds +
      (players.length > 4 ? min(16, (players.length - 4) * 2) : 0);

  FrasePlayer? playerById(String id) {
    for (final player in players) {
      if (player.id == id) return player;
    }
    return null;
  }

  String authorName(String authorId) =>
      authorId == robotId ? robotName : (playerById(authorId)?.name ?? '?');

  /// Começa a partida (rodada 1, fase de escrita).
  void start(DateTime now) {
    _started = true;
    round = 1;
    robotScore = 0;
    for (final player in players) {
      player.score = 0;
    }
    _deck = List.generate(_prompts.length, (i) => i)..shuffle(_random);
    _deckIndex = 0;
    _robotDeck = List.generate(_robotAnswers.length, (i) => i)
      ..shuffle(_random);
    _robotDeckIndex = 0;
    _beginWriting(now);
  }

  /// Jogar de novo na mesma sala: zera placar e sorteia frases novas.
  void restart(DateTime now) => start(now);

  void _beginWriting(DateTime now) {
    phase = FrasePhase.escrita;
    _submitted.clear();
    _answers = [];
    if (_deckIndex >= _deck.length) {
      // Acabou o baralho (partida longa): reembaralha evitando repetir a
      // última frase logo de cara.
      final last = _deck.isEmpty ? -1 : _deck.last;
      _deck = List.generate(_prompts.length, (i) => i)..shuffle(_random);
      if (_deck.length > 1 && _deck.first == last) {
        final tmp = _deck[0];
        _deck[0] = _deck[1];
        _deck[1] = tmp;
      }
      _deckIndex = 0;
    }
    _currentPrompt = _prompts[_deck[_deckIndex++]];
    _deadline = now.add(Duration(seconds: config.writeSeconds));
  }

  String _nextRobotAnswer() {
    if (_robotDeckIndex >= _robotDeck.length) {
      _robotDeck = List.generate(_robotAnswers.length, (i) => i)
        ..shuffle(_random);
      _robotDeckIndex = 0;
    }
    return _robotAnswers[_robotDeck[_robotDeckIndex++]];
  }

  void _beginVoting(DateTime now) {
    // Quem não respondeu é substituído pelo Robô da Mansão.
    final answers = <FraseAnswer>[];
    for (final player in players) {
      final text = _submitted[player.id];
      if (text != null) {
        answers.add(FraseAnswer(id: '', authorId: player.id, text: text));
      } else {
        answers.add(
          FraseAnswer(id: '', authorId: robotId, text: _nextRobotAnswer()),
        );
      }
    }
    answers.shuffle(_random);
    // Ids só depois de embaralhar, para não denunciarem a ordem de envio.
    _answers = [
      for (var i = 0; i < answers.length; i++)
        FraseAnswer(
          id: 'r${round}a$i',
          authorId: answers[i].authorId,
          text: answers[i].text,
        ),
    ];
    phase = FrasePhase.votacao;
    _deadline = now.add(Duration(seconds: voteDurationSeconds));
  }

  void _beginResults(DateTime now) {
    var maxVotes = 0;
    var bestRobotVotes = 0;
    for (final answer in _answers) {
      if (answer.votes.length > maxVotes) maxVotes = answer.votes.length;
      if (answer.isRobot && answer.votes.length > bestRobotVotes) {
        bestRobotVotes = answer.votes.length;
      }
    }
    final multiplier = pointsMultiplier;
    var robotAlreadyScored = false;
    for (final answer in _answers) {
      var points = answer.votes.length * pointsPerVote;
      if (maxVotes > 0 && answer.votes.length == maxVotes) {
        points += winnerBonus;
      }
      points *= multiplier;
      if (answer.isRobot) {
        // O robô pode ter várias respostas na rodada (uma por jogador
        // ausente), mas só a mais votada soma no placar dele — senão ele
        // ganharia vantagem justamente quando a turma falta.
        if (!robotAlreadyScored &&
            bestRobotVotes > 0 &&
            answer.votes.length == bestRobotVotes) {
          answer.pointsEarned = points;
          answer.scoredForRobot = true;
          robotScore += points;
          robotAlreadyScored = true;
        } else {
          answer.pointsEarned = 0;
          answer.scoredForRobot = false;
        }
      } else {
        answer.pointsEarned = points;
        playerById(answer.authorId)?.score += points;
      }
    }
    phase = FrasePhase.resultados;
    _deadline = now.add(Duration(seconds: resultsDurationSeconds));
  }

  void _advanceFromResults(DateTime now) {
    if (round >= config.rounds) {
      phase = FrasePhase.fim;
      _deadline = null;
    } else {
      round++;
      _beginWriting(now);
    }
  }

  /// Segundos restantes da fase atual (0 se não há cronômetro).
  int secondsLeft(DateTime now) {
    final deadline = _deadline;
    if (deadline == null || phase == FrasePhase.fim) return 0;
    final millis = deadline.difference(now).inMilliseconds;
    if (millis <= 0) return 0;
    return (millis / 1000).ceil();
  }

  bool get _allSubmitted => _submitted.length >= players.length;

  bool get _allVoted {
    final voted = <String>{};
    for (final answer in _answers) {
      voted.addAll(answer.votes);
    }
    return voted.length >= players.length;
  }

  /// Avança o relógio: encerra fases por tempo ou por todo mundo ter
  /// agido. Retorna `true` se algo mudou (fase nova).
  bool tick(DateTime now) {
    if (!_started || phase == FrasePhase.fim) return false;
    final expired = _deadline != null && !now.isBefore(_deadline!);
    switch (phase) {
      case FrasePhase.escrita:
        if (_allSubmitted || expired) {
          _beginVoting(now);
          return true;
        }
      case FrasePhase.votacao:
        if (_allVoted || expired) {
          _beginResults(now);
          return true;
        }
      case FrasePhase.resultados:
        if (expired) {
          _advanceFromResults(now);
          return true;
        }
      case FrasePhase.fim:
        break;
    }
    return false;
  }

  /// Envia (ou troca) a resposta do jogador na fase de escrita.
  /// Retorna erro legível ou `null` se ok.
  String? submitAnswer(String playerId, String text, DateTime now) {
    if (phase != FrasePhase.escrita) {
      return 'A fase de escrita já acabou.';
    }
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    // Normaliza para o cartaz ficar limpo: espaços/quebras repetidos
    // viram um espaço só e reticências digitadas no começo somem (a
    // frase já termina com elas).
    final trimmed = text
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceFirst(RegExp(r'^[.…]+\s*'), '')
        .trim();
    if (trimmed.isEmpty) return 'Escreva uma continuação antes de enviar.';
    if (trimmed.length > maxAnswerLength) {
      return 'Resposta muito longa (máximo de $maxAnswerLength caracteres).';
    }
    _submitted[playerId] = trimmed;
    tick(now);
    return null;
  }

  /// Vota numa resposta (pode trocar o voto até a fase acabar).
  /// Retorna erro legível ou `null` se ok.
  String? vote(String playerId, String answerId, DateTime now) {
    if (phase != FrasePhase.votacao) return 'A votação não está aberta.';
    if (playerById(playerId) == null) return 'Você não está nesta partida.';
    FraseAnswer? target;
    for (final answer in _answers) {
      if (answer.id == answerId) target = answer;
    }
    if (target == null) return 'Resposta não encontrada.';
    if (target.authorId == playerId) {
      return 'Não vale votar na própria resposta!';
    }
    for (final answer in _answers) {
      answer.votes.remove(playerId);
    }
    target.votes.add(playerId);
    tick(now);
    return null;
  }

  /// O anfitrião força o avanço de fase (útil se alguém desconectou).
  String? forceAdvance(String playerId, DateTime now) {
    if (playerId != hostId) return 'Só o anfitrião pode avançar a fase.';
    switch (phase) {
      case FrasePhase.escrita:
        _beginVoting(now);
      case FrasePhase.votacao:
        _beginResults(now);
      case FrasePhase.resultados:
        _advanceFromResults(now);
      case FrasePhase.fim:
        return 'A partida já terminou.';
    }
    return null;
  }

  /// Vencedores (pode empatar; o Robô pode vencer, para vergonha geral).
  /// Se ninguém pontuou, não há vencedor — a lista volta vazia.
  List<String> get winnerNames {
    var best = robotScore;
    for (final player in players) {
      if (player.score > best) best = player.score;
    }
    if (best <= 0) return const [];
    return [
      for (final player in players)
        if (player.score == best) player.name,
      if (robotScore == best && robotScore > 0) robotName,
    ];
  }

  List<Map<String, Object?>> _scoreboard(String playerId) {
    final entries = <Map<String, Object?>>[
      for (final player in players)
        {
          'id': player.id,
          'nome': player.name,
          'pontos': player.score,
          'souEu': player.id == playerId,
          'robo': false,
        },
      if (robotScore > 0)
        {
          'id': robotId,
          'nome': robotName,
          'pontos': robotScore,
          'souEu': false,
          'robo': true,
        },
    ];
    // Empates em ordem alfabética: placar igual em todos os celulares,
    // sem depender da ordem de entrada na sala.
    entries.sort((a, b) {
      final byPoints = (b['pontos'] as int).compareTo(a['pontos'] as int);
      if (byPoints != 0) return byPoints;
      return (a['nome'] as String).compareTo(b['nome'] as String);
    });
    return entries;
  }

  /// Visão serializável do jogo para um jogador, sem vazar segredos:
  /// na escrita ninguém vê a resposta dos outros; na votação as respostas
  /// são anônimas; autores só aparecem nos resultados.
  Map<String, Object?> viewFor(String playerId, DateTime now) {
    final votedIds = <String>{for (final answer in _answers) ...answer.votes};
    String? myVote;
    for (final answer in _answers) {
      if (answer.votes.contains(playerId)) myVote = answer.id;
    }
    final maxVotes = _answers.fold<int>(
      0,
      (best, a) => a.votes.length > best ? a.votes.length : best,
    );
    return {
      'gameId': 'complete-a-frase',
      'fase': phase.name,
      'rodada': round,
      'totalRodadas': config.rounds,
      'rodadaFinal': isFinalRound,
      'multiplicadorPontos': pointsMultiplier,
      'frase': _currentPrompt?.texto,
      'categoria': _currentPrompt?.categoria,
      'segundosRestantes': secondsLeft(now),
      'tempoDaFase': switch (phase) {
        FrasePhase.escrita => config.writeSeconds,
        FrasePhase.votacao => voteDurationSeconds,
        FrasePhase.resultados => resultsDurationSeconds,
        FrasePhase.fim => 0,
      },
      'souAnfitriao': playerId == hostId,
      'jogadores': [
        for (final player in players)
          {
            'id': player.id,
            'nome': player.name,
            'pontos': player.score,
            'souEu': player.id == playerId,
            'jaRespondeu': _submitted.containsKey(player.id),
            'jaVotou': votedIds.contains(player.id),
          },
      ],
      'minhaResposta': _submitted[playerId],
      'quantosResponderam': _submitted.length,
      'quantosVotaram': votedIds.length,
      'totalJogadores': players.length,
      if (phase == FrasePhase.votacao)
        'respostas': [
          for (final answer in _answers)
            {
              'id': answer.id,
              'texto': answer.text,
              'minha': answer.authorId == playerId,
            },
        ],
      'meuVoto': myVote,
      if (phase == FrasePhase.resultados || phase == FrasePhase.fim)
        'resultados': [
          for (final answer in _answers)
            {
              'id': answer.id,
              'texto': answer.text,
              'autor': authorName(answer.authorId),
              'autorId': answer.authorId,
              'robo': answer.isRobot,
              'roboPontuou': answer.scoredForRobot,
              'minha': answer.authorId == playerId,
              'votos': answer.votes.length,
              'pontos': answer.pointsEarned,
              'vencedora': maxVotes > 0 && answer.votes.length == maxVotes,
              'voteiNela': answer.votes.contains(playerId),
            },
        ],
      'placar': _scoreboard(playerId),
      if (phase == FrasePhase.fim) 'vencedores': winnerNames,
    };
  }

  /// Estado completo serializável (para salvar/retomar a partida).
  Map<String, Object?> toJson(DateTime now) => {
    'config': config.toJson(),
    'hostId': hostId,
    'phase': phase.name,
    'round': round,
    'robotScore': robotScore,
    'secondsLeft': secondsLeft(now),
    'players': [
      for (final p in players) {'id': p.id, 'name': p.name, 'score': p.score},
    ],
    'deck': _deck,
    'deckIndex': _deckIndex,
    'robotDeck': _robotDeck,
    'robotDeckIndex': _robotDeckIndex,
    'currentPrompt': _currentPrompt == null
        ? null
        : {
            'texto': _currentPrompt!.texto,
            'categoria': _currentPrompt!.categoria,
          },
    'submitted': _submitted,
    'answers': [
      for (final a in _answers)
        {
          'id': a.id,
          'authorId': a.authorId,
          'text': a.text,
          'votes': a.votes.toList(),
          'pointsEarned': a.pointsEarned,
          'scoredForRobot': a.scoredForRobot,
        },
    ],
  };

  factory CompleteFraseGame.fromJson(
    Map<String, Object?> json, {
    required DateTime now,
    Random? random,
  }) {
    final playersJson = (json['players'] as List).cast<Map>();
    final game = CompleteFraseGame(
      players: [
        for (final p in playersJson)
          (id: p['id'] as String, name: p['name'] as String),
      ],
      hostId: json['hostId'] as String,
      config: FraseConfig.fromJson(
        (json['config'] as Map).cast<String, Object?>(),
      ),
      random: random,
    );
    game._started = true;
    game.phase = FrasePhase.values.byName(json['phase'] as String);
    game.round = json['round'] as int;
    game.robotScore = json['robotScore'] as int? ?? 0;
    for (var i = 0; i < playersJson.length; i++) {
      game.players[i].score = playersJson[i]['score'] as int? ?? 0;
    }
    game._deck = (json['deck'] as List).cast<int>();
    game._deckIndex = json['deckIndex'] as int;
    game._robotDeck = (json['robotDeck'] as List).cast<int>();
    game._robotDeckIndex = json['robotDeckIndex'] as int;
    final prompt = json['currentPrompt'] as Map?;
    if (prompt != null) {
      game._currentPrompt = FrasePrompt(
        prompt['texto'] as String,
        prompt['categoria'] as String,
      );
    }
    game._submitted.addAll((json['submitted'] as Map).cast<String, String>());
    game._answers = [
      for (final a in (json['answers'] as List).cast<Map>())
        FraseAnswer(
            id: a['id'] as String,
            authorId: a['authorId'] as String,
            text: a['text'] as String,
          )
          ..votes.addAll((a['votes'] as List).cast<String>())
          ..pointsEarned = a['pointsEarned'] as int? ?? 0
          ..scoredForRobot = a['scoredForRobot'] as bool? ?? false,
    ];
    final left = json['secondsLeft'] as int? ?? 0;
    game._deadline = game.phase == FrasePhase.fim
        ? null
        : now.add(Duration(seconds: left));
    return game;
  }
}
