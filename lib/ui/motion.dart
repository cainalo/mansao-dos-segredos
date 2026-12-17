/// Motion compartilhado da Turmora.
///
/// Uma única linguagem de movimento para o app inteiro — catálogo, sala,
/// lobby e as viradas de fase dos jogos — para nada parecer colado de
/// outro produto:
///
/// * entradas sobem poucos pixels e desvanecem (`easeOutCubic`), nunca
///   saltam nem giram;
/// * toques comprimem levemente o elemento (escala ~0.97) com um toque
///   háptico discreto, como um botão físico;
/// * trocas de estado (jogador entrou, ficou pronto, sala abriu) usam
///   crossfade + deslocamento curto, sem corte seco;
/// * tudo respeita "reduzir movimento" do sistema: sem deslocamento,
///   durações mínimas e nada de loop decorativo.
///
/// Os jogos devem reutilizar [TurmoraPhaseTransition] (ou
/// [showTurmoraPhaseTransition]) nas viradas de fase em vez de criar
/// transições próprias. A API antiga de `transitions.dart`
/// (`VideoTransition`/`AmbientVideoBackground`) continua válida.
library;

import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// Tokens de movimento. Durações curtas de propósito: a noite de jogos
/// pede ritmo, não espera.
abstract final class TurmoraMotion {
  /// Feedback de toque (compressão do elemento).
  static const press = Duration(milliseconds: 130);

  /// Microinteração de estado (pílula, ícone, número).
  static const micro = Duration(milliseconds: 240);

  /// Entrada de um elemento na tela.
  static const entrance = Duration(milliseconds: 520);

  /// Troca de tela.
  static const page = Duration(milliseconds: 380);
  static const pageReverse = Duration(milliseconds: 260);

  /// Troca de conteúdo dentro da mesma tela (lobby, QR, formulário).
  static const swap = Duration(milliseconds: 340);

  /// Atraso entre itens de uma entrada escalonada.
  static const staggerStep = Duration(milliseconds: 55);

  /// Teto do escalonamento: itens além disto entram juntos, para a
  /// rolagem longa do catálogo não virar uma fila de animações.
  static const staggerMaxIndex = 8;

  static const curve = Curves.easeOutCubic;
  static const curveIn = Curves.easeInCubic;
  static const curveSpring = Curves.easeOutBack;

  /// Verdadeiro quando o sistema pede movimento reduzido.
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  static Duration duration(BuildContext context, Duration normal) =>
      reduced(context) ? Duration.zero : normal;

  static Duration staggerDelay(BuildContext context, int index) {
    if (reduced(context) || index <= 0) return Duration.zero;
    final capped = index > staggerMaxIndex ? staggerMaxIndex : index;
    return staggerStep * capped;
  }
}

/// Rota padrão da Turmora: a tela nova sobe um pouco, ganha escala
/// mínima e desvanece por cima da anterior. Use em vez de
/// `MaterialPageRoute` nas telas gerais e ao abrir um jogo.
PageRoute<T> turmoraRoute<T>(
  Widget child, {
  bool fullscreenDialog = false,
  RouteSettings? settings,
}) {
  return PageRouteBuilder<T>(
    settings: settings,
    fullscreenDialog: fullscreenDialog,
    transitionDuration: TurmoraMotion.page,
    reverseTransitionDuration: TurmoraMotion.pageReverse,
    pageBuilder: (_, _, _) => child,
    transitionsBuilder: (context, animation, secondary, child) {
      if (TurmoraMotion.reduced(context)) {
        return FadeTransition(opacity: animation, child: child);
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: TurmoraMotion.curve,
        reverseCurve: TurmoraMotion.curveIn,
      );
      // A tela que fica para trás recua de leve: profundidade sem custo.
      final receding = Tween<double>(
        begin: 1,
        end: 0.985,
      ).animate(CurvedAnimation(parent: secondary, curve: TurmoraMotion.curve));
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.035),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
            child: ScaleTransition(scale: receding, child: child),
          ),
        ),
      );
    },
  );
}

/// A mesma transição para rotas `MaterialPageRoute` já existentes
/// (inclusive as internas dos jogos), via `pageTransitionsTheme`.
class TurmoraPageTransitionsBuilder extends PageTransitionsBuilder {
  const TurmoraPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (TurmoraMotion.reduced(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: TurmoraMotion.curve,
      reverseCurve: TurmoraMotion.curveIn,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Entrada escalonada de um item: sobe, desvanece e assenta.
/// [index] é a posição visual na lista; o atraso tem teto
/// ([TurmoraMotion.staggerMaxIndex]) para não atrasar a leitura.
class TurmoraEntrance extends StatefulWidget {
  const TurmoraEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.offsetY = 22,
    this.duration = TurmoraMotion.entrance,
  });

  final Widget child;
  final int index;
  final double offsetY;
  final Duration duration;

  @override
  State<TurmoraEntrance> createState() => _TurmoraEntranceState();
}

class _TurmoraEntranceState extends State<TurmoraEntrance> {
  Timer? _timer;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    // O atraso é resolvido no primeiro frame, quando já há MediaQuery.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final delay = TurmoraMotion.staggerDelay(context, widget.index);
      if (delay == Duration.zero) {
        setState(() => _shown = true);
      } else {
        _timer = Timer(delay, () {
          if (mounted) setState(() => _shown = true);
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = TurmoraMotion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: _shown ? 1 : 0),
      duration: reduced ? Duration.zero : widget.duration,
      curve: TurmoraMotion.curve,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, reduced ? 0 : widget.offsetY * (1 - value)),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Feedback físico de toque: comprime o filho enquanto o dedo está
/// sobre ele, sem roubar o gesto de quem trata o toque (InkWell etc.).
/// Envolva botões, cartões e pílulas tocáveis.
class TurmoraPressable extends StatefulWidget {
  const TurmoraPressable({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = 0.97,
    this.haptic = true,
  });

  final Widget child;
  final bool enabled;
  final double scale;

  /// Toque háptico leve ao pressionar. Desligue em itens repetidos
  /// em sequência rápida (teclados, grades de escolha).
  final bool haptic;

  @override
  State<TurmoraPressable> createState() => _TurmoraPressableState();
}

class _TurmoraPressableState extends State<TurmoraPressable> {
  bool _pressed = false;

  void _set(bool value) {
    if (!widget.enabled || _pressed == value || !mounted) return;
    setState(() => _pressed = value);
    if (value && widget.haptic) HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = TurmoraMotion.reduced(context);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed && !reduced ? widget.scale : 1,
        duration: TurmoraMotion.press,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Troca de conteúdo na mesma tela sem corte seco: o que sai desvanece
/// e desce um pouco; o que entra sobe. Dê uma [ValueKey] distinta a
/// cada estado do filho (ex.: `ValueKey('qr-entrar')`).
class TurmoraAnimatedSwap extends StatelessWidget {
  const TurmoraAnimatedSwap({
    super.key,
    required this.child,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final reduced = TurmoraMotion.reduced(context);
    return AnimatedSwitcher(
      duration: reduced ? Duration.zero : TurmoraMotion.swap,
      switchInCurve: TurmoraMotion.curve,
      switchOutCurve: TurmoraMotion.curveIn,
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      transitionBuilder: (child, animation) {
        if (reduced) {
          return FadeTransition(opacity: animation, child: child);
        }
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Número que rola ao mudar (contagem de jogadores, prontos, pontos).
class TurmoraAnimatedNumber extends StatelessWidget {
  const TurmoraAnimatedNumber({
    super.key,
    required this.value,
    this.style,
    this.suffix = '',
  });

  final int value;
  final TextStyle? style;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: TurmoraMotion.duration(context, TurmoraMotion.micro),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.35),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Text('$value$suffix', key: ValueKey<int>(value), style: style),
    );
  }
}

/// Ponto "ao vivo" que pulsa devagar. Para de pulsar com movimento
/// reduzido — vira só um ponto aceso.
class TurmoraPulseDot extends StatefulWidget {
  const TurmoraPulseDot({super.key, required this.color, this.size = 7});

  final Color color;
  final double size;

  @override
  State<TurmoraPulseDot> createState() => _TurmoraPulseDotState();
}

class _TurmoraPulseDotState extends State<TurmoraPulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TurmoraMotion.reduced(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.25 + 0.4 * t),
                blurRadius: 4 + 7 * t,
                spreadRadius: 1.5 * t,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Virada de fase reutilizável pelos jogos: cena curta em tela cheia
/// (vídeo mudo opcional, pôster ou gradiente da identidade do jogo),
/// título grande, barra de progresso discreta e toque para pular.
///
/// Dois jeitos de usar:
///
/// 1. Como tela: `showTurmoraPhaseTransition(context, title: 'Noite',
///    videoAsset: 'assets/videos/noite.mp4')` — o Future completa
///    quando a cena termina ou é pulada.
/// 2. Embutida: passe [child] com a próxima fase; ao terminar, a cena
///    desvanece e revela o filho, chamando [onDone] uma única vez.
///
/// Nunca segura o jogo: vídeo que falha cai para o pôster/gradiente e
/// o relógio de segurança sempre avança. Com movimento reduzido a
/// cena vira um cartão estático curto, ainda pulável.
class TurmoraPhaseTransition extends StatefulWidget {
  const TurmoraPhaseTransition({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.accent = const Color(0xFFFFC83D),
    this.colors = const [Color(0xFF211744), Color(0xFF120D2B)],
    this.videoAsset,
    this.posterAsset,
    this.duration = const Duration(milliseconds: 3200),
    this.skippable = true,
    this.showProgress = true,
    this.onDone,
    this.child,
  });

  /// Nome da fase ("Noite", "Votação", "Resultados"...).
  final String title;

  /// Rótulo curto acima do título ("RODADA 3", "CIDADE DORME"...).
  final String? eyebrow;
  final String? subtitle;

  /// Cor de destaque do jogo (barra, rótulo, pílula de pular).
  final Color accent;

  /// Gradiente de fundo quando não há vídeo/pôster (ou eles falham).
  final List<Color> colors;

  /// Vídeo mudo em tela cheia, ex.: `assets/videos/noite.mp4`.
  final String? videoAsset;

  /// Imagem de fundo quando não há vídeo.
  final String? posterAsset;

  /// Tempo máximo da cena; vídeo mais curto termina antes.
  final Duration duration;
  final bool skippable;
  final bool showProgress;

  /// Chamado uma única vez, ao terminar ou pular.
  final VoidCallback? onDone;

  /// Próxima fase, revelada ao fim da cena. Sem filho, a cena apenas
  /// chama [onDone] (quem chamou troca a tela).
  final Widget? child;

  @override
  State<TurmoraPhaseTransition> createState() => _TurmoraPhaseTransitionState();
}

class _TurmoraPhaseTransitionState extends State<TurmoraPhaseTransition>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _video;
  Timer? _safety;
  late final AnimationController _progress;
  bool _videoReady = false;
  bool _finished = false;
  bool _revealed = false;

  Duration get _effectiveDuration {
    if (!TurmoraMotion.reduced(context)) return widget.duration;
    // Cartão estático e curto, mas tempo de ler o título.
    return widget.duration < const Duration(milliseconds: 1100)
        ? widget.duration
        : const Duration(milliseconds: 1100);
  }

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(vsync: this, duration: widget.duration);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start() {
    if (!mounted || _finished) return;
    final total = _effectiveDuration;
    _progress.duration = total;
    _progress.forward();
    _safety = Timer(total, _finish);
    final asset = widget.videoAsset;
    if (asset != null && !TurmoraMotion.reduced(context)) {
      final controller = VideoPlayerController.asset(asset)
        ..addListener(_onVideoTick);
      _video = controller;
      controller
          .initialize()
          .then((_) {
            if (!mounted || _finished) return;
            controller.setVolume(0);
            controller.play();
            setState(() => _videoReady = true);
          })
          .catchError((_) {
            // Sem vídeo, pôster/gradiente já estão de fundo.
          });
    }
  }

  void _onVideoTick() {
    final video = _video;
    if (video == null || !video.value.isInitialized) return;
    final remaining = video.value.duration - video.value.position;
    if (video.value.isCompleted ||
        remaining <= const Duration(milliseconds: 150)) {
      _finish();
    }
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    _safety?.cancel();
    _progress.stop();
    _video?.pause();
    if (widget.child != null) {
      setState(() => _revealed = true);
    }
    widget.onDone?.call();
  }

  @override
  void dispose() {
    _safety?.cancel();
    _progress.dispose();
    _video?.removeListener(_onVideoTick);
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = _buildScene(context);
    final child = widget.child;
    if (child == null) return scene;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        IgnorePointer(
          ignoring: _revealed,
          child: AnimatedOpacity(
            opacity: _revealed ? 0 : 1,
            duration: TurmoraMotion.duration(context, TurmoraMotion.swap),
            curve: TurmoraMotion.curve,
            child: scene,
          ),
        ),
      ],
    );
  }

  Widget _buildScene(BuildContext context) {
    final reduced = TurmoraMotion.reduced(context);
    final video = _video;
    return Semantics(
      liveRegion: true,
      label: [?widget.eyebrow, widget.title, ?widget.subtitle].join('. '),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.skippable ? _finish : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: widget.colors,
                ),
              ),
            ),
            if (widget.posterAsset != null)
              Image.asset(
                widget.posterAsset!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            if (_videoReady && video != null)
              AnimatedOpacity(
                opacity: _videoReady ? 1 : 0,
                duration: TurmoraMotion.micro,
                child: FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: video.value.size.width,
                    height: video.value.size.height,
                    child: VideoPlayer(video),
                  ),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.32),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.72),
                  ],
                  stops: const [0, 0.45, 1],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 24, 28, 30),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (widget.eyebrow != null) ...[
                      TurmoraEntrance(
                        index: 0,
                        child: Text(
                          widget.eyebrow!.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: widget.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TurmoraEntrance(
                      index: 1,
                      offsetY: 16,
                      child: Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFFFF8EB),
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          height: 1.02,
                          letterSpacing: -0.8,
                          shadows: [
                            Shadow(color: Colors.black54, blurRadius: 18),
                          ],
                        ),
                      ),
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 10),
                      TurmoraEntrance(
                        index: 2,
                        offsetY: 12,
                        child: Text(
                          widget.subtitle!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 15,
                            height: 1.4,
                            shadows: const [
                              Shadow(color: Colors.black54, blurRadius: 12),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    if (widget.skippable)
                      TurmoraEntrance(
                        index: 3,
                        offsetY: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.34),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: widget.accent.withValues(alpha: 0.55),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.touch_app_rounded,
                                size: 15,
                                color: Color(0xFFFFF8EB),
                              ),
                              SizedBox(width: 7),
                              Text(
                                'Toque para continuar',
                                style: TextStyle(
                                  color: Color(0xFFFFF8EB),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (widget.showProgress && !reduced) ...[
                      const SizedBox(height: 18),
                      SizedBox(
                        width: 132,
                        child: AnimatedBuilder(
                          animation: _progress,
                          builder: (context, _) => ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: _progress.value,
                              minHeight: 4,
                              color: widget.accent,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.18,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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

/// Mostra a virada de fase em tela cheia e completa quando ela termina
/// ou é pulada. É o jeito recomendado de ligar a transição num jogo:
///
/// ```dart
/// await showTurmoraPhaseTransition(
///   context,
///   eyebrow: 'Cidade Dorme',
///   title: 'A noite caiu',
///   subtitle: 'Fechem os olhos...',
///   videoAsset: 'assets/videos/noite.mp4',
///   accent: TurmoraColors.yellow,
/// );
/// ```
Future<void> showTurmoraPhaseTransition(
  BuildContext context, {
  required String title,
  String? eyebrow,
  String? subtitle,
  Color accent = const Color(0xFFFFC83D),
  List<Color> colors = const [Color(0xFF211744), Color(0xFF120D2B)],
  String? videoAsset,
  String? posterAsset,
  Duration duration = const Duration(milliseconds: 3200),
  bool skippable = true,
}) {
  final completer = Completer<void>();
  Navigator.of(context)
      .push(
        PageRouteBuilder<void>(
          opaque: true,
          transitionDuration: TurmoraMotion.page,
          reverseTransitionDuration: TurmoraMotion.pageReverse,
          pageBuilder: (routeContext, _, _) => Scaffold(
            backgroundColor: colors.last,
            body: TurmoraPhaseTransition(
              title: title,
              eyebrow: eyebrow,
              subtitle: subtitle,
              accent: accent,
              colors: colors,
              videoAsset: videoAsset,
              posterAsset: posterAsset,
              duration: duration,
              skippable: skippable,
              onDone: () {
                if (!completer.isCompleted) completer.complete();
                if (Navigator.of(routeContext).canPop()) {
                  Navigator.of(routeContext).pop();
                }
              },
            ),
          ),
          transitionsBuilder: (context, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      )
      .then((_) {
        if (!completer.isCompleted) completer.complete();
      });
  return completer.future;
}
