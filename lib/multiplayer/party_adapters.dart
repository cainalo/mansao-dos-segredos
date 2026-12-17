// ignore_for_file: prefer_interpolation_to_compose_strings
/// Novos jogos rápidos da Turmora, todos executados pela mesma sala
/// autoritativa e com uma visão independente para cada celular.
library;

import 'dart:math';

import 'room.dart';

/// Blefe de palavras: quase todos recebem a mesma palavra e uma pessoa
/// recebe uma palavra próxima, da mesma categoria — sem saber que é ela.
/// As pistas são recolhidas em segredo e só aparecem quando todos
/// enviaram, para ninguém adaptar a pista às dos outros (nem o
/// infiltrado esperar e copiar o clima das pistas alheias).
class InfiltradoAdapter extends GameAdapter {
  InfiltradoAdapter({Random? random}) : _random = random ?? Random.secure();

  /// (categoria, palavra A, palavra B) — pares próximos o bastante para
  /// o blefe ser justo, diferentes o bastante para a pista entregar.
  static const _wordPairs = <List<String>>[
    ['Lugar de lazer', 'Praia', 'Piscina'],
    ['Bebida', 'Café', 'Chá'],
    ['Programa cultural', 'Cinema', 'Teatro'],
    ['Transporte aéreo', 'Avião', 'Helicóptero'],
    ['Comida', 'Pizza', 'Hambúrguer'],
    ['Animal', 'Gato', 'Tigre'],
    ['Paisagem', 'Montanha', 'Vulcão'],
    ['Lugar de livros', 'Biblioteca', 'Livraria'],
    ['Clima', 'Chuva', 'Neve'],
    ['Profissão da saúde', 'Médico', 'Dentista'],
    ['Transporte no mar', 'Navio', 'Submarino'],
    ['Transporte', 'Bicicleta', 'Motocicleta'],
    ['Tempo', 'Relógio', 'Calendário'],
    ['Esporte', 'Futebol', 'Basquete'],
    ['Sobremesa', 'Sorvete', 'Açaí'],
    ['Segurança', 'Chave', 'Senha'],
    ['Arte', 'Fotografia', 'Pintura'],
    ['Profissão', 'Astronauta', 'Piloto'],
    ['Animal', 'Cachorro', 'Lobo'],
    ['Fruta', 'Maçã', 'Pera'],
    ['Instrumento', 'Violão', 'Violino'],
    ['Lugar da cidade', 'Mercado', 'Feira'],
    ['Natureza', 'Rio', 'Lago'],
    ['Comida', 'Arroz', 'Macarrão'],
    ['Objeto da casa', 'Sofá', 'Poltrona'],
    ['Estação do ano', 'Verão', 'Primavera'],
    ['Animal', 'Pato', 'Ganso'],
    ['Bebida', 'Suco', 'Refrigerante'],
    ['Lugar de estudo', 'Escola', 'Faculdade'],
    ['Objeto', 'Mochila', 'Mala'],
    ['Profissão', 'Professor', 'Diretor'],
    ['Natureza', 'Floresta', 'Jardim'],
    ['Comida', 'Bolo', 'Torta'],
    ['Transporte', 'Ônibus', 'Trem'],
    ['Animal', 'Cavalo', 'Burro'],
    ['Lugar', 'Hotel', 'Pousada'],
  ];

  final Random _random;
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
  String _category = '';
  List<Map<String, Object?>> _lastVoteTally = const [];
  int _round = 1;

  /// Rodadas de votação até o infiltrado vencer por sobrevivência:
  /// o suficiente para eliminar quase todos, com folga para empates.
  int get maxRounds => _players.length <= 4 ? 3 : _players.length;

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
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(
        players.length,
        'players',
        'Infiltrado aceita de 4 a 12 jogadores.',
      );
    }
    _players = List<RoomPlayer>.from(players);
    _hostId = players
        .firstWhere((player) => player.isHost, orElse: () => players.first)
        .id;
    _resetGame();
  }

  void _resetGame() {
    _alive
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, true)));
    _clues.clear();
    _votes.clear();
    _lastEliminated = null;
    _lastVoteTally = const [];
    _round = 1;
    _winner = '';
    _result = '';
    final pair = _wordPairs[_random.nextInt(_wordPairs.length)];
    final reverse = _random.nextBool();
    _category = pair[0];
    _groupWord = pair[reverse ? 2 : 1];
    _infiltratorWord = pair[reverse ? 1 : 2];
    _infiltratorId = _players[_random.nextInt(_players.length)].id;
    _words
      ..clear()
      ..addEntries(
        _players.map(
          (player) => MapEntry(
            player.id,
            player.id == _infiltratorId ? _infiltratorWord : _groupWord,
          ),
        ),
      );
    _phase = 'clues';
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final ownWord = _words[playerId];
    if (ownWord == null) return {'gameId': gameId, 'phase': 'aguardando'};
    final alive = _alive[playerId] == true;
    final cluesRevealed = _phase != 'clues';
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round,
      'maxRounds': maxRounds,
      'category': _category,
      'word': ownWord,
      // Ninguém sabe quem é o infiltrado — nem ele. A identidade só
      // aparece no fim (ou na última chance, via canGuess).
      'alive': alive,
      'aliveCount': _alive.values.where((value) => value).length,
      'cluesSubmitted': _clues.length,
      'votesSubmitted': _votes.length,
      'lastVoteTally': _lastVoteTally,
      'players': [
        for (final player in _players)
          {
            'id': player.id,
            'name': player.name,
            'alive': _alive[player.id] == true,
            'clueSubmitted': _clues.containsKey(player.id),
            if (cluesRevealed && _clues[player.id] != null)
              'clue': _clues[player.id],
          },
      ],
      'clues': cluesRevealed
          ? [
              for (final player in _players)
                if (_clues[player.id] != null)
                  {'name': player.name, 'text': _clues[player.id]},
            ]
          : const [],
      'canSubmitClue':
          _phase == 'clues' && alive && !_clues.containsKey(playerId),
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
            .firstWhere((player) => player.id == _infiltratorId)
            .name,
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
        if (clue.isEmpty || clue.length > 40) {
          return 'Escreva uma pista curta, de até 40 caracteres.';
        }
        if (clue.split(RegExp(r'\s+')).length > 3) {
          return 'Pista curta: no máximo três palavras.';
        }
        if (_normalize(clue)
            .split(' ')
            .contains(_normalize(_words[playerId]!))) {
          return 'Não vale escrever a própria palavra secreta.';
        }
        _clues[playerId] = clue;
        if (_alive.keys
            .where((id) => _alive[id] == true)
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
        if (targetId == null ||
            targetId == playerId ||
            _alive[targetId] != true) {
          return 'Escolha outro participante que ainda esteja no jogo.';
        }
        _votes[playerId] = targetId;
        if (_alive.keys
            .where((id) => _alive[id] == true)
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
          _finish(
            'infiltrado',
            'O infiltrado descobriu a palavra do grupo e venceu!',
          );
        } else {
          _finish(
            'grupo',
            'O grupo identificou o infiltrado. O infiltrado errou a palavra.',
          );
        }
        return null;

      case 'jogar_de_novo':
        if (playerId != _hostId) {
          return 'Só o anfitrião pode reiniciar a partida.';
        }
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
    // A apuração é pública: todos veem quantos votos cada pessoa recebeu
    // (mas não quem votou em quem).
    _lastVoteTally = [
      for (final player in _players)
        if (_alive[player.id] == true)
          {'name': player.name, 'votes': counts[player.id] ?? 0},
    ]..sort((a, b) => (b['votes'] as int).compareTo(a['votes'] as int));
    final ranking = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (ranking.isEmpty ||
        (ranking.length > 1 && ranking[0].value == ranking[1].value)) {
      _round++;
      _result = 'A votação empatou. Ninguém foi eliminado.';
      if (_round > maxRounds) {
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
      _result =
          'O grupo encontrou o infiltrado. Agora ele tem uma última chance.';
      return;
    }

    final remaining = _alive.values.where((alive) => alive).length;
    if (remaining <= 2) {
      _finish(
        'infiltrado',
        'O infiltrado chegou ao fim da rodada sem ser descoberto e venceu!',
      );
    } else {
      _round++;
      _result =
          _players.firstWhere((player) => player.id == eliminatedId).name +
          ' saiu da rodada, mas não era o infiltrado.';
      if (_round > maxRounds) {
        _finish('infiltrado', 'O infiltrado sobreviveu às votações e venceu!');
      } else {
        _beginNextRound();
      }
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
      .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .replaceFirst(RegExp(r'^(o|a|os|as|um|uma) '), '');

  @override
  void dispose() {}
}

/// Contagem silenciosa: a turma conta em sequência sem combinar a
/// ordem. Colisão de verdade é duas pessoas tentarem o mesmo número;
/// toque duplo de quem acabou de contar e número atrasado da rede não
/// punem a turma. Vencer sobe o nível e o alvo cresce na próxima.
class ContagemSilenciosaAdapter extends GameAdapter {
  final Map<String, String> _names = {};
  String? _hostId;
  int _count = 0;
  int _failures = 0;
  int _best = 0;
  int _level = 1;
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

  /// Alvo pensado para ser vencível: turmas grandes colidem mais, então
  /// o alvo cresce devagar (10 a 24) em vez de multiplicar por pessoa.
  int get _baseTarget => (_names.length * 2).clamp(10, 24);

  @override
  void start(List<RoomPlayer> players) {
    _names
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _hostId = players
        .firstWhere((player) => player.isHost, orElse: () => players.first)
        .id;
    _failures = 0;
    _best = 0;
    _level = 1;
    _reset();
  }

  void _reset() {
    _count = 0;
    _target = _baseTarget + (_level - 1) * 4;
    _lastPlayerId = null;
    _message =
        'Nível ' + _level.toString() + ': contem até ' + _target.toString() + ' sem combinar a ordem e sem a mesma pessoa contar duas vezes seguidas.';
    _finished = false;
  }

  @override
  Map<String, Object?> viewFor(String playerId) => {
    'gameId': gameId,
    'phase': _finished ? 'finished' : 'playing',
    'count': _count,
    'target': _target,
    'level': _level,
    'failures': _failures,
    'best': _best,
    'lastPlayer': _lastPlayerId == null ? null : _names[_lastPlayerId],
    'youCountedLast': _lastPlayerId == playerId,
    'message': _message,
    'nextNumber': _count + 1,
    'isHost': playerId == _hostId,
    'winner': _finished,
  };

  void _collapse(String reason) {
    if (_count > _best) _best = _count;
    _failures++;
    _message =
        reason +
        ' A turma voltou ao zero' +
        (_best > 0 ? ' (recorde da sessão: ' + _best.toString() + ').' : '.');
    _count = 0;
    _lastPlayerId = null;
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_names.containsKey(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'next_number':
        if (_finished) return 'A contagem já foi concluída.';
        final number = action['number'] as int?;
        if (number == null) return 'Número inválido.';
        // Toque duplo de quem acabou de contar: ignora, sem punir.
        if (number == _count && playerId == _lastPlayerId) return null;
        // Número que já passou (atraso de rede ou toque antigo): avisa
        // só quem enviou, sem derrubar a sequência da turma.
        if (number < _count) {
          return 'Esse número já passou. A contagem está no ' +
              _count.toString() +
              '.';
        }
        // Duas pessoas tentaram o mesmo número: colisão clássica.
        if (number == _count) {
          _collapse(
            'Colisão no ' +
                number.toString() +
                '! Duas pessoas contaram ao mesmo tempo.',
          );
          return null;
        }
        if (number != _count + 1) {
          _collapse('A sequência se perdeu no ' + number.toString() + '.');
          return null;
        }
        if (playerId == _lastPlayerId) {
          _collapse(_names[playerId]! + ' contou duas vezes seguidas.');
          return null;
        }
        _count = number;
        _lastPlayerId = playerId;
        if (_count > _best) _best = _count;
        _message = _names[playerId]! + ' contou ' + _count.toString() + '.';
        if (_count >= _target) {
          _finished = true;
          _message =
              'Contagem completa no nível ' +
              _level.toString() +
              '! A turma venceu em equipe com ' +
              _failures.toString() +
              (_failures == 1 ? ' tropeço.' : ' tropeços.');
        }
        return null;

      case 'jogar_de_novo':
        if (playerId != _hostId) return 'Só o anfitrião pode reiniciar.';
        // Depois de vencer, o próximo nível pede uma contagem maior.
        // No meio da rodada, o anfitrião pode recomeçar o mesmo nível.
        if (_finished) _level++;
        _reset();
        return null;

      default:
        return 'Ação desconhecida.';
    }
  }
}

/// História em cadeia: cada pessoa acrescenta um trecho na sua vez.
/// A abertura e o título são sorteados, no meio entra uma carta de
/// reviravolta secreta para quem está escrevendo e o último trecho
/// recebe a missão de fechar a história.
class HistoriaEmCadeiaAdapter extends GameAdapter {
  HistoriaEmCadeiaAdapter({Random? random})
    : _random = random ?? Random.secure();

  final Random _random;

  static const List<String> _openings = [
    'Numa terça-feira comum, o elevador do prédio parou num andar que não existia no painel.',
    'A padaria da esquina amanheceu com uma fila de pinguins esperando na porta.',
    'Quando o relógio da praça bateu treze horas, todo mundo percebeu que algo estava errado.',
    'O cachorro da vizinha voltou do passeio carregando uma chave dourada na boca.',
    'Na mochila esquecida no ônibus havia um mapa desenhado à mão e um lanche ainda quente.',
    'A chuva daquela tarde caía para cima, e ninguém na rua parecia surpreso.',
    'O farol acendeu em plena manhã e começou a piscar em código, como quem pede ajuda.',
    'Durante o apagão, uma voz desconhecida chamou cada morador pelo nome, um por um.',
    'O gato do telhado aprendeu a abrir a janela e passou a receber visitas misteriosas.',
    'No fundo do quintal, cavando para plantar uma muda, apareceu uma porta enterrada.',
    'A bicicleta velha da garagem amanheceu com areia de praia nos pneus, longe do mar.',
    'Todos os espelhos da casa passaram a mostrar o reflexo com alguns segundos de atraso.',
  ];

  static const List<String> _twists = [
    'Reviravolta: alguém da história estava escondendo um segredo importante. Revele um pedaço dele.',
    'Reviravolta: um objeto comum ganha um uso totalmente inesperado.',
    'Reviravolta: chega uma visita que muda os planos de todo mundo.',
    'Reviravolta: o que parecia problema vira, na verdade, uma grande sorte.',
    'Reviravolta: um som estranho interrompe a cena no pior momento possível.',
    'Reviravolta: alguém reconhece um rosto familiar onde não devia haver ninguém.',
    'Reviravolta: o tempo aperta — algo precisa acontecer antes que escureça.',
    'Reviravolta: uma pista antiga finalmente faz sentido.',
  ];

  static const List<String> _titles = [
    'O Dia em que Nada Saiu como o Planejado',
    'Crônicas de uma Tarde Impossível',
    'O Mistério que Ninguém Pediu',
    'Aventura em Prestações',
    'Segredos, Suspiros e um Lanche',
    'A Grande Confusão Anunciada',
    'Memórias de um Quase Desastre',
    'O Plano B Era Melhor',
  ];

  final Map<String, String> _names = {};
  final List<String> _order = [];
  final List<Map<String, String>> _story = [];
  String? _hostId;
  int _turn = 0;
  int _maxTurns = 0;
  int _startOffset = 0;
  String _opening = '';
  String _title = '';
  String? _twist;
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

  String? get _currentId =>
      _order.isEmpty ? null : _order[(_startOffset + _turn) % _order.length];
  bool get _isFinalTurn => _turn == _maxTurns - 1;

  @override
  void start(List<RoomPlayer> players) {
    _names
      ..clear()
      ..addEntries(players.map((player) => MapEntry(player.id, player.name)));
    _order
      ..clear()
      ..addAll(players.map((player) => player.id));
    _hostId = players
        .firstWhere((player) => player.isHost, orElse: () => players.first)
        .id;
    // Duas voltas completas: todo mundo escreve o mesmo número de vezes.
    _maxTurns = players.length * 2;
    _startOffset = 0;
    _reset();
  }

  void _reset() {
    _story.clear();
    _turn = 0;
    _finished = false;
    var opening = _openings[_random.nextInt(_openings.length)];
    var guard = 0;
    while (opening == _opening && guard < 8) {
      opening = _openings[_random.nextInt(_openings.length)];
      guard++;
    }
    _opening = opening;
    _title = _titles[_random.nextInt(_titles.length)];
    _twist = _twists[_random.nextInt(_twists.length)];
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final currentId = _currentId;
    final yourTurn = !_finished && currentId == playerId;
    return {
      'gameId': gameId,
      'phase': _finished ? 'finished' : 'playing',
      'opening': _opening,
      'storyTitle': _finished ? _title : null,
      'story': [
        for (final entry in _story)
          {'name': entry['name'], 'text': entry['text']},
      ],
      'turn': _turn,
      'maxTurns': _maxTurns,
      'currentPlayer': currentId == null ? null : _names[currentId],
      'yourTurn': yourTurn,
      'isFinalTurn': yourTurn && _isFinalTurn,
      // A reviravolta é secreta: só quem escreve o trecho do meio a vê.
      'twist': yourTurn && _turn == _maxTurns ~/ 2 ? _twist : null,
      'upcoming': [
        for (var step = 1; step <= 3 && _turn + step < _maxTurns; step++)
          _names[_order[(_startOffset + _turn + step) % _order.length]],
      ],
      'isHost': playerId == _hostId,
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_names.containsKey(playerId)) return 'Você não está nesta partida.';
    switch (action['kind']) {
      case 'story_word':
        if (_finished) return 'A história já terminou.';
        if (playerId != _currentId) return 'Ainda não é sua vez.';
        final text = (action['text'] as String? ?? '').trim().replaceAll(
          RegExp(r'\s+'),
          ' ',
        );
        if (text.length < 3 || text.length > 110) {
          return 'Escreva um trecho de 3 a 110 caracteres.';
        }
        _story.add({'name': _names[playerId]!, 'text': text});
        _turn++;
        if (_turn >= _maxTurns) _finished = true;
        return null;

      case 'jogar_de_novo':
        if (playerId != _hostId) return 'Só o anfitrião pode reiniciar.';
        if (!_finished) return 'A história ainda está sendo escrita.';
        // Gira quem abre a próxima história.
        _startOffset = (_startOffset + 1) % _order.length;
        _reset();
        return null;

      default:
        return 'Ação desconhecida.';
    }
  }
}
