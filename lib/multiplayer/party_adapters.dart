// ignore_for_file: prefer_interpolation_to_compose_strings
/// Novos jogos rápidos da Turmora, todos executados pela mesma sala
/// autoritativa e com uma visão independente para cada celular.
library;

import 'dart:math';

import 'room.dart';

class InfiltradoAdapter extends GameAdapter {
  static const _wordPairs = <List<String>>[
    ['Praia', 'Piscina'],
    ['Café', 'Chá'],
    ['Cinema', 'Teatro'],
    ['Avião', 'Helicóptero'],
    ['Pizza', 'Hambúrguer'],
    ['Gato', 'Tigre'],
    ['Montanha', 'Vulcão'],
    ['Biblioteca', 'Livraria'],
    ['Chuva', 'Neve'],
    ['Médico', 'Dentista'],
    ['Navio', 'Submarino'],
    ['Bicicleta', 'Motocicleta'],
    ['Relógio', 'Calendário'],
    ['Futebol', 'Basquete'],
    ['Sorvete', 'Açaí'],
    ['Deserto', 'Floresta'],
    ['Hotel', 'Hospital'],
    ['Chave', 'Senha'],
    ['Fotografia', 'Pintura'],
    ['Astronauta', 'Piloto'],
  ];

  final Random _random = Random.secure();
  List<RoomPlayer> _players = [];
  final Map<String, bool> _alive = {};
  final Map<String, String> _words = {};
  final Map<String, String> _clues = {};
  final Map<String, String> _votes = {};
  String? _hostId;
  String? _infiltratorId;
  String _groupWord = '';
  String _infiltratorWord = '';
  String _phase = 'clues';
  String _winner = '';
  String _result = '';
  String? _lastEliminated;
  int _round = 1;

  @override
  String get gameId => 'infiltrado';

  @override
  String get title => 'Infiltrado';

  @override
  int get minPlayers => 4;

  @override
  int get maxPlayers => 12;

  @override
  bool get isFinished => _phase == 'finished';

  @override
  void start(List<RoomPlayer> players) {
    _players = List<RoomPlayer>.from(players);
    _hostId = players.firstWhere((player) => player.isHost).id;
    _resetGame();
  }

  void _resetGame() {
    _alive
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, true)));
    _clues.clear();
    _votes.clear();
    _lastEliminated = null;
    _round = 1;
    _winner = '';
    _result = '';
    final pair = _wordPairs[_random.nextInt(_wordPairs.length)];
    final reverse = _random.nextBool();
    _groupWord = pair[reverse ? 1 : 0];
    _infiltratorWord = pair[reverse ? 0 : 1];
    _infiltratorId = _players[_random.nextInt(_players.length)].id;
    _words
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(
            player.id,
            player.id == _infiltratorId ? _infiltratorWord : _groupWord,
          )));
    _phase = 'clues';
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final ownWord = _words[playerId];
    if (ownWord == null) return {'gameId': gameId, 'phase': 'aguardando'};
    final alive = _alive[playerId] == true;
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round,
      'word': ownWord,
      'isInfiltrator': playerId == _infiltratorId,
      'alive': alive,
      'players': [
        for (final player in _players)
          {
            'id': player.id,
            'name': player.name,
            'alive': _alive[player.id] == true,
            if (_clues[player.id] != null) 'clue': _clues[player.id],
          },
      ],
      'clues': [
        for (final player in _players)
          if (_clues[player.id] != null)
            {'name': player.name, 'text': _clues[player.id]},
      ],
      'canSubmitClue': _phase == 'clues' && alive && !_clues.containsKey(playerId),
      'clueSubmitted': _clues.containsKey(playerId),
      'canVote': _phase == 'votes' && alive && !_votes.containsKey(playerId),
      'hasVoted': _votes.containsKey(playerId),
      'voteCandidates': [
        for (final player in _players)
          if (_alive[player.id] == true && player.id != playerId)
            {'id': player.id, 'name': player.name},
      ],
      'canGuess': _phase == 'guess' && playerId == _infiltratorId,
      'isHost': playerId == _hostId,
      'lastEliminated': _lastEliminated == null
          ? null
          : _players.firstWhere((player) => player.id == _lastEliminated).name,
      'result': _result,
      'winner': _winner,
      if (_phase == 'finished') ...{
        'groupWord': _groupWord,
        'infiltratorWord': _infiltratorWord,
        'infiltratorName': _players
            .firstWhere((player) => player.id == _infiltratorId).name,
      },
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_alive.containsKey(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'clue':
        if (_phase != 'clues' || _alive[playerId] != true) {
          return 'Esta rodada não está recebendo pistas.';
        }
        if (_clues.containsKey(playerId)) return 'Você já enviou sua pista.';
        final clue = (action['text'] as String? ?? '').trim();
        if (clue.isEmpty || clue.length > 70) {
          return 'Escreva uma pista de 1 a 70 caracteres.';
        }
        if (_normalize(clue) == _normalize(_words[playerId]!)) {
          return 'Não vale escrever a própria palavra secreta.';
        }
        _clues[playerId] = clue;
        if (_alive.keys.where((id) => _alive[id] == true)
            .every(_clues.containsKey)) {
          _phase = 'votes';
          _votes.clear();
        }
        return null;

      case 'vote':
        if (_phase != 'votes' || _alive[playerId] != true) {
          return 'A votação não está aberta para você.';
        }
        if (_votes.containsKey(playerId)) return 'Você já votou nesta rodada.';
        final targetId = action['targetId'] as String?;
        if (targetId == null || targetId == playerId || _alive[targetId] != true) {
          return 'Escolha outro participante que ainda esteja no jogo.';
        }
        _votes[playerId] = targetId;
        if (_alive.keys.where((id) => _alive[id] == true)
            .every(_votes.containsKey)) {
          _resolveVotes();
        }
        return null;

      case 'guess':
        if (_phase != 'guess' || playerId != _infiltratorId) {
          return 'Você não pode enviar esse palpite.';
        }
        final guess = _normalize(action['text'] as String? ?? '');
        if (guess.isEmpty) return 'Digite seu palpite.';
        if (guess == _normalize(_groupWord)) {
          _finish('infiltrado', 'O infiltrado descobriu a palavra do grupo e venceu!');
        } else {
          _finish('grupo', 'O grupo identificou o infiltrado. O infiltrado errou a palavra.');
        }
        return null;

      case 'jogar_de_novo':
        if (playerId != _hostId) return 'Só o anfitrião pode reiniciar a partida.';
        if (!isFinished) return 'A partida ainda está em andamento.';
        _resetGame();
        return null;

      default:
        return 'Ação desconhecida.';
    }
  }

  void _resolveVotes() {
    final counts = <String, int>{};
    for (final target in _votes.values) {
      counts[target] = (counts[target] ?? 0) + 1;
    }
    final ranking = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (ranking.isEmpty ||
        (ranking.length > 1 && ranking[0].value == ranking[1].value)) {
      _round++;
      _result = 'A votação empatou. Ninguém foi eliminado.';
      if (_round > 5) {
        _finish('infiltrado', 'O infiltrado sobreviveu às votações e venceu!');
      } else {
        _beginNextRound();
      }
      return;
    }

    final eliminatedId = ranking.first.key;
    _alive[eliminatedId] = false;
    _lastEliminated = eliminatedId;
    if (eliminatedId == _infiltratorId) {
      _phase = 'guess';
      _result = 'O grupo encontrou o infiltrado. Agora ele tem uma última chance.';
      return;
    }

    final remaining = _alive.values.where((alive) => alive).length;
    if (remaining <= 2) {
      _finish('infiltrado', 'O infiltrado chegou ao fim da rodada sem ser descoberto e venceu!');
    } else {
      _round++;
      _result = _players.firstWhere((player) => player.id == eliminatedId).name +
          ' saiu da rodada, mas não era o infiltrado.';
      _beginNextRound();
    }
  }

  void _beginNextRound() {
    _clues.clear();
    _votes.clear();
    _phase = 'clues';
  }

  void _finish(String winner, String message) {
    _winner = winner;
    _result = message;
    _phase = 'finished';
  }

  String _normalize(String value) => value
      .trim()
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
      .replaceAll(RegExp(r'\s+'), ' ');

  @override
  void dispose() {}
}

class ContagemSilenciosaAdapter extends GameAdapter {
  final Map<String, String> _names = {};
  String? _hostId;
  int _count = 0;
  int _failures = 0;
  int _target = 0;
  String? _lastPlayerId;
  String _message = 'A turma precisa contar em conjunto, sem combinar a ordem.';
  bool _finished = false;

  @override
  String get gameId => 'contagem-silenciosa';

  @override
  String get title => 'Contagem Silenciosa';

  @override
  int get minPlayers => 2;

  @override
  int get maxPlayers => 12;

  @override
  bool get isFinished => _finished;

  @override
  void start(List<RoomPlayer> players) {
    _names
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _hostId = players.firstWhere((player) => player.isHost).id;
    _reset();
  }

  void _reset() {
    _count = 0;
    _failures = 0;
    _target = _names.length * 3;
    _lastPlayerId = null;
    _message = 'A turma precisa contar em conjunto, sem combinar a ordem.';
    _finished = false;
  }

  @override
  Map<String, Object?> viewFor(String playerId) => {
        'gameId': gameId,
        'phase': _finished ? 'finished' : 'playing',
        'count': _count,
        'target': _target,
        'failures': _failures,
        'lastPlayer': _lastPlayerId == null ? null : _names[_lastPlayerId],
        'message': _message,
        'nextNumber': _count + 1,
        'isHost': playerId == _hostId,
        'winner': _finished,
      };

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_names.containsKey(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'next_number':
        if (_finished) return 'A contagem já foi concluída.';
        final number = action['number'] as int?;
        if (number == null) return 'Número inválido.';
        if (playerId == _lastPlayerId || number != _count + 1) {
          _count = 0;
          _failures++;
          _lastPlayerId = null;
          _message = 'A sequência se perdeu. A turma voltou ao zero.';
          return null;
        }
        _count = number;
        _lastPlayerId = playerId;
        _message = _names[playerId]! + ' contou ' + _count.toString() + '.';
        if (_count >= _target) {
          _finished = true;
          _message = 'Contagem completa! A turma venceu em equipe.';
        }
        return null;

      case 'jogar_de_novo':
        if (playerId != _hostId) return 'Só o anfitrião pode reiniciar.';
        if (!_finished) return 'A rodada ainda está em andamento.';
        _reset();
        return null;

      default:
        return 'Ação desconhecida.';
    }
  }
}

class HistoriaEmCadeiaAdapter extends GameAdapter {
  final Map<String, String> _names = {};
  final List<String> _order = [];
  final List<Map<String, String>> _story = [];
  String? _hostId;
  int _turn = 0;
  int _maxTurns = 0;
  bool _finished = false;

  @override
  String get gameId => 'historia-em-cadeia';

  @override
  String get title => 'História em Cadeia';

  @override
  int get minPlayers => 3;

  @override
  int get maxPlayers => 12;

  @override
  bool get isFinished => _finished;

  @override
  void start(List<RoomPlayer> players) {
    _names
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _order
      ..clear()
      ..addAll(players.map((player) => player.id));
    _hostId = players.firstWhere((player) => player.isHost).id;
    _maxTurns = players.length * 2;
    _reset();
  }

  void _reset() {
    _story.clear();
    _turn = 0;
    _finished = false;
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final currentId = _order.isEmpty ? null : _order[_turn % _order.length];
    return {
      'gameId': gameId,
      'phase': _finished ? 'finished' : 'playing',
      'story': [
        for (final entry in _story)
          {'name': entry['name'], 'text': entry['text']},
      ],
      'turn': _turn,
      'maxTurns': _maxTurns,
      'currentPlayer': currentId == null ? null : _names[currentId],
      'yourTurn': !_finished && currentId == playerId,
      'isHost': playerId == _hostId,
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_names.containsKey(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'story_word':
        if (_finished) return 'A história já terminou.';
        final currentId = _order[_turn % _order.length];
        if (playerId != currentId) return 'Ainda não é sua vez.';
        final text = (action['text'] as String? ?? '').trim();
        if (text.isEmpty || text.length > 90) {
          return 'Escreva um trecho de 1 a 90 caracteres.';
        }
        _story.add({'name': _names[playerId]!, 'text': text});
        _turn++;
        if (_turn >= _maxTurns) _finished = true;
        return null;

      case 'jogar_de_novo':
        if (playerId != _hostId) return 'Só o anfitrião pode reiniciar.';
        if (!_finished) return 'A história ainda está sendo escrita.';
        _reset();
        return null;

      default:
        return 'Ação desconhecida.';
    }
  }
}


/// Duelo para exatamente duas pessoas: os jogadores tentam escolher a mesma
/// resposta em cinco situações. Cada coincidência rende um ponto para ambos.
class DueloDePreferenciasAdapter extends GameAdapter {
  static const _prompts = <Map<String, String>>[
    {'topic': 'Viagem perfeita', 'question': 'Para descansar, você escolheria…', 'a': 'Praia', 'b': 'Montanha'},
    {'topic': 'Noite livre', 'question': 'Uma noite especial combina mais com…', 'a': 'Filme', 'b': 'Show'},
    {'topic': 'Comida', 'question': 'Se pudesse escolher agora…', 'a': 'Pizza', 'b': 'Hambúrguer'},
    {'topic': 'Aventura', 'question': 'Qual experiência parece melhor?', 'a': 'Acampar', 'b': 'Hotel'},
    {'topic': 'Manhã', 'question': 'Seu começo de dia ideal é…', 'a': 'Café', 'b': 'Suco'},
    {'topic': 'Férias', 'question': 'Você prefere conhecer…', 'a': 'Uma cidade histórica', 'b': 'Uma ilha tropical'},
    {'topic': 'Diversão', 'question': 'Para competir, você prefere…', 'a': 'Jogo de tabuleiro', 'b': 'Videogame'},
    {'topic': 'Clima', 'question': 'Um dia perfeito tem…', 'a': 'Sol', 'b': 'Chuva'},
  ];

  final Map<String, String> _names = {};
  final Map<String, int> _scores = {};
  final Map<String, String> _choices = {};
  final Set<String> _continued = {};
  List<String> _playerIds = [];
  int _round = 0;
  String _phase = 'choose';
  bool _matched = false;
  Map<String, String> _lastChoices = {};
  String? _hostId;

  @override
  String get gameId => 'duelo-preferencias';

  @override
  String get title => 'Duelo de Preferências';

  @override
  int get minPlayers => 2;

  @override
  int get maxPlayers => 2;

  @override
  bool get isFinished => _phase == 'finished';

  @override
  void start(List<RoomPlayer> players) {
    if (players.length != 2) {
      throw ArgumentError('O Duelo de Preferências exige exatamente 2 jogadores.');
    }
    _playerIds = players.map((player) => player.id).toList();
    _hostId = players.firstWhere((player) => player.isHost).id;
    _names
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _reset();
  }

  void _reset() {
    _scores
      ..clear()
      ..addEntries(_playerIds.map((id) => MapEntry(id, 0)));
    _choices.clear();
    _continued.clear();
    _lastChoices.clear();
    _round = 0;
    _phase = 'choose';
    _matched = false;
  }

  Map<String, String> get _prompt => _prompts[_round];

  @override
  Map<String, Object?> viewFor(String playerId) {
    final ownChoice = _choices[playerId];
    final revealed = _phase != 'choose';
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round + 1,
      'totalRounds': 5,
      'topic': _phase == 'finished' ? 'Resultado final' : _prompt['topic'],
      'question': _phase == 'finished' ? '' : _prompt['question'],
      'options': _phase == 'finished'
          ? const []
          : [
              {'id': 'a', 'label': _prompt['a']},
              {'id': 'b', 'label': _prompt['b']},
            ],
      'yourChoice': ownChoice,
      'hasChosen': ownChoice != null,
      'canChoose': _phase == 'choose' && ownChoice == null,
      'submittedCount': _choices.length,
      'players': [
        for (final id in _playerIds)
          {
            'id': id,
            'name': _names[id],
            'score': _scores[id] ?? 0,
            if (revealed) 'choice': _lastChoices[id] ?? _choices[id],
          },
      ],
      'matched': _matched,
      'canContinue': _phase == 'result' && !_continued.contains(playerId),
      'hasContinued': _continued.contains(playerId),
      'continuedCount': _continued.length,
      'winner': _phase == 'finished'
          ? (_scores[_playerIds[0]] == _scores[_playerIds[1]]
              ? 'empate'
              : ((_scores[_playerIds[0]] ?? 0) > (_scores[_playerIds[1]] ?? 0)
                  ? _playerIds[0]
                  : _playerIds[1]))
          : null,
      'isHost': playerId == _hostId,
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_names.containsKey(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'escolher':
        if (_phase != 'choose') return 'Esta escolha já foi encerrada.';
        if (_choices.containsKey(playerId)) return 'Você já escolheu nesta rodada.';
        final choice = action['choice'] as String?;
        if (choice != 'a' && choice != 'b') return 'Escolha uma das duas opções.';
        _choices[playerId] = choice!;
        if (_choices.length == 2) {
          _lastChoices
            ..clear()
            ..addAll(_choices);
          _matched = _choices[_playerIds[0]] == _choices[_playerIds[1]];
          if (_matched) {
            for (final id in _playerIds) {
              _scores[id] = (_scores[id] ?? 0) + 1;
            }
          }
          _phase = 'result';
        }
        return null;

      case 'continuar':
        if (_phase != 'result') return 'A rodada ainda não terminou.';
        if (_continued.contains(playerId)) return 'Você já confirmou.';
        _continued.add(playerId);
        if (_continued.length == 2) {
          if (_round >= 4) {
            _phase = 'finished';
          } else {
            _round++;
            _choices.clear();
            _lastChoices.clear();
            _continued.clear();
            _matched = false;
            _phase = 'choose';
          }
        }
        return null;

      case 'jogar_de_novo':
        if (playerId != _hostId) return 'Só o anfitrião pode reiniciar.';
        if (!isFinished) return 'O duelo ainda está em andamento.';
        _reset();
        return null;

      default:
        return 'Ação desconhecida.';
    }
  }
}
