/// Motor do jogo: sorteio procedural, resolução das noites, eventos,
/// acusações, votação, interrogatório, perseguição final e placar.
/// Lógica pura em Dart, testável sem interface.
library;

import 'dart:math';

import '../data/content.dart';
import 'models.dart';

enum ThiefSpecial { nenhum, plantarPista, silenciar, roubar }

class AccusationResult {
  AccusationResult({required this.correct, this.refuter, this.card});
  final bool correct;
  final int? refuter; // jogador que pode desmentir
  final ClueCard? card; // carta que desmente
}

class VoteResult {
  VoteResult({this.expelled, required this.tie, required this.counts});
  final int? expelled;
  final bool tie;
  final Map<int, int> counts;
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
    Random? rng,
  }) : rng = rng ?? Random() {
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

  final Random rng;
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
  bool _scored = false;
  final List<int> _usedEvents = [];
  final Map<int, int> lastLocation = {};
  final Map<int, int> _lastInvestigated = {};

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

  int get thiefMoveAllowance => stormNext ? 1 : (night >= 3 ? 2 : 1);
  bool get isLastNight => night >= maxNights;
  Player get thief => players[truthThief];

  static List<Role> rolesFor(int n) {
    final roles = <Role>[Role.ladrao, Role.detetive];
    if (n >= 4) roles.add(Role.testemunha);
    if (n >= 5) roles.add(Role.guardiao);
    if (n >= 6) roles.add(Role.mordomo);
    if (n >= 7) roles.add(Role.jornalista);
    if (n >= 8) roles.add(Role.cumplice);
    if (n >= 10) {
      roles
        ..add(Role.testemunha)
        ..add(Role.vidente);
    }
    if (n >= 11) roles.add(Role.herdeiro);
    if (n >= 12) {
      roles
        ..add(Role.colecionador)
        ..add(Role.guardiao);
    }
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
        '$stolenObject desapareceu durante a festa!');
  }

  Objective _objectiveFor(Role role) {
    final options = switch (role) {
      Role.ladrao => const [
          Objective(ObjectiveType.ladraoRoubar,
              'Roube pelo menos mais um objeto antes do fim.'),
          Objective(ObjectiveType.ladraoSilenciar,
              'Silencie com sucesso pelo menos um convidado.'),
        ],
      Role.cumplice => const [
          Objective(ObjectiveType.cumpliceVencer,
              'Faça o ladrão escapar sem ser expulso.'),
        ],
      Role.vidente => const [
          Objective(ObjectiveType.videnteEspiar,
              'Use sua visão para examinar uma carta de outro participante.'),
        ],
      Role.herdeiro => const [
          Objective(ObjectiveType.herdeiroExaminar,
              'Descubra se um dos objetos do caso é o objeto roubado.'),
        ],
      Role.colecionador => const [
          Objective(ObjectiveType.colecionadorFurtar,
              'Furte uma carta para enfraquecer a investigação.'),
        ],
      Role.detetive => const [
          Objective(ObjectiveType.sobreviver,
              'Termine o jogo sem ser expulso na votação.'),
          Objective(ObjectiveType.reputacaoAlta,
              'Termine com reputação 4 ou maior.'),
          Objective(ObjectiveType.investigar,
              'Conclua pelo menos duas investigações durante a partida.'),
        ],
      Role.guardiao => const [
          Objective(ObjectiveType.sobreviver,
              'Termine o jogo sem ser expulso na votação.'),
          Objective(ObjectiveType.reputacaoAlta,
              'Termine com reputação 4 ou maior.'),
          Objective(ObjectiveType.proteger,
              'Proteja alguém em pelo menos duas noites.'),
          Objective(ObjectiveType.vasculhar,
              'Vasculhe cômodos em pelo menos 3 noites.'),
          Objective(ObjectiveType.seguir,
              'Siga suspeitos em pelo menos 2 noites.'),
        ],
      Role.mordomo => const [
          Objective(ObjectiveType.sobreviver,
              'Termine o jogo sem ser expulso na votação.'),
          Objective(ObjectiveType.reputacaoAlta,
              'Termine com reputação 4 ou maior.'),
          Objective(ObjectiveType.vigiar,
              'Vigie cômodos em pelo menos duas noites.'),
        ],
      Role.jornalista => const [
          Objective(ObjectiveType.sobreviver,
              'Termine o jogo sem ser expulso na votação.'),
          Objective(ObjectiveType.reputacaoAlta,
              'Termine com reputação 4 ou maior.'),
          Objective(ObjectiveType.publicarPista,
              'Publique uma carta de pista no jornal da manhã.'),
          Objective(ObjectiveType.vasculhar,
              'Vasculhe cômodos em pelo menos 3 noites.'),
          Objective(ObjectiveType.seguir,
              'Siga suspeitos em pelo menos 2 noites.'),
        ],
      Role.testemunha || Role.convidado => const [
          Objective(ObjectiveType.sobreviver,
              'Termine o jogo sem ser expulso na votação.'),
          Objective(ObjectiveType.reputacaoAlta,
              'Termine com reputação 4 ou maior.'),
          Objective(ObjectiveType.vasculhar,
              'Vasculhe cômodos em pelo menos 3 noites.'),
          Objective(ObjectiveType.seguir,
              'Siga suspeitos em pelo menos 2 noites.'),
        ],
    };
    return options[rng.nextInt(options.length)];
  }

  /// Gera um fragmento ligado ao local do crime ou a um deslocamento real.
  String _fragment() {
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
    final availableFragments = hasMovement
        ? witnessFragments
        : witnessFragments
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
    final blackout = blackoutNext;
    blackoutNext = false;
    final storm = stormNext;
    final moveAllowance = storm ? 1 : (night >= 3 ? 2 : 1);
    stormNext = false;
    final fainted = memoryLossPlayer;
    memoryLossPlayer = null;
    final silencedPlayers = <int>{};
    for (var i = 0; i < players.length; i++) {
      if (players[i].silenced) {
        silencedPlayers.add(i);
        players[i].silenced = false;
      }
    }
    final silenceBlocked = silenceBlockedNextNight;
    silenceBlockedNextNight = false;

    bool validRoomTarget(int? room) =>
        room != null && room >= 0 && room < mapRooms.length;
    bool validPlayerTarget(int actor, int? target) =>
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
          Role.convidado => true,
          _ => false,
        };

    // O motor valida a ação, não apenas a interface: papel, estado e alvo.
    final actions = <int, NightAction>{};
    submittedActions.forEach((playerIndex, action) {
      if (playerIndex < 0 ||
          playerIndex >= players.length ||
          playerIndex == fainted ||
          silencedPlayers.contains(playerIndex)) {
        return;
      }
      final player = players[playerIndex];
      if (player.ghost &&
          action.type != ActionType.dicaFantasma &&
          action.type != ActionType.descansar) {
        return;
      }
      final allowed = switch (action.type) {
        ActionType.descansar => true,
        ActionType.mover =>
          player.role == Role.ladrao &&
              validRoomTarget(action.targetRoom) &&
              reachable(thiefRoom, moveAllowance).contains(action.targetRoom),
        ActionType.investigarJogador =>
          player.role == Role.detetive &&
              validPlayerTarget(playerIndex, action.targetPlayer),
        ActionType.investigarComodo =>
          player.role == Role.detetive && validRoomTarget(action.targetRoom),
        ActionType.proteger =>
          player.role == Role.guardiao &&
              validPlayerTarget(playerIndex, action.targetPlayer),
        ActionType.vigiarComodo =>
          player.role == Role.mordomo && validRoomTarget(action.targetRoom),
        ActionType.publicar =>
          player.role == Role.jornalista &&
              action.targetRoom != null &&
              action.targetRoom! >= 0 &&
              action.targetRoom! < player.cards.length,
        ActionType.plantarPista || ActionType.silenciar => false,
        ActionType.desviar =>
          player.role == Role.cumplice && !player.ghost && !divertUsed,
        ActionType.vasculhar =>
          canExplore(player.role) && validRoomTarget(action.targetRoom),
        ActionType.seguir =>
          canExplore(player.role) &&
              validPlayerTarget(playerIndex, action.targetPlayer),
        ActionType.dicaFantasma =>
          player.ghost &&
              action.targetRoom != null &&
              action.targetRoom! >= 0 &&
              action.targetRoom! < ghostTips().length,
        ActionType.espiarCarta =>
          player.role == Role.vidente &&
              !player.usedVision &&
              validPlayerTarget(playerIndex, action.targetPlayer) &&
              players[action.targetPlayer!].cards.any(
                  (card) => !publishedCards.contains(card.label)),
        ActionType.examinarObjeto =>
          player.role == Role.herdeiro &&
              !player.usedHeirloom &&
              action.targetObject != null &&
              objectsInGame.contains(action.targetObject) &&
              !publishedCards.contains(action.targetObject),
        ActionType.furtarCarta =>
          player.role == Role.colecionador &&
              !player.usedCollection &&
              validPlayerTarget(playerIndex, action.targetPlayer) &&
              players[action.targetPlayer!].cards.any(
                  (card) => !publishedCards.contains(card.label)),
      };
      if (allowed) actions[playerIndex] = action;
    });
    final thiefCanAct = !players[truthThief].ghost &&
        fainted != truthThief &&
        !silencedPlayers.contains(truthThief);

    // Localização de cada um nesta noite.
    final location = <int, int>{};
    for (var i = 0; i < players.length; i++) {
      final action = actions[i];
      final targetRepresentsLocation = action != null &&
          action.type != ActionType.publicar &&
          action.type != ActionType.dicaFantasma &&
          action.type != ActionType.examinarObjeto;
      location[i] = targetRepresentsLocation
          ? action.targetRoom ?? lastLocation[i] ?? 0
          : lastLocation[i] ?? 0;
    }
    location[truthThief] =
        actions[truthThief]?.targetRoom ?? thiefRoom;

    // Guardião protege.
    final protectedPlayers = <int>{...protectedNextNight};
    protectedNextNight.clear();
    actions.forEach((i, a) {
      if (a.type == ActionType.proteger && a.targetPlayer != null &&
          players[i].role == Role.guardiao) {
        protectedPlayers.add(a.targetPlayer!);
        players[i].protections++;
      }
    });

    // Ladrão se move.
    final dest = actions[truthThief]?.targetRoom;
    if (dest != null && reachable(thiefRoom, moveAllowance).contains(dest)) {
      thiefRoom = dest;
      thiefPath.add(dest);
      location[truthThief] = dest;
    }

    // Especial do ladrão.
    int? plantedDecoy;
    switch (thiefCanAct ? thiefSpecial : ThiefSpecial.nenhum) {
      case ThiefSpecial.silenciar:
        if (thiefTarget != null &&
            thiefTarget >= 0 &&
            thiefTarget < players.length &&
            thiefTarget != truthThief &&
            !players[thiefTarget].ghost &&
            thiefTarget != fainted &&
            !silencedPlayers.contains(thiefTarget)) {
          if (silenceBlocked) {
            players[thiefTarget].inbox.add(
                'O juramento $venuePhrase impediu qualquer silenciamento esta noite.');
            thief.inbox.add('O juramento $venuePhrase bloqueou sua tentativa de silenciar.');
            morningNews.add('O juramento $venuePhrase protegeu todos contra o silêncio.');
          } else if (protectedPlayers.contains(thiefTarget)) {
            players[thiefTarget].inbox.add(
                'Alguém tentou silenciar você à noite, mas você estava protegido!');
            thief.inbox.add('Sua tentativa de silenciar '
                '${players[thiefTarget].name} foi bloqueada. Havia proteção.');
            morningNews.add('Houve uma tentativa de silenciar '
                '${players[thiefTarget].name} durante a noite — sem sucesso!');
          } else {
            players[thiefTarget].silenced = true;
            morningNews.add('${players[thiefTarget].name} foi silenciado '
                'durante a noite e não poderá agir na próxima!');
            thief.points += 1;
            thief.successfulSilences++;
          }
        }
      case ThiefSpecial.plantarPista:
        final innocents = [
          for (var i = 0; i < players.length; i++)
            if (i != truthThief && !players[i].ghost) i,
        ];
        if (innocents.isNotEmpty) {
          final accused = innocents[rng.nextInt(innocents.length)];
          plantedDecoy = accused;
          morningNews.add('Uma pista foi encontrada: um lenço com as '
              'iniciais de ${players[accused].character} perto de '
              '${mapRooms[rng.nextInt(mapRooms.length)].name}. Será verdade?');
        }
      case ThiefSpecial.roubar:
        extraStolen++;
        thief.points += 2;
        morningNews.add('Outro objeto desapareceu durante a noite! '
            'O ladrão está cada vez mais ousado.');
      case ThiefSpecial.nenhum:
        break;
    }

    // Cúmplice desvia investigação.
    var diverted = false;
    actions.forEach((i, a) {
      if (a.type == ActionType.desviar &&
          players[i].role == Role.cumplice &&
          !players[i].ghost &&
          !divertUsed) {
        diverted = true;
        divertUsed = true;
        players[i].inbox.add('Você desviou as atenções esta noite. '
            'Se o detetive investigou o ladrão, ele parecerá inocente.');
      }
    });

    // Ações individuais e notícias privadas.
    var searchersOnThief = 0;
    actions.forEach((i, a) {
      final p = players[i];
      if (i == fainted) return;
      switch (a.type) {
        case ActionType.investigarJogador:
          final t = a.targetPlayer!;
          if (blackout) {
            p.inbox.add('O apagão arruinou sua investigação esta noite.');
          } else if (_lastInvestigated[i] == t) {
            p.inbox.add('Você já investigou ${players[t].name} na noite '
                'passada. Varie o alvo.');
          } else {
            _lastInvestigated[i] = t;
            p.investigations++;
            final suspect = t == plantedDecoy ||
                (t == truthThief && !diverted && plantedDecoy == null);
            p.inbox.add(suspect
                ? 'Investigação: ${players[t].name} é SUSPEITO. '
                    'Há algo muito errado com essa pessoa.'
                : 'Investigação: ${players[t].name} parece inocente.');
            if (suspect) p.points += 1;
          }
        case ActionType.investigarComodo:
          final r = a.targetRoom!;
          if (blackout) {
            p.inbox.add('O apagão arruinou sua investigação esta noite.');
          } else {
            p.investigations++;
            final recent = thiefPath.length >= 2
                ? thiefPath.sublist(thiefPath.length - 2)
                : thiefPath;
            p.inbox.add(recent.contains(r)
                ? 'Há rastros recentes do ladrão em ${mapRooms[r].name}!'
                : 'Nenhum rastro recente do ladrão em ${mapRooms[r].name}.');
          }
        case ActionType.vigiarComodo:
          final r = a.targetRoom!;
          if (p.role == Role.mordomo) p.watchedRooms++;
          final who = [
            for (var j = 0; j < players.length; j++)
              if (j != i && location[j] == r) players[j].name,
          ];
          p.inbox.add(who.isEmpty
              ? 'Ninguém passou por ${mapRooms[r].name} esta noite.'
              : 'Estiveram em ${mapRooms[r].name} esta noite: ${who.join(', ')}.');
        case ActionType.publicar:
          if (a.targetRoom != null && a.targetRoom! < p.cards.length) {
            final card = p.cards[a.targetRoom!];
            publishedCards.add(card.label);
            p.published = true;
            p.points += 2;
            morningNews.add('O jornal da manhã revela: a carta '
                '"${card.label}" (${card.typeLabel}) está fora do crime!');
          }
        case ActionType.vasculhar:
          final r = a.targetRoom!;
          p.searches++;
          if (r == thiefRoom) {
            searchersOnThief++;
            p.inbox.add('Você viu uma sombra fugindo de ${mapRooms[r].name}! '
                'O ladrão esteve aqui esta noite!');
            p.points += 2;
          } else if (r == truthRoom) {
            p.inbox.add('Em ${mapRooms[r].name} há marcas do crime original: '
                'o roubo aconteceu aqui!');
            p.points += 1;
          } else if (neighbors(r).contains(thiefRoom)) {
            p.inbox.add('Vasculhando ${mapRooms[r].name}, você ouviu passos '
                'apressados num cômodo vizinho...');
          } else {
            p.inbox.add('Você vasculhou ${mapRooms[r].name} e só achou poeira '
                'e segredos antigos.');
          }
          if (!storm) {
            thief.inbox.add('${p.name} vasculhou ${mapRooms[r].name} '
                'fazendo barulho esta noite.');
          }
        case ActionType.espiarCarta:
          if (blackout) {
            p.inbox.add('O apagão impediu sua visão esta noite.');
          } else {
            final target = players[a.targetPlayer!];
            final hiddenCards = target.cards
                .where((card) => !publishedCards.contains(card.label))
                .toList();
            if (hiddenCards.isNotEmpty) {
              final card = hiddenCards[rng.nextInt(hiddenCards.length)];
              p.usedVision = true;
              p.inbox.add('Sua visão revelou uma carta de ${target.name}: '
                  '"${card.label}" (${card.typeLabel}).');
            }
          }
        case ActionType.examinarObjeto:
          if (blackout) {
            p.inbox.add('O apagão impediu o exame do objeto esta noite.');
          } else {
            final object = a.targetObject!;
            p.usedHeirloom = true;
            p.inbox.add(object == stolenObject
                ? 'A análise confirmou: $object é o objeto roubado.'
                : 'A análise confirmou: $object não é o objeto roubado.');
          }
        case ActionType.furtarCarta:
          final target = players[a.targetPlayer!];
          final hiddenCards = target.cards
              .where((card) => !publishedCards.contains(card.label))
              .toList();
          if (hiddenCards.isNotEmpty) {
            final card = hiddenCards[rng.nextInt(hiddenCards.length)];
            target.cards.remove(card);
            p.cards.add(card);
            p.usedCollection = true;
            p.inbox.add('Você furtou a carta "${card.label}" '
                '(${card.typeLabel}) de ${target.name}.');
            target.inbox.add('Uma carta desapareceu de sua mão durante a noite.');
          }
        case ActionType.seguir:
          final t = a.targetPlayer!;
          p.follows++;
          p.inbox.add('Você seguiu ${players[t].name}: essa pessoa esteve '
              'em ${mapRooms[location[t]!].name} esta noite.');
          if (t == truthThief) {
            p.inbox.add('E havia algo muito suspeito no comportamento dela...');
            p.points += 1;
            if (rng.nextBool()) {
              p.silenced = true;
              p.inbox.add('Você foi descoberto seguindo! '
                  'Não poderá agir na próxima noite.');
            }
          }
        case ActionType.dicaFantasma:
          if (a.targetRoom != null) {
            morningNews.add('Um sussurro dos corredores diz: '
                '"${ghostTips()[a.targetRoom!.clamp(0, 2)]}"');
          }
        default:
          break;
      }
    });

    // Testemunha recebe fragmento apenas se esteve consciente na noite.
    for (var i = 0; i < players.length; i++) {
      if (i == fainted ||
          players[i].role != Role.testemunha ||
          players[i].ghost) {
        continue;
      }
      players[i].inbox.add(blackout
          ? 'No apagão, você não viu nada esta noite.'
          : _fragment());
    }

    // Revelação periódica da posição aproximada (Scotland Yard).
    if (night == 2 || night == maxNights - 1) {
      final near = neighbors(thiefRoom);
      final seen = near.isEmpty ? thiefRoom : near[rng.nextInt(near.length)];
      morningNews.add('Uma criada jura ter visto o ladrão perto de '
          '${mapRooms[seen].name} durante a noite!');
    }

    // Encurralado: dois investigadores vasculhando o cômodo do ladrão.
    if (searchersOnThief >= 2) {
      _end(true, 'O ladrão foi encurralado em ${mapRooms[thiefRoom].name} '
          'por dois investigadores na mesma noite!');
      lastLocation.addAll(location);
      publicLog.addAll(morningNews);
      return;
    }

    // Uma contradição só aparece na manhã seguinte ao interrogatório.
    // Se houver várias, revela-se a mais antiga; no máximo uma por manhã.
    final pendingContradictions = contradictions
        .where((c) => !c.revealed && c.createdAtNight < night)
        .toList();
    if (pendingContradictions.isNotEmpty) {
      final contradiction = pendingContradictions.first;
      contradiction.revealed = true;
      morningNews.add('Contradição! No interrogatório, '
          '${players[contradiction.player].name} respondeu '
          '"${contradiction.answer}", mas a verdade era '
          '"${contradiction.truth}".');
    }

    lastLocation.addAll(location);
    _drawEvent();
    publicLog.addAll(morningNews);
    if (eventTitle.isNotEmpty) publicLog.add('$eventTitle — $eventText');
  }

  List<String> ghostTips() => [
        'O ladrão teme ${mapRooms[truthRoom].name}.',
        'Nem todo inocente diz a verdade.',
        'Olhem para quem faz perguntas demais.',
      ];

  void _drawEvent() {
    const total = 24;
    if (_usedEvents.length >= total) _usedEvents.clear();
    int e;
    do {
      e = rng.nextInt(total);
    } while (_usedEvents.contains(e));
    _usedEvents.add(e);
    final alive = [
      for (var i = 0; i < players.length; i++)
        if (!players[i].ghost) i,
    ];
    int randomAlive() => alive[rng.nextInt(alive.length)];
    final livingInvestigators = alive
        .where((i) =>
            players[i].role != Role.ladrao &&
            players[i].role != Role.cumplice &&
            players[i].role != Role.colecionador)
        .toList();
    int? randomInvestigator() => livingInvestigators.isEmpty
        ? null
        : livingInvestigators[rng.nextInt(livingInvestigators.length)];
    switch (e) {
      case 0:
        eventTitle = 'Apagão $venuePhrase';
        eventText = 'As luzes falharam a noite toda. Na próxima noite, '
            'detetive e testemunha não conseguirão informações.';
        blackoutNext = true;
      case 1:
        final a = randomAlive();
        eventTitle = 'Carta anônima';
        eventText = 'Uma carta sem assinatura acusa '
            '${players[a].character}. Verdade ou armação?';
      case 2:
        extraStolen++;
        thief.points += 2;
        eventTitle = 'Segundo roubo';
        eventText = 'Outro objeto de valor desapareceu $venuePhrase!';
      case 3:
        // Nova ligação entre cômodos ainda não ligados.
        final pairs = <List<int>>[
          for (var i = 0; i < mapRooms.length; i++)
            for (var j = i + 1; j < mapRooms.length; j++)
              if (!linked(i, j)) [i, j],
        ];
        if (pairs.isNotEmpty) {
          final p = pairs[rng.nextInt(pairs.length)];
          _links.add(_key(p[0], p[1]));
          eventTitle = 'Passagem secreta';
          eventText = 'Descobriram uma passagem entre '
              '${mapRooms[p[0]].name} e ${mapRooms[p[1]].name}!';
        }
      case 4:
        memoryLossPlayer = randomAlive();
        eventTitle = 'Desmaio misterioso';
        eventText = '${players[memoryLossPlayer!].name} desmaiou e não '
            'se lembrará de nada na próxima noite.';
      case 5:
        final eligible = alive
            .where((i) => players[i].cards.isNotEmpty)
            .toList()
          ..shuffle(rng);
        if (eligible.length >= 2) {
          final a = eligible[0];
          final b = eligible[1];
          final ca = players[a].cards.removeLast();
          final cb = players[b].cards.removeLast();
          players[a].cards.add(cb);
          players[b].cards.add(ca);
          players[a].inbox.add('Alguém trocou uma de suas cartas durante '
              'a noite! Confira suas cartas.');
          players[b].inbox.add('Alguém trocou uma de suas cartas durante '
              'a noite! Confira suas cartas.');
          eventTitle = 'Cartas trocadas';
          eventText = 'Uma carta mudou de mãos entre dois convidados.';
        } else {
          eventTitle = 'Arquivo protegido';
          eventText = 'A tentativa de trocar cartas falhou: não havia '
              'dois convidados com cartas disponíveis.';
        }
      case 6:
        discussionSeconds = 90;
        eventTitle = 'Relógio adiantado';
        eventText = 'O tempo de discussão de hoje é menor: 90 segundos!';
      case 7:
        stormNext = true;
        eventTitle = 'Tempestade';
        eventText = 'A tempestade abafa os sons: na próxima noite o ladrão '
            'se move menos e vasculhar não faz barulho.';
      case 8:
        eventTitle = 'Visita inesperada';
        eventText = 'Um velho amigo da família chegou e contou: '
            '"${_fragment()}"';
      case 9:
        final a = randomAlive();
        if (players[a].cards.isNotEmpty) {
          final card = players[a].cards[rng.nextInt(players[a].cards.length)];
          publishedCards.add(card.label);
          eventTitle = 'Sino da capela';
          eventText = 'Sob juramento, ${players[a].name} revelou a carta '
              '"${card.label}": fora do crime!';
        }
      case 10:
        discussionSeconds = 240;
        eventTitle = 'Vinho derramado';
        eventText = 'A confusão deu mais tempo para conversar: '
            '4 minutos de discussão hoje.';
      case 11:
        final innocent = objectsInGame.where((o) => o != stolenObject).toList();
        final o = innocent[rng.nextInt(innocent.length)];
        publishedCards.add(o);
        eventTitle = 'Retrato caído';
        eventText = 'Atrás do retrato caído havia uma lista: '
            '"$o" não foi o objeto roubado.';
      case 12:
        final target = randomInvestigator();
        eventTitle = 'Ronda dos guardas';
        if (target == null) {
          eventText = 'Não havia investigadores ativos para receber a proteção.';
        } else {
          protectedNextNight.add(target);
          eventText = 'Os guardas prometeram vigiar ${players[target].character}. '
              'Essa pessoa estará protegida contra silenciamento na próxima noite.';
        }
      case 13:
        final target = randomInvestigator();
        eventTitle = 'Bilhete da governanta';
        if (target == null) {
          eventText = 'Não havia investigadores ativos para receber o bilhete.';
        } else {
          final room = mapRooms[thiefRoom].name;
          players[target].inbox.add(
              'Bilhete da governanta: o ladrão deixou rastros em $room.');
          eventText = 'Uma mensagem lacrada foi entregue em '
              '${players[target].character}.';
        }
      case 14:
        final target = randomAlive();
        players[target].reputation =
            (players[target].reputation + 1).clamp(0, 5);
        players[target].points += 1;
        eventTitle = 'Herança inesperada';
        eventText = '${players[target].character} recebeu uma pequena herança. '
            'Sua reputação aumentou.';
      case 15:
        final target = randomAlive();
        players[target].reputation =
            (players[target].reputation - 1).clamp(0, 5);
        eventTitle = 'Escândalo na varanda';
        eventText = 'Um segredo de ${players[target].character} veio à tona. '
            'Sua reputação caiu.';
      case 16:
        silenceBlockedNextNight = true;
        eventTitle = 'Juramento de silêncio';
        eventText = 'Todos juraram não silenciar ninguém. '
            'A habilidade de silêncio do ladrão falhará na próxima noite.';
      case 17:
        final room = mapRooms[thiefRoom].name;
        morningNews.add('Uma testemunha viu o ladrão perto de $room.');
        eventTitle = 'Janela iluminada';
        eventText = 'Uma janela se abriu no momento certo: '
            'há um relato verdadeiro sobre a localização do ladrão.';
      case 18:
        final candidates = [
          for (var i = 0; i < players.length; i++)
            if (i != truthThief && !players[i].ghost) i,
        ];
        if (candidates.length >= 2) {
          final first = candidates[rng.nextInt(candidates.length)];
          final others = candidates.where((i) => i != first).toList();
          final second = others[rng.nextInt(others.length)];
          final firstRoom = lastLocation[first] ?? 0;
          var secondRoom = lastLocation[second] ?? 0;
          if (firstRoom == secondRoom) {
            secondRoom = (secondRoom + 1) % mapRooms.length;
          }
          lastLocation[first] = secondRoom;
          lastLocation[second] = firstRoom;
          eventTitle = 'Baile de máscaras';
          eventText = 'Os registros de entrada de ${players[first].character} '
              'e ${players[second].character} foram trocados.';
        }
      case 19:
        final eligible = alive
            .where((i) => players[i].cards.isNotEmpty)
            .toList();
        if (eligible.isNotEmpty) {
          final target = eligible[rng.nextInt(eligible.length)];
          final card = players[target].cards.removeAt(
              rng.nextInt(players[target].cards.length));
          publishedCards.add(card.label);
          eventTitle = 'Diário rasgado';
          eventText = 'Uma página revelou a carta "${card.label}". '
              'Ela saiu da mão de ${players[target].character} e agora é pública.';
        }
      case 20:
        final target = randomAlive();
        votersSuspendedToday.add(target);
        eventTitle = 'Voto suspenso';
        eventText = 'Por ordem do delegado, o voto de '
            '${players[target].character} não contará hoje.';
      case 21:
        discussionSeconds = 60;
        eventTitle = 'Relógio enlouquecido';
        eventText = 'O relógio disparou: vocês têm apenas 60 segundos para discutir.';
      case 22:
        ghostVotesEmpoweredToday = true;
        eventTitle = 'Conselho dos fantasmas';
        eventText = 'Os antigos moradores voltaram a opinar: '
            'o voto de cada fantasma vale dois nesta votação.';
      case 23:
        final target = randomInvestigator();
        eventTitle = 'Rumor contraditório';
        if (target == null) {
          eventText = 'Não havia investigadores ativos para receber o rumor.';
        } else {
          final falseRooms = [
            for (var i = 0; i < mapRooms.length; i++)
              if (i != thiefRoom) i,
          ];
          final falseRoom = falseRooms[rng.nextInt(falseRooms.length)];
          players[target].inbox.add(
              'Rumor contraditório: alguém ouviu passos em '
              '${mapRooms[falseRoom].name}, mas esse rastro não foi confirmado.');
          eventText = 'Um boato sobre passos em ${mapRooms[falseRoom].name} '
              'circula em segredo entre os convidados.';
        }
    }
  }

  // ---------- dia ----------
  AccusationResult accuse(int accuser, int suspect, int room, String object) {
    if (over ||
        accuser < 0 || accuser >= players.length ||
        suspect < 0 || suspect >= players.length ||
        room < 0 || room >= mapRooms.length ||
        !objectsInGame.contains(object)) {
      return AccusationResult(correct: false);
    }
    accusationsToday++;
    final correct =
        suspect == truthThief && room == truthRoom && object == stolenObject;
    if (correct) {
      players[accuser].points += 5;
      _end(true, '${players[accuser].name} fez a acusação perfeita: '
          '${players[suspect].character}, em ${mapRooms[room].name}, '
          'roubou $object!');
      return AccusationResult(correct: true);
    }
    players[accuser].reputation =
        (players[accuser].reputation - 1).clamp(0, 5);
    // Quem pode desmentir? Ordem a partir do jogador seguinte ao acusador.
    final wanted = {
      players[suspect].character,
      mapRooms[room].name,
      object,
    };
    for (var k = 1; k < players.length; k++) {
      final j = (accuser + k) % players.length;
      for (final card in players[j].cards) {
        if (wanted.contains(card.label)) {
          return AccusationResult(correct: false, refuter: j, card: card);
        }
      }
    }
    players[accuser].points += 1;
    morningNews.add('Ninguém conseguiu desmentir a acusação de '
        '${players[accuser].name}... isso é muito suspeito.');
    return AccusationResult(correct: false);
  }

  VoteResult vote(Map<int, int?> votes) {
    if (over) return VoteResult(tie: true, counts: const {});
    bool isValidVote(int voter, int? target) =>
        voter >= 0 &&
        voter < players.length &&
        target != null &&
        target >= 0 &&
        target < players.length &&
        voter != target &&
        !players[target].ghost;

    final counts = <int, int>{};
    final suspendedVoters = {...votersSuspendedToday};
    votersSuspendedToday.clear();
    final ghostsEmpowered = ghostVotesEmpoweredToday;
    ghostVotesEmpoweredToday = false;
    votes.forEach((voter, target) {
      if (suspendedVoters.contains(voter) || !isValidVote(voter, target)) {
        return;
      }
      final weight = players[voter].ghost
          ? (ghostsEmpowered ? 2 : 1)
          : players[voter].reputation.clamp(1, 3);
      counts[target!] = (counts[target] ?? 0) + weight;
    });
    if (counts.isEmpty) return VoteResult(tie: true, counts: counts);
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (sorted.length > 1 && sorted[0].value == sorted[1].value) {
      return VoteResult(tie: true, counts: counts);
    }
    final expelled = sorted.first.key;
    final p = players[expelled];
    if (expelled == truthThief) {
      votes.forEach((voter, target) {
        if (!suspendedVoters.contains(voter) &&
            isValidVote(voter, target) && target == expelled) {
          players[voter].points += 3;
        }
      });
      _end(true, 'A votação expulsou ${p.character} — era o ladrão!');
    } else {
      p.ghost = true;
      final wasAccomplice = p.role == Role.cumplice;
      votes.forEach((voter, target) {
        if (!suspendedVoters.contains(voter) &&
            isValidVote(voter, target) && target == expelled) {
          if (wasAccomplice) {
            players[voter].points += 2;
          } else {
            players[voter].reputation =
                (players[voter].reputation - 1).clamp(0, 5);
          }
        }
      });
      if (wasAccomplice) {
        morningNews.add('${p.character} era o cúmplice! '
            'O ladrão agora está sozinho.');
      } else {
        morningNews.add('${p.character} era inocente e agora vaga '
            'pela mansão como fantasma.');
      }
    }
    return VoteResult(expelled: expelled, tie: false, counts: counts);
  }

  Interrogation makeInterrogation(int target) {
    if (over || target < 0 || target >= players.length) {
      throw ArgumentError.value(target, 'target', 'Alvo de interrogatório inválido.');
    }
    interrogationsToday++;
    final kind = rng.nextInt(7);
    final targetRoom = lastLocation[target] ?? 0;
    const yesNoOptions = ['Sim', 'Não', 'Não me lembro'];

    switch (kind) {
      case 0:
        final truth = mapRooms[targetRoom].name;
        final options = <String>{truth};
        while (options.length < 4) {
          options.add(mapRooms[rng.nextInt(mapRooms.length)].name);
        }
        return Interrogation(
          'Onde você estava na última noite?',
          options.toList()..shuffle(rng),
          truth,
        );
      case 1:
        final truth = players[target].role == Role.ladrao ? 'Sim' : 'Não';
        return Interrogation(
          'Você tocou em $stolenObject?',
          yesNoOptions,
          truth,
        );
      case 2:
        final truth = targetRoom == truthRoom ? 'Sim' : 'Não';
        return Interrogation(
          'Você esteve no cômodo do crime, ${mapRooms[truthRoom].name}, na última noite?',
          yesNoOptions,
          truth,
        );
      case 3:
        final truth = thiefPath.contains(targetRoom) ? 'Sim' : 'Não';
        return Interrogation(
          'Você passou por um cômodo que faz parte do trajeto do ladrão?',
          yesNoOptions,
          truth,
        );
      case 4:
        final otherPlayers = [
          for (var i = 0; i < players.length; i++)
            if (i != target) i,
        ];
        final other = otherPlayers[rng.nextInt(otherPlayers.length)];
        final otherRoom = lastLocation[other] ?? 0;
        final truth = targetRoom == otherRoom ? 'Sim' : 'Não';
        return Interrogation(
          'Você esteve no mesmo cômodo que ${players[other].name} na última noite?',
          yesNoOptions,
          truth,
        );
      case 5:
        final thiefLastRoom = lastLocation[truthThief] ?? thiefRoom;
        final truth = targetRoom == thiefLastRoom ? 'Sim' : 'Não';
        return Interrogation(
          'O ladrão esteve no mesmo cômodo que você na última noite?',
          yesNoOptions,
          truth,
        );
      default:
        final question =
            interrogationQuestions[rng.nextInt(interrogationQuestions.length)];
        return Interrogation(
          question,
          ['Sim', 'Não', 'Prefiro não dizer'],
          null,
        );
    }
  }

  /// Registra a resposta; retorna true se foi mentira verificável.
  bool recordAnswer(int target, Interrogation q, String answer) {
    if (over ||
        target < 0 ||
        target >= players.length ||
        !q.options.contains(answer)) {
      return false;
    }
    if (q.truth != null && answer != q.truth && answer != 'Não me lembro') {
      contradictions.add(Contradiction(
        target,
        q.question,
        answer,
        q.truth!,
        createdAtNight: night,
      ));
      return true;
    }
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
      _end(false, 'O ladrão escapou pela noite com $stolenObject'
          '${extraStolen > 0 ? ' e mais $extraStolen objeto(s)' : ''}!');
    }
    return caught;
  }

  void _end(bool investigators, String reason) {
    if (over) return;
    over = true;
    investigatorsWon = investigators;
    endReason = reason;
    _applyScoring();
  }

  void _applyScoring() {
    if (_scored) return;
    _scored = true;
    for (var i = 0; i < players.length; i++) {
      final p = players[i];
      final isThiefSide = p.role == Role.ladrao ||
          p.role == Role.cumplice ||
          p.role == Role.colecionador;
      if (investigatorsWon != isThiefSide) p.points += 3;
      final objectiveDone = switch (p.objective.type) {
        ObjectiveType.sobreviver || ObjectiveType.naoSerExpulso => !p.ghost,
        ObjectiveType.reputacaoAlta => p.reputation >= 4,
        ObjectiveType.vasculhar => p.searches >= 3,
        ObjectiveType.seguir => p.follows >= 2,
        ObjectiveType.publicarPista => p.published,
        ObjectiveType.ladraoRoubar => extraStolen >= 1,
        ObjectiveType.ladraoSilenciar => p.successfulSilences >= 1,
        ObjectiveType.cumpliceVencer => !investigatorsWon && !p.ghost,
        ObjectiveType.investigar => p.investigations >= 2,
        ObjectiveType.proteger => p.protections >= 2,
        ObjectiveType.vigiar => p.watchedRooms >= 2,
        ObjectiveType.videnteEspiar => p.usedVision,
        ObjectiveType.herdeiroExaminar => p.usedHeirloom,
        ObjectiveType.colecionadorFurtar => p.usedCollection,
      };
      if (objectiveDone) p.points += 2;
      p.points += p.reputation;
    }
  }

  List<int> ranking() {
    final idx = [for (var i = 0; i < players.length; i++) i];
    idx.sort((a, b) => players[b].points.compareTo(players[a].points));
    return idx;
  }
}
