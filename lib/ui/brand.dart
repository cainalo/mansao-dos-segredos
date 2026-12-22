/// Identidade geral da plataforma Turmora.
library;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';

abstract final class TurmoraColors {
  // Caverna escura suave (linguagem do Dabar): fundo quase preto
  // azulado, superfícies de vidro translúcido por cima.
  static const background = Color(0xFF0B0E14);
  static const backgroundLight = Color(0xFF161B26);
  static const surface = Color(0xFF1B2230);
  static const surfaceRaised = Color(0xFF232D3F);
  static const paper = Color(0xFFFFF8EB);
  static const ink = Color(0xFF21183E);
  static const muted = Color(0xFFC8C0DD);
  static const yellow = Color(0xFFFFC83D);
  static const blue = Color(0xFF3196FF);
  static const coral = Color(0xFFFF586F);
  static const mint = Color(0xFF53D6B0);
  static const border = Color(0x45FFFFFF);
}

ThemeData turmoraTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: TurmoraColors.background,
    // Toda troca de tela usa o mesmo movimento da plataforma.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: TurmoraPageTransitionsBuilder(),
        TargetPlatform.iOS: TurmoraPageTransitionsBuilder(),
        TargetPlatform.macOS: TurmoraPageTransitionsBuilder(),
        TargetPlatform.windows: TurmoraPageTransitionsBuilder(),
        TargetPlatform.linux: TurmoraPageTransitionsBuilder(),
        TargetPlatform.fuchsia: TurmoraPageTransitionsBuilder(),
      },
    ),
    colorScheme: base.colorScheme.copyWith(
      primary: TurmoraColors.yellow,
      secondary: TurmoraColors.coral,
      surface: TurmoraColors.surface,
      onSurface: TurmoraColors.paper,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: TurmoraColors.yellow,
      selectionColor: TurmoraColors.blue.withValues(alpha: 0.35),
      selectionHandleColor: TurmoraColors.yellow,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.06),
      hintStyle: const TextStyle(color: TurmoraColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: TurmoraColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: TurmoraColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: TurmoraColors.yellow, width: 1.6),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xE61B2230),
      contentTextStyle: const TextStyle(color: TurmoraColors.paper),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}

/// Fundo caverna fixo (imagem gerada) com véu escuro suave para
/// o conteúdo respirar. Atravessa as páginas principais e as
/// telas dos jogos: ao arrastar/trocar, só os elementos mudam.
class TurmoraFundoCaverna extends StatelessWidget {
  const TurmoraFundoCaverna({super.key, this.intensidade = 1});

  final double intensidade;

  static const String asset = 'assets/images/turmora/fundo-caverna.webp';

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: TurmoraColors.background),
        Image.asset(
          asset,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, erro, pilha) =>
              const ColoredBox(color: TurmoraColors.background),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.42 * intensidade),
                Colors.black.withValues(alpha: 0.18 * intensidade),
                Colors.black.withValues(alpha: 0.52 * intensidade),
              ],
              stops: const [0, 0.45, 1],
            ),
          ),
        ),
      ],
    );
  }
}

class TurmoraBackground extends StatelessWidget {
  const TurmoraBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [const TurmoraFundoCaverna(), child],
    );
  }
}

class TurmoraLogo extends StatelessWidget {
  const TurmoraLogo({
    super.key,
    this.markSize = 58,
    this.showTagline = true,
    this.compact = false,
  });

  final double markSize;
  final bool showTagline;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(markSize * 0.24),
          child: Image.asset(
            'assets/images/turmora/logo-redemoinho.webp',
            width: markSize,
            height: markSize,
            fit: BoxFit.cover,
            errorBuilder: (context, erro, pilha) => SizedBox(
              width: markSize,
              height: markSize,
              child: CustomPaint(painter: TurmoraMarkPainter()),
            ),
          ),
        ),
        SizedBox(width: compact ? 9 : 13),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'TURMORA',
              style: TextStyle(
                color: TurmoraColors.paper,
                fontSize: compact ? 19 : 24,
                fontWeight: FontWeight.w900,
                letterSpacing: compact ? 1.5 : 2.2,
                height: 1,
              ),
            ),
            if (showTagline) ...[
              const SizedBox(height: 6),
              Text(
                'PARA JOGAR JUNTO',
                style: TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: compact ? 8 : 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class TurmoraMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100;
    canvas.save();
    canvas.scale(scale);
    final shadow = Paint()..color = Colors.black.withValues(alpha: 0.24);

    void person(double x, double y, Color color, {double s = 1}) {
      final headCenter = Offset(x, y);
      final headRadius = 7.2 * s;
      final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 18 * s, y + 10 * s, 36 * s, 24 * s),
        Radius.circular(12 * s),
      );
      final paint = Paint()..color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(body.left, body.top + 2, body.width, body.height),
          Radius.circular(12 * s),
        ),
        shadow,
      );
      canvas.drawCircle(headCenter.translate(0, 2), headRadius, shadow);
      canvas.drawCircle(headCenter, headRadius, paint);
      canvas.drawRRect(body, paint);
    }

    // Três participantes formam um círculo aberto em torno da ideia central.
    person(50, 22, TurmoraColors.yellow, s: 1.05);
    person(27, 63, TurmoraColors.blue, s: 0.96);
    person(73, 63, TurmoraColors.coral, s: 0.96);

    final sparkle = Path()
      ..moveTo(50, 42)
      ..quadraticBezierTo(53, 49, 61, 52)
      ..quadraticBezierTo(53, 55, 50, 63)
      ..quadraticBezierTo(47, 55, 39, 52)
      ..quadraticBezierTo(47, 49, 50, 42)
      ..close();
    canvas.drawPath(sparkle, Paint()..color = TurmoraColors.paper);

    final mint = Paint()
      ..color = TurmoraColors.mint
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(12, 24), const Offset(16, 29), mint);
    canvas.drawLine(const Offset(88, 24), const Offset(84, 29), mint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class TurmoraPanel extends StatelessWidget {
  const TurmoraPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: TurmoraColors.yellow.withValues(alpha: 0.55),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: child,
    );
  }
}

class TurmoraActionButton extends StatelessWidget {
  const TurmoraActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return AnimatedOpacity(
      opacity: enabled ? 1 : 0.5,
      duration: TurmoraMotion.micro,
      child: TurmoraPressable(
        enabled: enabled,
        child: Material(
          color: TurmoraColors.yellow,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 56,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: TurmoraColors.ink, size: 20),
                  const SizedBox(width: 10),
                  Flexible(
                    child: AnimatedSwitcher(
                      duration: TurmoraMotion.micro,
                      child: Text(
                        label,
                        key: ValueKey<String>(label),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TurmoraColors.ink,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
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

class TurmoraOutlineButton extends StatelessWidget {
  const TurmoraOutlineButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      enabled: onPressed != null,
      child: Material(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: TurmoraColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: TurmoraColors.paper, size: 18),
                const SizedBox(width: 9),
                Text(
                  label,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontWeight: FontWeight.w700,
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
