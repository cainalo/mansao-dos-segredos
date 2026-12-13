/// Cidade Dorme no modo multiplayer: cada participante recebe seu papel
/// e suas ações privadas no próprio celular. O anfitrião só coordena fases.
library;

import '../game/simple_engine.dart';
import 'room.dart';

class CidadeDormeAdapter extends GameAdapter {
  final Map<String, String> _simpleByRoom = {};
  final Map<String, String> _roomBySimple = {};
  final Set<String> _nightSubmitted = {};
  final Set<String> _votesSubmitted = {};
  SimpleGame? _game;

  SimpleGame get game => _game!;

  @override
  String get gameId => 'cidade-dorme';

  @override
  String get title => 'Cidade Dorme';

  @override
  int get minPlayers => 4;

  @override
  int get maxPlayers => 12;

  @override
  bool get isFinished => _game?.over ?? false;

  @override
  void start(List<RoomPlayer> players) {
    _simpleByRoom.clear();
    _roomBySimple.clear();
    _nightSubmitted.clear();
    _votesSubmitted.clear();
    final names = [for (final player in players) player.name];
    _game = SimpleGame(names: names);
    for (var index = 0; index < players.length; index++) {
      final simpleId = 's$index';
      _simpleByRoom[players[index].id] = simpleId;
      _roomBySimple[simpleId] = players[index].id;
    }
  }

  @override
  Map<String, Object?> viewFor(String playerId) {
    final simpleId = _simpleByRoom[playerId];
    final current = _game;
    if (simpleId == null || current == null) {
      return {'gameId': gameId, 'phase': 'aguardando'};
    }

    final private = current.privateViewFor(simpleId);
    final public = Map<String, Object?>.from(private['public'] as Map);
    public['players'] = [
      for (final item in (public['players'] as List).whereType<Map>())
        {
          ...item.map((key, value) => MapEntry(key.toString(), value)),
          'id': _roomBySimple[item['id']],
        },
    ];
    final role = SimpleRole.values.byName(private['role'] as String);
    final phase = current.phase;
    final nightActor = current.nightActors.any((actor) => actor.id == simpleId);
    final actionTypes = <(SimpleActionType, String)>[
      if (role == SimpleRole.ladrao &&
          current.nightActors.isNotEmpty &&
          current.nightActors.first.id == simpleId)
        (SimpleActionType.attack, 'Escolher vítima'),
      if (role == SimpleRole.guardiao)
        (SimpleActionType.protect, 'Proteger participante'),
      if (role == SimpleRole.detetive)
        (SimpleActionType.investigate, 'Investigar participante'),
      if (role == SimpleRole.vidente && private['usedVision'] != true)
        (SimpleActionType.revealRole, 'Revelar um papel'),
    ];
    final nightOptions = <Map<String, Object?>>[];
    if (phase == SimplePhase.night && nightActor &&
        !_nightSubmitted.contains(playerId)) {
      for (final (type, label) in actionTypes) {
        for (final target in current.targetsFor(simpleId, type)) {
          final roomTargetId = _roomBySimple[target.id];
          if (roomTargetId == null) continue;
          nightOptions.add({
            'action': type.name,
            'label': label,
            'targetId': roomTargetId,
            'targetName': target.name,
          });
        }
      }
    }

    final ownPlayer = current.playerById(simpleId);
    final hunterCanAct = phase == SimplePhase.hunterReaction &&
        ownPlayer.role == SimpleRole.cacador && !ownPlayer.alive;
    final alivePlayers = current.players.where((player) => player.alive).toList();
    final voteTargets = [
      for (final target in alivePlayers)
        if (target.id != simpleId)
          {
            'id': _roomBySimple[target.id],
            'name': target.name,
          },
    ];
    final hunterTargets = [
      for (final target in alivePlayers)
        {
          'id': _roomBySimple[target.id],
          'name': target.name,
        },
    ];

    return {
      'gameId': gameId,
      'public': public,
      'phase': phase.name,
      'role': private['role'],
      'description': private['description'],
      'allies': [
        for (final ally in private['allies'] as List)
          if (_roomBySimple[ally] != null) _roomBySimple[ally],
      ],
      'inbox': private['inbox'],
      'nightActor': nightActor,
      'nightSubmitted': _nightSubmitted.contains(playerId),
      'nightSubmittedCount': _nightSubmitted.length,
      'nightActorCount': current.nightActors.length,
      'nightOptions': nightOptions,
      'canStartVoting': phase == SimplePhase.day && ownPlayer.alive,
      'canVote': phase == SimplePhase.voting &&
          ownPlayer.alive && !_votesSubmitted.contains(playerId),
      'hasVoted': _votesSubmitted.contains(playerId),
      'voteSubmittedCount': _votesSubmitted.length,
      'voteEligibleCount': alivePlayers.length,
      'voteTargets': voteTargets,
      'hunterCanAct': hunterCanAct,
      'hunterTargets': hunterTargets,
      'lastNightMessage': current.lastNightResult?.message,
      'lastVoteTie': current.lastVoteResult?.tie,
      'lastVoteExpelled': current.lastVoteResult?.expelledPlayerId == null
          ? null
          : _roomBySimple[current.lastVoteResult!.expelledPlayerId!],
    };
  }

  @override
  String? handleAction(String playerId, Map<String, Object?> action) {
    final simpleId = _simpleByRoom[playerId];
    final current = _game;
    if (simpleId == null || current == null) {
      return 'Você não está nesta partida.';
    }

    switch (action['kind']) {
      case 'acao_noite':
        final type = switch (action['action']) {
          'attack' => SimpleActionType.attack,
          'protect' => SimpleActionType.protect,
          'investigate' => SimpleActionType.investigate,
          'revealRole' => SimpleActionType.revealRole,
          _ => null,
        };
        final targetRoomId = action['targetId'] as String?;
        final targetId = targetRoomId == null ? null : _simpleByRoom[targetRoomId];
        if (type == null || targetId == null) {
          return 'Escolha uma ação e um participante válidos.';
        }
        final error = current.submitNightAction(
          simpleId,
          SimpleNightAction(type, targetId),
        );
        if (error != null) return error;
        _nightSubmitted.add(playerId);
        if (current.resolveNight() != null) _nightSubmitted.clear();
        return null;

      case 'iniciar_votacao':
        if (!current.playerById(simpleId).alive) {
          return 'Participantes eliminados não podem abrir a votação.';
        }
        if (!current.startVoting()) return 'A discussão ainda não pode terminar.';
        _votesSubmitted.clear();
        return null;

      case 'voto':
        final targetRoomId = action['targetId'] as String?;
        final targetId = targetRoomId == null
            ? null
            : _simpleByRoom[targetRoomId];
        if (targetRoomId != null && targetId == null) {
          return 'Participante escolhido não existe.';
        }
        final error = current.submitVote(simpleId, targetId);
        if (error != null) return error;
        _votesSubmitted.add(playerId);
        if (current.resolveVote() != null) _votesSubmitted.clear();
        return null;

      case 'tiro_cacador':
        final targetRoomId = action['targetId'] as String?;
        final targetId = targetRoomId == null
            ? null
            : _simpleByRoom[targetRoomId];
        if (targetRoomId != null && targetId == null) {
          return 'Participante escolhido não existe.';
        }
        return current.submitHunterShot(simpleId, targetId);

      default:
        return 'Ação desconhecida.';
    }
  }
}
