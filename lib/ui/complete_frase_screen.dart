/// **Complete a frase** — telas do jogo, com direção artística própria.
///
/// Arte do jogo: **cartazes tipográficos coloridos levados ao máximo**.
/// Letras grandes e expressivas, paleta vibrante (amarelo, rosa choque,
/// turquesa, laranja, verde, azul) sobre roxo profundo, cards como
/// cartazes de papel creme com borda grossa de tinta, sombra dura
/// deslocada e leve rotação de cartaz colado na parede. Confetes e
/// formas geométricas desenhados em código completam o fundo.
///
/// Direção **cinematográfica**: um palco/estúdio recorrente em camadas
/// (cenário com parallax sutil, cortinas, holofotes que varrem o palco,
/// fileira de lâmpadas de marquise, chão com reflexo de luz e vinheta),
/// vinheta de abertura com o apresentador, chamadas de quadro com luz e
/// movimento, suspense com a luz baixa e celebração com o palco aceso.
/// Tudo respeita movimento reduzido (palco parado, sem vídeo segurando a
/// tela) e celular fraco (um único relógio de animação, pintura barata
/// isolada em [RepaintBoundary], conteúdo fora do ciclo de animação).
///
/// A partida é um **programa de TV com quadros**: cada rodada é um
/// desafio diferente, anunciado pelo Turi em cartaz grande (nome do
/// quadro, regra em uma frase e prompt em destaque), em ordem crescente
/// de diversão, com quadro final especial valendo mais. A tela renderiza
/// qualquer desafio genericamente a partir da visão do anfitrião
/// (nome, regra, prompt, categoria/clima, tempo e limite de caracteres),
/// mudando cor e ícone por quadro sem perder a arte de cartazes. Sem
/// desafio na visão, um quadro padrão de completar a frase assume.
///
/// O Turi apresenta cada fase como num programa de TV (chamada curta,
/// sem bloquear), os vídeos existentes (abertura, escrita, votação,
/// resultados e pódio) entram como transições puláveis com capa
/// estática de reserva, e o som usa o clima "cartaz" com efeitos nos
/// momentos certos. Uma coisa por vez na tela: textos curtos, cards
/// grandes e hierarquia clara em todas as fases.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../game/complete_frase_engine.dart';
import '../multiplayer/complete_frase_adapter.dart';
import '../services/sound_service.dart';
import 'game_guide.dart';
import 'host_presenter.dart';
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'motion.dart';
import 'player_avatar.dart';
import 'solo_frase_screen.dart';

/// Paleta própria do Complete a frase.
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

/// Despacha a visão da sala para a tela do jogo. O Complete a frase é o
/// único jogo do Turmora nesta fase: qualquer outra visão cai numa tela
/// de espera no mesmo estilo, sem quebrar a sala.
Widget buildRoomGameView({
  required Map<String, Object?> view,
  required void Function(Map<String, Object?> action) onAction,
  required bool isHost,
}) {
  if (view['gameId'] == 'complete-a-frase') {
    return CompleteFraseView(view: view, onAction: onAction, isHost: isHost);
  }
  return const _WaitingPoster(
    title: 'Aguardando a sala…',
    body: 'O jogo já vai começar. Segura essa emoção!',
  );
}

// ---------------------------------------------------------------------------
// Fundo e componentes de cartaz
// ---------------------------------------------------------------------------

/// Luz do palco em cada momento do programa: normal durante o jogo,
/// baixa no suspense da revelação e acesa na celebração do pódio.
enum _StageLight { normal, suspense, celebracao }

/// Palco/estúdio recorrente do programa, em camadas com profundidade:
/// cenário da cena com parallax sutil, formas de cartaz, cortinas nas
/// laterais, holofotes animados varrendo o palco, lâmpadas de marquise,
/// reflexo de luz no chão e vinheta cinematográfica nas bordas.
///
/// Desempenho: um único controlador lento (14 s, ida e volta) pinta só
/// as camadas de fundo dentro de um [RepaintBoundary]; o conteúdo fica
/// fora do ciclo de animação. Com movimento reduzido o palco fica
/// parado (luz fixa, sem parallax).
class _FraseBackground extends StatefulWidget {
  const _FraseBackground({
    required this.child,
    this.cena,
    this.accent = FraseColors.rosa,
    this.light = _StageLight.normal,
  });

  final Widget child;

  /// Cena do momento (escrita/votação/resultados/pódio); sem cena vale
  /// a arte de fundo do jogo.
  final String? cena;

  /// Cor do holofote central (a cor do quadro/fase).
  final Color accent;
  final _StageLight light;

  @override
  State<_FraseBackground> createState() => _FraseBackgroundState();
}

class _FraseBackgroundState extends State<_FraseBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TurmoraMotion.reduced(context)) {
      _controller.stop();
      _controller.value = 0.5;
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
    final suspense = widget.light == _StageLight.suspense;
    final celebracao = widget.light == _StageLight.celebracao;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: suspense
                  ? const [Color(0xFF24104A), Color(0xFF150830)]
                  : const [FraseColors.fundoClaro, FraseColors.fundo],
            ),
          ),
        ),
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;
                final sway = math.sin(t * math.pi * 2);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // Cenário ao fundo, deslizando devagar (parallax).
                    Transform.translate(
                      offset: Offset(sway * 10, math.cos(t * math.pi * 2) * 5),
                      child: Transform.scale(
                        scale: 1.07,
                        child: Image.asset(
                          widget.cena ?? '$_imagens/fundo.webp',
                          fit: BoxFit.cover,
                          cacheWidth: 900,
                          opacity: AlwaysStoppedAnimation(
                            suspense
                                ? 0.26
                                : celebracao
                                ? 0.5
                                : 0.4,
                          ),
                          errorBuilder: (context, error, stack) =>
                              const SizedBox.shrink(),
                        ),
                      ),
                    ),
                    const Positioned.fill(
                      child: CustomPaint(painter: _ShapesPainter()),
                    ),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _StagePainter(
                          t: t,
                          accent: widget.accent,
                          light: widget.light,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// Pintura do palco: cortinas, holofotes, marquise, chão e vinheta.
/// Barata de propósito (poucas dezenas de formas, sem blur pesado).
class _StagePainter extends CustomPainter {
  const _StagePainter({
    required this.t,
    required this.accent,
    required this.light,
  });

  /// Fase da animação lenta do palco (0–1, ida e volta).
  final double t;
  final Color accent;
  final _StageLight light;

  @override
  void paint(Canvas canvas, Size size) {
    final suspense = light == _StageLight.suspense;
    final celebracao = light == _StageLight.celebracao;
    final sway = math.sin(t * math.pi * 2);
    final beamAlpha = suspense
        ? 0.10
        : celebracao
        ? 0.24
        : 0.17;

    // Holofotes: dois laterais cruzando o palco e um central na cor da
    // fase, todos balançando devagar em fases diferentes.
    void beam(Offset source, double targetX, Color color, double alpha) {
      final floorY = size.height * 0.94;
      final spread = size.width * 0.20;
      final path = Path()
        ..moveTo(source.dx, source.dy)
        ..lineTo(targetX - spread, floorY)
        ..lineTo(targetX + spread, floorY)
        ..close();
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.25),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      canvas.drawPath(path, paint);
      // Poça de luz no chão onde o feixe pousa.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(targetX, floorY),
          width: spread * 2,
          height: 26,
        ),
        Paint()..color = color.withValues(alpha: alpha * 0.55),
      );
      // Fonte do holofote.
      canvas.drawCircle(
        source,
        7,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        source,
        13,
        Paint()..color = color.withValues(alpha: 0.35),
      );
    }

    beam(
      Offset(size.width * 0.06, -6),
      size.width * (0.62 + sway * 0.10),
      FraseColors.turquesa,
      beamAlpha,
    );
    beam(
      Offset(size.width * 0.94, -6),
      size.width * (0.38 - sway * 0.10),
      FraseColors.rosa,
      beamAlpha,
    );
    beam(
      Offset(size.width * 0.5, -10),
      size.width * (0.5 + sway * 0.05),
      accent,
      beamAlpha * 1.25,
    );

    // Cortinas laterais com dobras, enquadrando o palco.
    void curtain(bool left) {
      final w = size.width * 0.085;
      final path = Path();
      if (left) {
        path
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..quadraticBezierTo(w * 0.45, size.height * 0.5, w * 0.8, size.height)
          ..lineTo(0, size.height)
          ..close();
      } else {
        path
          ..moveTo(size.width, 0)
          ..lineTo(size.width - w, 0)
          ..quadraticBezierTo(
            size.width - w * 0.45,
            size.height * 0.5,
            size.width - w * 0.8,
            size.height,
          )
          ..lineTo(size.width, size.height)
          ..close();
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF5B1030)
              .withValues(alpha: suspense ? 0.75 : 0.55),
      );
      final fold = Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..strokeWidth = 3;
      for (var i = 1; i <= 3; i++) {
        final x = left ? w * i / 3.4 : size.width - w * i / 3.4;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), fold);
      }
    }

    curtain(true);
    curtain(false);

    // Lâmpadas de marquise no topo, acendendo em alternância.
    const bulbs = 16;
    for (var i = 0; i < bulbs; i++) {
      final x = size.width * (i + 0.5) / bulbs;
      final lit = (i + (t * 8).floor()).isEven;
      final color = FraseColors.acento(i);
      canvas.drawCircle(
        Offset(x, 12),
        lit ? 5.5 : 4,
        Paint()..color = color.withValues(alpha: lit ? 0.95 : 0.35),
      );
      if (lit) {
        canvas.drawCircle(
          Offset(x, 12),
          11,
          Paint()..color = color.withValues(alpha: 0.22),
        );
      }
    }

    // Vinheta cinematográfica: bordas escurecem, centro respira.
    final vignette = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 1.05,
        colors: [
          Colors.transparent,
          Colors.black.withValues(alpha: suspense ? 0.52 : 0.38),
        ],
        stops: const [0.55, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);
  }

  @override
  bool shouldRepaint(_StagePainter old) =>
      old.t != t || old.accent != accent || old.light != light;
}

/// Faixas de cinema (letterbox) que entram deslizando: abertura,
/// chamada de quadro e revelação ganham cara de filme.
class _Letterbox extends StatelessWidget {
  const _Letterbox({this.height = 34});

  final double height;

  @override
  Widget build(BuildContext context) {
    final reduced = TurmoraMotion.reduced(context);
    Widget bar(bool top) => Positioned(
      left: 0,
      right: 0,
      top: top ? 0 : null,
      bottom: top ? null : 0,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: reduced ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => Container(
          height: height * value,
          color: Colors.black.withValues(alpha: 0.92),
        ),
      ),
    );
    return Stack(children: [bar(true), bar(false)]);
  }
}

// ---------------------------------------------------------------------------
// Personalização do jogador (avatar + cor)
// ---------------------------------------------------------------------------

/// Avatar do jogador com a cor escolhida, a partir do perfil que a
/// visão expõe (`avatarId`/`corId` em jogadores, placar e resultados,
/// enriquecidos pela sala; reserva graciosa: sem perfil na visão, o
/// [PlayerAvatar] cai no personagem/cor padrão e nada quebra).
///
/// É o ponto único de personalização da tela: respostas reveladas,
/// placar, pódio e chips de status desenham o jogador por aqui, com
/// anel dourado opcional para o destaque (campeão, mais votada).
class _PlayerBadge extends StatelessWidget {
  const _PlayerBadge({
    required this.nome,
    this.avatarId,
    this.corId,
    this.size = 36,
    this.robo = false,
    this.ring = false,
  });

  factory _PlayerBadge.fromMap(
    Map<String, Object?> entry, {
    double size = 36,
    bool ring = false,
  }) {
    return _PlayerBadge(
      nome: '${entry['nome'] ?? entry['autor'] ?? '?'}',
      avatarId: entry['avatarId'] as String?,
      corId: entry['corId'] as String?,
      size: size,
      robo: entry['robo'] == true,
      ring: ring,
    );
  }

  final String nome;
  final String? avatarId;
  final String? corId;
  final double size;
  final bool robo;

  /// Anel dourado de destaque (campeão do pódio, resposta vencedora).
  final bool ring;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Avatar de $nome',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: ring ? FraseColors.amarelo : FraseColors.tinta,
            width: ring ? 3.5 : 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: ring
                  ? FraseColors.amarelo.withValues(alpha: 0.75)
                  : FraseColors.tinta,
              offset: ring ? Offset.zero : const Offset(2.5, 2.5),
              blurRadius: ring ? 16 : 0,
            ),
          ],
        ),
        child: ClipOval(
          child: PlayerAvatar(
            avatarId: robo ? 'robo' : avatarId ?? '',
            corId: robo ? 'roxo' : corId ?? '',
            size: size,
          ),
        ),
      ),
    );
  }
}

/// Nome bonito do modo de partida a partir do id do contrato
/// (`classico`, `polemica`, `familia`, `relampago`, `maratona`).
String _modoLabel(String? id) => switch (id?.trim().toLowerCase()) {
  'polemica' => 'Polêmica',
  'familia' => 'Família',
  'relampago' => 'Relâmpago',
  'maratona' => 'Maratona',
  _ => 'Clássico',
};

/// Formas decorativas fixas de cartaz: anéis, triângulos e confetes
/// translúcidos espalhados pelas bordas, sem competir com o conteúdo.
class _ShapesPainter extends CustomPainter {
  const _ShapesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final random = math.Random(7);
    for (var i = 0; i < 26; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final r = 4 + random.nextDouble() * 9;
      paint.color = FraseColors.acento(i).withValues(alpha: 0.16);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(random.nextDouble() * math.pi);
      switch (i % 3) {
        case 0:
          canvas.drawCircle(Offset.zero, r * 0.55, paint);
        case 1:
          canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: r * 1.7, height: r),
            paint,
          );
        default:
          final path = Path()
            ..moveTo(0, -r)
            ..lineTo(r, r)
            ..lineTo(-r, r)
            ..close();
          canvas.drawPath(path, paint);
      }
      canvas.restore();
    }
    // Anéis grandes nos cantos, como respingo de tinta do cartaz.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    ring.color = FraseColors.turquesa.withValues(alpha: 0.14);
    canvas.drawCircle(Offset(size.width + 40, -30), 110, ring);
    ring.color = FraseColors.rosa.withValues(alpha: 0.13);
    canvas.drawCircle(Offset(-50, size.height - 60), 130, ring);
  }

  @override
  bool shouldRepaint(_ShapesPainter old) => false;
}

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
        duration: TurmoraMotion.micro,
        curve: TurmoraMotion.curveSpring,
        child: Opacity(
          opacity: dimmed ? 0.55 : 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                // Sombra suave de profundidade + sombra dura de cartaz:
                // o card flutua sobre o palco.
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.38),
                  offset: const Offset(0, 12),
                  blurRadius: 20,
                ),
                BoxShadow(color: accent, offset: const Offset(6, 6)),
                if (selected)
                  BoxShadow(
                    color: accent.withValues(alpha: 0.55),
                    blurRadius: 22,
                    spreadRadius: 2,
                  ),
              ],
            ),
            child: Material(
              color: FraseColors.papel,
              borderRadius: radius,
              child: InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: AnimatedContainer(
                  duration: TurmoraMotion.micro,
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

/// Etiqueta adesiva: pílula colorida com borda de tinta e texto forte.
class _Sticker extends StatelessWidget {
  const _Sticker(this.label, {this.color = FraseColors.rosa, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final dark = color == FraseColors.amarelo || color == FraseColors.verde;
    final fg = dark ? FraseColors.tinta : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: FraseColors.tinta, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Botão grande estilo cartaz, com compressão de toque e efeito sonoro.
class _FraseButton extends StatelessWidget {
  const _FraseButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = FraseColors.rosa,
    this.sound = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final bool sound;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(999);
    final dark = color == FraseColors.amarelo || color == FraseColors.verde;
    final fg = dark ? FraseColors.tinta : Colors.white;
    return TurmoraPressable(
      enabled: enabled,
      scale: 0.965,
      child: Opacity(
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
              onTap: enabled
                  ? () {
                      if (sound) {
                        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                      }
                      onPressed!();
                    }
                  : null,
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
                      Icon(icon, size: 21, color: fg),
                      const SizedBox(width: 9),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                          color: fg,
                        ),
                      ),
                    ),
                  ],
                ),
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
    return TurmoraPressable(
      scale: 0.94,
      child: Material(
        color: selected ? color : FraseColors.papel,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
            onTap();
          },
          child: AnimatedContainer(
            duration: TurmoraMotion.micro,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: FraseColors.tinta, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: selected ? FraseColors.tinta : color,
                  offset: const Offset(3, 3),
                ),
              ],
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w900,
                color: selected ? Colors.white : FraseColors.tinta,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Título de cartaz: caixa alta, peso máximo e sombra dura de tinta.
TextStyle _posterTitle(double size, {Color color = FraseColors.amarelo}) {
  return TextStyle(
    fontSize: size,
    height: 1.04,
    fontWeight: FontWeight.w900,
    letterSpacing: 0.5,
    color: color,
    shadows: const [Shadow(color: FraseColors.tinta, offset: Offset(3, 3))],
  );
}

/// Contagem regressiva animada: número grande pulsante + barra que
/// esvazia e muda de cor conforme o tempo aperta.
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
    final reduced = TurmoraMotion.reduced(context);
    return Semantics(
      label: 'Faltam $seconds segundos',
      child: Row(
        children: [
          AnimatedScale(
            scale: reduced
                ? 1
                : seconds <= 5
                ? (seconds.isEven ? 1.24 : 1.08)
                : seconds <= 10 && seconds.isEven
                ? 1.16
                : 1,
            duration: const Duration(milliseconds: 280),
            curve: TurmoraMotion.curveSpring,
            child: AnimatedContainer(
              duration: TurmoraMotion.micro,
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: FraseColors.tinta, width: 3),
                boxShadow: const [
                  BoxShadow(color: FraseColors.tinta, offset: Offset(3, 3)),
                ],
              ),
              child: TurmoraAnimatedNumber(
                value: seconds,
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
                color: FraseColors.papel.withValues(alpha: 0.22),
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
                    widthFactor: value.clamp(0.0, 1.0),
                    child: ColoredBox(color: color),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra de progresso da turma: quantos já agiram, em cartaz.
class _CrowdProgress extends StatelessWidget {
  const _CrowdProgress({
    required this.done,
    required this.total,
    required this.label,
  });

  final int done;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) {
    final fraction = total <= 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            TurmoraAnimatedNumber(
              value: done,
              suffix: '/$total',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: FraseColors.amarelo,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Container(
          height: 12,
          decoration: BoxDecoration(
            color: FraseColors.papel.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: FraseColors.tinta, width: 2.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: fraction),
              duration: TurmoraMotion.swap,
              curve: TurmoraMotion.curve,
              builder: (context, value, _) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: value.clamp(0.0, 1.0),
                child: const ColoredBox(color: FraseColors.verde),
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
    if (TurmoraMotion.reduced(context)) return const SizedBox.shrink();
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
    for (var i = 0; i < 56; i++) {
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
      if (i % 4 == 0) {
        canvas.drawCircle(Offset.zero, w * 0.4, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// Chamada curta do Turi embutida na fase: avatar, fala do momento e a
/// regra ensinada na hora certa. Não bloqueia nada e pode ser dispensada.
class _TuriStrip extends StatefulWidget {
  const _TuriStrip({
    super.key,
    required this.moment,
    required this.seed,
    this.round,
    this.totalRounds,
    this.tip,
  });

  final HostMoment moment;
  final int seed;
  final int? round;
  final int? totalRounds;

  /// Dica de regra curta da fase, mostrada sob a fala quando presente.
  final String? tip;

  @override
  State<_TuriStrip> createState() => _TuriStripState();
}

class _TuriStripState extends State<_TuriStrip> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed || !HostPresenter.enabled) return const SizedBox.shrink();
    final line = HostLines.forMoment(
      widget.moment,
      family: HostFamily.cartaz,
      seed: widget.seed,
      gameTitle: 'Complete a frase',
      round: widget.round,
      totalRounds: widget.totalRounds,
    );
    return TurmoraEntrance(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TuriPortrait(mood: hostMoodForMoment(widget.moment)),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 34, 11),
              decoration: BoxDecoration(
                color: FraseColors.fundoClaro.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: FraseColors.turquesa.withValues(alpha: 0.65),
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(color: FraseColors.tinta, offset: Offset(4, 4)),
                ],
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${HostCharacter.name.toUpperCase()} · ${line.eyebrow}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                          color: FraseColors.amarelo,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        line.title,
                        style: const TextStyle(
                          fontSize: 15.5,
                          height: 1.2,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      if (widget.tip != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          widget.tip!,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Positioned(
                    top: -6,
                    right: -28,
                    child: IconButton(
                      tooltip: 'Dispensar o apresentador',
                      visualDensity: VisualDensity.compact,
                      iconSize: 16,
                      color: Colors.white.withValues(alpha: 0.7),
                      onPressed: () => setState(() => _dismissed = true),
                      icon: const Icon(Icons.close_rounded),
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

/// Retrato do Turi: arte do apresentador em moldura de cartaz, com o
/// avatar desenhado em código como reserva se a imagem faltar.
class _TuriPortrait extends StatelessWidget {
  const _TuriPortrait({required this.mood, this.size = 54});

  final HostMood mood;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: FraseColors.tinta, width: 2.5),
        boxShadow: const [
          BoxShadow(color: FraseColors.rosa, offset: Offset(3, 3)),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          '$_imagens/apresentador.webp',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stack) => TuriAvatar(
            size: size,
            mood: mood,
            family: HostFamily.cartaz,
            accent: FraseColors.rosa,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Vídeos no estilo do jogo
// ---------------------------------------------------------------------------

/// Transição de vídeo do Complete a frase: tela cheia, título de cartaz,
/// o Turi apresentando, barra de progresso, toque para pular, avanço
/// automático e capa estática de reserva. Nunca trava o fluxo.
class _FraseVideoTransition extends StatefulWidget {
  const _FraseVideoTransition({
    required this.asset,
    this.fallbackAsset,
    required this.fallbackImage,
    required this.title,
    required this.subtitle,
    required this.maxDuration,
    required this.onDone,
  });

  final String asset;

  /// Segundo vídeo tentado se o primeiro faltar (ex.: vinheta do
  /// apresentador cai para a abertura clássica, e dela para a cena).
  final String? fallbackAsset;

  /// Cena estática da fase, mostrada enquanto o vídeo carrega ou se falhar.
  final String fallbackImage;
  final String title;
  final String subtitle;
  final Duration maxDuration;
  final VoidCallback onDone;

  @override
  State<_FraseVideoTransition> createState() => _FraseVideoTransitionState();
}

class _FraseVideoTransitionState extends State<_FraseVideoTransition> {
  late VideoPlayerController _controller;
  Timer? _safety;
  bool _ready = false;
  bool _failed = false;
  bool _finished = false;
  bool _triedFallback = false;

  @override
  void initState() {
    super.initState();
    _safety = Timer(widget.maxDuration, _finish);
    _load(widget.asset);
  }

  void _load(String asset) {
    _controller = VideoPlayerController.asset(asset)..addListener(_onTick);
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
          final fallback = widget.fallbackAsset;
          if (fallback != null && !_triedFallback) {
            // Vinheta principal faltou: tenta o vídeo reserva antes de
            // cair para a cena estática. Nunca trava o fluxo.
            _triedFallback = true;
            _controller.removeListener(_onTick);
            _controller.dispose();
            _load(fallback);
            return;
          }
          setState(() => _failed = true);
          _safety?.cancel();
          _safety = Timer(const Duration(milliseconds: 1100), _finish);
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
      child: Semantics(
        button: true,
        label: '${widget.title}. Toque para continuar.',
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
              Image.asset(widget.fallbackImage, fit: BoxFit.cover),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    FraseColors.fundo.withValues(alpha: 0.3),
                    Colors.transparent,
                    FraseColors.fundo.withValues(alpha: 0.92),
                  ],
                  stops: const [0, 0.42, 1],
                ),
              ),
            ),
            const Positioned.fill(child: _Letterbox()),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 52, 24, 52),
                child: Column(
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: _Sticker(
                        'TURI APRESENTA',
                        color: FraseColors.turquesa,
                        icon: Icons.mic_rounded,
                      ),
                    ),
                    const Spacer(),
                    Transform.rotate(
                      angle: -0.02,
                      child: Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        style: _posterTitle(40),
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
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: FraseColors.papel,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: FraseColors.tinta,
                          width: 2.5,
                        ),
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
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: widget.maxDuration,
                        curve: Curves.linear,
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 5,
                          backgroundColor: Colors.white.withValues(alpha: 0.25),
                          valueColor: const AlwaysStoppedAnimation(
                            FraseColors.amarelo,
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
      ),
    );
  }
}

/// Faixa de vídeo ambiente em loop (fase de escrita), com capa de reserva.
class _AmbientBanner extends StatefulWidget {
  const _AmbientBanner({required this.asset});

  final String asset;
  static const double height = 96;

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
              Image.asset('$_imagens/cena-escrita.webp', fit: BoxFit.cover),
              if (_ready && !TurmoraMotion.reduced(context))
                FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
              const Positioned(
                left: 12,
                bottom: 10,
                child: _Sticker('VALENDO!', icon: Icons.bolt_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tela de espera em cartaz (sala ainda não começou / visão inesperada).
class _WaitingPoster extends StatelessWidget {
  const _WaitingPoster({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: FraseColors.tinta, offset: Offset(7, 7)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: _FraseBackground(
          cena: '$_imagens/cena-escrita.webp',
          accent: FraseColors.rosa,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const _TuriStrip(
                  moment: HostMoment.espera,
                  seed: 0,
                  tip:
                      'Confira seu avatar e sua cor: é assim que a turma '
                      'vai te reconhecer nas revelações e no pódio. '
                      'Quando a partida começar, a frase aparece aqui '
                      'para todo mundo ao mesmo tempo.',
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: _posterTitle(26),
                ),
                const SizedBox(height: 8),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
                const SizedBox(height: 18),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TurmoraPulseDot(color: FraseColors.amarelo, size: 9),
                    SizedBox(width: 10),
                    TurmoraPulseDot(color: FraseColors.rosa, size: 9),
                    SizedBox(width: 10),
                    TurmoraPulseDot(color: FraseColors.turquesa, size: 9),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tela de entrada / configuração do jogo
// ---------------------------------------------------------------------------

/// Modo de partida escolhido pelo anfitrião (contrato `FraseConfig.modo`).
///
/// Cada modo é um programa com clima e ritmo próprios: escolher o modo
/// já acerta clima, rodadas e tempos — o anfitrião só faz o ajuste fino
/// nas etapas seguintes, se quiser. O clima vai no campo `clima` da
/// configuração (não só no recorte de categorias): família barra as
/// polêmicas leves, polêmica as coloca em destaque e misto libera tudo.
enum _ModoPartida {
  classico(
    id: 'classico',
    label: 'Clássico',
    icon: Icons.live_tv_rounded,
    color: FraseColors.turquesa,
    clima: FraseConfig.climaMisto,
    climaLabel: 'clima misto',
    descricao:
        'O programa completo: um pouco de tudo, quadros variados e '
        'final valendo o dobro. Para a maioria das noites.',
    rounds: 5,
    writeSeconds: 60,
    voteSeconds: 30,
    resultsSeconds: 15,
  ),
  polemica(
    id: 'polemica',
    label: 'Polêmica',
    icon: Icons.local_fire_department_rounded,
    color: FraseColors.rosa,
    clima: FraseConfig.climaPolemica,
    climaLabel: 'clima polêmico',
    descricao:
        'Opiniões leves do dia a dia em destaque, para debater e rir. '
        'Provocação boa, sem ofensa!',
    rounds: 5,
    writeSeconds: 60,
    voteSeconds: 30,
    resultsSeconds: 15,
  ),
  familia(
    id: 'familia',
    label: 'Família',
    icon: Icons.home_rounded,
    color: FraseColors.verde,
    clima: FraseConfig.climaFamilia,
    climaLabel: 'clima família',
    descricao:
        'Frases leves para todas as idades, sem nenhuma polêmica: '
        'para jogar com todo mundo.',
    rounds: 5,
    writeSeconds: 60,
    voteSeconds: 30,
    resultsSeconds: 15,
  ),
  relampago(
    id: 'relampago',
    label: 'Relâmpago',
    icon: Icons.bolt_rounded,
    color: FraseColors.laranja,
    clima: FraseConfig.climaMisto,
    climaLabel: 'clima misto',
    descricao:
        'Curto e frenético: poucas rodadas e relógio apertado. '
        'Quem pensar demais, perde!',
    rounds: 3,
    writeSeconds: 30,
    voteSeconds: 15,
    resultsSeconds: 8,
  ),
  maratona(
    id: 'maratona',
    label: 'Maratona',
    icon: Icons.emoji_events_rounded,
    color: FraseColors.azul,
    clima: FraseConfig.climaMisto,
    climaLabel: 'clima misto',
    descricao:
        'A noite inteira de programa: 12 rodadas passando por todos '
        'os quadros, para a turma que não quer parar de rir.',
    rounds: 12,
    writeSeconds: 60,
    voteSeconds: 30,
    resultsSeconds: 15,
  );

  const _ModoPartida({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.clima,
    required this.climaLabel,
    required this.descricao,
    required this.rounds,
    required this.writeSeconds,
    required this.voteSeconds,
    required this.resultsSeconds,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;

  /// Clima que o modo liga no campo `clima` da configuração.
  final String clima;
  final String climaLabel;
  final String descricao;

  /// Ritmo padrão do modo (o anfitrião pode ajustar depois).
  final int rounds;
  final int writeSeconds;
  final int voteSeconds;
  final int resultsSeconds;

  String get ritmo =>
      '$rounds rodadas · ${writeSeconds}s para escrever · '
      '${voteSeconds}s para votar';
}

/// Categorias temáticas do banco de frases (mesma lista de
/// `fraseCategorias` em `lib/data/complete_frase_phrases.dart`), na
/// ordem de exibição. Tudo ligado é o padrão.
const List<String> _todasCategorias = [
  'Cotidiano',
  'Escola e trabalho',
  'Família',
  'Animais',
  'Comida',
  'Tecnologia',
  'Viagem e natureza',
  'Esporte e brincadeiras',
  'Romance',
  'Polêmicas leves',
];

/// Entrada do Complete a frase: capa em cartaz no palco, o jogo em três
/// passos e a configuração da partida **por etapas** guiada pelo Turi
/// (1 modo → 2 ritmo → 3 regras → 4 resumo), com jogar rápido para
/// quem não quer configurar nada e o caminho de entrar pelo QR code.
class CompleteFraseSetupScreen extends StatefulWidget {
  const CompleteFraseSetupScreen({super.key});

  @override
  State<CompleteFraseSetupScreen> createState() =>
      _CompleteFraseSetupScreenState();
}

class _CompleteFraseSetupScreenState extends State<CompleteFraseSetupScreen> {
  static const _etapas = ['Modo', 'Ritmo', 'Regras', 'Resumo'];

  int _etapa = 0;
  _ModoPartida _modo = _ModoPartida.classico;
  int _rounds = _ModoPartida.classico.rounds;
  int _writeSeconds = _ModoPartida.classico.writeSeconds;
  int _voteSeconds = _ModoPartida.classico.voteSeconds;
  final Set<String> _categorias = {..._todasCategorias};
  bool _roboAtivo = true;
  bool _rodadaFinalDobro = true;
  int _pontosPorVoto = 100;
  int _bonusMaisVotada = 50;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ServicoDeSom.instancia.tocarAmbiente(ClimaSonoro.cartaz);
    });
  }

  /// Estimativa honesta da duração: escrita + votação + revelação.
  int get _estimatedMinutes =>
      math.max(1, (_rounds * (_writeSeconds + _voteSeconds + 20) / 60).ceil());

  /// Configuração real da partida, com todos os campos do contrato:
  /// modo e clima do modo, ritmo ajustado, categorias, robô, dobro da
  /// final e pontuação. Campos explícitos vencem o preset do modo;
  /// o clima é sempre o do modo escolhido.
  FraseConfig get _config => FraseConfig(
    modo: _modo.id,
    clima: _modo.clima,
    rounds: _rounds,
    writeSeconds: _writeSeconds,
    voteSeconds: _voteSeconds,
    resultsSeconds: _modo.resultsSeconds,
    categorias: [
      for (final categoria in _todasCategorias)
        if (_categorias.contains(categoria)) categoria,
    ],
    roboAtivo: _roboAtivo,
    rodadaFinalDobro: _rodadaFinalDobro,
    pontosPorVoto: _pontosPorVoto,
    bonusMaisVotada: _bonusMaisVotada,
  );

  void _criarSala() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            HostRoomScreen(adapter: CompleteFraseAdapter(config: _config)),
      ),
    );
  }

  void _escolherModo(_ModoPartida modo) {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    setState(() {
      _modo = modo;
      _rounds = modo.rounds;
      _writeSeconds = modo.writeSeconds;
      _voteSeconds = modo.voteSeconds;
    });
  }

  void _irParaEtapa(int etapa) {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    setState(() => _etapa = etapa.clamp(0, _etapas.length - 1));
  }

  // --- Peças da configuração ---

  Widget _configRow(
    String label,
    IconData icon,
    List<int> options,
    int value,
    ValueChanged<int> onChanged,
    String suffix,
    Color color, {
    String Function(int option)? optionLabel,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: FraseColors.tinta, width: 2.5),
              ),
              child: Icon(icon, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: FraseColors.tinta,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in options)
              _FraseChip(
                label: optionLabel?.call(option) ?? '$option$suffix',
                selected: value == option,
                color: color,
                onTap: () => setState(() => onChanged(option)),
              ),
          ],
        ),
      ],
    );
  }

  Widget _toggleRow({
    required String label,
    required String descricao,
    required IconData icon,
    required Color color,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: value ? color : FraseColors.tinta.withValues(alpha: 0.25),
            shape: BoxShape.circle,
            border: Border.all(color: FraseColors.tinta, width: 2.5),
          ),
          child: Icon(icon, size: 19, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                  color: FraseColors.tinta,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                descricao,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF5A4E7A),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Switch(
          value: value,
          activeThumbColor: Colors.white,
          activeTrackColor: color,
          onChanged: (v) {
            ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
            setState(() => onChanged(v));
          },
        ),
      ],
    );
  }

  Widget _howStep(int index, IconData icon, String title, String body) {
    final color = FraseColors.acento(index + 1);
    return Expanded(
      child: TurmoraEntrance(
        index: index,
        child: _PosterCard(
          accent: color,
          rotation: index.isEven ? -0.015 : 0.015,
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: FraseColors.tinta, width: 2.5),
                ),
                child: Icon(icon, size: 20, color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: FraseColors.tinta,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF5A4E7A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modoCard(_ModoPartida modo) {
    final selected = _modo == modo;
    return TurmoraPressable(
      scale: 0.98,
      child: _PosterCard(
        accent: modo.color,
        selected: selected,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        onTap: () => _escolherModo(modo),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: modo.color,
                shape: BoxShape.circle,
                border: Border.all(color: FraseColors.tinta, width: 2.5),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: modo.color.withValues(alpha: 0.6),
                          blurRadius: 14,
                        ),
                      ]
                    : null,
              ),
              child: Icon(modo.icon, size: 23, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          modo.label,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: FraseColors.tinta,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _Sticker(
                        modo.climaLabel.toUpperCase(),
                        color: modo.color,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    modo.descricao,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF5A4E7A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    modo.ritmo,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: modo.color == FraseColors.amarelo
                          ? FraseColors.laranja
                          : modo.color,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 26,
              color: selected ? modo.color : const Color(0xFFB9AED6),
            ),
          ],
        ),
      ),
    );
  }

  /// Indicador de etapas da configuração: onde estou, o que já foi e o
  /// que vem depois. Etapas anteriores são tocáveis para voltar.
  Widget _etapaIndicator() {
    return Row(
      children: [
        for (var i = 0; i < _etapas.length; i++) ...[
          Expanded(
            child: GestureDetector(
              onTap: i < _etapa ? () => _irParaEtapa(i) : null,
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: TurmoraMotion.micro,
                    width: i == _etapa ? 34 : 28,
                    height: i == _etapa ? 34 : 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i < _etapa
                          ? FraseColors.verde
                          : i == _etapa
                          ? _modo.color
                          : FraseColors.papel.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                      border: Border.all(color: FraseColors.tinta, width: 2.5),
                      boxShadow: i == _etapa
                          ? [
                              BoxShadow(
                                color: _modo.color.withValues(alpha: 0.65),
                                blurRadius: 14,
                              ),
                            ]
                          : null,
                    ),
                    child: i < _etapa
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: FraseColors.tinta,
                          )
                        : Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: i == _etapa
                                  ? Colors.white
                                  : FraseColors.tinta.withValues(alpha: 0.6),
                            ),
                          ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _etapas[i],
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: i == _etapa
                          ? FraseColors.tinta
                          : const Color(0xFF8A7FA8),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (i < _etapas.length - 1)
            Container(
              width: 22,
              height: 4,
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: i < _etapa
                    ? FraseColors.verde
                    : FraseColors.tinta.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
        ],
      ],
    );
  }

  Widget _resumoRow(IconData icon, String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: FraseColors.tinta, width: 2.5),
            ),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF5A4E7A),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w900,
                color: FraseColors.tinta,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Conteúdo de cada etapa ---

  Widget _etapaModo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'QUAL É O MODO DA NOITE?',
          style: _posterTitle(19, color: FraseColors.tinta),
        ),
        const SizedBox(height: 6),
        const Text(
          'O modo já acerta o clima e o ritmo do programa. '
          'Depois você ajusta os detalhes, se quiser.',
          style: TextStyle(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: Color(0xFF5A4E7A),
          ),
        ),
        const SizedBox(height: 14),
        for (final modo in _ModoPartida.values) ...[
          TurmoraEntrance(index: modo.index, child: _modoCard(modo)),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _etapaRitmo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'O RITMO DO PROGRAMA',
          style: _posterTitle(19, color: FraseColors.tinta),
        ),
        const SizedBox(height: 6),
        Text(
          'Já veio pronto do modo ${_modo.label}. Mexa só se a turma '
          'pedir outro ritmo.',
          style: const TextStyle(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: Color(0xFF5A4E7A),
          ),
        ),
        const SizedBox(height: 18),
        _configRow(
          'Rodadas',
          Icons.repeat_rounded,
          const [3, 5, 7, 10, 12],
          _rounds,
          (v) => _rounds = v,
          '',
          FraseColors.rosa,
        ),
        const SizedBox(height: 20),
        _configRow(
          'Tempo para escrever',
          Icons.edit_rounded,
          const [30, 45, 60, 75, 90],
          _writeSeconds,
          (v) => _writeSeconds = v,
          's',
          FraseColors.turquesa,
        ),
        const SizedBox(height: 20),
        _configRow(
          'Tempo para votar',
          Icons.how_to_vote_rounded,
          const [15, 20, 30, 40, 45],
          _voteSeconds,
          (v) => _voteSeconds = v,
          's',
          FraseColors.laranja,
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: FraseColors.amarelo.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: FraseColors.tinta, width: 2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 17,
                color: FraseColors.tinta,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  '$_rounds rodadas · cerca de $_estimatedMinutes min de programa',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: FraseColors.tinta,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _etapaRegras() {
    final todas = _categorias.length == _todasCategorias.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'TEMAS E REGRAS DA CASA',
          style: _posterTitle(19, color: FraseColors.tinta),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tudo ligado é o padrão divertido. Desligue só o que a sua '
          'turma não curte.',
          style: TextStyle(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: Color(0xFF5A4E7A),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: FraseColors.azul,
                shape: BoxShape.circle,
                border: Border.fromBorderSide(
                  BorderSide(color: FraseColors.tinta, width: 2.5),
                ),
              ),
              child: const Icon(
                Icons.category_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Temas das frases',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: FraseColors.tinta,
                ),
              ),
            ),
            TextButton(
              onPressed: todas
                  ? null
                  : () => setState(
                      () => _categorias
                        ..clear()
                        ..addAll(_todasCategorias),
                    ),
              child: const Text(
                'Ligar tudo',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (var i = 0; i < _todasCategorias.length; i++)
              _FraseChip(
                label:
                    '${_categorias.contains(_todasCategorias[i]) ? '✓ ' : ''}'
                    '${_todasCategorias[i]}',
                selected: _categorias.contains(_todasCategorias[i]),
                color: FraseColors.acento(i),
                onTap: () {
                  final categoria = _todasCategorias[i];
                  setState(() {
                    if (_categorias.contains(categoria)) {
                      // Pelo menos um tema precisa ficar ligado.
                      if (_categorias.length > 1) {
                        _categorias.remove(categoria);
                      }
                    } else {
                      _categorias.add(categoria);
                    }
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          todas
              ? 'Todos os temas entram no sorteio.'
              : '${_categorias.length} de ${_todasCategorias.length} temas ligados.',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF5A4E7A),
          ),
        ),
        const SizedBox(height: 20),
        _toggleRow(
          label: 'Robô da Mansão',
          descricao:
              'Quem não responder a tempo é substituído pelo robô — '
              'e ele pode até vencer a noite!',
          icon: Icons.smart_toy_rounded,
          color: FraseColors.tinta,
          value: _roboAtivo,
          onChanged: (v) => _roboAtivo = v,
        ),
        const SizedBox(height: 18),
        _toggleRow(
          label: 'Rodada final em dobro',
          descricao:
              'O último quadro vale o dobro dos pontos, para a virada '
              'ser possível até o fim.',
          icon: Icons.bolt_rounded,
          color: FraseColors.laranja,
          value: _rodadaFinalDobro,
          onChanged: (v) => _rodadaFinalDobro = v,
        ),
        const SizedBox(height: 22),
        _configRow(
          'Pontos por voto',
          Icons.how_to_vote_rounded,
          const [50, 100, 150],
          _pontosPorVoto,
          (v) => _pontosPorVoto = v,
          ' pts',
          FraseColors.rosa,
        ),
        const SizedBox(height: 20),
        _configRow(
          'Bônus da mais votada',
          Icons.star_rounded,
          const [0, 25, 50, 100],
          _bonusMaisVotada,
          (v) => _bonusMaisVotada = v,
          '',
          FraseColors.turquesa,
          optionLabel: (v) => v == 0 ? 'Sem bônus' : '+$v pts',
        ),
      ],
    );
  }

  Widget _etapaResumo() {
    final todas = _categorias.length == _todasCategorias.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'PRONTO PARA O SHOW?',
          style: _posterTitle(19, color: FraseColors.tinta),
        ),
        const SizedBox(height: 6),
        const Text(
          'Confira o programa da noite. Depois é só mostrar os QR '
          'codes e a turma entra pelo próprio celular.',
          style: TextStyle(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: Color(0xFF5A4E7A),
          ),
        ),
        const SizedBox(height: 14),
        _resumoRow(
          _modo.icon,
          'Modo',
          '${_modo.label} · ${_modo.climaLabel}',
          _modo.color,
        ),
        _resumoRow(
          Icons.repeat_rounded,
          'Rodadas',
          '$_rounds · cerca de $_estimatedMinutes min',
          FraseColors.rosa,
        ),
        _resumoRow(
          Icons.edit_rounded,
          'Escrever / votar',
          '${_writeSeconds}s / ${_voteSeconds}s',
          FraseColors.turquesa,
        ),
        _resumoRow(
          Icons.category_rounded,
          'Temas',
          todas
              ? 'Todos (${_todasCategorias.length})'
              : '${_categorias.length} de ${_todasCategorias.length}',
          FraseColors.azul,
        ),
        _resumoRow(
          Icons.smart_toy_rounded,
          'Robô da Mansão',
          _roboAtivo ? 'Ligado' : 'Desligado',
          FraseColors.tinta,
        ),
        _resumoRow(
          Icons.bolt_rounded,
          'Rodada final',
          _rodadaFinalDobro ? 'Vale o dobro' : 'Pontos normais',
          FraseColors.laranja,
        ),
        _resumoRow(
          Icons.star_rounded,
          'Pontuação',
          '$_pontosPorVoto pts por voto'
              '${_bonusMaisVotada > 0 ? ' · bônus +$_bonusMaisVotada' : ' · sem bônus'}',
          FraseColors.verde,
        ),
        const SizedBox(height: 18),
        _FraseButton(
          label: 'Criar sala e mostrar QR codes',
          icon: Icons.qr_code_2_rounded,
          onPressed: _criarSala,
        ),
      ],
    );
  }

  /// Fala do Turi para a etapa atual: o que está acontecendo e o que
  /// vem depois, para ninguém se perder na configuração.
  ({HostMoment moment, String tip}) get _turiDaEtapa => switch (_etapa) {
    0 => (
      moment: HostMoment.boasVindas,
      tip:
          'Primeiro, o modo da noite: ele acerta o clima e o ritmo. '
          'Com pressa? Toque em Jogar rápido e eu cuido do resto!',
    ),
    1 => (
      moment: HostMoment.regra,
      tip:
          'Agora o ritmo: rodadas e relógios. Depois vêm os temas e '
          'as regras da casa.',
    ),
    2 => (
      moment: HostMoment.regra,
      tip:
          'Temas, robô, final em dobro e pontos — tudo com padrão '
          'bom. Depois é só conferir o resumo e criar a sala.',
    ),
    _ => (
      moment: HostMoment.quaseLa,
      tip:
          'Última conferida e luz na turma: crie a sala, mostre os '
          'QR codes e o programa começa!',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final turi = _turiDaEtapa;
    return Scaffold(
      body: _FraseBackground(
        cena: '$_imagens/cena-escrita.webp',
        accent: _modo.color,
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 12, 6),
                child: Row(
                  children: [
                    const _Sticker(
                      'CADA UM NO SEU CELULAR',
                      color: FraseColors.turquesa,
                      icon: Icons.people_rounded,
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Como jogar',
                      icon: const Icon(
                        Icons.menu_book_rounded,
                        color: FraseColors.papel,
                      ),
                      onPressed: () {
                        final guide = gameGuideBySlug('complete-a-frase');
                        if (guide == null) return;
                        showGameGuide(
                          context,
                          guide,
                          colors: const [
                            FraseColors.fundoClaro,
                            FraseColors.fundo,
                          ],
                          accent: FraseColors.amarelo,
                        );
                      },
                    ),
                    IconButton(
                      tooltip: 'Fechar',
                      icon: const Icon(
                        Icons.close_rounded,
                        color: FraseColors.papel,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_etapa == 0) ...[
                      TurmoraEntrance(
                        child: _PosterCard(
                          accent: FraseColors.rosa,
                          rotation: -0.012,
                          padding: EdgeInsets.zero,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Stack(
                              children: [
                                Image.asset(
                                  '$_imagens/capa.webp',
                                  height: 196,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  cacheWidth: 900,
                                ),
                                const Positioned(
                                  right: 12,
                                  top: 12,
                                  child: _Sticker(
                                    '3 A 12 JOGADORES',
                                    color: FraseColors.amarelo,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Transform.rotate(
                        angle: -0.015,
                        child: Text(
                          'COMPLETE\nA FRASE!',
                          textAlign: TextAlign.center,
                          style: _posterTitle(42),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Todo mundo recebe o mesmo começo de frase. '
                        'Escreva o final mais engraçado e conquiste os votos da turma!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _howStep(
                            0,
                            Icons.live_tv_rounded,
                            '1 · O quadro',
                            'Cada rodada, um desafio novo anunciado pelo Turi.',
                          ),
                          const SizedBox(width: 12),
                          _howStep(
                            1,
                            Icons.edit_rounded,
                            '2 · Escreva',
                            'Um final inesperado, contra o relógio.',
                          ),
                          const SizedBox(width: 12),
                          _howStep(
                            2,
                            Icons.how_to_vote_rounded,
                            '3 · Vote',
                            'Anônimo: pontos por voto e bônus para a melhor!',
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _FraseButton(
                        label: 'Jogar rápido · modo ${_modo.label}',
                        icon: Icons.play_arrow_rounded,
                        color: FraseColors.verde,
                        onPressed: _criarSala,
                      ),
                      const SizedBox(height: 10),
                      _FraseButton(
                        label: 'Jogar sozinho (simulado)',
                        icon: Icons.smart_toy_rounded,
                        color: FraseColors.azul,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SoloFraseSetupScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Sem configurar nada: ${_modo.ritmo}, '
                        'cerca de $_estimatedMinutes min.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    _TuriStrip(
                      key: ValueKey('turi-setup-$_etapa'),
                      moment: turi.moment,
                      seed: 10 + _etapa,
                      tip: turi.tip,
                    ),
                    const SizedBox(height: 16),
                    TurmoraEntrance(
                      child: _PosterCard(
                        accent: _modo.color,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'MONTE A PARTIDA',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2,
                                      color: FraseColors.tinta,
                                    ),
                                  ),
                                ),
                                _Sticker(
                                  'ETAPA ${_etapa + 1} DE ${_etapas.length}',
                                  color: _modo.color,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _etapaIndicator(),
                            const SizedBox(height: 20),
                            TurmoraAnimatedSwap(
                              child: KeyedSubtree(
                                key: ValueKey('setup-etapa-$_etapa'),
                                child: switch (_etapa) {
                                  0 => _etapaModo(),
                                  1 => _etapaRitmo(),
                                  2 => _etapaRegras(),
                                  _ => _etapaResumo(),
                                },
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                if (_etapa > 0)
                                  Expanded(
                                    child: _FraseButton(
                                      label: 'Voltar',
                                      icon: Icons.arrow_back_rounded,
                                      color: FraseColors.azul,
                                      onPressed: () => _irParaEtapa(_etapa - 1),
                                    ),
                                  ),
                                if (_etapa > 0 && _etapa < _etapas.length - 1)
                                  const SizedBox(width: 12),
                                if (_etapa < _etapas.length - 1)
                                  Expanded(
                                    flex: 2,
                                    child: _FraseButton(
                                      label:
                                          'Continuar: ${_etapas[_etapa + 1]}',
                                      icon: Icons.arrow_forward_rounded,
                                      onPressed: () => _irParaEtapa(_etapa + 1),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _FraseButton(
                      label: 'Entrar na sala pelo QR code',
                      icon: Icons.qr_code_scanner_rounded,
                      color: FraseColors.turquesa,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const JoinRoomScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Todos na mesma rede Wi-Fi. O anfitrião mostra os QR '
                      'codes e a turma entra pelo próprio celular.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.75),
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

/// Um quadro do programa: o desafio da rodada, já resolvido para a tela.
///
/// A frente de motor expõe o desafio na visão (mapa `desafio`/`quadro` ou
/// campos soltos); a leitura aqui é tolerante a nomes equivalentes para a
/// tela renderizar qualquer formato sem conhecer a lista de desafios:
/// nome, regra em uma frase, prompt, categoria/clima, ícone, cor, tempo
/// e limite de caracteres. Sem desafio na visão, vale o quadro padrão de
/// completar a frase — com nome e cor próprios por rodada, e quadro
/// final especial na última.
class _Quadro {
  const _Quadro({
    required this.nome,
    required this.regra,
    required this.prompt,
    required this.categoria,
    required this.icon,
    required this.color,
    required this.limiteCaracteres,
    required this.perguntaVoto,
    required this.isFinal,
    required this.multiplicador,
  });

  final String nome;
  final String regra;
  final String prompt;
  final String categoria;
  final IconData icon;
  final Color color;
  final int limiteCaracteres;
  final String perguntaVoto;
  final bool isFinal;
  final int multiplicador;

  static String? _str(Map<String, Object?> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static int? _int(Map<String, Object?> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is int && value > 0) return value;
      if (value is num && value > 0) return value.round();
    }
    return null;
  }

  static Color? _color(Object? value) {
    if (value is int) return Color(value);
    if (value is String) {
      final hex = value.replaceAll('#', '').trim();
      final parsed = int.tryParse(hex, radix: 16);
      if (parsed != null) {
        return Color(hex.length <= 6 ? 0xFF000000 | parsed : parsed);
      }
    }
    return null;
  }

  static IconData _icon(String? raw, int rodada) {
    final key = (raw ?? '').toLowerCase();
    bool has(List<String> parts) => parts.any(key.contains);
    if (has(['fogo', 'flame', 'polemic', 'polêmic', 'quente'])) {
      return Icons.local_fire_department_rounded;
    }
    if (has(['relampago', 'relâmpago', 'rapido', 'rápido', 'bolt', 'tempo'])) {
      return Icons.bolt_rounded;
    }
    if (has(['coracao', 'coração', 'heart', 'amor', 'romance'])) {
      return Icons.favorite_rounded;
    }
    if (has(['estrela', 'star', 'fama', 'celebridade'])) {
      return Icons.star_rounded;
    }
    if (has(['mascara', 'máscara', 'teatro', 'personagem', 'drama'])) {
      return Icons.theater_comedy_rounded;
    }
    if (has(['musica', 'música', 'music', 'canta'])) {
      return Icons.music_note_rounded;
    }
    if (has(['comida', 'food', 'chef', 'cozinha'])) {
      return Icons.restaurant_rounded;
    }
    if (has(['bicho', 'animal', 'pet'])) return Icons.pets_rounded;
    if (has(['familia', 'família', 'casa', 'home'])) {
      return Icons.home_rounded;
    }
    if (has(['trabalho', 'escola', 'work'])) return Icons.work_rounded;
    if (has(['futuro', 'robo', 'robô', 'tech', 'tecnologia'])) {
      return Icons.smart_toy_rounded;
    }
    if (has(['viagem', 'mundo', 'trip'])) return Icons.flight_rounded;
    if (has(['opiniao', 'opinião', 'debate', 'discuss'])) {
      return Icons.forum_rounded;
    }
    if (has(['troca', 'swap', 'inverte', 'contrario', 'contrário'])) {
      return Icons.swap_horiz_rounded;
    }
    if (has(['curta', 'curto', 'poucas', 'mini'])) {
      return Icons.short_text_rounded;
    }
    const rotation = [
      Icons.live_tv_rounded,
      Icons.auto_awesome_rounded,
      Icons.celebration_rounded,
      Icons.emoji_emotions_rounded,
      Icons.lightbulb_rounded,
      Icons.campaign_rounded,
    ];
    return rotation[(rodada - 1).clamp(0, 99) % rotation.length];
  }

  /// Resolve o quadro da rodada a partir da visão recebida.
  factory _Quadro.fromView(Map<String, Object?> view) {
    final rodada = view['rodada'] as int? ?? 1;
    final total = view['totalRodadas'] as int? ?? 5;
    final isFinal = view['rodadaFinal'] == true;
    final multiplicador = view['multiplicadorPontos'] as int? ?? 1;
    Map<String, Object?> desafio = const {};
    for (final key in ['desafio', 'quadro', 'desafioAtual', 'quadroAtual']) {
      final value = view[key];
      if (value is Map) {
        desafio = value.map((k, v) => MapEntry(k.toString(), v));
        break;
      }
    }
    String? pick(List<String> keys) => _str(desafio, keys) ?? _str(view, keys);
    final regras = view['regras'] is Map
        ? (view['regras'] as Map).map((k, v) => MapEntry(k.toString(), v))
        : const <String, Object?>{};
    final nome =
        pick([
          'nome',
          'titulo',
          'name',
          'desafioNome',
          'nomeDoQuadro',
          'quadroNome',
          'tituloDoQuadro',
          'nomeDesafio',
        ]) ??
        (isFinal
            ? 'Quadro final'
            : rodada == 1
            ? 'Quadro de abertura'
            : 'Quadro $rodada');
    final regra =
        pick([
          'regra',
          'instrucao',
          'instrucoes',
          'descricao',
          'comoJogar',
          'regraDoDesafio',
          'regraDoQuadro',
        ]) ??
        (isFinal
            ? 'A última frase da noite: complete com tudo, porque vale o dobro!'
            : 'Complete a frase com o final mais engraçado que conseguir.');
    final prompt =
        pick(['prompt', 'frase', 'texto', 'enunciado', 'fraseIncompleta']) ??
        '';
    final categoria =
        pick(['categoria', 'clima', 'tema', 'categoriaClima']) ?? '';
    final limite =
        _int(desafio, [
          'limiteCaracteres',
          'maxCaracteres',
          'maxCaracteresResposta',
          'limite',
          'caracteres',
        ]) ??
        _int(view, ['limiteCaracteres', 'maxCaracteresResposta']) ??
        _int(regras, ['maxCaracteresResposta']) ??
        CompleteFraseGame.maxAnswerLength;
    final cor = _color(
      desafio['cor'] ?? desafio['color'] ?? view['corDoQuadro'],
    );
    return _Quadro(
      nome: nome,
      regra: regra,
      prompt: prompt,
      categoria: categoria,
      icon: isFinal
          ? Icons.emoji_events_rounded
          : _icon(
              pick(['icone', 'icon', 'emoji', 'tipo', 'formato', 'id']),
              rodada,
            ),
      color: isFinal
          ? FraseColors.amarelo
          : cor ?? FraseColors.acento(rodada + total),
      limiteCaracteres: limite,
      perguntaVoto:
          pick(['perguntaVoto', 'perguntaVotacao', 'pergunta']) ??
          'Qual continuação é a mais engraçada?',
      isFinal: isFinal,
      multiplicador: multiplicador,
    );
  }
}

/// Cartaz do quadro em tela cheia: o Turi anuncia o desafio da rodada
/// (nome grande, regra em uma frase, categoria/clima e o que vale).
/// Toque pula, avança sozinho e nunca segura a escrita por muito tempo.
class _QuadroAnnouncement extends StatefulWidget {
  const _QuadroAnnouncement({
    required this.quadro,
    required this.rodada,
    required this.totalRodadas,
    required this.onDone,
  });

  final _Quadro quadro;
  final int rodada;
  final int totalRodadas;
  final VoidCallback onDone;

  @override
  State<_QuadroAnnouncement> createState() => _QuadroAnnouncementState();
}

class _QuadroAnnouncementState extends State<_QuadroAnnouncement> {
  Timer? _timer;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 3000), _finish);
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    _timer?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quadro = widget.quadro;
    return GestureDetector(
      onTap: _finish,
      child: Semantics(
        button: true,
        label:
            'Quadro ${widget.rodada} de ${widget.totalRodadas}: '
            '${quadro.nome}. ${quadro.regra} Toque para jogar.',
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: _FraseBackground(
                cena: '$_imagens/cena-escrita.webp',
                accent: quadro.color,
                light: quadro.isFinal
                    ? _StageLight.celebracao
                    : _StageLight.suspense,
                child: const SizedBox.expand(),
              ),
            ),
            if (quadro.isFinal) const Positioned.fill(child: _ConfettiBurst()),
            const Positioned.fill(child: _Letterbox(height: 40)),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(26, 56, 26, 56),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _Sticker(
                      quadro.isFinal
                          ? 'QUADRO FINAL · VALE ${quadro.multiplicador}X'
                          : 'QUADRO ${widget.rodada} DE ${widget.totalRodadas}',
                      color: quadro.color,
                      icon: Icons.live_tv_rounded,
                    ),
                    const SizedBox(height: 20),
                    TurmoraEntrance(
                      child: Container(
                        width: 92,
                        height: 92,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: quadro.color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: FraseColors.tinta,
                            width: 4,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: FraseColors.tinta,
                              offset: Offset(5, 5),
                            ),
                          ],
                        ),
                        child: Icon(
                          quadro.icon,
                          size: 46,
                          color: quadro.isFinal
                              ? FraseColors.tinta
                              : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Transform.rotate(
                      angle: -0.02,
                      child: Text(
                        quadro.nome.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: _posterTitle(38),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _PosterCard(
                      accent: quadro.color,
                      rotation: 0.01,
                      child: Text(
                        quadro.regra,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                          color: FraseColors.tinta,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Agora: escreva sua resposta. '
                      'Depois: votação anônima e revelação dos autores.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    if (quadro.categoria.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _Sticker(
                        quadro.categoria.toUpperCase(),
                        color: FraseColors.turquesa,
                      ),
                    ],
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const _TuriPortrait(mood: HostMood.announce, size: 46),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            quadro.isFinal
                                ? 'Turi: “É agora ou nunca. Valendo!”'
                                : 'Turi: “Luz na turma… valendo!”',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: FraseColors.papel,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: FraseColors.tinta,
                          width: 2.5,
                        ),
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
                            'Toque para jogar',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: FraseColors.tinta,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 3000),
                        curve: Curves.linear,
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 5,
                          backgroundColor: Colors.white.withValues(alpha: 0.25),
                          valueColor: AlwaysStoppedAnimation(quadro.color),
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

/// Tela do Complete a frase durante a partida. Renderiza só a visão que o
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
  final Set<int> _shownQuadros = {};
  ({
    String asset,
    String? fallbackAsset,
    String image,
    String title,
    String subtitle,
    Duration max,
  })?
  _overlay;
  bool _quadroOverlay = false;
  int _lastRound = -1;
  bool _editing = false;

  Map<String, Object?> get view => widget.view;

  /// Regras/configuração que a visão expõe (tolerante a ausência: sem
  /// regras na visão valem os padrões clássicos do programa).
  Map<String, Object?> get _regras {
    for (final key in ['regras', 'config', 'configuracao']) {
      final value = view[key];
      if (value is Map) {
        return value.map((k, v) => MapEntry(k.toString(), v));
      }
    }
    return const {};
  }

  String? get _modoId => (view['modo'] ?? _regras['modo']) as String?;

  int get _pontosPorVoto =>
      (view['pontosPorVoto'] as num? ?? _regras['pontosPorVoto'] as num?)
          ?.round() ??
      100;

  int get _bonusMaisVotada =>
      (view['bonusMaisVotada'] as num? ?? _regras['bonusMaisVotada'] as num?)
          ?.round() ??
      50;

  bool get _roboAtivo => (view['roboAtivo'] ?? _regras['roboAtivo']) != false;

  bool get _rodadaFinalDobro =>
      (view['rodadaFinalDobro'] ?? _regras['rodadaFinalDobro']) != false;

  String get _fase => view['fase'] as String? ?? 'aguardando';
  int get _rodada => view['rodada'] as int? ?? 1;
  int get _totalRodadas => view['totalRodadas'] as int? ?? 5;
  _Quadro get _quadro => _Quadro.fromView(view);

  @override
  void initState() {
    super.initState();
    _lastRound = _rodada;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ServicoDeSom.instancia.tocarAmbiente(ClimaSonoro.cartaz);
      _maybeOverlay();
      _maybeQuadro();
    });
  }

  @override
  void didUpdateWidget(CompleteFraseView old) {
    super.didUpdateWidget(old);
    final oldFase = old.view['fase'] as String? ?? 'aguardando';
    // Jogar de novo: a nova partida merece abertura e transições outra vez.
    if (oldFase == 'fim' && _fase == 'escrita') {
      _shownOverlays.clear();
      _shownQuadros.clear();
      _answerController.clear();
      _editing = false;
    }
    if (_rodada != _lastRound) {
      _lastRound = _rodada;
      if (_fase == 'escrita') {
        _answerController.clear();
        _editing = false;
      }
    }
    _reactToChanges(old);
    _maybeOverlay();
    _maybeQuadro();
  }

  /// Anuncia o quadro da rodada em cartaz grande, uma vez por rodada,
  /// logo que a escrita abre (depois do vídeo, se houver).
  void _maybeQuadro() {
    if (!mounted || _overlay != null || _quadroOverlay) return;
    if (_fase != 'escrita' || _shownQuadros.contains(_rodada)) return;
    _shownQuadros.add(_rodada);
    ServicoDeSom.instancia.tocarCueFrase(
      _quadro.isFinal ? CueSonoroFrase.grandeFinal : CueSonoroFrase.quadroNovo,
    );
    HapticFeedback.lightImpact();
    setState(() => _quadroOverlay = true);
  }

  /// Som e háptico nos momentos certos, só nas viradas (a visão chega a
  /// cada segundo por causa do cronômetro; nada aqui pode repetir).
  void _reactToChanges(CompleteFraseView old) {
    final som = ServicoDeSom.instancia;
    final oldFase = old.view['fase'] as String? ?? 'aguardando';
    if (oldFase != _fase) {
      switch (_fase) {
        case 'votacao':
          som.tocarCueFrase(CueSonoroFrase.votacao);
          HapticFeedback.lightImpact();
        case 'resultados':
          som.tocarCueFrase(CueSonoroFrase.suspense);
        case 'fim':
          final vencedores = (view['vencedores'] as List? ?? const [])
              .map((e) => '$e')
              .toList();
          som.tocarCueFrase(
            vencedores.length > 1
                ? CueSonoroFrase.empate
                : vencedores.length == 1 &&
                      vencedores.first == CompleteFraseGame.robotName
                ? CueSonoroFrase.derrota
                : CueSonoroFrase.podio,
          );
          HapticFeedback.heavyImpact();
      }
    }
    // Minha resposta foi aceita pelo anfitrião.
    if (old.view['minhaResposta'] == null && view['minhaResposta'] != null) {
      som.tocarCueFrase(CueSonoroFrase.envio);
      HapticFeedback.lightImpact();
      _editing = false;
    }
    // Meu voto foi registrado (ou trocado).
    final oldVote = old.view['meuVoto'];
    final vote = view['meuVoto'];
    if (vote != null && vote != oldVote) {
      som.tocarCueFrase(CueSonoroFrase.voto);
      HapticFeedback.selectionClick();
    }
    // Contagem final do relógio, faltando ~2 s.
    final oldSeconds = old.view['segundosRestantes'] as int? ?? -1;
    final seconds = view['segundosRestantes'] as int? ?? -1;
    if ((_fase == 'escrita' || _fase == 'votacao') && seconds != oldSeconds) {
      if (seconds == 2) som.tocarCueFrase(CueSonoroFrase.escritaQuaseFim);
      if (seconds >= 1 && seconds <= 3) HapticFeedback.lightImpact();
    }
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
        // Vinheta cinematográfica do apresentador; se faltar, cai
        // para a abertura clássica e depois para a cena estática.
        asset: '$_videos/apresentador.mp4',
        fallbackAsset: '$_videos/abertura.mp4',
        image: '$_imagens/apresentador.webp',
        title: 'COMPLETE A FRASE!',
        subtitle: 'O Turi apresenta: escreva a continuação mais engraçada',
        max: const Duration(milliseconds: 4200),
        efeito: EfeitoSonoro.vinheta,
      ),
      'votacao' => (
        key: 'votacao-$rodada',
        asset: '$_videos/votacao.mp4',
        fallbackAsset: null,
        image: '$_imagens/cena-votacao.webp',
        title: 'HORA DE VOTAR!',
        subtitle: 'Qual resposta é a mais engraçada?',
        max: const Duration(milliseconds: 2400),
        efeito: null,
      ),
      'resultados' => (
        key: 'resultados-$rodada',
        asset: '$_videos/resultados.mp4',
        fallbackAsset: null,
        image: '$_imagens/cena-resultados.webp',
        title: 'E O POVO ESCOLHEU…',
        subtitle: 'Vamos revelar os autores',
        max: const Duration(milliseconds: 2400),
        efeito: null,
      ),
      'fim' => (
        key: 'podio',
        asset: '$_videos/podio.mp4',
        fallbackAsset: null,
        image: '$_imagens/cena-podio.webp',
        title: 'TEMOS UM VENCEDOR!',
        subtitle: 'Confira o pódio final',
        max: const Duration(milliseconds: 3800),
        efeito: null,
      ),
      _ => null,
    };
    if (candidate == null || _shownOverlays.contains(candidate.key)) return;
    _shownOverlays.add(candidate.key);
    // Movimento reduzido: sem vídeo segurando a tela, direto para a fase.
    if (TurmoraMotion.reduced(context)) return;
    if (candidate.efeito != null) {
      ServicoDeSom.instancia.efeito(candidate.efeito!);
    }
    setState(() {
      _overlay = (
        asset: candidate.asset,
        fallbackAsset: candidate.fallbackAsset,
        image: candidate.image,
        title: candidate.title,
        subtitle: candidate.subtitle,
        max: candidate.max,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_fase == 'aguardando') {
      return const _WaitingPoster(
        title: 'A partida já vai começar!',
        body: 'A frase aparece aqui para todo mundo ao mesmo tempo.',
      );
    }
    final overlay = _overlay;
    return Stack(
      children: [
        _panel(),
        if (overlay != null)
          Positioned.fill(
            child: _FraseVideoTransition(
              asset: overlay.asset,
              fallbackAsset: overlay.fallbackAsset,
              fallbackImage: overlay.image,
              title: overlay.title,
              subtitle: overlay.subtitle,
              maxDuration: overlay.max,
              onDone: () {
                if (!mounted) return;
                setState(() => _overlay = null);
                // Se a fase virou enquanto o vídeo passava, mostra a
                // transição da fase atual em seguida.
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _maybeOverlay();
                  _maybeQuadro();
                });
              },
            ),
          ),
        if (_quadroOverlay && overlay == null)
          Positioned.fill(
            child: _QuadroAnnouncement(
              quadro: _quadro,
              rodada: _rodada,
              totalRodadas: _totalRodadas,
              onDone: () {
                if (mounted) setState(() => _quadroOverlay = false);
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
        child: _FraseBackground(
          cena: switch (_fase) {
            'votacao' => '$_imagens/cena-votacao.webp',
            'resultados' => '$_imagens/cena-resultados.webp',
            'fim' => '$_imagens/cena-podio.webp',
            _ => '$_imagens/cena-escrita.webp',
          },
          accent: _quadro.color,
          // Luz baixa no suspense da revelação, palco aceso no pódio.
          light: switch (_fase) {
            'resultados' => _StageLight.suspense,
            'fim' => _StageLight.celebracao,
            _ => _StageLight.normal,
          },
          child: Stack(
            children: [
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
                    const SizedBox(height: 14),
                    TurmoraAnimatedSwap(
                      child: KeyedSubtree(
                        key: ValueKey('fase-$_fase-$_rodada'),
                        child: switch (_fase) {
                          'escrita' => _writing(),
                          'votacao' => _voting(),
                          'resultados' => _results(),
                          'fim' => _podium(),
                          _ => const SizedBox.shrink(),
                        },
                      ),
                    ),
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
    final faseLabel = switch (_fase) {
      'escrita' => 'ESCREVA!',
      'votacao' => 'VOTE!',
      'resultados' => 'RESULTADO',
      'fim' => 'PÓDIO',
      _ => 'COMPLETE A FRASE',
    };
    final faseColor = switch (_fase) {
      'escrita' => FraseColors.rosa,
      'votacao' => FraseColors.turquesa,
      'resultados' => FraseColors.laranja,
      'fim' => FraseColors.amarelo,
      _ => FraseColors.azul,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'QUADRO $_rodada DE $_totalRodadas · ${_quadro.nome.toUpperCase()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: FraseColors.amarelo,
                ),
              ),
            ),
            if (_modoId != null) ...[
              _Sticker(
                'MODO ${(_regras['modoNome'] as String? ?? _modoLabel(_modoId)).toUpperCase()}',
                color: FraseColors.azul,
              ),
              const SizedBox(width: 8),
            ],
            _Sticker(faseLabel, color: faseColor),
          ],
        ),
        const SizedBox(height: 12),
        _etapaStepper(),
        if (_totalRodadas <= 10) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 1; i <= _totalRodadas; i++) ...[
                AnimatedContainer(
                  duration: TurmoraMotion.micro,
                  width: i == _rodada ? 22 : 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: i < _rodada
                        ? FraseColors.verde
                        : i == _rodada
                        ? FraseColors.amarelo
                        : FraseColors.papel.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: FraseColors.tinta, width: 1.5),
                  ),
                ),
                if (i < _totalRodadas) const SizedBox(width: 5),
              ],
            ],
          ),
        ],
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.bolt_rounded,
                    size: 19,
                    color: FraseColors.tinta,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      _rodadaFinalDobro
                          ? 'RODADA FINAL · PONTOS EM DOBRO!'
                          : 'RODADA FINAL · ÚLTIMA CHANCE!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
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

  /// Etapas do quadro, sempre visíveis: o jogador sabe onde está,
  /// o que já passou e o que vem depois (escreva → vote → revele →
  /// pódio). Uma ação por vez, sem tela confusa.
  Widget _etapaStepper() {
    const etapas = [
      (Icons.edit_rounded, 'Escreva'),
      (Icons.how_to_vote_rounded, 'Vote'),
      (Icons.visibility_rounded, 'Revele'),
      (Icons.emoji_events_rounded, 'Pódio'),
    ];
    final atual = switch (_fase) {
      'votacao' => 1,
      'resultados' => 2,
      'fim' => 3,
      _ => 0,
    };
    return Row(
      children: [
        for (var i = 0; i < etapas.length; i++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: TurmoraMotion.micro,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: i == atual
                    ? FraseColors.amarelo
                    : i < atual
                    ? FraseColors.verde.withValues(alpha: 0.85)
                    : FraseColors.papel.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: FraseColors.tinta, width: 2),
                boxShadow: i == atual
                    ? [
                        BoxShadow(
                          color: FraseColors.amarelo.withValues(alpha: 0.55),
                          blurRadius: 12,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    i < atual ? Icons.check_rounded : etapas[i].$1,
                    size: 14,
                    color: i <= atual ? FraseColors.tinta : Colors.white,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      etapas[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: i <= atual ? FraseColors.tinta : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (i < etapas.length - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }

  /// A frase em cartaz grande: categoria em etiqueta e o começo da frase
  /// com a lacuna esperando a continuação.
  Widget _phrasePoster({bool compact = false}) {
    final quadro = _quadro;
    final frase = quadro.prompt;
    final categoria = quadro.categoria;
    return _PosterCard(
      accent: quadro.color,
      rotation: -0.01,
      padding: EdgeInsets.all(compact ? 16 : 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (categoria.isNotEmpty)
                _Sticker(categoria.toUpperCase(), color: quadro.color),
              const Spacer(),
              const Icon(
                Icons.format_quote_rounded,
                size: 22,
                color: FraseColors.rosa,
              ),
            ],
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
          if (!compact) ...[
            const SizedBox(height: 12),
            Container(
              height: 7,
              width: 150,
              decoration: BoxDecoration(
                color: FraseColors.rosa,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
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
          _statusChip(jogadores[i], voting: voting),
      ],
    );
  }

  Widget _statusChip(Map<String, Object?> jogador, {required bool voting}) {
    final done = voting
        ? jogador['jaVotou'] == true
        : jogador['jaRespondeu'] == true;
    return AnimatedContainer(
      duration: TurmoraMotion.micro,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: done
            ? FraseColors.verde
            : FraseColors.papel.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: FraseColors.tinta, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PlayerBadge.fromMap(jogador, size: 22),
          const SizedBox(width: 6),
          Icon(
            done ? Icons.check_rounded : Icons.hourglass_empty_rounded,
            size: 14,
            color: done ? FraseColors.tinta : Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            '${jogador['nome']}${jogador['souEu'] == true ? ' (você)' : ''}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: done ? FraseColors.tinta : Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// Cartaz persistente do quadro: nome, regra em uma frase e limites.
  /// O jogador sempre sabe qual é o desafio e o que fazer.
  Widget _quadroCard() {
    final quadro = _quadro;
    return _PosterCard(
      accent: quadro.color,
      rotation: -0.008,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: quadro.color,
              shape: BoxShape.circle,
              border: Border.all(color: FraseColors.tinta, width: 2.5),
            ),
            child: Icon(
              quadro.icon,
              size: 24,
              color: quadro.isFinal ? FraseColors.tinta : Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quadro.nome.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                    color: FraseColors.tinta,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  quadro.regra,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF5A4E7A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _Sticker(
            'ATÉ ${quadro.limiteCaracteres} LETRAS',
            color: FraseColors.tinta,
          ),
        ],
      ),
    );
  }

  // --- Fase de escrita ---

  Widget _writing() {
    final minha = view['minhaResposta'] as String?;
    final responderam = view['quantosResponderam'] as int? ?? 0;
    final total = view['totalJogadores'] as int? ?? 0;
    final sent = minha != null && !_editing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TuriStrip(
          key: ValueKey('turi-escrita-$_rodada'),
          moment: _rodada == 1 ? HostMoment.regra : HostMoment.comecou,
          seed: _rodada * 7,
          round: _rodada,
          totalRounds: _totalRodadas,
          tip: sent
              ? 'Resposta no palco! Agora é esperar a turma. '
                    'Depois: votação anônima, sem saber quem escreveu o quê.'
              : _rodada == 1
              ? 'Cada rodada é um quadro diferente. Agora: escreva um '
                    'final engraçado. Depois a turma vota nas respostas '
                    'anônimas: $_pontosPorVoto pontos por voto'
                    '${_bonusMaisVotada > 0 ? ' e bônus de $_bonusMaisVotada para a mais votada' : ''}!'
              : 'Agora: um final curto e absurdo costuma vencer. '
                    'Depois: votação anônima. Valendo!',
        ),
        const SizedBox(height: 14),
        TurmoraEntrance(child: _quadroCard()),
        const SizedBox(height: 14),
        const _AmbientBanner(asset: '$_videos/escrita.mp4'),
        const SizedBox(height: 16),
        TurmoraEntrance(index: 1, child: _phrasePoster()),
        const SizedBox(height: 16),
        TurmoraAnimatedSwap(
          child: sent
              ? KeyedSubtree(
                  key: const ValueKey('enviada'),
                  child: _sentCard(minha),
                )
              : KeyedSubtree(
                  key: const ValueKey('editando'),
                  child: _inputCard(minha),
                ),
        ),
        const SizedBox(height: 18),
        _CrowdProgress(
          done: responderam,
          total: total,
          label: 'A turma escrevendo…',
        ),
        const SizedBox(height: 10),
        _statusChips(voting: false),
        if (widget.isHost) ...[
          const SizedBox(height: 16),
          _FraseButton(
            label: 'Encerrar escrita e votar ($responderam/$total)',
            icon: Icons.how_to_vote_rounded,
            color: FraseColors.azul,
            onPressed: () => widget.onAction({'kind': 'avancar'}),
          ),
          if (responderam < total) ...[
            const SizedBox(height: 8),
            Text(
              _roboAtivo
                  ? 'Quem não responder entra com a resposta do Robô da Mansão.'
                  : 'Quem não responder fica sem resposta nesta rodada.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _sentCard(String minha) {
    return _PosterCard(
      accent: FraseColors.verde,
      rotation: 0.008,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: FraseColors.verde,
                  shape: BoxShape.circle,
                  border: Border.all(color: FraseColors.tinta, width: 2.5),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 22,
                  color: FraseColors.tinta,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'Resposta no palco!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: FraseColors.tinta,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '"$minha"',
            style: const TextStyle(
              fontSize: 17,
              height: 1.3,
              fontWeight: FontWeight.w800,
              color: FraseColors.tinta,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pode trocar até o relógio zerar.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF5A4E7A),
            ),
          ),
          const SizedBox(height: 12),
          _FraseButton(
            label: 'Trocar resposta',
            icon: Icons.edit_rounded,
            color: FraseColors.turquesa,
            onPressed: () => setState(() {
              _answerController.text = minha;
              _answerController.selection = TextSelection.collapsed(
                offset: minha.length,
              );
              _editing = true;
            }),
          ),
        ],
      ),
    );
  }

  Widget _inputCard(String? minha) {
    return _PosterCard(
      accent: FraseColors.rosa,
      rotation: 0.008,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _answerController,
            maxLength: _quadro.limiteCaracteres,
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
              counterText: '',
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _answerController,
            builder: (context, value, _) {
              final texto = value.text.trim();
              final frase = _quadro.prompt.replaceAll('…', '').trim();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Spacer(),
                      Text(
                        '${value.text.length}/${_quadro.limiteCaracteres}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF8A7FA8),
                        ),
                      ),
                    ],
                  ),
                  if (texto.isNotEmpty && frase.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: FraseColors.amarelo.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: FraseColors.tinta, width: 2),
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
                  ],
                  const SizedBox(height: 12),
                  _FraseButton(
                    label: minha == null ? 'Enviar resposta' : 'Enviar troca',
                    icon: Icons.send_rounded,
                    sound: false,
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
        ],
      ),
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
        _TuriStrip(
          key: ValueKey('turi-votacao-$_rodada'),
          moment: HostMoment.votacao,
          seed: _rodada * 7 + 1,
          round: _rodada,
          totalRounds: _totalRodadas,
          tip: meuVoto != null
              ? 'Voto registrado — pode trocar até o relógio zerar. '
                    'Depois: revelo os autores, com avatar e tudo!'
              : _quadro.categoria.toLowerCase().contains('polêm') ||
                    _quadro.nome.toLowerCase().contains('polêm')
              ? 'Agora: opinião leve, debate e risada — sem ofensa. '
                    'Vote na mais engraçada!'
              : 'Agora: toque na mais engraçada. Não vale votar na sua! '
                    'Depois eu revelo quem escreveu cada uma.',
        ),
        const SizedBox(height: 14),
        _phrasePoster(compact: true),
        const SizedBox(height: 16),
        Row(
          children: [
            _Sticker(
              _quadro.nome.toUpperCase(),
              color: _quadro.color,
              icon: _quadro.icon,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          _quadro.perguntaVoto,
          style: _posterTitle(20, color: Colors.white),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < respostas.length; i++) ...[
          TurmoraEntrance(index: i, child: _voteCard(respostas[i], i, meuVoto)),
          const SizedBox(height: 14),
        ],
        _CrowdProgress(done: votaram, total: total, label: 'A turma votando…'),
        const SizedBox(height: 10),
        _statusChips(voting: true),
        if (widget.isHost) ...[
          const SizedBox(height: 16),
          _FraseButton(
            label: 'Encerrar votação ($votaram/$total)',
            icon: Icons.emoji_events_rounded,
            color: FraseColors.azul,
            onPressed: () => widget.onAction({'kind': 'avancar'}),
          ),
        ],
      ],
    );
  }

  Widget _voteCard(Map<String, Object?> resposta, int i, String? meuVoto) {
    final mine = resposta['minha'] == true;
    final selected = meuVoto == resposta['id'];
    return Semantics(
      button: !mine,
      selected: selected,
      label: mine
          ? 'Sua resposta: ${resposta['texto']}'
          : 'Votar em: ${resposta['texto']}',
      child: _PosterCard(
        accent: selected ? FraseColors.rosa : FraseColors.acento(i),
        rotation: i.isEven ? -0.012 : 0.012,
        selected: selected,
        dimmed: mine,
        onTap: mine
            ? null
            : () => widget.onAction({
                'kind': 'voto',
                'respostaId': resposta['id'],
              }),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: FraseColors.acento(i),
                shape: BoxShape.circle,
                border: Border.all(color: FraseColors.tinta, width: 2.5),
              ),
              child: Text(
                String.fromCharCode(65 + i),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${resposta['texto']}',
                style: const TextStyle(
                  fontSize: 18.5,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                  color: FraseColors.tinta,
                ),
              ),
            ),
            if (mine)
              const _Sticker('SUA RESPOSTA', color: FraseColors.tinta)
            else if (selected)
              const _Sticker('SEU VOTO', icon: Icons.check_rounded),
          ],
        ),
      ),
    );
  }

  // --- Resultados da rodada, com revelação em etapas ---

  Widget _results() {
    final resultados = _mapList(view['resultados'])
      ..sort((a, b) {
        final byVotes = (b['votos'] as int? ?? 0).compareTo(
          a['votos'] as int? ?? 0,
        );
        if (byVotes != 0) return byVotes;
        return (b['pontos'] as int? ?? 0).compareTo(a['pontos'] as int? ?? 0);
      });
    // Reserva de personalização: se a entrada não trouxer avatar/cor,
    // busca no mapa de perfis da visão pelo autorId.
    final perfis = view['perfis'] is Map
        ? (view['perfis'] as Map).map((k, v) => MapEntry(k.toString(), v))
        : const <String, Object?>{};
    for (final resultado in resultados) {
      final perfil = perfis[resultado['autorId']];
      if (perfil is Map) {
        resultado['avatarId'] ??= perfil['avatarId'];
        resultado['corId'] ??= perfil['corId'];
      }
    }
    final maxVotos = resultados.fold<int>(
      0,
      (best, r) =>
          (r['votos'] as int? ?? 0) > best ? (r['votos'] as int? ?? 0) : best,
    );
    final ultima = _rodada >= _totalRodadas;
    // Pontos ganhos na rodada por jogador, para o placar mostrar o salto.
    final deltas = <String, int>{};
    for (final r in resultados) {
      final autorId = r['autorId'] as String?;
      if (autorId != null) {
        deltas[autorId] = (deltas[autorId] ?? 0) + (r['pontos'] as int? ?? 0);
      }
    }
    return _StagedReveal(
      key: ValueKey('revelacao-$_rodada'),
      builder: (context, step) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TuriStrip(
              key: ValueKey('turi-resultados-$_rodada'),
              moment: HostMoment.revelacao,
              seed: _rodada * 7 + 2,
              round: _rodada,
              totalRounds: _totalRodadas,
              tip: step == 0
                  ? 'Luz baixa… primeiro os votos. Segura essa emoção!'
                  : step == 1
                  ? 'E os autores são… olha o avatar de quem brilhou!'
                  : '$_pontosPorVoto pontos por voto'
                        '${_bonusMaisVotada > 0 ? ' e bônus de $_bonusMaisVotada para a mais votada' : ''}. '
                        '${ultima ? 'Depois: o pódio final!' : 'Depois: o próximo quadro.'}',
            ),
            const SizedBox(height: 14),
            _phrasePoster(compact: true),
            const SizedBox(height: 16),
            for (var i = 0; i < resultados.length; i++) ...[
              TurmoraEntrance(
                index: i,
                child: _resultCard(resultados[i], i, maxVotos, step),
              ),
              const SizedBox(height: 14),
            ],
            AnimatedSize(
              duration: TurmoraMotion.swap,
              curve: TurmoraMotion.curve,
              alignment: Alignment.topCenter,
              child: step >= 2
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _scoreboard(deltas: deltas),
                        const SizedBox(height: 16),
                        if (widget.isHost)
                          _FraseButton(
                            label: ultima
                                ? 'Ver o pódio final'
                                : 'Próxima rodada',
                            icon: Icons.arrow_forward_rounded,
                            onPressed: () =>
                                widget.onAction({'kind': 'avancar'}),
                          )
                        else
                          Text(
                            ultima ? 'O pódio já vem aí…' : 'A próxima rodada começa sozinha em instantes…',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        );
      },
    );
  }

  Widget _resultCard(
    Map<String, Object?> resultado,
    int i,
    int maxVotos,
    int step,
  ) {
    final winner = resultado['vencedora'] == true;
    final votos = resultado['votos'] as int? ?? 0;
    return _PosterCard(
      accent: winner ? FraseColors.amarelo : FraseColors.acento(i),
      rotation: i.isEven ? 0.01 : -0.01,
      selected: winner && step >= 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${resultado['texto']}',
                  style: const TextStyle(
                    fontSize: 18.5,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                    color: FraseColors.tinta,
                  ),
                ),
              ),
              if (winner)
                TurmoraEntrance(
                  child: Transform.rotate(
                    angle: 0.18,
                    child: const Icon(
                      Icons.star_rounded,
                      size: 34,
                      color: FraseColors.laranja,
                      shadows: [
                        Shadow(color: FraseColors.tinta, offset: Offset(2, 2)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 11),
          // Barra de votos: cresce em cascata na revelação.
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 14,
                  decoration: BoxDecoration(
                    color: FraseColors.tinta.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: FraseColors.tinta, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: maxVotos == 0 ? 0.0 : votos / maxVotos),
                      duration: Duration(milliseconds: 600 + i * 110),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: value.clamp(0.0, 1.0),
                        child: ColoredBox(
                          color: winner
                              ? FraseColors.laranja
                              : FraseColors.acento(i),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _miniChip(
                Icons.how_to_vote_rounded,
                votos == 1 ? '1 voto' : '$votos votos',
                FraseColors.turquesa,
                Colors.white,
              ),
            ],
          ),
          const SizedBox(height: 11),
          // Autor e pontos só depois do suspense (etapa 1 em diante).
          AnimatedSwitcher(
            duration: TurmoraMotion.swap,
            switchInCurve: TurmoraMotion.curveSpring,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.85, end: 1).animate(animation),
                child: child,
              ),
            ),
            child: step >= 1
                ? Wrap(
                    key: const ValueKey('autor-revelado'),
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      // Autor revelado com avatar + cor + nome: a
                      // personalização aparece na hora do brilho.
                      Container(
                        padding: const EdgeInsets.fromLTRB(4, 3, 11, 3),
                        decoration: BoxDecoration(
                          color: FraseColors.tinta,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: winner
                                ? FraseColors.amarelo
                                : FraseColors.tinta,
                            width: 2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _PlayerBadge(
                              nome: '${resultado['autor'] ?? '?'}',
                              avatarId:
                                  (resultado['avatarId'] ??
                                          resultado['autorAvatarId'])
                                      as String?,
                              corId:
                                  (resultado['corId'] ??
                                          resultado['autorCorId'])
                                      as String?,
                              size: 26,
                              robo: resultado['robo'] == true,
                              ring: winner,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              '${resultado['autor']}'
                              '${resultado['minha'] == true ? ' (você)' : ''}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _miniChip(
                        Icons.add_circle_rounded,
                        '+${resultado['pontos']} pts',
                        FraseColors.rosa,
                        Colors.white,
                      ),
                      if (winner)
                        _miniChip(
                          Icons.star_rounded,
                          'a mais votada',
                          FraseColors.amarelo,
                          FraseColors.tinta,
                        ),
                      if (resultado['voteiNela'] == true)
                        _miniChip(
                          Icons.favorite_rounded,
                          'seu voto',
                          FraseColors.amarelo,
                          FraseColors.tinta,
                        ),
                      if (resultado['robo'] == true &&
                          resultado['roboPontuou'] != true &&
                          votos > 0)
                        _miniChip(
                          Icons.smart_toy_rounded,
                          'só a melhor do robô pontua',
                          FraseColors.tinta,
                          FraseColors.amarelo,
                        ),
                    ],
                  )
                : Row(
                    key: const ValueKey('autor-secreto'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _miniChip(
                        Icons.visibility_off_rounded,
                        'Autor: ???',
                        FraseColors.tinta.withValues(alpha: 0.55),
                        Colors.white,
                      ),
                      const SizedBox(width: 8),
                      const TurmoraPulseDot(color: FraseColors.rosa, size: 8),
                    ],
                  ),
          ),
        ],
      ),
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

  Widget _scoreboard({Map<String, int> deltas = const {}}) {
    final placar = _mapList(view['placar']);
    return _PosterCard(
      accent: FraseColors.azul,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.leaderboard_rounded,
                size: 19,
                color: FraseColors.tinta,
              ),
              const SizedBox(width: 8),
              const Text(
                'PLACAR',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: FraseColors.tinta,
                ),
              ),
              const Spacer(),
              _Sticker(
                _fase == 'fim' ? 'FINAL' : 'RODADA $_rodada',
                color: FraseColors.azul,
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < placar.length; i++)
            TurmoraEntrance(
              index: i,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 29,
                      height: 29,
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
                    _PlayerBadge.fromMap(placar[i], size: 34, ring: i == 0),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        '${placar[i]['nome']}'
                        '${placar[i]['souEu'] == true ? ' (você)' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: placar[i]['souEu'] == true
                              ? FontWeight.w900
                              : FontWeight.w800,
                          color: FraseColors.tinta,
                        ),
                      ),
                    ),
                    if ((deltas[placar[i]['id']] ?? 0) > 0) ...[
                      _miniChip(
                        Icons.trending_up_rounded,
                        '+${deltas[placar[i]['id']]}',
                        FraseColors.verde,
                        FraseColors.tinta,
                      ),
                      const SizedBox(width: 8),
                    ],
                    TurmoraAnimatedNumber(
                      value: placar[i]['pontos'] as int? ?? 0,
                      suffix: ' pts',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: FraseColors.tinta,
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
        ? 118.0
        : posicao == 2
        ? 80.0
        : 58.0;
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
    final robotWon =
        vencedores.length == 1 &&
        vencedores.first == CompleteFraseGame.robotName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TuriStrip(
          key: const ValueKey('turi-podio'),
          moment: HostMoment.celebracao,
          seed: 99,
          tip: robotWon
              ? 'A máquina foi a mais engraçada da noite. '
                    'Depois do pódio, que tal uma revanche?'
              : 'E a turma vai à loucura! Confira o pódio e o placar '
                    'final — depois, revanche na mesma sala se quiserem.',
        ),
        const SizedBox(height: 18),
        TurmoraEntrance(
          child: Column(
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                size: 66,
                color: FraseColors.amarelo,
                shadows: [
                  Shadow(color: FraseColors.tinta, offset: Offset(3, 3)),
                ],
              ),
              const SizedBox(height: 8),
              Transform.rotate(
                angle: -0.015,
                child: Text(
                  vencedores.length > 1
                      ? 'EMPATE NO TOPO!'
                      : vencedores.isEmpty
                      ? 'NINGUÉM PONTUOU!'
                      : robotWon
                      ? 'O ROBÔ VENCEU!'
                      : '${vencedores.first} VENCEU!',
                  textAlign: TextAlign.center,
                  style: _posterTitle(31),
                ),
              ),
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
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final entry in visual)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  // O 3º sobe primeiro, o campeão por último: suspense.
                  child: TurmoraEntrance(
                    index: 3 - posicaoDe(entry),
                    child: _podiumColumn(
                      entry,
                      posicaoDe(entry),
                      alturaDe(posicaoDe(entry)),
                      corDe(posicaoDe(entry)),
                    ),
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
            icon: Icons.replay_rounded,
            onPressed: () => widget.onAction({'kind': 'jogar_de_novo'}),
          )
        else
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TurmoraPulseDot(color: FraseColors.amarelo, size: 8),
              SizedBox(width: 9),
              Flexible(
                child: Text(
                  'Esperando o anfitrião decidir se joga de novo…',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _podiumColumn(
    Map<String, Object?> entry,
    int posicao,
    double altura,
    Color cor,
  ) {
    final champion = posicao == 1;
    return Column(
      children: [
        if (champion)
          const Icon(
            Icons.workspace_premium_rounded,
            size: 30,
            color: FraseColors.amarelo,
            shadows: [Shadow(color: FraseColors.tinta, offset: Offset(2, 2))],
          )
        else
          const SizedBox(height: 30),
        const SizedBox(height: 6),
        // Avatar do jogador sob o holofote do pódio: campeão maior,
        // com anel dourado e poça de luz atrás.
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                (champion ? FraseColors.amarelo : cor).withValues(
                  alpha: champion ? 0.55 : 0.3,
                ),
                Colors.transparent,
              ],
            ),
          ),
          child: TurmoraEntrance(
            index: 3 - posicao,
            child: _PlayerBadge.fromMap(
              entry,
              size: champion ? 72 : 56,
              ring: champion,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${entry['nome']}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: champion ? 17 : 15,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        TurmoraAnimatedNumber(
          value: entry['pontos'] as int? ?? 0,
          suffix: ' pts',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: FraseColors.amarelo,
          ),
        ),
        const SizedBox(height: 8),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: altura),
          duration: Duration(milliseconds: 650 + posicao * 200),
          curve: Curves.easeOutBack,
          builder: (context, value, _) => Container(
            height: value.clamp(0, altura),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              color: cor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
              border: Border.all(color: FraseColors.tinta, width: 3),
              boxShadow: const [
                BoxShadow(color: FraseColors.tinta, offset: Offset(4, 4)),
              ],
            ),
            child: Text(
              '$posicaoº',
              style: TextStyle(
                fontSize: champion ? 27 : 23,
                fontWeight: FontWeight.w900,
                color: champion ? FraseColors.tinta : Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Revelação em etapas dos resultados: primeiro os votos, depois os
/// autores e pontos, por fim o placar. Toque pula direto para o fim;
/// movimento reduzido mostra tudo de uma vez. Nunca segura o fluxo: a
/// fase avança sozinha pelo relógio do anfitrião de qualquer jeito.
class _StagedReveal extends StatefulWidget {
  const _StagedReveal({super.key, required this.builder});

  final Widget Function(BuildContext context, int step) builder;

  @override
  State<_StagedReveal> createState() => _StagedRevealState();
}

class _StagedRevealState extends State<_StagedReveal> {
  int _step = 0;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    _timers.add(Timer(const Duration(milliseconds: 1150), () => _go(1)));
    _timers.add(Timer(const Duration(milliseconds: 2300), () => _go(2)));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TurmoraMotion.reduced(context) && _step < 2) {
      _step = 2;
      for (final timer in _timers) {
        timer.cancel();
      }
    }
  }

  void _go(int step) {
    if (!mounted || _step >= step) return;
    setState(() => _step = step);
    if (step == 1) {
      ServicoDeSom.instancia.tocarCueFrase(CueSonoroFrase.revelacao);
      HapticFeedback.selectionClick();
    }
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _step < 2 ? () => _go(2) : null,
      child: widget.builder(context, _step),
    );
  }
}
