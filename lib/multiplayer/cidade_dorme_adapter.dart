/// Cidade Dorme no modo multiplayer: cada participante recebe seu papel
/// e suas ações privadas no próprio celular. O anfitrião só coordena fases.
library;

import 'dart:async';

import '../game/simple_engine.dart';
import 'room.dart';

class CidadeDormeAdapter extends GameAdapter {
  final Map<String, String> _simpleByRoom = {};
  final Map<String, String> _roomBySimple = {};
  final Set<String> _nightSubmitted = {};
  final Set<String> _votesSubmitted = {};
  SimpleGame? _game;

  /// Prazos por fase: quem desconecta não trava a partida para sempre.
  /// Ao vencer o prazo, quem não agiu passa a noite / se abstém.
  static const nightSeconds = 120;
  static const votingSeconds = 90;
  static const hunterSeconds = 60;
  Timer? _timer;
  SimplePhase? _timedPhase;
  DateTime? _deadline;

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
    _timer?.cancel();
    _timedPhase = null;
    _deadline = null;
    _game = SimpleGame(names: names);
    for (var index = 0; index < players.length; index++) {
      final simpleId = 's$index';
      _simpleByRoom[players[index].id] = simpleId;
      _roomBySimple[simpleId] = players[index].id;
    }
    _syncTimer();
  }

  int? get _phaseSeconds => switch (_game?.phase) {
    SimplePhase.night => nightSeconds,
    SimplePhase.voting => votingSeconds,
    SimplePhase.hunterReaction => hunterSeconds,
    _ => null,
  };

  /// Liga o relógio da fase atual (só com o servidor conectado, como nos
  /// outros adaptadores) e avisa a sala a cada segundo para o cronômetro.
  void _syncTimer() {
    final seconds = _phaseSeconds;
    if (seconds == null || _game == null || _game!.over) {
      _timer?.cancel();
      _timer = null;
      _timedPhase = null;
      _deadline = null;
      return;
    }
    if (_timedPhase != _game!.phase || _deadline == null) {
      _timedPhase = _game!.phase;
      _deadline = DateTime.now().add(Duration(seconds: seconds));
      _timer?.cancel();
      _timer = null;
    }
    if (onStateChanged == null || _timer != null) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_deadline != null && DateTime.now().isAfter(_deadline!)) {
        _expirePhase();
      }
      onStateChanged?.call();
    });
  }

  /// Prazo vencido: completa as decisões que faltam com "passar/abster-se".
  void _expirePhase() {
    final current = _game;
    if (current == null || current.over) return;
    switch (current.phase) {
      case SimplePhase.night:
        for (final actor in current.nightActors) {
          current.submitNightAction(
            actor.id,
            const SimpleNightAction(SimpleActionType.pass, ''),
          );
        }
        if (current.resolveNight() != null) _nightSubmitted.clear();
      case SimplePhase.voting:
        for (final player in current.players.where((p) => p.alive)) {
          current.submitVote(player.id, null);
        }
        if (current.resolveVote() != null) _votesSubmitted.clear();
      case SimplePhase.hunterReaction:
        final hunter = current.players.where(
          (p) => !p.alive && p.role == SimpleRole.cacador,
        );
        if (hunter.isNotEmpty) current.submitHunterShot(hunter.first.id, null);
      case SimplePhase.day || SimplePhase.ended:
        break;
    }
    _timedPhase = null;
    _deadline = null;
    _syncTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    onStateChanged = null;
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
    if (phase == SimplePhase.night &&
        nightActor &&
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
    final hunterCanAct =
        phase == SimplePhase.hunterReaction &&
        ownPlayer.role == SimpleRole.cacador &&
        !ownPlayer.alive;
    final alivePlayers = current.players
        .where((player) => player.alive)
        .toList();
    final voteTargets = [
      for (final target in alivePlayers)
        if (target.id != simpleId)
          {'id': _roomBySimple[target.id], 'name': target.name},
    ];
    final hunterTargets = [
      for (final target in alivePlayers)
        {'id': _roomBySimple[target.id], 'name': target.name},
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
      'canVote':
          phase == SimplePhase.voting &&
          ownPlayer.alive &&
          !_votesSubmitted.contains(playerId),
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
      'lastVoteCounts': [
        for (final entry
            in (current.lastVoteResult?.counts.entries ??
                    const <MapEntry<String, int>>[])
                .toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
          {'name': current.playerById(entry.key).name, 'votes': entry.value},
      ],
      'lastVoteAbstentions': current.lastVoteResult?.abstentions,
      'requiredVotesToExpel': current.requiredVotesToExpel,
      'firstNightPeaceful': current.firstNightPeaceful,
      'canPassNight':
          phase == SimplePhase.night &&
          nightActor &&
          !_nightSubmitted.contains(playerId),
      'passNightLabel': role == SimpleRole.vidente
          ? 'Guardar a visão para outra noite'
          : role == SimpleRole.ladrao
          ? 'Não atacar nesta noite'
          : 'Não agir nesta noite',
      // Ladrão que não é o representante: o aliado registra a vítima.
      'thiefWaitingAlly':
          phase == SimplePhase.night &&
          role == SimpleRole.ladrao &&
          ownPlayer.alive &&
          !nightActor &&
          !current.firstNightPeaceful,
      'alive': ownPlayer.alive,
      'lastEvent': current.publicLog.isEmpty ? null : current.publicLog.last,
      'secondsLeft': _deadline
          ?.difference(DateTime.now())
          .inSeconds
          .clamp(0, 9999),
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
      case 'passar_noite':
        final error = current.submitNightAction(
          simpleId,
          const SimpleNightAction(SimpleActionType.pass, ''),
        );
        if (error != null) return error;
        _nightSubmitted.add(playerId);
        if (current.resolveNight() != null) _nightSubmitted.clear();
        _syncTimer();
        return null;

      case 'acao_noite':
        final type = switch (action['action']) {
          'attack' => SimpleActionType.attack,
          'protect' => SimpleActionType.protect,
          'investigate' => SimpleActionType.investigate,
          'revealRole' => SimpleActionType.revealRole,
          _ => null,
        };
        final targetRoomId = action['targetId'] as String?;
        final targetId = targetRoomId == null
            ? null
            : _simpleByRoom[targetRoomId];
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
        _syncTimer();
        return null;

      case 'iniciar_votacao':
        if (!current.playerById(simpleId).alive) {
          return 'Participantes eliminados não podem abrir a votação.';
        }
        if (!current.startVoting()) {
          return 'A discussão ainda não pode terminar.';
        }
        _votesSubmitted.clear();
        _syncTimer();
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
        _syncTimer();
        return null;

      case 'tiro_cacador':
        final targetRoomId = action['targetId'] as String?;
        final targetId = targetRoomId == null
            ? null
            : _simpleByRoom[targetRoomId];
        if (targetRoomId != null && targetId == null) {
          return 'Participante escolhido não existe.';
        }
        final hunterError = current.submitHunterShot(simpleId, targetId);
        if (hunterError == null) _syncTimer();
        return hunterError;

      default:
        return 'Ação desconhecida.';
    }
  }
}
