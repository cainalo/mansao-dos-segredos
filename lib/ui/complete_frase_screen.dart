/// **Última palavra da frase** — telas do jogo, com direção artística própria.
///
/// Arte do jogo: **cartazes tipográficos coloridos**. Letras grandes e
/// expressivas, paleta vibrante (amarelo, rosa choque, turquesa, laranja)
/// sobre roxo profundo, cards como cartazes de papel creme com borda
/// grossa de tinta e sombra dura deslocada, leve rotação de cartaz colado
/// na parede, clima de programa de humor. Distinta do vermelho/dourado da
/// mansão, mas com o mesmo capricho de elementos flutuantes.
///
/// Vídeos de transição no mesmo estilo (abertura, votação, resultados e
/// pódio; escrita como fundo ambiente), imagens próprias de capa/fundo e
/// animações de entrada dos cards, contagem regressiva, revelação de
/// votos e pódio — sempre puláveis e sem atrasar o fluxo.
library;

import 'board_games_screen.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../game/complete_frase_engine.dart';
import '../multiplayer/complete_frase_adapter.dart';
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'lobby_screen.dart';
import 'theme.dart';
import 'party_game_screens.dart';
import 'dupla_game_screens.dart';
import 'group_game_screens.dart';

/// Paleta própria do Última palavra da frase.
abstract final class FraseColors {
  static const fundo = Color(0xFF2B1055);
  static const fundoClaro = Color(0xFF3D1A78);
  static const papel = Color(0xFFFFF6E5);
  static const tinta = Color(0xFF1D1440);
  static const amarelo = Color(0xFFFFC400);
  static const rosa = Color(0xFFFF2E88);
  static const turquesa = Color(0xFF00C2C7);
  static const laranja = Color(0xFFFF7A1A);
  static const verde = Color(0xFF7ED957);
  static const azul = Color(0xFF3E7BFA);

  static const acentos = [amarelo, rosa, turquesa, laranja, verde, azul];

  static Color acento(int index) => acentos[index % acentos.length];
}

const _videos = 'assets/videos/complete-frase';
const _imagens = 'assets/images/complete-frase';

/// Despacha a visão da sala para a tela do jogo certo (anfitrião e
/// convidados usam o mesmo caminho).
Widget buildRoomGameView({
  required Map<String, Object?> view,
  required void Function(Map<String, Object?> action) onAction,
  required bool isHost,
}) {
  switch (view['gameId']) {
    case 'quiz-classico':
      return buildBoardGameView(view: view, onAction: onAction);
    case 'forca-cooperativa':
      return buildBoardGameView(view: view, onAction: onAction);
    case 'rastro-sombrio':
    case 'territorios':
    case 'mansao-13':
    case 'perfil-secreto':
    case 'imperio-urbano':
    case 'grande-expedicao':
      return buildBoardGameView(view: view, onAction: onAction);

    case 'complete-a-frase':
      return CompleteFraseView(view: view, onAction: onAction, isHost: isHost);
    case 'cidade-dorme':
      return CidadeDormeView(view: view, onAction: onAction);
    case 'infiltrado':
      return InfiltradoView(view: view, onAction: onAction);
    case 'contagem-silenciosa':
      return ContagemSilenciosaView(view: view, onAction: onAction);
    case 'historia-em-cadeia':
      return HistoriaEmCadeiaView(view: view, onAction: onAction);
    case 'sintonia':
      return SintoniaView(view: view, onAction: onAction);
    case 'duelo-de-pistas':
      return DueloPistasView(view: view, onAction: onAction);
    case 'quiz-equipes':
      return QuizEmEquipeView(view: view, onAction: onAction);
    case 'mimica-relampago':
      return MimicaRelampagoView(view: view, onAction: onAction);
    case 'stop-da-turma':
      return StopDaTurmaView(view: view, onAction: onAction);
    case 'desenho-relampago':
      return DesenhoRelampagoView(view: view, onAction: onAction);
    case 'telefone-desenhado':
      return TelefoneDesenhadoView(view: view, onAction: onAction);
    default:
      return DemoGameView(view: view, onTap: () => onAction({'kind': 'toque'}));
  }
}

class _FraseBackground extends StatelessWidget {
  const _FraseBackground({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(decoration: BoxDecoration(color: FraseColors.fundo)),
        Positioned(
          top: -120,
          right: -90,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  FraseColors.turquesa.withValues(alpha: 0.23),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -140,
          left: -110,
          child: Container(
            width: 330,
            height: 330,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  FraseColors.rosa.withValues(alpha: 0.2),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Componentes de cartaz
// ---------------------------------------------------------------------------

/// Card como cartaz de papel: fundo creme, borda grossa de tinta, sombra
/// dura deslocada na cor de destaque e leve rotação.
class _PosterCard extends StatelessWidget {
  const _PosterCard({
    required this.child,
    this.accent = FraseColors.amarelo,
    this.rotation = 0,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.selected = false,
    this.dimmed = false,
  });

  final Widget child;
  final Color accent;
  final double rotation;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final bool selected;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Transform.rotate(
      angle: rotation,
      child: AnimatedScale(
        scale: selected ? 1.025 : 1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        child: Opacity(
          opacity: dimmed ? 0.55 : 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [BoxShadow(color: accent, offset: const Offset(6, 6))],
            ),
            child: Material(
              color: FraseColors.papel,
              borderRadius: radius,
              child: InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: Container(
                  padding: padding,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(
                      color: selected ? accent : FraseColors.tinta,
                      width: selected ? 4 : 3,
                    ),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Entrada animada dos cards: sobe, gira de leve e aparece, em cascata.
class _Entrance extends StatefulWidget {
  const _Entrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _delay;

  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    // Cascata com teto: com 12 respostas, o último card não espera
    // quase um segundo para aparecer.
    final step = widget.index > 8 ? 8 : widget.index;
    _delay = Timer(
      Duration(milliseconds: 70 * step),
      () => mounted && !_reducedMotion ? _controller.forward() : null,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _reducedMotion = true;
      _delay?.cancel();
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeOutBack.transform(_controller.value);
        return Opacity(
          opacity: _controller.value.clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, 30 * (1 - t)),
            child: Transform.rotate(angle: -0.035 * (1 - t), child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Botão grande estilo cartaz.
class _FraseButton extends StatelessWidget {
  const _FraseButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = FraseColors.rosa,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(999);
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: const [
            BoxShadow(color: FraseColors.tinta, offset: Offset(4, 4)),
          ],
        ),
        child: Material(
          color: color,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Container(
              height: 58,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: FraseColors.tinta, width: 3),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 21, color: Colors.white),
                    const SizedBox(width: 9),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip de configuração estilo cartaz.
class _FraseChip extends StatelessWidget {
  const _FraseChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color = FraseColors.turquesa,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(999);
    return Material(
      color: selected ? color : FraseColors.papel,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: FraseColors.tinta, width: 2.5),
            boxShadow: const [
              BoxShadow(color: FraseColors.tinta, offset: Offset(3, 3)),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : FraseColors.tinta,
            ),
          ),
        ),
      ),
    );
  }
}

/// Contagem regressiva animada: número grande pulsante + barra que esvazia.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.seconds, required this.total});

  final int seconds;
  final int total;

  @override
  Widget build(BuildContext context) {
    final fraction = total <= 0 ? 0.0 : (seconds / total).clamp(0.0, 1.0);
    final color = seconds <= 10
        ? FraseColors.rosa
        : seconds <= 20
        ? FraseColors.laranja
        : FraseColors.turquesa;
    return Row(
      children: [
        AnimatedScale(
          scale: seconds <= 5
              ? (seconds.isEven ? 1.22 : 1.08)
              : seconds <= 10 && seconds.isEven
              ? 1.18
              : 1,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutBack,
          child: Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: FraseColors.tinta, width: 3),
              boxShadow: const [
                BoxShadow(color: FraseColors.tinta, offset: Offset(3, 3)),
              ],
            ),
            child: Text(
              '$seconds',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 16,
            decoration: BoxDecoration(
              color: FraseColors.papel.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: FraseColors.tinta, width: 2.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: fraction),
                duration: const Duration(milliseconds: 950),
                curve: Curves.linear,
                builder: (context, value, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value,
                  child: ColoredBox(color: color),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Chuva de confetes coloridos (resultados e pódio).
class _ConfettiBurst extends StatefulWidget {
  const _ConfettiBurst({super.key});

  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _ConfettiPainter(_controller.value),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    final paint = Paint();
    for (var i = 0; i < 52; i++) {
      final x0 = random.nextDouble();
      final speed = 0.75 + random.nextDouble() * 0.6;
      final drift = (random.nextDouble() - 0.5) * 0.16;
      final phase = random.nextDouble() * math.pi * 2;
      final w = 6 + random.nextDouble() * 7;
      final h = 4 + random.nextDouble() * 6;
      final y = -0.06 + t * 1.18 * speed;
      if (y > 1.05) continue;
      final x = x0 + drift * t + math.sin(phase + t * 9) * 0.012;
      paint.color = FraseColors.acento(i)
          .withValues(alpha: (1 - t * 0.55).clamp(0, 1));
      canvas.save();
      canvas.translate(x * size.width, y * size.height);
      canvas.rotate(phase + t * (4 + i % 5));
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

// ---------------------------------------------------------------------------
// Vídeos no estilo do jogo
// ---------------------------------------------------------------------------

/// Transição de vídeo do Última palavra da frase: tela cheia, título de cartaz,
/// toque para pular, avanço automático e capa estática de reserva.
class _FraseVideoTransition extends StatefulWidget {
  const _FraseVideoTransition({
    required this.asset,
    required this.title,
    required this.subtitle,
    required this.maxDuration,
    required this.onDone,
  });

  final String asset;
  final String title;
  final String subtitle;
  final Duration maxDuration;
  final VoidCallback onDone;

  @override
  State<_FraseVideoTransition> createState() => _FraseVideoTransitionState();
}

class _FraseVideoTransitionState extends State<_FraseVideoTransition> {
  late final VideoPlayerController _controller;
  Timer? _safety;
  bool _ready = false;
  bool _failed = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(widget.asset)
      ..addListener(_onTick);
    _safety = Timer(widget.maxDuration, _finish);
    _controller
        .initialize()
        .then((_) {
          if (!mounted) return;
          _controller.setVolume(0);
          _controller.play();
          setState(() => _ready = true);
        })
        .catchError((_) {
          if (!mounted) return;
          setState(() => _failed = true);
          _safety?.cancel();
          _safety = Timer(const Duration(milliseconds: 1200), _finish);
        });
  }

  void _onTick() {
    final value = _controller.value;
    if (!value.isInitialized) return;
    final remaining = value.duration - value.position;
    if (value.isCompleted || remaining <= const Duration(milliseconds: 150)) {
      _finish();
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    _safety?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _safety?.cancel();
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _finish,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: FraseColors.fundo),
          if (_ready && !_failed)
            FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: _controller.value.size.width,
                height: _controller.value.size.height,
                child: VideoPlayer(_controller),
              ),
            )
          else
            Image.asset('$_imagens/capa.webp', fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  FraseColors.fundo.withValues(alpha: 0.25),
                  Colors.transparent,
                  FraseColors.fundo.withValues(alpha: 0.9),
                ],
                stops: const [0, 0.45, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 34),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Transform.rotate(
                    angle: -0.02,
                    child: Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 40,
                        height: 1.05,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                        color: FraseColors.amarelo,
                        shadows: [
                          Shadow(
                            color: FraseColors.tinta,
                            offset: Offset(3, 3),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: FraseColors.papel,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: FraseColors.tinta, width: 2.5),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.touch_app,
                          size: 17,
                          color: FraseColors.tinta,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'Toque para continuar',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: FraseColors.tinta,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Faixa de vídeo ambiente em loop (fase de escrita), com capa de reserva.
class _AmbientBanner extends StatefulWidget {
  const _AmbientBanner({required this.asset});

  final String asset;
  static const double height = 118;

  @override
  State<_AmbientBanner> createState() => _AmbientBannerState();
}

class _AmbientBannerState extends State<_AmbientBanner> {
  late final VideoPlayerController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(widget.asset);
    _controller
        .initialize()
        .then((_) {
          if (!mounted) return;
          _controller.setVolume(0);
          _controller.setLooping(true);
          _controller.play();
          setState(() => _ready = true);
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(color: FraseColors.rosa, offset: Offset(6, 6)),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Container(
          height: _AmbientBanner.height,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: FraseColors.tinta, width: 3),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('$_imagens/capa.webp', fit: BoxFit.cover),
              if (_ready)
                FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tela de configuração / entrada do jogo
// ---------------------------------------------------------------------------

/// Entrada do Última palavra da frase: capa do jogo, configuração da partida e
/// os dois caminhos (criar sala como anfitrião ou entrar pelo QR code).
class CompleteFraseSetupScreen extends StatefulWidget {
  const CompleteFraseSetupScreen({super.key});

  @override
  State<CompleteFraseSetupScreen> createState() =>
      _CompleteFraseSetupScreenState();
}

class _CompleteFraseSetupScreenState extends State<CompleteFraseSetupScreen> {
  int _rounds = 5;
  int _writeSeconds = 60;
  int _voteSeconds = 30;

  Widget _configRow(
    String label,
    IconData icon,
    List<int> options,
    int value,
    ValueChanged<int> onChanged,
    String suffix,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: FraseColors.amarelo),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in options)
              _FraseChip(
                label: '$option$suffix',
                selected: value == option,
                color: color,
                onTap: () => setState(() => onChanged(option)),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _FraseBackground(
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(19, 10, 12, 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: FraseColors.fundoClaro,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: FraseColors.turquesa.withValues(alpha: 0.6),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.people,
                            size: 16,
                            color: FraseColors.turquesa,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'CADA UM NO SEU CELULAR',
                            style: TextStyle(
                              color: FraseColors.papel,
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: FraseColors.papel),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _PosterCard(
                      accent: FraseColors.rosa,
                      rotation: -0.012,
                      padding: EdgeInsets.zero,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Image.asset(
                          '$_imagens/capa.webp',
                          height: 190,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'ÚLTIMA PALAVRA\nDA FRASE!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 38,
                        height: 1.02,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                        color: FraseColors.amarelo,
                        shadows: [
                          Shadow(
                            color: FraseColors.tinta,
                            offset: Offset(3, 3),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const BodyText(
                      'Todos recebem o mesmo começo de frase. Cada participante escreve um final inesperado no próprio celular, e a turma vota nas respostas mais engraçadas: 100 pontos por voto, bônus para a mais votada e pontos em dobro na rodada final. Quem não responder a tempo é substituído pelo Robô da Mansão! De 3 a 12 jogadores, todos na mesma rede Wi-Fi.',
                      muted: true,
                      size: 15,
                    ),
                    const SizedBox(height: 22),
                    _PosterCard(
                      accent: FraseColors.turquesa,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _configRow(
                            'Rodadas',
                            Icons.repeat,
                            const [3, 5, 7, 10],
                            _rounds,
                            (v) => _rounds = v,
                            '',
                            FraseColors.rosa,
                          ),
                          const SizedBox(height: 18),
                          _configRow(
                            'Tempo para escrever',
                            Icons.edit,
                            const [45, 60, 90],
                            _writeSeconds,
                            (v) => _writeSeconds = v,
                            's',
                            FraseColors.turquesa,
                          ),
                          const SizedBox(height: 18),
                          _configRow(
                            'Tempo para votar',
                            Icons.how_to_vote,
                            const [20, 30, 45],
                            _voteSeconds,
                            (v) => _voteSeconds = v,
                            's',
                            FraseColors.laranja,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    _FraseButton(
                      label: 'Criar sala e mostrar QR codes',
                      icon: Icons.qr_code_2,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => HostRoomScreen(
                            adapter: CompleteFraseAdapter(
                              config: FraseConfig(
                                rounds: _rounds,
                                writeSeconds: _writeSeconds,
                                voteSeconds: _voteSeconds,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FraseButton(
                      label: 'Entrar na sala pelo QR code',
                      icon: Icons.qr_code_scanner,
                      color: FraseColors.turquesa,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const JoinRoomScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Visão do jogo (anfitrião e convidados, a partir da visão recebida)
// ---------------------------------------------------------------------------

List<Map<String, Object?>> _mapList(Object? value) =>
    (value as List? ?? const [])
        .whereType<Map>()
        .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
        .toList();

/// Tela do Última palavra da frase durante a partida. Renderiza só a visão que o
/// anfitrião enviou para este jogador e devolve ações pelo [onAction].
class CompleteFraseView extends StatefulWidget {
  const CompleteFraseView({
    super.key,
    required this.view,
    required this.onAction,
    required this.isHost,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;
  final bool isHost;

  @override
  State<CompleteFraseView> createState() => _CompleteFraseViewState();
}

class _CompleteFraseViewState extends State<CompleteFraseView> {
  final _answerController = TextEditingController();
  final Set<String> _shownOverlays = {};
  ({String asset, String title, String subtitle, Duration max})? _overlay;
  int _lastRound = -1;

  Map<String, Object?> get view => widget.view;
  String get _fase => view['fase'] as String? ?? 'aguardando';
  int get _rodada => view['rodada'] as int? ?? 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeOverlay());
  }

  @override
  void didUpdateWidget(CompleteFraseView old) {
    super.didUpdateWidget(old);
    // Jogar de novo: a nova partida merece abertura e transições outra vez.
    if (old.view['fase'] == 'fim' && _fase == 'escrita') {
      _shownOverlays.clear();
      _answerController.clear();
    }
    if (_rodada != _lastRound) {
      _lastRound = _rodada;
      if (_fase == 'escrita') _answerController.clear();
    }
    _maybeOverlay();
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  void _maybeOverlay() {
    if (!mounted || _overlay != null) return;
    final rodada = _rodada;
    final candidate = switch (_fase) {
      'escrita' when rodada == 1 => (
        key: 'abertura',
        asset: '$_videos/abertura.mp4',
        title: 'ÚLTIMA PALAVRA DA FRASE',
        subtitle: 'Escreva a continuação mais engraçada',
        max: const Duration(milliseconds: 4200),
      ),
      'votacao' => (
        key: 'votacao-$rodada',
        asset: '$_videos/votacao.mp4',
        title: 'HORA DE VOTAR!',
        subtitle: 'Qual resposta é a mais engraçada?',
        max: const Duration(milliseconds: 2600),
      ),
      'resultados' => (
        key: 'resultados-$rodada',
        asset: '$_videos/resultados.mp4',
        title: 'E O POVO ESCOLHEU…',
        subtitle: 'Vamos revelar os autores',
        max: const Duration(milliseconds: 2600),
      ),
      'fim' => (
        key: 'podio',
        asset: '$_videos/podio.mp4',
        title: 'TEMOS UM VENCEDOR!',
        subtitle: 'Confira o pódio final',
        max: const Duration(milliseconds: 4200),
      ),
      _ => null,
    };
    if (candidate == null || _shownOverlays.contains(candidate.key)) return;
    _shownOverlays.add(candidate.key);
    setState(() {
      _overlay = (
        asset: candidate.asset,
        title: candidate.title,
        subtitle: candidate.subtitle,
        max: candidate.max,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final overlay = _overlay;
    return Stack(
      children: [
        _panel(),
        if (overlay != null)
          Positioned.fill(
            child: _FraseVideoTransition(
              asset: overlay.asset,
              title: overlay.title,
              subtitle: overlay.subtitle,
              maxDuration: overlay.max,
              onDone: () {
                if (!mounted) return;
                setState(() => _overlay = null);
                // Se a fase virou enquanto o vídeo passava, mostra a
                // transição da fase atual em seguida.
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _maybeOverlay(),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _panel() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: FraseColors.tinta, offset: Offset(7, 7)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [FraseColors.fundoClaro, FraseColors.fundo],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  '$_imagens/fundo.webp',
                  fit: BoxFit.cover,
                  opacity: const AlwaysStoppedAnimation(0.55),
                ),
              ),
              if (_fase == 'resultados' || _fase == 'fim')
                Positioned.fill(
                  child: _ConfettiBurst(
                    key: ValueKey('confete-$_fase-$_rodada'),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(),
                    const SizedBox(height: 16),
                    switch (_fase) {
                      'escrita' => _writing(),
                      'votacao' => _voting(),
                      'resultados' => _results(),
                      'fim' => _podium(),
                      _ => const BodyText('Aguardando a partida começar…'),
                    },
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final total = view['totalRodadas'] as int? ?? 5;
    final faseLabel = switch (_fase) {
      'escrita' => 'ESCREVA!',
      'votacao' => 'VOTE!',
      'resultados' => 'RESULTADO',
      'fim' => 'PÓDIO',
      _ => 'ÚLTIMA PALAVRA DA FRASE',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'ÚLTIMA PALAVRA DA FRASE · RODADA $_rodada DE $total',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.6,
                  color: FraseColors.amarelo,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: FraseColors.rosa,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: FraseColors.tinta, width: 2.5),
              ),
              child: Text(
                faseLabel,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        if (_fase != 'fim') ...[
          const SizedBox(height: 14),
          _Countdown(
            seconds: view['segundosRestantes'] as int? ?? 0,
            total: view['tempoDaFase'] as int? ?? 0,
          ),
        ],
        if (view['rodadaFinal'] == true &&
            (_fase == 'escrita' || _fase == 'votacao')) ...[
          const SizedBox(height: 12),
          Transform.rotate(
            angle: -0.01,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: FraseColors.amarelo,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: FraseColors.tinta, width: 3),
                boxShadow: const [
                  BoxShadow(color: FraseColors.rosa, offset: Offset(4, 4)),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bolt, size: 19, color: FraseColors.tinta),
                  SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'RODADA FINAL · PONTOS EM DOBRO!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: FraseColors.tinta,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _phrasePoster({bool compact = false}) {
    final frase = view['frase'] as String? ?? '';
    final categoria = view['categoria'] as String? ?? '';
    return _PosterCard(
      accent: FraseColors.amarelo,
      rotation: -0.01,
      padding: EdgeInsets.all(compact ? 16 : 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (categoria.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: FraseColors.turquesa,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: FraseColors.tinta, width: 2),
              ),
              child: Text(
                categoria.toUpperCase(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                  color: Colors.white,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            frase,
            style: TextStyle(
              fontSize: compact ? 21 : 29,
              height: 1.18,
              fontWeight: FontWeight.w900,
              color: FraseColors.tinta,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChips({required bool voting}) {
    final jogadores = _mapList(view['jogadores']);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < jogadores.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color:
                  (voting
                      ? jogadores[i]['jaVotou'] == true
                      : jogadores[i]['jaRespondeu'] == true)
                  ? FraseColors.verde
                  : FraseColors.papel.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: FraseColors.tinta, width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  (voting
                          ? jogadores[i]['jaVotou'] == true
                          : jogadores[i]['jaRespondeu'] == true)
                      ? Icons.check
                      : Icons.hourglass_empty,
                  size: 14,
                  color:
                      (voting
                          ? jogadores[i]['jaVotou'] == true
                          : jogadores[i]['jaRespondeu'] == true)
                      ? FraseColors.tinta
                      : Colors.white,
                ),
                const SizedBox(width: 5),
                Text(
                  '${jogadores[i]['nome']}${jogadores[i]['souEu'] == true ? ' (você)' : ''}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color:
                        (voting
                            ? jogadores[i]['jaVotou'] == true
                            : jogadores[i]['jaRespondeu'] == true)
                        ? FraseColors.tinta
                        : Colors.white,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // --- Fase de escrita ---

  Widget _writing() {
    final minha = view['minhaResposta'] as String?;
    final responderam = view['quantosResponderam'] as int? ?? 0;
    final total = view['totalJogadores'] as int? ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _AmbientBanner(asset: '$_videos/escrita.mp4'),
        const SizedBox(height: 16),
        _Entrance(index: 0, child: _phrasePoster()),
        const SizedBox(height: 16),
        _PosterCard(
          accent: FraseColors.rosa,
          rotation: 0.008,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _answerController,
                maxLength: CompleteFraseGame.maxAnswerLength,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: FraseColors.tinta,
                ),
                decoration: const InputDecoration(
                  hintText: 'Sua continuação engraçada…',
                  hintStyle: TextStyle(color: Color(0xFF8A7FA8)),
                  border: InputBorder.none,
                  counterStyle: TextStyle(color: Color(0xFF8A7FA8)),
                ),
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _answerController,
                builder: (context, value, _) {
                  final texto = value.text.trim();
                  final frase = (view['frase'] as String? ?? '')
                      .replaceAll('…', '')
                      .trim();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (texto.isNotEmpty && frase.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: FraseColors.amarelo.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: FraseColors.tinta,
                              width: 2,
                            ),
                          ),
                          child: Text(
                            '$frase $texto',
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.3,
                              fontWeight: FontWeight.w800,
                              color: FraseColors.tinta,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      _FraseButton(
                        label: minha == null
                            ? 'Enviar resposta'
                            : 'Trocar resposta',
                        icon: Icons.send,
                        onPressed: texto.isEmpty
                            ? null
                            : () => widget.onAction({
                                'kind': 'resposta',
                                'texto': texto,
                              }),
                      ),
                    ],
                  );
                },
              ),
              if (minha != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Enviada: "$minha" — pode trocar até o tempo acabar.',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF5A4E7A),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '$responderam de $total já responderam',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 10),
        _statusChips(voting: false),
        if (widget.isHost) ...[
          const SizedBox(height: 16),
          _FraseButton(
            label: 'Encerrar escrita e votar ($responderam/$total)',
            icon: Icons.how_to_vote,
            color: FraseColors.azul,
            onPressed: () => widget.onAction({'kind': 'avancar'}),
          ),
        ],
      ],
    );
  }

  // --- Fase de votação ---

  Widget _voting() {
    final respostas = _mapList(view['respostas']);
    final meuVoto = view['meuVoto'] as String?;
    final votaram = view['quantosVotaram'] as int? ?? 0;
    final total = view['totalJogadores'] as int? ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _phrasePoster(compact: true),
        const SizedBox(height: 14),
        const Text(
          'Qual continuação é a mais engraçada?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        if (meuVoto != null) ...[
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(Icons.check_circle, size: 17, color: FraseColors.verde),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Voto registrado — pode trocar até o tempo acabar.',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        for (var i = 0; i < respostas.length; i++) ...[
          _Entrance(
            index: i,
            child: _PosterCard(
              accent: FraseColors.acento(i),
              rotation: i.isEven ? -0.012 : 0.012,
              selected: meuVoto == respostas[i]['id'],
              dimmed: respostas[i]['minha'] == true,
              onTap: respostas[i]['minha'] == true
                  ? null
                  : () => widget.onAction({
                      'kind': 'voto',
                      'respostaId': respostas[i]['id'],
                    }),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: FraseColors.acento(i),
                      shape: BoxShape.circle,
                      border: Border.all(color: FraseColors.tinta, width: 2.5),
                    ),
                    child: Text(
                      String.fromCharCode(65 + i),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${respostas[i]['texto']}',
                      style: const TextStyle(
                        fontSize: 18,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: FraseColors.tinta,
                      ),
                    ),
                  ),
                  if (respostas[i]['minha'] == true)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: FraseColors.tinta,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'SUA RESPOSTA',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                          color: FraseColors.amarelo,
                        ),
                      ),
                    )
                  else if (meuVoto == respostas[i]['id'])
                    const Icon(
                      Icons.check_circle,
                      size: 30,
                      color: FraseColors.rosa,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        Text(
          '$votaram de $total já votaram',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 10),
        _statusChips(voting: true),
        if (widget.isHost) ...[
          const SizedBox(height: 16),
          _FraseButton(
            label: 'Encerrar votação ($votaram/$total)',
            icon: Icons.emoji_events,
            color: FraseColors.azul,
            onPressed: () => widget.onAction({'kind': 'avancar'}),
          ),
        ],
      ],
    );
  }

  // --- Resultados da rodada ---

  Widget _results() {
    final resultados = _mapList(view['resultados'])
      ..sort((a, b) {
        final byVotes = (b['votos'] as int? ?? 0).compareTo(
          a['votos'] as int? ?? 0,
        );
        if (byVotes != 0) return byVotes;
        return (b['pontos'] as int? ?? 0).compareTo(a['pontos'] as int? ?? 0);
      });
    final maxVotos = resultados.fold<int>(
      0,
      (best, r) =>
          (r['votos'] as int? ?? 0) > best ? (r['votos'] as int? ?? 0) : best,
    );
    final ultima = _rodada >= (view['totalRodadas'] as int? ?? 5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _phrasePoster(compact: true),
        const SizedBox(height: 14),
        for (var i = 0; i < resultados.length; i++) ...[
          _Entrance(
            index: i,
            child: _PosterCard(
              accent: resultados[i]['vencedora'] == true
                  ? FraseColors.amarelo
                  : FraseColors.acento(i),
              rotation: i.isEven ? 0.01 : -0.01,
              selected: resultados[i]['vencedora'] == true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${resultados[i]['texto']}',
                          style: const TextStyle(
                            fontSize: 18,
                            height: 1.25,
                            fontWeight: FontWeight.w800,
                            color: FraseColors.tinta,
                          ),
                        ),
                      ),
                      if (resultados[i]['vencedora'] == true)
                        const Icon(
                          Icons.star,
                          size: 30,
                          color: FraseColors.laranja,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Barra de votos: cresce em cascata na revelação.
                  Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: FraseColors.tinta.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: FraseColors.tinta, width: 2),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(
                          end: maxVotos == 0
                              ? 0.0
                              : (resultados[i]['votos'] as int? ?? 0) /
                                    maxVotos,
                        ),
                        duration: Duration(milliseconds: 550 + i * 90),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) => FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: value.clamp(0.0, 1.0),
                          child: ColoredBox(
                            color: resultados[i]['vencedora'] == true
                                ? FraseColors.laranja
                                : FraseColors.acento(i),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _miniChip(
                        resultados[i]['robo'] == true
                            ? Icons.smart_toy
                            : Icons.person,
                        '${resultados[i]['autor']}'
                        '${resultados[i]['minha'] == true ? ' (você)' : ''}',
                        FraseColors.tinta,
                        Colors.white,
                      ),
                      _miniChip(
                        Icons.how_to_vote,
                        '${resultados[i]['votos']} voto(s)',
                        FraseColors.turquesa,
                        Colors.white,
                      ),
                      _miniChip(
                        Icons.add_circle,
                        '+${resultados[i]['pontos']} pts',
                        FraseColors.rosa,
                        Colors.white,
                      ),
                      if (resultados[i]['voteiNela'] == true)
                        _miniChip(
                          Icons.favorite,
                          'seu voto',
                          FraseColors.amarelo,
                          FraseColors.tinta,
                        ),
                      if (resultados[i]['robo'] == true &&
                          resultados[i]['roboPontuou'] != true &&
                          (resultados[i]['votos'] as int? ?? 0) > 0)
                        _miniChip(
                          Icons.smart_toy,
                          'só a melhor do robô pontua',
                          FraseColors.tinta,
                          FraseColors.amarelo,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        _scoreboard(),
        const SizedBox(height: 16),
        if (widget.isHost)
          _FraseButton(
            label: ultima ? 'Ver o pódio final' : 'Próxima rodada',
            icon: Icons.arrow_forward,
            onPressed: () => widget.onAction({'kind': 'avancar'}),
          )
        else
          const Text(
            'A próxima rodada começa sozinha em instantes…',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
      ],
    );
  }

  Widget _miniChip(IconData icon, String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: FraseColors.tinta, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreboard() {
    final placar = _mapList(view['placar']);
    return _PosterCard(
      accent: FraseColors.azul,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'PLACAR',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
              color: FraseColors.tinta,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < placar.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: FraseColors.acento(i),
                      shape: BoxShape.circle,
                      border: Border.all(color: FraseColors.tinta, width: 2),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (placar[i]['robo'] == true) ...[
                    const Icon(
                      Icons.smart_toy,
                      size: 18,
                      color: FraseColors.tinta,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      '${placar[i]['nome']}'
                      '${placar[i]['souEu'] == true ? ' (você)' : ''}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: FraseColors.tinta,
                      ),
                    ),
                  ),
                  Text(
                    '${placar[i]['pontos']} pts',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: FraseColors.tinta,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // --- Pódio final ---

  Widget _podium() {
    final placar = _mapList(view['placar']);
    final vencedores = (view['vencedores'] as List? ?? const [])
        .map((e) => '$e')
        .toList();
    final top = placar.take(3).toList();
    // Posição de verdade: empatados dividem o degrau (dois 1º lugares
    // sobem na mesma altura), em vez de fingir 1º/2º/3º.
    int posicaoDe(Map<String, Object?> entry) =>
        1 +
        placar
            .where(
              (e) =>
                  (e['pontos'] as int? ?? 0) > (entry['pontos'] as int? ?? 0),
            )
            .length;
    double alturaDe(int posicao) => posicao == 1
        ? 112.0
        : posicao == 2
        ? 74.0
        : 54.0;
    Color corDe(int posicao) => posicao == 1
        ? FraseColors.amarelo
        : posicao == 2
        ? FraseColors.turquesa
        : FraseColors.laranja;
    // Ordem visual do pódio: segundo card, primeiro, terceiro.
    final visual = [
      if (top.length > 1) top[1],
      if (top.isNotEmpty) top[0],
      if (top.length > 2) top[2],
    ];
    final ordem = [
      for (final entry in visual)
        (
          entry,
          posicaoDe(entry),
          alturaDe(posicaoDe(entry)),
          corDe(posicaoDe(entry)),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.emoji_events,
          size: 64,
          color: FraseColors.amarelo,
          shadows: [Shadow(color: FraseColors.tinta, offset: Offset(3, 3))],
        ),
        const SizedBox(height: 8),
        Text(
          vencedores.length > 1
              ? 'EMPATE NO TOPO!'
              : vencedores.isEmpty
              ? 'NINGUÉM PONTUOU!'
              : vencedores.first == CompleteFraseGame.robotName
              ? 'O ROBÔ VENCEU!'
              : '${vencedores.first} VENCEU!',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 30,
            height: 1.1,
            fontWeight: FontWeight.w900,
            color: FraseColors.amarelo,
            shadows: [Shadow(color: FraseColors.tinta, offset: Offset(3, 3))],
          ),
        ),
        if (vencedores.length == 1 &&
            vencedores.first == CompleteFraseGame.robotName) ...[
          const SizedBox(height: 6),
          const Text(
            'Vergonha geral: a máquina foi a mais engraçada da noite.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
        if (vencedores.length > 1) ...[
          const SizedBox(height: 6),
          Text(
            vencedores.join(' e '),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
        const SizedBox(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (entry, posicao, altura, cor) in ordem)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Column(
                    children: [
                      Text(
                        '${entry['nome']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${entry['pontos']} pts',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: FraseColors.amarelo,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: altura),
                        duration: Duration(milliseconds: 500 + posicao * 220),
                        curve: Curves.easeOutBack,
                        builder: (context, value, _) => Container(
                          height: value,
                          alignment: Alignment.topCenter,
                          padding: const EdgeInsets.only(top: 10),
                          decoration: BoxDecoration(
                            color: cor,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(14),
                            ),
                            border: Border.all(
                              color: FraseColors.tinta,
                              width: 3,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: FraseColors.tinta,
                                offset: Offset(4, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            '$posicaoº',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        _scoreboard(),
        const SizedBox(height: 18),
        if (widget.isHost)
          _FraseButton(
            label: 'Jogar de novo na mesma sala',
            icon: Icons.replay,
            onPressed: () => widget.onAction({'kind': 'jogar_de_novo'}),
          )
        else
          const Text(
            'Esperando o anfitrião decidir se joga de novo…',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
      ],
    );
  }
}
