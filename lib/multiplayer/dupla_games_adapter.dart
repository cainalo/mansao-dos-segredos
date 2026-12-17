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

/// Jogo cooperativo: todos respondem sem ver a escolha dos outros.
/// A cada partida, [totalRounds] perguntas são sorteadas do banco (sem
/// repetição) e a ordem das opções também é embaralhada, para a posição
/// não virar dica. Quem combina com mais gente pontua mais: um par vale
/// 1 ponto para cada um, um trio vale 2, e assim por diante.
class SintoniaAdapter extends GameAdapter {
  SintoniaAdapter({Random? random}) : _random = random ?? Random();

  static const int totalRounds = 6;
  static const List<_SintoniaQuestion> _questions = [
    _SintoniaQuestion('Uma noite livre combina mais com...', [
      'Filme e cobertor',
      'Passeio sem destino',
      'Jogos e risadas',
      'Cozinhar algo novo',
    ]),
    _SintoniaQuestion('Para resolver um imprevisto, você prefere...', [
      'Planejar com calma',
      'Improvisar na hora',
      'Pedir uma opinião',
      'Transformar em piada',
    ]),
    _SintoniaQuestion('Qual presente surpreenderia mais?', [
      'Uma viagem',
      'Uma lembrança feita à mão',
      'Um jantar especial',
      'Algo que eu queria há tempos',
    ]),
    _SintoniaQuestion('Se pudessem viajar amanhã, escolheriam...', [
      'Praia e descanso',
      'Montanha e natureza',
      'Cidade movimentada',
      'Interior tranquilo',
    ]),
    _SintoniaQuestion('Num desafio em equipe, você seria quem...', [
      'Lidera a estratégia',
      'Anima o grupo',
      'Observa os detalhes',
      'Resolve os problemas',
    ]),
    _SintoniaQuestion('O melhor jeito de comemorar uma vitória é...', [
      'Fazer uma festa',
      'Comer algo gostoso',
      'Guardar uma foto',
      'Planejar a próxima aventura',
    ]),
    _SintoniaQuestion('Um sábado perfeito começa com...', [
      'Dormir até tarde',
      'Café da manhã caprichado',
      'Esporte ou caminhada',
      'Sair sem rumo',
    ]),
    _SintoniaQuestion('Na hora de escolher um filme, você vai de...', [
      'Comédia leve',
      'Suspense que prende',
      'Animação para relaxar',
      'Clássico que todo mundo cita',
    ]),
    _SintoniaQuestion('Qual superpoder seria mais útil no dia a dia?', [
      'Voar',
      'Ler pensamentos',
      'Parar o tempo',
      'Teleportar',
    ]),
    _SintoniaQuestion('Um lanche da tarde ideal é...', [
      'Pão de queijo',
      'Fruta gelada',
      'Bolo caseiro',
      'Sanduíche caprichado',
    ]),
    _SintoniaQuestion('Se ganhasse um dia a mais na semana, você...', [
      'Descansaria sem culpa',
      'Aprenderia algo novo',
      'Visitaria quem gosta',
      'Colocaria a vida em dia',
    ]),
    _SintoniaQuestion('Numa viagem longa de carro, seu papel é...', [
      'Dirigir',
      'Escolher a música',
      'Cuidar dos lanches',
      'Dormir no banco de trás',
    ]),
    _SintoniaQuestion('O que mais pesa na hora de escolher um restaurante?', [
      'Comida boa',
      'Preço justo',
      'Ambiente agradável',
      'Ficar perto',
    ]),
    _SintoniaQuestion('Qual estação combina mais com você?', [
      'Verão',
      'Outono',
      'Inverno',
      'Primavera',
    ]),
    _SintoniaQuestion('Para recarregar as energias, nada como...', [
      'Silêncio e um livro',
      'Música alta',
      'Natureza',
      'Boa conversa',
    ]),
    _SintoniaQuestion('Se pudesse morar em qualquer lugar, seria...', [
      'Perto do mar',
      'Numa cidade grande',
      'No campo',
      'Num bairro tranquilo',
    ]),
    _SintoniaQuestion('Num jogo de tabuleiro, você costuma ser...', [
      'O estrategista',
      'O que arrisca tudo',
      'O que negocia',
      'O que só quer rir',
    ]),
    _SintoniaQuestion('Qual cheiro traz a melhor lembrança?', [
      'Café passado',
      'Chuva na terra',
      'Comida de vó',
      'Mar',
    ]),
    _SintoniaQuestion('O presente ideal para o grupo seria...', [
      'Um dia livre juntos',
      'Uma comida especial',
      'Um jogo novo',
      'Uma viagem curta',
    ]),
    _SintoniaQuestion('Quando algo dá errado, seu primeiro passo é...', [
      'Respirar e pensar',
      'Agir na hora',
      'Pedir ajuda',
      'Rir da situação',
    ]),
    _SintoniaQuestion('Qual seria o título da sua autobiografia?', [
      'Sem pressa',
      'Tudo ao mesmo tempo',
      'Aprendendo no caminho',
      'Boas histórias',
    ]),
    _SintoniaQuestion('Numa festa, onde você costuma ficar?', [
      'Perto da comida',
      'Na pista de dança',
      'Conversando num canto',
      'Ajudando a organizar',
    ]),
    _SintoniaQuestion('O que você faria primeiro num lugar novo?', [
      'Provar a comida local',
      'Andar sem mapa',
      'Tirar fotos',
      'Perguntar dicas a quem mora lá',
    ]),
  ];

  final Random _random;
  List<_SintoniaQuestion> _deck = const [];

  final Map<String, int> _answers = {};
  final Set<String> _continued = {};
  final Map<String, int> _scores = {};
  List<String> _playerIds = [];
  final Map<String, String> _playerNames = {};
  String? _hostId;
  int _roundIndex = 0;
  int _matches = 0;
  int _roundMatchedPlayers = 0;
  int _largestGroup = 0;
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
      throw ArgumentError.value(
        players.length,
        'players',
        'Sintonia aceita de 2 a 8 jogadores.',
      );
    }
    _playerIds = players.map((player) => player.id).toList();
    _playerNames
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _hostId = players
        .firstWhere((player) => player.isHost, orElse: () => players.first)
        .id;
    _reset();
  }

  void _reset() {
    _answers.clear();
    _continued.clear();
    _scores
      ..clear()
      ..addEntries(_playerIds.map((id) => MapEntry(id, 0)));
    // Sorteia as perguntas da partida e embaralha as opções de cada uma.
    final bank = List<_SintoniaQuestion>.from(_questions)..shuffle(_random);
    _deck = [
      for (final question in bank.take(totalRounds))
        _SintoniaQuestion(
          question.prompt,
          List<String>.from(question.options)..shuffle(_random),
        ),
    ];
    _roundIndex = 0;
    _matches = 0;
    _roundMatchedPlayers = 0;
    _largestGroup = 0;
    _phase = 'answering';
  }

  void _resolveAnswers() {
    final counts = <int, int>{};
    for (final answer in _answers.values) {
      counts[answer] = (counts[answer] ?? 0) + 1;
    }
    final matchingChoices = counts.entries
        .where((entry) => entry.value >= 2)
        .map((entry) => entry.key)
        .toSet();
    _roundMatchedPlayers = _answers.entries
        .where((entry) => matchingChoices.contains(entry.value))
        .length;
    _largestGroup = counts.values.fold(
      0,
      (best, value) => value > best ? value : best,
    );
    // "Sintonia" da rodada: pelo menos metade do grupo na mesma escolha
    // (numa dupla, os dois; com 8 pessoas, 4 ou mais). Um par isolado num
    // grupo grande pontua, mas não conta como sintonia coletiva.
    if (_largestGroup * 2 >= _playerIds.length && _largestGroup >= 2) {
      _matches++;
    }
    for (final entry in _answers.entries) {
      final groupSize = counts[entry.value] ?? 0;
      if (groupSize >= 2) {
        _scores[entry.key] = (_scores[entry.key] ?? 0) + groupSize - 1;
      }
    }
    _phase = 'reveal';
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_playerIds.contains(playerId)) {
      return {'gameId': gameId, 'phase': 'unavailable'};
    }
    final partnerId = _playerIds.firstWhere((id) => id != playerId);
    final question = _deck[_roundIndex];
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
      'partnerName': _playerNames[partnerId],
      'matches': _matches,
      'matchedPlayers': revealed ? _roundMatchedPlayers : null,
      'largestGroup': revealed ? _largestGroup : null,
      'choiceCounts': revealed
          ? [
              for (var index = 0; index < question.options.length; index++)
                _answers.values.where((answer) => answer == index).length,
            ]
          : const <int>[],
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
      'allAnswers': revealed
          ? [
              for (final id in _playerIds)
                {
                  'id': id,
                  'name': _playerNames[id],
                  'answer': _answers[id],
                  'score': _scores[id] ?? 0,
                },
            ]
          : const [],
      'canContinue': _phase == 'reveal' && !_continued.contains(playerId),
      'hasContinued': _continued.contains(playerId),
      'isHost': playerId == _hostId,
      'result': _phase == 'finished'
          ? 'O grupo entrou em sintonia em $_matches de $totalRounds perguntas.'
          : null,
      'level': _phase == 'finished' ? _levelLabel() : null,
    };
  }

  String _levelLabel() {
    if (_matches >= totalRounds - 1) {
      return 'Sintonia rara: vocês pensam quase como um só.';
    }
    if (_matches >= totalRounds ~/ 2) {
      return 'Boa sintonia: o grupo se conhece bem.';
    }
    if (_matches >= 1) return 'Sintonia em construção: já há pontos em comum.';
    return 'Cada um num ritmo: ótimo motivo para jogar de novo.';
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_playerIds.contains(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'responder':
        if (_phase != 'answering') return 'Esta pergunta já foi encerrada.';
        if (_answers.containsKey(playerId)) {
          return 'Você já respondeu esta pergunta.';
        }
        final choice = action['choice'];
        if (choice is! int ||
            choice < 0 ||
            choice >= _deck[_roundIndex].options.length) {
          return 'Escolha uma das opções apresentadas.';
        }
        _answers[playerId] = choice;
        if (_answers.length == _playerIds.length) _resolveAnswers();
        return null;
      case 'continuar':
        if (_phase != 'reveal') return 'A revelação ainda não está disponível.';
        if (_continued.contains(playerId)) {
          return 'Você já confirmou que deseja continuar.';
        }
        _continued.add(playerId);
        if (_continued.length == _playerIds.length) {
          if (_roundIndex + 1 >= totalRounds) {
            _phase = 'finished';
          } else {
            _roundIndex++;
            _answers.clear();
            _continued.clear();
            _roundMatchedPlayers = 0;
            _largestGroup = 0;
            _phase = 'answering';
          }
        }
        return null;
      case 'jogar_de_novo':
        if (!isFinished) return 'A partida ainda não terminou.';
        if (playerId != _hostId) {
          return 'Só o anfitrião pode reiniciar a partida.';
        }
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

/// Jogo competitivo de palavras: quem dá a pista se alterna a cada rodada
/// e todos os outros tentam adivinhar, cada um com [maxAttempts] palpites.
///
/// Pontuação (pensada para premiar pista boa, nem óbvia nem impossível):
/// quem acerta ganha 3, 2 ou 1 ponto conforme a tentativa; quem deu a
/// pista ganha 2 pontos se pelo menos uma pessoa descobrir e nada se
/// ninguém descobrir. A rodada só termina quando todos acertaram ou
/// esgotaram os palpites — não é uma corrida de digitação. O número de
/// rodadas é múltiplo do tamanho do grupo, para todos darem pista o
/// mesmo número de vezes.
class DueloPistasAdapter extends GameAdapter {
  DueloPistasAdapter({Random? random}) : _random = random ?? Random();

  static const int maxAttempts = 3;

  /// Rodadas da partida: pelo menos 6, sempre múltiplo do nº de jogadores.
  int get totalRounds {
    if (_playerIds.isEmpty) return 6;
    final cycles = (6 / _playerIds.length).ceil();
    return _playerIds.length * cycles;
  }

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
    _ClueCard('Animal', 'pinguim'),
    _ClueCard('Objeto', 'guarda-chuva'),
    _ClueCard('Comida', 'brigadeiro'),
    _ClueCard('Lugar', 'biblioteca'),
    _ClueCard('Transporte', 'trem'),
    _ClueCard('Natureza', 'arco-íris'),
    _ClueCard('Objeto', 'espelho'),
    _ClueCard('Profissão', 'bombeiro'),
    _ClueCard('Animal', 'borboleta'),
    _ClueCard('Comida', 'feijoada'),
    _ClueCard('Cidade', 'semáforo'),
    _ClueCard('Objeto', 'violino'),
    _ClueCard('Natureza', 'oceano'),
    _ClueCard('Comida', 'tapioca'),
    _ClueCard('Animal', 'coruja'),
    _ClueCard('Objeto', 'mochila'),
    _ClueCard('Lugar', 'mercado'),
    _ClueCard('Clima', 'neblina'),
    _ClueCard('Transporte', 'barco'),
    _ClueCard('Comida', 'melancia'),
    _ClueCard('Objeto', 'relógio'),
    _ClueCard('Animal', 'cavalo'),
    _ClueCard('Natureza', 'floresta'),
    _ClueCard('Profissão', 'professor'),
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
  final Set<String> _correctIds = {};
  int _roundIndex = 0;
  String _phase = 'clue';

  String get _giverId => _playerIds[_roundIndex % _playerIds.length];
  _ClueCard get _card => _deck[_roundIndex];
  List<String> get _guessers =>
      _playerIds.where((id) => id != _giverId).toList();
  bool get _roundComplete => _guessers.every(
    (id) =>
        _correctIds.contains(id) || (_guesses[id]?.length ?? 0) >= maxAttempts,
  );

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
      throw ArgumentError.value(
        players.length,
        'players',
        'Duelo de Pistas aceita de 2 a 8 jogadores.',
      );
    }
    _playerIds = players.map((player) => player.id).toList();
    _playerNames
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _hostId = players
        .firstWhere((player) => player.isHost, orElse: () => players.first)
        .id;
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
    _correctIds.clear();
    _phase = 'clue';
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    if (!_playerIds.contains(playerId)) {
      return {'gameId': gameId, 'phase': 'unavailable'};
    }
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
      'myGuesses': List<String>.from(ownGuesses),
      'iGuessedRight': _correctIds.contains(playerId),
      'giverName': _playerNames[_giverId],
      'correctCount': _correctIds.length,
      'guesserCount': _guessers.length,
      'guesses': revealed
          ? allGuesses.map((entry) => entry['text'] as String).toList()
          : const <String>[],
      'allGuesses': revealed ? allGuesses : const [],
      'roundResult': revealed ? _roundResult : null,
      'winnerName': _correctIds.isEmpty
          ? null
          : _playerNames[_correctIds.first],
      'winnerNames': [for (final id in _correctIds) _playerNames[id]],
      'matchWinners': _phase == 'finished' ? _matchWinners() : const <String>[],
      'myScore': _scores[playerId] ?? 0,
      'partnerScore': _scores[partnerId] ?? 0,
      'scores': [
        for (final id in _playerIds)
          {'id': id, 'name': _playerNames[id], 'score': _scores[id] ?? 0},
      ],
      'canGuess':
          _phase == 'guess' &&
          !isGiver &&
          !_correctIds.contains(playerId) &&
          ownGuesses.length < maxAttempts,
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
        if (clue.isEmpty || clue.length > 60) {
          return 'Escreva uma pista de 1 a 60 caracteres.';
        }
        if (_clueRevealsWord(clue)) {
          return 'A pista não pode conter a palavra secreta nem um pedaço dela.';
        }
        _clue = clue;
        _phase = 'guess';
        return null;
      case 'chute':
        if (_phase != 'guess' || playerId == _giverId) {
          return 'Você não está na vez de adivinhar.';
        }
        if (_correctIds.contains(playerId)) {
          return 'Você já descobriu a palavra nesta rodada.';
        }
        final guesses = _guesses.putIfAbsent(playerId, () => <String>[]);
        if (guesses.length >= maxAttempts) {
          return 'Você já usou suas três tentativas.';
        }
        final guess = (action['text'] as String? ?? '').trim();
        if (guess.isEmpty || guess.length > 50) {
          return 'Digite um palpite de 1 a 50 caracteres.';
        }
        if (guesses.any(
          (previous) => _normalise(previous) == _normalise(guess),
        )) {
          return 'Você já tentou esse palpite. Ele não gastou sua tentativa.';
        }
        guesses.add(guess);
        if (_normalise(guess) == _normalise(_card.word)) {
          _correctIds.add(playerId);
          // Acertar de primeira vale mais: 3, 2 ou 1 ponto.
          _scores[playerId] =
              (_scores[playerId] ?? 0) + (maxAttempts - guesses.length + 1);
        }
        if (_roundComplete) {
          _roundResult = _correctIds.isEmpty ? 'missed' : 'correct';
          if (_correctIds.isNotEmpty) {
            _scores[_giverId] = (_scores[_giverId] ?? 0) + 2;
          }
          _phase = 'reveal';
        }
        return null;
      case 'continuar':
        if (_phase != 'reveal') return 'Esta rodada ainda não terminou.';
        if (_continued.contains(playerId)) {
          return 'Você já confirmou que deseja continuar.';
        }
        _continued.add(playerId);
        if (_continued.length == _playerIds.length) {
          if (_roundIndex + 1 >= totalRounds) {
            _phase = 'finished';
          } else {
            _roundIndex++;
            _clue = null;
            _roundResult = null;
            _correctIds.clear();
            _guesses.clear();
            _continued.clear();
            _phase = 'clue';
          }
        }
        return null;
      case 'jogar_de_novo':
        if (!isFinished) return 'A partida ainda não terminou.';
        if (playerId != _hostId) {
          return 'Só o anfitrião pode reiniciar a partida.';
        }
        _reset();
        return null;
      default:
        return 'Ação desconhecida.';
    }
  }

  List<String> _matchWinners() {
    final best = _scores.values.fold(
      0,
      (top, value) => value > top ? value : top,
    );
    return [
      for (final id in _playerIds)
        if ((_scores[id] ?? 0) == best) _playerNames[id] ?? 'Jogador',
    ];
  }

  bool _clueRevealsWord(String clue) {
    final word = _normalise(_card.word).replaceAll(' ', '');
    for (final token in _normalise(clue).split(' ')) {
      if (token.isEmpty) continue;
      if (token == word) return true;
      // Pedaços longos da palavra também entregam a resposta
      // (ex.: "abacaxi" dentro de "abacaxizeiro", ou "travesseir...").
      if (token.length >= 4 &&
          (word.startsWith(token) || token.startsWith(word))) {
        return true;
      }
    }
    return _normalise(clue).replaceAll(' ', '').contains(word);
  }

  static String _normalise(String value) {
    var result = value
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('à', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('â', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('õ', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
    // Artigos e plural simples não devem custar um palpite:
    // "os travesseiros" conta como "travesseiro".
    result = result.replaceFirst(RegExp(r'^(o|a|os|as|um|uma) '), '');
    if (result.length > 3 && result.endsWith('s')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }
}
