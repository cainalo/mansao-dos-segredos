/// Motor autônomo do modo simples, inspirado em Cidade Dorme.
library;

import 'dart:math';

enum SimpleRole {
  ladrao('Ladrão', 'Acorde com os outros ladrões e escolha uma vítima.'),
  detetive(
    'Detetive',
    'Investigue uma pessoa por noite e descubra se é ladrão.',
  ),
  guardiao(
    'Guardião',
    'Proteja outra pessoa por noite; não repita o alvo em noites seguidas.',
  ),
  vidente(
    'Vidente',
    'Uma vez por partida, descubra o papel exato de uma pessoa. Pode guardar a visão para outra noite.',
  ),
  cacador('Caçador', 'Quando for eliminado, escolha alguém para levar junto.'),
  cidadao('Cidadão', 'Discuta durante o dia e participe das votações.');

  const SimpleRole(this.label, this.description);
  final String label;
  final String description;

  bool get isThief => this == SimpleRole.ladrao;
}

enum SimplePhase { night, hunterReaction, day, voting, ended }

enum SimpleActionType { attack, protect, investigate, revealRole, pass }

enum SimpleWinner { guests, thieves }

class SimplePlayer {
  SimplePlayer({required this.id, required this.name, required this.role});
  final String id;
  final String name;
  final SimpleRole role;
  bool alive = true;
  bool usedVision = false;
  final List<String> inbox = [];
}

class SimpleNightAction {
  const SimpleNightAction(this.type, this.targetPlayerId);
  final SimpleActionType type;
  final String targetPlayerId;
}

class SimpleNightResult {
  const SimpleNightResult({
    required this.killedPlayerId,
    required this.protected,
    required this.message,
  });
  final String? killedPlayerId;
  final bool protected;
  final String message;
}

class SimpleVoteResult {
  const SimpleVoteResult({
    required this.expelledPlayerId,
    required this.tie,
    required this.counts,
    required this.requiredVotes,
    this.abstentions = 0,
  });
  final String? expelledPlayerId;
  final bool tie;
  final Map<String, int> counts;
  final int requiredVotes;
  final int abstentions;
}

/// Regras puras do modo rápido. Não usa mapas, cartas, pistas ou reputação.
class SimpleGame {
  SimpleGame({required List<String> names, int? seed})
    : _random = Random(seed ?? DateTime.now().microsecondsSinceEpoch) {
    final cleanNames = names.map((name) => name.trim()).toList();
    if (cleanNames.length < 4 ||
        cleanNames.length > 12 ||
        cleanNames.any((name) => name.isEmpty) ||
        cleanNames.map((name) => name.toLowerCase()).toSet().length !=
            cleanNames.length) {
      throw ArgumentError.value(
        names,
        'names',
        'Informe de 4 a 12 nomes preenchidos e diferentes.',
      );
    }
    final roles = rolesFor(cleanNames.length)..shuffle(_random);
    players = [
      for (var i = 0; i < cleanNames.length; i++)
        SimplePlayer(id: 's$i', name: cleanNames[i], role: roles[i]),
    ];
    _checkVictory();
  }

  final Random _random;
  late final List<SimplePlayer> players;
  final List<String> publicLog = [];
  final Map<String, SimpleNightAction> _nightActions = {};
  final Map<String, String?> _votes = {};
  final Map<String, String> _lastProtectedByGuardian = {};
  final Map<String, Set<String>> _investigatedByDetective = {};
  String? _pendingHunterId;
  SimplePhase _resumeAfterHunter = SimplePhase.day;

  int night = 1;
  SimplePhase phase = SimplePhase.night;
  SimpleWinner? winner;
  String endReason = '';
  SimpleNightResult? lastNightResult;
  SimpleVoteResult? lastVoteResult;

  static List<SimpleRole> rolesFor(int count) {
    if (count < 4 || count > 12) {
      throw ArgumentError.value(
        count,
        'count',
        'O modo simples aceita de 4 a 12 jogadores.',
      );
    }
    // Balanceamento por simulação (mesa casual/coordenada): o 2º ladrão só
    // entra com 8 pessoas e o 3º apenas na mesa cheia; o 2º Detetive chega
    // aos 9 para a cidade não ficar sem informação nas mesas médias.
    final thiefCount = count < 8
        ? 1
        : count < 12
        ? 2
        : 3;
    final detectiveCount = count >= 9 ? 2 : 1;
    final guardianCount = count >= 10 ? 2 : 1;
    final roles = <SimpleRole>[
      for (var i = 0; i < thiefCount; i++) SimpleRole.ladrao,
      for (var i = 0; i < detectiveCount; i++) SimpleRole.detetive,
      for (var i = 0; i < guardianCount; i++) SimpleRole.guardiao,
      if (count >= 6) SimpleRole.vidente,
      if (count >= 8) SimpleRole.cacador,
    ];
    while (roles.length < count) {
      roles.add(SimpleRole.cidadao);
    }
    return roles;
  }

  /// Em mesas pequenas ninguém morre na primeira noite: os ladrões só se
  /// reconhecem e a cidade ganha uma rodada de informação antes do risco.
  bool get firstNightPeaceful => night == 1 && players.length <= 6;

  /// Votos mínimos para eliminar: em mesas grandes um voto solitário (de um
  /// ladrão, por exemplo) não derruba ninguém enquanto todos se abstêm.
  int get requiredVotesToExpel => aliveCount >= 7 ? 2 : 1;

  int get aliveCount => players.where((player) => player.alive).length;
  int get aliveThiefCount =>
      players.where((player) => player.alive && player.role.isThief).length;
  int get aliveGuestCount => aliveCount - aliveThiefCount;
  bool get over => phase == SimplePhase.ended;

  /// Um único representante recebe o aparelho para registrar a decisão coletiva
  /// dos ladrões. Os demais papéis especiais agem individualmente.
  List<SimplePlayer> get nightActors {
    if (over) return const [];
    final active = players.where((player) => player.alive).toList();
    final thieves = active.where((player) => player.role.isThief).toList();
    final actors = <SimplePlayer>[];
    // O primeiro ladrão registra uma decisão conjunta de todo o grupo.
    // Na primeira noite de mesa pequena não há ataque (ver firstNightPeaceful).
    if (thieves.isNotEmpty && !firstNightPeaceful) actors.add(thieves.first);
    // Em mesas grandes, cada investigador e guardião tem sua própria ação.
    actors.addAll(active.where((player) => player.role == SimpleRole.guardiao));
    actors.addAll(active.where((player) => player.role == SimpleRole.detetive));
    final seer = active.where((player) => player.role == SimpleRole.vidente);
    for (final player in seer) {
      if (!player.usedVision) actors.add(player);
    }
    return actors;
  }

  SimplePlayer playerById(String id) => players.firstWhere(
    (player) => player.id == id,
    orElse: () =>
        throw ArgumentError.value(id, 'id', 'Participante inexistente.'),
  );

  List<SimplePlayer> targetsFor(String actorId, SimpleActionType action) {
    final actor = playerById(actorId);
    return [
      for (final player in players)
        if (player.alive &&
            player.id != actor.id &&
            (action != SimpleActionType.attack || !player.role.isThief) &&
            (action != SimpleActionType.protect ||
                player.id != _lastProtectedByGuardian[actor.id]) &&
            (action != SimpleActionType.investigate ||
                !(_investigatedByDetective[actor.id]?.contains(player.id) ??
                    false)))
          player,
    ];
  }

  /// Retorna uma mensagem de validação; null significa que a ação foi aceita.
  String? submitNightAction(String actorId, SimpleNightAction action) {
    if (phase != SimplePhase.night) return 'A noite não está recebendo ações.';
    final actor = players.where((player) => player.id == actorId);
    if (actor.isEmpty) return 'Participante não encontrado.';
    final player = actor.first;
    if (!player.alive) return 'Participante eliminado não pode agir.';
    if (!nightActors.any((candidate) => candidate.id == actorId)) {
      return 'Este participante não tem ação nesta noite.';
    }
    if (_nightActions.containsKey(actorId)) {
      return 'Ação desta noite já foi enviada.';
    }
    if (action.type == SimpleActionType.pass) {
      // Passar é sempre permitido a quem tem turno: a Vidente guarda a
      // visão, os ladrões podem não atacar e ninguém trava a noite.
      _nightActions[actorId] = action;
      return null;
    }
    final target = players.where(
      (candidate) => candidate.id == action.targetPlayerId,
    );
    if (target.isEmpty || !target.first.alive) {
      return 'Escolha uma pessoa que ainda esteja no jogo.';
    }
    final targetPlayer = target.first;
    if (targetPlayer.id == actorId) return 'Escolha outra pessoa.';

    final valid = switch (action.type) {
      SimpleActionType.attack =>
        player.role.isThief &&
            nightActors.first.id == actorId &&
            !targetPlayer.role.isThief,
      SimpleActionType.protect =>
        player.role == SimpleRole.guardiao &&
            targetPlayer.id != _lastProtectedByGuardian[actorId],
      SimpleActionType.investigate =>
        player.role == SimpleRole.detetive &&
            !(_investigatedByDetective[actorId]?.contains(targetPlayer.id) ??
                false),
      SimpleActionType.pass => true,
      SimpleActionType.revealRole =>
        player.role == SimpleRole.vidente && !player.usedVision,
    };
    if (!valid) return 'Ação incompatível com seu papel ou com o alvo.';
    _nightActions[actorId] = action;
    return null;
  }

  /// Resolve as ações como simultâneas. Retorna null enquanto faltar uma decisão.
  SimpleNightResult? resolveNight() {
    if (phase != SimplePhase.night || over) return null;
    final actors = nightActors;
    if (actors.any((actor) => !_nightActions.containsKey(actor.id))) {
      return null;
    }

    String? attackTarget;
    final protectedTargets = <String>{};
    for (final actor in actors) {
      final action = _nightActions[actor.id]!;
      if (action.type == SimpleActionType.pass) continue;
      final target = playerById(action.targetPlayerId);
      switch (action.type) {
        case SimpleActionType.attack:
          attackTarget = target.id;
        case SimpleActionType.protect:
          protectedTargets.add(target.id);
          _lastProtectedByGuardian[actor.id] = target.id;
        case SimpleActionType.investigate:
          (_investigatedByDetective[actor.id] ??= {}).add(target.id);
          actor.inbox.add(
            target.role.isThief
                ? 'Noite $night — Investigação: ${target.name} pertence ao grupo dos ladrões.'
                : 'Noite $night — Investigação: ${target.name} não é ladrão.',
          );
        case SimpleActionType.revealRole:
          actor.usedVision = true;
          actor.inbox.add(
            'Noite $night — Sua visão revelou o papel de ${target.name}: ${target.role.label}.',
          );
        case SimpleActionType.pass:
          break;
      }
    }
    _nightActions.clear();

    final saved =
        attackTarget != null && protectedTargets.contains(attackTarget);
    String message;
    String? killed;
    if (attackTarget == null) {
      message = firstNightPeaceful
          ? 'Primeira noite tranquila: os ladrões só se reconheceram e ninguém foi atacado.'
          : 'A noite passou sem um ataque.';
    } else if (saved) {
      message =
          'A proteção impediu que uma vida fosse perdida durante a noite.';
    } else {
      final victim = playerById(attackTarget);
      victim.alive = false;
      killed = victim.id;
      message =
          '${victim.name} foi encontrado fora do jogo. Papel: ${victim.role.label}.';
      publicLog.add(message);
      final next = _afterElimination(victim, SimplePhase.day);
      lastNightResult = SimpleNightResult(
        killedPlayerId: killed,
        protected: false,
        message: message,
      );
      if (next) return lastNightResult;
    }

    if (killed == null) publicLog.add(message);
    lastNightResult = SimpleNightResult(
      killedPlayerId: killed,
      protected: saved,
      message: message,
    );
    if (!over && phase == SimplePhase.night) phase = SimplePhase.day;
    return lastNightResult;
  }

  /// O Caçador pode retaliar quando é eliminado, seja à noite ou por votação.
  String? submitHunterShot(String hunterId, String? targetId) {
    if (phase != SimplePhase.hunterReaction || hunterId != _pendingHunterId) {
      return 'Não há uma retaliação pendente para este participante.';
    }
    final hunter = players.where((player) => player.id == hunterId);
    if (hunter.isEmpty ||
        hunter.first.alive ||
        hunter.first.role != SimpleRole.cacador) {
      return 'Estado do Caçador inválido.';
    }
    if (targetId != null) {
      final target = players.where((player) => player.id == targetId);
      if (target.isEmpty || !target.first.alive || targetId == hunterId) {
        return 'Escolha uma pessoa que ainda esteja no jogo.';
      }
      target.first.alive = false;
      publicLog.add(
        '${target.first.name} foi atingido pela última ação do Caçador. Papel: ${target.first.role.label}.',
      );
    } else {
      publicLog.add('O Caçador decidiu não levar ninguém consigo.');
    }
    _pendingHunterId = null;
    _continueAfterHunter();
    return null;
  }

  /// Abre a votação depois da discussão do grupo.
  bool startVoting() {
    if (phase != SimplePhase.day || over) return false;
    _votes.clear();
    phase = SimplePhase.voting;
    return true;
  }

  String? submitVote(String voterId, String? targetId) {
    if (phase != SimplePhase.voting) return 'A votação não está aberta.';
    final voter = players.where((player) => player.id == voterId);
    if (voter.isEmpty) return 'Participante não encontrado.';
    if (!voter.first.alive) return 'Participante eliminado não pode votar.';
    if (_votes.containsKey(voterId)) return 'Este participante já votou.';
    if (targetId != null) {
      final target = players.where((player) => player.id == targetId);
      if (target.isEmpty || !target.first.alive || targetId == voterId) {
        return 'Voto inválido.';
      }
    }
    _votes[voterId] = targetId;
    return null;
  }

  SimpleVoteResult? resolveVote() {
    if (phase != SimplePhase.voting || over) return null;
    final active = players.where((player) => player.alive).toList();
    if (active.any((player) => !_votes.containsKey(player.id))) return null;
    final counts = <String, int>{};
    for (final target in _votes.values) {
      if (target != null) counts[target] = (counts[target] ?? 0) + 1;
    }
    // Cidade Dorme usa voto por pluralidade: o maior número de votos elimina,
    // desde que alcance o mínimo da mesa. Empate no primeiro lugar, votos
    // abaixo do mínimo ou ausência de votos não eliminam ninguém.
    final required = requiredVotesToExpel;
    final ranking = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    String? expelled;
    var tie = false;
    if (ranking.isNotEmpty) {
      tie = ranking.length > 1 && ranking[0].value == ranking[1].value;
      if (!tie && ranking.first.value >= required) {
        expelled = ranking.first.key;
      }
    }

    if (expelled == null) {
      publicLog.add(
        counts.isEmpty
            ? 'Ninguém votou. A cidade terá outra noite.'
            : tie
            ? 'A votação empatou no primeiro lugar. Ninguém foi eliminado.'
            : 'Os votos não alcançaram o mínimo de $required para eliminar alguém.',
      );
    } else {
      final victim = playerById(expelled);
      victim.alive = false;
      publicLog.add(
        '${victim.name} foi eliminado pela votação. Papel: ${victim.role.label}.',
      );
      _afterElimination(victim, SimplePhase.night);
    }
    final result = SimpleVoteResult(
      expelledPlayerId: expelled,
      tie: tie,
      counts: Map<String, int>.unmodifiable(counts),
      requiredVotes: required,
      abstentions: _votes.values.where((target) => target == null).length,
    );
    lastVoteResult = result;
    if (expelled == null) _continueToNextNight();
    return result;
  }

  bool _afterElimination(SimplePlayer victim, SimplePhase continuation) {
    if (victim.role == SimpleRole.cacador) {
      _pendingHunterId = victim.id;
      _resumeAfterHunter = continuation;
      phase = SimplePhase.hunterReaction;
      return true;
    }
    _checkVictory();
    if (!over) {
      if (continuation == SimplePhase.night) {
        _continueToNextNight();
      } else {
        phase = SimplePhase.day;
      }
    }
    return false;
  }

  void _continueAfterHunter() {
    _checkVictory();
    if (over) return;
    if (_resumeAfterHunter == SimplePhase.night) {
      _continueToNextNight();
    } else {
      phase = SimplePhase.day;
    }
  }

  void _continueToNextNight() {
    if (over) return;
    night++;
    _nightActions.clear();
    _votes.clear();
    phase = SimplePhase.night;
  }

  void _checkVictory() {
    if (over) return;
    if (aliveThiefCount == 0) {
      winner = SimpleWinner.guests;
      phase = SimplePhase.ended;
      endReason = 'Todos os ladrões foram eliminados. Os convidados venceram!';
    } else if (aliveThiefCount >= aliveGuestCount) {
      winner = SimpleWinner.thieves;
      phase = SimplePhase.ended;
      endReason = 'Os ladrões alcançaram a paridade. Os ladrões venceram!';
    }
  }

  Map<String, dynamic> publicView() => {
    'night': night,
    'phase': phase.name,
    'players': [
      for (final player in players)
        {
          'id': player.id,
          'name': player.name,
          'alive': player.alive,
          if (!player.alive || over) 'role': player.role.name,
        },
    ],
    'log': List<String>.from(publicLog),
    'firstNightPeaceful': firstNightPeaceful,
    'requiredVotesToExpel': requiredVotesToExpel,
    'winner': winner?.name,
    'endReason': endReason,
  };

  Map<String, dynamic> privateViewFor(String playerId) {
    final player = playerById(playerId);
    return {
      'public': publicView(),
      'playerId': player.id,
      'role': player.role.name,
      'description': player.role.description,
      'allies': player.role.isThief
          ? players
                .where((other) => other.role.isThief && other.id != player.id)
                .map((other) => other.id)
                .toList()
          : const <String>[],
      'inbox': List<String>.from(player.inbox),
      'usedVision': player.usedVision,
    };
  }
}
