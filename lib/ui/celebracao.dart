/// Celebração vetorial da Turmora: confete de partículas desenhado em
/// código (pacote `confetti`, MIT — ver CREDITOS.md), sem imagem de IA.
/// Usado nos pódios/fins de partida; dispara uma vez ao aparecer e não
/// captura toque.
library;

import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

class ConfeteTurmora extends StatefulWidget {
  const ConfeteTurmora({
    super.key,
    required this.child,
    this.cores = const [
      Color(0xFFFFC53D),
      Color(0xFFFF6B6B),
      Color(0xFF2EC4B6),
      Color(0xFF7B61FF),
      Color(0xFFFF8FAB),
    ],
  });

  final Widget child;
  final List<Color> cores;

  @override
  State<ConfeteTurmora> createState() => _ConfeteTurmoraState();
}

class _ConfeteTurmoraState extends State<ConfeteTurmora> {
  late final ConfettiController _controller = ConfettiController(
    duration: const Duration(seconds: 2),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.play();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child.animate().fadeIn(duration: 450.ms).slideY(begin: 0.04, end: 0, duration: 450.ms, curve: Curves.easeOut),
        IgnorePointer(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _controller,
              blastDirection: math.pi / 2,
              blastDirectionality: BlastDirectionality.explosive,
              emissionFrequency: 0.04,
              numberOfParticles: 24,
              maxBlastForce: 18,
              minBlastForce: 6,
              gravity: 0.22,
              colors: widget.cores,
              shouldLoop: false,
            ),
          ),
        ),
      ],
    );
  }
}
