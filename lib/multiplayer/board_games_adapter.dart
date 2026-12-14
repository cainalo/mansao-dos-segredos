/// Jogos de tabuleiro originais da Turmora: perseguição, conquista e dedução.
library;

// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:math';

import 'room.dart';
import '../game/quiz_content.dart';
import '../game/word_content.dart';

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


/// Jogo econômico de tabuleiro: comprar propriedades, cobrar aluguel e
/// construir melhorias. A partida termina após oito voltas de cada jogador.
class ImperioUrbanoAdapter extends GameAdapter {
  ImperioUrbanoAdapter({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  static const int roundsPerPlayer = 8;
  static const int startingMoney = 1500;
  static const int houseLimit = 3;
  static const int houseBaseCost = 80;

  static const List<String> tiles = [
    'Saída', 'Praça das Flores', 'Mercado Velho', 'Imposto Municipal',
    'Estação Central', 'Alameda das Artes', 'Sorte ou Azar', 'Jardim do Sol',
    'Porto dos Ventos', 'Fundo da Cidade', 'Rua das Oficinas', 'Bairro das Palmeiras',
    'Pedágio Urbano', 'Avenida Imperial', 'Centro Financeiro', 'Sorte ou Azar',
    'Parque das Nações', 'Distrito das Torres', 'Banco Comunitário', 'Estação Norte',
    'Taxa de Serviços', 'Praia do Farol', 'Cidade Histórica', 'Praça da Vitória',
  ];

  static const Map<int, Map<String, Object>> properties = {
    1: {'price': 120, 'rent': 14, 'group': 'Bronze'},
    2: {'price': 140, 'rent': 18, 'group': 'Bronze'},
    4: {'price': 220, 'rent': 28, 'group': 'Estações'},
    5: {'price': 180, 'rent': 22, 'group': 'Azul'},
    7: {'price': 200, 'rent': 26, 'group': 'Azul'},
    8: {'price': 240, 'rent': 30, 'group': 'Estações'},
    10: {'price': 260, 'rent': 34, 'group': 'Verde'},
    11: {'price': 280, 'rent': 36, 'group': 'Verde'},
    13: {'price': 320, 'rent': 42, 'group': 'Dourado'},
    14: {'price': 350, 'rent': 48, 'group': 'Dourado'},
    16: {'price': 380, 'rent': 56, 'group': 'Violeta'},
    17: {'price': 400, 'rent': 60, 'group': 'Violeta'},
    19: {'price': 250, 'rent': 32, 'group': 'Estações'},
    21: {'price': 440, 'rent': 66, 'group': 'Coral'},
    22: {'price': 470, 'rent': 70, 'group': 'Coral'},
  };

  late List<RoomPlayer> _players;
  final Map<String, int> _money = {};
  final Map<String, int> _positions = {};
  final Map<int, String> _owners = {};
  final Map<int, int> _houses = {};
  final Set<String> _bankrupt = {};
  int _turnIndex = 0;
  int _turnCount = 0;
  int _diceOne = 0;
  int _diceTwo = 0;
  int? _pendingProperty;
  String _phase = 'roll';
  String _result = 'A partida começou. Lance os dados para movimentar sua peça.';
  String? _winnerId;

  @override
  String get gameId => 'imperio-urbano';
  @override
  String get title => 'Império Urbano';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 6;
  @override
  bool get isFinished => _winnerId != null;

  String get _currentId => _players[_turnIndex].id;
  int get _turnLimit => _players.length * roundsPerPlayer;

  int _netWorth(String playerId) {
    var total = _money[playerId] ?? 0;
    for (final entry in _owners.entries) {
      if (entry.value == playerId) {
        final price = properties[entry.key]?['price'] as int? ?? 0;
        total += price + (_houses[entry.key] ?? 0) * houseBaseCost;
      }
    }
    return total;
  }

  List<RoomPlayer> get _activePlayers =>
      _players.where((player) => !_bankrupt.contains(player.id)).toList();

  String? _ownerName(int tile) {
    final id = _owners[tile];
    if (id == null) return null;
    return _players.firstWhere((player) => player.id == id).name;
  }

  void _endByWorth() {
    final candidates = _activePlayers.isEmpty ? _players : _activePlayers;
    candidates.sort((a, b) => _netWorth(b.id).compareTo(_netWorth(a.id)));
    _winnerId = candidates.first.id;
    _phase = 'finished';
    _result = candidates.first.name + ' venceu com patrimônio de ' +
        _netWorth(candidates.first.id).toString() + ' moedas.';
  }

  void _bankruptPlayer(String playerId, {String? creditorId}) {
    final remaining = _money[playerId] ?? 0;
    if (creditorId != null && _money.containsKey(creditorId)) {
      _money[creditorId] = (_money[creditorId] ?? 0) + remaining;
    }
    _money[playerId] = 0;
    _bankrupt.add(playerId);
    for (final tile in _owners.keys.toList()) {
      if (_owners[tile] == playerId) {
        if (creditorId == null) {
          _owners.remove(tile);
          _houses.remove(tile);
        } else {
          _owners[tile] = creditorId;
        }
      }
    }
    _result = _players.firstWhere((player) => player.id == playerId).name +
        ' declarou falência e saiu da disputa.';
    if (_activePlayers.length <= 1) {
      _endByWorth();
    } else {
      _advanceTurn();
      _phase = 'roll';
      _pendingProperty = null;
    }
  }

  void _advanceTurn() {
    if (_activePlayers.isEmpty) {
      _endByWorth();
      return;
    }
    var next = _turnIndex;
    do {
      next = (next + 1) % _players.length;
    } while (_bankrupt.contains(_players[next].id));
    _turnIndex = next;
  }

  @override
  void start(List<RoomPlayer> players) {
    _players = List<RoomPlayer>.from(players);
    _money
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, startingMoney)));
    _positions
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, 0)));
    _owners.clear();
    _houses.clear();
    _bankrupt.clear();
    _turnIndex = 0;
    _turnCount = 0;
    _diceOne = 0;
    _diceTwo = 0;
    _pendingProperty = null;
    _phase = 'roll';
    _winnerId = null;
    _result = 'A partida começou. Lance os dados para movimentar sua peça.';
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final current = _currentId == playerId;
    final assets = [
      for (final entry in properties.entries)
        if (_owners[entry.key] == playerId)
          {
            'index': entry.key,
            'name': tiles[entry.key],
            'houses': _houses[entry.key] ?? 0,
            'rent': (entry.value['rent'] as int) * (1 + (_houses[entry.key] ?? 0)),
          },
    ];
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': ((_turnCount ~/ _players.length) + 1).clamp(1, roundsPerPlayer),
      'roundLimit': roundsPerPlayer,
      'turnCount': _turnCount,
      'turnLimit': _turnLimit,
      'currentPlayerId': _currentId,
      'currentPlayerName': _players[_turnIndex].name,
      'isMyTurn': current && !isFinished,
      'canRoll': current && _phase == 'roll' && !isFinished,
      'canBuy': current && _phase == 'purchase' && !isFinished,
      'canPass': current && _phase == 'purchase' && !isFinished,
      'canEndTurn': current && _phase == 'turn_end' && !isFinished,
      'canBuild': current && _phase == 'turn_end' && assets.any((asset) => (asset['houses'] as int) < houseLimit),
      'myMoney': _money[playerId] ?? 0,
      'myNetWorth': _netWorth(playerId),
      'myAssets': assets,
      'pendingProperty': _pendingProperty == null ? null : {
        'index': _pendingProperty,
        'name': tiles[_pendingProperty!],
        'price': properties[_pendingProperty!]!['price'],
        'rent': properties[_pendingProperty!]!['rent'],
      },
      'buildCost': houseBaseCost,
      'houseLimit': houseLimit,
      'dice': [_diceOne, _diceTwo],
      'result': _result,
      'winnerId': _winnerId,
      'winnerName': _winnerId == null ? null : _players.firstWhere((player) => player.id == _winnerId).name,
      'tiles': [
        for (var index = 0; index < tiles.length; index++)
          {
            'index': index,
            'name': tiles[index],
            'isProperty': properties.containsKey(index),
            'price': properties[index]?['price'],
            'rent': properties[index]?['rent'],
            'group': properties[index]?['group'],
            'ownerId': _owners[index],
            'ownerName': _ownerName(index),
            'houses': _houses[index] ?? 0,
            'type': _tileType(index),
          },
      ],
      'players': [
        for (final player in _players)
          {
            'id': player.id,
            'name': player.name,
            'money': _money[player.id] ?? 0,
            'netWorth': _netWorth(player.id),
            'position': _positions[player.id] ?? 0,
            'isMe': player.id == playerId,
            'bankrupt': _bankrupt.contains(player.id),
          },
      ],
    };
  }

  String _tileType(int index) {
    if (properties.containsKey(index)) return 'property';
    if (index == 0) return 'start';
    if ([3, 12, 20].contains(index)) return 'tax';
    if ([6, 15].contains(index)) return 'chance';
    if ([9, 18, 23].contains(index)) return 'fund';
    return 'special';
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (isFinished) return 'A partida já terminou.';
    if (!_players.any((player) => player.id == playerId)) return 'Você não está nesta partida.';
    if (_currentId != playerId) return 'Aguarde sua vez.';
    if (_bankrupt.contains(playerId)) return 'Você já saiu da disputa.';

    final kind = action['kind'];
    if (kind == 'roll') {
      if (_phase != 'roll') return 'Você já lançou os dados nesta rodada.';
      _diceOne = _random.nextInt(6) + 1;
      _diceTwo = _random.nextInt(6) + 1;
      final steps = _diceOne + _diceTwo;
      final before = _positions[playerId] ?? 0;
      final after = (before + steps) % tiles.length;
      if (before + steps >= tiles.length) {
        _money[playerId] = (_money[playerId] ?? 0) + 200;
      }
      _positions[playerId] = after;
      _pendingProperty = null;

      if (properties.containsKey(after)) {
        final ownerId = _owners[after];
        if (ownerId == null) {
          final price = properties[after]!['price'] as int;
          if ((_money[playerId] ?? 0) >= price) {
            _pendingProperty = after;
            _phase = 'purchase';
            _result = 'Você chegou a ' + tiles[after] + '. Deseja comprar esta propriedade?';
          } else {
            _phase = 'turn_end';
            _result = 'Você chegou a ' + tiles[after] + ', mas não tem moedas suficientes para comprar.';
          }
        } else if (ownerId != playerId) {
          final rent = (properties[after]!['rent'] as int) * (1 + (_houses[after] ?? 0));
          if ((_money[playerId] ?? 0) < rent) {
            _bankruptPlayer(playerId, creditorId: ownerId);
          } else {
            _money[playerId] = (_money[playerId] ?? 0) - rent;
            _money[ownerId] = (_money[ownerId] ?? 0) + rent;
            _phase = 'turn_end';
            _result = 'Você pagou ' + rent.toString() + ' moedas de aluguel a ' +
                _players.firstWhere((player) => player.id == ownerId).name + '.';
          }
        } else {
          _phase = 'turn_end';
          _result = 'Você chegou à sua propriedade ' + tiles[after] + '.';
        }
      } else if ([3, 12, 20].contains(after)) {
        final tax = after == 3 ? 100 : (after == 12 ? 150 : 90);
        if ((_money[playerId] ?? 0) < tax) {
          _bankruptPlayer(playerId);
        } else {
          _money[playerId] = (_money[playerId] ?? 0) - tax;
          _phase = 'turn_end';
          _result = 'Taxa municipal: você pagou ' + tax.toString() + ' moedas.';
        }
      } else if ([9, 18, 23].contains(after)) {
        final bonus = after == 9 ? 120 : (after == 18 ? 160 : 80);
        _money[playerId] = (_money[playerId] ?? 0) + bonus;
        _phase = 'turn_end';
        _result = 'O fundo da cidade creditou ' + bonus.toString() + ' moedas.';
      } else if ([6, 15].contains(after)) {
        const events = [
          {'amount': 120, 'message': 'Um investimento local deu certo.'},
          {'amount': -80, 'message': 'Uma reforma emergencial pesou no orçamento.'},
          {'amount': 180, 'message': 'Você recebeu um prêmio por inovação.'},
          {'amount': -120, 'message': 'Uma despesa inesperada chegou.'},
          {'amount': 60, 'message': 'Um antigo contrato rendeu dividendos.'},
        ];
        final event = events[_random.nextInt(events.length)];
        final amount = event['amount'] as int;
        if (amount < 0 && (_money[playerId] ?? 0) < -amount) {
          _bankruptPlayer(playerId);
        } else {
          _money[playerId] = (_money[playerId] ?? 0) + amount;
          _phase = 'turn_end';
          _result = (event['message'] as String) + ' Variação: ' +
              (amount > 0 ? '+' : '') + amount.toString() + ' moedas.';
        }
      } else {
        _phase = 'turn_end';
        _result = after == 0 ? 'Você parou na Saída.' : 'Esta casa não exige pagamento.';
      }
      return null;
    }

    if (kind == 'buy') {
      if (_phase != 'purchase' || _pendingProperty == null) return 'Não há propriedade disponível para compra.';
      final tile = _pendingProperty!;
      final price = properties[tile]!['price'] as int;
      if ((_money[playerId] ?? 0) < price) return 'Saldo insuficiente para comprar.';
      _money[playerId] = (_money[playerId] ?? 0) - price;
      _owners[tile] = playerId;
      _houses[tile] = 0;
      _pendingProperty = null;
      _phase = 'turn_end';
      _result = 'Você comprou ' + tiles[tile] + ' por ' + price.toString() + ' moedas.';
      return null;
    }

    if (kind == 'pass') {
      if (_phase != 'purchase' || _pendingProperty == null) return 'Não há compra pendente.';
      _result = 'Você decidiu não comprar ' + tiles[_pendingProperty!] + '.';
      _pendingProperty = null;
      _phase = 'turn_end';
      return null;
    }

    if (kind == 'build') {
      if (_phase != 'turn_end') return 'Construa depois de resolver a casa onde parou.';
      final tile = action['tile'];
      if (tile is! int || _owners[tile] != playerId || !properties.containsKey(tile)) {
        return 'Escolha uma propriedade sua.';
      }
      final houses = _houses[tile] ?? 0;
      if (houses >= houseLimit) return 'Esta propriedade já atingiu o limite de melhorias.';
      final cost = houseBaseCost + houses * 40;
      if ((_money[playerId] ?? 0) < cost) return 'Saldo insuficiente para construir.';
      _money[playerId] = (_money[playerId] ?? 0) - cost;
      _houses[tile] = houses + 1;
      _result = 'Melhoria construída em ' + tiles[tile] + '. O aluguel aumentou.';
      return null;
    }

    if (kind == 'end_turn') {
      if (_phase != 'turn_end') return 'Resolva a compra pendente antes de encerrar o turno.';
      _turnCount++;
      if (_turnCount >= _turnLimit || _activePlayers.length <= 1) {
        _endByWorth();
      } else {
        _advanceTurn();
        _phase = 'roll';
        _pendingProperty = null;
        _result = 'Vez de ' + _players[_turnIndex].name + '.';
      }
      return null;
    }
    return 'Ação desconhecida.';
  }
}


/// Aventura cooperativa em oito etapas. A equipe compartilha vida,
/// provisões e bússolas; todos vencem ou perdem juntos.
class GrandeExpedicaoAdapter extends GameAdapter {
  GrandeExpedicaoAdapter({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  static const int maxHealth = 8;
  static const int startingSupplies = 12;
  static const int startingCompasses = 2;

  static const List<Map<String, Object>> encounters = [
    {
      'name': 'A trilha das árvores antigas',
      'region': 'Floresta de Nym',
      'story': 'A mata fechada esconde a trilha original. Marcas antigas surgem entre as raízes e a neblina muda de direção.',
      'challenge': 'Encontrar a passagem antes que a noite caia.',
      'difficulty': 3,
      'success': 'Vocês encontraram uma passagem protegida pelas árvores. A equipe avançou sem se perder.',
      'failure': 'A trilha termina num terreno alagado. A equipe perde tempo e alguns suprimentos.',
    },
    {
      'name': 'A travessia do Rio Cinzento',
      'region': 'Rio Cinzento',
      'story': 'A correnteza aumentou durante a madrugada. A antiga ponte está partida e as pedras submersas são escorregadias.',
      'challenge': 'Atravessar o rio com todo o equipamento.',
      'difficulty': 4,
      'success': 'Uma travessia bem coordenada levou todos à outra margem.',
      'failure': 'A correnteza arrastou parte das provisões e a equipe precisou recuar.',
    },
    {
      'name': 'O observatório esquecido',
      'region': 'Colinas de Arkan',
      'story': 'No alto das colinas, um observatório abandonado guarda mapas celestes e mecanismos enferrujados.',
      'challenge': 'Reativar o mecanismo que revela a rota.',
      'difficulty': 4,
      'success': 'O mecanismo voltou a funcionar e revelou uma rota segura até as ruínas.',
      'failure': 'O mecanismo travou e uma descarga atingiu o grupo durante a tentativa.',
    },
    {
      'name': 'A garganta de pedra',
      'region': 'Desfiladeiro Rubro',
      'story': 'Paredões estreitos deixam pouco espaço para manobrar. O vento sopra forte e há sinais de deslizamento recente.',
      'challenge': 'Passar pelo desfiladeiro sem perder a carga.',
      'difficulty': 5,
      'success': 'A equipe encontrou apoio firme nas rochas e atravessou o desfiladeiro.',
      'failure': 'Pedras se soltaram do paredão. A equipe escapou, mas saiu ferida.',
    },
    {
      'name': 'As galerias submersas',
      'region': 'Templo das Marés',
      'story': 'Corredores inundados levam ao interior do templo. Inscrições indicam que a água sobe em ciclos.',
      'challenge': 'Abrir a comporta no momento certo.',
      'difficulty': 4,
      'success': 'A comporta se abriu e revelou o caminho para a câmara central.',
      'failure': 'A água subiu antes da hora e obrigou todos a voltar para uma área seca.',
    },
    {
      'name': 'A câmara dos símbolos',
      'region': 'Templo das Marés',
      'story': 'Quatro símbolos estão gravados na porta de bronze. O padrão parece misturar astronomia e antigas rotas marítimas.',
      'challenge': 'Interpretar os símbolos e destrancar a porta.',
      'difficulty': 5,
      'success': 'Os símbolos formaram uma sequência coerente. A porta se abriu sem disparar as armadilhas.',
      'failure': 'O mecanismo acionou uma defesa antiga e a equipe teve de se proteger.',
    },
    {
      'name': 'O guardião de obsidiana',
      'region': 'Câmara Central',
      'story': 'Uma figura de pedra protege o artefato. Ela desperta quando a equipe se aproxima do pedestal.',
      'challenge': 'Superar o guardião e alcançar o artefato.',
      'difficulty': 5,
      'success': 'A equipe encontrou o ponto fraco do guardião e recuperou o artefato.',
      'failure': 'O guardião bloqueou a passagem. A equipe recuou, ferida, mas ainda pode tentar novamente.',
    },
    {
      'name': 'O caminho de volta',
      'region': 'Rota de Retorno',
      'story': 'O artefato está seguro, mas a expedição precisa atravessar a última passagem antes que a tempestade alcance o vale.',
      'challenge': 'Concluir a jornada e regressar em segurança.',
      'difficulty': 4,
      'success': 'A equipe regressou com o artefato e concluiu a expedição.',
      'failure': 'A tempestade fechou a passagem. A equipe precisa reunir forças para uma última tentativa.',
    },
  ];

  late List<RoomPlayer> _players;
  int _currentIndex = 0;
  int _stage = 0;
  int _health = maxHealth;
  int _supplies = startingSupplies;
  int _compasses = startingCompasses;
  int _preparedBonus = 0;
  int _relics = 0;
  int _lastDie = 0;
  int _lastBonus = 0;
  int _lastTarget = 0;
  String _lastRoute = '';
  String _phase = 'playing';
  String _result = 'A equipe está pronta. Escolham como enfrentar cada etapa.';
  String? _winnerText;

  @override
  String get gameId => 'grande-expedicao';
  @override
  String get title => 'A Grande Expedição';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 6;
  @override
  bool get isFinished => _phase != 'playing';

  String get _currentId => _players[_currentIndex].id;
  Map<String, Object> get _encounter => encounters[_stage.clamp(0, encounters.length - 1).toInt()];

  void _advancePlayer() {
    _currentIndex = (_currentIndex + 1) % _players.length;
  }

  @override
  void start(List<RoomPlayer> players) {
    _players = List<RoomPlayer>.from(players);
    _currentIndex = 0;
    _stage = 0;
    _health = maxHealth;
    _supplies = startingSupplies;
    _compasses = startingCompasses;
    _preparedBonus = 0;
    _relics = 0;
    _lastDie = 0;
    _lastBonus = 0;
    _lastTarget = 0;
    _lastRoute = '';
    _phase = 'playing';
    _result = 'A equipe está pronta. Escolham como enfrentar cada etapa.';
    _winnerText = null;
  }

  @override
  Map<String, Object?> viewFor(String playerId) => {
    'gameId': gameId,
    'phase': _phase,
    'stage': (_stage + 1).clamp(1, encounters.length),
    'totalStages': encounters.length,
    'stageName': _encounter['name'],
    'region': _encounter['region'],
    'story': _encounter['story'],
    'challenge': _encounter['challenge'],
    'difficulty': _encounter['difficulty'],
    'health': _health,
    'maxHealth': maxHealth,
    'supplies': _supplies,
    'relics': _relics,
    'compasses': _compasses,
    'preparedBonus': _preparedBonus,
    'hasPrepared': _preparedBonus > 0,
    'lastDie': _lastDie,
    'lastBonus': _lastBonus,
    'lastTarget': _lastTarget,
    'lastRoute': _lastRoute,
    'isMyTurn': _currentId == playerId && !isFinished,
    'canExplore': _currentId == playerId && !isFinished && _supplies > 0,
    'canRest': _currentId == playerId && !isFinished && _health < maxHealth && _supplies >= 2,
    'canPrepare': _currentId == playerId && !isFinished && _compasses > 0 && _preparedBonus == 0,
    'currentPlayerName': _players[_currentIndex].name,
    'result': _result,
    'winnerText': _winnerText,
    'players': [
      for (final player in _players)
        {
          'id': player.id,
          'name': player.name,
          'isMe': player.id == playerId,
          'isCurrent': player.id == _currentId,
        },
    ],
    'routeLog': [
      for (var index = 0; index < _stage; index++)
        {'name': encounters[index]['name'], 'completed': true},
      if (_phase == 'playing')
        {'name': _encounter['name'], 'completed': false},
    ],
  };

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (isFinished) return 'A expedição já terminou.';
    if (!_players.any((player) => player.id == playerId)) return 'Você não está nesta expedição.';
    if (_currentId != playerId) return 'Aguarde sua vez de decidir pela equipe.';

    final kind = action['kind'];
    if (kind == 'prepare') {
      if (_compasses <= 0 || _preparedBonus > 0) return 'Não há outra bússola disponível agora.';
      _compasses--;
      _preparedBonus = 2;
      _result = _players[_currentIndex].name + ' preparou a bússola. O próximo teste recebe +2.';
      return null;
    }

    if (kind == 'rest') {
      if (_health >= maxHealth) return 'A equipe já está com a vitalidade completa.';
      if (_supplies < 2) return 'A equipe não tem provisões suficientes para descansar.';
      _supplies -= 2;
      _health = (_health + 2).clamp(0, maxHealth).toInt();
      _preparedBonus = 0;
      _result = _players[_currentIndex].name + ' organizou um descanso. A equipe recuperou vitalidade.';
      _advancePlayer();
      return null;
    }

    if (kind == 'explore') {
      if (_supplies <= 0) return 'A equipe ficou sem provisões.';
      final route = action['route'];
      if (route != 'safe' && route != 'daring') return 'Escolha uma rota válida.';
      final encounter = _encounter;
      final baseDifficulty = encounter['difficulty'] as int;
      final target = baseDifficulty + (route == 'daring' ? 2 : 0);
      final bonus = _preparedBonus;
      final die = _random.nextInt(6) + 1;
      final total = die + bonus;
      _supplies--;
      _lastDie = die;
      _lastBonus = bonus;
      _lastTarget = target;
      _lastRoute = route as String;
      _preparedBonus = 0;

      if (total >= target) {
        _relics += route == 'daring' ? 2 : 1;
        _stage++;
        _result = encounter['success'] as String;
        _result += route == 'daring' ? ' A rota ousada rendeu duas relíquias.' : ' A equipe recuperou uma relíquia.';
        if (_stage >= encounters.length) {
          _phase = 'won';
          _winnerText = 'A expedição foi concluída';
          _result = 'A equipe recuperou o artefato e regressou em segurança com ' + _relics.toString() + ' relíquias.';
        } else if (_supplies <= 0) {
          _phase = 'lost';
          _winnerText = 'A equipe ficou sem provisões';
          _result += ' Sem provisões para continuar, a expedição foi encerrada.';
        }
      } else {
        _health = (_health - 1).clamp(0, maxHealth).toInt();
        _result = encounter['failure'] as String;
        if (_health <= 0 || _supplies <= 0) {
          _phase = 'lost';
          _winnerText = _health <= 0 ? 'A equipe não resistiu' : 'A equipe ficou sem provisões';
          _result += ' A expedição chegou ao fim.';
        }
      }
      if (!isFinished) _advancePlayer();
      return null;
    }
    return 'Ação desconhecida.';
  }
}


/// Quiz de conhecimento competitivo: todos recebem a mesma pergunta,
/// respondem em seus celulares e veem a correção quando a sala inteira votar.
class QuizClassicoAdapter extends GameAdapter {
  QuizClassicoAdapter({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  static const int totalRounds = 10;

  late List<RoomPlayer> _players;
  late List<MapEntry<String, QuizQuestion>> _deck;
  final Map<String, int> _scores = {};
  final Map<String, int> _streaks = {};
  final Map<String, int> _answers = {};
  int _round = 0;
  String _phase = 'answering';
  String _result = 'Prepare-se para a primeira pergunta.';

  @override
  String get gameId => 'quiz-classico';
  @override
  String get title => 'Quiz Clássico';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 8;
  @override
  bool get isFinished => _phase == 'finished';

  MapEntry<String, QuizQuestion> get _currentQuestion => _deck[_round];

  @override
  void start(List<RoomPlayer> players) {
    _players = List<RoomPlayer>.from(players);
    final all = <MapEntry<String, QuizQuestion>>[
      for (final entry in quizBank.entries)
        for (final question in entry.value)
          MapEntry(entry.key, question),
    ]..shuffle(_random);
    _deck = all.take(totalRounds).toList();
    _scores
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, 0)));
    _streaks
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, 0)));
    _answers.clear();
    _round = 0;
    _phase = 'answering';
    _result = 'A primeira pergunta está no ar. Respondam antes que a sala revele a correção.';
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final reveal = _phase == 'reveal' || _phase == 'finished';
    final question = _currentQuestion.value;
    final me = _players.firstWhere((player) => player.id == playerId);
    final submitted = _answers.containsKey(playerId);
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round + 1,
      'totalRounds': totalRounds,
      'category': _currentQuestion.key,
      'prompt': question.prompt,
      'options': question.options,
      'isMyTurn': _phase == 'answering' && !submitted,
      'hasAnswered': submitted,
      'myAnswer': _answers[playerId],
      'correctAnswer': reveal ? question.answer : null,
      'fact': reveal ? question.fact : null,
      'isHost': me.isHost,
      'canAdvance': me.isHost && reveal && !isFinished,
      'result': _result,
      'players': [
        for (final player in _players)
          {
            'id': player.id,
            'name': player.name,
            'score': _scores[player.id] ?? 0,
            'streak': _streaks[player.id] ?? 0,
            'hasAnswered': _answers.containsKey(player.id),
            'answer': reveal ? _answers[player.id] : null,
            'correct': reveal ? _answers[player.id] == question.answer : null,
            'isMe': player.id == playerId,
          },
      ],
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.any((player) => player.id == playerId)) {
      return 'Você não está nesta partida.';
    }
    if (isFinished) return 'A partida já terminou.';

    if (action['kind'] == 'answer') {
      if (_phase != 'answering') return 'Aguarde a revelação da resposta.';
      if (_answers.containsKey(playerId)) return 'Você já respondeu esta pergunta.';
      final selected = action['choice'];
      if (selected is! int || selected < 0 || selected >= _currentQuestion.value.options.length) {
        return 'Escolha uma alternativa válida.';
      }
      _answers[playerId] = selected;
      if (selected == _currentQuestion.value.answer) {
        final streak = _streaks[playerId] ?? 0;
        _scores[playerId] = (_scores[playerId] ?? 0) + 100 + min(75, streak * 25);
        _streaks[playerId] = streak + 1;
      } else {
        _streaks[playerId] = 0;
      }
      if (_answers.length == _players.length) {
        _phase = 'reveal';
        _result = 'Todos responderam. A resposta correta foi revelada.';
      } else {
        _result = _players.firstWhere((player) => player.id == playerId).name +
            ' enviou a resposta. Aguardando os demais jogadores.';
      }
      return null;
    }

    if (action['kind'] == 'advance') {
      final player = _players.firstWhere((entry) => entry.id == playerId);
      if (!player.isHost) return 'Somente o anfitrião pode avançar a rodada.';
      if (_phase != 'reveal') return 'Todos precisam responder antes de avançar.';
      if (_round + 1 >= totalRounds) {
        _phase = 'finished';
        _result = 'As dez perguntas foram concluídas. Confira a classificação final.';
        return null;
      }
      _round++;
      _answers.clear();
      _phase = 'answering';
      _result = 'Nova pergunta! Todos podem responder novamente.';
      return null;
    }
    return 'Ação desconhecida.';
  }
}


/// Forca cooperativa: os participantes compartilham a palavra e tentam
/// resolvê-la antes de esgotar as oito tentativas da equipe.
class ForcaCooperativaAdapter extends GameAdapter {
  ForcaCooperativaAdapter({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  static const int maxMistakes = 8;

  late List<RoomPlayer> _players;
  late WordPuzzle _puzzle;
  final Set<String> _usedLetters = {};
  final Map<String, int> _scores = {};
  int _mistakes = 0;
  int _turnIndex = 0;
  String _phase = 'playing';
  String _result = 'A palavra está escondida. A equipe deve descobrir uma letra por vez.';

  @override
  String get gameId => 'forca-cooperativa';
  @override
  String get title => 'Forca Cooperativa';
  @override
  int get minPlayers => 2;
  @override
  int get maxPlayers => 8;
  @override
  bool get isFinished => _phase == 'finished';

  String get _currentId => _players[_turnIndex].id;
  String get _word => _puzzle.word;

  @override
  void start(List<RoomPlayer> players) {
    _players = List<RoomPlayer>.from(players);
    _puzzle = wordBank[_random.nextInt(wordBank.length)];
    _usedLetters.clear();
    _scores
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, 0)));
    _mistakes = 0;
    _turnIndex = 0;
    _phase = 'playing';
    _result = 'A palavra está escondida. A equipe deve descobrir uma letra por vez.';
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final visible = _word.split('').map((letter) => _usedLetters.contains(letter) ? letter : '').toList();
    final done = isFinished;
    return {
      'gameId': gameId,
      'phase': _phase,
      'category': _puzzle.category,
      'hint': _puzzle.hint,
      'maskedWord': visible,
      'wordLength': _word.length,
      'usedLetters': _usedLetters.toList()..sort(),
      'mistakes': _mistakes,
      'maxMistakes': maxMistakes,
      'remainingMistakes': maxMistakes - _mistakes,
      'currentPlayerId': _currentId,
      'currentPlayerName': _players[_turnIndex].name,
      'isMyTurn': !done && _currentId == playerId,
      'canGuess': !done && _currentId == playerId,
      'result': _result,
      'answer': done ? _word : null,
      'won': done && _word.split('').every(_usedLetters.contains),
      'players': [
        for (final player in _players)
          {
            'id': player.id,
            'name': player.name,
            'score': _scores[player.id] ?? 0,
            'isMe': player.id == playerId,
            'isCurrent': player.id == _currentId && !done,
          },
      ],
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (isFinished) return 'A palavra já foi revelada.';
    if (!_players.any((player) => player.id == playerId)) return 'Você não está nesta partida.';
    if (_currentId != playerId) return 'Aguarde sua vez de escolher uma letra.';
    if (action['kind'] != 'guess') return 'Ação desconhecida.';

    final raw = action['letter'];
    if (raw is! String || raw.length != 1 || !RegExp(r'^[A-Z]$').hasMatch(raw)) {
      return 'Escolha uma letra de A a Z.';
    }
    if (_usedLetters.contains(raw)) return 'Essa letra já foi tentada.';

    _usedLetters.add(raw);
    final occurrences = _word.split('').where((letter) => letter == raw).length;
    if (occurrences > 0) {
      final points = occurrences * 2;
      _scores[playerId] = (_scores[playerId] ?? 0) + points;
      _result = _players.firstWhere((player) => player.id == playerId).name +
          ' acertou! A letra aparece ' + occurrences.toString() +
          (occurrences == 1 ? ' vez.' : ' vezes.') +
          ' +' + points.toString() + ' pontos.';
      if (_word.split('').every(_usedLetters.contains)) {
        _phase = 'finished';
        _result += ' A equipe descobriu a palavra!';
      }
    } else {
      _mistakes++;
      _result = _players.firstWhere((player) => player.id == playerId).name +
          ' tentou ' + raw + ', mas a letra não aparece na palavra.';
      if (_mistakes >= maxMistakes) {
        _phase = 'finished';
        _result += ' As tentativas terminaram.';
      }
    }

    if (!isFinished) _turnIndex = (_turnIndex + 1) % _players.length;
    return null;
  }
}
