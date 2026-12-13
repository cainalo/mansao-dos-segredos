/// Tema visual: pintura a óleo clássica, escuro, vermelho profundo e dourado.
library;

import 'package:material_ui/material_ui.dart';

class MansaoColors {
  static const background = Color(0xFF120A08);
  static const surface = Color(0xFF1E120C);
  static const surfaceLight = Color(0xFF2B1A10);
  static const deepRed = Color(0xFF6E1423);
  static const crimson = Color(0xFF8B1A1A);
  static const gold = Color(0xFFC9A227);
  static const goldLight = Color(0xFFD4AF37);
  static const ivory = Color(0xFFF3E9D2);
  static const muted = Color(0xFFB8A888);
}

ThemeData mansaoTheme() {
  const serif = 'serif';
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: MansaoColors.background,
    colorScheme: base.colorScheme.copyWith(
      primary: MansaoColors.gold,
      secondary: MansaoColors.crimson,
      surface: MansaoColors.surface,
      onSurface: MansaoColors.ivory,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: serif,
      bodyColor: MansaoColors.ivory,
      displayColor: MansaoColors.ivory,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: serif,
        fontSize: 20,
        letterSpacing: 2,
        color: MansaoColors.goldLight,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MansaoColors.deepRed,
        foregroundColor: MansaoColors.ivory,
        side: const BorderSide(color: MansaoColors.gold, width: 1),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        textStyle: const TextStyle(
          fontFamily: serif,
          fontSize: 17,
          letterSpacing: 1,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MansaoColors.goldLight,
        side: const BorderSide(color: MansaoColors.gold),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        textStyle: const TextStyle(fontFamily: serif, fontSize: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MansaoColors.surface,
      hintStyle: const TextStyle(color: MansaoColors.muted, fontFamily: serif),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: MansaoColors.gold),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: MansaoColors.goldLight, width: 2),
      ),
    ),
  );
}

/// Fundo ambientado: imagem da mansão escurecida + vinheta de luz de vela.
class MansaoBackground extends StatelessWidget {
  const MansaoBackground({super.key, required this.child, this.cover = false});
  final Widget child;
  final bool cover;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/capa.webp',
          fit: BoxFit.cover,
          opacity: AlwaysStoppedAnimation(cover ? 0.85 : 0.35),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.2),
              radius: 1.1,
              colors: [
                Colors.transparent,
                MansaoColors.background.withValues(alpha: cover ? 0.55 : 0.88),
              ],
            ),
          ),
        ),
        SafeArea(child: child),
      ],
    );
  }
}

/// Moldura dourada ornamentada, como quadro clássico.
class GoldFrame extends StatelessWidget {
  const GoldFrame({super.key, required this.child, this.padding = 16});
  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: MansaoColors.surface.withValues(alpha: 0.92),
        border: Border.all(color: MansaoColors.gold, width: 2),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.7),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          border: Border.all(
            color: MansaoColors.gold.withValues(alpha: 0.45),
          ),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Padding(padding: const EdgeInsets.all(8), child: child),
      ),
    );
  }
}

class TitleText extends StatelessWidget {
  const TitleText(this.text, {super.key, this.size = 30});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'serif',
        fontSize: size,
        letterSpacing: 2,
        color: MansaoColors.goldLight,
        shadows: const [Shadow(color: Colors.black, blurRadius: 8)],
      ),
    );
  }
}

class BodyText extends StatelessWidget {
  const BodyText(this.text, {super.key, this.size = 16, this.muted = false});
  final String text;
  final double size;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'serif',
        fontSize: size,
        height: 1.45,
        color: muted ? MansaoColors.muted : MansaoColors.ivory,
      ),
    );
  }
}

/// Retrato emoldurado do personagem.
class Portrait extends StatelessWidget {
  const Portrait({super.key, required this.female, this.height = 220});
  final bool female;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        border: Border.all(color: MansaoColors.gold, width: 3),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.8), blurRadius: 16),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Image.asset(
          female
              ? 'assets/images/retrato-dama.webp'
              : 'assets/images/retrato-cavalheiro.webp',
          fit: BoxFit.cover,
          width: double.infinity,
        ),
      ),
    );
  }
}
