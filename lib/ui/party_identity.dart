/// Identidades visuais independentes para os jogos de festa do Turmora.
library;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';

enum PartyArtStyle { standard, sketchbook, caseFile, quizShow, theater }

class PartyArtTokens {
  const PartyArtTokens({
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.surface,
    required this.surfaceRaised,
    required this.card,
    required this.accent,
    required this.secondary,
    required this.outline,
    required this.shadow,
    required this.track,
    required this.headingGlow,
    required this.heroTop,
    required this.heroBottom,
    required this.cardRadius,
    required this.buttonRadius,
    required this.heroRadius,
  });

  final Color backgroundTop;
  final Color backgroundBottom;
  final Color surface;
  final Color surfaceRaised;
  final Color card;
  final Color accent;
  final Color secondary;
  final Color outline;
  final Color shadow;
  final Color track;
  final Color headingGlow;
  final Color heroTop;
  final Color heroBottom;
  final double cardRadius;
  final double buttonRadius;
  final double heroRadius;
}

PartyArtTokens partyArtTokens(PartyArtStyle style) => switch (style) {
  PartyArtStyle.standard => const PartyArtTokens(
    backgroundTop: Color(0xFF211744),
    backgroundBottom: TurmoraColors.background,
    surface: TurmoraColors.surface,
    surfaceRaised: TurmoraColors.surfaceRaised,
    card: TurmoraColors.paper,
    accent: TurmoraColors.yellow,
    secondary: TurmoraColors.coral,
    outline: TurmoraColors.ink,
    shadow: TurmoraColors.ink,
    track: Color(0xFF463A69),
    headingGlow: Color(0x55319DFF),
    heroTop: Color(0x66120D2B),
    heroBottom: Color(0xE6120D2B),
    cardRadius: 20,
    buttonRadius: 16,
    heroRadius: 18,
  ),
  PartyArtStyle.sketchbook => const PartyArtTokens(
    backgroundTop: Color(0xFF342333),
    backgroundBottom: Color(0xFF17121F),
    surface: Color(0xFF3C2B3B),
    surfaceRaised: Color(0xFF50364B),
    card: Color(0xFFFFF2DF),
    accent: Color(0xFFFF5D8F),
    secondary: Color(0xFF2ED3C6),
    outline: Color(0xFF251827),
    shadow: Color(0xFFFF5D8F),
    track: Color(0xFF60475A),
    headingGlow: Color(0x99FF5D8F),
    heroTop: Color(0x5524162C),
    heroBottom: Color(0xE61B1322),
    cardRadius: 13,
    buttonRadius: 12,
    heroRadius: 13,
  ),
  PartyArtStyle.caseFile => const PartyArtTokens(
    backgroundTop: Color(0xFF2C151F),
    backgroundBottom: Color(0xFF0D0B13),
    surface: Color(0xFF30202A),
    surfaceRaised: Color(0xFF452633),
    card: Color(0xFFF7EBDD),
    accent: Color(0xFFFF5265),
    secondary: Color(0xFFF4C15D),
    outline: Color(0xFF501E2C),
    shadow: Color(0xFFB72C45),
    track: Color(0xFF56303D),
    headingGlow: Color(0xAAFF5265),
    heroTop: Color(0x66140B11),
    heroBottom: Color(0xF20D0B13),
    cardRadius: 8,
    buttonRadius: 9,
    heroRadius: 8,
  ),
  PartyArtStyle.quizShow => const PartyArtTokens(
    backgroundTop: Color(0xFF32195C),
    backgroundBottom: Color(0xFF100C29),
    surface: Color(0xFF39265E),
    surfaceRaised: Color(0xFF4D347A),
    card: Color(0xFFFFF3E8),
    accent: Color(0xFFB68CFF),
    secondary: Color(0xFFFFD76A),
    outline: Color(0xFF38225F),
    shadow: Color(0xFF8C5CE8),
    track: Color(0xFF564273),
    headingGlow: Color(0x99FFD76A),
    heroTop: Color(0x55231448),
    heroBottom: Color(0xE6100C29),
    cardRadius: 23,
    buttonRadius: 24,
    heroRadius: 25,
  ),
  PartyArtStyle.theater => const PartyArtTokens(
    backgroundTop: Color(0xFF0B2B43),
    backgroundBottom: Color(0xFF08111F),
    surface: Color(0xFF15354B),
    surfaceRaised: Color(0xFF1D465B),
    card: Color(0xFFE9FFF7),
    accent: Color(0xFF47E0C1),
    secondary: Color(0xFFFFB86B),
    outline: Color(0xFF0A2437),
    shadow: Color(0xFF159B86),
    track: Color(0xFF315365),
    headingGlow: Color(0x9947E0C1),
    heroTop: Color(0x66071C2D),
    heroBottom: Color(0xE608111F),
    cardRadius: 18,
    buttonRadius: 17,
    heroRadius: 19,
  ),
};

class PartyIdentityScope extends InheritedWidget {
  const PartyIdentityScope({
    super.key,
    required this.style,
    required super.child,
  });

  final PartyArtStyle style;

  static PartyArtStyle? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PartyIdentityScope>()?.style;

  @override
  bool updateShouldNotify(covariant PartyIdentityScope oldWidget) =>
      style != oldWidget.style;
}

/// Fundo e textura próprios, compartilhados por configuração, solo e multiplayer.
class PartyIdentityBackground extends StatelessWidget {
  const PartyIdentityBackground({
    super.key,
    required this.style,
    required this.child,
  });

  final PartyArtStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = partyArtTokens(style);
    return PartyIdentityScope(
      style: style,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [tokens.backgroundTop, tokens.backgroundBottom],
              ),
            ),
          ),
          IgnorePointer(
            child: CustomPaint(painter: _PartyIdentityPainter(style, tokens)),
          ),
          child,
        ],
      ),
    );
  }
}

class _PartyIdentityPainter extends CustomPainter {
  const _PartyIdentityPainter(this.style, this.tokens);

  final PartyArtStyle style;
  final PartyArtTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case PartyArtStyle.standard:
        break;
      case PartyArtStyle.sketchbook:
        _sketchbook(canvas, size);
        break;
      case PartyArtStyle.caseFile:
        _caseFile(canvas, size);
        break;
      case PartyArtStyle.quizShow:
        _quizShow(canvas, size);
        break;
      case PartyArtStyle.theater:
        _theater(canvas, size);
        break;
    }
  }

  void _sketchbook(Canvas canvas, Size size) {
    final pauta = Paint()
      ..color = const Color(0xFFB9D7EA).withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var y = 26.0; y < size.height; y += 34) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), pauta);
    }
    final margem = Paint()
      ..color = tokens.accent.withValues(alpha: 0.2)
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(size.width * 0.105, 0),
      Offset(size.width * 0.105, size.height),
      margem,
    );
    final pincel = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 5; i++) {
      pincel.color = (i.isEven ? tokens.accent : tokens.secondary)
          .withValues(alpha: 0.09);
      canvas.drawCircle(
        Offset(
          size.width * (0.74 + (i % 2) * 0.08),
          size.height * (0.16 + i * 0.13),
        ),
        18 + (i % 3) * 8,
        pincel,
      );
    }
  }

  void _caseFile(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 42) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y < size.height; y += 42) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final stringa = Paint()
      ..color = tokens.accent.withValues(alpha: 0.15)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final caminho = Path()
      ..moveTo(size.width * 0.04, size.height * 0.28)
      ..lineTo(size.width * 0.72, size.height * 0.46)
      ..lineTo(size.width * 0.94, size.height * 0.18)
      ..moveTo(size.width * 0.17, size.height * 0.82)
      ..lineTo(size.width * 0.72, size.height * 0.46)
      ..lineTo(size.width * 0.91, size.height * 0.86);
    canvas.drawPath(caminho, stringa);
    final alfinete = Paint()..color = tokens.secondary.withValues(alpha: 0.45);
    for (final p in [
      Offset(size.width * 0.72, size.height * 0.46),
      Offset(size.width * 0.17, size.height * 0.82),
      Offset(size.width * 0.91, size.height * 0.86),
    ]) {
      canvas.drawCircle(p, 4, alfinete);
    }
  }

  void _quizShow(Canvas canvas, Size size) {
    final centro = Offset(size.width * 0.5, size.height * 0.02);
    final raio = size.width * 0.9;
    final luz = Paint()
      ..shader = RadialGradient(
        colors: [
          tokens.accent.withValues(alpha: 0.15),
          tokens.accent.withValues(alpha: 0.035),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: centro, radius: raio));
    canvas.drawCircle(centro, raio, luz);
    final pontos = Paint()..color = tokens.secondary.withValues(alpha: 0.28);
    for (var x = 16.0; x < size.width; x += 25) {
      canvas.drawCircle(Offset(x, 18), 2.2, pontos);
      canvas.drawCircle(Offset(x, size.height - 18), 1.7, pontos);
    }
    final aro = Paint()
      ..color = tokens.accent.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.18),
      size.width * 0.39,
      aro,
    );
  }

  void _theater(Canvas canvas, Size size) {
    final cortina = Paint()
      ..color = tokens.accent.withValues(alpha: 0.085)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < 8; i++) {
      final x = size.width * (i / 7);
      final dobra = Path()
        ..moveTo(x, 0)
        ..cubicTo(
          x + (i.isEven ? 12 : -12),
          size.height * 0.22,
          x + (i.isEven ? -10 : 10),
          size.height * 0.58,
          x,
          size.height,
        );
      canvas.drawPath(dobra, cortina);
    }
    final piso = Paint()
      ..color = tokens.secondary.withValues(alpha: 0.13)
      ..strokeWidth = 1;
    for (var y = size.height * 0.82; y < size.height; y += 18) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), piso);
    }
    final foco = Paint()
      ..shader = RadialGradient(
        colors: [tokens.accent.withValues(alpha: 0.13), Colors.transparent],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.5, size.height * 0.16),
          radius: size.width * 0.6,
        ),
      );
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.16),
      size.width * 0.6,
      foco,
    );
  }

  @override
  bool shouldRepaint(covariant _PartyIdentityPainter oldDelegate) =>
      style != oldDelegate.style;
}

IconData partyIdentityIcon(PartyArtStyle style) => switch (style) {
  PartyArtStyle.standard => Icons.celebration_rounded,
  PartyArtStyle.sketchbook => Icons.brush_rounded,
  PartyArtStyle.caseFile => Icons.manage_search_rounded,
  PartyArtStyle.quizShow => Icons.help_rounded,
  PartyArtStyle.theater => Icons.theater_comedy_rounded,
};

/// Elementos decorativos que fecham a composição da capa do jogo.
class PartyIdentityHeroDecoration extends StatelessWidget {
  const PartyIdentityHeroDecoration({super.key, required this.style});

  final PartyArtStyle style;

  @override
  Widget build(BuildContext context) {
    final skin = partyArtTokens(style);
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(painter: _PartyHeroPainter(style, skin)),
      ),
    );
  }
}

class _PartyHeroPainter extends CustomPainter {
  const _PartyHeroPainter(this.style, this.skin);

  final PartyArtStyle style;
  final PartyArtTokens skin;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    switch (style) {
      case PartyArtStyle.standard:
        break;
      case PartyArtStyle.sketchbook:
        paint.color = skin.secondary.withValues(alpha: 0.38);
        final path = Path()
          ..moveTo(size.width * 0.64, size.height * 0.08)
          ..quadraticBezierTo(
            size.width * 0.76,
            size.height * 0.55,
            size.width * 0.98,
            size.height * 0.27,
          )
          ..moveTo(size.width * 0.72, size.height * 0.12)
          ..quadraticBezierTo(
            size.width * 0.82,
            size.height * 0.58,
            size.width * 0.96,
            size.height * 0.49,
          );
        canvas.drawPath(path, paint);
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(
            Offset(size.width * (0.72 + i * 0.055), size.height * 0.2),
            4 + (i % 2) * 2,
            Paint()..color = skin.accent.withValues(alpha: 0.5),
          );
        }
        break;
      case PartyArtStyle.caseFile:
        paint.color = skin.accent.withValues(alpha: 0.35);
        canvas.drawLine(
          Offset(size.width * 0.55, size.height * 0.16),
          Offset(size.width * 0.9, size.height * 0.56),
          paint,
        );
        canvas.drawLine(
          Offset(size.width * 0.68, size.height * 0.64),
          Offset(size.width * 0.9, size.height * 0.56),
          paint,
        );
        canvas.drawCircle(Offset(size.width * 0.9, size.height * 0.56), 8, paint);
        break;
      case PartyArtStyle.quizShow:
        final dots = Paint()..color = skin.secondary.withValues(alpha: 0.62);
        for (var row = 0; row < 3; row++) {
          for (var col = 0; col < 7; col++) {
            canvas.drawCircle(
              Offset(
                size.width * (0.61 + col * 0.052),
                size.height * (0.13 + row * 0.12),
              ),
              2.2,
              dots,
            );
          }
        }
        canvas.drawCircle(
          Offset(size.width * 0.83, size.height * 0.5),
          40,
          Paint()
            ..color = skin.accent.withValues(alpha: 0.18)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        break;
      case PartyArtStyle.theater:
        for (var i = 0; i < 4; i++) {
          final x = size.width * (0.7 + i * 0.08);
          final fold = Path()
            ..moveTo(x, 0)
            ..cubicTo(
              x - 12,
              size.height * 0.35,
              x + 12,
              size.height * 0.68,
              x,
              size.height,
            );
          paint.color = skin.accent.withValues(alpha: 0.3);
          canvas.drawPath(fold, paint);
        }
        final lights = Paint()..color = skin.secondary.withValues(alpha: 0.8);
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(
            Offset(size.width * (0.7 + i * 0.06), size.height * 0.13),
            2.5,
            lights,
          );
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _PartyHeroPainter oldDelegate) =>
      style != oldDelegate.style;
}
