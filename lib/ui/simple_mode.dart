/// Interface do modo simples: partidas rápidas, em um único celular.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/simple_engine.dart';

abstract final class CidadeColors {
  static const background = Color(0xFF160A14);
  static const backgroundLight = Color(0xFF3A0E1C);
  static const surface = Color(0xFF2A1020);
  static const surfaceLight = Color(0xFF3D1A2A);
  static const paper = Color(0xFFF3E5C8);
  static const muted = Color(0xFFCBB59A);
  static const moon = Color(0xFFD9A441);
  static const blue = Color(0xFFF2C879);
  static const coral = Color(0xFFE05260);
  static const mint = Color(0xFFF2C879);
  static const border = Color(0x55FFFFFF);
}

ThemeData cidadeTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: CidadeColors.background,
    colorScheme: base.colorScheme.copyWith(
      primary: CidadeColors.moon,
      secondary: CidadeColors.blue,
      surface: CidadeColors.surface,
      onSurface: CidadeColors.paper,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CidadeColors.surface.withValues(alpha: 0.92),
      hintStyle: const TextStyle(color: CidadeColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: CidadeColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: CidadeColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: CidadeColors.moon, width: 1.6),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: CidadeColors.surfaceLight,
      contentTextStyle: const TextStyle(color: CidadeColors.paper),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}

class CidadeBackground extends StatelessWidget {
  const CidadeBackground({super.key, required this.child, this.cover = false});
  final Widget child;
  final bool cover;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                CidadeColors.backgroundLight,
                CidadeColors.background,
                const Color(0xFF0D050B),
              ],
            ),
          ),
        ),
        Positioned(
          top: cover ? -90 : -130,
          right: cover ? -50 : -100,
          child: Container(
            width: 290,
            height: 290,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  CidadeColors.moon.withValues(alpha: cover ? 0.2 : 0.12),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: CustomPaint(painter: _CidadeStarsPainter()),
        ),
        child,
      ],
    );
  }
}

class _CidadeStarsPainter extends CustomPainter {
  const _CidadeStarsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = CidadeColors.paper.withValues(alpha: 0.28);
    const stars = [
      Offset(0.10, 0.12),
      Offset(0.23, 0.22),
      Offset(0.40, 0.09),
      Offset(0.68, 0.16),
      Offset(0.86, 0.28),
      Offset(0.17, 0.49),
      Offset(0.78, 0.53),
      Offset(0.55, 0.41),
      Offset(0.91, 0.69),
      Offset(0.28, 0.78),
      Offset(0.62, 0.86),
      Offset(0.08, 0.91),
    ];
    for (var i = 0; i < stars.length; i++) {
      canvas.drawCircle(
        Offset(stars[i].dx * size.width, stars[i].dy * size.height),
        i % 3 == 0 ? 1.8 : 1.1,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CidadePanel extends StatelessWidget {
  const CidadePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(19),
    this.radius = 23,
    this.tint,
    this.borderAlpha = 0.35,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color? tint;
  final double borderAlpha;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: (tint ?? CidadeColors.surface).withValues(alpha: 0.9),
        borderRadius: borderRadius,
        border: Border.all(
          color: CidadeColors.paper.withValues(alpha: borderAlpha),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: child,
    );
  }
}

class CidadePill extends StatelessWidget {
  const CidadePill({
    super.key,
    required this.label,
    this.icon,
    this.accent = false,
  });

  final String label;
  final IconData? icon;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ? CidadeColors.moon : CidadeColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: (accent ? CidadeColors.moon : CidadeColors.surface).withValues(
          alpha: accent ? 0.14 : 0.88,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class CidadePrimaryButton extends StatelessWidget {
  const CidadePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.45 : 1,
      child: Material(
        color: CidadeColors.moon,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: CidadeColors.background, size: 19),
                  const SizedBox(width: 9),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: CidadeColors.background,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CidadeSecondaryButton extends StatelessWidget {
  const CidadeSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CidadeColors.surfaceLight.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 53,
          padding: const EdgeInsets.symmetric(horizontal: 17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: CidadeColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: CidadeColors.paper, size: 17),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: const TextStyle(
                  color: CidadeColors.paper,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CidadeOptionTile extends StatelessWidget {
  const CidadeOptionTile({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: CidadeColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: CidadeColors.border),
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, color: CidadeColors.blue, size: 21),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: CidadeColors.paper,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            color: CidadeColors.muted,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: CidadeColors.moon),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CidadeTitle extends StatelessWidget {
  const CidadeTitle(this.text, {super.key, this.size = 29});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      color: CidadeColors.moon,
      fontSize: size,
      fontWeight: FontWeight.w900,
      letterSpacing: 0.5,
      height: 1.1,
    ),
  );
}

class CidadeText extends StatelessWidget {
  const CidadeText(
    this.text, {
    super.key,
    this.size = 15,
    this.muted = false,
    this.align = TextAlign.center,
  });

  final String text;
  final double size;
  final bool muted;
  final TextAlign align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: TextStyle(
      color: muted ? CidadeColors.muted : CidadeColors.paper,
      fontSize: size,
      height: 1.45,
    ),
  );
}

class CidadeSectionLabel extends StatelessWidget {
  const CidadeSectionLabel(this.text, {super.key, this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 17, color: CidadeColors.moon),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: CidadeColors.moon,
              fontSize: 14,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }
}

enum _SimpleScreen {
  setup,
  revealPass,
  reveal,
  nightPass,
  nightAction,
  nightResult,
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
  String? _pendingKey;
  String _nightResultMessage = '';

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
      _notice(
        error.message?.toString() ?? 'Confira os nomes dos participantes.',
      );
    }
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: CidadeColors.surfaceLight,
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
    SimpleRole.cacador ||
    SimpleRole.cidadao => throw StateError('Papel sem turno noturno.'),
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
    SimpleRole.guardiao => 'Escolha alguém para proteger. Você não pode repetir a proteção da noite anterior.',
    SimpleRole.detetive => 'A resposta será privada: você saberá se a pessoa pertence ao grupo dos ladrões.',
    SimpleRole.vidente =>
      'Uma única vez na partida, você descobre o papel exato de uma pessoa.',
    SimpleRole.cacador || SimpleRole.cidadao => '',
  };

  void _restartSamePeople() {
    setState(() {
      _game = SimpleGame(
        names: [for (final player in game.players) player.name],
      );
      _revealIndex = 0;
      _pendingKey = null;
      _screen = _SimpleScreen.revealPass;
    });
    _buzz();
  }

  void _submitNightChoice(SimplePlayer? target) {
    final actor = _currentActor;
    final error = game.submitNightAction(
      actor.id,
      target == null
          ? const SimpleNightAction(SimpleActionType.pass, '')
          : SimpleNightAction(_currentAction, target.id),
    );
    if (error != null) {
      _notice(error);
      return;
    }
    // Resultado reservado: sem esta tela o Detetive e a Vidente nunca
    // saberiam o que descobriram no modo de um celular só.
    _nightResultMessage = switch ((actor.role, target)) {
      (_, null) when actor.role == SimpleRole.vidente =>
        'Você guardou sua visão para outra noite.',
      (_, null) => 'Você decidiu não agir nesta noite.',
      (SimpleRole.detetive, final t?) =>
        t.role.isThief
            ? '${t.name} pertence ao grupo dos ladrões.'
            : '${t.name} não é ladrão.',
      (SimpleRole.vidente, final t?) =>
        'O papel de ${t.name} é ${t.role.label}. Guarde esse segredo.',
      (SimpleRole.guardiao, final t?) =>
        '${t.name} estará sob sua proteção esta noite.',
      (SimpleRole.ladrao, final t?) =>
        'A vítima escolhida pelos ladrões é ${t.name}.',
      _ => 'Sua escolha foi registrada.',
    };
    setState(() {
      _pendingKey = null;
      _screen = _SimpleScreen.nightResult;
    });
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
        _screen = game.over ? _SimpleScreen.ended : _SimpleScreen.voteResult;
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
        CidadeBackground(cover: cover, child: const SizedBox.expand()),
        ListView(
          padding: EdgeInsets.fromLTRB(20, 88, 20, bottom == null ? 32 : 150),
          children: children,
        ),
        Align(
          alignment: Alignment.topCenter,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  const CidadePill(
                    icon: Icons.nightlight_round,
                    label: 'CIDADE DORME',
                    accent: true,
                  ),
                  const Spacer(),
                  if (_game == null)
                    const CidadePill(label: '4–12 pessoas')
                  else
                    CidadePill(
                      icon: Icons.dark_mode,
                      label: 'Noite ${game.night}',
                    ),
                ],
              ),
            ),
          ),
        ),
        if (bottom != null)
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: CidadePanel(
                  radius: 25,
                  padding: const EdgeInsets.all(10),
                  child: bottom,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _gap([double height = 16]) => SizedBox(height: height);

  String _compositionText(int count) {
    final roles = SimpleGame.rolesFor(count);
    final parts = <String>[
      for (final role in SimpleRole.values)
        if (roles.where((item) => item == role).isNotEmpty)
          '${roles.where((item) => item == role).length}× ${role.label}',
    ];
    return 'Com $count pessoas: ${parts.join(' · ')}';
  }

  Widget _setupScreen() {
    final filled = _nameControllers
        .where((c) => c.text.trim().isNotEmpty)
        .length;
    return _page(
      cover: true,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CidadePrimaryButton(
            label: filled >= 4
                ? 'Distribuir papéis'
                : 'Adicione mais participantes',
            icon: Icons.auto_awesome,
            onPressed: filled >= 4 ? _start : null,
          ),
          _gap(8),
          CidadeSecondaryButton(
            label: 'Voltar ao início',
            icon: Icons.arrow_back,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      children: [
        _gap(38),
        const CidadeTitle('A CIDADE ADORMECE', size: 29),
        _gap(10),
        const CidadeText(
          'Uma partida rápida de blefe, alianças e dedução. Cada pessoa recebe um papel secreto; à noite, alguns agem. De dia, todos discutem e votam.',
          size: 15,
        ),
        _gap(22),
        const CidadeSectionLabel('Quem vai jogar?', icon: Icons.groups),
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
                      color: CidadeColors.paper,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Participante ${i + 1}',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (_nameControllers.length > 4)
                  IconButton(
                    onPressed: () =>
                        setState(() => _nameControllers.removeAt(i).dispose()),
                    icon: const Icon(
                      Icons.remove_circle_outline,
                      color: CidadeColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        if (_nameControllers.length < 12)
          CidadeSecondaryButton(
            label: 'Adicionar participante',
            icon: Icons.person_add_alt_1,
            onPressed: () =>
                setState(() => _nameControllers.add(TextEditingController())),
          ),
        _gap(20),
        CidadePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CidadeSectionLabel(
                'Papéis desta versão',
                icon: Icons.theater_comedy,
              ),
              const SizedBox(height: 10),
              CidadeText(
                filled >= 4 ? _compositionText(filled) : 'Ladrões · Detetive · Guardião · Vidente · Caçador · Cidadãos',
                align: TextAlign.left,
                size: 14,
              ),
              if (filled >= 4 && filled <= 6) ...[
                const SizedBox(height: 8),
                const CidadeText(
                  'Mesa pequena: na primeira noite ninguém é atacado.',
                  align: TextAlign.left,
                  size: 13,
                  muted: true,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _revealPassScreen() {
    final player = game.players[_revealIndex];
    return _page(
      bottom: CidadePrimaryButton(
        label: 'Ver meu papel secreto',
        icon: Icons.visibility,
        onPressed: () => setState(() => _screen = _SimpleScreen.reveal),
      ),
      children: [
        _gap(64),
        const CidadeTitle('PASSE O CELULAR', size: 29),
        _gap(12),
        const CidadeText('Somente esta pessoa deve olhar para a tela.'),
        _gap(26),
        CidadePanel(
          child: Column(
            children: [
              const Icon(Icons.person_pin, size: 38, color: CidadeColors.moon),
              _gap(10),
              CidadeTitle(player.name, size: 26),
              _gap(8),
              const CidadeText(
                'Sua identidade será revelada na próxima tela.',
                size: 14,
              ),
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
      bottom: CidadePrimaryButton(
        label: _revealIndex + 1 < game.players.length
            ? 'Esconder e passar o celular'
            : 'Todos conhecem seus papéis',
        icon: Icons.lock,
        onPressed: _nextReveal,
      ),
      children: [
        _gap(32),
        const CidadeTitle('SEU PAPEL', size: 28),
        _gap(18),
        CidadePanel(
          tint: player.role.isThief ? CidadeColors.coral : null,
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
                color: CidadeColors.moon,
              ),
              _gap(12),
              CidadeTitle(player.role.label.toUpperCase(), size: 27),
              _gap(12),
              CidadeText(player.role.description, size: 15),
              if (player.role.isThief) ...[
                _gap(16),
                const CidadeSectionLabel('Seus aliados', icon: Icons.group),
                _gap(8),
                CidadeText(
                  allies.isEmpty
                      ? 'Você é o único ladrão desta partida.'
                      : allies
                            .map(game.playerById)
                            .map((ally) => ally.name)
                            .join(' · '),
                  size: 15,
                ),
              ],
            ],
          ),
        ),
        _gap(14),
        CidadeText(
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
      bottom: CidadePrimaryButton(
        label: 'Acordar',
        icon: Icons.visibility,
        onPressed: () => setState(() => _screen = _SimpleScreen.nightAction),
      ),
      children: [
        _gap(65),
        CidadeTitle('NOITE ${game.night}', size: 26),
        _gap(20),
        CidadePanel(
          child: Column(
            children: [
              Icon(
                collective ? Icons.masks : Icons.nightlight_round,
                size: 44,
                color: CidadeColors.moon,
              ),
              _gap(12),
              CidadeTitle(name, size: 28),
              _gap(12),
              CidadeText(description),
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
        CidadeTitle(_actionTitle, size: 28),
        _gap(8),
        CidadeText(_actionDescription, size: 14),
        _gap(20),
        if (actor.role.isThief)
          CidadePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CidadeSectionLabel(
                  'O grupo dos ladrões',
                  icon: Icons.masks,
                ),
                _gap(8),
                CidadeText(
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
          CidadeOptionTile(
            title: target.name,
            subtitle: _pendingKey == target.id
                ? 'Selecionado — confirme abaixo'
                : 'Escolher esta pessoa',
            icon: _pendingKey == target.id
                ? Icons.check_circle
                : Icons.person_outline,
            onTap: () => setState(() => _pendingKey = target.id),
          ),
        if (targets.isEmpty)
          const CidadeText(
            'Não há alvos novos para esta ação. Você pode passar a noite.',
            muted: true,
          ),
        _gap(6),
        CidadeSecondaryButton(
          label: actor.role == SimpleRole.vidente
              ? 'Guardar a visão para outra noite'
              : actor.role.isThief
              ? 'Não atacar nesta noite'
              : 'Não agir nesta noite',
          icon: Icons.bedtime,
          onPressed: () => setState(() => _pendingKey = 'passar'),
        ),
        if (_pendingKey != null) ...[
          _gap(12),
          CidadePrimaryButton(
            label: 'Confirmar escolha',
            icon: Icons.check,
            onPressed: () => _submitNightChoice(
              _pendingKey == 'passar' ? null : game.playerById(_pendingKey!),
            ),
          ),
        ],
      ],
    );
  }

  Widget _nightResultScreen() {
    return _page(
      bottom: CidadePrimaryButton(
        label: 'Esconder e continuar',
        icon: Icons.lock,
        onPressed: _advanceNightActor,
      ),
      children: [
        _gap(48),
        const CidadeTitle('SÓ VOCÊ SABE', size: 28),
        _gap(18),
        CidadePanel(
          child: Column(
            children: [
              const Icon(
                Icons.mail_outline,
                size: 40,
                color: CidadeColors.moon,
              ),
              _gap(12),
              CidadeText(_nightResultMessage, size: 16),
            ],
          ),
        ),
        _gap(14),
        const CidadeText(
          'Memorize e não deixe ninguém ver esta tela.',
          muted: true,
          size: 13,
        ),
      ],
    );
  }

  Widget _morningScreen() {
    final result = game.lastNightResult;
    final latest = game.publicLog.isEmpty ? '' : game.publicLog.last;
    return _page(
      bottom: CidadePrimaryButton(
        label: 'Começar a discussão',
        icon: Icons.forum,
        onPressed: () => setState(() => _screen = _SimpleScreen.day),
      ),
      children: [
        _gap(34),
        const CidadeTitle('O DIA AMANHECE', size: 29),
        _gap(14),
        CidadePanel(
          child: Column(
            children: [
              Icon(
                result?.protected == true ? Icons.shield : Icons.wb_sunny,
                size: 42,
                color: CidadeColors.moon,
              ),
              _gap(12),
              CidadeText(result?.message ?? latest, size: 16),
            ],
          ),
        ),
        _gap(18),
        const CidadeSectionLabel(
          'Quem permanece na partida',
          icon: Icons.groups,
        ),
        _gap(10),
        for (final player in game.players)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: CidadePill(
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
      bottom: CidadePrimaryButton(
        label: 'Iniciar votação',
        icon: Icons.how_to_vote,
        onPressed: _beginVoting,
      ),
      children: [
        _gap(48),
        const CidadeTitle('A DISCUSSÃO', size: 29),
        _gap(14),
        const CidadeText(
          'Conversem, comparem as informações que receberam e decidam em quem não confiam. Os papéis dos participantes vivos continuam secretos.',
          size: 16,
        ),
        _gap(20),
        const CidadePanel(
          child: Column(
            children: [
              CidadeSectionLabel('Objetivo do dia', icon: Icons.gavel),
              SizedBox(height: 9),
              CidadeText(
                'Encontrem os ladrões e eliminem-nos pela votação. Cada pessoa viva tem um voto.',
                align: TextAlign.left,
                size: 15,
              ),
            ],
          ),
        ),
        _gap(16),
        const CidadeSectionLabel('Participantes vivos', icon: Icons.groups),
        _gap(8),
        for (final player in game.players.where((player) => player.alive))
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: CidadePill(icon: Icons.person, label: player.name),
          ),
      ],
    );
  }

  Widget _votePassScreen() {
    final voter = _voters[_voterIndex];
    return _page(
      bottom: CidadePrimaryButton(
        label: 'Votar em segredo',
        icon: Icons.lock,
        onPressed: () => setState(() => _screen = _SimpleScreen.vote),
      ),
      children: [
        _gap(60),
        const CidadeTitle('PASSE PARA VOTAR', size: 28),
        _gap(20),
        CidadePanel(
          child: Column(
            children: [
              const Icon(Icons.how_to_vote, size: 40, color: CidadeColors.moon),
              _gap(10),
              CidadeTitle(voter.name, size: 27),
              _gap(8),
              const CidadeText(
                'Escolha uma pessoa ou abstenha-se. O voto é secreto.',
              ),
              _gap(10),
              CidadeText(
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
        CidadeTitle('${voter.name}, escolha um suspeito', size: 25),
        _gap(8),
        CidadeText(
          'Toque em uma pessoa e confirme. A mais votada sai, se alcançar pelo menos '
          '${game.requiredVotesToExpel} voto(s); empate não elimina ninguém.',
          size: 14,
        ),
        _gap(18),
        for (final target in targets)
          CidadeOptionTile(
            title: target.name,
            subtitle: _pendingKey == target.id
                ? 'Selecionado — confirme abaixo'
                : 'Votar para eliminar',
            icon: _pendingKey == target.id
                ? Icons.check_circle
                : Icons.person_remove_alt_1,
            onTap: () => setState(() => _pendingKey = target.id),
          ),
        _gap(8),
        CidadeSecondaryButton(
          label: 'Abster-se',
          icon: Icons.do_not_disturb_on,
          onPressed: () => setState(() => _pendingKey = 'abster'),
        ),
        if (_pendingKey != null) ...[
          _gap(12),
          CidadePrimaryButton(
            label: 'Confirmar voto',
            icon: Icons.how_to_vote,
            onPressed: () {
              final key = _pendingKey;
              setState(() => _pendingKey = null);
              _submitVote(key == 'abster' ? null : key);
            },
          ),
        ],
      ],
    );
  }

  Widget _voteResultScreen() {
    final result = _voteResult;
    final expelled = result?.expelledPlayerId == null
        ? null
        : game.playerById(result!.expelledPlayerId!);
    return _page(
      bottom: CidadePrimaryButton(
        label: 'A próxima noite começa',
        icon: Icons.nightlight_round,
        onPressed: _beginNight,
      ),
      children: [
        _gap(38),
        const CidadeTitle('RESULTADO DA VOTAÇÃO', size: 27),
        _gap(16),
        CidadePanel(
          child: Column(
            children: [
              Icon(
                expelled == null ? Icons.how_to_vote : Icons.person_off,
                size: 42,
                color: CidadeColors.moon,
              ),
              _gap(10),
              CidadeTitle(
                expelled == null ? 'Ninguém foi eliminado' : expelled.name,
                size: 25,
              ),
              _gap(8),
              CidadeText(
                expelled == null
                    ? result?.counts.isEmpty == true
                          ? 'Ninguém votou. A cidade terá outra noite.'
                          : result?.tie == true
                          ? 'Houve empate no primeiro lugar. Ninguém foi eliminado.'
                          : 'Os votos não alcançaram o mínimo de ${result?.requiredVotes}. Ninguém foi eliminado.'
                    : 'Papel revelado: ${expelled.role.label}.',
                size: 15,
              ),
            ],
          ),
        ),
        _gap(18),
        const CidadeSectionLabel('Contagem de votos', icon: Icons.poll),
        _gap(8),
        for (final entry
            in (result?.counts.entries.toList() ?? <MapEntry<String, int>>[])
              ..sort((a, b) => b.value.compareTo(a.value)))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: CidadePill(
              label: '${game.playerById(entry.key).name}: ${entry.value}',
            ),
          ),
        if ((result?.abstentions ?? 0) > 0)
          CidadeText(
            'Abstenções: ${result!.abstentions}',
            muted: true,
            size: 13,
          ),
        if (game.over) ...[_gap(18), CidadeText(game.endReason, size: 15)],
      ],
    );
  }

  Widget _hunterReactionScreen() {
    final hunter = game.playerById(_hunterId!);
    final targets = game.players.where((player) => player.alive);
    return _page(
      children: [
        _gap(30),
        const CidadeTitle('ÚLTIMO ATO', size: 29),
        _gap(16),
        CidadePanel(
          child: Column(
            children: [
              const Icon(Icons.gps_fixed, size: 44, color: CidadeColors.moon),
              _gap(10),
              CidadeTitle(hunter.name, size: 25),
              _gap(8),
              const CidadeText(
                'O Caçador foi eliminado, mas ainda pode levar uma pessoa consigo.',
              ),
            ],
          ),
        ),
        _gap(18),
        for (final target in targets)
          CidadeOptionTile(
            title: target.name,
            subtitle: _pendingKey == target.id
                ? 'Selecionado — confirme abaixo'
                : 'Escolher como último alvo',
            icon: _pendingKey == target.id
                ? Icons.check_circle
                : Icons.gps_fixed,
            onTap: () => setState(() => _pendingKey = target.id),
          ),
        CidadeSecondaryButton(
          label: 'Não levar ninguém',
          icon: Icons.close,
          onPressed: () => setState(() => _pendingKey = 'ninguem'),
        ),
        if (_pendingKey != null) ...[
          _gap(12),
          CidadePrimaryButton(
            label: 'Confirmar último ato',
            icon: Icons.check,
            onPressed: () {
              final key = _pendingKey;
              setState(() => _pendingKey = null);
              _submitHunterShot(key == 'ninguem' ? null : key);
            },
          ),
        ],
      ],
    );
  }

  Widget _endedScreen() {
    final guestsWon = game.winner == SimpleWinner.guests;
    return _page(
      cover: true,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CidadePrimaryButton(
            label: 'Jogar de novo com as mesmas pessoas',
            icon: Icons.replay,
            onPressed: _restartSamePeople,
          ),
          _gap(8),
          CidadeSecondaryButton(
            label: 'Voltar ao início',
            icon: Icons.home,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      children: [
        _gap(62),
        Icon(
          guestsWon ? Icons.shield : Icons.masks,
          size: 58,
          color: CidadeColors.moon,
        ),
        _gap(16),
        CidadeTitle(
          guestsWon ? 'A CIDADE ESTÁ SALVA' : 'OS LADRÕES VENCERAM',
          size: 27,
        ),
        _gap(16),
        CidadePanel(
          child: Column(
            children: [
              CidadeText(game.endReason, size: 16),
              _gap(16),
              const CidadeSectionLabel(
                'Papéis revelados',
                icon: Icons.theater_comedy,
              ),
              _gap(10),
              for (final player in game.players)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          player.name,
                          style: const TextStyle(color: CidadeColors.paper),
                        ),
                      ),
                      Text(
                        player.role.label,
                        style: const TextStyle(color: CidadeColors.moon),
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
      _SimpleScreen.nightResult => _nightResultScreen(),
      _SimpleScreen.morning => _morningScreen(),
      _SimpleScreen.day => _dayScreen(),
      _SimpleScreen.votePass => _votePassScreen(),
      _SimpleScreen.vote => _voteScreen(),
      _SimpleScreen.voteResult => _voteResultScreen(),
      _SimpleScreen.hunterReaction => _hunterReactionScreen(),
      _SimpleScreen.ended => _endedScreen(),
    };
    return Theme(
      data: cidadeTheme(),
      child: Scaffold(
        backgroundColor: CidadeColors.background,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          child: KeyedSubtree(key: ValueKey(_screen), child: page),
        ),
      ),
    );
  }
}
