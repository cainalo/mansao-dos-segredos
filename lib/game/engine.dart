/// Motor do jogo: sorteio procedural, resolução das noites, eventos,
/// acusações, votação, interrogatório, perseguição final e placar.
/// Lógica pura em Dart, testável sem interface.
library;

import 'dart:math';

import '../data/content.dart';
import 'models.dart';

enum ThiefSpecial { nenhum, plantarPista, silenciar, roubar }

enum MultiplayerPhase { setup, night, day, chase, ended }

/// Gerador pseudoaleatório determinístico, com estado que pode ser salvo.
class SerializableRandom implements Random {
  SerializableRandom(int seed) : _state = seed & 0xffffffff {
    if (_state == 0) _state = 0x6d2b79f5;
  }

  SerializableRandom.fromState(int state) : _state = state & 0xffffffff {
    if (_state == 0) _state = 0x6d2b79f5;
  }

  int _state;
  int get state => _state;

  int _next32() {
    var value = _state;
    value ^= (value << 13) & 0xffffffff;
    value ^= value >> 17;
    value ^= (value << 5) & 0xffffffff;
    _state = value & 0xffffffff;
    if (_state == 0) _state = 0x6d2b79f5;
    return _state;
  }

  @override
  int nextInt(int max) {
    if (max <= 0) throw RangeError.range(max, 1, null, 'max');
    return _next32() % max;
  }

  @override
  double nextDouble() => _next32() / 4294967296.0;

  @override
  bool nextBool() => (_next32() & 1) == 1;
}

class AccusationResult {
  AccusationResult({required this.correct, this.refuter, this.card});
  final bool correct;
  final int? refuter; // jogador que pode desmentir
  final ClueCard? card; // carta que desmente
}

class VoteResult {
  VoteResult({
    this.expelled,
    required this.tie,
    required this.counts,
    this.requiredVotes = 0,
  });
  final int? expelled;
  /// True quando a votação não produz uma decisão (empate ou falta de maioria).
  final bool tie;
  final Map<int, int> counts;
  final int requiredVotes;
}

class Interrogation {
  Interrogation(this.question, this.options, this.truth);
  final String question;
  final List<String> options;
  final String? truth; // null = pergunta subjetiva, sem verdade verificável

  bool get isVerifiable => truth != null;
}

class Game {
  Game({
    required List<String> names,
    required this.maxNights,
    this.mapId = 'mansao',
    int? seed,
  }) : rng = SerializableRandom(seed ?? DateTime.now().microsecondsSinceEpoch) {
    if (names.length < 4 || names.length > 12) {
      throw ArgumentError.value(names.length, 'names', 'A partida exige de 4 a 12 jogadores.');
    }
    if (![3, 5, 7].contains(maxNights)) {
      throw ArgumentError.value(maxNights, 'maxNights', 'A duração deve ser de 3, 5 ou 7 noites.');
    }
    if (!scenarioMaps.any((map) => map.id == mapId)) {
      throw ArgumentError.value(mapId, 'mapId', 'Mapa de cenário inexistente.');
    }
    _setup(names);
  }

  factory Game.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Versão do estado de jogo não suportada.');
    }
    return Game._restore(json);
  }

  Game._restore(Map<String, dynamic> json)
      : maxNights = (json['maxNights'] as num).toInt(),
        mapId = json['mapId'] as String,
        rng = SerializableRandom.fromState((json['rngState'] as num).toInt()) {
    if (![3, 5, 7].contains(maxNights)) {
      throw const FormatException('Duração da partida inválida.');
    }
    final maps = scenarioMaps.where((map) => map.id == mapId);
    if (maps.isEmpty) throw const FormatException('Mapa inválido.');
    activeMap = maps.first;
    scenario = json['scenario'] as String;
    stolenObject = json['stolenObject'] as String;
    objectsInGame = (json['objectsInGame'] as List).cast<String>();
    truthThief = (json['truthThief'] as num).toInt();
    truthRoom = (json['truthRoom'] as num).toInt();
    players = (json['players'] as List)
        .map((item) => Player.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
    if (players.length < 4 || players.length > 12 ||
        truthThief < 0 || truthThief >= players.length ||
        players[truthThief].role != Role.ladrao ||
        truthRoom < 0 || truthRoom >= mapRooms.length ||
        players.map((player) => player.id).toSet().length != players.length ||
        players.any((player) => player.id.isEmpty)) {
      throw const FormatException('Integridade do estado da partida inválida.');
    }
    night = (json['night'] as num?)?.toInt() ?? 1;
    thiefRoom = (json['thiefRoom'] as num).toInt();
    if (thiefRoom < 0 || thiefRoom >= mapRooms.length) {
      throw const FormatException('Posição do ladrão inválida.');
    }
    thiefPath.addAll((json['thiefPath'] as List).map((v) => (v as num).toInt()));
    if (thiefPath.any((room) => room < 0 || room >= mapRooms.length)) {
      throw const FormatException('Trajeto inválido.');
    }
    _links.addAll((json['links'] as List).cast<String>());
    morningNews.addAll((json['morningNews'] as List? ?? const []).cast<String>());
    publicLog.addAll((json['publicLog'] as List? ?? const []).cast<String>());
    contradictions.addAll((json['contradictions'] as List? ?? const []).map(
      (item) => Contradiction.fromJson(Map<String, dynamic>.from(item as Map)),
    ));
    publishedCards.addAll((json['publishedCards'] as List? ?? const []).cast<String>());
    eventTitle = json['eventTitle'] as String? ?? '';
    eventText = json['eventText'] as String? ?? '';
    discussionSeconds = (json['discussionSeconds'] as num?)?.toInt() ?? 180;
    blackoutNext = json['blackoutNext'] as bool? ?? false;
    stormNext = json['stormNext'] as bool? ?? false;
    memoryLossPlayer = (json['memoryLossPlayer'] as num?)?.toInt();
    accusationsToday = (json['accusationsToday'] as num?)?.toInt() ?? 0;
    interrogationsToday = (json['interrogationsToday'] as num?)?.toInt() ?? 0;
    extraStolen = (json['extraStolen'] as num?)?.toInt() ?? 0;
    divertUsed = json['divertUsed'] as bool? ?? false;
    protectedNextNight.addAll((json['protectedNextNight'] as List? ?? const []).map((v) => (v as num).toInt()));
    silenceBlockedNextNight = json['silenceBlockedNextNight'] as bool? ?? false;
    votersSuspendedToday.addAll((json['votersSuspendedToday'] as List? ?? const []).map((v) => (v as num).toInt()));
    ghostVotesEmpoweredToday = json['ghostVotesEmpoweredToday'] as bool? ?? false;
    over = json['over'] as bool? ?? false;
    investigatorsWon = json['investigatorsWon'] as bool? ?? false;
    endReason = json['endReason'] as String? ?? '';
    _usedEvents.addAll((json['usedEvents'] as List? ?? const []).map((v) => (v as num).toInt()));
    final locations = Map<String, dynamic>.from(json['lastLocation'] as Map? ?? const {});
    lastLocation.addAll(locations.map((key, value) => MapEntry(int.parse(key), (value as num).toInt())));
    multiplayerPhase = MultiplayerPhase.values.byName(json['multiplayerPhase'] as String? ?? 'setup');
    for (final item in json['pendingNightActions'] as List? ?? const []) {
      final entry = Map<String, dynamic>.from(item as Map);
      pendingNightActions[entry['playerId'] as String] =
          NightAction.fromJson(Map<String, dynamic>.from(entry['action'] as Map));
    }
    for (final item in json['pendingVotes'] as List? ?? const []) {
      final entry = Map<String, dynamic>.from(item as Map);
      pendingVotes[entry['playerId'] as String] = entry['targetId'] as String?;
    }
    for (final item in json['pendingChaseChoices'] as List? ?? const []) {
      final entry = Map<String, dynamic>.from(item as Map);
      pendingChaseChoices[entry['playerId'] as String] = (entry['room'] as num).toInt();
    }
    submittedAccusations.addAll(
        (json['submittedAccusations'] as List? ?? const []).cast<String>());

    final playerIds = players.map((player) => player.id).toSet();
    final thiefIndexes = [
      for (var i = 0; i < players.length; i++)
        if (players[i].role == Role.ladrao) i,
    ];
    final validObjects = objectsInGame.toSet();
    final validCardLabels = <String>{
      ...characters.map((character) => character.name),
      ...mapRooms.map((room) => room.name),
      ...objectsInGame,
    };
    final expectedLinks = mapLinks.map((link) => _key(link[0], link[1])).toSet();
    final pendingActors = <String>{
      ...pendingNightActions.keys,
      ...pendingVotes.keys,
      ...pendingChaseChoices.keys,
      ...submittedAccusations,
    };

    if (thiefIndexes.length != 1 || thiefIndexes.single != truthThief ||
        !activeMap.storyContexts.contains(scenario) ||
        !activeMap.crimeRoomCandidates.contains(truthRoom) ||
        objectsInGame.length != validObjects.length ||
        !validObjects.contains(stolenObject) ||
        night < 1 || night > maxNights ||
        thiefPath.isEmpty || thiefPath.first != truthRoom ||
        (!over && thiefPath.last != thiefRoom) ||
        publishedCards.any((label) => !validCardLabels.contains(label)) ||
        _links.length != expectedLinks.length ||
        !_links.containsAll(expectedLinks) ||
        pendingActors.any((id) => !playerIds.contains(id)) ||
        (over != (multiplayerPhase == MultiplayerPhase.ended)) ||
        (pendingNightActions.isNotEmpty && multiplayerPhase != MultiplayerPhase.night) ||
        (pendingVotes.isNotEmpty && multiplayerPhase != MultiplayerPhase.day) ||
        (submittedAccusations.isNotEmpty &&
            multiplayerPhase != MultiplayerPhase.day &&
            multiplayerPhase != MultiplayerPhase.ended) ||
        (pendingChaseChoices.isNotEmpty && multiplayerPhase != MultiplayerPhase.chase)) {
      throw const FormatException('Estado do anfitrião inconsistente.');
    }

    for (final entry in lastLocation.entries) {
      if (entry.key < 0 || entry.key >= players.length ||
          entry.value < 0 || entry.value >= mapRooms.length) {
        throw const FormatException('Localização de jogador inválida.');
      }
    }
    for (final entry in pendingNightActions.entries) {
      final index = players.indexWhere((player) => player.id == entry.key);
      if (players[index].ghost || !_isNightActionAllowed(index, entry.value)) {
        throw const FormatException('Ação noturna pendente inválida.');
      }
    }
    for (final entry in pendingVotes.entries) {
      final voter = players.indexWhere((player) => player.id == entry.key);
      final target = entry.value == null
          ? -1
          : players.indexWhere((player) => player.id == entry.value);
      if (voter < 0 || players[voter].ghost ||
          (entry.value != null &&
              (target < 0 || target == voter || players[target].ghost))) {
        throw const FormatException('Voto pendente inválido.');
      }
    }
    for (final entry in pendingChaseChoices.entries) {
      final index = players.indexWhere((player) => player.id == entry.key);
      if (index < 0 || players[index].ghost ||
          entry.value < 0 || entry.value >= mapRooms.length) {
        throw const FormatException('Escolha de perseguição inválida.');
      }
    }
    for (final playerId in submittedAccusations) {
      final index = players.indexWhere((player) => player.id == playerId);
      if (index < 0 || players[index].ghost) {
        throw const FormatException('Acusação pendente inválida.');
      }
    }
  }

  final SerializableRandom rng;
  final int maxNights;
  final String mapId;
  late final ScenarioMapSeed activeMap;
  List<RoomSeed> get mapRooms => activeMap.rooms;
  List<List<int>> get mapLinks => activeMap.links;
  String get mapName => activeMap.name;
  String get venuePhrase => activeMap.venuePhrase;
  late final List<Player> players;
  late final String scenario;
  late final String stolenObject;
  late final List<String> objectsInGame;
  late final int truthThief;
  late final int truthRoom;

  int night = 1;
  late int thiefRoom;
  final List<int> thiefPath = [];
  final Set<String> _links = {};
  final List<String> morningNews = [];
  final List<String> publicLog = [];
  final List<Contradiction> contradictions = [];
  final Set<String> publishedCards = {};
  String eventTitle = '';
  String eventText = '';
  int discussionSeconds = 180;
  bool blackoutNext = false;
  bool stormNext = false;
  int? memoryLossPlayer;
  int accusationsToday = 0;
  int interrogationsToday = 0;
  int extraStolen = 0;
  bool divertUsed = false;
  final Set<int> protectedNextNight = {};
  bool silenceBlockedNextNight = false;
  final Set<int> votersSuspendedToday = {};
  bool ghostVotesEmpoweredToday = false;
  bool over = false;
  bool investigatorsWon = false;
  String endReason = '';
  final List<int> _usedEvents = [];
  final Map<int, int> lastLocation = {};
  MultiplayerPhase multiplayerPhase = MultiplayerPhase.setup;
  final Map<String, NightAction> pendingNightActions = {};
  final Map<String, String?> pendingVotes = {};
  final Map<String, int> pendingChaseChoices = {};
  final Set<String> submittedAccusations = {};

  /// Snapshot completo para armazenamento privado do anfitrião.
  /// Nunca transmitir este JSON integral aos aparelhos dos participantes.
  Map<String, dynamic> toJson() => {
        'schemaVersion': 1,
        'rngState': rng.state,
        'maxNights': maxNights,
        'mapId': mapId,
        'scenario': scenario,
        'stolenObject': stolenObject,
        'objectsInGame': List<String>.from(objectsInGame),
        'truthThief': truthThief,
        'truthRoom': truthRoom,
        'players': players.map((player) => player.toJson()).toList(),
        'night': night,
        'thiefRoom': thiefRoom,
        'thiefPath': List<int>.from(thiefPath),
        'links': _links.toList(),
        'morningNews': List<String>.from(morningNews),
        'publicLog': List<String>.from(publicLog),
        'contradictions': contradictions.map((item) => item.toJson()).toList(),
        'publishedCards': publishedCards.toList(),
        'eventTitle': eventTitle,
        'eventText': eventText,
        'discussionSeconds': discussionSeconds,
        'blackoutNext': blackoutNext,
        'stormNext': stormNext,
        'memoryLossPlayer': memoryLossPlayer,
        'accusationsToday': accusationsToday,
        'interrogationsToday': interrogationsToday,
        'extraStolen': extraStolen,
        'divertUsed': divertUsed,
        'protectedNextNight': protectedNextNight.toList(),
        'silenceBlockedNextNight': silenceBlockedNextNight,
        'votersSuspendedToday': votersSuspendedToday.toList(),
        'ghostVotesEmpoweredToday': ghostVotesEmpoweredToday,
        'over': over,
        'investigatorsWon': investigatorsWon,
        'endReason': endReason,
        'usedEvents': List<int>.from(_usedEvents),
        'lastLocation': {
          for (final item in lastLocation.entries) item.key.toString(): item.value,
        },
        'multiplayerPhase': multiplayerPhase.name,
        'pendingNightActions': [
          for (final item in pendingNightActions.entries)
            {'playerId': item.key, 'action': item.value.toJson()},
        ],
        'pendingVotes': [
          for (final item in pendingVotes.entries)
            {'playerId': item.key, 'targetId': item.value},
        ],
        'pendingChaseChoices': [
          for (final item in pendingChaseChoices.entries)
            {'playerId': item.key, 'room': item.value},
        ],
        'submittedAccusations': submittedAccusations.toList(),
      };

  /// Dados que todos os participantes podem conhecer durante a partida.
  /// Nunca inclui papéis secretos, cartas nas mãos ou a solução do caso.
  Map<String, dynamic> publicView() => {
        'mapId': mapId,
        'mapName': mapName,
        'rooms': mapRooms.map((room) => room.name).toList(),
        'links': mapLinks.map((link) => List<int>.from(link)).toList(),
        'scenario': scenario,
        'night': night,
        'maxNights': maxNights,
        'phase': multiplayerPhase.name,
        'players': [
          for (final player in players)
            {
              'id': player.id,
              'name': player.name,
              'active': !player.ghost,
            },
        ],
        'publishedCards': publishedCards.toList()..sort(),
        'eventTitle': eventTitle,
        'eventText': eventText,
        'morningNews': List<String>.from(morningNews),
        'publicLog': List<String>.from(publicLog),
        'over': over,
        if (over) 'investigatorsWon': investigatorsWon,
        if (over) 'endReason': endReason,
        if (over) 'solution': {
          'thiefId': thief.id,
          'room': mapRooms[truthRoom].name,
          'object': stolenObject,
          'roles': {for (final player in players) player.id: player.role.name},
        },
      };

  /// Visão privada de um só participante. Não inclui caixas postais alheias.
  Map<String, dynamic> privateViewFor(String playerId) {
    final matches = players.where((player) => player.id == playerId);
    if (matches.isEmpty) {
      throw ArgumentError.value(playerId, 'playerId', 'Jogador inexistente.');
    }
    final player = matches.first;
    return {
      'public': publicView(),
      'playerId': player.id,
      'private': {
        'role': player.role.name,
        'character': player.character,
        'profession': player.profession,
        'secret': player.secret,
        'motive': player.motive,
        'cards': player.cards.map((card) => card.toJson()).toList(),
        'inbox': List<String>.from(player.inbox),
        'abilities': {
          'usedVision': player.usedVision,
          'usedHeirloom': player.usedHeirloom,
          'usedCollection': player.usedCollection,
        },
      },
    };
  }

  bool startMultiplayer() {
    if (over || multiplayerPhase != MultiplayerPhase.setup) return false;
    multiplayerPhase = MultiplayerPhase.night;
    pendingNightActions.clear();
    pendingVotes.clear();
    pendingChaseChoices.clear();
    return true;
  }

  bool _isNightActionAllowed(int index, NightAction action) {
    if (index < 0 || index >= players.length || players[index].ghost) {
      return false;
    }
    final player = players[index];
    bool validRoom(int? room) =>
        room != null && room >= 0 && room < mapRooms.length;
    bool validTarget(int? target) =>
        target != null && target >= 0 && target < players.length &&
        target != index && !players[target].ghost;
    bool canExplore(Role role) => switch (role) {
          Role.jornalista ||
          Role.cumplice ||
          Role.testemunha ||
          Role.vidente ||
          Role.herdeiro ||
          Role.colecionador ||
          Role.convidado => true,
          _ => false,
        };
    return switch (action.type) {
      ActionType.descansar => true,
      ActionType.mover => player.role == Role.ladrao &&
          validRoom(action.targetRoom) &&
          reachable(thiefRoom, thiefMoveAllowance).contains(action.targetRoom),
      ActionType.investigarJogador => player.role == Role.detetive && validTarget(action.targetPlayer),
      ActionType.investigarComodo => player.role == Role.detetive && validRoom(action.targetRoom),
      ActionType.vigiarComodo => player.role == Role.mordomo && validRoom(action.targetRoom),
      ActionType.publicar => player.role == Role.jornalista &&
          action.targetRoom != null && action.targetRoom! >= 0 &&
          action.targetRoom! < player.cards.length,
      ActionType.vasculhar => canExplore(player.role) && validRoom(action.targetRoom),
      ActionType.seguir => canExplore(player.role) && validTarget(action.targetPlayer),
      ActionType.espiarCarta => player.role == Role.vidente && !player.usedVision &&
          validTarget(action.targetPlayer) &&
          players[action.targetPlayer!].cards.any((card) => !publishedCards.contains(card.label)),
      ActionType.examinarObjeto => player.role == Role.herdeiro && !player.usedHeirloom &&
          action.targetObject != null && objectsInGame.contains(action.targetObject) &&
          !publishedCards.contains(action.targetObject),
      ActionType.furtarCarta => player.role == Role.colecionador && !player.usedCollection &&
          validTarget(action.targetPlayer) &&
          players[action.targetPlayer!].cards.any((card) => !publishedCards.contains(card.label)),
      ActionType.proteger || ActionType.plantarPista || ActionType.silenciar ||
      ActionType.desviar || ActionType.dicaFantasma => false,
    };
  }

  /// A conexão é autenticada no anfitrião: o cliente não escolhe quem é.
  /// Alvos de jogador são resolvidos por ID estável, não pelo nome exibido.
  String? submitPlayerAction(
    String playerId, {
    required ActionType type,
    String? targetPlayerId,
    int? targetRoom,
    String? targetObject,
  }) {
    if (multiplayerPhase != MultiplayerPhase.night) {
      return 'A fase noturna não está aberta.';
    }
    final index = players.indexWhere((player) => player.id == playerId);
    if (index < 0) return 'Participante não encontrado nesta partida.';
    if (players[index].ghost) return 'Participante expulso não pode agir.';
    if (pendingNightActions.containsKey(playerId)) {
      return 'Este participante já enviou a ação desta noite.';
    }
    int? targetIndex;
    if (targetPlayerId != null) {
      targetIndex = players.indexWhere((player) => player.id == targetPlayerId);
      if (targetIndex < 0) return 'Alvo não encontrado nesta partida.';
    }
    final action = NightAction(type,
        targetPlayer: targetIndex, targetRoom: targetRoom, targetObject: targetObject);
    if (!_isNightActionAllowed(index, action)) {
      return 'Ação incompatível com seu papel, fase ou alvo.';
    }
    pendingNightActions[playerId] = action;
    return null;
  }

  bool resolveSubmittedNight() {
    if (multiplayerPhase != MultiplayerPhase.night || over) return false;
    final active = players.where((player) => !player.ghost);
    if (active.any((player) => !pendingNightActions.containsKey(player.id))) {
      return false;
    }
    final actions = <int, NightAction>{};
    for (var i = 0; i < players.length; i++) {
      final action = pendingNightActions[players[i].id];
      if (action != null) actions[i] = action;
    }
    resolveNight(actions);
    pendingNightActions.clear();
    multiplayerPhase = over ? MultiplayerPhase.ended : MultiplayerPhase.day;
    return true;
  }

  String? submitVote(String playerId, String? targetPlayerId) {
    if (multiplayerPhase != MultiplayerPhase.day) return 'A votação não está aberta.';
    final voter = players.indexWhere((player) => player.id == playerId);
    if (voter < 0) return 'Participante não encontrado nesta partida.';
    if (players[voter].ghost) return 'Participante expulso não pode votar.';
    if (pendingVotes.containsKey(playerId)) return 'Este participante já votou.';
    if (targetPlayerId != null) {
      final target = players.indexWhere((player) => player.id == targetPlayerId);
      if (target < 0 || target == voter || players[target].ghost) {
        return 'Alvo de voto inválido.';
      }
    }
    pendingVotes[playerId] = targetPlayerId;
    return null;
  }

  ({String? error, AccusationResult? result}) submitPlayerAccusation(
    String accuserId, {
    required String suspectId,
    required int room,
    required String object,
  }) {
    if (multiplayerPhase != MultiplayerPhase.day) {
      return (error: 'A fase de discussão não está aberta.', result: null);
    }
    final accuser = players.indexWhere((player) => player.id == accuserId);
    if (accuser < 0) {
      return (error: 'Participante não encontrado nesta partida.', result: null);
    }
    if (players[accuser].ghost) {
      return (error: 'Participante expulso não pode acusar.', result: null);
    }
    if (submittedAccusations.contains(accuserId)) {
      return (error: 'Este participante já fez uma acusação nesta rodada.', result: null);
    }
    final suspect = players.indexWhere((player) => player.id == suspectId);
    if (suspect < 0 || players[suspect].ghost || suspect == accuser ||
        room < 0 || room >= mapRooms.length || !objectsInGame.contains(object)) {
      return (error: 'A acusação contém um alvo ou elemento inválido.', result: null);
    }
    submittedAccusations.add(accuserId);
    final result = accuse(accuser, suspect, room, object);
    if (over) multiplayerPhase = MultiplayerPhase.ended;
    return (error: null, result: result);
  }

  VoteResult? resolveSubmittedVotes() {
    if (multiplayerPhase != MultiplayerPhase.day || over) return null;
    final active = players.where((player) => !player.ghost);
    if (active.any((player) => !pendingVotes.containsKey(player.id))) return null;
    final votes = <int, int?>{};
    for (var i = 0; i < players.length; i++) {
      final voterId = players[i].id;
      if (!pendingVotes.containsKey(voterId)) continue;
      final targetId = pendingVotes[voterId];
      votes[i] = targetId == null ? null : players.indexWhere((p) => p.id == targetId);
    }
    pendingVotes.clear();
    final result = vote(votes);
    submittedAccusations.clear();
    if (over) {
      multiplayerPhase = MultiplayerPhase.ended;
    } else if (isLastNight) {
      multiplayerPhase = MultiplayerPhase.chase;
    } else {
      night++;
      multiplayerPhase = MultiplayerPhase.night;
    }
    return result;
  }

  String? submitChaseChoice(String playerId, int room) {
    if (multiplayerPhase != MultiplayerPhase.chase) return 'A perseguição final não está aberta.';
    final index = players.indexWhere((player) => player.id == playerId);
    if (index < 0) return 'Participante não encontrado nesta partida.';
    if (players[index].ghost) return 'Participante expulso não pode participar.';
    if (room < 0 || room >= mapRooms.length) return 'Cômodo inválido.';
    if (pendingChaseChoices.containsKey(playerId)) return 'Você já escolheu um cômodo.';
    pendingChaseChoices[playerId] = room;
    return null;
  }

  bool resolveSubmittedChase() {
    if (multiplayerPhase != MultiplayerPhase.chase || over) return false;
    final active = players.where((player) => !player.ghost);
    if (active.any((player) => !pendingChaseChoices.containsKey(player.id))) return false;
    final thiefChoice = pendingChaseChoices[thief.id];
    if (thiefChoice == null) return false;
    final guards = <int, int>{
      for (var i = 0; i < players.length; i++)
        if (i != truthThief && !players[i].ghost && pendingChaseChoices.containsKey(players[i].id))
          i: pendingChaseChoices[players[i].id]!,
    };
    finalChase(thiefChoice, guards);
    pendingChaseChoices.clear();
    multiplayerPhase = MultiplayerPhase.ended;
    return true;
  }

  // ---------- mapa ----------
  static String _key(int a, int b) => a < b ? '$a-$b' : '$b-$a';
  bool linked(int a, int b) => _links.contains(_key(a, b));
  List<int> neighbors(int room) => [
        for (var i = 0; i < mapRooms.length; i++)
          if (linked(room, i)) i,
      ];

  /// Cômodos alcançáveis em até [steps] movimentos.
  Set<int> reachable(int from, int steps) {
    var frontier = {from};
    final seen = {from};
    for (var s = 0; s < steps; s++) {
      final next = <int>{};
      for (final r in frontier) {
        next.addAll(neighbors(r));
      }
      next.removeAll(seen);
      seen.addAll(next);
      frontier = next;
    }
    return seen;
  }

  int get thiefMoveAllowance => night >= 3 ? 2 : 1;
  bool get isLastNight => night >= maxNights;
  Player get thief => players[truthThief];

  static List<Role> rolesFor(int n) {
    final roles = <Role>[Role.ladrao, Role.detetive];
    if (n >= 4) roles.add(Role.testemunha);
    // Grupos menores usam convidados comuns em vez de mais um papel ativo.
    if (n >= 6) roles.add(Role.mordomo);
    if (n >= 7) roles.add(Role.jornalista);
    if (n >= 8) roles.add(Role.cumplice);
    if (n >= 10) {
      roles
        ..add(Role.testemunha)
        ..add(Role.vidente);
    }
    if (n >= 11) roles.add(Role.herdeiro);
    if (n >= 12) roles.add(Role.colecionador);
    while (roles.length < n) {
      roles.add(Role.convidado);
    }
    return roles;
  }

  void _setup(List<String> names) {
    activeMap = scenarioMaps.firstWhere((map) => map.id == mapId);
    for (final link in mapLinks) {
      _links.add(_key(link[0], link[1]));
    }
    scenario =
        activeMap.storyContexts[rng.nextInt(activeMap.storyContexts.length)];
    final objs = [...stolenObjects]..shuffle(rng);
    stolenObject = objs.first;
    objectsInGame = objs.take(8).toList()..shuffle(rng);
    final crimeRooms = activeMap.crimeRoomCandidates;
    truthRoom = crimeRooms[rng.nextInt(crimeRooms.length)];
    thiefRoom = truthRoom;
    thiefPath.add(thiefRoom);

    final chars = [...characters]..shuffle(rng);
    final profs = [...professions]..shuffle(rng);
    final secs = [...secrets]..shuffle(rng);
    final mots = [...motives]..shuffle(rng);
    final roles = rolesFor(names.length)..shuffle(rng);
    truthThief = roles.indexOf(Role.ladrao);

    players = [
      for (var i = 0; i < names.length; i++)
        Player(
          id: 'p$i',
          name: names[i],
          character: chars[i].name,
          female: chars[i].female,
          profession: profs[i % profs.length],
          secret: secs[i % secs.length],
          motive: mots[i % mots.length],
          role: roles[i],
          objective: _objectiveFor(roles[i]),
        ),
    ];
    for (var i = 0; i < players.length; i++) {
      lastLocation[i] = rng.nextInt(mapRooms.length);
    }

    // Cartas de pista: trio verdadeiro fora das mãos dos jogadores.
    final deck = <ClueCard>[
      for (var i = 0; i < players.length; i++)
        if (i != truthThief)
          ClueCard(CardType.personagem, players[i].character),
      for (var r = 0; r < mapRooms.length; r++)
        if (r != truthRoom) ClueCard(CardType.comodo, mapRooms[r].name),
      for (final o in objectsInGame)
        if (o != stolenObject) ClueCard(CardType.objeto, o),
    ]..shuffle(rng);
    for (var i = 0; i < deck.length; i++) {
      players[i % players.length].cards.add(deck[i]);
    }

    for (var i = 0; i < players.length; i++) {
      final p = players[i];
      p.inbox.add(switch (p.role) {
        Role.ladrao =>
          'O roubo aconteceu $venuePhrase, em ${mapRooms[truthRoom].name}: '
              '$stolenObject desapareceu. Ninguém pode provar. '
              'Sobreviva $maxNights noites.',
        Role.cumplice =>
          'Alguém $venuePhrase é o ladrão, mas você não sabe quem. '
              'Ajude-o a escapar sem se revelar.',
        Role.testemunha => _fragment(),
        Role.detetive =>
          'O rastro ainda está fresco. Comece investigando quem tinha motivo.',
        _ => 'Anote suas cartas no caderno: quem você tem na mão '
            'NÃO faz parte do trio do crime.',
      });
    }
    publicLog.add('$scenario em $mapName. '
        'Um objeto valioso desapareceu durante a festa!');
  }

  Objective _objectiveFor(Role role) => const Objective(
        ObjectiveType.sobreviver,
        'Ajude sua equipe a vencer a investigação.',
      );

  /// Gera um fragmento ligado ao local do crime ou a um deslocamento real.
  String _fragment({bool includeObject = true}) {
    final movements = [
      for (var i = 1; i < thiefPath.length; i++)
        if (thiefPath[i - 1] != thiefPath[i]) i,
    ];
    final hasMovement = movements.isNotEmpty;
    final pathIndex = hasMovement
        ? movements[rng.nextInt(movements.length)]
        : 0;
    final room = thiefPath[pathIndex];
    final origin = hasMovement ? thiefPath[pathIndex - 1] : room;
    final destination = hasMovement ? thiefPath[pathIndex] : room;
    final fragmentPool = includeObject
        ? witnessFragments
        : witnessFragments
            .where((fragment) => !fragment.contains('{objeto}'))
            .toList();
    final availableFragments = hasMovement
        ? fragmentPool
        : fragmentPool
            .where((fragment) =>
                !fragment.contains('{origem}') &&
                !fragment.contains('{destino}'))
            .toList();

    return availableFragments[rng.nextInt(availableFragments.length)]
        .replaceAll('{comodo}', mapRooms[room].name)
        .replaceAll('{origem}', mapRooms[origin].name)
        .replaceAll('{destino}', mapRooms[destination].name)
        .replaceAll('{objeto}', stolenObject);
  }

  // ---------- noite ----------
  /// Resolve a noite com as ações coletadas de cada jogador.
  // ---------- noite ----------
  /// Resolve uma rodada com regras deliberadamente simples:
  /// movimento secreto, uma ação por jogador e pistas imediatas.
  /// thiefSpecial/thiefTarget permanecem na assinatura durante a migração da UI,
  /// mas as antigas ações especiais do ladrão foram removidas.
  void resolveNight(
    Map<int, NightAction> submittedActions, {
    ThiefSpecial thiefSpecial = ThiefSpecial.nenhum,
    int? thiefTarget,
  }) {
    if (over) return;
    morningNews.clear();
    eventTitle = '';
    eventText = '';
    discussionSeconds = 180;
    accusationsToday = 0;
    interrogationsToday = 0;

    final actions = <int, NightAction>{};
    bool validRoom(int? room) =>
        room != null && room >= 0 && room < mapRooms.length;
    bool validPlayer(int actor, int? target) =>
        target != null &&
        target >= 0 &&
        target < players.length &&
        target != actor &&
        !players[target].ghost;
    bool canExplore(Role role) => switch (role) {
          Role.guardiao ||
          Role.jornalista ||
          Role.cumplice ||
          Role.testemunha ||
          Role.vidente ||
          Role.herdeiro ||
          Role.colecionador ||
          Role.convidado => true,
          _ => false,
        };

    // Jogadores expulsos não agem. Toda ação é validada no motor.
    submittedActions.forEach((playerIndex, action) {
      if (playerIndex < 0 ||
          playerIndex >= players.length ||
          players[playerIndex].ghost) {
        return;
      }
      final player = players[playerIndex];
      final allowed = switch (action.type) {
        ActionType.descansar => true,
        ActionType.mover =>
          player.role == Role.ladrao &&
              validRoom(action.targetRoom) &&
              reachable(thiefRoom, thiefMoveAllowance)
                  .contains(action.targetRoom),
        ActionType.investigarJogador =>
          player.role == Role.detetive &&
              validPlayer(playerIndex, action.targetPlayer),
        ActionType.investigarComodo =>
          player.role == Role.detetive && validRoom(action.targetRoom),
        ActionType.vigiarComodo =>
          player.role == Role.mordomo && validRoom(action.targetRoom),
        ActionType.publicar =>
          player.role == Role.jornalista &&
              action.targetRoom != null &&
              action.targetRoom! >= 0 &&
              action.targetRoom! < player.cards.length,
        ActionType.vasculhar =>
          canExplore(player.role) && validRoom(action.targetRoom),
        ActionType.seguir =>
          canExplore(player.role) &&
              validPlayer(playerIndex, action.targetPlayer),
        ActionType.espiarCarta =>
          player.role == Role.vidente &&
              !player.usedVision &&
              validPlayer(playerIndex, action.targetPlayer) &&
              players[action.targetPlayer!]
                  .cards
                  .any((card) => !publishedCards.contains(card.label)),
        ActionType.examinarObjeto =>
          player.role == Role.herdeiro &&
              !player.usedHeirloom &&
              action.targetObject != null &&
              objectsInGame.contains(action.targetObject) &&
              !publishedCards.contains(action.targetObject),
        ActionType.furtarCarta =>
          player.role == Role.colecionador &&
              !player.usedCollection &&
              validPlayer(playerIndex, action.targetPlayer) &&
              players[action.targetPlayer!]
                  .cards
                  .any((card) => !publishedCards.contains(card.label)),
        // Silêncio, pista-isca, proteção, desvio e poderes de fantasma
        // foram retirados para reduzir exceções e efeitos entre rodadas.
        ActionType.proteger ||
        ActionType.plantarPista ||
        ActionType.silenciar ||
        ActionType.desviar ||
        ActionType.dicaFantasma => false,
      };
      if (allowed) actions[playerIndex] = action;
    });

    // Captura a carta publicada no momento da decisão: um furto simultâneo
    // não pode deslocar o índice e trocar a carta publicada ou gerar erro.
    final publicationCards = <int, ClueCard>{};
    for (final entry in actions.entries) {
      if (entry.value.type == ActionType.publicar) {
        final cardIndex = entry.value.targetRoom!;
        publicationCards[entry.key] = players[entry.key].cards[cardIndex];
      }
    }

    // O ladrão é o único que altera sua posição. A posição é resolvida antes
    // das investigações, para que todos recebam informação da mesma rodada.
    final thiefMove = actions[truthThief];
    final destination = thiefMove?.type == ActionType.mover
        ? thiefMove?.targetRoom
        : null;
    if (destination != null &&
        reachable(thiefRoom, thiefMoveAllowance).contains(destination)) {
      thiefRoom = destination;
      thiefPath.add(destination);
    }

    final locations = <int, int>{
      for (var i = 0; i < players.length; i++) i: lastLocation[i] ?? 0,
    };
    for (final entry in actions.entries) {
      final action = entry.value;
      if (action.targetRoom != null &&
          action.type != ActionType.publicar) {
        locations[entry.key] = action.targetRoom!;
      }
    }
    locations[truthThief] = thiefRoom;

    var searchersOnThief = 0;
    for (final entry in actions.entries) {
      final playerIndex = entry.key;
      final action = entry.value;
      final player = players[playerIndex];
      switch (action.type) {
        case ActionType.investigarJogador:
          final target = action.targetPlayer!;
          player.investigations++;
          final suspect = target == truthThief;
          player.inbox.add(suspect
              ? 'Investigação: ${players[target].name} é SUSPEITO. '
                  'Há algo muito errado com essa pessoa.'
              : 'Investigação: ${players[target].name} parece inocente.');
        case ActionType.investigarComodo:
          final room = action.targetRoom!;
          final recent = thiefPath.length >= 2
              ? thiefPath.sublist(thiefPath.length - 2)
              : thiefPath;
          player.investigations++;
          player.inbox.add(recent.contains(room)
              ? 'Há rastros recentes do ladrão em ${mapRooms[room].name}!'
              : 'Nenhum rastro recente do ladrão em ${mapRooms[room].name}.');
        case ActionType.vigiarComodo:
          final room = action.targetRoom!;
          player.watchedRooms++;
          final who = [
            for (var j = 0; j < players.length; j++)
              if (j != playerIndex && !players[j].ghost &&
                  locations[j] == room) players[j].name,
          ];
          player.inbox.add(who.isEmpty
              ? 'Ninguém passou por ${mapRooms[room].name} esta noite.'
              : 'Estiveram em ${mapRooms[room].name} esta noite: ${who.join(', ')}.');
        case ActionType.publicar:
          final card = publicationCards[playerIndex];
          if (card == null) break;
          publishedCards.add(card.label);
          player.published = true;
          morningNews.add('O jornal da manhã revela: "${card.label}" '
              '(${card.typeLabel}) está fora do crime!');
        case ActionType.vasculhar:
          final room = action.targetRoom!;
          player.searches++;
          if (room == thiefRoom) {
            searchersOnThief++;
            player.inbox.add('Você viu uma sombra fugindo de '
                '${mapRooms[room].name}! O ladrão esteve aqui esta noite!');
          } else if (room == truthRoom) {
            player.inbox.add('Em ${mapRooms[room].name} há marcas do crime '
                'original: o roubo aconteceu aqui!');
          } else if (neighbors(room).contains(thiefRoom)) {
            player.inbox.add('Em ${mapRooms[room].name}, você ouviu passos '
                'apressados num cômodo vizinho...');
          } else {
            player.inbox.add('Você vasculhou ${mapRooms[room].name} e só '
                'achou poeira e segredos antigos.');
          }
        case ActionType.seguir:
          final target = action.targetPlayer!;
          player.follows++;
          player.inbox.add('Você seguiu ${players[target].name}: essa pessoa '
              'esteve em ${mapRooms[locations[target]!].name} esta noite.');
          if (target == truthThief) {
            player.inbox.add('Havia algo muito suspeito no comportamento dela...');
          }
        case ActionType.espiarCarta:
          final target = players[action.targetPlayer!];
          final hidden = target.cards
              .where((card) => !publishedCards.contains(card.label))
              .toList();
          if (hidden.isNotEmpty) {
            final card = hidden[rng.nextInt(hidden.length)];
            player.usedVision = true;
            player.inbox.add('Sua visão revelou uma carta de ${target.name}: '
                '"${card.label}" (${card.typeLabel}).');
          }
        case ActionType.examinarObjeto:
          final object = action.targetObject!;
          player.usedHeirloom = true;
          player.inbox.add(object == stolenObject
              ? 'A análise confirmou: $object é o objeto roubado.'
              : 'A análise confirmou: $object não é o objeto roubado.');
        case ActionType.furtarCarta:
          final target = players[action.targetPlayer!];
          final hidden = target.cards
              .where((card) => !publishedCards.contains(card.label))
              .toList();
          if (hidden.isNotEmpty) {
            final card = hidden[rng.nextInt(hidden.length)];
            target.cards.remove(card);
            player.cards.add(card);
            player.usedCollection = true;
            player.inbox.add('Você furtou "${card.label}" '
                '(${card.typeLabel}) de ${target.name}.');
            target.inbox.add('Uma carta desapareceu de sua mão durante a noite.');
          }
        case ActionType.mover ||
              ActionType.descansar ||
              ActionType.proteger ||
              ActionType.plantarPista ||
              ActionType.silenciar ||
              ActionType.desviar ||
              ActionType.dicaFantasma:
          break;
      }
    }

    // A testemunha recebe uma pista verdadeira automaticamente.
    for (var i = 0; i < players.length; i++) {
      if (players[i].role == Role.testemunha && !players[i].ghost) {
        players[i].inbox.add(_fragment());
      }
    }

    // Em duas noites há uma pista pública de proximidade.
    if (night == 2 || night == maxNights - 1) {
      final near = neighbors(thiefRoom);
      final seen = near.isEmpty ? thiefRoom : near[rng.nextInt(near.length)];
      morningNews.add('Uma criada jura ter visto o ladrão perto de '
          '${mapRooms[seen].name} durante a noite!');
    }

    lastLocation.addAll(locations);
    if (searchersOnThief >= 2) {
      _end(true, 'O ladrão foi encurralado em ${mapRooms[thiefRoom].name} '
          'por dois investigadores na mesma noite!');
      publicLog.addAll(morningNews);
      return;
    }

    _drawEvent();
    publicLog.addAll(morningNews);
    if (eventTitle.isNotEmpty) publicLog.add('$eventTitle — $eventText');
  }

  /// Mantido apenas durante a retirada das telas antigas de fantasma.
  List<String> ghostTips() => const [];

  /// Um acontecimento por manhã, sempre imediato e sem efeitos pendentes.
  void _drawEvent() {
    const total = 4;
    if (_usedEvents.length >= total) _usedEvents.clear();
    int event;
    do {
      event = rng.nextInt(total);
    } while (_usedEvents.contains(event));
    _usedEvents.add(event);

    switch (event) {
      case 0:
        final owners = <int>[];
        final cards = <ClueCard>[];
        for (var i = 0; i < players.length; i++) {
          if (players[i].ghost) continue;
          for (final card in players[i].cards) {
            if (!publishedCards.contains(card.label)) {
              owners.add(i);
              cards.add(card);
            }
          }
        }
        if (cards.isNotEmpty) {
          final pick = rng.nextInt(cards.length);
          final card = cards[pick];
          publishedCards.add(card.label);
          eventTitle = 'Sino da capela';
          eventText = '${players[owners[pick]].character} revelou '
              '"${card.label}" (${card.typeLabel}): essa carta está fora do crime.';
          morningNews.add(eventText);
        } else {
          eventTitle = 'Sino da capela';
          eventText = 'O sino tocou, mas nenhuma carta oculta restou para revelar.';
        }
      case 1:
        final innocent = objectsInGame
            .where((object) => object != stolenObject)
            .toList();
        final object = innocent[rng.nextInt(innocent.length)];
        publishedCards.add(object);
        eventTitle = 'O retrato caído';
        eventText = 'Uma anotação revelou que "$object" não é o objeto roubado.';
        morningNews.add(eventText);
      case 2:
        eventTitle = 'Janela iluminada';
        eventText = 'Uma testemunha viu o ladrão perto de '
            '${mapRooms[thiefRoom].name}.';
        morningNews.add(eventText);
      case 3:
        eventTitle = 'Visita inesperada';
        eventText = 'Uma visita contou: "${_fragment(includeObject: false)}"';
        morningNews.add(eventText);
    }
  }

  // ---------- dia ----------
  AccusationResult accuse(int accuser, int suspect, int room, String object) {
    if (over ||
        accuser < 0 || accuser >= players.length ||
        players[accuser].ghost ||
        suspect < 0 || suspect >= players.length ||
        room < 0 || room >= mapRooms.length ||
        !objectsInGame.contains(object)) {
      return AccusationResult(correct: false);
    }
    accusationsToday++;
    final correct =
        suspect == truthThief && room == truthRoom && object == stolenObject;
    if (correct) {
      _end(true, '${players[accuser].name} fez a acusação perfeita: '
          '${players[suspect].character}, em ${mapRooms[room].name}, '
          'roubou $object!');
      return AccusationResult(correct: true);
    }
    morningNews.add('${players[accuser].name} fez uma acusação incorreta. '
        'A investigação continua.');
    return AccusationResult(correct: false);
  }

  VoteResult vote(Map<int, int?> votes) {
    if (over) return VoteResult(tie: true, counts: const {});
    bool validVote(int voter, int? target) =>
        voter >= 0 &&
        voter < players.length &&
        !players[voter].ghost &&
        target != null &&
        target >= 0 &&
        target < players.length &&
        voter != target &&
        !players[target].ghost;

    final activeCount = players.where((player) => !player.ghost).length;
    final requiredVotes = activeCount ~/ 2 + 1;
    final counts = <int, int>{};
    votes.forEach((voter, target) {
      if (!validVote(voter, target)) return;
      counts[target!] = (counts[target] ?? 0) + 1;
    });
    if (counts.isEmpty) {
      return VoteResult(tie: true, counts: counts, requiredVotes: requiredVotes);
    }

    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final tied = sorted.length > 1 && sorted[0].value == sorted[1].value;
    if (tied || sorted.first.value < requiredVotes) {
      return VoteResult(tie: true, counts: counts, requiredVotes: requiredVotes);
    }

    final expelled = sorted.first.key;
    final player = players[expelled];
    if (expelled == truthThief) {
      _end(true, 'A votação expulsou ${player.character} — era o ladrão!');
    } else {
      player.ghost = true;
      morningNews.add('${player.character} foi expulso, mas o ladrão continua entre vocês.');
    }
    return VoteResult(
      expelled: expelled,
      tie: false,
      counts: counts,
      requiredVotes: requiredVotes,
    );
  }

  /// Compatibilidade temporária: o interrogatório formal foi removido.
  /// A discussão entre participantes acontece livremente, sem respostas avaliadas.
  Interrogation makeInterrogation(int target) {
    if (over || target < 0 || target >= players.length) {
      throw ArgumentError.value(
          target, 'target', 'Alvo de discussão inválido.');
    }
    return Interrogation(
      'O interrogatório formal foi removido. Conversem livremente.',
      const ['Discussão livre'],
      null,
    );
  }

  bool recordAnswer(int target, Interrogation q, String answer) {
    return false;
  }

  // ---------- perseguição final e fim ----------
  bool finalChase(int thiefChoice, Map<int, int> guards) {
    if (over || thiefChoice < 0 || thiefChoice >= mapRooms.length) return false;
    thiefRoom = thiefChoice;
    final caught = guards.entries.any((entry) =>
        entry.key >= 0 &&
        entry.key < players.length &&
        entry.key != truthThief &&
        !players[entry.key].ghost &&
        entry.value == thiefChoice);
    if (caught) {
      _end(true, 'Na perseguição final, o ladrão foi cercado em '
          '${mapRooms[thiefChoice].name}!');
    } else {
      _end(false, 'O ladrão escapou pela noite com $stolenObject!');
    }
    return caught;
  }

  void _end(bool investigators, String reason) {
    if (over) return;
    over = true;
    multiplayerPhase = MultiplayerPhase.ended;
    investigatorsWon = investigators;
    endReason = reason;
    _applyScoring();
  }

  /// O placar individual foi removido: a partida termina com vitória de equipe.
  void _applyScoring() {}

  List<int> ranking() {
    final idx = [for (var i = 0; i < players.length; i++) i];
    idx.sort((a, b) => players[b].points.compareTo(players[a].points));
    return idx;
  }
}
