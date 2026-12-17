/// Jogos de tabuleiro originais da Turmora: perseguição, conquista e dedução.
library;

// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:async';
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
    'Terminal',
    'Mercado',
    'Museu',
    'Ponte',
    'Estação',
    'Praça',
    'Arquivo',
    'Hotel',
    'Teatro',
    'Jardim',
    'Hospital',
    'Banco',
    'Cais',
    'Galeria',
    'Oficina',
    'Farol',
    'Universidade',
    'Docas',
    'Catedral',
    'Armazém',
  ];

  late List<RoomPlayer> _players;
  final Map<String, int> _positions = {};
  late String _fugitiveId;
  late List<String> _turnOrder;
  int _turnIndex = 0;
  int _fugitiveMoves = 0;
  int? _lastKnownPosition;
  int? _lastKnownAtMove;
  static const int sightingEvery = 3;
  // Mais investigadores = cerco mais rápido, então o fugitivo precisa
  // resistir menos rodadas: 1 investigador -> 14, 5 -> 10.
  int get roundLimit => 15 - (_players.length - 1);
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
    _result =
        'O fugitivo está escondido. Investigadores: coordenem os movimentos.';
    _fugitiveMoves = 0;
    _lastKnownPosition = null;
    _lastKnownAtMove = null;
    _turnIndex = 0;
    _fugitiveId = _players[_random.nextInt(_players.length)].id;
    final available = List<int>.generate(stations.length, (index) => index)
      ..shuffle(_random);
    for (var index = 0; index < _players.length; index++) {
      _positions[_players[index].id] = available[index];
    }
    _turnOrder = [
      _fugitiveId,
      ..._players
          .where((player) => player.id != _fugitiveId)
          .map((player) => player.id),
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
            // A identidade do fugitivo é pública (a ordem dos turnos a
            // revelaria de qualquer forma); o segredo é a posição.
            'role': player.id == _fugitiveId ? 'fugitivo' : 'detetive',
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
      'currentPlayerName': _players
          .firstWhere((p) => p.id == _currentPlayerId)
          .name,
      // Ficar parado é permitido: investigadores guardam saídas e o
      // fugitivo pode blefar sem mudar de estação.
      'availableMoves': isMyTurn && myPosition != null
          ? [myPosition, ...neighborsOf(myPosition)]
          : const <int>[],
      'round': (_fugitiveMoves + 1).clamp(1, roundLimit),
      'roundLimit': roundLimit,
      'movesRemaining': (roundLimit - _fugitiveMoves).clamp(0, roundLimit),
      'nextSightingIn': sightingEvery - (_fugitiveMoves % sightingEvery),
      'lastKnownAge': _lastKnownAtMove == null
          ? null
          : _fugitiveMoves - _lastKnownAtMove!,
      'fugitiveName': _players.firstWhere((p) => p.id == _fugitiveId).name,
      'objective': isFugitive
          ? 'Sobreviva ' +
                roundLimit.toString() +
                ' rodadas sem cair na mesma estação de um investigador. A cada ' +
                sightingEvery.toString() +
                ' movimentos sua posição é revelada.'
          : 'Capture o fugitivo terminando seu movimento na estação dele, antes que ele complete ' +
                roundLimit.toString() +
                ' rodadas.',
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
    if (destination is! int ||
        destination < 0 ||
        destination >= stations.length) {
      return 'Escolha uma estação válida.';
    }
    final current = _positions[playerId];
    if (current == null ||
        (destination != current &&
            !neighborsOf(current).contains(destination))) {
      return 'Essa estação não está ligada à sua posição.';
    }

    _positions[playerId] = destination;
    if (playerId == _fugitiveId) {
      _fugitiveMoves++;
      if (_players.any(
        (player) =>
            player.id != _fugitiveId && _positions[player.id] == destination,
      )) {
        _winner = 'detetives';
        _result =
            'O fugitivo foi alcançado na estação ' +
            stations[destination] +
            '.';
        return null;
      }
      if (_fugitiveMoves % sightingEvery == 0) {
        _lastKnownPosition = destination;
        _lastKnownAtMove = _fugitiveMoves;
        _result =
            'Avistamento confirmado na estação ' + stations[destination] + '.';
      } else {
        _result = 'O fugitivo mudou de estação sem deixar uma localização confirmada.';
      }
      if (_fugitiveMoves >= roundLimit) {
        _winner = 'fugitivo';
        _result =
            'O fugitivo resistiu às ' +
            roundLimit.toString() +
            ' rodadas e escapou da cidade.';
        return null;
      }
    } else if (destination == _positions[_fugitiveId]) {
      _winner = 'detetives';
      _result =
          'O fugitivo foi encontrado na estação ' + stations[destination] + '.';
      return null;
    } else {
      _result =
          _players.firstWhere((p) => p.id == playerId).name +
          (destination == current
              ? ' manteve posição em ' +
                    stations[destination] +
                    ', guardando a saída.'
              : ' avançou para ' + stations[destination] + '.');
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
    'Costa Norte',
    'Serra Alta',
    'Vale Verde',
    'Porto Real',
    'Campos do Leste',
    'Planície',
    'Cidade Velha',
    'Rio Fundo',
    'Península',
    'Bosque Sul',
    'Forte Rubro',
    'Ilhas Centrais',
  ];
  static const List<String> regions = [
    'Norte',
    'Norte',
    'Norte',
    'Norte',
    'Leste',
    'Leste',
    'Leste',
    'Leste',
    'Sul',
    'Sul',
    'Sul',
    'Sul',
  ];
  static const List<List<int>> neighbors = [
    [1, 4],
    [0, 2, 5],
    [1, 3, 6],
    [2, 7],
    [0, 5, 8],
    [1, 4, 6, 9],
    [2, 5, 7, 10],
    [3, 6, 11],
    [4, 9],
    [5, 8, 10],
    [6, 9, 11],
    [7, 10],
  ];
  static const List<int> playerColors = [
    0xFFE36B53,
    0xFF5B8ED1,
    0xFF65A77A,
    0xFFB17BC4,
    0xFFD2A84E,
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
  bool _isTie = false;
  static const int roundLimit = 20;
  static const int victoryTerritories = 10;

  /// Exército concentrado ataca melhor: 3+ tropas somam +1 ao dado,
  /// 5+ somam +2. Sem isso, um exército enorme tinha a mesma chance
  /// (15/36, empate da defesa) que um de 2 tropas.
  static int attackBonus(int troops) => troops >= 5 ? 2 : (troops >= 3 ? 1 : 0);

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
    // Sorteia quem fica com cada território (antes era fixo pela ordem,
    // favorecendo sempre os mesmos jogadores e geografias). Quem fica
    // com menos territórios começa com guarnições maiores, igualando o
    // total de tropas de todos.
    final assignment = List<int>.generate(
      territoryNames.length,
      (index) => index % players.length,
    )..shuffle(_random);
    _owners = assignment.cast<int?>();
    final counts = [for (var i = 0; i < players.length; i++) _ownedBy(i)];
    final minCount = counts.reduce(min);
    final maxCount = counts.reduce(max);
    _troops = List<int>.generate(
      territoryNames.length,
      (index) =>
          (maxCount > minCount && counts[_owners[index]!] == minCount) ? 3 : 2,
    );
    _turnIndex = 0;
    _round = 1;
    _phase = 'deploy';
    _winnerId = null;
    _fortified = false;
    _isTie = false;
    _lastAction =
        'Cada território começa com uma guarnição. Reforce suas fronteiras.';
    _beginTurn();
  }

  int _ownedBy(int index) => _owners.where((owner) => owner == index).length;

  int _regionBonus(int playerIndex) {
    var bonus = 0;
    for (var start = 0; start < 12; start += 4) {
      if (List<int>.generate(
        4,
        (offset) => start + offset,
      ).every((territory) => _owners[territory] == playerIndex)) {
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
    _reinforcements =
        max(2, _ownedBy(_turnIndex) ~/ 3) + _regionBonus(_turnIndex);
    _phase = 'deploy';
    _fortified = false;
  }

  void _finishByScore() {
    final sorted = List<int>.generate(_players.length, (index) => index)
      ..sort((a, b) {
        final territoryCompare = _ownedBy(b).compareTo(_ownedBy(a));
        if (territoryCompare != 0) return territoryCompare;
        final troopA = _troops
            .asMap()
            .entries
            .where((e) => _owners[e.key] == a)
            .fold<int>(0, (sum, e) => sum + e.value);
        final troopB = _troops
            .asMap()
            .entries
            .where((e) => _owners[e.key] == b)
            .fold<int>(0, (sum, e) => sum + e.value);
        return troopB.compareTo(troopA);
      });
    _winnerId = _players[sorted.first].id;
    _phase = 'finished';
    int troopsOf(int i) => _troops
        .asMap()
        .entries
        .where((e) => _owners[e.key] == i)
        .fold<int>(0, (sum, e) => sum + e.value);
    _isTie =
        sorted.length > 1 &&
        _ownedBy(sorted[0]) == _ownedBy(sorted[1]) &&
        troopsOf(sorted[0]) == troopsOf(sorted[1]);
    _lastAction = _isTie
        ? 'Empate técnico em territórios e tropas após ' +
              roundLimit.toString() +
              ' rodadas; o desempate foi pela ordem de comando.'
        : 'A campanha chegou ao limite de ' + roundLimit.toString() + ' rodadas. A vitória foi decidida por territórios e, no empate, por tropas.';
  }

  void _checkVictory() {
    for (var index = 0; index < _players.length; index++) {
      if (_ownedBy(index) >= victoryTerritories) {
        _winnerId = _players[index].id;
        _phase = 'finished';
        _lastAction =
            _players[index].name +
            ' controlou dez territórios e venceu a campanha.';
        return;
      }
    }
    final active = List<int>.generate(
      _players.length,
      (index) => index,
    ).where((index) => _ownedBy(index) > 0).toList();
    if (active.length == 1) {
      _winnerId = _players[active.first].id;
      _phase = 'finished';
      _lastAction =
          _players[active.first].name + ' conquistou todas as fronteiras.';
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
      'roundLimit': roundLimit,
      'victoryTerritories': victoryTerritories,
      'isTie': _isTie,
      'myRegionBonus': me < 0 ? 0 : _regionBonus(me),
      'objective':
          'Vença controlando ' +
          victoryTerritories.toString() +
          ' dos 12 territórios ou terminando as ' +
          roundLimit.toString() +
          ' rodadas com mais territórios. Região completa (4 territórios) rende +2 tropas por turno.',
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
            'regionBonus': _regionBonus(index),
            'troops': _troops
                .asMap()
                .entries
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
            'ownerName': _owners[index] == null
                ? 'Neutro'
                : _players[_owners[index]!].name,
            'ownerColor': _owners[index] == null
                ? 0xFF5D5A57
                : playerColors[_owners[index]!],
            'troops': _troops[index],
            'attackBonus': attackBonus(_troops[index]),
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
      if (territory is! int ||
          territory < 0 ||
          territory >= 12 ||
          _owners[territory] != me) {
        return 'Escolha um território que você controla.';
      }
      final amount = action['count'];
      if (amount is! int || amount < 1 || amount > _reinforcements) {
        return 'Quantidade de tropas inválida.';
      }
      _troops[territory] += amount;
      _reinforcements -= amount;
      _lastAction =
          _players[me].name +
          ' mobilizou ' +
          amount.toString() +
          ' tropa(s) em ' +
          territoryNames[territory] +
          '.';
      if (_reinforcements == 0) _phase = 'attack';
      return null;
    }

    if (kind == 'attack') {
      if (_phase != 'attack') return 'Conclua a mobilização antes de atacar.';
      if (from is! int ||
          to is! int ||
          from < 0 ||
          from >= 12 ||
          to < 0 ||
          to >= 12) {
        return 'Selecione duas fronteiras válidas.';
      }
      if (_owners[from] != me ||
          _owners[to] == me ||
          !neighbors[from].contains(to) ||
          _troops[from] < 2) {
        return 'Esse ataque não é possível. Verifique a fronteira e o tamanho do exército.';
      }
      final bonus = attackBonus(_troops[from]);
      final attackRoll = 1 + _random.nextInt(6) + bonus;
      final defendRoll = 1 + _random.nextInt(6);
      if (attackRoll > defendRoll) {
        _troops[to]--;
        _lastAction =
            'Ataque bem-sucedido: ' +
            territoryNames[to] +
            ' perdeu uma tropa (' +
            attackRoll.toString() +
            (bonus > 0 ? ' com bônus de exército +' + bonus.toString() : '') +
            ' contra ' +
            defendRoll.toString() +
            ').';
        if (_troops[to] <= 0) {
          _owners[to] = me;
          _troops[from]--;
          _troops[to] = 1;
          _lastAction =
              _players[me].name + ' conquistou ' + territoryNames[to] + '.';
        }
      } else {
        _troops[from]--;
        _lastAction =
            'Defesa resistiu (empate favorece a defesa): o exército de ' +
            _players[me].name +
            ' perdeu uma tropa (' +
            attackRoll.toString() +
            (bonus > 0 ? ' com bônus +' + bonus.toString() : '') +
            ' contra ' +
            defendRoll.toString() +
            ').';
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
      if (_phase != 'fortify' || _fortified) {
        return 'O reposicionamento já foi usado neste turno.';
      }
      if (from is! int ||
          to is! int ||
          from < 0 ||
          from >= 12 ||
          to < 0 ||
          to >= 12) {
        return 'Selecione duas fronteiras válidas.';
      }
      final amount = action['count'];
      if (_owners[from] != me ||
          _owners[to] != me ||
          !neighbors[from].contains(to) ||
          _troops[from] < 2 ||
          amount is! int ||
          amount < 1 ||
          amount >= _troops[from]) {
        return 'Só é possível mover tropas entre territórios próprios conectados.';
      }
      _troops[from] -= amount;
      _troops[to] += amount;
      _fortified = true;
      _lastAction =
          amount.toString() +
          ' tropa(s) reposicionada(s) para ' +
          territoryNames[to] +
          '.';
      return null;
    }

    if (kind == 'end_turn') {
      if (_phase != 'fortify') {
        return 'Finalize a fase de ataque antes de encerrar o turno.';
      }
      final previous = _turnIndex;
      var next = (_turnIndex + 1) % _players.length;
      while (_ownedBy(next) == 0 && next != previous) {
        next = (next + 1) % _players.length;
      }
      _turnIndex = next;
      if (_turnIndex <= previous) {
        _round++;
        if (_round > roundLimit) {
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
  static const List<String> suspects = [
    'A Curadora',
    'O Inventor',
    'A Herdeira',
    'O Diplomata',
    'A Botânica',
  ];
  static const List<String> rooms = [
    'Biblioteca',
    'Galeria',
    'Jardim de Inverno',
    'Observatório',
    'Adega',
  ];
  static const List<String> objects = [
    'Chave de prata',
    'Castiçal',
    'Carta selada',
    'Relógio antigo',
    'Bastão de ébano',
  ];
  static const List<List<int>> roomNeighbors = [
    [1, 3],
    [0, 2, 3, 4],
    [1, 4],
    [0, 1, 4],
    [1, 2, 3],
  ];

  late List<RoomPlayer> _players;
  final Map<String, List<String>> _hands = {};
  final Map<String, int> _positions = {};
  final Map<String, List<Map<String, String>>> _privateNotebook = {};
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
    // 12 cartas nem sempre dividem igual; quem recebe a carta extra é
    // sorteado, não sempre os primeiros da mesa.
    final dealOffset = _random.nextInt(_players.length);
    for (var index = 0; index < deck.length; index++) {
      _hands[_players[(index + dealOffset) % _players.length].id]!.add(
        deck[index],
      );
    }
  }

  String _nameOf(String id) =>
      _players.firstWhere((entry) => entry.id == id).name;

  Map<String, String> _suggestionLabels() => {
    'suspect': _suggestion['suspect']!,
    'room': _suggestion['room']!,
    'object': _suggestion['object']!,
    'suspectLabel': _cardLabel(_suggestion['suspect']!),
    'roomLabel': _cardLabel(_suggestion['room']!),
    'objectLabel': _cardLabel(_suggestion['object']!),
    'suggestorName': _suggestorId == null ? '' : _nameOf(_suggestorId!),
  };

  void _finishSuggestion(String? shownCard, {String? shownById}) {
    final suggestor = _suggestorId!;
    // Caderno sem duplicatas e com a origem de cada carta revelada.
    if (shownCard != null &&
        !_privateNotebook[suggestor]!.any(
          (entry) => entry['id'] == shownCard,
        )) {
      _privateNotebook[suggestor]!.add({
        'id': shownCard,
        'fromName': shownById == null ? '' : _nameOf(shownById),
      });
    }
    // Quem passou (não tinha nenhuma das três cartas) é informação
    // pública, como no jogo de dedução clássico: sem isso, deduzir
    // era quase impossível. A carta mostrada continua secreta.
    final passed = _responders
        .take(
          shownById == null
              ? _responders.length
              : _responders.indexOf(shownById),
        )
        .map(_nameOf)
        .join(', ');
    _lastSuggestion = {
      ..._suggestionLabels(),
      'result': shownCard == null ? 'nenhuma_carta' : 'carta_revelada',
      'passedNames': passed,
      'responderName': shownById == null ? '' : _nameOf(shownById),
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
    final remaining = _players
        .where((player) => !_eliminated.contains(player.id))
        .toList();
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
    final privateReveal =
        _privateNotebook[playerId] ?? const <Map<String, String>>[];
    final knownIds = <String>{
      ...?_hands[playerId],
      for (final entry in privateReveal) entry['id']!,
    };
    int unknownIn(String prefix, int total) =>
        total - knownIds.where((id) => id.startsWith(prefix)).length;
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
      'hand': _hands[playerId]!
          .map((id) => {'id': id, 'label': _cardLabel(id)})
          .toList(),
      'notebook': privateReveal
          .map(
            (entry) => {
              'id': entry['id'],
              'label': _cardLabel(entry['id']!),
              'fromName': entry['fromName'] ?? '',
            },
          )
          .toList(),
      // Quantas possibilidades restam em cada categoria, só com o que
      // este jogador já conhece (mão + caderno). 1/1/1 = hora de acusar.
      'unknownSuspects': unknownIn('s', suspects.length),
      'unknownRooms': unknownIn('r', rooms.length),
      'unknownObjects': unknownIn('o', objects.length),
      'activeSuggestion': _phase == 'response' ? _suggestionLabels() : null,
      'canStay': current && _phase == 'move',
      'objective': 'Descubra suspeito, sala e objeto secretos. Sugira numa sala para receber uma carta em segredo; acusar errado elimina você (mas você continua mostrando cartas).',
      'canSuggest': current && _phase == 'suggest',
      'canAccuse': current && (_phase == 'move' || _phase == 'suggest'),
      'canRespond': _phase == 'response' && _responsePlayerId == playerId,
      'matchingCards': matching
          .map((id) => {'id': id, 'label': _cardLabel(id)})
          .toList(),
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
      if (_currentId != playerId || _phase != 'move') {
        return 'Aguarde sua vez de mover.';
      }
      final destination = action['room'];
      final currentRoom = _positions[playerId]!;
      if (destination is! int ||
          destination < 0 ||
          destination >= rooms.length ||
          !roomNeighbors[currentRoom].contains(destination)) {
        return 'Você só pode entrar numa sala conectada à sua posição.';
      }
      _positions[playerId] = destination;
      _phase = 'suggest';
      return null;
    }

    if (kind == 'stay') {
      if (_currentId != playerId || _phase != 'move') {
        return 'Aguarde sua vez de mover.';
      }
      // Ficar na sala e sugerir de novo, sem precisar sair e voltar.
      _phase = 'suggest';
      return null;
    }

    if (kind == 'suggest') {
      if (_currentId != playerId || _phase != 'suggest') {
        return 'Entre numa sala antes de fazer uma sugestão.';
      }
      final suspect = action['suspect'];
      final object = action['object'];
      if (suspect is! int ||
          suspect < 0 ||
          suspect >= suspects.length ||
          object is! int ||
          object < 0 ||
          object >= objects.length) {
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
      _finishSuggestion(cardId, shownById: playerId);
      return null;
    }

    if (kind == 'accuse') {
      if (_currentId != playerId || (_phase != 'move' && _phase != 'suggest')) {
        return 'Você só pode acusar durante o seu turno.';
      }
      final suspect = action['suspect'];
      final room = action['room'];
      final object = action['object'];
      if (suspect is! int ||
          room is! int ||
          object is! int ||
          suspect < 0 ||
          suspect >= suspects.length ||
          room < 0 ||
          room >= rooms.length ||
          object < 0 ||
          object >= objects.length) {
        return 'A combinação da acusação está incompleta.';
      }
      if ('s' + suspect.toString() == _secretSuspect &&
          'r' + room.toString() == _secretRoom &&
          'o' + object.toString() == _secretObject) {
        _winnerId = playerId;
        _phase = 'finished';
      } else {
        _eliminated.add(playerId);
        if (_players.where((entry) => !_eliminated.contains(entry.id)).length ==
            1) {
          _winnerId = _players
              .firstWhere((entry) => !_eliminated.contains(entry.id))
              .id;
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

/// Carta de Perfil: uma categoria clássica, um tema editorial e vinte pistas
/// que vão do enigmático ao específico.
class PerfilSecretoCard {
  const PerfilSecretoCard({
    required this.answer,
    required this.category,
    required this.theme,
    required this.imageUrl,
    required this.clues,
    this.aliases = const [],
  });

  final String answer;
  final String category;
  final String theme;
  final String imageUrl;
  final List<String> clues;
  final List<String> aliases;
}

class PerfilSecretoAdapter extends GameAdapter {
  PerfilSecretoAdapter({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  static const int cluesPerCard = 20;
  static const int totalRounds = 8;

  /// Baralho autoral da Turmora. Cada carta tem vinte pistas progressivas.
  /// As imagens só são reveladas depois da resolução para não entregar a resposta.
  static const List<PerfilSecretoCard> cards = [
    PerfilSecretoCard(
      answer: 'Bússola',
      category: 'COISA',
      theme: 'NAVEGAÇÃO',
      imageUrl: 'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee?auto=format&fit=crop&w=1200&q=85',
      aliases: ['busola'],
      clues: [
        'Fui criada para reduzir a incerteza de quem precisa escolher um caminho.',
        'Meu funcionamento está ligado a uma propriedade física da natureza.',
        'Posso ser útil mesmo quando referências visuais desaparecem.',
        'Sou pequena o bastante para acompanhar alguém em uma viagem.',
        'Não preciso conhecer o destino para indicar uma direção.',
        'Minha leitura costuma ser combinada com um mapa.',
        'Sou especialmente útil longe de ruas e placas.',
        'Tenho uma parte móvel que procura uma orientação constante.',
        'O campo magnético terrestre influencia meu funcionamento.',
        'Posso ajudar caminhantes, navegadores e exploradores.',
        'Meu mostrador costuma trazer pontos cardeais.',
        'Uma agulha é uma das minhas peças mais conhecidas.',
        'A agulha costuma ficar apoiada sobre um eixo.',
        'Em muitos modelos, uma cápsula protege o mecanismo.',
        'Também posso aparecer dentro de relógios e instrumentos de orientação.',
        'O norte é a referência mais conhecida que costumo indicar.',
        'Meu nome começa com a letra B.',
        'Sou um instrumento de orientação.',
        'Minha agulha aponta para o norte magnético.',
        'Sou a bússola.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Saturno',
      category: 'LUGAR',
      theme: 'ASTRONOMIA',
      imageUrl: 'https://images.unsplash.com/photo-1614732484003-ef9881555dc3?auto=format&fit=crop&w=1200&q=85',
      aliases: ['planeta saturno'],
      clues: [
        'Meu ambiente seria hostil para uma pessoa sem proteção extrema.',
        'Faço parte de um sistema que gira em torno de uma estrela.',
        'Minha aparência muda conforme a luz e o ângulo de observação.',
        'Sou muito maior que o planeta onde vive a humanidade.',
        'Minha atmosfera apresenta faixas e tempestades.',
        'Não possuo uma superfície sólida como a da Terra.',
        'Sou composto principalmente por elementos leves.',
        'Tenho uma família numerosa de satélites naturais.',
        'Algumas de minhas luas despertam interesse na busca por ambientes habitáveis.',
        'Uma delas se chama Titã.',
        'Outra lua famosa minha é Encélado.',
        'Minha densidade média é menor que a da água.',
        'Um sistema de anéis me torna facilmente reconhecível.',
        'Esses anéis são formados por incontáveis fragmentos de gelo e rocha.',
        'Sou o segundo maior planeta do Sistema Solar.',
        'Meu nome vem de uma divindade da mitologia romana.',
        'Júpiter é o planeta que fica antes de mim.',
        'Urano é o planeta que fica depois de mim.',
        'Sou o sexto planeta a partir do Sol.',
        'Sou Saturno.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Abelha',
      category: 'COISA',
      theme: 'NATUREZA',
      imageUrl: 'https://images.unsplash.com/photo-1587049352851-8d4e89133924?auto=format&fit=crop&w=1200&q=85',
      clues: [
        'Minha existência tem impacto muito maior do que meu tamanho sugere.',
        'Minha atividade ajuda a manter diversos ecossistemas.',
        'Vivo em uma sociedade com divisão de tarefas.',
        'Minha comunicação pode indicar onde encontrar alimento.',
        'Algumas espécies constroem estruturas com células repetidas.',
        'A organização do meu grupo é estudada por cientistas.',
        'Meu corpo é dividido em cabeça, tórax e abdômen.',
        'Tenho antenas e seis pernas.',
        'Meu grupo inclui espécies solitárias e espécies sociais.',
        'Sou atraída por flores e por recursos que elas oferecem.',
        'O pólen pode ficar preso ao meu corpo durante uma visita.',
        'Ao visitar outra flor, posso transportar esse pólen.',
        'Minha colônia pode ter uma rainha e muitas operárias.',
        'Algumas de nós produzem cera para construir o ninho.',
        'O mel é um alimento associado ao trabalho de certas espécies.',
        'Posso ter listras em tons de amarelo e preto.',
        'Meu ferrão é usado como defesa por algumas espécies.',
        'Sou um inseto importante para a polinização.',
        'Produzo mel e vivo em colônias organizadas.',
        'Sou a abelha.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Taj Mahal',
      category: 'LUGAR',
      theme: 'ARQUITETURA',
      imageUrl: 'https://images.unsplash.com/photo-1564507592333-c60657eea523?auto=format&fit=crop&w=1200&q=85',
      aliases: ['tajmahal'],
      clues: [
        'Sou uma construção criada para preservar uma memória.',
        'Minha história está ligada a uma família governante.',
        'Minha composição combina arquitetura, paisagismo e ornamentação.',
        'Fui planejado para impressionar também pela simetria.',
        'Meu conjunto inclui jardins geométricos e canais de água.',
        'Minha construção mobilizou artesãos de diferentes regiões.',
        'Tenho inscrições e detalhes decorativos em minha superfície.',
        'Minha cúpula central domina a silhueta do conjunto.',
        'Quatro torres esguias aparecem nos cantos da plataforma principal.',
        'Sou associado ao período do Império Mogol.',
        'Fui encomendado por Shah Jahan.',
        'Minha construção começou no século XVII.',
        'Minha história é frequentemente contada como uma homenagem à esposa do imperador.',
        'O nome da mulher lembrada por mim era Mumtaz Mahal.',
        'Fui erguido às margens de um grande rio do norte da Índia.',
        'Minha cidade é Agra.',
        'O mármore branco é meu material mais conhecido.',
        'Sou um mausoléu monumental.',
        'Sou considerado uma das grandes obras da arquitetura mogol.',
        'Sou o Taj Mahal.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Leonardo da Vinci',
      category: 'PESSOA',
      theme: 'ARTE E CIÊNCIA',
      imageUrl: 'https://images.unsplash.com/photo-1579783902614-a3fb3927b6a5?auto=format&fit=crop&w=1200&q=85',
      aliases: ['leonardo', 'da vinci'],
      clues: [
        'Minha curiosidade atravessou fronteiras entre áreas que hoje parecem separadas.',
        'Registrei observações sobre natureza, anatomia e máquinas.',
        'Meus cadernos misturam desenhos, cálculos e ideias inacabadas.',
        'Trabalhei para diferentes cortes e patronos.',
        'Estudei proporções do corpo humano.',
        'Desenhei projetos de máquinas voadoras muito antes da aviação moderna.',
        'Minha produção inclui pinturas, estudos e projetos de engenharia.',
        'Nasci em uma pequena localidade da região da Toscana.',
        'Vivi durante o Renascimento italiano.',
        'Fui também escultor, arquiteto e inventor.',
        'Um de meus estudos mais conhecidos mostra um homem em duas posições geométricas.',
        'Esse desenho ficou conhecido como Homem Vitruviano.',
        'Pintei uma obra mural em um convento de Milão.',
        'Essa obra representa uma refeição bíblica com Jesus e seus apóstolos.',
        'A obra é conhecida como A Última Ceia.',
        'Passei meus últimos anos na França.',
        'Minha pintura mais famosa mostra uma mulher com sorriso discreto.',
        'Essa pintura está exposta no Museu do Louvre.',
        'Pintei a Mona Lisa.',
        'Sou Leonardo da Vinci.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Polvo',
      category: 'COISA',
      theme: 'VIDA MARINHA',
      imageUrl: 'https://images.unsplash.com/photo-1545670723-196ed0954986?auto=format&fit=crop&w=1200&q=85',
      clues: [
        'Tenho um corpo flexível e consigo explorar espaços muito estreitos.',
        'Sou um animal conhecido por sua inteligência.',
        'Posso aprender observando e resolvendo problemas.',
        'Minha pele muda de aparência para comunicação e camuflagem.',
        'Consigo alterar a textura do corpo para me confundir com o ambiente.',
        'Uso jatos de água para me deslocar rapidamente.',
        'Quando ameaçado, posso liberar uma nuvem escura.',
        'Tenho um sistema nervoso bastante distribuído pelo corpo.',
        'Grande parte dos meus neurônios está nos braços.',
        'Meu sangue utiliza hemocianina, que contém cobre.',
        'Por isso, meu sangue pode ter coloração azulada.',
        'Tenho três corações.',
        'Não possuo esqueleto interno rígido.',
        'Sou um molusco, mas não tenho concha externa visível.',
        'Posso abrir potes e manipular objetos com precisão.',
        'Cada um dos meus braços possui ventosas.',
        'Costumo viver no fundo do mar.',
        'Tenho oito braços.',
        'Sou um cefalópode de corpo arredondado e oito braços.',
        'Sou o polvo.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Café',
      category: 'COISA',
      theme: 'GASTRONOMIA',
      imageUrl: 'https://images.unsplash.com/photo-1442512595331-e89e73853f31?auto=format&fit=crop&w=1200&q=85',
      clues: [
        'Minha história atravessa rotas comerciais e encontros sociais.',
        'Sou cultivado em regiões de clima tropical e subtropical.',
        'A forma como sou preparado altera bastante meu sabor.',
        'Minha matéria-prima cresce em arbustos ou pequenas árvores.',
        'Os frutos que me originam são conhecidos como cerejas.',
        'Cada fruto costuma conter duas sementes.',
        'A torra transforma profundamente aroma, cor e sabor.',
        'Posso ser preparado por infusão, pressão ou filtragem.',
        'Tenho presença marcante em cafeterias e cozinhas.',
        'Minha bebida contém cafeína em quantidade variável.',
        'Sou associado a momentos de pausa e conversa.',
        'Minha produção tem grande importância econômica no Brasil.',
        'Minhas plantas pertencem ao gênero Coffea.',
        'Duas espécies muito conhecidas são arábica e robusta.',
        'Meus grãos são torrados antes de serem moídos em muitos métodos.',
        'Posso ser servido como espresso, coado ou filtrado.',
        'Minha bebida costuma ser escura e aromática.',
        'Sou uma das bebidas mais consumidas no mundo.',
        'Costumo ser servido quente em uma xícara.',
        'Sou o café.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Cleópatra',
      category: 'PESSOA',
      theme: 'HISTÓRIA ANTIGA',
      imageUrl: 'https://images.unsplash.com/photo-1539650116574-75c0c6d73f6e?auto=format&fit=crop&w=1200&q=85',
      clues: [
        'Minha trajetória foi marcada por alianças e disputas de poder.',
        'Minha família governava uma região estratégica do Mediterrâneo.',
        'Minha corte reunia tradições locais e influências estrangeiras.',
        'Aprendi a usar a diplomacia para proteger meu reino.',
        'Minha dinastia tinha origem macedônica.',
        'Fui educada em uma cultura que valorizava a erudição.',
        'Minha política envolveu Roma, a maior potência da época.',
        'Tive um filho com um dos homens mais poderosos de Roma.',
        'Esse filho foi chamado Cesarião.',
        'Minha relação com Marco Antônio influenciou guerras romanas.',
        'Minha vida terminou após a derrota de uma aliança militar.',
        'Minha morte ocorreu em 30 antes da era comum.',
        'Pertencia à dinastia ptolemaica.',
        'Governei o Egito durante o período helenístico.',
        'Fui uma das últimas soberanas independentes do Egito antigo.',
        'Minha imagem foi retratada em moedas e esculturas.',
        'Júlio César foi um dos meus aliados romanos.',
        'Marco Antônio foi meu parceiro político e pessoal.',
        'Fui rainha do Egito.',
        'Sou Cleópatra.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Vulcão',
      category: 'COISA',
      theme: 'GEOCIÊNCIAS',
      imageUrl: 'https://images.unsplash.com/photo-1500534623283-312aade485b7?auto=format&fit=crop&w=1200&q=85',
      clues: [
        'Sou uma estrutura natural capaz de transformar paisagens.',
        'Posso permanecer em silêncio por períodos muito longos.',
        'Minha atividade está ligada à dinâmica interna de um planeta.',
        'Costumo ocorrer em regiões de encontro ou separação de placas tectônicas.',
        'Também posso surgir sobre pontos quentes no interior de uma placa.',
        'Uma erupção pode liberar gases, fragmentos e material derretido.',
        'O material expelido pode formar novas rochas.',
        'Minhas cinzas podem afetar o transporte aéreo e a agricultura.',
        'Algumas de minhas erupções são explosivas; outras são mais fluidas.',
        'Minha estrutura pode apresentar uma abertura chamada cratera.',
        'O material derretido que permanece no interior é chamado magma.',
        'Quando esse material chega à superfície, recebe outro nome.',
        'Esse material na superfície é chamado lava.',
        'Posso formar cones e grandes caldeiras.',
        'O Vesúvio é um exemplo famoso na Itália.',
        'O Etna também fica na Itália.',
        'O Kilauea está no Havaí.',
        'Minha atividade pode criar ilhas e montanhas.',
        'Sou uma abertura da crosta terrestre associada à saída de magma.',
        'Sou um vulcão.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Piano',
      category: 'COISA',
      theme: 'MÚSICA',
      imageUrl: 'https://images.unsplash.com/photo-1520523839897-bd0b52f945a0?auto=format&fit=crop&w=1200&q=85',
      clues: [
        'Sou usado tanto para apresentações quanto para estudo individual.',
        'Posso assumir um papel melódico, harmônico ou rítmico.',
        'Minha construção combina madeira, metal e mecanismos de precisão.',
        'Existem versões grandes e versões compactas para ambientes menores.',
        'Minha sonoridade pode preencher uma sala de concertos.',
        'Uma sequência de teclas permite produzir diferentes alturas.',
        'O toque do músico influencia a intensidade do som.',
        'Meu mecanismo transforma o movimento dos dedos em impacto sobre cordas.',
        'Martelos internos atingem cordas esticadas.',
        'Um conjunto de pedais altera a sustentação e a cor do som.',
        'Posso ter estrutura vertical ou horizontal.',
        'A versão horizontal é conhecida como piano de cauda.',
        'A versão vertical é comum em casas e salas de aula.',
        'Minhas teclas são organizadas em padrões repetidos.',
        'As teclas naturais costumam ser brancas.',
        'As teclas alteradas costumam ser pretas.',
        'Tenho oitavas que se repetem ao longo do teclado.',
        'Sou um instrumento de cordas percutidas.',
        'Costumo ser tocado com as duas mãos diante de um teclado.',
        'Sou o piano.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Lobo-guará',
      category: 'COISA',
      theme: 'FAUNA BRASILEIRA',
      imageUrl: 'https://images.unsplash.com/photo-1549366021-9f761d450615?auto=format&fit=crop&w=1200&q=85',
      aliases: ['lobo guara'],
      clues: [
        'Sou um animal de hábitos discretos e geralmente solitários.',
        'Minha presença está associada a ambientes abertos da América do Sul.',
        'Tenho pernas longas que facilitam a movimentação entre capins altos.',
        'Minha dieta é variada e inclui frutos e pequenos animais.',
        'Uma fruta nativa tem meu nome popular.',
        'Sou importante para a dispersão de sementes.',
        'Costumo ser mais ativo no fim da tarde e à noite.',
        'Tenho orelhas grandes e focinho alongado.',
        'Minha pelagem mistura tons avermelhados, pretos e claros.',
        'Uma crina escura acompanha parte do meu pescoço.',
        'Não sou uma raposa, apesar da aparência lembrá-la para algumas pessoas.',
        'Também não sou um lobo verdadeiro do gênero Canis.',
        'Sou o maior canídeo nativo da América do Sul.',
        'Meu habitat mais associado é o Cerrado.',
        'Posso ser encontrado também em outros biomas sul-americanos.',
        'A lobeira é um fruto bastante associado à minha alimentação.',
        'Meu nome popular começa com a palavra lobo.',
        'Tenho pernas muito compridas em relação ao corpo.',
        'Sou um canídeo brasileiro de pelagem avermelhada.',
        'Sou o lobo-guará.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Amazônia',
      category: 'LUGAR',
      theme: 'BIOGEOGRAFIA',
      imageUrl: 'https://images.unsplash.com/photo-1516026672322-bc52d61a55d5?auto=format&fit=crop&w=1200&q=85',
      aliases: ['amazonia', 'floresta amazonica', 'floresta amazônica'],
      clues: [
        'Minha extensão influencia o clima de áreas muito distantes.',
        'Sou um território de grande diversidade ecológica.',
        'Minha rede de rios sustenta comunidades humanas e inúmeras espécies.',
        'Minha vegetação participa do ciclo global da água.',
        'Minha área se espalha por diferentes países.',
        'Meu nome também identifica uma grande bacia hidrográfica.',
        'Abrigo espécies que ainda não foram descritas pela ciência.',
        'Tenho áreas de várzea, igapó e terra firme.',
        'O rio Negro é um de meus grandes afluentes.',
        'O encontro de águas é um fenômeno famoso em minha região.',
        'Minha biodiversidade inclui milhares de espécies de plantas.',
        'Sou atravessada por rios de enorme volume de água.',
        'Grande parte de minha área fica no norte da América do Sul.',
        'Meu território brasileiro abrange vários estados.',
        'O estado do Amazonas concentra uma parte importante de mim.',
        'A cidade de Manaus está localizada em minha região.',
        'Meu nome é associado a uma floresta tropical úmida.',
        'Sou a maior floresta tropical do planeta.',
        'O rio Amazonas atravessa minha bacia.',
        'Sou a Amazônia.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Farol',
      category: 'COISA',
      theme: 'MAR E NAVEGAÇÃO',
      imageUrl: 'https://images.unsplash.com/photo-1500375592092-40eb2168fd21?auto=format&fit=crop&w=1200&q=85',
      clues: [
        'Minha função é orientar pessoas que se deslocam em ambientes de risco.',
        'Costumo ficar em pontos expostos a grandes distâncias.',
        'Sou uma construção que pode resistir a vento e maresia.',
        'Minha presença ajuda a reconhecer a costa.',
        'Posso marcar a entrada de portos e canais.',
        'Meu sinal precisa ser reconhecível à distância.',
        'Durante o dia, minha estrutura também serve como referência visual.',
        'À noite, minha luz torna-se especialmente importante.',
        'Meu alcance depende da altura, da potência e das condições atmosféricas.',
        'Posso emitir sinais em ritmos diferentes.',
        'Cartas náuticas registram minha localização.',
        'Minha função está ligada à segurança marítima.',
        'Costumo ser instalado em ilhas, costões e entradas de baías.',
        'Muitos de meus exemplares têm uma torre.',
        'Em meu topo pode existir uma lanterna protegida por vidro.',
        'Minha luz gira ou pisca em intervalos determinados.',
        'Embarcações usam meu sinal para reconhecer perigos e caminhos.',
        'Sou uma torre de sinalização luminosa.',
        'Ajudo navegadores a localizar a costa durante a noite.',
        'Sou um farol.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Brasil',
      category: 'LUGAR',
      theme: 'GEOGRAFIA E CULTURA',
      imageUrl: 'https://images.unsplash.com/photo-1483729558449-99ef09a8c325?auto=format&fit=crop&w=1200&q=85',
      clues: [
        'Meu território reúne grandes contrastes ambientais e culturais.',
        'Tenho fronteiras terrestres com quase todos os países de uma região continental.',
        'Minha população fala predominantemente uma língua de origem europeia.',
        'Sou conhecido por uma grande diversidade musical e gastronômica.',
        'Meu território inclui florestas, campos, serras e extensa costa.',
        'Tenho cinco grandes regiões administrativas.',
        'Minha bandeira reúne verde, amarelo, azul e branco.',
        'Minha capital atual foi planejada e inaugurada no século XX.',
        'Minha moeda oficial é o real.',
        'Sou uma república federativa.',
        'Tenho 26 estados e um Distrito Federal.',
        'O português é minha língua oficial.',
        'O rio Amazonas atravessa parte de meu território.',
        'A Amazônia ocupa uma porção importante de minha área.',
        'Minha costa se estende pelo oceano Atlântico.',
        'Minha maior cidade é São Paulo.',
        'Minha capital é Brasília.',
        'Sou o maior país da América do Sul.',
        'Fui colonizado por Portugal.',
        'Sou o Brasil.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Machado de Assis',
      category: 'PESSOA',
      theme: 'LITERATURA BRASILEIRA',
      imageUrl: 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?auto=format&fit=crop&w=1200&q=85',
      aliases: ['machado'],
      clues: [
        'Minha obra observa contradições da sociedade com ironia e sutileza.',
        'Escrevi em diferentes gêneros ao longo de uma carreira extensa.',
        'Minha trajetória começou em condições sociais desfavoráveis.',
        'Trabalhei como tipógrafo e colaborador de jornais.',
        'Minha literatura acompanha a transformação do Brasil no século XIX.',
        'Sou conhecido por narradores pouco confiáveis e observadores.',
        'Meu estilo explora a ambiguidade das relações humanas.',
        'Também escrevi contos, crônicas, poemas e peças.',
        'Nasci no Rio de Janeiro em 1839.',
        'Fui um dos principais nomes do Realismo brasileiro.',
        'Uma de minhas obras apresenta um narrador que tenta justificar suas próprias lembranças.',
        'Esse narrador acredita que foi traído por sua esposa.',
        'A personagem feminina desse romance se chama Capitu.',
        'O romance é Dom Casmurro.',
        'Outra obra começa com a narração de um defunto-autor.',
        'Essa obra é Memórias Póstumas de Brás Cubas.',
        'Ajudei a fundar uma instituição literária em 1897.',
        'Fui o primeiro presidente da Academia Brasileira de Letras.',
        'Sou considerado um dos maiores escritores da língua portuguesa.',
        'Sou Machado de Assis.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Ponte Golden Gate',
      category: 'LUGAR',
      theme: 'ENGENHARIA',
      imageUrl: 'https://images.unsplash.com/photo-1501594907352-04cda38ebc29?auto=format&fit=crop&w=1200&q=85',
      aliases: ['golden gate', 'golden gate bridge'],
      clues: [
        'Sou uma obra de engenharia que se tornou símbolo de uma cidade.',
        'Minha estrutura foi projetada para vencer um vão sobre águas abertas.',
        'Minha construção enfrentou ventos fortes e correntes marítimas.',
        'Sou atravessada por veículos, ciclistas e pedestres.',
        'Minha silhueta aparece em filmes, fotografias e cartões-postais.',
        'Fui inaugurada na década de 1930.',
        'Minha estrutura principal utiliza cabos suspensos.',
        'Minhas torres sustentam enormes cabos de aço.',
        'Minha cor foi escolhida para melhorar a visibilidade na paisagem costeira.',
        'Sou frequentemente envolta por neblina.',
        'Ligo a cidade a uma região ao norte da baía.',
        'Minha travessia permite observar o oceano Pacífico.',
        'Minha construção começou em 1933.',
        'Fui aberta ao tráfego em 1937.',
        'Meu nome faz referência a um estreito próximo.',
        'O estreito é chamado Golden Gate.',
        'Fico no estado da Califórnia.',
        'Minha cidade mais associada é São Francisco.',
        'Tenho uma cor internacionalmente conhecida como laranja-alaranjado.',
        'Sou a Ponte Golden Gate.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Santos Dumont',
      category: 'PESSOA',
      theme: 'AVIAÇÃO',
      imageUrl: 'https://images.unsplash.com/photo-1436491865332-7a61a109cc05?auto=format&fit=crop&w=1200&q=85',
      aliases: ['alberto santos dumont', 'santos-dumont'],
      clues: [
        'Minha curiosidade levou-me a experimentar máquinas mais leves que o ar.',
        'Minha trajetória foi marcada por demonstrações públicas de engenharia.',
        'Passei parte importante da vida adulta na França.',
        'Desenvolvi balões dirigíveis antes de me dedicar a outro tipo de aeronave.',
        'Uma de minhas máquinas recebeu o nome de um número.',
        'O número fazia referência ao modelo de dirigível.',
        'Também criei um pequeno avião com estrutura leve.',
        'Minhas experiências aconteceram no início do século XX.',
        'Fui fotografado em demonstrações diante de multidões.',
        'Minha invenção mais famosa realizou um voo público em Paris.',
        'O voo ocorreu em 1906.',
        'A aeronave percorreu uma distância superior a duzentos metros.',
        'O aparelho era conhecido como 14-bis.',
        'Minha cidade natal fica em Minas Gerais.',
        'Nasci em 1873.',
        'Minha família trabalhava com café.',
        'Sou frequentemente chamado de Pai da Aviação no Brasil.',
        'Meu primeiro nome era Alberto.',
        'Meu sobrenome é ligado a uma cidade mineira que hoje leva meu nome.',
        'Sou Santos Dumont.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Cristo Redentor',
      category: 'LUGAR',
      theme: 'MONUMENTOS',
      imageUrl: 'https://images.unsplash.com/photo-1516307365426-bea591f05011?auto=format&fit=crop&w=1200&q=85',
      aliases: ['cristo'],
      clues: [
        'Sou um monumento que se tornou referência visual de uma metrópole.',
        'Minha posição elevada permite que eu seja visto de muitos pontos.',
        'Minha silhueta é associada a uma mensagem de acolhimento.',
        'Minha construção mobilizou artistas e engenheiros.',
        'Fui inaugurado na primeira metade do século XX.',
        'Minha estrutura combina concreto armado e revestimento em pedra-sabão.',
        'Meus braços estão abertos em direção à paisagem.',
        'Fico em uma montanha dentro de um parque nacional.',
        'A montanha recebe o nome de Corcovado.',
        'Minha inauguração aconteceu em 1931.',
        'Minha altura total, incluindo o pedestal, é de quase quarenta metros.',
        'Sou uma das imagens mais conhecidas do turismo brasileiro.',
        'Fui concebido como símbolo religioso cristão.',
        'A figura representada é Jesus Cristo.',
        'Minha vista alcança a Baía de Guanabara.',
        'Estou localizado no Rio de Janeiro.',
        'Fui projetado por Heitor da Silva Costa, com colaboração artística de Paul Landowski.',
        'Sou uma estátua monumental no alto do Corcovado.',
        'Meus braços estão abertos sobre a cidade do Rio de Janeiro.',
        'Sou o Cristo Redentor.',
      ],
    ),
    PerfilSecretoCard(
      answer: '1969',
      category: 'ANO',
      theme: 'CONQUISTA ESPACIAL',
      imageUrl: 'https://images.unsplash.com/photo-1446776811953-b23d57bd21aa?auto=format&fit=crop&w=1200&q=85',
      aliases: ['mil novecentos e sessenta e nove'],
      clues: [
        'Fui marcado por acontecimentos que mudaram a cultura popular.',
        'Uma grande mudança tecnológica ganhou destaque internacional.',
        'A música e os movimentos sociais tiveram forte presença em meu período.',
        'Uma missão tripulada entrou para a história da exploração espacial.',
        'Um festival de música reuniu milhares de pessoas nos Estados Unidos.',
        'O Concorde realizou seu primeiro voo de teste.',
        'A internet ainda não existia como serviço público, mas redes precursoras estavam em desenvolvimento.',
        'O primeiro voo de um Boeing 747 aconteceu durante meu período.',
        'O festival de Woodstock ocorreu em agosto.',
        'Uma missão da NASA levou seres humanos até a Lua.',
        'Essa missão recebeu o nome Apollo 11.',
        'A missão foi lançada em julho.',
        'O módulo lunar pousou no Mar da Tranquilidade.',
        'Neil Armstrong foi o primeiro ser humano a pisar na superfície lunar.',
        'Buzz Aldrin também caminhou na Lua durante a missão.',
        'Michael Collins permaneceu em órbita lunar no módulo de comando.',
        'A chegada à Lua foi transmitida para milhões de pessoas.',
        'O pouso lunar aconteceu em 20 de julho.',
        'A missão Apollo 11 trouxe os primeiros seres humanos que caminharam na Lua.',
        'Sou o ano de 1969.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Código QR',
      category: 'COISA',
      theme: 'TECNOLOGIA',
      imageUrl: 'https://images.unsplash.com/photo-1550745165-9bc0b252726f?auto=format&fit=crop&w=1200&q=85',
      aliases: ['qr code', 'codigo qr', 'quick response code'],
      clues: [
        'Fui criado para tornar a leitura de informações mais rápida.',
        'Posso representar dados de diferentes tipos.',
        'Minha aparência é formada por módulos claros e escuros.',
        'Posso ser impresso em papel, tela ou embalagem.',
        'Sou utilizado em campanhas, pagamentos e controle de acesso.',
        'Minha leitura costuma ser feita por uma câmera.',
        'Posso guardar um endereço de internet.',
        'Também posso conter texto ou outros dados.',
        'Minha leitura é feita por aplicativos ou pelo próprio sistema da câmera.',
        'Tenho padrões que ajudam o leitor a reconhecer minha orientação.',
        'Três grandes marcadores quadrados costumam aparecer nos meus cantos.',
        'Fui desenvolvido no Japão na década de 1990.',
        'Minha criação é associada à empresa Denso Wave.',
        'Fui criado inicialmente para rastrear peças na indústria automotiva.',
        'Meu nome vem da expressão inglesa Quick Response.',
        'Sou uma evolução bidimensional dos códigos de barras tradicionais.',
        'Posso direcionar uma pessoa para uma página de download.',
        'Meu desenho costuma ser quadrado e composto por pequenos blocos.',
        'Uma câmera pode me escanear para abrir um link.',
        'Sou o código QR.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Marie Curie',
      category: 'PESSOA',
      theme: 'CIÊNCIA',
      imageUrl: 'https://images.unsplash.com/photo-1580136608260-65c6b5d9c1bb?auto=format&fit=crop&w=1200&q=85',
      aliases: ['marie sklodowska curie', 'madame curie'],
      clues: [
        'Minha carreira científica exigiu persistência em uma época de barreiras sociais.',
        'Trabalhei com fenômenos que não podem ser observados diretamente pelos sentidos.',
        'Minha pesquisa teve consequências importantes para a medicina.',
        'Colaborei com meu marido em investigações científicas.',
        'Minha formação começou na Polônia e continuou na França.',
        'Estudei na Universidade de Paris, conhecida como Sorbonne.',
        'Minhas experiências envolveram minerais que emitiam radiação.',
        'Criei métodos para separar substâncias radioativas.',
        'Meu trabalho contribuiu para o desenvolvimento da física nuclear.',
        'Ajudei a identificar dois elementos químicos.',
        'Um deles recebeu nome inspirado em minha terra natal.',
        'Esse elemento é o polônio.',
        'O outro elemento foi chamado rádio.',
        'Recebi o Nobel de Física em 1903.',
        'Recebi também o Nobel de Química em 1911.',
        'Fui a primeira mulher a receber um Prêmio Nobel.',
        'Sou a única pessoa a receber Nobel em duas áreas científicas distintas.',
        'Meu sobrenome de nascimento era Sklodowska.',
        'Minha filha Irène também recebeu um Prêmio Nobel.',
        'Sou Marie Curie.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Machu Picchu',
      category: 'LUGAR',
      theme: 'ARQUEOLOGIA',
      imageUrl: 'https://images.unsplash.com/photo-1526392060635-9d6019884377?auto=format&fit=crop&w=1200&q=85',
      aliases: ['machupicchu'],
      clues: [
        'Sou um conjunto arquitetônico integrado a uma paisagem montanhosa.',
        'Minha localização dificultou o acesso durante séculos.',
        'Minhas construções mostram grande domínio de técnicas de pedra.',
        'Terraços agrícolas fazem parte de minha paisagem.',
        'Minha estrutura foi planejada para lidar com chuvas e encostas.',
        'Não utilizo argamassa em muitas de minhas paredes.',
        'Minhas pedras foram encaixadas com grande precisão.',
        'Fui construído em uma região de grande altitude.',
        'Minha história está ligada ao Império Inca.',
        'Minha função exata ainda é discutida por pesquisadores.',
        'Fui abandonado durante o período da conquista espanhola.',
        'O explorador Hiram Bingham ajudou a divulgar minha existência internacionalmente em 1911.',
        'Fico na cordilheira dos Andes.',
        'Estou no atual território do Peru.',
        'Minha região fica próxima ao vale do rio Urubamba.',
        'Sou acessível a partir da cidade de Cusco.',
        'Sou conhecido como uma antiga cidade inca.',
        'Meu nome é frequentemente traduzido como montanha velha.',
        'Sou uma das imagens mais reconhecidas do Peru.',
        'Sou Machu Picchu.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Telefone',
      category: 'COISA',
      theme: 'INVENÇÕES',
      imageUrl: 'https://images.unsplash.com/photo-1512428559087-560fa5ceab42?auto=format&fit=crop&w=1200&q=85',
      clues: [
        'Minha função aproximou pessoas que estavam distantes.',
        'Minha evolução transformou a forma como a sociedade se comunica.',
        'Meus primeiros modelos dependiam de fios e infraestrutura fixa.',
        'Posso transmitir voz em tempo real.',
        'Minha invenção envolveu experimentos com eletricidade e som.',
        'Durante muito tempo, fui associado a um aparelho instalado em uma residência.',
        'As chamadas eram realizadas por centrais e operadores em meus primeiros sistemas.',
        'O disco giratório marcou uma fase importante da minha história.',
        'Depois, teclas substituíram o disco em muitos modelos.',
        'A mobilidade ampliou muito minhas possibilidades.',
        'As redes celulares permitiram que eu fosse levado no bolso.',
        'Hoje posso reunir câmera, mensagens, mapas e aplicativos.',
        'Minha versão inteligente é usada para acessar a internet.',
        'Minha tela pode ser sensível ao toque.',
        'Posso funcionar com chip ou eSIM.',
        'Meu antepassado doméstico costumava ficar sobre uma mesa ou preso à parede.',
        'Alexander Graham Bell é associado à minha história inicial.',
        'Meu nome deriva de palavras gregas ligadas a som e distância.',
        'Sirvo para fazer ligações.',
        'Sou o telefone.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Internet',
      category: 'COISA',
      theme: 'TECNOLOGIA',
      imageUrl: 'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?auto=format&fit=crop&w=1200&q=85',
      aliases: ['rede mundial de computadores', 'world wide web'],
      clues: [
        'Sou uma infraestrutura que conecta sistemas espalhados pelo planeta.',
        'Não pertenço a uma única empresa ou governo.',
        'Permito a troca de dados entre dispositivos distantes.',
        'Minha história começou com projetos de pesquisa em redes.',
        'Utilizo protocolos para que máquinas diferentes consigam se comunicar.',
        'Posso funcionar por cabos, fibras ópticas, satélites e redes sem fio.',
        'Mensagens, arquivos e chamadas podem circular por mim.',
        'Serviços de vídeo e música dependem de minha infraestrutura.',
        'O correio eletrônico foi um dos meus primeiros usos populares.',
        'A World Wide Web é um serviço que funciona sobre mim.',
        'Não sou a mesma coisa que um navegador.',
        'Meu funcionamento depende de roteadores e endereçamento.',
        'O protocolo TCP/IP é fundamental para minha comunicação.',
        'A ARPANET foi uma rede precursora importante.',
        'Minha expansão comercial transformou o cotidiano a partir dos anos 1990.',
        'Permito acessar sites, serviços e conteúdos digitais.',
        'Conecto computadores, celulares e servidores.',
        'Meu nome em português costuma ser usado no feminino.',
        'Sem mim, muitos aplicativos conectados não funcionariam.',
        'Sou a internet.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Torre Eiffel',
      category: 'LUGAR',
      theme: 'ARQUITETURA',
      imageUrl: 'https://images.unsplash.com/photo-1511739001486-6bfe10ce785f?auto=format&fit=crop&w=1200&q=85',
      aliases: ['eiffel', 'torre de eiffel'],
      clues: [
        'Fui concebida para uma exposição internacional.',
        'Minha estrutura foi criticada por parte dos artistas de minha época.',
        'Minha construção utilizou milhares de peças metálicas.',
        'Minha silhueta domina uma paisagem urbana bastante visitada.',
        'Tenho plataformas em diferentes alturas.',
        'Elevadores ajudam visitantes a chegar aos níveis superiores.',
        'Minha estrutura pode se expandir e contrair com a temperatura.',
        'Fui construída para a Exposição Universal de 1889.',
        'Meu projeto foi desenvolvido por uma empresa de engenharia ligada a Gustave Eiffel.',
        'Minha construção durou pouco mais de dois anos.',
        'Fui inaugurada em 31 de março de 1889.',
        'Durante muitos anos fui a estrutura mais alta do mundo feita pelo ser humano.',
        'Minha altura ultrapassa trezentos metros, contando a antena.',
        'Sou feita principalmente de ferro pudlado.',
        'Minha pintura recebe manutenção periódica.',
        'Fico próxima ao rio Sena.',
        'Estou no Champ de Mars.',
        'Minha cidade é Paris.',
        'Meu nome homenageia o engenheiro Gustave Eiffel.',
        'Sou a Torre Eiffel.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Mona Lisa',
      category: 'COISA',
      theme: 'ARTES VISUAIS',
      imageUrl: 'https://images.unsplash.com/photo-1577083552431-6e5fd01aa342?auto=format&fit=crop&w=1200&q=85',
      aliases: ['la gioconda', 'gioconda'],
      clues: [
        'Sou uma obra de arte que desperta debates há séculos.',
        'Minha expressão é um dos elementos mais estudados de minha composição.',
        'Minha paisagem de fundo parece distante e pouco definida.',
        'A técnica utilizada cria transições suaves entre luz e sombra.',
        'Minha figura principal está sentada e olha em direção ao observador.',
        'Minha identidade está associada a uma mulher da Itália renascentista.',
        'A pintura foi realizada sobre uma placa de madeira.',
        'Meu suporte é feito de álamo.',
        'Minha composição utiliza a técnica do sfumato.',
        'Minha autoria é atribuída a um artista que também estudava engenharia e anatomia.',
        'Esse artista viveu entre os séculos XV e XVI.',
        'A obra pode ter sido iniciada por volta de 1503.',
        'Meu nome alternativo é La Gioconda.',
        'Sou frequentemente associada a Lisa Gherardini.',
        'Minha pintura foi levada para a França.',
        'Fui exposta no Museu do Louvre.',
        'Meu retrato ficou famoso por um sorriso discreto.',
        'Meu autor é Leonardo da Vinci.',
        'Sou um dos retratos mais conhecidos da história da arte.',
        'Sou a Mona Lisa.',
      ],
    ),
    PerfilSecretoCard(
      answer: '1500',
      category: 'ANO',
      theme: 'HISTÓRIA DO BRASIL',
      imageUrl: 'https://images.unsplash.com/photo-1461360370896-922624d12aa1?auto=format&fit=crop&w=1200&q=85',
      aliases: ['mil e quinhentos'],
      clues: [
        'Fui um marco de mudanças nas relações entre continentes.',
        'Meu período histórico está associado às grandes navegações europeias.',
        'Uma expedição portuguesa cruzou o oceano Atlântico em meu ano.',
        'A viagem tinha como destino as rotas comerciais do Oriente.',
        'A expedição era comandada por Pedro Álvares Cabral.',
        'A frota partiu de Lisboa em março.',
        'A chegada à costa americana aconteceu em abril.',
        'O primeiro contato ocorreu em uma região que hoje pertence à Bahia.',
        'A carta de Pero Vaz de Caminha descreveu parte dos acontecimentos.',
        'A frota portuguesa encontrou povos indígenas que já habitavam o território.',
        'O episódio passou a integrar a narrativa da formação do Brasil colonial.',
        'A chegada portuguesa ocorreu em 22 de abril.',
        'O local é associado ao atual município de Porto Seguro.',
        'A expedição tomou posse da terra em nome da Coroa portuguesa.',
        'O território foi inicialmente chamado Ilha de Vera Cruz.',
        'O evento é conhecido como chegada dos portugueses ao Brasil.',
        'O comandante da expedição era Pedro Álvares Cabral.',
        'O acontecimento ocorreu no início do século XVI.',
        'Sou lembrado pela chegada portuguesa ao território que viria a ser o Brasil.',
        'Sou o ano de 1500.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Ada Lovelace',
      category: 'PESSOA',
      theme: 'COMPUTAÇÃO',
      imageUrl: 'https://images.unsplash.com/photo-1551836022-d5d88e9218df?auto=format&fit=crop&w=1200&q=85',
      aliases: ['ada', 'augusta ada king'],
      clues: [
        'Minha história atravessa matemática, linguagem e imaginação.',
        'Cresci em um ambiente que valorizava a educação formal.',
        'Tive contato com ideias de máquinas muito antes dos computadores modernos.',
        'Meus estudos dialogaram com o trabalho de um inventor britânico.',
        'Analisei uma máquina projetada para executar cálculos automaticamente.',
        'Percebi que uma máquina poderia manipular símbolos, não apenas números.',
        'Escrevi notas que se tornaram mais extensas que o texto que comentavam.',
        'Minhas anotações foram publicadas junto a uma tradução científica.',
        'Descrevi uma sequência de operações para uma máquina hipotética.',
        'Essa sequência é frequentemente tratada como um algoritmo pioneiro.',
        'Minha contribuição está ligada à Máquina Analítica.',
        'A máquina foi idealizada por Charles Babbage.',
        'Meu trabalho antecipou ideias importantes da programação.',
        'Também imaginei aplicações musicais para máquinas de cálculo.',
        'Vivi no Reino Unido durante o século XIX.',
        'Nasci em Londres em 1815.',
        'Meu pai foi o poeta Lord Byron.',
        'Recebi o título de condessa de Lovelace.',
        'Sou lembrada como pioneira da programação.',
        'Meu nome é Ada Lovelace.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Ayrton Senna',
      category: 'PESSOA',
      theme: 'AUTOMOBILISMO',
      imageUrl: 'https://images.unsplash.com/photo-1503736334956-4c8f8e92946d?auto=format&fit=crop&w=1200&q=85',
      aliases: ['senna'],
      clues: [
        'Minha trajetória foi marcada por precisão, disciplina e velocidade.',
        'Comecei a competir ainda jovem em uma modalidade de esporte a motor.',
        'A chuva se tornou parte importante da minha reputação nas pistas.',
        'Minha carreira internacional ganhou força em categorias de formação.',
        'Conquistei títulos antes de chegar à principal categoria do automobilismo.',
        'Minha estreia na Fórmula 1 aconteceu em 1984.',
        'Conduzi carros de equipes como Lotus, McLaren e Williams.',
        'Minha rivalidade esportiva com Alain Prost marcou uma época.',
        'Venci corridas em circuitos de diferentes continentes.',
        'Meu desempenho em Mônaco ficou especialmente conhecido.',
        'Conquistei três campeonatos mundiais de Fórmula 1.',
        'Meus títulos vieram em 1988, 1990 e 1991.',
        'Minha primeira vitória na Fórmula 1 aconteceu em Portugal.',
        'Também venci diversas vezes o Grande Prêmio do Brasil.',
        'Minha carreira foi acompanhada por milhões de brasileiros.',
        'Nasci em São Paulo.',
        'Meu capacete amarelo se tornou uma imagem reconhecida.',
        'Minha última equipe na Fórmula 1 foi a Williams.',
        'Morri durante uma corrida em Ímola, em 1994.',
        'Sou Ayrton Senna.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Coliseu',
      category: 'LUGAR',
      theme: 'ROMA ANTIGA',
      imageUrl: 'https://images.unsplash.com/photo-1552832230-c0197dd311b5?auto=format&fit=crop&w=1200&q=85',
      aliases: ['coliseu de roma', 'anfiteatro flavio', 'anfiteatro flaviano'],
      clues: [
        'Sou uma construção pública criada para grandes espetáculos.',
        'Minha arquitetura combina engenharia, circulação e arquibancadas.',
        'Fui erguido durante o governo de uma dinastia romana.',
        'Minha construção começou no século I da era comum.',
        'Minha inauguração foi celebrada com jogos e eventos públicos.',
        'Podia receber dezenas de milhares de espectadores.',
        'Possuía sistemas de corredores e acessos distribuídos por níveis.',
        'Meu desenho permitia organizar rapidamente a entrada e a saída do público.',
        'Combates de gladiadores estão associados à minha história.',
        'Também recebi caçadas encenadas e outros espetáculos.',
        'Minha estrutura original incluía áreas subterrâneas.',
        'Esses espaços eram chamados de hipogeu.',
        'Fui construído em grande parte com pedra e concreto romano.',
        'Meu nome antigo está ligado à dinastia Flávia.',
        'Fiquei próximo a uma estátua colossal que ajudou a popularizar meu nome atual.',
        'Estou no centro histórico de Roma.',
        'Minha construção foi iniciada por Vespasiano.',
        'Tito inaugurou o edifício.',
        'Sou um dos monumentos mais conhecidos da Itália.',
        'Sou o Coliseu.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Ilha de Páscoa',
      category: 'LUGAR',
      theme: 'ARQUEOLOGIA E OCEANO',
      imageUrl: 'https://images.unsplash.com/photo-1501785888041-af3ef285b470?auto=format&fit=crop&w=1200&q=85',
      aliases: ['rapa nui', 'ilha rapa nui', 'easter island'],
      clues: [
        'Sou um território insular muito distante de grandes massas continentais.',
        'Minha paisagem reúne áreas vulcânicas e campos abertos.',
        'Minha história é estudada por arqueólogos e especialistas em navegação.',
        'Minha população ancestral desenvolveu uma cultura própria.',
        'Tenho plataformas cerimoniais construídas com grandes blocos de pedra.',
        'Algumas dessas plataformas ficam próximas à costa.',
        'Minha tradição oral preserva histórias de linhagens e migrações.',
        'Um sistema de escrita associado a mim ainda não foi plenamente decifrado.',
        'Minha cultura é conhecida como Rapa Nui.',
        'Grandes esculturas de pedra são meu símbolo mais conhecido.',
        'Essas esculturas representam figuras humanas estilizadas.',
        'Muitas foram talhadas em uma pedreira vulcânica.',
        'Algumas esculturas possuem uma espécie de adorno sobre a cabeça.',
        'Meu território pertence politicamente ao Chile.',
        'Fico no oceano Pacífico sul.',
        'A cidade principal é Hanga Roa.',
        'Os navegadores europeus chegaram no domingo de Páscoa de 1722.',
        'Meu nome indígena é Rapa Nui.',
        'Sou famosa pelos moais.',
        'Sou a Ilha de Páscoa.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Telescópio',
      category: 'COISA',
      theme: 'ASTRONOMIA',
      imageUrl: 'https://images.unsplash.com/photo-1517976487492-5750f3195933?auto=format&fit=crop&w=1200&q=85',
      aliases: ['telescopio'],
      clues: [
        'Sou um instrumento que amplia a capacidade humana de observar.',
        'Posso revelar detalhes que os olhos sozinhos não distinguem.',
        'Existem versões que funcionam fora da luz visível.',
        'Alguns modelos precisam de locais escuros e estáveis.',
        'Posso ser instalado em observatórios ou transportado em missões espaciais.',
        'Minha qualidade depende de abertura, óptica e condições de observação.',
        'Modelos diferentes usam lentes, espelhos ou antenas.',
        'A montagem ajuda a acompanhar objetos em movimento aparente.',
        'Posso registrar galáxias, nebulosas e planetas.',
        'Alguns modelos captam ondas de rádio emitidas pelo espaço.',
        'Um dos meus tipos mais conhecidos utiliza espelhos para formar imagens.',
        'Galileu aperfeiçoou um instrumento desse tipo para observar o céu.',
        'As luas de Júpiter foram observadas com um dos primeiros modelos astronômicos.',
        'O Hubble é um exemplo famoso colocado em órbita.',
        'O James Webb observa principalmente em infravermelho.',
        'Meu nome vem de palavras gregas ligadas a longe e observar.',
        'Posso ser refrator ou refletor.',
        'Sou utilizado por astrônomos profissionais e amadores.',
        'Aponto para objetos muito distantes.',
        'Sou um telescópio.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Violino',
      category: 'COISA',
      theme: 'MÚSICA E INSTRUMENTOS',
      imageUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&w=1200&q=85',
      aliases: [],
      clues: [
        'Minha voz pode ser suave, intensa ou bastante brilhante.',
        'Sou comum em conjuntos de câmara e grandes orquestras.',
        'Minha execução exige coordenação fina entre as mãos.',
        'A altura das notas muda conforme os dedos pressionam as cordas.',
        'Normalmente sou apoiado entre o ombro e o queixo.',
        'Um arco é usado para colocar minhas cordas em vibração.',
        'Também posso ser tocado sem arco, com os dedos.',
        'Tenho quatro cordas afinadas em intervalos de quinta.',
        'Meu corpo tradicional é construído principalmente em madeira.',
        'A caixa de ressonância amplifica o som produzido pelas cordas.',
        'O cavalete transmite a vibração para o tampo.',
        'O arco tradicional utiliza crina esticada.',
        'Antonio Stradivari construiu exemplares históricos muito valorizados.',
        'Faço parte da família das cordas friccionadas.',
        'Sou menor e geralmente mais agudo que a viola.',
        'Meu repertório inclui concertos de Vivaldi e Paganini.',
        'Sou frequentemente associado à música clássica.',
        'O músico que me toca é chamado violinista.',
        'Tenho quatro cordas e um arco.',
        'Sou o violino.',
      ],
    ),
    PerfilSecretoCard(
      answer: '1989',
      category: 'ANO',
      theme: 'HISTÓRIA CONTEMPORÂNEA',
      imageUrl: 'https://images.unsplash.com/photo-1519608487953-e999c86e7455?auto=format&fit=crop&w=1200&q=85',
      aliases: ['mil novecentos e oitenta e nove'],
      clues: [
        'Fui um ano de mudanças políticas profundas em diferentes regiões.',
        'Vários governos enfrentaram movimentos populares e reformas.',
        'A Guerra Fria entrou em uma fase decisiva durante meu período.',
        'Diversos países do Leste Europeu passaram por transformações.',
        'A Polônia realizou eleições parcialmente livres.',
        'O governo comunista polonês perdeu o monopólio do poder.',
        'A Hungria abriu parte de suas fronteiras ocidentais.',
        'A Revolução de Veludo ocorreu na antiga Tchecoslováquia.',
        'O regime de Nicolae Ceaușescu caiu na Romênia.',
        'Protestos estudantis e populares marcaram a China.',
        'O massacre da Praça da Paz Celestial ocorreu em meu ano.',
        'A União Soviética ainda existia, mas enfrentava reformas e tensões.',
        'George H. W. Bush era presidente dos Estados Unidos.',
        'Mikhail Gorbachev liderava a União Soviética.',
        'Uma fronteira fortificada europeia começou a perder seu significado político.',
        'Milhares de pessoas atravessaram uma passagem antes restrita.',
        'A abertura ocorreu em novembro.',
        'O Muro de Berlim começou a ser derrubado.',
        'Sou lembrado como um marco do fim da divisão da Alemanha.',
        'Sou o ano de 1989.',
      ],
    ),
    PerfilSecretoCard(
      answer: 'Cataratas do Iguaçu',
      category: 'LUGAR',
      theme: 'NATUREZA',
      imageUrl: 'https://images.unsplash.com/photo-1432405972618-c60b0225b8f9?auto=format&fit=crop&w=1200&q=85',
      aliases: ['cataratas iguacu', 'iguacu'],
      clues: [
        'Sou uma paisagem natural formada por água em movimento.',
        'Minha força pode ser ouvida antes mesmo de ser vista de perto.',
        'Minha região abriga grande biodiversidade.',
        'Meu conjunto possui dezenas de quedas de diferentes alturas.',
        'Minha vazão muda bastante conforme as chuvas.',
        'Uma parte importante de mim está protegida por parques nacionais.',
        'Sou reconhecida como patrimônio natural de grande importância.',
        'Meu nome tem origem em uma língua indígena.',
        'A palavra que me nomeia está associada a água grande.',
        'Sou formada pelo rio Iguaçu.',
        'Meu conjunto fica na fronteira entre dois países sul-americanos.',
        'O lado brasileiro está no estado do Paraná.',
        'O lado argentino fica na província de Misiones.',
        'A cidade brasileira mais associada a mim é Foz do Iguaçu.',
        'Uma de minhas quedas mais famosas é a Garganta do Diabo.',
        'A Garganta do Diabo é uma queda em formato de ferradura.',
        'Sou um dos principais destinos turísticos do Paraná.',
        'O rio que me forma deságua no rio Paraná.',
        'Sou uma das maiores sequências de quedas dágua do mundo.',
        'Sou as Cataratas do Iguaçu.',
      ],
    ),
  ];

  late List<RoomPlayer> _players;
  late List<PerfilSecretoCard> _deck;
  final Map<String, int> _scores = {};
  final Set<int> _revealedClues = {};
  final List<int> _revealedClueOrder = [];

  /// Ordem das pistas desta carta, embaralhada a cada rodada. As pistas
  /// são escritas da mais vaga para a mais entregue (a última diz a
  /// resposta); sem embaralhar, bastaria escolher o número 20 primeiro.
  List<int> _clueOrder = const [];
  final List<Map<String, Object?>> _guessLog = [];
  int _roundIndex = 0;
  int _activePlayerIndex = 0;
  int? _pendingClueIndex;
  String? _roundWinnerId;
  bool _roundDone = false;
  bool _matchDone = false;
  String _result =
      'A primeira pessoa escolhe uma pista. O mediador lê e os palpites seguem em ordem.';

  int get _readerIndex => _roundIndex % _players.length;
  RoomPlayer get _reader => _players[_readerIndex];
  RoomPlayer get _activePlayer => _players[_activePlayerIndex];
  PerfilSecretoCard get _currentCard => _deck[_roundIndex];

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

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError('Perfil Secreto precisa de 2 a 8 participantes.');
    }
    _players = List<RoomPlayer>.from(players);
    _reset();
  }

  void _reset() {
    _deck = cards.toList()..shuffle(_random);
    _scores
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, 0)));
    _roundIndex = 0;
    _activePlayerIndex = 1 % _players.length;
    _pendingClueIndex = null;
    _roundWinnerId = null;
    _roundDone = false;
    _matchDone = false;
    _revealedClues.clear();
    _revealedClueOrder.clear();
    _guessLog.clear();
    _shuffleClues();
    _result =
        'O mediador é ' +
        _reader.name +
        '. ' +
        _activePlayer.name +
        ', escolha a primeira pista.';
  }

  void _shuffleClues() {
    _clueOrder = List<int>.generate(cluesPerCard, (index) => index)
      ..shuffle(_random);
  }

  String _clueText(int displayNumber) =>
      _currentCard.clues[_clueOrder[displayNumber - 1]];

  String _normalize(String value) {
    var result = value.toLowerCase().trim();
    const substitutions = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'í': 'i',
      'ì': 'i',
      'î': 'i',
      'ï': 'i',
      'ó': 'o',
      'ò': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'ú': 'u',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ç': 'c',
    };
    for (final entry in substitutions.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    result = result
        .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceFirst(RegExp(r'^(o|a|os|as|um|uma) '), '');
    // "bússolas" ou "as bússolas" contam como "bússola".
    if (result.length > 3 && result.endsWith('s') && !result.contains(' ')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  bool _matches(String guess) {
    final candidate = _normalize(guess);
    if (candidate == _normalize(_currentCard.answer)) return true;
    return _currentCard.aliases.any((alias) => candidate == _normalize(alias));
  }

  void _advanceGuesser() {
    var next = (_activePlayerIndex + 1) % _players.length;
    while (next == _readerIndex) {
      next = (next + 1) % _players.length;
    }
    _activePlayerIndex = next;
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final matches = _players.where((entry) => entry.id == playerId);
    if (matches.isEmpty) return {'gameId': gameId, 'phase': 'unavailable'};
    final player = matches.first;
    final isReader = playerId == _reader.id;
    final isMyTurn = !_roundDone && playerId == _activePlayer.id;
    final canChooseClue = isMyTurn && _pendingClueIndex == null;
    final canGuess = isMyTurn && _pendingClueIndex != null;
    final canSeeAnswer = isReader || _roundDone;
    final revealed = [
      for (final clueIndex in _revealedClueOrder)
        {'number': clueIndex + 1, 'text': _clueText(clueIndex + 1)},
    ];
    final available = [
      for (var number = 1; number <= cluesPerCard; number++)
        if (!_revealedClues.contains(number - 1)) number,
    ];
    return {
      'gameId': gameId,
      'phase': _matchDone
          ? 'finished'
          : (_roundDone ? 'round_finished' : 'playing'),
      'round': _roundIndex + 1,
      'totalRounds': _players.length,
      'category': _currentCard.category,
      // O tema entrega demais (ex.: "NAVEGAÇÃO"); só aparece no fim da carta.
      'theme': _roundDone ? _currentCard.theme : null,
      'totalClues': cluesPerCard,
      'revealedClueCount': _revealedClueOrder.length,
      'revealedClues': revealed,
      'availableClueNumbers': available,
      'pendingClueNumber': _pendingClueIndex == null
          ? 0
          : _pendingClueIndex! + 1,
      'pendingClueText': _pendingClueIndex == null
          ? null
          : _clueText(_pendingClueIndex! + 1),
      'guessLog': List<Map<String, Object?>>.from(_guessLog),
      'isHost': player.isHost,
      'winnerNames': _matchDone ? _winnerNames() : const <String>[],
      'isReader': isReader,
      'readerName': _reader.name,
      'isMyTurn': isMyTurn,
      'canChooseClue': canChooseClue,
      'canGuess': canGuess,
      'activePlayerName': _roundDone ? '' : _activePlayer.name,
      'canAdvance': player.isHost && _roundDone && !_matchDone,
      'answer': canSeeAnswer ? _currentCard.answer : null,
      'imageUrl': _roundDone ? _currentCard.imageUrl : null,
      'roundWinnerId': _roundWinnerId,
      'roundWinnerName': _roundWinnerId == null
          ? null
          : _players.firstWhere((entry) => entry.id == _roundWinnerId).name,
      'result': _result,
      'players': [
        for (final entry in _players)
          {
            'id': entry.id,
            'name': entry.name,
            'score': _scores[entry.id] ?? 0,
            'isMe': entry.id == playerId,
            'isReader': entry.id == _reader.id,
            'isActive': !_roundDone && entry.id == _activePlayer.id,
          },
      ],
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.any((entry) => entry.id == playerId)) {
      return 'Você não está nesta partida.';
    }
    if (action['kind'] == 'jogar_de_novo') {
      final player = _players.firstWhere((entry) => entry.id == playerId);
      if (!player.isHost) return 'Só o anfitrião pode reiniciar a partida.';
      if (!isFinished) return 'A partida ainda não terminou.';
      _reset();
      return null;
    }
    if (isFinished) return 'A partida já terminou.';

    if (action['kind'] == 'reveal_clue') {
      if (_roundDone) return 'Este perfil já foi encerrado.';
      if (playerId == _reader.id) {
        return 'O mediador não escolhe pistas nem envia palpites.';
      }
      if (playerId != _activePlayer.id) {
        return 'Aguarde sua vez de escolher uma pista.';
      }
      if (_pendingClueIndex != null) {
        return 'Envie seu palpite para liberar a próxima vez.';
      }
      final rawNumber = action['number'];
      if (rawNumber is! num ||
          rawNumber < 1 ||
          rawNumber > cluesPerCard ||
          rawNumber % 1 != 0) {
        return 'Escolha uma pista entre 1 e 20.';
      }
      final clueIndex = rawNumber.toInt() - 1;
      if (_revealedClues.contains(clueIndex)) {
        return 'Essa pista já foi revelada. Escolha outra.';
      }
      _revealedClues.add(clueIndex);
      _revealedClueOrder.add(clueIndex);
      _pendingClueIndex = clueIndex;
      _result =
          'Pista ' +
          rawNumber.toInt().toString() +
          ' revelada. ' +
          _activePlayer.name +
          ', envie seu palpite.';
      return null;
    }

    if (action['kind'] == 'guess') {
      if (_roundDone) return 'Este perfil já foi encerrado.';
      if (playerId == _reader.id) {
        return 'O mediador não pode adivinhar a própria carta.';
      }
      if (playerId != _activePlayer.id) {
        return 'Aguarde a vez de ' + _activePlayer.name + '.';
      }
      if (_pendingClueIndex == null) {
        return 'Escolha uma pista antes de enviar um palpite.';
      }
      final guess = action['answer'];
      if (guess is! String || guess.trim().isEmpty || guess.length > 80) {
        return 'Digite um palpite válido.';
      }
      final alreadyTried = _guessLog.any(
        (entry) => _normalize(entry['text'] as String) == _normalize(guess),
      );
      if (alreadyTried) {
        return 'Esse palpite já foi tentado nesta carta. Tente outro — sua vez continua.';
      }
      _guessLog.add({
        'name': _activePlayer.name,
        'text': guess.trim(),
        'correct': _matches(guess),
      });

      final readerName = _reader.name;
      final revealedCount = _revealedClueOrder.length;
      if (_matches(guess)) {
        final winner = _players.firstWhere((entry) => entry.id == playerId);
        final winnerPoints = cluesPerCard - revealedCount;
        _scores[_reader.id] = (_scores[_reader.id] ?? 0) + revealedCount;
        _scores[playerId] = (_scores[playerId] ?? 0) + winnerPoints;
        _roundWinnerId = playerId;
        _roundDone = true;
        _result =
            winner.name +
            ' acertou com ' +
            revealedCount.toString() +
            (revealedCount == 1 ? ' pista' : ' pistas') +
            ' e recebeu ' +
            winnerPoints.toString() +
            ' pontos. ' +
            readerName +
            ', mediador, recebeu ' +
            revealedCount.toString() +
            ' pontos.';
        return null;
      }

      _pendingClueIndex = null;
      _advanceGuesser();
      if (_revealedClueOrder.length == cluesPerCard) {
        _scores[_reader.id] = (_scores[_reader.id] ?? 0) + cluesPerCard;
        _roundDone = true;
        _result =
            'As vinte pistas foram usadas. ' +
            readerName +
            ' recebe 20 pontos como mediador.';
      } else {
        _result =
            'O palpite não confere. A vez passa para ' +
            _activePlayer.name +
            '.';
      }
      return null;
    }

    if (action['kind'] == 'advance') {
      final player = _players.firstWhere((entry) => entry.id == playerId);
      if (!player.isHost) return 'Somente o anfitrião pode avançar o perfil.';
      if (!_roundDone) return 'A rodada ainda está em andamento.';
      if (_roundIndex + 1 >= _players.length) {
        _matchDone = true;
        _result = 'Todos já foram mediadores. Confira a classificação final.';
        return null;
      }
      _roundIndex++;
      _activePlayerIndex = (_readerIndex + 1) % _players.length;
      _pendingClueIndex = null;
      _roundWinnerId = null;
      _roundDone = false;
      _revealedClues.clear();
      _revealedClueOrder.clear();
      _guessLog.clear();
      _shuffleClues();
      _result =
          'O mediador agora é ' +
          _reader.name +
          '. ' +
          _activePlayer.name +
          ', escolha uma pista.';
      return null;
    }
    return 'Ação desconhecida.';
  }

  List<String> _winnerNames() {
    final best = _scores.values.fold(
      0,
      (top, value) => value > top ? value : top,
    );
    return [
      for (final player in _players)
        if ((_scores[player.id] ?? 0) == best) player.name,
    ];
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
    'Saída',
    'Praça das Flores',
    'Mercado Velho',
    'Imposto Municipal',
    'Estação Central',
    'Alameda das Artes',
    'Sorte ou Azar',
    'Jardim do Sol',
    'Porto dos Ventos',
    'Fundo da Cidade',
    'Rua das Oficinas',
    'Bairro das Palmeiras',
    'Pedágio Urbano',
    'Avenida Imperial',
    'Centro Financeiro',
    'Sorte ou Azar',
    'Parque das Nações',
    'Distrito das Torres',
    'Banco Comunitário',
    'Estação Norte',
    'Taxa de Serviços',
    'Praia do Farol',
    'Cidade Histórica',
    'Praça da Vitória',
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
  String _result =
      'A partida começou. Lance os dados para movimentar sua peça.';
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

  static int houseCost(int currentHouses) => houseBaseCost + currentHouses * 40;

  static int housesValue(int houses) {
    var total = 0;
    for (var i = 0; i < houses; i++) {
      total += houseCost(i);
    }
    return total;
  }

  List<int> _groupTiles(String group) => [
    for (final entry in properties.entries)
      if (entry.value['group'] == group) entry.key,
  ];

  bool _ownsFullGroup(String playerId, int tile) {
    final group = properties[tile]?['group'] as String?;
    if (group == null) return false;
    return _groupTiles(group).every((index) => _owners[index] == playerId);
  }

  /// Aluguel com melhorias e bônus de grupo completo (dobra). O guia
  /// prometia esse bônus, mas o motor não o aplicava.
  int _rentFor(int tile) {
    final base = properties[tile]!['rent'] as int;
    final owner = _owners[tile];
    final groupMultiplier = owner != null && _ownsFullGroup(owner, tile)
        ? 2
        : 1;
    return base * (1 + (_houses[tile] ?? 0)) * groupMultiplier;
  }

  int _netWorth(String playerId) {
    var total = _money[playerId] ?? 0;
    for (final entry in _owners.entries) {
      if (entry.value == playerId) {
        final price = properties[entry.key]?['price'] as int? ?? 0;
        total += price + housesValue(_houses[entry.key] ?? 0);
      }
    }
    return total;
  }

  String _nameOf(String playerId) =>
      _players.firstWhere((player) => player.id == playerId).name;

  /// Paga uma dívida liquidando bens antes de declarar falência:
  /// vende melhorias (metade do custo) e depois propriedades (metade
  /// do preço) ao banco. Antes, quem tinha patrimônio mas pouco caixa
  /// falia na hora e entregava tudo ao credor.
  /// Retorna true se a dívida foi paga.
  bool _payDebt(String playerId, int amount, {String? creditorId}) {
    if ((_money[playerId] ?? 0) < amount) {
      final sold = <String>[];
      // Melhorias primeiro: são o bem mais fácil de desfazer.
      for (final tile in _owners.keys.toList()) {
        while (_owners[tile] == playerId &&
            (_houses[tile] ?? 0) > 0 &&
            (_money[playerId] ?? 0) < amount) {
          final houses = _houses[tile]!;
          _houses[tile] = houses - 1;
          _money[playerId] =
              (_money[playerId] ?? 0) + houseCost(houses - 1) ~/ 2;
          sold.add('uma melhoria de ' + tiles[tile]);
        }
      }
      for (final tile in _owners.keys.toList()) {
        if ((_money[playerId] ?? 0) >= amount) break;
        if (_owners[tile] != playerId) continue;
        final price = properties[tile]!['price'] as int;
        _owners.remove(tile);
        _houses.remove(tile);
        _money[playerId] = (_money[playerId] ?? 0) + price ~/ 2;
        sold.add(tiles[tile]);
      }
      if (sold.isNotEmpty) {
        _result =
            _nameOf(playerId) +
            ' vendeu ' +
            sold.join(', ') +
            ' ao banco para cobrir a dívida. ';
      } else {
        _result = '';
      }
    } else {
      _result = '';
    }
    if ((_money[playerId] ?? 0) < amount) return false;
    _money[playerId] = (_money[playerId] ?? 0) - amount;
    if (creditorId != null) {
      _money[creditorId] = (_money[creditorId] ?? 0) + amount;
    }
    return true;
  }

  List<RoomPlayer> get _activePlayers =>
      _players.where((player) => !_bankrupt.contains(player.id)).toList();

  String? _ownerName(int tile) {
    final id = _owners[tile];
    if (id == null) return null;
    return _players.firstWhere((player) => player.id == id).name;
  }

  bool _isTie = false;

  void _endByWorth() {
    final candidates = _activePlayers.isEmpty ? _players : _activePlayers;
    int assetsOf(String id) =>
        _owners.values.where((owner) => owner == id).length;
    candidates.sort((a, b) {
      final worth = _netWorth(b.id).compareTo(_netWorth(a.id));
      if (worth != 0) return worth;
      final cash = (_money[b.id] ?? 0).compareTo(_money[a.id] ?? 0);
      if (cash != 0) return cash;
      return assetsOf(b.id).compareTo(assetsOf(a.id));
    });
    _winnerId = candidates.first.id;
    _phase = 'finished';
    _isTie =
        candidates.length > 1 &&
        _netWorth(candidates[0].id) == _netWorth(candidates[1].id);
    _result =
        candidates.first.name +
        ' venceu com patrimônio de ' +
        _netWorth(candidates.first.id).toString() +
        ' moedas' +
        (_isTie
            ? ' (empate no patrimônio; desempate por caixa e propriedades).'
            : '.');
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
    _result = _nameOf(playerId) + ' declarou falência e saiu da disputa.';
    _turnCount++;
    if (_activePlayers.length <= 1 || _turnCount >= _turnLimit) {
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
      ..addEntries(
        _players.map((player) => MapEntry(player.id, startingMoney)),
      );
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
    _isTie = false;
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
            'rent': _rentFor(entry.key),
            'group': entry.value['group'],
            'groupOwned': _groupTiles(entry.value['group'] as String)
                .where((index) => _owners[index] == playerId)
                .length,
            'groupSize': _groupTiles(entry.value['group'] as String).length,
            'groupComplete': _ownsFullGroup(playerId, entry.key),
            'nextBuildCost': (_houses[entry.key] ?? 0) >= houseLimit
                ? null
                : houseCost(_houses[entry.key] ?? 0),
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
      'canBuild':
          current &&
          _phase == 'turn_end' &&
          assets.any(
            (asset) =>
                (asset['houses'] as int) < houseLimit &&
                (_money[playerId] ?? 0) >= houseCost(asset['houses'] as int),
          ),
      'isTie': _isTie,
      'objective': 'Após ' + roundsPerPlayer.toString() + ' ciclos, vence o maior patrimônio (caixa + propriedades + melhorias). Grupo completo dobra o aluguel; dívida sem caixa vende bens ao banco antes da falência.',
      'myMoney': _money[playerId] ?? 0,
      'myNetWorth': _netWorth(playerId),
      'myAssets': assets,
      'pendingProperty': _pendingProperty == null
          ? null
          : {
              'index': _pendingProperty,
              'name': tiles[_pendingProperty!],
              'price': properties[_pendingProperty!]!['price'],
              'rent': properties[_pendingProperty!]!['rent'],
              'group': properties[_pendingProperty!]!['group'],
              'groupOwned': _groupTiles(
                properties[_pendingProperty!]!['group'] as String,
              ).where((index) => _owners[index] == playerId).length,
              'groupSize': _groupTiles(
                properties[_pendingProperty!]!['group'] as String,
              ).length,
            },
      'buildCost': houseBaseCost,
      'houseLimit': houseLimit,
      'dice': [_diceOne, _diceTwo],
      'result': _result,
      'winnerId': _winnerId,
      'winnerName': _winnerId == null
          ? null
          : _players.firstWhere((player) => player.id == _winnerId).name,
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
            'currentRent':
                properties.containsKey(index) && _owners[index] != null
                ? _rentFor(index)
                : properties[index]?['rent'],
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
    if (!_players.any((player) => player.id == playerId)) {
      return 'Você não está nesta partida.';
    }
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
      var salaryNote = '';
      if (before + steps >= tiles.length) {
        _money[playerId] = (_money[playerId] ?? 0) + 200;
        salaryNote =
            _nameOf(playerId) + ' passou pela Saída e recebeu 200 moedas. ';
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
            _result =
                _nameOf(playerId) +
                ' chegou a ' +
                tiles[after] +
                ' e decide se compra.';
          } else {
            _phase = 'turn_end';
            _result =
                _nameOf(playerId) +
                ' chegou a ' +
                tiles[after] +
                ', mas não tem moedas suficientes para comprar.';
          }
        } else if (ownerId != playerId) {
          final rent = _rentFor(after);
          final groupNote = _ownsFullGroup(ownerId, after)
              ? ' (grupo completo: aluguel dobrado)'
              : '';
          if (!_payDebt(playerId, rent, creditorId: ownerId)) {
            _bankruptPlayer(playerId, creditorId: ownerId);
          } else {
            _phase = 'turn_end';
            _result +=
                _nameOf(playerId) +
                ' pagou ' +
                rent.toString() +
                ' moedas de aluguel a ' +
                _nameOf(ownerId) +
                groupNote +
                '.';
          }
        } else {
          _phase = 'turn_end';
          _result =
              _nameOf(playerId) +
              ' chegou à própria propriedade ' +
              tiles[after] +
              '.';
        }
      } else if ([3, 12, 20].contains(after)) {
        final tax = after == 3 ? 100 : (after == 12 ? 150 : 90);
        if (!_payDebt(playerId, tax)) {
          _bankruptPlayer(playerId);
        } else {
          _phase = 'turn_end';
          _result +=
              'Taxa municipal: ' +
              _nameOf(playerId) +
              ' pagou ' +
              tax.toString() +
              ' moedas.';
        }
      } else if ([9, 18, 23].contains(after)) {
        final bonus = after == 9 ? 120 : (after == 18 ? 160 : 80);
        _money[playerId] = (_money[playerId] ?? 0) + bonus;
        _phase = 'turn_end';
        _result =
            'O fundo da cidade creditou ' +
            bonus.toString() +
            ' moedas a ' +
            _nameOf(playerId) +
            '.';
      } else if ([6, 15].contains(after)) {
        const events = [
          {'amount': 120, 'message': 'Um investimento local deu certo.'},
          {
            'amount': -80,
            'message': 'Uma reforma emergencial pesou no orçamento.',
          },
          {'amount': 180, 'message': 'Você recebeu um prêmio por inovação.'},
          {'amount': -120, 'message': 'Uma despesa inesperada chegou.'},
          {'amount': 60, 'message': 'Um antigo contrato rendeu dividendos.'},
        ];
        final event = events[_random.nextInt(events.length)];
        final amount = event['amount'] as int;
        if (amount < 0 && !_payDebt(playerId, -amount)) {
          _bankruptPlayer(playerId);
        } else {
          if (amount > 0) {
            _money[playerId] = (_money[playerId] ?? 0) + amount;
            _result = '';
          }
          _phase = 'turn_end';
          _result +=
              (event['message'] as String) +
              ' (' +
              _nameOf(playerId) +
              ': ' +
              (amount > 0 ? '+' : '') +
              amount.toString() +
              ' moedas).';
        }
      } else {
        _phase = 'turn_end';
        _result = after == 0
            ? _nameOf(playerId) + ' parou na Saída.'
            : _nameOf(playerId) + ' parou numa casa sem pagamento.';
      }
      if (salaryNote.isNotEmpty && !isFinished) {
        _result = salaryNote + _result;
      }
      return null;
    }

    if (kind == 'buy') {
      if (_phase != 'purchase' || _pendingProperty == null) {
        return 'Não há propriedade disponível para compra.';
      }
      final tile = _pendingProperty!;
      final price = properties[tile]!['price'] as int;
      if ((_money[playerId] ?? 0) < price) {
        return 'Saldo insuficiente para comprar.';
      }
      _money[playerId] = (_money[playerId] ?? 0) - price;
      _owners[tile] = playerId;
      _houses[tile] = 0;
      _pendingProperty = null;
      _phase = 'turn_end';
      _result =
          _nameOf(playerId) +
          ' comprou ' +
          tiles[tile] +
          ' por ' +
          price.toString() +
          ' moedas' +
          (_ownsFullGroup(playerId, tile)
              ? ' e completou o grupo: aluguel dobrado!'
              : '.');
      return null;
    }

    if (kind == 'pass') {
      if (_phase != 'purchase' || _pendingProperty == null) {
        return 'Não há compra pendente.';
      }
      _result =
          _nameOf(playerId) +
          ' decidiu não comprar ' +
          tiles[_pendingProperty!] +
          '.';
      _pendingProperty = null;
      _phase = 'turn_end';
      return null;
    }

    if (kind == 'build') {
      if (_phase != 'turn_end') {
        return 'Construa depois de resolver a casa onde parou.';
      }
      final tile = action['tile'];
      if (tile is! int ||
          _owners[tile] != playerId ||
          !properties.containsKey(tile)) {
        return 'Escolha uma propriedade sua.';
      }
      final houses = _houses[tile] ?? 0;
      if (houses >= houseLimit) {
        return 'Esta propriedade já atingiu o limite de melhorias.';
      }
      final cost = houseCost(houses);
      if ((_money[playerId] ?? 0) < cost) {
        return 'Saldo insuficiente para construir.';
      }
      _money[playerId] = (_money[playerId] ?? 0) - cost;
      _houses[tile] = houses + 1;
      _result =
          _nameOf(playerId) +
          ' construiu uma melhoria em ' +
          tiles[tile] +
          '. Novo aluguel: ' +
          _rentFor(tile).toString() +
          ' moedas.';
      return null;
    }

    if (kind == 'end_turn') {
      if (_phase != 'turn_end') {
        return 'Resolva a compra pendente antes de encerrar o turno.';
      }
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
  GrandeExpedicaoAdapter({Random? random})
    : _random = random ?? Random.secure();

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
      'failure':
          'Pedras se soltaram do paredão. A equipe escapou, mas saiu ferida.',
    },
    {
      'name': 'As galerias submersas',
      'region': 'Templo das Marés',
      'story': 'Corredores inundados levam ao interior do templo. Inscrições indicam que a água sobe em ciclos.',
      'challenge': 'Abrir a comporta no momento certo.',
      'difficulty': 4,
      'success':
          'A comporta se abriu e revelou o caminho para a câmara central.',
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

  /// Atalho arriscado: alvo +1 (antes +2 tornava etapas de dificuldade
  /// 5 impossíveis sem bússola: alvo 7 num dado de 6).
  static const int daringTargetBonus = 1;

  int _chancePercent(int target) {
    final needed = target - _preparedBonus;
    final faces = (7 - needed).clamp(0, 6);
    return (faces * 100 / 6).round();
  }

  Map<String, Object> get _encounter =>
      encounters[_stage.clamp(0, encounters.length - 1).toInt()];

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
    'safeTarget': _encounter['difficulty'],
    'daringTarget': (_encounter['difficulty'] as int) + daringTargetBonus,
    'safeChancePercent': _chancePercent(_encounter['difficulty'] as int),
    'daringChancePercent': _chancePercent(
      (_encounter['difficulty'] as int) + daringTargetBonus,
    ),
    'stagesRemaining': encounters.length - _stage,
    'objective': 'Vença as ' + encounters.length.toString() + ' etapas juntos. Cada tentativa gasta 1 provisão; falhar custa 1 de vitalidade. Atalho arriscado tem alvo +1 e rende 2 relíquias.',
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
    'canRest':
        _currentId == playerId &&
        !isFinished &&
        _health < maxHealth &&
        _supplies >= 2,
    'canPrepare':
        _currentId == playerId &&
        !isFinished &&
        _compasses > 0 &&
        _preparedBonus == 0,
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
      if (_phase == 'playing') {'name': _encounter['name'], 'completed': false},
    ],
  };

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (isFinished) return 'A expedição já terminou.';
    if (!_players.any((player) => player.id == playerId)) {
      return 'Você não está nesta expedição.';
    }
    if (_currentId != playerId) {
      return 'Aguarde sua vez de decidir pela equipe.';
    }

    final kind = action['kind'];
    if (kind == 'prepare') {
      if (_compasses <= 0 || _preparedBonus > 0) {
        return 'Não há outra bússola disponível agora.';
      }
      _compasses--;
      _preparedBonus = 2;
      _result =
          _players[_currentIndex].name +
          ' preparou a bússola (+2 no próximo teste) e ainda decide a rota.';
      return null;
    }

    if (kind == 'rest') {
      if (_health >= maxHealth) {
        return 'A equipe já está com a vitalidade completa.';
      }
      if (_supplies < 2) {
        return 'A equipe não tem provisões suficientes para descansar.';
      }
      _supplies -= 2;
      _health = (_health + 2).clamp(0, maxHealth).toInt();
      // Descansar não apaga a bússola preparada (antes apagava sem avisar).
      _result =
          _players[_currentIndex].name +
          ' organizou um descanso. A equipe recuperou vitalidade' +
          (_preparedBonus > 0 ? ' e manteve o bônus da bússola.' : '.');
      _advancePlayer();
      return null;
    }

    if (kind == 'explore') {
      if (_supplies <= 0) return 'A equipe ficou sem provisões.';
      final route = action['route'];
      if (route != 'safe' && route != 'daring') {
        return 'Escolha uma rota válida.';
      }
      final encounter = _encounter;
      final baseDifficulty = encounter['difficulty'] as int;
      final target =
          baseDifficulty + (route == 'daring' ? daringTargetBonus : 0);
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
        _result += route == 'daring'
            ? ' A rota ousada rendeu duas relíquias.'
            : ' A equipe recuperou uma relíquia.';
        if (_stage >= encounters.length) {
          _phase = 'won';
          _winnerText = 'A expedição foi concluída';
          final grade = _relics >= 13
              ? 'Lendária'
              : _relics >= 11
              ? 'Excelente'
              : _relics >= 9
              ? 'Audaciosa'
              : 'Segura';
          _result =
              'A equipe recuperou o artefato e regressou em segurança com ' +
              _relics.toString() +
              ' relíquias. Expedição ' +
              grade +
              '!';
        } else if (_supplies <= 0) {
          _phase = 'lost';
          _winnerText = 'A equipe ficou sem provisões';
          _result +=
              ' Sem provisões para continuar, a expedição foi encerrada.';
        }
      } else {
        _health = (_health - 1).clamp(0, maxHealth).toInt();
        _result = encounter['failure'] as String;
        if (_health <= 0 || _supplies <= 0) {
          _phase = 'lost';
          _winnerText = _health <= 0
              ? 'A equipe não resistiu'
              : 'A equipe ficou sem provisões';
          _result += ' A expedição chegou ao fim.';
        }
      }
      if (!isFinished) _advancePlayer();
      return null;
    }
    return 'Ação desconhecida.';
  }
}

/// Quiz Clássico: programa de auditório dourado para 2 a 8 celulares.
///
/// Todos recebem a mesma pergunta ao mesmo tempo e têm [questionTime] para
/// responder. Acerto vale os pontos-base da pergunta (100, 125 ou 150,
/// conforme a dificuldade cresce rodada a rodada), mais bônus de rapidez
/// (até 50, proporcional ao tempo que sobrou) e bônus de sequência (10 por
/// acerto seguido, até 30). Pontos e sequência só entram no placar na
/// revelação: antes disso o placar ao vivo entregaria quem acertou.
/// Quem não responde a tempo fica sem pontos e perde a sequência; o
/// anfitrião também pode encerrar a pergunta e, no fim, começar outra
/// partida com a mesma sala.
class QuizClassicoAdapter extends GameAdapter {
  QuizClassicoAdapter({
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

  static const int totalRounds = 10;
  static const int maxSpeedBonus = 50;
  static const int maxStreakBonus = 30;

  List<RoomPlayer> _players = [];
  List<QuizDeckEntry> _deck = [];
  final Map<String, int> _scores = {};
  final Map<String, int> _streaks = {};
  final Map<String, int> _answers = {};
  final Map<String, int> _roundPoints = {};
  final Map<String, int> _speedBonuses = {};
  int _round = 0;
  String _phase = 'answering';
  String _result = 'Prepare-se para a primeira pergunta.';
  DateTime? _deadline;
  Timer? _timer;
  int _lastSeconds = -1;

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

  QuizDeckEntry get _current => _deck[_round];

  String? get _hostId {
    for (final player in _players) {
      if (player.isHost) return player.id;
    }
    return _players.isEmpty ? null : _players.first.id;
  }

  int get _secondsLeft {
    final deadline = _deadline;
    if (_phase != 'answering' || deadline == null) return 0;
    final remaining = deadline.difference(_clock()).inMilliseconds;
    if (remaining <= 0) return 0;
    return (remaining / 1000).ceil();
  }

  List<String> get _winnerNames {
    if (_players.isEmpty) return const [];
    final best = _scores.values.fold<int>(0, (a, b) => a > b ? a : b);
    return [
      for (final player in _players)
        if ((_scores[player.id] ?? 0) == best) player.name,
    ];
  }

  @override
  void start(List<RoomPlayer> players) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(
        players.length,
        'players',
        'O Quiz Clássico aceita de 2 a 8 jogadores.',
      );
    }
    _players = List<RoomPlayer>.from(players);
    _resetMatch();
  }

  void _resetMatch() {
    _deck = buildQuizDeck(count: totalRounds, random: _random);
    _scores
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, 0)));
    _streaks
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, 0)));
    _round = 0;
    _result =
        'Valendo! A primeira pergunta está no ar: responda rápido para '
        'ganhar o bônus de rapidez.';
    _beginRound();
  }

  void _beginRound() {
    _answers.clear();
    _roundPoints.clear();
    _speedBonuses.clear();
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

  /// Encerra a pergunta se o tempo acabou. Retorna se houve revelação.
  bool _checkTimeout() {
    final deadline = _deadline;
    if (_phase != 'answering' || deadline == null) return false;
    if (_clock().isBefore(deadline)) return false;
    _reveal('Tempo esgotado! Confira a resposta certa.');
    return true;
  }

  void _reveal(String result) {
    _phase = 'reveal';
    _result = result;
    _timer?.cancel();
    _timer = null;
    for (final player in _players) {
      final correct = _answers[player.id] == _current.question.answer;
      _scores[player.id] =
          (_scores[player.id] ?? 0) + (_roundPoints[player.id] ?? 0);
      _streaks[player.id] = correct ? (_streaks[player.id] ?? 0) + 1 : 0;
    }
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    _checkTimeout();
    RoomPlayer? me;
    for (final player in _players) {
      if (player.id == playerId) me = player;
    }
    if (me == null || _deck.isEmpty) {
      return {'gameId': gameId, 'phase': 'unavailable'};
    }
    final reveal = _phase == 'reveal' || _phase == 'finished';
    final question = _current.question;
    final submitted = _answers.containsKey(playerId);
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
      'isMyTurn': _phase == 'answering' && !submitted,
      'hasAnswered': submitted,
      'myAnswer': _answers[playerId],
      'myRoundPoints': reveal ? (_roundPoints[playerId] ?? 0) : null,
      'mySpeedBonus': reveal ? (_speedBonuses[playerId] ?? 0) : null,
      'correctAnswer': reveal ? question.answer : null,
      'fact': reveal ? question.fact : null,
      'isHost': me.isHost,
      'canAdvance': me.isHost && _phase == 'reveal',
      'canForceReveal': me.isHost && _phase == 'answering',
      'canPlayAgain': me.isHost && isFinished,
      'answeredCount': _answers.length,
      'playerCount': _players.length,
      'result': _result,
      'winners': winners,
      'isTie': winners.length > 1,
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
            'roundPoints': reveal ? (_roundPoints[player.id] ?? 0) : null,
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
    switch (action['kind']) {
      case 'answer':
        if (_checkTimeout()) return 'O tempo desta pergunta acabou.';
        if (_phase != 'answering') return 'Aguarde a revelação da resposta.';
        if (_answers.containsKey(playerId)) {
          return 'Você já respondeu esta pergunta.';
        }
        final selected = action['choice'];
        final question = _current.question;
        if (selected is! int ||
            selected < 0 ||
            selected >= question.options.length) {
          return 'Escolha uma alternativa válida.';
        }
        final remainingMs = _deadline == null
            ? 0
            : _deadline!.difference(_clock()).inMilliseconds;
        final speedBonus = questionTime.inMilliseconds <= 0
            ? 0
            : (maxSpeedBonus * remainingMs / questionTime.inMilliseconds)
                  .round()
                  .clamp(0, maxSpeedBonus)
                  .toInt();
        _answers[playerId] = selected;
        if (selected == question.answer) {
          final streakBonus = min(
            maxStreakBonus,
            (_streaks[playerId] ?? 0) * 10,
          );
          _roundPoints[playerId] =
              question.basePoints + speedBonus + streakBonus;
          _speedBonuses[playerId] = speedBonus;
        } else {
          _roundPoints[playerId] = 0;
          _speedBonuses[playerId] = 0;
        }
        if (_answers.length == _players.length) {
          _reveal('Todos responderam. A resposta correta foi revelada.');
        } else {
          _result =
              'Respostas chegando: ${_answers.length} de '
              '${_players.length}.';
        }
        return null;
      case 'encerrar_pergunta':
        if (playerId != _hostId) {
          return 'Somente o anfitrião pode encerrar a pergunta.';
        }
        if (_phase != 'answering') return 'A pergunta já foi encerrada.';
        _reveal('O anfitrião encerrou a pergunta. Confira a correção.');
        return null;
      case 'advance':
        if (playerId != _hostId) {
          return 'Somente o anfitrião pode avançar a rodada.';
        }
        if (_phase != 'reveal') {
          return 'A correção precisa aparecer antes de avançar.';
        }
        if (_round + 1 >= totalRounds) {
          _phase = 'finished';
          final winners = _winnerNames;
          _result = winners.length > 1
              ? 'Empate no topo entre ${winners.join(' e ')}!'
              : 'As dez perguntas foram concluídas. '
                    '${winners.isEmpty ? '' : winners.first} venceu o Quiz Clássico!';
          return null;
        }
        _round++;
        _result = _round + 1 >= totalRounds
            ? 'Pergunta final! Ela vale mais pontos: é a hora da virada.'
            : 'Nova pergunta no ar. Valendo pontos!';
        _beginRound();
        return null;
      case 'jogar_de_novo':
        if (playerId != _hostId) {
          return 'Somente o anfitrião pode começar outra partida.';
        }
        if (!isFinished) return 'A partida ainda está em andamento.';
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

/// Forca cooperativa: a turma compartilha a mesma palavra, alterna as
/// letras e tenta completá-la antes de esgotar as oito tentativas.
/// Quem arriscar a palavra inteira pode fechar a rodada de uma vez,
/// mas um chute errado custa duas tentativas. O placar acumula entre
/// rodadas e a palavra sorteada nunca se repete em seguida.
class ForcaCooperativaAdapter extends GameAdapter {
  ForcaCooperativaAdapter({Random? random})
    : _random = random ?? Random.secure();

  final Random _random;
  static const int maxMistakes = 8;

  /// Palavras muito longas ou curtas demais desequilibram a rodada:
  /// o sorteio cooperativo fica entre 5 e 12 letras.
  static List<WordPuzzle> get cooperativePool => wordBank
      .where((puzzle) => puzzle.word.length >= 5 && puzzle.word.length <= 12)
      .toList();

  late List<RoomPlayer> _players;
  late WordPuzzle _puzzle;
  final Set<String> _usedLetters = {};
  final Map<String, int> _scores = {};
  int _mistakes = 0;
  int _turnIndex = 0;
  int _round = 1;
  String _phase = 'playing';
  String _result =
      'A palavra está escondida. A equipe deve descobrir uma letra por vez.';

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
  String get _hostId => _players
      .firstWhere((player) => player.isHost, orElse: () => _players.first)
      .id;
  bool get _won => _word.split('').every(_usedLetters.contains);

  WordPuzzle _drawPuzzle({String? avoidWord}) {
    final pool = cooperativePool;
    var puzzle = pool[_random.nextInt(pool.length)];
    // Evita repetir a palavra da rodada anterior sem travar o sorteio.
    var guard = 0;
    while (avoidWord != null && puzzle.word == avoidWord && guard < 8) {
      puzzle = pool[_random.nextInt(pool.length)];
      guard++;
    }
    return puzzle;
  }

  void _beginRound() {
    _usedLetters.clear();
    _mistakes = 0;
    _phase = 'playing';
    _result =
        'Rodada ' +
        _round.toString() +
        ': a palavra está escondida. '
            'A equipe deve descobrir uma letra por vez.';
  }

  @override
  void start(List<RoomPlayer> players) {
    _players = List<RoomPlayer>.from(players);
    _puzzle = _drawPuzzle();
    _scores
      ..clear()
      ..addEntries(_players.map((player) => MapEntry(player.id, 0)));
    _turnIndex = 0;
    _round = 1;
    _beginRound();
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final visible = _word
        .split('')
        .map((letter) => _usedLetters.contains(letter) ? letter : '')
        .toList();
    final done = isFinished;
    return {
      'gameId': gameId,
      'phase': _phase,
      'round': _round,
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
      'isHost': playerId == _hostId,
      'result': _result,
      'answer': done ? _word : null,
      'won': done && _won,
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

  static String _normaliseWord(String value) => value
      .toUpperCase()
      .replaceAll('Á', 'A')
      .replaceAll('À', 'A')
      .replaceAll('Ã', 'A')
      .replaceAll('Â', 'A')
      .replaceAll('É', 'E')
      .replaceAll('Ê', 'E')
      .replaceAll('Í', 'I')
      .replaceAll('Ó', 'O')
      .replaceAll('Ô', 'O')
      .replaceAll('Õ', 'O')
      .replaceAll('Ú', 'U')
      .replaceAll('Ç', 'C')
      .replaceAll(RegExp(r'[^A-Z]'), '');

  String _nameOf(String playerId) =>
      _players.firstWhere((player) => player.id == playerId).name;

  void _finishWithWin(String playerId, String lead) {
    // Bônus de fechamento: sobrar tentativa vale ponto para quem fecha.
    final bonus = maxMistakes - _mistakes;
    _scores[playerId] = (_scores[playerId] ?? 0) + bonus;
    _phase = 'finished';
    _result =
        lead +
        ' A equipe descobriu a palavra! Bônus de fechamento: +' +
        bonus.toString() +
        ' pontos para ' +
        _nameOf(playerId) +
        '.';
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    if (!_players.any((player) => player.id == playerId)) {
      return 'Você não está nesta partida.';
    }

    if (action['kind'] == 'jogar_de_novo') {
      if (playerId != _hostId) {
        return 'Só o anfitrião pode começar outra rodada.';
      }
      if (!isFinished) return 'A rodada ainda está em andamento.';
      _puzzle = _drawPuzzle(avoidWord: _word);
      _round++;
      // Quem começa gira a cada rodada, para o anfitrião não abrir sempre.
      _turnIndex = (_round - 1) % _players.length;
      _beginRound();
      return null;
    }

    if (isFinished) return 'A palavra já foi revelada.';
    if (_currentId != playerId) return 'Aguarde sua vez de escolher uma letra.';

    if (action['kind'] == 'guess_word') {
      final raw = action['text'];
      if (raw is! String) return 'Digite a palavra que você quer arriscar.';
      final guess = _normaliseWord(raw);
      if (guess.length != _word.length) {
        return 'A palavra tem ' +
            _word.length.toString() +
            ' letras. Confira o chute.';
      }
      if (guess == _word) {
        final hidden = _word
            .split('')
            .where((letter) => !_usedLetters.contains(letter))
            .length;
        _usedLetters.addAll(_word.split(''));
        _scores[playerId] = (_scores[playerId] ?? 0) + hidden * 2;
        _finishWithWin(
          playerId,
          _nameOf(playerId) + ' arriscou a palavra inteira e acertou!',
        );
      } else {
        _mistakes += 2;
        _result =
            _nameOf(playerId) +
            ' arriscou a palavra inteira, mas não era essa. '
                'O chute errado custa duas tentativas.';
        if (_mistakes >= maxMistakes) {
          _mistakes = maxMistakes;
          _phase = 'finished';
          _result += ' As tentativas terminaram.';
        }
      }
      if (!isFinished) _turnIndex = (_turnIndex + 1) % _players.length;
      return null;
    }

    if (action['kind'] != 'guess') return 'Ação desconhecida.';

    final raw = action['letter'];
    if (raw is! String ||
        raw.length != 1 ||
        !RegExp(r'^[A-Z]$').hasMatch(raw)) {
      return 'Escolha uma letra de A a Z.';
    }
    if (_usedLetters.contains(raw)) return 'Essa letra já foi tentada.';

    _usedLetters.add(raw);
    final occurrences = _word.split('').where((letter) => letter == raw).length;
    if (occurrences > 0) {
      final points = occurrences * 2;
      _scores[playerId] = (_scores[playerId] ?? 0) + points;
      _result =
          _nameOf(playerId) +
          ' acertou! A letra aparece ' +
          occurrences.toString() +
          (occurrences == 1 ? ' vez.' : ' vezes.') +
          ' +' +
          points.toString() +
          ' pontos.';
      if (_won) {
        _finishWithWin(playerId, _result);
      }
    } else {
      _mistakes++;
      _result =
          _nameOf(playerId) +
          ' tentou ' +
          raw +
          ', mas a letra não aparece na palavra.';
      if (_mistakes >= maxMistakes) {
        _phase = 'finished';
        _result += ' As tentativas terminaram.';
      }
    }

    if (!isFinished) _turnIndex = (_turnIndex + 1) % _players.length;
    return null;
  }
}
