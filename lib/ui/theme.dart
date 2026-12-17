/// Tema visual: pintura a óleo clássica escura com linguagem moderna —
/// cards de cantos bem arredondados, superfícies translúcidas com desfoque,
/// elementos flutuantes sobre o conteúdo, vermelho profundo e dourado.
library;

import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';

class MansaoColors {
  static const background = Color(0xFF120A08);
  static const surface = Color(0xFF241610);
  static const surfaceLight = Color(0xFF33200F);
  static const glass = Color(0xB8241610);
  static const deepRed = Color(0xFF6E1423);
  static const crimson = Color(0xFF9B1B30);
  static const gold = Color(0xFFC9A227);
  static const goldLight = Color(0xFFE3C565);
  static const ivory = Color(0xFFF6EDD8);
  static const muted = Color(0xFFC4B294);
  static const divider = Color(0x4DC9A227);
}

/// Raios generosos em toda a interface.
class MansaoRadius {
  static const card = 30.0;
  static const tile = 23.0;
  static const pill = 999.0;
}

ThemeData mansaoTheme() {
  const serif = 'serif';
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: MansaoColors.background,
    dividerColor: MansaoColors.divider,
    iconTheme: const IconThemeData(color: MansaoColors.ivory),
    colorScheme: base.colorScheme.copyWith(
      primary: MansaoColors.gold,
      secondary: MansaoColors.crimson,
      surface: MansaoColors.surface,
      onSurface: MansaoColors.ivory,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: MansaoColors.goldLight,
      selectionColor: MansaoColors.crimson.withValues(alpha: 0.38),
      selectionHandleColor: MansaoColors.gold,
    ),
    dividerTheme: const DividerThemeData(
      color: MansaoColors.divider,
      thickness: 1,
      space: 24,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: MansaoColors.deepRed,
      elevation: 16,
      contentTextStyle: const TextStyle(
        fontFamily: serif,
        color: MansaoColors.ivory,
        fontSize: 14.5,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MansaoRadius.tile),
        side: BorderSide(color: MansaoColors.gold.withValues(alpha: 0.55)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: MansaoColors.goldLight,
        textStyle: const TextStyle(fontFamily: serif, letterSpacing: 0.4),
      ),
    ),
    textTheme: base.textTheme.apply(
      fontFamily: serif,
      bodyColor: MansaoColors.ivory,
      displayColor: MansaoColors.ivory,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MansaoColors.glass,
      hintStyle: const TextStyle(color: MansaoColors.muted, fontFamily: serif),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(MansaoRadius.tile),
        borderSide: BorderSide(
          color: MansaoColors.gold.withValues(alpha: 0.35),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(MansaoRadius.tile),
        borderSide: BorderSide(
          color: MansaoColors.gold.withValues(alpha: 0.35),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(MansaoRadius.tile),
        borderSide: const BorderSide(color: MansaoColors.goldLight, width: 1.6),
      ),
    ),
  );
}

/// Fundo ambientado: pintura da mansão escurecida + vinheta de luz de vela.
/// O conteúdo rola por cima; barras flutuantes ficam nas bordas.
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
          opacity: AlwaysStoppedAnimation(cover ? 0.9 : 0.42),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                MansaoColors.background.withValues(alpha: cover ? 0.25 : 0.55),
                MansaoColors.background.withValues(alpha: cover ? 0.72 : 0.9),
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.25),
              radius: 1.15,
              colors: [
                Colors.transparent,
                MansaoColors.background.withValues(alpha: 0.55),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Superfície de vidro escuro: translúcida, com desfoque do fundo,
/// cantos bem arredondados, borda dourada fina e sombra suave.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = MansaoRadius.card,
    this.tint,
    this.borderAlpha = 0.32,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color? tint;
  final double borderAlpha;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: (tint ?? MansaoColors.surface).withValues(alpha: 0.62),
              borderRadius: borderRadius,
              border: Border.all(
                color: MansaoColors.gold.withValues(alpha: borderAlpha),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Pílula de vidro para informações curtas (fase, mapa, papel).
class GlassPill extends StatelessWidget {
  const GlassPill({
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(MansaoRadius.pill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: (accent ? MansaoColors.deepRed : MansaoColors.surface)
                .withValues(alpha: 0.66),
            borderRadius: BorderRadius.circular(MansaoRadius.pill),
            border: Border.all(
              color: MansaoColors.gold.withValues(alpha: accent ? 0.7 : 0.35),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: MansaoColors.goldLight),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'serif',
                    fontSize: 13.5,
                    letterSpacing: 0.6,
                    color: MansaoColors.ivory,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barra superior flutuante: flutua sobre o conteúdo, sem ocupar uma faixa
/// fixa da tela. À esquerda, a marca ou a fase; à direita, ações/contexto.
class FloatingTopBar extends StatelessWidget {
  const FloatingTopBar({super.key, required this.leading, this.trailing});

  final Widget leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: Row(
          children: [
            Flexible(child: leading),
            const Spacer(),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Barra de ação inferior flutuante e arredondada: a decisão principal da
/// tela mora aqui, sempre ao alcance do polegar.
class FloatingActionBar extends StatelessWidget {
  const FloatingActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: GlassCard(
          radius: 32,
          padding: const EdgeInsets.all(10),
          child: child,
        ),
      ),
    );
  }
}

/// Botão principal em pílula: vermelho profundo com borda dourada.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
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
    final enabled = onPressed != null;
    return AnimatedOpacity(
      opacity: enabled ? 1 : 0.45,
      duration: TurmoraMotion.micro,
      child: TurmoraPressable(
        enabled: enabled,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [MansaoColors.crimson, MansaoColors.deepRed],
            ),
            borderRadius: BorderRadius.circular(MansaoRadius.pill),
            border: Border.all(color: MansaoColors.gold.withValues(alpha: 0.8)),
            boxShadow: [
              BoxShadow(
                color: MansaoColors.deepRed.withValues(alpha: 0.55),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(MansaoRadius.pill),
              onTap: onPressed,
              child: Container(
                height: 58,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: MansaoColors.goldLight),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'serif',
                          fontSize: 17.5,
                          letterSpacing: 0.8,
                          color: MansaoColors.ivory,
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

/// Botão secundário de vidro em pílula.
class GhostButton extends StatelessWidget {
  const GhostButton({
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
    return TurmoraPressable(
      enabled: onPressed != null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MansaoRadius.pill),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: MansaoColors.surface.withValues(alpha: 0.55),
            child: InkWell(
              borderRadius: BorderRadius.circular(MansaoRadius.pill),
              onTap: onPressed,
              child: Container(
                height: 54,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(MansaoRadius.pill),
                  border: Border.all(
                    color: MansaoColors.gold.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 19, color: MansaoColors.goldLight),
                      const SizedBox(width: 9),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'serif',
                          fontSize: 16.5,
                          letterSpacing: 0.6,
                          color: MansaoColors.goldLight,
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

/// Opção grande e tocável, com estado selecionado claro.
class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.selected = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(MansaoRadius.tile);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TurmoraPressable(
        scale: 0.985,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: borderRadius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Material(
                color: (selected ? MansaoColors.deepRed : MansaoColors.surface)
                    .withValues(alpha: selected ? 0.78 : 0.6),
                child: InkWell(
                  borderRadius: borderRadius,
                  onTap: onTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 15,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: borderRadius,
                      border: Border.all(
                        color: MansaoColors.gold.withValues(
                          alpha: selected ? 0.95 : 0.3,
                        ),
                        width: selected ? 1.8 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 21, color: MansaoColors.goldLight),
                          const SizedBox(width: 13),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 16.5,
                                  color: MansaoColors.ivory,
                                ),
                              ),
                              if (subtitle != null) ...[
                                const SizedBox(height: 3),
                                Text(
                                  subtitle!,
                                  style: const TextStyle(
                                    fontFamily: 'serif',
                                    fontSize: 13.5,
                                    height: 1.35,
                                    color: MansaoColors.muted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        AnimatedSwitcher(
                          duration: TurmoraMotion.micro,
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(
                                scale: animation,
                                child: FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                              ),
                          child: Icon(
                            selected
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            key: ValueKey<bool>(selected),
                            size: 22,
                            color: selected
                                ? MansaoColors.goldLight
                                : MansaoColors.gold.withValues(alpha: 0.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pílula de escolha para modos, duração e mapas.
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      scale: 0.95,
      child: Material(
        color: (selected ? MansaoColors.deepRed : MansaoColors.surface)
            .withValues(alpha: selected ? 0.85 : 0.6),
        borderRadius: BorderRadius.circular(MansaoRadius.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(MansaoRadius.pill),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MansaoRadius.pill),
              border: Border.all(
                color: MansaoColors.gold.withValues(
                  alpha: selected ? 0.95 : 0.35,
                ),
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: MansaoColors.goldLight),
                  const SizedBox(width: 7),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 15,
                    color: selected ? MansaoColors.ivory : MansaoColors.muted,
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

/// Retrato emoldurado do personagem, com cantos arredondados.
class Portrait extends StatelessWidget {
  const Portrait({super.key, required this.female, this.height = 240});
  final bool female;
  final double height;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(MansaoRadius.card);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border.all(color: MansaoColors.gold, width: 2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(MansaoRadius.card - 2),
          child: Image.asset(
            female
                ? 'assets/images/retrato-dama.webp'
                : 'assets/images/retrato-cavalheiro.webp',
            fit: BoxFit.cover,
            width: double.infinity,
          ),
        ),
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
        height: 1.12,
        letterSpacing: 1.6,
        color: MansaoColors.goldLight,
        shadows: const [Shadow(color: Colors.black, blurRadius: 10)],
      ),
    );
  }
}

class BodyText extends StatelessWidget {
  const BodyText(
    this.text, {
    super.key,
    this.size = 16,
    this.muted = false,
    this.align = TextAlign.center,
  });
  final String text;
  final double size;
  final bool muted;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      style: TextStyle(
        fontFamily: 'serif',
        fontSize: size,
        height: 1.45,
        color: muted ? MansaoColors.muted : MansaoColors.ivory,
      ),
    );
  }
}

/// Rótulo de seção curto e direto: diz o que fazer agora.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 17, color: MansaoColors.goldLight),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'serif',
              fontSize: 15.5,
              letterSpacing: 0.8,
              color: MansaoColors.goldLight,
            ),
          ),
        ),
      ],
    );
  }
}
