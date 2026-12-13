/// Interface do modo simples: partidas rápidas, em um único celular.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/simple_engine.dart';
import 'theme.dart';

enum _SimpleScreen {
  setup,
  revealPass,
  reveal,
  nightPass,
  nightAction,
  morning,
  day,
  votePass,
  vote,
  voteResult,
  hunterReaction,
  ended,
}

class SimpleModeScreen extends StatefulWidget {
  const SimpleModeScreen({super.key});

  @override
  State<SimpleModeScreen> createState() => _SimpleModeScreenState();
}

class _SimpleModeScreenState extends State<SimpleModeScreen> {
  final List<TextEditingController> _nameControllers = [
    for (var i = 0; i < 4; i++) TextEditingController(),
  ];

  SimpleGame? _game;
  _SimpleScreen _screen = _SimpleScreen.setup;
  int _revealIndex = 0;
  int _actorIndex = 0;
  int _voterIndex = 0;
  List<SimplePlayer> _actors = [];
  List<SimplePlayer> _voters = [];
  String? _hunterId;
  bool _hunterReturnsToMorning = true;
  SimpleVoteResult? _voteResult;

  SimpleGame get game => _game!;

  @override
  void dispose() {
    for (final controller in _nameControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _buzz() => HapticFeedback.selectionClick();

  void _start() {
    final names = _nameControllers
        .map((controller) => controller.text.trim())
        .where((name) => name.isNotEmpty)
        .toList();
    try {
      final next = SimpleGame(names: names);
      setState(() {
        _game = next;
        _revealIndex = 0;
        _screen = _SimpleScreen.revealPass;
      });
      _buzz();
    } on ArgumentError catch (error) {
      _notice(error.message?.toString() ?? 'Confira os nomes dos participantes.');
    }
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: MansaoColors.deepRed,
      ),
    );
  }

  void _nextReveal() {
    if (_screen == _SimpleScreen.revealPass) {
      setState(() => _screen = _SimpleScreen.reveal);
      return;
    }
    if (_revealIndex + 1 < game.players.length) {
      setState(() {
        _revealIndex++;
        _screen = _SimpleScreen.revealPass;
      });
    } else {
      _beginNight();
    }
  }

  void _beginNight() {
    if (game.over) {
      setState(() => _screen = _SimpleScreen.ended);
      return;
    }
    setState(() {
      _actors = game.nightActors;
      _actorIndex = 0;
      _screen = _SimpleScreen.nightPass;
    });
  }

  SimplePlayer get _currentActor => _actors[_actorIndex];

  SimpleActionType get _currentAction => switch (_currentActor.role) {
        SimpleRole.ladrao => SimpleActionType.attack,
        SimpleRole.guardiao => SimpleActionType.protect,
        SimpleRole.detetive => SimpleActionType.investigate,
        SimpleRole.vidente => SimpleActionType.revealRole,
        SimpleRole.cacador || SimpleRole.cidadao =>
          throw StateError('Papel sem turno noturno.'),
      };

  List<SimplePlayer> get _currentTargets =>
      game.targetsFor(_currentActor.id, _currentAction);

  String get _actionTitle => switch (_currentActor.role) {
        SimpleRole.ladrao => 'Escolham uma vítima',
        SimpleRole.guardiao => 'Quem você vai proteger?',
        SimpleRole.detetive => 'Quem você vai investigar?',
        SimpleRole.vidente => 'De quem deseja revelar o papel?',
        SimpleRole.cacador || SimpleRole.cidadao => 'Ação indisponível',
      };

  String get _actionDescription => switch (_currentActor.role) {
        SimpleRole.ladrao =>
          'Os ladrões escolhem em conjunto uma pessoa que não pertence ao grupo.',
        SimpleRole.guardiao =>
          'Escolha alguém para proteger. Você não pode repetir a proteção da noite anterior.',
        SimpleRole.detetive =>
          'A resposta será privada: você saberá se a pessoa pertence ao grupo dos ladrões.',
        SimpleRole.vidente =>
          'Uma única vez na partida, você descobre o papel exato de uma pessoa.',
        SimpleRole.cacador || SimpleRole.cidadao => '',
      };

  void _submitNightChoice(SimplePlayer target) {
    final error = game.submitNightAction(
      _currentActor.id,
      SimpleNightAction(_currentAction, target.id),
    );
    if (error != null) {
      _notice(error);
      return;
    }
    _advanceNightActor();
  }

  void _advanceNightActor() {
    if (_actorIndex + 1 < _actors.length) {
      setState(() {
        _actorIndex++;
        _screen = _SimpleScreen.nightPass;
      });
      return;
    }
    final result = game.resolveNight();
    if (result == null) {
      _notice('Ainda falta uma decisão da noite.');
      return;
    }
    if (game.over) {
      setState(() => _screen = _SimpleScreen.ended);
    } else if (game.phase == SimplePhase.hunterReaction) {
      _hunterId = result.killedPlayerId;
      _hunterReturnsToMorning = true;
      setState(() => _screen = _SimpleScreen.hunterReaction);
    } else {
      setState(() => _screen = _SimpleScreen.morning);
    }
  }

  void _beginVoting() {
    if (!game.startVoting()) return;
    setState(() {
      _voters = game.players.where((player) => player.alive).toList();
      _voterIndex = 0;
      _screen = _SimpleScreen.votePass;
    });
  }

  void _submitVote(String? targetId) {
    final voter = _voters[_voterIndex];
    final error = game.submitVote(voter.id, targetId);
    if (error != null) {
      _notice(error);
      return;
    }
    if (_voterIndex + 1 < _voters.length) {
      setState(() {
        _voterIndex++;
        _screen = _SimpleScreen.votePass;
      });
      return;
    }
    _voteResult = game.resolveVote();
    if (_voteResult == null) {
      _notice('A votação ainda não foi concluída.');
      return;
    }
    if (game.phase == SimplePhase.hunterReaction) {
      final hunter = game.players.firstWhere(
        (player) => !player.alive && player.role == SimpleRole.cacador,
      );
      _hunterId = hunter.id;
      _hunterReturnsToMorning = false;
      setState(() => _screen = _SimpleScreen.hunterReaction);
    } else {
      setState(() {
        _screen = game.over
            ? _SimpleScreen.ended
            : _SimpleScreen.voteResult;
      });
    }
  }

  void _submitHunterShot(String? targetId) {
    final hunterId = _hunterId;
    if (hunterId == null) return;
    final error = game.submitHunterShot(hunterId, targetId);
    if (error != null) {
      _notice(error);
      return;
    }
    if (game.over) {
      setState(() => _screen = _SimpleScreen.ended);
    } else if (_hunterReturnsToMorning) {
      setState(() => _screen = _SimpleScreen.morning);
    } else {
      setState(() => _screen = _SimpleScreen.voteResult);
    }
  }

  Widget _page({
    required List<Widget> children,
    Widget? bottom,
    bool cover = false,
  }) {
    return Stack(
      fit: StackFit.expand,
      children: [
        MansaoBackground(
          cover: cover,
          child: const SizedBox.expand(),
        ),
        ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            88,
            20,
            bottom == null ? 32 : 150,
          ),
          children: children,
        ),
        Align(
          alignment: Alignment.topCenter,
          child: FloatingTopBar(
            leading: const GlassPill(
              icon: Icons.nights_stay,
              label: 'Cidade Dorme',
              accent: true,
            ),
            trailing: _game == null
                ? const GlassPill(label: '4–12 pessoas')
                : GlassPill(
                    icon: Icons.dark_mode,
                    label: 'Noite ${game.night}',
                  ),
          ),
        ),
        if (bottom != null)
          Align(
            alignment: Alignment.bottomCenter,
            child: FloatingActionBar(child: bottom),
          ),
      ],
    );
  }

  Widget _gap([double height = 16]) => SizedBox(height: height);

  Widget _setupScreen() {
    final filled = _nameControllers.where((c) => c.text.trim().isNotEmpty).length;
    return _page(
      cover: true,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: filled >= 4 ? 'Distribuir papéis' : 'Adicione mais participantes',
            icon: Icons.auto_awesome,
            onPressed: filled >= 4 ? _start : null,
          ),
          _gap(8),
          GhostButton(
            label: 'Voltar ao início',
            icon: Icons.arrow_back,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      children: [
        _gap(38),
        const TitleText('A CIDADE ADORMECE', size: 29),
        _gap(10),
        const BodyText(
          'Uma partida rápida de blefe, alianças e dedução. Cada pessoa recebe um papel secreto; à noite, alguns agem. De dia, todos discutem e votam.',
          size: 15,
        ),
        _gap(22),
        const SectionLabel('Quem vai jogar?', icon: Icons.groups),
        _gap(10),
        for (var i = 0; i < _nameControllers.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameControllers[i],
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(
                      fontFamily: 'serif',
                      color: MansaoColors.ivory,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Participante ${i + 1}',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (_nameControllers.length > 4)
                  IconButton(
                    onPressed: () => setState(
                      () => _nameControllers.removeAt(i).dispose(),
                    ),
                    icon: const Icon(
                      Icons.remove_circle_outline,
                      color: MansaoColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        if (_nameControllers.length < 12)
          GhostButton(
            label: 'Adicionar participante',
            icon: Icons.person_add_alt_1,
            onPressed: () => setState(
              () => _nameControllers.add(TextEditingController()),
            ),
          ),
        _gap(20),
        const GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionLabel('Papéis desta versão', icon: Icons.theater_comedy),
              SizedBox(height: 10),
              BodyText(
                'Ladrões · Detetive · Guardião · Vidente · Caçador · Cidadãos',
                align: TextAlign.left,
                size: 14,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _revealPassScreen() {
    final player = game.players[_revealIndex];
    return _page(
      bottom: PrimaryButton(
        label: 'Ver meu papel secreto',
        icon: Icons.visibility,
        onPressed: () => setState(() => _screen = _SimpleScreen.reveal),
      ),
      children: [
        _gap(64),
        const TitleText('PASSE O CELULAR', size: 29),
        _gap(12),
        const BodyText('Somente esta pessoa deve olhar para a tela.'),
        _gap(26),
        GlassCard(
          child: Column(
            children: [
              const Icon(Icons.person_pin, size: 38, color: MansaoColors.goldLight),
              _gap(10),
              TitleText(player.name, size: 26),
              _gap(8),
              const BodyText('Sua identidade será revelada na próxima tela.', size: 14),
            ],
          ),
        ),
      ],
    );
  }

  Widget _revealScreen() {
    final player = game.players[_revealIndex];
    final private = game.privateViewFor(player.id);
    final allies = (private['allies'] as List).cast<String>();
    return _page(
      bottom: PrimaryButton(
        label: _revealIndex + 1 < game.players.length
            ? 'Esconder e passar o celular'
            : 'Todos conhecem seus papéis',
        icon: Icons.lock,
        onPressed: _nextReveal,
      ),
      children: [
        _gap(32),
        const TitleText('SEU PAPEL', size: 28),
        _gap(18),
        GlassCard(
          tint: player.role.isThief ? MansaoColors.deepRed : null,
          child: Column(
            children: [
              Icon(
                switch (player.role) {
                  SimpleRole.ladrao => Icons.masks,
                  SimpleRole.detetive => Icons.search,
                  SimpleRole.guardiao => Icons.shield,
                  SimpleRole.vidente => Icons.visibility,
                  SimpleRole.cacador => Icons.gps_fixed,
                  SimpleRole.cidadao => Icons.person,
                },
                size: 42,
                color: MansaoColors.goldLight,
              ),
              _gap(12),
              TitleText(player.role.label.toUpperCase(), size: 27),
              _gap(12),
              BodyText(player.role.description, size: 15),
              if (player.role.isThief) ...[
                _gap(16),
                const SectionLabel('Seus aliados', icon: Icons.group),
                _gap(8),
                BodyText(
                  allies.map(game.playerById).map((ally) => ally.name).join(' · '),
                  size: 15,
                ),
              ],
            ],
          ),
        ),
        _gap(14),
        BodyText(
          'Participante ${_revealIndex + 1} de ${game.players.length}',
          muted: true,
          size: 13,
        ),
      ],
    );
  }

  Widget _nightPassScreen() {
    final actor = _currentActor;
    final collective = actor.role.isThief;
    final name = collective ? 'Os ladrões' : actor.name;
    final description = collective
        ? 'Todos os ladrões podem abrir os olhos e escolher uma vítima em conjunto.'
        : 'Apenas esta pessoa deve olhar para a tela e realizar sua ação.';
    return _page(
      bottom: PrimaryButton(
        label: 'Acordar',
        icon: Icons.visibility,
        onPressed: () => setState(() => _screen = _SimpleScreen.nightAction),
      ),
      children: [
        _gap(65),
        TitleText('NOITE ${game.night}', size: 26),
        _gap(20),
        GlassCard(
          child: Column(
            children: [
              Icon(
                collective ? Icons.masks : Icons.nightlight_round,
                size: 44,
                color: MansaoColors.goldLight,
              ),
              _gap(12),
              TitleText(name, size: 28),
              _gap(12),
              BodyText(description),
            ],
          ),
        ),
      ],
    );
  }

  Widget _nightActionScreen() {
    final actor = _currentActor;
    final targets = _currentTargets;
    return _page(
      children: [
        _gap(24),
        TitleText(_actionTitle, size: 28),
        _gap(8),
        BodyText(_actionDescription, size: 14),
        _gap(20),
        if (actor.role.isThief)
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('O grupo dos ladrões', icon: Icons.masks),
                _gap(8),
                BodyText(
                  game.players
                      .where((player) => player.alive && player.role.isThief)
                      .map((player) => player.name)
                      .join(' · '),
                  align: TextAlign.left,
                  size: 14,
                ),
              ],
            ),
          ),
        for (final target in targets)
          OptionTile(
            title: target.name,
            subtitle: 'Escolher esta pessoa',
            icon: Icons.person_outline,
            onTap: () => _submitNightChoice(target),
          ),
        if (targets.isEmpty)
          const BodyText('Não há alvos válidos para esta ação.', muted: true),
      ],
    );
  }

  Widget _morningScreen() {
    final result = game.lastNightResult;
    final latest = game.publicLog.isEmpty ? '' : game.publicLog.last;
    return _page(
      bottom: PrimaryButton(
        label: 'Começar a discussão',
        icon: Icons.forum,
        onPressed: () => setState(() => _screen = _SimpleScreen.day),
      ),
      children: [
        _gap(34),
        const TitleText('O DIA AMANHECE', size: 29),
        _gap(14),
        GlassCard(
          child: Column(
            children: [
              Icon(
                result?.protected == true ? Icons.shield : Icons.wb_sunny,
                size: 42,
                color: MansaoColors.goldLight,
              ),
              _gap(12),
              BodyText(result?.message ?? latest, size: 16),
            ],
          ),
        ),
        _gap(18),
        const SectionLabel('Quem permanece na partida', icon: Icons.groups),
        _gap(10),
        for (final player in game.players)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: GlassPill(
              icon: player.alive ? Icons.person : Icons.person_off,
              label: player.alive
                  ? player.name
                  : '${player.name} · ${player.role.label}',
            ),
          ),
      ],
    );
  }

  Widget _dayScreen() {
    return _page(
      bottom: PrimaryButton(
        label: 'Iniciar votação',
        icon: Icons.how_to_vote,
        onPressed: _beginVoting,
      ),
      children: [
        _gap(48),
        const TitleText('A DISCUSSÃO', size: 29),
        _gap(14),
        const BodyText(
          'Conversem, comparem as informações que receberam e decidam em quem não confiam. Os papéis dos participantes vivos continuam secretos.',
          size: 16,
        ),
        _gap(20),
        const GlassCard(
          child: Column(
            children: [
              SectionLabel('Objetivo do dia', icon: Icons.gavel),
              SizedBox(height: 9),
              BodyText(
                'Encontrem os ladrões e eliminem-nos pela votação. Cada pessoa viva tem um voto.',
                align: TextAlign.left,
                size: 15,
              ),
            ],
          ),
        ),
        _gap(16),
        const SectionLabel('Participantes vivos', icon: Icons.groups),
        _gap(8),
        for (final player in game.players.where((player) => player.alive))
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: GlassPill(icon: Icons.person, label: player.name),
          ),
      ],
    );
  }

  Widget _votePassScreen() {
    final voter = _voters[_voterIndex];
    return _page(
      bottom: PrimaryButton(
        label: 'Votar em segredo',
        icon: Icons.lock,
        onPressed: () => setState(() => _screen = _SimpleScreen.vote),
      ),
      children: [
        _gap(60),
        const TitleText('PASSE PARA VOTAR', size: 28),
        _gap(20),
        GlassCard(
          child: Column(
            children: [
              const Icon(Icons.how_to_vote, size: 40, color: MansaoColors.goldLight),
              _gap(10),
              TitleText(voter.name, size: 27),
              _gap(8),
              const BodyText('Escolha uma pessoa ou abstenha-se. O voto é secreto.'),
              _gap(10),
              BodyText(
                'Voto ${_voterIndex + 1} de ${_voters.length}',
                muted: true,
                size: 13,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _voteScreen() {
    final voter = _voters[_voterIndex];
    final targets = game.players.where(
      (player) => player.alive && player.id != voter.id,
    );
    return _page(
      children: [
        _gap(18),
        TitleText('${voter.name}, escolha um suspeito', size: 25),
        _gap(8),
        const BodyText('Uma pessoa por voto. A pessoa mais votada é eliminada; empate não elimina ninguém.', size: 14),
        _gap(18),
        for (final target in targets)
          OptionTile(
            title: target.name,
            subtitle: 'Votar para eliminar',
            icon: Icons.person_remove_alt_1,
            onTap: () => _submitVote(target.id),
          ),
        _gap(8),
        GhostButton(
          label: 'Abster-se',
          icon: Icons.do_not_disturb_on,
          onPressed: () => _submitVote(null),
        ),
      ],
    );
  }

  Widget _voteResultScreen() {
    final result = _voteResult;
    final expelled = result?.expelledPlayerId == null
        ? null
        : game.playerById(result!.expelledPlayerId!);
    return _page(
      bottom: PrimaryButton(
        label: 'A próxima noite começa',
        icon: Icons.nightlight_round,
        onPressed: _beginNight,
      ),
      children: [
        _gap(38),
        const TitleText('RESULTADO DA VOTAÇÃO', size: 27),
        _gap(16),
        GlassCard(
          child: Column(
            children: [
              Icon(
                expelled == null ? Icons.how_to_vote : Icons.person_off,
                size: 42,
                color: MansaoColors.goldLight,
              ),
              _gap(10),
              TitleText(
                expelled == null ? 'Ninguém foi eliminado' : expelled.name,
                size: 25,
              ),
              _gap(8),
              BodyText(
                expelled == null
                    ? result?.counts.isEmpty == true
                        ? 'Ninguém votou. A cidade terá outra noite.'
                        : 'Houve empate no primeiro lugar. Ninguém foi eliminado.'
                    : 'Papel revelado: ${expelled.role.label}.',
                size: 15,
              ),
            ],
          ),
        ),
        _gap(18),
        const SectionLabel('Contagem de votos', icon: Icons.poll),
        _gap(8),
        for (final entry in result?.counts.entries ?? const <MapEntry<String, int>>[])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassPill(
              label: '${game.playerById(entry.key).name}: ${entry.value}',
            ),
          ),
        if (game.over) ...[
          _gap(18),
          BodyText(game.endReason, size: 15),
        ],
      ],
    );
  }

  Widget _hunterReactionScreen() {
    final hunter = game.playerById(_hunterId!);
    final targets = game.players.where((player) => player.alive);
    return _page(
      children: [
        _gap(30),
        const TitleText('ÚLTIMO ATO', size: 29),
        _gap(16),
        GlassCard(
          child: Column(
            children: [
              const Icon(Icons.gps_fixed, size: 44, color: MansaoColors.goldLight),
              _gap(10),
              TitleText(hunter.name, size: 25),
              _gap(8),
              const BodyText(
                'O Caçador foi eliminado, mas ainda pode levar uma pessoa consigo.',
              ),
            ],
          ),
        ),
        _gap(18),
        for (final target in targets)
          OptionTile(
            title: target.name,
            subtitle: 'Escolher como último alvo',
            icon: Icons.gps_fixed,
            onTap: () => _submitHunterShot(target.id),
          ),
        GhostButton(
          label: 'Não levar ninguém',
          icon: Icons.close,
          onPressed: () => _submitHunterShot(null),
        ),
      ],
    );
  }

  Widget _endedScreen() {
    final guestsWon = game.winner == SimpleWinner.guests;
    return _page(
      cover: true,
      bottom: PrimaryButton(
        label: 'Voltar ao início',
        icon: Icons.home,
        onPressed: () => Navigator.of(context).pop(),
      ),
      children: [
        _gap(62),
        Icon(
          guestsWon ? Icons.shield : Icons.masks,
          size: 58,
          color: MansaoColors.goldLight,
        ),
        _gap(16),
        TitleText(
          guestsWon ? 'A CIDADE ESTÁ SALVA' : 'OS LADRÕES VENCERAM',
          size: 27,
        ),
        _gap(16),
        GlassCard(
          child: Column(
            children: [
              BodyText(game.endReason, size: 16),
              _gap(16),
              const SectionLabel('Papéis revelados', icon: Icons.theater_comedy),
              _gap(10),
              for (final player in game.players)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          player.name,
                          style: const TextStyle(color: MansaoColors.ivory),
                        ),
                      ),
                      Text(
                        player.role.label,
                        style: const TextStyle(color: MansaoColors.goldLight),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_screen) {
      _SimpleScreen.setup => _setupScreen(),
      _SimpleScreen.revealPass => _revealPassScreen(),
      _SimpleScreen.reveal => _revealScreen(),
      _SimpleScreen.nightPass => _nightPassScreen(),
      _SimpleScreen.nightAction => _nightActionScreen(),
      _SimpleScreen.morning => _morningScreen(),
      _SimpleScreen.day => _dayScreen(),
      _SimpleScreen.votePass => _votePassScreen(),
      _SimpleScreen.vote => _voteScreen(),
      _SimpleScreen.voteResult => _voteResultScreen(),
      _SimpleScreen.hunterReaction => _hunterReactionScreen(),
      _SimpleScreen.ended => _endedScreen(),
    };
    return Scaffold(
      backgroundColor: MansaoColors.background,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        child: KeyedSubtree(
          key: ValueKey(_screen),
          child: page,
        ),
      ),
    );
  }
}
