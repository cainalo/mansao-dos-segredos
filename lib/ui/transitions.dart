/// Vídeos curtos de transição, em pintura clássica escura, para os
/// momentos de virada da partida: abertura, noite, manhã, tensão e
/// perseguição final. São mudos, sem controles, puláveis com um toque e
/// avançam sozinhos; se o vídeo falhar, a capa estática assume sem travar
/// o fluxo. A troca de celular usa o vídeo da vela como fundo ambiente
/// em loop, sem atrasar a passagem nem mostrar informação secreta.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'motion.dart';
import 'theme.dart';

enum TransitionVideo {
  abertura('assets/videos/abertura.mp4'),
  passeCelular('assets/videos/passe-o-celular.mp4'),
  noite('assets/videos/noite.mp4'),
  manha('assets/videos/manha.mp4'),
  tensao('assets/videos/tensao.mp4'),
  perseguicao('assets/videos/perseguicao.mp4');

  const TransitionVideo(this.asset);
  final String asset;
}

/// Transição em tela cheia: vídeo mudo com o título da fase por cima,
/// toque para pular e avanço automático ao fim do clipe.
class VideoTransition extends StatefulWidget {
  const VideoTransition({
    super.key,
    required this.video,
    required this.title,
    this.subtitle,
    required this.onDone,
  });

  final TransitionVideo video;
  final String title;
  final String? subtitle;
  final VoidCallback onDone;

  @override
  State<VideoTransition> createState() => _VideoTransitionState();
}

class _VideoTransitionState extends State<VideoTransition> {
  late final VideoPlayerController _controller;
  Timer? _safety;
  bool _ready = false;
  bool _failed = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(widget.video.asset)
      ..addListener(_onTick);
    // Nunca segura o jogo: mesmo se algo der errado, avança.
    _safety = Timer(const Duration(milliseconds: 4800), _finish);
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
          _safety = Timer(const Duration(milliseconds: 1400), _finish);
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
          const ColoredBox(color: MansaoColors.background),
          if (_ready && !_failed)
            AnimatedOpacity(
              opacity: _ready ? 1 : 0,
              duration: TurmoraMotion.micro,
              child: FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: _controller.value.size.width,
                  height: _controller.value.size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            )
          else
            Image.asset('assets/images/capa.webp', fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  MansaoColors.background.withValues(alpha: 0.35),
                  Colors.transparent,
                  MansaoColors.background.withValues(alpha: 0.88),
                ],
                stops: const [0, 0.45, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 36),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TurmoraEntrance(
                    index: 1,
                    offsetY: 16,
                    child: Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 38,
                        letterSpacing: 1.2,
                        color: MansaoColors.goldLight,
                        shadows: [Shadow(color: Colors.black, blurRadius: 18)],
                      ),
                    ),
                  ),
                  if (widget.subtitle != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      widget.subtitle!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 16.5,
                        color: MansaoColors.ivory,
                        shadows: [Shadow(color: Colors.black, blurRadius: 12)],
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                  const GlassPill(
                    icon: Icons.touch_app,
                    label: 'Toque para pular',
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

/// Fundo ambiente em loop (vela tremulando) para a tela de passar o
/// celular: imersivo, sem controles e sem atrasar a troca de jogador.
/// Se o vídeo falhar, a capa estática assume.
class AmbientVideoBackground extends StatefulWidget {
  const AmbientVideoBackground({
    super.key,
    required this.video,
    required this.child,
  });

  final TransitionVideo video;
  final Widget child;

  @override
  State<AmbientVideoBackground> createState() => _AmbientVideoBackgroundState();
}

class _AmbientVideoBackgroundState extends State<AmbientVideoBackground> {
  late final VideoPlayerController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(widget.video.asset);
    _controller
        .initialize()
        .then((_) {
          if (!mounted) return;
          _controller.setVolume(0);
          _controller.setLooping(true);
          _controller.play();
          setState(() => _ready = true);
        })
        .catchError((_) {
          // Sem vídeo, a capa estática já está de fundo.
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
        Image.asset(
          'assets/images/capa.webp',
          fit: BoxFit.cover,
          opacity: const AlwaysStoppedAnimation(0.5),
        ),
        if (_ready)
          AnimatedOpacity(
            opacity: _ready ? 1 : 0,
            duration: const Duration(milliseconds: 600),
            child: FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: _controller.value.size.width,
                height: _controller.value.size.height,
                child: VideoPlayer(_controller),
              ),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                MansaoColors.background.withValues(alpha: 0.45),
                MansaoColors.background.withValues(alpha: 0.25),
                MansaoColors.background.withValues(alpha: 0.82),
              ],
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}
