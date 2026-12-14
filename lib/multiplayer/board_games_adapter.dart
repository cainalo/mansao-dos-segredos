/// Jogos de tabuleiro originais da Turmora: perseguição, conquista e dedução.
library;

import 'dart:math';

import 'room.dart';

/// Caçada de movimento oculto: um fugitivo tenta escapar enquanto os
/// investigadores coordenam posições e rotas numa cidade compacta.
class RastroSombrioAdapter extends GameAdapter {
  RastroSombrioAdapter({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  static const List<String> stations = [
    'Terminal', 'Mercado', 'Museu', 'Ponte', 'Estação',
    'Praça', 'Arquivo', 'Hotel', 'Teatro', 'Jardim',
    'Hospital', 'Banco', 'Cais', 'Galeria', 'Oficina',
    'Farol', 'Universidade', 'Docas', 'Catedral', 'Armazém',
  ];

  late List<RoomPlayer> _players;
  final Map<String, int> _positions = {};
  late String _fugitiveId;
  late List<String> _turnOrder;
  int _turnIndex = 0;
  int _fugitiveMoves = 0;
  int? _lastKnownPosition;
  String? _winner;
  String _result = '';

  @override
  String get gameId => 'rastro-sombrio';
  @override
  String get title => 'Rastro Sombrio';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 6;
  @override
  bool get isFinished => _winner != null;

  String get _currentPlayerId => _turnOrder[_turnIndex];

  static List<int> neighborsOf(int node) {
    final row = node ~/ 5;
    final column = node % 5;
    final result = <int>[];
    if (row > 0) result.add(node - 5);
    if (row < 3) result.add(node + 5);
    if (column > 0) result.add(node - 1);
    if (column < 4) result.add(node + 1);
    const shortcuts = <String>{'1:13', '3:17', '6:18', '8:16'};
    for (final pair in shortcuts) {
      final values = pair.split(':').map(int.parse).toList();
      if (values[0] == node) result.add(values[1]);
      if (values[1] == node) result.add(values[0]);
    }
    return result.toSet().toList()..sort();
  }

  List<List<int>> get _edges => [
        for (var node = 0; node < stations.length; node++)
          for (final next in neighborsOf(node))
            if (node < next) [node, next],
      ];

  @override
  void start(List<RoomPlayer> players) {
    _players = List<RoomPlayer>.from(players);
    _positions.clear();
    _winner = null;
    _result = 'O fugitivo está escondido. Investigadores: coordenem os movimentos.';
    _fugitiveMoves = 0;
    _lastKnownPosition = null;
    _turnIndex = 0;
    _fugitiveId = _players[_random.nextInt(_players.length)].id;
    final available = List<int>.generate(stations.length, (index) => index)
      ..shuffle(_random);
    for (var index = 0; index < _players.length; index++) {
      _positions[_players[index].id] = available[index];
    }
    _turnOrder = [
      _fugitiveId,
      ..._players.where((player) => player.id != _fugitiveId).map((player) => player.id),
    ];
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final isFugitive = playerId == _fugitiveId;
    final isMyTurn = !isFinished && _currentPlayerId == playerId;
    final myPosition = _positions[playerId];
    return {
      'gameId': gameId,
      'phase': isFinished ? 'finished' : 'playing',
      'stations': stations,
      'edges': _edges,
      'players': [
        for (final player in _players)
          {
            'id': player.id,
            'name': player.name,
            'isMe': player.id == playerId,
            'role': player.id == playerId
                ? (isFugitive ? 'fugitivo' : 'detetive')
                : (player.id == _fugitiveId ? 'oculto' : 'detetive'),
            'position': player.id == _fugitiveId && !isFugitive
                ? null
                : _positions[player.id],
          },
      ],
      'myRole': isFugitive ? 'fugitivo' : 'detetive',
      'myPosition': myPosition,
      'fugitivePosition': isFugitive ? _positions[_fugitiveId] : null,
      'lastKnownPosition': isFugitive ? null : _lastKnownPosition,
      'isMyTurn': isMyTurn,
      'currentPlayerId': _currentPlayerId,
      'currentPlayerName': _players.firstWhere((p) => p.id == _currentPlayerId).name,
      'availableMoves': isMyTurn && myPosition != null ? neighborsOf(myPosition) : const <int>[],
      'round': _fugitiveMoves + 1,
      'roundLimit': 12,
      'result': _result,
      'winner': _winner,
      'winnerName': _winner == null
          ? null
          : (_winner == 'fugitivo' ? 'O fugitivo' : 'Os investigadores'),
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (isFinished) return 'A perseguição já terminou.';
    if (_currentPlayerId != playerId) return 'Ainda não é sua vez.';
    if (action['kind'] != 'move') return 'Movimento inválido.';
    final destination = action['to'];
    if (destination is! int || destination < 0 || destination >= stations.length) {
      return 'Escolha uma estação válida.';
    }
    final current = _positions[playerId];
    if (current == null || !neighborsOf(current).contains(destination)) {
      return 'Essa estação não está ligada à sua posição.';
    }

    _positions[playerId] = destination;
    if (playerId == _fugitiveId) {
      _fugitiveMoves++;
      if (_players.any((player) =>
          player.id != _fugitiveId && _positions[player.id] == destination)) {
        _winner = 'detetives';
        _result = 'O fugitivo foi alcançado na estação ' + stations[destination] + '.';
        return null;
      }
      if (_fugitiveMoves % 3 == 0) {
        _lastKnownPosition = destination;
        _result = 'Avistamento confirmado na estação ' + stations[destination] + '.';
      } else {
        _result = 'O fugitivo mudou de estação sem deixar uma localização confirmada.';
      }
      if (_fugitiveMoves >= 12) {
        _winner = 'fugitivo';
        _result = 'O fugitivo resistiu às 12 rodadas e escapou da cidade.';
        return null;
      }
    } else if (destination == _positions[_fugitiveId]) {
      _winner = 'detetives';
      _result = 'O fugitivo foi encontrado na estação ' + stations[destination] + '.';
      return null;
    } else {
      _result = _players.firstWhere((p) => p.id == playerId).name +
          ' avançou para ' + stations[destination] + '.';
    }

    _turnIndex = (_turnIndex + 1) % _turnOrder.length;
    return null;
  }
}

/// Conquista territorial por turnos. Cada jogador mobiliza tropas, ataca
/// fronteiras adjacentes e decide quando encerrar a ofensiva.
class TerritoriosAdapter extends GameAdapter {
  TerritoriosAdapter({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  static const List<String> territoryNames = [
    'Costa Norte', 'Serra Alta', 'Vale Verde', 'Porto Real',
    'Campos do Leste', 'Planície', 'Cidade Velha', 'Rio Fundo',
    'Península', 'Bosque Sul', 'Forte Rubro', 'Ilhas Centrais',
  ];
  static const List<String> regions = [
    'Norte', 'Norte', 'Norte', 'Norte',
    'Leste', 'Leste', 'Leste', 'Leste',
    'Sul', 'Sul', 'Sul', 'Sul',
  ];
  static const List<List<int>> neighbors = [
    [1, 4], [0, 2, 5], [1, 3, 6], [2, 7],
    [0, 5, 8], [1, 4, 6, 9], [2, 5, 7, 10], [3, 6, 11],
    [4, 9], [5, 8, 10], [6, 9, 11], [7, 10],
  ];
  static const List<int> playerColors = [
    0xFFE36B53, 0xFF5B8ED1, 0xFF65A77A, 0xFFB17BC4, 0xFFD2A84E,
  ];

  late List<RoomPlayer> _players;
  late List<int?> _owners;
  late List<int> _troops;
  int _turnIndex = 0;
  int _round = 1;
  int _reinforcements = 0;
  String _phase = 'deploy';
  String _lastAction = 'Distribua suas tropas para começar.';
  String? _winnerId;
  bool _fortified = false;

  @override
  String get gameId => 'territorios';
  @override
  String get title => 'Territórios';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 5;
  @override
  bool get isFinished => _winnerId != null;

  String get _currentId => _players[_turnIndex].id;

  @override
  void start(List<RoomPlayer> players) {
    _players = List<RoomPlayer>.from(players);
    _owners = List<int?>.generate(
      territoryNames.length, (index) => index % players.length);
    _troops = List<int>.generate(
      territoryNames.length,
      (index) => _owners[index] == null ? 1 : 2,
    );
    _turnIndex = 0;
    _round = 1;
    _phase = 'deploy';
    _winnerId = null;
    _fortified = false;
    _lastAction = 'Cada território começa com uma guarnição. Reforce suas fronteiras.';
    _beginTurn();
  }

  int _ownedBy(int index) => _owners.where((owner) => owner == index).length;

  int _regionBonus(int playerIndex) {
    var bonus = 0;
    for (var start = 0; start < 12; start += 4) {
      if (List<int>.generate(4, (offset) => start + offset)
          .every((territory) => _owners[territory] == playerIndex)) {
        bonus += 2;
      }
    }
    return bonus;
  }

  void _beginTurn() {
    if (isFinished) return;
    var skipped = 0;
    while (_ownedBy(_turnIndex) == 0 && skipped < _players.length) {
      _turnIndex = (_turnIndex + 1) % _players.length;
      skipped++;
    }
    if (_ownedBy(_turnIndex) == 0) {
      _finishByScore();
      return;
    }
    _reinforcements = max(2, _ownedBy(_turnIndex) ~/ 3) + _regionBonus(_turnIndex);
    _phase = 'deploy';
    _fortified = false;
  }

  void _finishByScore() {
    final sorted = List<int>.generate(_players.length, (index) => index)
      ..sort((a, b) {
        final territoryCompare = _ownedBy(b).compareTo(_ownedBy(a));
        if (territoryCompare != 0) return territoryCompare;
        final troopA = _troops.asMap().entries.where((e) => _owners[e.key] == a).fold<int>(0, (sum, e) => sum + e.value);
        final troopB = _troops.asMap().entries.where((e) => _owners[e.key] == b).fold<int>(0, (sum, e) => sum + e.value);
        return troopB.compareTo(troopA);
      });
    _winnerId = _players[sorted.first].id;
    _phase = 'finished';
    _lastAction = 'A campanha chegou ao limite de rodadas. A vitória foi decidida pelo controle territorial.';
  }

  void _checkVictory() {
    for (var index = 0; index < _players.length; index++) {
      if (_ownedBy(index) >= 10) {
        _winnerId = _players[index].id;
        _phase = 'finished';
        _lastAction = _players[index].name + ' controlou dez territórios e venceu a campanha.';
        return;
      }
    }
    final active = List<int>.generate(_players.length, (index) => index)
        .where((index) => _ownedBy(index) > 0)
        .toList();
    if (active.length == 1) {
      _winnerId = _players[active.first].id;
      _phase = 'finished';
      _lastAction = _players[active.first].name + ' conquistou todas as fronteiras.';
    }
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final current = !isFinished && _currentId == playerId;
    final me = _players.indexWhere((player) => player.id == playerId);
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round,
      'currentPlayerId': _currentId,
      'currentPlayerName': _players[_turnIndex].name,
      'isMyTurn': current,
      'myPlayerIndex': me,
      'reinforcements': current ? _reinforcements : 0,
      'canDeploy': current && _phase == 'deploy' && _reinforcements > 0,
      'canAttack': current && _phase == 'attack',
      'canFortify': current && _phase == 'fortify' && !_fortified,
      'canEndAttack': current && _phase == 'attack',
      'canEndTurn': current && _phase == 'fortify',
      'lastAction': _lastAction,
      'winnerId': _winnerId,
      'players': [
        for (var index = 0; index < _players.length; index++)
          {
            'id': _players[index].id,
            'name': _players[index].name,
            'color': playerColors[index],
            'territories': _ownedBy(index),
            'troops': _troops.asMap().entries
                .where((entry) => _owners[entry.key] == index)
                .fold<int>(0, (sum, entry) => sum + entry.value),
          },
      ],
      'territories': [
        for (var index = 0; index < territoryNames.length; index++)
          {
            'id': index,
            'name': territoryNames[index],
            'region': regions[index],
            'ownerIndex': _owners[index],
            'ownerName': _owners[index] == null ? 'Neutro' : _players[_owners[index]!].name,
            'ownerColor': _owners[index] == null ? 0xFF5D5A57 : playerColors[_owners[index]!],
            'troops': _troops[index],
            'neighbors': neighbors[index],
          },
      ],
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (isFinished) return 'A partida já terminou.';
    if (_currentId != playerId) return 'Aguarde sua vez.';
    final kind = action['kind'];
    final territory = action['territory'];
    final from = action['from'];
    final to = action['to'];
    final me = _turnIndex;

    if (kind == 'deploy') {
      if (_phase != 'deploy') return 'A fase de mobilização já terminou.';
      if (territory is! int || territory < 0 || territory >= 12 || _owners[territory] != me) {
        return 'Escolha um território que você controla.';
      }
      final amount = action['count'];
      if (amount is! int || amount < 1 || amount > _reinforcements) {
        return 'Quantidade de tropas inválida.';
      }
      _troops[territory] += amount;
      _reinforcements -= amount;
      _lastAction = _players[me].name + ' mobilizou ' + amount.toString() + ' tropa(s) em ' + territoryNames[territory] + '.';
      if (_reinforcements == 0) _phase = 'attack';
      return null;
    }

    if (kind == 'attack') {
      if (_phase != 'attack') return 'Conclua a mobilização antes de atacar.';
      if (from is! int || to is! int || from < 0 || from >= 12 || to < 0 || to >= 12) {
        return 'Selecione duas fronteiras válidas.';
      }
      if (_owners[from] != me || _owners[to] == me || !neighbors[from].contains(to) || _troops[from] < 2) {
        return 'Esse ataque não é possível. Verifique a fronteira e o tamanho do exército.';
      }
      final attackRoll = 1 + _random.nextInt(6);
      final defendRoll = 1 + _random.nextInt(6);
      if (attackRoll > defendRoll) {
        _troops[to]--;
        _lastAction = 'Ataque bem-sucedido: ' + territoryNames[to] + ' perdeu uma tropa (' +
            attackRoll.toString() + ' contra ' + defendRoll.toString() + ').';
        if (_troops[to] <= 0) {
          _owners[to] = me;
          _troops[from]--;
          _troops[to] = 1;
          _lastAction = _players[me].name + ' conquistou ' + territoryNames[to] + '.';
        }
      } else {
        _troops[from]--;
        _lastAction = 'Defesa resistiu: seu exército perdeu uma tropa (' +
            attackRoll.toString() + ' contra ' + defendRoll.toString() + ').';
      }
      _checkVictory();
      return null;
    }

    if (kind == 'finish_attacks') {
      if (_phase != 'attack') return 'Você não está na fase de ataque.';
      _phase = 'fortify';
      _lastAction = 'Ofensiva encerrada. Você pode reposicionar tropas uma vez ou finalizar o turno.';
      return null;
    }

    if (kind == 'fortify') {
      if (_phase != 'fortify' || _fortified) return 'O reposicionamento já foi usado neste turno.';
      if (from is! int || to is! int || from < 0 || from >= 12 || to < 0 || to >= 12) {
        return 'Selecione duas fronteiras válidas.';
      }
      final amount = action['count'];
      if (_owners[from] != me || _owners[to] != me || !neighbors[from].contains(to) ||
          _troops[from] < 2 || amount is! int || amount < 1 || amount >= _troops[from]) {
        return 'Só é possível mover tropas entre territórios próprios conectados.';
      }
      _troops[from] -= amount;
      _troops[to] += amount;
      _fortified = true;
      _lastAction = amount.toString() + ' tropa(s) reposicionada(s) para ' + territoryNames[to] + '.';
      return null;
    }

    if (kind == 'end_turn') {
      if (_phase != 'fortify') return 'Finalize a fase de ataque antes de encerrar o turno.';
      final previous = _turnIndex;
      _turnIndex = (_turnIndex + 1) % _players.length;
      if (_turnIndex <= previous) {
        _round++;
        if (_round > 35) {
          _finishByScore();
          return null;
        }
      }
      _beginTurn();
      return null;
    }
    return 'Ação desconhecida.';
  }
}

/// Dedução em tabuleiro: jogadores percorrem salas, fazem sugestões e recebem
/// respostas privadas; a solução só aparece numa acusação correta.
class Mansao13Adapter extends GameAdapter {
  Mansao13Adapter({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  static const List<String> suspects = ['A Curadora', 'O Inventor', 'A Herdeira', 'O Diplomata', 'A Botânica'];
  static const List<String> rooms = ['Biblioteca', 'Galeria', 'Jardim de Inverno', 'Observatório', 'Adega'];
  static const List<String> objects = ['Chave de prata', 'Castiçal', 'Carta selada', 'Relógio antigo', 'Bastão de ébano'];
  static const List<List<int>> roomNeighbors = [
    [1, 3], [0, 2, 3, 4], [1, 4], [0, 1, 4], [1, 2, 3],
  ];

  late List<RoomPlayer> _players;
  final Map<String, List<String>> _hands = {};
  final Map<String, int> _positions = {};
  final Map<String, List<String>> _privateNotebook = {};
  final Set<String> _eliminated = {};
  late String _secretSuspect;
  late String _secretRoom;
  late String _secretObject;
  int _turnIndex = 0;
  String _phase = 'move';
  String? _suggestorId;
  String? _responsePlayerId;
  List<String> _responders = [];
  int _responseIndex = 0;
  Map<String, String> _suggestion = {};
  Map<String, String>? _lastSuggestion;
  String? _winnerId;

  @override
  String get gameId => 'mansao-13';
  @override
  String get title => 'Mansão 13';
  @override
  int get minPlayers => 3;
  @override
  int get maxPlayers => 6;
  @override
  bool get isFinished => _phase == 'finished';

  String get _currentId => _players[_turnIndex].id;

  String _cardLabel(String id) {
    if (id.startsWith('s')) return suspects[int.parse(id.substring(1))];
    if (id.startsWith('r')) return rooms[int.parse(id.substring(1))];
    if (id.startsWith('o')) return objects[int.parse(id.substring(1))];
    return id;
  }

  List<String> _matchingCards(String playerId) {
    final hand = _hands[playerId] ?? const <String>[];
    return [
      for (final key in ['suspect', 'room', 'object'])
        if (hand.contains(_suggestion[key])) _suggestion[key]!,
    ];
  }

  @override
  void start(List<RoomPlayer> players) {
    _players = List<RoomPlayer>.from(players);
    _hands.clear();
    _positions.clear();
    _privateNotebook.clear();
    _eliminated.clear();
    _suggestion = {};
    _lastSuggestion = null;
    _suggestorId = null;
    _responsePlayerId = null;
    _responders = [];
    _responseIndex = 0;
    _winnerId = null;
    _phase = 'move';
    _turnIndex = 0;

    final suspectIndex = _random.nextInt(suspects.length);
    final roomIndex = _random.nextInt(rooms.length);
    final objectIndex = _random.nextInt(objects.length);
    _secretSuspect = 's' + suspectIndex.toString();
    _secretRoom = 'r' + roomIndex.toString();
    _secretObject = 'o' + objectIndex.toString();

    final deck = <String>[
      for (var index = 0; index < suspects.length; index++)
        if (index != suspectIndex) 's' + index.toString(),
      for (var index = 0; index < rooms.length; index++)
        if (index != roomIndex) 'r' + index.toString(),
      for (var index = 0; index < objects.length; index++)
        if (index != objectIndex) 'o' + index.toString(),
    ]..shuffle(_random);

    for (var index = 0; index < _players.length; index++) {
      final id = _players[index].id;
      _hands[id] = [];
      _privateNotebook[id] = [];
      _positions[id] = index % rooms.length;
    }
    for (var index = 0; index < deck.length; index++) {
      _hands[_players[index % _players.length].id]!.add(deck[index]);
    }
  }

  void _finishSuggestion(String? shownCard) {
    final suggestor = _suggestorId!;
    if (shownCard != null) _privateNotebook[suggestor]!.add(shownCard);
    _lastSuggestion = {
      'suspect': _suggestion['suspect']!,
      'room': _suggestion['room']!,
      'object': _suggestion['object']!,
      'result': shownCard == null ? 'nenhuma_carta' : 'carta_revelada',
    };
    _suggestion = {};
    _suggestorId = null;
    _responsePlayerId = null;
    _responders = [];
    _responseIndex = 0;
    _phase = 'move';
    _advanceTurn();
  }

  void _advanceTurn() {
    for (var count = 0; count < _players.length; count++) {
      _turnIndex = (_turnIndex + 1) % _players.length;
      if (!_eliminated.contains(_players[_turnIndex].id)) return;
    }
    final remaining = _players.where((player) => !_eliminated.contains(player.id)).toList();
    if (remaining.length == 1) {
      _winnerId = remaining.first.id;
      _phase = 'finished';
    }
  }

  void _advanceResponder() {
    while (_responseIndex < _responders.length) {
      final candidate = _responders[_responseIndex];
      if (_matchingCards(candidate).isNotEmpty) {
        _responsePlayerId = candidate;
        _phase = 'response';
        return;
      }
      _responseIndex++;
    }
    _finishSuggestion(null);
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final current = !isFinished && _currentId == playerId;
    final player = _players.firstWhere((entry) => entry.id == playerId);
    final matching = _phase == 'response' && _responsePlayerId == playerId
        ? _matchingCards(playerId)
        : const <String>[];
    final privateReveal = _privateNotebook[playerId] ?? const <String>[];
    return {
      'gameId': gameId,
      'phase': _phase,
      'isMyTurn': current,
      'currentPlayerId': _currentId,
      'currentPlayerName': _players[_turnIndex].name,
      'myPosition': _positions[playerId],
      'availableRooms': current && _phase == 'move'
          ? roomNeighbors[_positions[playerId]!]
          : const <int>[],
      'rooms': rooms,
      'suspects': suspects,
      'objects': objects,
      'players': [
        for (final entry in _players)
          {
            'id': entry.id,
            'name': entry.name,
            'position': _positions[entry.id],
            'isMe': entry.id == playerId,
            'eliminated': _eliminated.contains(entry.id),
          },
      ],
      'hand': _hands[playerId]!.map((id) => {'id': id, 'label': _cardLabel(id)}).toList(),
      'notebook': privateReveal.map((id) => {'id': id, 'label': _cardLabel(id)}).toList(),
      'canSuggest': current && _phase == 'suggest',
      'canAccuse': current && (_phase == 'move' || _phase == 'suggest'),
      'canRespond': _phase == 'response' && _responsePlayerId == playerId,
      'matchingCards': matching.map((id) => {'id': id, 'label': _cardLabel(id)}).toList(),
      'suggestion': _lastSuggestion,
      'responsePlayerName': _responsePlayerId == null
          ? null
          : _players.firstWhere((entry) => entry.id == _responsePlayerId).name,
      'winnerId': _winnerId,
      'solution': isFinished
          ? {
              'suspect': _cardLabel(_secretSuspect),
              'room': _cardLabel(_secretRoom),
              'object': _cardLabel(_secretObject),
            }
          : null,
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (isFinished) return 'A investigação já terminou.';
    final kind = action['kind'];

    if (kind == 'move') {
      if (_currentId != playerId || _phase != 'move') return 'Aguarde sua vez de mover.';
      final destination = action['room'];
      final currentRoom = _positions[playerId]!;
      if (destination is! int || destination < 0 || destination >= rooms.length ||
          !roomNeighbors[currentRoom].contains(destination)) {
        return 'Você só pode entrar numa sala conectada à sua posição.';
      }
      _positions[playerId] = destination;
      _phase = 'suggest';
      return null;
    }

    if (kind == 'suggest') {
      if (_currentId != playerId || _phase != 'suggest') return 'Entre numa sala antes de fazer uma sugestão.';
      final suspect = action['suspect'];
      final object = action['object'];
      if (suspect is! int || suspect < 0 || suspect >= suspects.length ||
          object is! int || object < 0 || object >= objects.length) {
        return 'Escolha um suspeito e um objeto válidos.';
      }
      _suggestorId = playerId;
      _suggestion = {
        'suspect': 's' + suspect.toString(),
        'room': 'r' + _positions[playerId]!.toString(),
        'object': 'o' + object.toString(),
      };
      _lastSuggestion = null;
      final start = _players.indexWhere((entry) => entry.id == playerId);
      _responders = [
        for (var offset = 1; offset < _players.length; offset++)
          _players[(start + offset) % _players.length].id,
      ];
      _responseIndex = 0;
      _advanceResponder();
      return null;
    }

    if (kind == 'show_card') {
      if (_phase != 'response' || _responsePlayerId != playerId) {
        return 'Você não está respondendo à sugestão.';
      }
      final cardId = action['cardId'];
      if (cardId is! String || !_matchingCards(playerId).contains(cardId)) {
        return 'Escolha uma das cartas disponíveis na sua mão.';
      }
      _finishSuggestion(cardId);
      return null;
    }

    if (kind == 'accuse') {
      if (_currentId != playerId || (_phase != 'move' && _phase != 'suggest')) {
        return 'Você só pode acusar durante o seu turno.';
      }
      final suspect = action['suspect'];
      final room = action['room'];
      final object = action['object'];
      if (suspect is! int || room is! int || object is! int ||
          suspect < 0 || suspect >= suspects.length ||
          room < 0 || room >= rooms.length ||
          object < 0 || object >= objects.length) {
        return 'A combinação da acusação está incompleta.';
      }
      if ('s' + suspect.toString() == _secretSuspect &&
          'r' + room.toString() == _secretRoom &&
          'o' + object.toString() == _secretObject) {
        _winnerId = playerId;
        _phase = 'finished';
      } else {
        _eliminated.add(playerId);
        if (_players.where((entry) => !_eliminated.contains(entry.id)).length == 1) {
          _winnerId = _players.firstWhere((entry) => !_eliminated.contains(entry.id)).id;
          _phase = 'finished';
        } else {
          _advanceTurn();
        }
      }
      return null;
    }
    return 'Ação desconhecida.';
  }
}


/// Jogo de pistas progressivas: todos tentam identificar o mesmo perfil.
/// Cada participante tem uma tentativa por pista; acertar cedo vale mais.
class PerfilSecretoCard {
  const PerfilSecretoCard({
    required this.answer,
    required this.category,
    required this.clues,
    this.aliases = const [],
  });

  final String answer;
  final String category;
  final List<String> clues;
  final List<String> aliases;
}

class PerfilSecretoAdapter extends GameAdapter {
  PerfilSecretoAdapter({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  static const int totalRounds = 5;

  static const List<PerfilSecretoCard> cards = [
    PerfilSecretoCard(
      answer: 'Bússola',
      category: 'Objeto',
      aliases: ['busola'],
      clues: [
        'Ajudo viajantes a encontrar direções sem depender de estradas.',
        'Minha agulha magnetizada procura uma referência constante.',
        'Costumo indicar o norte.',
        'Posso ser encontrada em mapas, barcos e equipamentos de aventura.',
        'Meu nome começa com a letra B.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Saturno',
      category: 'Espaço',
      aliases: ['planeta saturno'],
      clues: [
        'Sou um mundo muito distante da superfície terrestre.',
        'Minha composição é principalmente gasosa.',
        'Tenho muitas luas conhecidas.',
        'Um conjunto de anéis brilhantes é minha característica mais famosa.',
        'Sou o sexto planeta a partir do Sol.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Abelha',
      category: 'Animal',
      clues: [
        'Meu trabalho influencia diretamente a produção de alimentos.',
        'Vivo em colônias organizadas.',
        'Comunico a localização de recursos por movimentos.',
        'Produzo uma substância doce que as pessoas consomem.',
        'Sou um inseto polinizador que produz mel.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Taj Mahal',
      category: 'Lugar',
      aliases: ['tajmahal'],
      clues: [
        'Fui construído por ordem de um governante poderoso.',
        'Minha história está ligada a uma homenagem amorosa.',
        'Sou feito principalmente de mármore branco.',
        'Recebo visitantes de muitos países.',
        'Estou em Agra, na Índia.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Leonardo da Vinci',
      category: 'Pessoa histórica',
      aliases: ['da vinci', 'leonardo'],
      clues: [
        'Minha curiosidade me levou a estudar várias áreas do conhecimento.',
        'Deixei cadernos com desenhos de máquinas e observações científicas.',
        'Vivi durante o Renascimento.',
        'Pintei A Última Ceia.',
        'Sou o autor da Mona Lisa.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Polvo',
      category: 'Animal',
      clues: [
        'Vivo em ambientes aquáticos e costumo me esconder em fendas.',
        'Tenho grande capacidade de resolver problemas.',
        'Posso mudar a cor e a textura da pele.',
        'Tenho três corações e sangue azulado.',
        'Tenho oito braços com ventosas.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Café',
      category: 'Alimento',
      clues: [
        'Minha história envolve rotas comerciais e encontros sociais.',
        'Sou cultivado em regiões tropicais.',
        'Meus grãos são torrados antes de muitas formas de preparo.',
        'Sou conhecido por conter cafeína.',
        'Sou uma das bebidas mais consumidas no Brasil.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Cleópatra',
      category: 'Pessoa histórica',
      clues: [
        'Minha vida esteve ligada a disputas políticas no Mediterrâneo.',
        'Minha dinastia tinha origem macedônica.',
        'Tive relações políticas com Júlio César e Marco Antônio.',
        'Fui uma governante do Egito.',
        'Sou a última grande rainha da dinastia ptolemaica.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Vulcão',
      category: 'Natureza',
      clues: [
        'Sou uma estrutura geológica que pode permanecer inativa por muito tempo.',
        'Minha atividade pode alterar profundamente a paisagem.',
        'Posso liberar cinzas, gases e rochas.',
        'O material derretido que chega à superfície é chamado lava.',
        'Sou uma abertura na crosta terrestre associada ao magma.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Piano',
      category: 'Música',
      clues: [
        'Posso ser encontrado em casas, escolas e salas de concerto.',
        'Minha estrutura pode ser vertical ou de cauda.',
        'Produzo sons quando mecanismos internos são acionados.',
        'Tenho teclas brancas e pretas.',
        'Sou um instrumento de cordas percutidas tocado com as mãos.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Lobo-guará',
      category: 'Animal brasileiro',
      aliases: ['lobo guara'],
      clues: [
        'Sou um animal típico da América do Sul.',
        'Prefiro áreas abertas e ambientes de cerrado.',
        'Tenho pernas longas e aparência bastante característica.',
        'Uma fruta chamada lobeira faz parte da minha alimentação.',
        'Sou o maior canídeo nativo da América do Sul.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Amazônia',
      category: 'Natureza',
      aliases: ['amazonia', 'floresta amazonica', 'floresta amazônica'],
      clues: [
        'Minha dimensão ultrapassa fronteiras nacionais.',
        'Minha biodiversidade reúne inúmeras espécies.',
        'Sou atravessada por uma das maiores redes fluviais do planeta.',
        'Grande parte de minha extensão está no norte da América do Sul.',
        'Sou a maior floresta tropical do mundo.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Farol',
      category: 'Construção',
      clues: [
        'Minha função está ligada à segurança de quem viaja.',
        'Sou construído em locais estratégicos da costa.',
        'Posso ser visto a grandes distâncias durante a noite.',
        'Emito sinais luminosos para orientar embarcações.',
        'Fico próximo ao mar e ajudo navegadores a evitar perigos.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Brasil',
      category: 'País',
      clues: [
        'Minha cultura reúne influências de muitas partes do mundo.',
        'Tenho cinco regiões oficiais.',
        'Sou o maior país da América do Sul.',
        'Minha língua oficial é o português.',
        'Minha bandeira tem as cores verde, amarelo, azul e branco.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Machado de Assis',
      category: 'Literatura',
      aliases: ['machado'],
      clues: [
        'Minha trajetória começou no Rio de Janeiro do século XIX.',
        'Fui um dos fundadores de uma importante instituição literária brasileira.',
        'Escrevi romances, contos, crônicas e peças.',
        'Uma de minhas obras mais conhecidas tem um narrador chamado Brás Cubas.',
        'Sou o autor de Dom Casmurro.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Ponte Golden Gate',
      category: 'Lugar',
      aliases: ['golden gate', 'ponte golden gate'],
      clues: [
        'Sou uma obra de engenharia localizada nos Estados Unidos.',
        'Minha construção ajudou a conectar áreas separadas por águas.',
        'Sou frequentemente fotografada por turistas.',
        'Tenho uma cor alaranjada bastante reconhecível.',
        'Atravesso o estreito que liga a baía de São Francisco ao oceano Pacífico.',
      ],
    ),
  ];

  late List<RoomPlayer> _players;
  late List<PerfilSecretoCard> _deck;
  final Map<String, int> _scores = {};
  final Set<String> _submitted = {};
  int _roundIndex = 0;
  int _clueIndex = 0;
  String? _roundWinnerId;
  bool _roundDone = false;
  bool _matchDone = false;
  String _result = 'Leiam as pistas e tentem descobrir o perfil.';
  String? _lastCorrectName;

  @override
  String get gameId => 'perfil-secreto';
  @override
  String get title => 'Perfil Secreto';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 8;
  @override
  bool get isFinished => _matchDone;

  PerfilSecretoCard get _currentCard => _deck[_roundIndex];

  @override
  void start(List<RoomPlayer> players) {
    _players = List<RoomPlayer>.from(players);
    _deck = cards.toList()..shuffle(_random);
    _scores
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, 0)));
    _roundIndex = 0;
    _clueIndex = 0;
    _roundWinnerId = null;
    _roundDone = false;
    _matchDone = false;
    _submitted.clear();
    _result = 'Leiam as pistas e tentem descobrir o perfil.';
    _lastCorrectName = null;
  }

  String _normalize(String value) {
    var result = value.toLowerCase().trim();
    const substitutions = {
      'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
      'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
      'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
      'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
      'ç': 'c',
    };
    for (final entry in substitutions.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    return result.replaceAll(RegExp(r'[^a-z0-9 ]'), '').replaceAll(RegExp(r'\s+'), ' ');
  }

  bool _matches(String guess) {
    final candidate = _normalize(guess);
    if (candidate == _normalize(_currentCard.answer)) return true;
    return _currentCard.aliases.any((alias) => candidate == _normalize(alias));
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final player = _players.firstWhere((entry) => entry.id == playerId);
    return {
      'gameId': gameId,
      'phase': _matchDone ? 'finished' : (_roundDone ? 'round_finished' : 'playing'),
      'round': _roundIndex + 1,
      'totalRounds': totalRounds,
      'category': _currentCard.category,
      'clueNumber': _clueIndex + 1,
      'totalClues': _currentCard.clues.length,
      'clues': _currentCard.clues.take(_clueIndex + 1).toList(),
      'mySubmitted': _submitted.contains(playerId),
      'isHost': player.isHost,
      'canAdvance': player.isHost && _roundDone && !_matchDone,
      'answer': _roundDone ? _currentCard.answer : null,
      'roundWinnerId': _roundWinnerId,
      'roundWinnerName': _roundWinnerId == null
          ? null
          : _players.firstWhere((entry) => entry.id == _roundWinnerId).name,
      'lastCorrectName': _lastCorrectName,
      'result': _result,
      'players': [
        for (final entry in _players)
          {
            'id': entry.id,
            'name': entry.name,
            'score': _scores[entry.id] ?? 0,
            'isMe': entry.id == playerId,
            'submitted': _submitted.contains(entry.id),
          },
      ],
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.any((entry) => entry.id == playerId)) return 'Você não está nesta partida.';
    if (isFinished) return 'A partida já terminou.';

    if (action['kind'] == 'guess') {
      if (_roundDone) return 'Esta rodada já terminou.';
      if (_submitted.contains(playerId)) return 'Você já tentou nesta pista. Aguarde a próxima.';
      final guess = action['answer'];
      if (guess is! String || guess.trim().isEmpty || guess.length > 80) {
        return 'Digite um palpite válido.';
      }
      _submitted.add(playerId);
      if (_matches(guess)) {
        _roundWinnerId = playerId;
        final points = (_currentCard.clues.length - _clueIndex) * 10;
        _scores[playerId] = (_scores[playerId] ?? 0) + points;
        _roundDone = true;
        _lastCorrectName = _players.firstWhere((entry) => entry.id == playerId).name;
        _result = _lastCorrectName! + ' acertou e recebeu ' + points.toString() + ' pontos.';
        return null;
      }

      _result = _players.firstWhere((entry) => entry.id == playerId).name +
          ' já enviou um palpite nesta pista.';
      if (_submitted.length == _players.length) {
        if (_clueIndex + 1 >= _currentCard.clues.length) {
          _roundDone = true;
          _result = 'As pistas terminaram. O perfil era ' + _currentCard.answer + '.';
        } else {
          _clueIndex++;
          _submitted.clear();
          _result = 'Nova pista revelada. Agora vale menos pontos.';
        }
      }
      return null;
    }

    if (action['kind'] == 'advance') {
      final player = _players.firstWhere((entry) => entry.id == playerId);
      if (!player.isHost) return 'Somente o anfitrião pode avançar a rodada.';
      if (!_roundDone) return 'A rodada ainda está em andamento.';
      if (_roundIndex + 1 >= totalRounds) {
        _matchDone = true;
        _result = 'Partida encerrada. Confira o placar final.';
        return null;
      }
      _roundIndex++;
      _clueIndex = 0;
      _roundWinnerId = null;
      _roundDone = false;
      _submitted.clear();
      _lastCorrectName = null;
      _result = 'Novo perfil! A primeira pista já está disponível.';
      return null;
    }
    return 'Ação desconhecida.';
  }
}
