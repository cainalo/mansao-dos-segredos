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
  final String? truth; // null = não verificável
}

class Game {
  Game({
    required List<String> names,
    required this.maxNights,
    Random? rng,
  }) : rng = rng ?? Random() {
    _setup(names);
  }

  final Random rng;
  final int maxNights;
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
        for (var i = 0; i < rooms.length; i++)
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
    if (n >= 10) roles.add(Role.testemunha);
    if (n >= 12) roles.add(Role.guardiao);
    while (roles.length < n) {
      roles.add(Role.convidado);
    }
    return roles;
  }

  void _setup(List<String> names) {
    for (final l in roomLinks) {
      _links.add(_key(l[0], l[1]));
    }
    scenario = scenarios[rng.nextInt(scenarios.length)];
    final objs = [...stolenObjects]..shuffle(rng);
    stolenObject = objs.first;
    objectsInGame = objs.take(8).toList()..shuffle(rng);
    truthRoom = 1 + rng.nextInt(7); // nem hall, nem jardim, nem adega isolada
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
      lastLocation[i] = rng.nextInt(rooms.length);
    }

    // Cartas de pista: trio verdadeiro fora das mãos dos jogadores.
    final deck = <ClueCard>[
      for (var i = 0; i < players.length; i++)
        if (i != truthThief)
          ClueCard(CardType.personagem, players[i].character),
      for (var r = 0; r < rooms.length; r++)
        if (r != truthRoom) ClueCard(CardType.comodo, rooms[r].name),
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
          'Você roubou $stolenObject em ${rooms[truthRoom].name}. '
              'Ninguém pode provar. Sobreviva $maxNights noites.',
        Role.cumplice =>
          'Alguém nesta mansão é o ladrão, mas você não sabe quem. '
              'Ajude-o a escapar sem se revelar.',
        Role.testemunha => _fragment(),
        Role.detetive =>
          'O rastro ainda está fresco. Comece investigando quem tinha motivo.',
        _ => 'Anote suas cartas no caderno: quem você tem na mão '
            'NÃO faz parte do trio do crime.',
      });
    }
    publicLog.add('$scenario. $stolenObject desapareceu durante a festa!');
  }

  Objective _objectiveFor(Role role) {
    return switch (role) {
      Role.ladrao => const Objective(ObjectiveType.ladraoRoubar,
          'Roube pelo menos mais um objeto antes do fim.'),
      Role.cumplice => const Objective(ObjectiveType.cumpliceVencer,
          'Faça o ladrão escapar sem ser expulso.'),
      _ => [
          const Objective(ObjectiveType.sobreviver,
              'Termine o jogo sem ser expulso na votação.'),
          const Objective(ObjectiveType.reputacaoAlta,
              'Termine com reputação 4 ou maior.'),
          const Objective(ObjectiveType.vasculhar,
              'Vasculhe cômodos em pelo menos 3 noites.'),
          const Objective(ObjectiveType.seguir,
              'Siga suspeitos em pelo menos 2 noites.'),
          const Objective(ObjectiveType.publicarPista,
              'Compartilhe ou publique uma pista para o grupo.'),
          const Objective(ObjectiveType.naoSerExpulso,
              'Nunca receba a maioria dos votos.'),
        ][rng.nextInt(6)],
    };
  }

  String _fragment() => witnessFragments[rng.nextInt(witnessFragments.length)]
      .replaceAll('{comodo}', rooms[truthRoom].name)
      .replaceAll('{objeto}', stolenObject);

  // ---------- noite ----------
  /// Resolve a noite com as ações coletadas de cada jogador.
  void resolveNight(
    Map<int, NightAction> actions, {
    ThiefSpecial thiefSpecial = ThiefSpecial.nenhum,
    int? thiefTarget,
  }) {
    morningNews.clear();
    eventTitle = '';
    eventText = '';
    discussionSeconds = 180;
    accusationsToday = 0;
    interrogationsToday = 0;
    final blackout = blackoutNext;
    blackoutNext = false;
    final storm = stormNext;
    stormNext = false;
    final fainted = memoryLossPlayer;
    memoryLossPlayer = null;

    // Localização de cada um nesta noite.
    final location = <int, int>{};
    for (var i = 0; i < players.length; i++) {
      final a = actions[i];
      location[i] = a?.targetRoom ?? lastLocation[i] ?? 0;
    }
    location[truthThief] =
        actions[truthThief]?.targetRoom ?? thiefRoom;

    // Guardião protege.
    final protectedPlayers = <int>{};
    actions.forEach((i, a) {
      if (a.type == ActionType.proteger && a.targetPlayer != null) {
        protectedPlayers.add(a.targetPlayer!);
      }
    });

    // Ladrão se move.
    final dest = actions[truthThief]?.targetRoom;
    if (dest != null && reachable(thiefRoom, thiefMoveAllowance).contains(dest)) {
      thiefRoom = dest;
      thiefPath.add(dest);
      location[truthThief] = dest;
    }

    // Especial do ladrão.
    switch (thiefSpecial) {
      case ThiefSpecial.silenciar:
        if (thiefTarget != null && thiefTarget != truthThief) {
          if (protectedPlayers.contains(thiefTarget)) {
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
          }
        }
      case ThiefSpecial.plantarPista:
        final innocents = [
          for (var i = 0; i < players.length; i++)
            if (i != truthThief && !players[i].ghost) i,
        ];
        if (innocents.isNotEmpty) {
          final accused = innocents[rng.nextInt(innocents.length)];
          morningNews.add('Uma pista foi encontrada: um lenço com as '
              'iniciais de ${players[accused].character} perto de '
              '${rooms[rng.nextInt(rooms.length)].name}. Será verdade?');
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
      if (a.type == ActionType.desviar && !divertUsed) {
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
            final suspect = t == truthThief && !diverted;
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
            final recent = thiefPath.length >= 2
                ? thiefPath.sublist(thiefPath.length - 2)
                : thiefPath;
            p.inbox.add(recent.contains(r)
                ? 'Há rastros recentes do ladrão em ${rooms[r].name}!'
                : 'Nenhum rastro recente do ladrão em ${rooms[r].name}.');
          }
        case ActionType.vigiarComodo:
          final r = a.targetRoom!;
          final who = [
            for (var j = 0; j < players.length; j++)
              if (j != i && location[j] == r) players[j].name,
          ];
          p.inbox.add(who.isEmpty
              ? 'Ninguém passou por ${rooms[r].name} esta noite.'
              : 'Estiveram em ${rooms[r].name} esta noite: ${who.join(', ')}.');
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
            p.inbox.add('Você viu uma sombra fugindo de ${rooms[r].name}! '
                'O ladrão esteve aqui esta noite!');
            p.points += 2;
          } else if (r == truthRoom) {
            p.inbox.add('Em ${rooms[r].name} há marcas do crime original: '
                'o roubo aconteceu aqui!');
            p.points += 1;
          } else if (neighbors(r).contains(thiefRoom)) {
            p.inbox.add('Vasculhando ${rooms[r].name}, você ouviu passos '
                'apressados num cômodo vizinho...');
          } else {
            p.inbox.add('Você vasculhou ${rooms[r].name} e só achou poeira '
                'e segredos antigos.');
          }
          if (!storm) {
            thief.inbox.add('${p.name} vasculhou ${rooms[r].name} '
                'fazendo barulho esta noite.');
          }
        case ActionType.seguir:
          final t = a.targetPlayer!;
          p.follows++;
          p.inbox.add('Você seguiu ${players[t].name}: essa pessoa esteve '
              'em ${rooms[location[t]!].name} esta noite.');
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

    // Testemunha recebe fragmento.
    for (var i = 0; i < players.length; i++) {
      if (players[i].role == Role.testemunha && !players[i].ghost) {
        players[i].inbox.add(blackout
            ? 'No apagão, você não viu nada esta noite.'
            : _fragment());
      }
    }

    // Revelação periódica da posição aproximada (Scotland Yard).
    if (night == 2 || night == maxNights - 1) {
      final near = neighbors(thiefRoom);
      final seen = near.isEmpty ? thiefRoom : near[rng.nextInt(near.length)];
      morningNews.add('Uma criada jura ter visto o ladrão perto de '
          '${rooms[seen].name} durante a noite!');
    }

    // Encurralado: dois investigadores vasculhando o cômodo do ladrão.
    if (searchersOnThief >= 2) {
      _end(true, 'O ladrão foi encurralado em ${rooms[thiefRoom].name} '
          'por dois investigadores na mesma noite!');
    }

    // Contradição antiga pode explodir.
    final hidden = contradictions.where((c) => !c.revealed).toList();
    if (hidden.isNotEmpty && rng.nextBool()) {
      final c = hidden.first;
      c.revealed = true;
      morningNews.add('Contradição! No interrogatório, '
          '${players[c.player].name} respondeu "${c.answer}", '
          'mas a verdade era "${c.truth}".');
    }

    lastLocation.addAll(location);
    _drawEvent();
    publicLog.addAll(morningNews);
    if (eventTitle.isNotEmpty) publicLog.add('$eventTitle — $eventText');
  }

  List<String> ghostTips() => [
        'O ladrão teme ${rooms[truthRoom].name}.',
        'Nem todo inocente diz a verdade.',
        'Olhem para quem faz perguntas demais.',
      ];

  void _drawEvent() {
    const total = 12;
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
    switch (e) {
      case 0:
        eventTitle = 'Apagão na mansão';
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
        eventText = 'Outro objeto de valor sumiu da mansão!';
      case 3:
        // Nova ligação entre cômodos ainda não ligados.
        final pairs = <List<int>>[
          for (var i = 0; i < rooms.length; i++)
            for (var j = i + 1; j < rooms.length; j++)
              if (!linked(i, j)) [i, j],
        ];
        if (pairs.isNotEmpty) {
          final p = pairs[rng.nextInt(pairs.length)];
          _links.add(_key(p[0], p[1]));
          eventTitle = 'Passagem secreta';
          eventText = 'Descobriram uma passagem entre '
              '${rooms[p[0]].name} e ${rooms[p[1]].name}!';
        }
      case 4:
        memoryLossPlayer = randomAlive();
        eventTitle = 'Desmaio misterioso';
        eventText = '${players[memoryLossPlayer!].name} desmaiou e não '
            'se lembrará de nada na próxima noite.';
      case 5:
        final a = randomAlive();
        var b = randomAlive();
        if (a != b && players[a].cards.isNotEmpty && players[b].cards.isNotEmpty) {
          final ca = players[a].cards.removeLast();
          final cb = players[b].cards.removeLast();
          players[a].cards.add(cb);
          players[b].cards.add(ca);
          players[a].inbox.add('Alguém trocou uma de suas cartas durante '
              'a noite! Confira suas cartas.');
          players[b].inbox.add('Alguém trocou uma de suas cartas durante '
              'a noite! Confira suas cartas.');
        }
        eventTitle = 'Cartas trocadas';
        eventText = 'Alguém mexeu nas cartas de pista de dois convidados.';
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
    }
  }

  // ---------- dia ----------
  AccusationResult accuse(int accuser, int suspect, int room, String object) {
    accusationsToday++;
    final correct =
        suspect == truthThief && room == truthRoom && object == stolenObject;
    if (correct) {
      players[accuser].points += 5;
      _end(true, '${players[accuser].name} fez a acusação perfeita: '
          '${players[suspect].character}, em ${rooms[room].name}, '
          'roubou $object!');
      return AccusationResult(correct: true);
    }
    players[accuser].reputation =
        (players[accuser].reputation - 1).clamp(0, 5);
    // Quem pode desmentir? Ordem a partir do jogador seguinte ao acusador.
    final wanted = {
      players[suspect].character,
      rooms[room].name,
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
    final counts = <int, int>{};
    votes.forEach((voter, target) {
      if (target == null || voter == target) return;
      final weight = players[voter].ghost
          ? 1
          : players[voter].reputation.clamp(1, 3);
      counts[target] = (counts[target] ?? 0) + weight;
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
        if (target == expelled) players[voter].points += 3;
      });
      _end(true, 'A votação expulsou ${p.character} — era o ladrão!');
    } else {
      p.ghost = true;
      final wasAccomplice = p.role == Role.cumplice;
      votes.forEach((voter, target) {
        if (target == expelled) {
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
    interrogationsToday++;
    final kind = rng.nextInt(3);
    if (kind == 0) {
      final truth = rooms[lastLocation[target] ?? 0].name;
      final options = <String>{truth};
      while (options.length < 4) {
        options.add(rooms[rng.nextInt(rooms.length)].name);
      }
      return Interrogation('Onde você estava na última noite?',
          options.toList()..shuffle(rng), truth);
    } else if (kind == 1) {
      final truth = players[target].role == Role.ladrao ? 'Sim' : 'Não';
      return Interrogation('Você tocou em $stolenObject?',
          ['Sim', 'Não', 'Não me lembro'], truth);
    }
    final q =
        interrogationQuestions[rng.nextInt(interrogationQuestions.length)];
    return Interrogation(q, ['Sim', 'Não', 'Prefiro não dizer'], null);
  }

  /// Registra a resposta; retorna true se foi mentira verificável.
  bool recordAnswer(int target, Interrogation q, String answer) {
    if (q.truth != null && answer != q.truth && answer != 'Não me lembro') {
      contradictions.add(Contradiction(target, q.question, answer, q.truth!));
      return true;
    }
    return false;
  }

  // ---------- perseguição final e fim ----------
  bool finalChase(int thiefChoice, Map<int, int> guards) {
    thiefRoom = thiefChoice;
    final caught = guards.values.contains(thiefChoice);
    if (caught) {
      _end(true, 'Na perseguição final, o ladrão foi cercado em '
          '${rooms[thiefChoice].name}!');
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
      final isThiefSide = p.role == Role.ladrao || p.role == Role.cumplice;
      if (investigatorsWon != isThiefSide) p.points += 3;
      final objectiveDone = switch (p.objective.type) {
        ObjectiveType.sobreviver || ObjectiveType.naoSerExpulso => !p.ghost,
        ObjectiveType.reputacaoAlta => p.reputation >= 4,
        ObjectiveType.vasculhar => p.searches >= 3,
        ObjectiveType.seguir => p.follows >= 2,
        ObjectiveType.publicarPista => p.published,
        ObjectiveType.ladraoRoubar => extraStolen >= 1,
        ObjectiveType.ladraoSilenciar => p.points >= 3,
        ObjectiveType.cumpliceVencer => !investigatorsWon && !p.ghost,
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
