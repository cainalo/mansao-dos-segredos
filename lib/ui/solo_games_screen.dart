/// Catálogo e interfaces dos jogos de campanha solo da Turmora.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/solo_campaign_engines.dart';
import 'brand.dart';

enum SoloCampaignKind { dossier, expedition, council }

Widget soloCampaignPage(SoloCampaignKind kind) => switch (kind) {
  SoloCampaignKind.dossier => const _DossierGameScreen(),
  SoloCampaignKind.expedition => const _ExpeditionGameScreen(),
  SoloCampaignKind.council => const _CouncilGameScreen(),
};

/// Salva o progresso de uma campanha no aparelho. Falhas de leitura/escrita
/// nunca interrompem o jogo: na pior hipótese, a campanha recomeça.
Future<void> _saveCampaign(String key, Map<String, Object?> data) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(data));
  } catch (_) {
    // Sem persistência disponível, a partida segue em memória.
  }
}

Future<Map<String, dynamic>?> _loadCampaign(String key) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : null;
  } catch (_) {
    return null;
  }
}

/// Entrada suave em cascata (opacidade + leve subida), no ritmo do catálogo.
class _RiseIn extends StatelessWidget {
  const _RiseIn({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: 380 + index * 110),
    curve: Curves.easeOutCubic,
    builder: (context, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 14 * (1 - value)),
        child: child,
      ),
    ),
    child: child,
  );
}

class SoloGamesScreen extends StatelessWidget {
  const SoloGamesScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              _SoloTopBar(onBack: () => Navigator.of(context).maybePop()),
              const SizedBox(height: 23),
              const Text(
                'CAMPANHAS INDIVIDUAIS',
                style: TextStyle(
                  color: Color(0xFFC4A66B),
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 9),
              const Text(
                'Decida o rumo\nda história.',
                style: TextStyle(
                  color: Color(0xFFF0E8D8),
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  height: 1.03,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Investigações, sobrevivência e estratégia. Cada campanha tem sistemas próprios, escolhas permanentes e consequências.',
                style: TextStyle(
                  color: Color(0xFFB8B0A2),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 21),
              _RiseIn(
                index: 0,
                child: _CampaignCard(
                  index: '01',
                  category: 'INVESTIGAÇÃO CRIMINAL',
                  title: 'Dossiê Véspera',
                  subtitle: 'Uma morte numa estação isolada. Quatro depoimentos, registros contraditórios e evidências que precisam ser cruzadas. O progresso fica salvo no aparelho.',
                  meta: 'CASO FECHADO · DEDUÇÃO · 30–45 MIN',
                  accent: const Color(0xFFC69A64),
                  icon: Icons.manage_search_rounded,
                  onTap: () => _open(context, const _DossierGameScreen()),
                ),
              ),
              const SizedBox(height: 13),
              _RiseIn(
                index: 1,
                child: _CampaignCard(
                  index: '02',
                  category: 'SOBREVIVÊNCIA E GESTÃO DE RECURSOS',
                  title: 'Linha de Ruptura',
                  subtitle: 'Após um acidente numa região remota, administre água, alimento, energia e peças para reativar o transmissor antes do prazo.',
                  meta: '10 DIAS · RECURSOS · EVENTOS · PROGRESSO SALVO',
                  accent: const Color(0xFF8FA69B),
                  icon: Icons.landscape_rounded,
                  onTap: () => _open(context, const _ExpeditionGameScreen()),
                ),
              ),
              const SizedBox(height: 13),
              _RiseIn(
                index: 2,
                child: _CampaignCard(
                  index: '03',
                  category: 'ESTRATÉGIA POLÍTICA',
                  title: 'Conselho de Ferro',
                  subtitle: 'Administre uma Coroa em crise. Oito anos, três medidas por crise e um reino que pode prosperar — ou ruir.',
                  meta: '8 ANOS · ECONOMIA · DIPLOMACIA · PROGRESSO SALVO',
                  accent: const Color(0xFFB78E78),
                  icon: Icons.account_balance_rounded,
                  onTap: () => _open(context, const _CouncilGameScreen()),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF211D1A),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFF544638)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.offline_bolt_outlined,
                      color: Color(0xFFC4A66B),
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'As campanhas são individuais e funcionam no próprio aparelho. Não precisam de sala multiplayer nem de conexão com outro jogador.',
                        style: TextStyle(
                          color: Color(0xFFB8B0A2),
                          fontSize: 10.5,
                          height: 1.45,
                        ),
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
}

class _SoloTopBar extends StatelessWidget {
  const _SoloTopBar({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.filledTonal(
        onPressed: onBack,
        icon: const Icon(Icons.arrow_back_rounded),
        style: IconButton.styleFrom(
          foregroundColor: const Color(0xFFE9E0D1),
          backgroundColor: Colors.white.withValues(alpha: 0.07),
        ),
      ),
      const SizedBox(width: 9),
      const Expanded(
        child: Text(
          'TURMORA  /  MODO SOLO',
          style: TextStyle(
            color: Color(0xFFD0C5B3),
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
          ),
        ),
      ),
      const Icon(Icons.wifi_off_rounded, color: Color(0xFF9CAD9D), size: 16),
      const SizedBox(width: 5),
      const Text(
        'OFFLINE',
        style: TextStyle(
          color: Color(0xFF9CAD9D),
          fontSize: 8,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
        ),
      ),
    ],
  );
}

class _CampaignCard extends StatelessWidget {
  const _CampaignCard({
    required this.index,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  final String index;
  final String category;
  final String title;
  final String subtitle;
  final String meta;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF211D1A),
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.45)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: 0.12),
              const Color(0xFF211D1A),
              const Color(0xFF181614),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  index,
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    category,
                    style: TextStyle(
                      color: accent,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                Icon(Icons.arrow_outward_rounded, color: accent, size: 17),
              ],
            ),
            const SizedBox(height: 13),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Color(0xFFF0E8D8),
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.35,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Color(0xFFB8B0A2),
                          fontSize: 11,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 49,
                  height: 49,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: accent.withValues(alpha: 0.42)),
                  ),
                  child: Icon(icon, color: accent, size: 26),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: accent.withValues(alpha: 0.2), height: 1),
            const SizedBox(height: 10),
            Text(
              meta,
              style: TextStyle(
                color: accent.withValues(alpha: 0.9),
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CampaignShell extends StatelessWidget {
  const _CampaignShell({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF171513),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 17, 12),
            child: Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  style: IconButton.styleFrom(
                    foregroundColor: const Color(0xFFE9E0D1),
                    backgroundColor: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: accent,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                        ),
                      ),
                      Text(
                        title,
                        style: const TextStyle(
                          color: Color(0xFFF0E8D8),
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 5, 16, 28),
              child: child,
            ),
          ),
        ],
      ),
    ),
  );
}

class _CampaignPanel extends StatelessWidget {
  const _CampaignPanel({required this.child, this.accent});
  final Widget child;
  final Color? accent;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFF24201C),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(
        color: (accent ?? const Color(0xFF554B3E)).withValues(alpha: 0.7),
      ),
    ),
    child: child,
  );
}

class _CampaignMeter extends StatelessWidget {
  const _CampaignMeter({
    required this.label,
    required this.value,
    required this.max,
    required this.accent,
    this.suffix = '',
  });
  final String label;
  final int value;
  final int max;
  final Color accent;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final ratio = (value / max).clamp(0.0, 1.0).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFFB6AC9C),
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            Text(
              value.toString() + suffix,
              style: TextStyle(
                color: accent,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, animated, _) => LinearProgressIndicator(
              value: animated,
              minHeight: 6,
              color: accent,
              backgroundColor: const Color(0xFF454038),
            ),
          ),
        ),
      ],
    );
  }
}

/// Cena ilustrada em destaque, com reserva em gradiente pintado em código
/// se a imagem não carregar (asset ainda não declarado, por exemplo).
class _SceneHero extends StatelessWidget {
  const _SceneHero({
    required this.asset,
    required this.accent,
    required this.kicker,
    required this.title,
  });

  final String asset;
  final Color accent;
  final String kicker;
  final String title;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: SizedBox(
      height: 190,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: 0.55),
                  const Color(0xFF2A211A),
                  const Color(0xFF171310),
                ],
              ),
            ),
            child: CustomPaint(painter: _SceneFallbackPainter(accent)),
          ),
          Image.asset(
            asset,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) => const SizedBox.shrink(),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xCC120E0B)],
                stops: [0.45, 1],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kicker,
                  style: TextStyle(
                    color: accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFFF6EFE0),
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    height: 1.08,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _SceneFallbackPainter extends CustomPainter {
  const _SceneFallbackPainter(this.accent);
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..color = accent.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 36);
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.3), 70, glow);
    final ridge = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width * 0.3, size.height * 0.55)
      ..lineTo(size.width * 0.55, size.height * 0.78)
      ..lineTo(size.width * 0.8, size.height * 0.5)
      ..lineTo(size.width, size.height * 0.72)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      ridge,
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _SceneFallbackPainter old) =>
      old.accent != accent;
}

/// Barra de progresso de etapas/dias/anos, sempre visível e discreta.
class _StepProgress extends StatelessWidget {
  const _StepProgress({
    required this.label,
    required this.done,
    required this.total,
    required this.accent,
  });

  final String label;
  final int done;
  final int total;
  final Color accent;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          color: accent,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.4,
        ),
      ),
      const SizedBox(height: 7),
      Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                height: 5,
                decoration: BoxDecoration(
                  color: i < done
                      ? accent
                      : Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            if (i != total - 1) const SizedBox(width: 5),
          ],
        ],
      ),
    ],
  );
}

/// Pergunta da etapa: uma decisão por vez, texto curto e legível.
class _StepQuestion extends StatelessWidget {
  const _StepQuestion(this.text, {this.hint});
  final String text;
  final String? hint;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        text,
        style: const TextStyle(
          color: Color(0xFFF0E8D8),
          fontSize: 21,
          fontWeight: FontWeight.w800,
          height: 1.2,
          letterSpacing: -0.3,
        ),
      ),
      if (hint != null) ...[
        const SizedBox(height: 6),
        Text(
          hint!,
          style: const TextStyle(
            color: Color(0xFFB8AFA0),
            fontSize: 13,
            height: 1.45,
          ),
        ),
      ],
    ],
  );
}

/// Escolha como card grande: título claro e consequência resumida.
class _BigChoiceCard extends StatelessWidget {
  const _BigChoiceCard({
    required this.icon,
    required this.title,
    required this.consequence,
    required this.accent,
    required this.onTap,
    this.selected = false,
    this.done = false,
    this.enabled = true,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String consequence;
  final Color accent;
  final VoidCallback? onTap;
  final bool selected;
  final bool done;
  final bool enabled;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final active = enabled && onTap != null;
    return Opacity(
      opacity: active ? 1 : 0.45,
      child: Material(
        color: selected
            ? accent.withValues(alpha: 0.16)
            : const Color(0xFF262019),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: active ? onTap : null,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected || done
                    ? accent
                    : accent.withValues(alpha: 0.35),
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accent.withValues(alpha: 0.45)),
                  ),
                  child: Icon(
                    done ? Icons.check_rounded : icon,
                    color: accent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                color: Color(0xFFF0E8D8),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                          ),
                          if (badge != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                badge!,
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        consequence,
                        style: const TextStyle(
                          color: Color(0xFFC2B8A6),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.chevron_right_rounded,
                    color: accent,
                    size: 22,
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

/// Resultado da última decisão, em destaque antes da próxima escolha.
class _ResultBanner extends StatelessWidget {
  const _ResultBanner({
    required this.title,
    required this.body,
    required this.accent,
    this.onDismiss,
  });

  final String title;
  final String body;
  final Color accent;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: 0.13),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: accent.withValues(alpha: 0.65)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: accent, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            if (onDismiss != null)
              IconButton(
                onPressed: onDismiss,
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close_rounded, color: accent, size: 18),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: const TextStyle(
            color: Color(0xFFF0E8D8),
            fontSize: 14,
            height: 1.45,
          ),
        ),
      ],
    ),
  );
}

/// Transição suave entre etapas (fade + leve subida).
class _StageSwitcher extends StatelessWidget {
  const _StageSwitcher({required this.stageKey, required this.child});
  final Object stageKey;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 380),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    ),
    child: KeyedSubtree(key: ValueKey<Object>(stageKey), child: child),
  );
}

/// Botão discreto que abre os detalhes completos sob demanda.
class _DetailsButton extends StatelessWidget {
  const _DetailsButton({
    required this.label,
    required this.accent,
    required this.onTap,
  });
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 48,
    child: OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.visibility_outlined, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: accent,
        side: BorderSide(color: accent.withValues(alpha: 0.55)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
    ),
  );
}

void _showDetailsSheet(
  BuildContext context, {
  required String title,
  required Color accent,
  required List<Widget> children,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF221C16),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFF0E8D8),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              ...children,
            ],
          ),
        ),
      ),
    ),
  );
}

/// Chip discreto com um número essencial.
class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    required this.accent,
  });
  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: accent.withValues(alpha: 0.35)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: accent, size: 15),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFE7DECF),
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _CampaignButton extends StatelessWidget {
  const _CampaignButton({
    required this.label,
    required this.accent,
    required this.onTap,
  });
  final String label;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 54,
    child: FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        disabledBackgroundColor: const Color(0xFF51483A),
        foregroundColor: const Color(0xFF201A14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
      ),
    ),
  );
}

// DOSSIÊ VÉSPERA — fluxo em etapas: locais → provas → depoimentos → acusação.

class _DossierGameScreen extends StatefulWidget {
  const _DossierGameScreen();

  @override
  State<_DossierGameScreen> createState() => _DossierGameScreenState();
}

class _DossierGameScreenState extends State<_DossierGameScreen> {
  static const _saveKey = 'turmora_solo_dossier';
  static const _accent = Color(0xFFC69A64);
  static const _stages = ['Locais', 'Provas', 'Depoimentos', 'Acusação'];

  DossierCaseEngine _case = DossierCaseEngine();
  int _stage = 0;
  // Sem pré-seleção: a acusação é decisão do jogador, não um formulário
  // já preenchido com a resposta.
  String? _suspect;
  String? _motive;
  String? _method;
  final List<String> _linkSelection = [];
  String? _resultTitle;
  String? _resultBody;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final saved = await _loadCampaign(_saveKey);
    if (saved == null || !mounted) return;
    final engineJson = saved['engine'];
    setState(() {
      if (engineJson is Map<String, dynamic>) {
        _case = DossierCaseEngine.fromJson(engineJson);
      }
      _suspect = saved['suspect'] as String?;
      _motive = saved['motive'] as String?;
      _method = saved['method'] as String?;
    });
  }

  void _persist() {
    _saveCampaign(_saveKey, {
      'engine': _case.toJson(),
      'suspect': _suspect,
      'motive': _motive,
      'method': _method,
    });
  }

  void _restart() {
    setState(() {
      _case = DossierCaseEngine();
      _stage = 0;
      _suspect = null;
      _motive = null;
      _method = null;
      _linkSelection.clear();
      _resultTitle = null;
      _resultBody = null;
    });
    _persist();
  }

  void _showResult(String title, String body) {
    setState(() {
      _resultTitle = title;
      _resultBody = body;
    });
  }

  void _inspect(String scene) {
    final found = _case.inspectScene(scene);
    _showResult(
      found.isEmpty ? 'NADA NOVO POR AQUI' : 'PROVAS ENCONTRADAS',
      found.isEmpty
          ? 'O local já foi examinado. Não há novos vestígios visíveis.'
          : 'Você registrou: ${found.map((e) => e.title).join(' · ')}. Veja os detalhes na etapa Provas.',
    );
    _persist();
  }

  void _toggleLink(String evidenceId) {
    setState(() {
      if (_linkSelection.contains(evidenceId)) {
        _linkSelection.remove(evidenceId);
      } else {
        if (_linkSelection.length == 2) _linkSelection.removeAt(0);
        _linkSelection.add(evidenceId);
      }
    });
  }

  void _connectSelected() {
    if (_linkSelection.length != 2) return;
    final a = _linkSelection[0];
    final b = _linkSelection[1];
    if (_case.isConnected(a, b)) {
      _showResult(
        'JÁ REGISTRADO',
        'Essa ligação já está registrada no dossiê.',
      );
      return;
    }
    final connected = _case.connectEvidence(a, b);
    setState(() => _linkSelection.clear());
    _showResult(
      connected ? 'LIGAÇÃO CONFIRMADA' : 'SEM SUSTENTAÇÃO',
      connected ? 'As duas provas sustentam a mesma linha de investigação.' : 'Essa relação não é sustentada pelos dados. Revise os registros e tente outro par.',
    );
    _persist();
  }

  void _interrogate(String suspect) {
    final interview = _case.interrogate(suspect);
    setState(() {});
    _persist();
    _showDetailsSheet(
      context,
      title: interview.title,
      accent: _accent,
      children: [
        Text(
          (DossierCaseEngine.suspectNames[suspect] ?? suspect).toUpperCase(),
          style: const TextStyle(
            color: _accent,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          interview.statement,
          style: const TextStyle(
            color: Color(0xFFF0E8D8),
            fontSize: 16,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'O QUE ISSO REVELA',
          style: TextStyle(
            color: _accent,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          interview.contradiction,
          style: const TextStyle(
            color: Color(0xFFC2B8A6),
            fontSize: 14,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 20),
        _CampaignButton(
          label: 'Registrar depoimento',
          accent: _accent,
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  void _showEvidence(CaseEvidence evidence) {
    _showDetailsSheet(
      context,
      title: evidence.title,
      accent: _accent,
      children: [
        Text(
          evidence.location.toUpperCase(),
          style: const TextStyle(
            color: _accent,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          evidence.description,
          style: const TextStyle(
            color: Color(0xFFF0E8D8),
            fontSize: 15,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'POR QUE IMPORTA',
          style: TextStyle(
            color: _accent,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          evidence.relevance,
          style: const TextStyle(
            color: Color(0xFFC2B8A6),
            fontSize: 14,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  bool get _accusationReady =>
      _case.canAccuse && _suspect != null && _motive != null && _method != null;

  void _accuse() {
    if (!_accusationReady) return;
    _case.accuse(suspectId: _suspect!, motiveId: _motive!, methodId: _method!);
    setState(() {
      _resultTitle = null;
      _resultBody = null;
    });
    _persist();
  }

  @override
  Widget build(BuildContext context) {
    final verdict = _case.verdict;
    return _CampaignShell(
      title: 'Dossiê Véspera',
      subtitle: 'INVESTIGAÇÃO  /  CASO 01',
      accent: _accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SceneHero(
            asset: 'assets/images/solo-dossie/cena.webp',
            accent: _accent,
            kicker: 'ESTAÇÃO VÉSPERA · 23H41',
            title: 'A morte no arquivo',
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatChip(
                icon: Icons.folder_open_rounded,
                label:
                    '${_case.evidence.length}/${DossierCaseEngine.totalEvidence} provas',
                accent: _accent,
              ),
              _StatChip(
                icon: Icons.record_voice_over_rounded,
                label: '${_case.interviewed.length}/4 depoimentos',
                accent: _accent,
              ),
              _StatChip(
                icon: Icons.account_tree_outlined,
                label:
                    '${_case.connectionCount}/${DossierCaseEngine.totalConnections} ligações',
                accent: _accent,
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (verdict != null)
            _verdictPanel(verdict)
          else ...[
            _StepProgress(
              label:
                  'ETAPA ${_stage + 1} DE 4 · ${_stages[_stage].toUpperCase()}',
              done: _stage + 1,
              total: 4,
              accent: _accent,
            ),
            const SizedBox(height: 12),
            _stageChips(),
            const SizedBox(height: 18),
            if (_resultTitle != null) ...[
              _ResultBanner(
                title: _resultTitle!,
                body: _resultBody ?? '',
                accent: _accent,
                onDismiss: () => setState(() {
                  _resultTitle = null;
                  _resultBody = null;
                }),
              ),
              const SizedBox(height: 16),
            ],
            _StageSwitcher(
              stageKey: _stage,
              child: switch (_stage) {
                0 => _placesStage(),
                1 => _evidenceStage(),
                2 => _interviewsStage(),
                _ => _accusationStage(),
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (_stage > 0) ...[
                  Expanded(
                    child: _DetailsButton(
                      label: 'Voltar',
                      accent: _accent,
                      onTap: () => setState(() => _stage--),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (_stage < 3)
                  Expanded(
                    flex: 2,
                    child: _CampaignButton(
                      label: 'Continuar: ${_stages[_stage + 1]}',
                      accent: _accent,
                      onTap: () => setState(() => _stage++),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _stageChips() => Row(
    children: [
      for (var i = 0; i < _stages.length; i++) ...[
        Expanded(
          child: Material(
            color: i == _stage
                ? _accent.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(99),
            child: InkWell(
              onTap: () => setState(() => _stage = i),
              borderRadius: BorderRadius.circular(99),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: i == _stage
                        ? _accent
                        : Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Text(
                  _stages[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: i == _stage
                        ? const Color(0xFFF0E8D8)
                        : const Color(0xFFB8AFA0),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (i != _stages.length - 1) const SizedBox(width: 7),
      ],
    ],
  );

  Widget _placesStage() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _StepQuestion(
        'Onde você procura primeiro?',
        hint: 'O diretor foi encontrado morto numa sala trancada. A tempestade isolou a estação e a polícia só chega pela manhã. Toque num local para examiná-lo.',
      ),
      const SizedBox(height: 16),
      for (final scene in DossierCaseEngine.sceneOrder) ...[
        _BigChoiceCard(
          icon: _sceneIcon(scene),
          title: DossierCaseEngine.sceneTitles[scene]!,
          consequence: _sceneDescription(scene),
          accent: _accent,
          done: _case.inspectedScenes.contains(scene),
          badge: _case.inspectedScenes.contains(scene) ? 'EXAMINADO' : null,
          onTap: () => _inspect(scene),
        ),
        const SizedBox(height: 11),
      ],
    ],
  );

  Widget _evidenceStage() {
    final evidence = _case.evidence;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepQuestion(
          'Quais provas se ligam?',
          hint: 'Toque numa prova para ler os detalhes. Para ligar duas, toque no círculo de seleção de cada uma e confirme.',
        ),
        const SizedBox(height: 16),
        if (evidence.isEmpty)
          const _CampaignPanel(
            child: Text(
              'Ainda não há provas no dossiê. Volte à etapa Locais e examine os setores da estação.',
              style: TextStyle(
                color: Color(0xFFC2B8A6),
                fontSize: 14,
                height: 1.5,
              ),
            ),
          )
        else ...[
          for (final item in evidence) ...[
            _EvidenceChoiceCard(
              evidence: item,
              selectedForLink: _linkSelection.contains(item.id),
              onRead: () => _showEvidence(item),
              onToggleLink: () => _toggleLink(item.id),
            ),
            const SizedBox(height: 11),
          ],
          _CampaignButton(
            label: _linkSelection.length == 2
                ? 'Confrontar as duas provas'
                : 'Selecione duas provas (${_linkSelection.length}/2)',
            accent: _accent,
            onTap: _linkSelection.length == 2 ? _connectSelected : null,
          ),
        ],
      ],
    );
  }

  Widget _interviewsStage() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _StepQuestion(
        'Quem você interroga?',
        hint: 'Quatro pessoas estavam no prédio. Toque numa delas para ouvir a versão — e o que ela esconde.',
      ),
      const SizedBox(height: 16),
      for (final suspect in DossierCaseEngine.suspectNames.keys) ...[
        _BigChoiceCard(
          icon: Icons.person_outline_rounded,
          title: DossierCaseEngine.suspectNames[suspect]!,
          consequence: DossierCaseEngine.suspectRoles[suspect]!,
          accent: _accent,
          done: _case.interviewed.contains('$suspect:versao'),
          badge: _case.interviewed.contains('$suspect:versao')
              ? 'OUVIDO'
              : null,
          onTap: () => _interrogate(suspect),
        ),
        const SizedBox(height: 11),
      ],
    ],
  );

  Widget _accusationStage() {
    final requirements = <(bool, String)>[
      (
        _case.evidence.length >= DossierCaseEngine.minEvidenceToAccuse,
        'Provas recolhidas (${_case.evidence.length}/${DossierCaseEngine.minEvidenceToAccuse} no mínimo)',
      ),
      (
        _case.interviewed.length >= DossierCaseEngine.minInterviewsToAccuse,
        'Depoimentos colhidos (${_case.interviewed.length}/${DossierCaseEngine.minInterviewsToAccuse} no mínimo)',
      ),
      (
        _case.connectionCount >= DossierCaseEngine.minConnectionsToAccuse,
        'Ligações confirmadas (${_case.connectionCount}/${DossierCaseEngine.minConnectionsToAccuse} no mínimo)',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepQuestion(
          'Quem é o responsável?',
          hint:
              'A acusação é definitiva. Responda às três perguntas com calma.',
        ),
        const SizedBox(height: 14),
        _CampaignPanel(
          accent: _accent,
          child: Column(
            children: [
              for (final (done, label) in requirements)
                _RequirementRow(done: done, label: label),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _optionGroup(
          '1 · RESPONSÁVEL',
          DossierCaseEngine.suspectNames,
          _suspect,
          (value) {
            setState(() => _suspect = value);
            _persist();
          },
        ),
        const SizedBox(height: 20),
        _optionGroup(
          '2 · MOTIVO',
          const {
            'fraude': 'Encobrir fraude contábil',
            'vinganca': 'Vingança profissional',
            'chantagem': 'Impedir chantagem',
            'furto': 'Roubar dados científicos',
          },
          _motive,
          (value) {
            setState(() => _motive = value);
            _persist();
          },
        ),
        const SizedBox(height: 20),
        _optionGroup(
          '3 · MÉTODO',
          const {
            'painel': 'Chave e painel interno',
            'veneno': 'Substância antes da reunião',
            'invasao': 'Passagem externa no apagão',
            'remoto': 'Comando remoto da portaria',
          },
          _method,
          (value) {
            setState(() => _method = value);
            _persist();
          },
        ),
        const SizedBox(height: 22),
        _CampaignButton(
          label: _case.canAccuse
              ? 'Apresentar acusação'
              : 'Complete a investigação para acusar',
          accent: _accent,
          onTap: _accusationReady ? _accuse : null,
        ),
      ],
    );
  }

  Widget _optionGroup(
    String label,
    Map<String, String> options,
    String? selected,
    ValueChanged<String> onSelect,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: _accent,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.3,
        ),
      ),
      const SizedBox(height: 10),
      for (final entry in options.entries) ...[
        _BigChoiceCard(
          icon: Icons.radio_button_unchecked_rounded,
          title: entry.value,
          consequence: selected == entry.key
              ? 'Sua escolha atual.'
              : 'Toque para escolher.',
          accent: _accent,
          selected: selected == entry.key,
          onTap: () => onSelect(entry.key),
        ),
        const SizedBox(height: 9),
      ],
    ],
  );

  Widget _verdictPanel(CaseVerdict verdict) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _ResultBanner(
        title: verdict.grade.toUpperCase(),
        body: verdict.summary,
        accent: verdict.correct
            ? const Color(0xFF9DB5A0)
            : const Color(0xFFD17B6D),
      ),
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        children: [
          _StatChip(
            icon: Icons.analytics_outlined,
            label: 'Índice de investigação ${verdict.score}/100',
            accent: _accent,
          ),
        ],
      ),
      if (verdict.missedEvidence.isNotEmpty) ...[
        const SizedBox(height: 16),
        _DetailsButton(
          label: 'Ver pontos não resolvidos',
          accent: _accent,
          onTap: () => _showDetailsSheet(
            context,
            title: 'Pontos não resolvidos',
            accent: _accent,
            children: [
              for (final item in verdict.missedEvidence)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.help_outline_rounded,
                        color: _accent,
                        size: 18,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          item,
                          style: const TextStyle(
                            color: Color(0xFFE7DECF),
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 14),
      _CampaignButton(
        label: 'Reabrir o caso do zero',
        accent: _accent,
        onTap: _restart,
      ),
    ],
  );

  static String _sceneDescription(String scene) => switch (scene) {
    'portaria' => 'Registros eletrônicos e gravações do corredor.',
    'arquivo' => 'A sala onde a vítima foi encontrada.',
    'seguranca' => 'Logs de fechadura e ordens de serviço.',
    'oficina' => 'Ferramentas e componentes do sistema de acesso.',
    _ => '',
  };

  static IconData _sceneIcon(String scene) => switch (scene) {
    'portaria' => Icons.door_front_door_outlined,
    'arquivo' => Icons.folder_open_rounded,
    'seguranca' => Icons.lock_outline_rounded,
    'oficina' => Icons.settings_suggest_rounded,
    _ => Icons.search_rounded,
  };
}

class _EvidenceChoiceCard extends StatelessWidget {
  const _EvidenceChoiceCard({
    required this.evidence,
    required this.selectedForLink,
    required this.onRead,
    required this.onToggleLink,
  });

  final CaseEvidence evidence;
  final bool selectedForLink;
  final VoidCallback onRead;
  final VoidCallback onToggleLink;

  @override
  Widget build(BuildContext context) => Material(
    color: selectedForLink
        ? const Color(0xFFC69A64).withValues(alpha: 0.16)
        : const Color(0xFF262019),
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onRead,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selectedForLink
                ? const Color(0xFFC69A64)
                : const Color(0xFFC69A64).withValues(alpha: 0.35),
            width: selectedForLink ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    evidence.location.toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFFC69A64),
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    evidence.title,
                    style: const TextStyle(
                      color: Color(0xFFF0E8D8),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Toque para ler a prova.',
                    style: TextStyle(color: Color(0xFFB8AFA0), fontSize: 12),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onToggleLink,
              tooltip: selectedForLink
                  ? 'Remover da ligação'
                  : 'Selecionar para ligar',
              icon: Icon(
                selectedForLink
                    ? Icons.check_circle_rounded
                    : Icons.add_circle_outline_rounded,
                color: const Color(0xFFC69A64),
                size: 30,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RequirementRow extends StatelessWidget {
  const _RequirementRow({required this.done, required this.label});
  final bool done;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        Icon(
          done
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: done ? const Color(0xFF9DB5A0) : const Color(0xFF8A7D68),
          size: 19,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: done ? const Color(0xFFC9D2C4) : const Color(0xFFC2B8A6),
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}

// LINHA DE RUPTURA — uma ação por vez; condição e diário sob demanda.

class _ExpeditionGameScreen extends StatefulWidget {
  const _ExpeditionGameScreen();

  @override
  State<_ExpeditionGameScreen> createState() => _ExpeditionGameScreenState();
}

class _ExpeditionGameScreenState extends State<_ExpeditionGameScreen> {
  static const _saveKey = 'turmora_solo_expedition';
  static const _accent = Color(0xFF8FA69B);
  ExpeditionGameEngine _game = ExpeditionGameEngine();
  String? _lastResult;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final saved = await _loadCampaign(_saveKey);
    if (saved == null || !mounted) return;
    setState(() => _game = ExpeditionGameEngine.fromJson(saved));
  }

  void _persist() => _saveCampaign(_saveKey, _game.toJson());

  void _perform(String action) {
    try {
      setState(() {
        _game.perform(action);
        _lastResult = _game.log.first;
      });
      _persist();
    } on StateError catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _resolveEvent(String choice) {
    try {
      setState(() {
        _game.chooseEvent(choice);
        _lastResult = _game.log.first;
      });
      _persist();
    } on StateError catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _restart() {
    setState(() {
      _game.reset();
      _lastResult = null;
    });
    _persist();
  }

  void _showCondition() {
    final game = _game;
    _showDetailsSheet(
      context,
      title: 'Condição da expedição',
      accent: _accent,
      children: [
        _CampaignMeter(
          label: 'Sinal do transmissor',
          value: game.signal,
          max: 100,
          accent: _accent,
          suffix: '%',
        ),
        const SizedBox(height: 14),
        _CampaignMeter(
          label: 'Saúde',
          value: game.health,
          max: 100,
          accent: const Color(0xFFD17B6D),
        ),
        const SizedBox(height: 14),
        _CampaignMeter(
          label: 'Energia',
          value: game.energy,
          max: 100,
          accent: const Color(0xFFE0BD78),
        ),
        const SizedBox(height: 14),
        _CampaignMeter(
          label: 'Moral',
          value: game.morale,
          max: 100,
          accent: const Color(0xFF9DB5A0),
        ),
        const SizedBox(height: 14),
        _CampaignMeter(
          label: 'Água',
          value: game.water,
          max: 20,
          accent: const Color(0xFF83AFC0),
        ),
        const SizedBox(height: 14),
        _CampaignMeter(
          label: 'Alimento',
          value: game.food,
          max: 18,
          accent: const Color(0xFFD2AA77),
        ),
        const SizedBox(height: 18),
        const Text(
          'COMO FUNCIONA',
          style: TextStyle(
            color: _accent,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Você tem dez dias e três ações por dia. Encontre a bateria nos destroços (segunda busca), repare o transmissor até o sinal chegar a 100% e sustente a equipe: ao fim de cada dia consomem-se 2 de água e 1 de alimento, e a moral cai com o isolamento. Saúde ou moral zeradas encerram a expedição.',
          style: TextStyle(color: Color(0xFFC2B8A6), fontSize: 13, height: 1.5),
        ),
        const SizedBox(height: 18),
        const Text(
          'DIÁRIO DE CAMPO',
          style: TextStyle(
            color: _accent,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        for (final entry in game.log)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: Icon(Icons.remove_rounded, color: _accent, size: 13),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    entry,
                    style: const TextStyle(
                      color: Color(0xFFC2B8A6),
                      fontSize: 13,
                      height: 1.45,
                    ),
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
    final game = _game;
    final day = game.day > ExpeditionGameEngine.maxDay
        ? ExpeditionGameEngine.maxDay
        : game.day;
    return _CampaignShell(
      title: 'Linha de Ruptura',
      subtitle: 'SOBREVIVÊNCIA  /  EXPEDIÇÃO',
      accent: _accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SceneHero(
            asset: 'assets/images/solo-linha/cena.webp',
            accent: _accent,
            kicker: 'RELATÓRIO DE CAMPO · SETOR 04',
            title: 'A transmissão precisa voltar.',
          ),
          const SizedBox(height: 16),
          _StepProgress(
            label: 'DIA $day DE ${ExpeditionGameEngine.maxDay}',
            done: day,
            total: ExpeditionGameEngine.maxDay,
            accent: _accent,
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatChip(
                icon: Icons.cell_tower_rounded,
                label: 'Sinal ${game.signal}%',
                accent: _accent,
              ),
              _StatChip(
                icon: Icons.schedule_rounded,
                label:
                    '${game.actionsLeft}/${ExpeditionGameEngine.actionsPerDay} ações hoje',
                accent: _accent,
              ),
              _StatChip(
                icon: Icons.battery_5_bar_rounded,
                label: game.batteryFound ? 'Bateria localizada' : 'Sem bateria',
                accent: _accent,
              ),
              _StatChip(
                icon: Icons.handyman_outlined,
                label: '${game.scrap} peças',
                accent: _accent,
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_lastResult != null && game.isActive) ...[
            _ResultBanner(
              title: 'RESULTADO',
              body: _lastResult!,
              accent: _accent,
              onDismiss: () => setState(() => _lastResult = null),
            ),
            const SizedBox(height: 16),
          ],
          _StageSwitcher(
            stageKey: game.isActive
                ? (game.pendingEvent != null
                      ? 'evento-${game.pendingEvent!.day}'
                      : 'acoes-$day-${game.actionsLeft}')
                : 'fim',
            child: !game.isActive
                ? _endingPanel(game)
                : game.pendingEvent != null
                ? _eventStage(game)
                : _actionsStage(game),
          ),
          const SizedBox(height: 16),
          _DetailsButton(
            label: 'Ver condição, regras e diário',
            accent: _accent,
            onTap: _showCondition,
          ),
        ],
      ),
    );
  }

  Widget _eventStage(ExpeditionGameEngine game) {
    final event = game.pendingEvent!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'EVENTO DE CAMPO · DECISÃO NECESSÁRIA',
          style: TextStyle(
            color: Color(0xFFD1A76D),
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.3,
          ),
        ),
        const SizedBox(height: 8),
        _StepQuestion(event.title, hint: event.description),
        const SizedBox(height: 16),
        for (final choice in event.choices) ...[
          Builder(
            builder: (context) {
              final needsBattery =
                  (choice.id == 'focus' || choice.id == 'transmit') &&
                  !game.batteryFound;
              return _BigChoiceCard(
                icon: Icons.arrow_right_alt_rounded,
                title: choice.label,
                consequence: needsBattery
                    ? '${choice.description} Exige a bateria localizada.'
                    : choice.description,
                accent: const Color(0xFFD1A76D),
                enabled: !needsBattery,
                onTap: () => _resolveEvent(choice.id),
              );
            },
          ),
          const SizedBox(height: 11),
        ],
      ],
    );
  }

  Widget _actionsStage(ExpeditionGameEngine game) {
    final actions = <(IconData, String, String, Color, bool, String)>[
      (
        Icons.water_drop_outlined,
        'Coletar água',
        'Reabastece o reservatório em 5 unidades. Custo: 5 energia.',
        const Color(0xFF83AFC0),
        game.canAct && game.energy >= 5,
        'water',
      ),
      (
        Icons.restaurant_outlined,
        'Procurar alimento',
        'Obtém 3 rações. Custo: 8 energia.',
        const Color(0xFFD2AA77),
        game.canAct && game.energy >= 8,
        'food',
      ),
      (
        Icons.inventory_2_outlined,
        'Vasculhar destroços',
        'Recupera ${ExpeditionGameEngine.salvageScrapGain} peças. A bateria surge na segunda busca. Custo: 10 energia.',
        const Color(0xFFC7B9A0),
        game.canAct && game.energy >= 10,
        'salvage',
      ),
      (
        Icons.settings_input_antenna_rounded,
        'Reparar transmissor',
        game.batteryFound
            ? 'Consome ${ExpeditionGameEngine.repairScrapCost} peças e recupera ${ExpeditionGameEngine.repairSignalGain}% do sinal. Custo: 8 energia.'
            : 'Exige a bateria, escondida nos destroços (segunda busca).',
        const Color(0xFF9DB5A0),
        game.canAct &&
            game.batteryFound &&
            game.scrap >= ExpeditionGameEngine.repairScrapCost &&
            game.energy >= 8,
        'repair',
      ),
      (
        Icons.bedtime_outlined,
        'Descansar no abrigo',
        'Recupera 24 energia, 3 saúde e 3 moral.',
        const Color(0xFFB8A9A0),
        game.canAct,
        'rest',
      ),
      (
        Icons.terrain_rounded,
        'Reconhecer a encosta',
        'Recupera 7 de moral. Custo: 7 energia.',
        const Color(0xFF9DB5A0),
        game.canAct && game.energy >= 7,
        'scout',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepQuestion(
          'O que você faz agora?',
          hint:
              'Restam ${game.actionsLeft} ${game.actionsLeft == 1 ? 'ação' : 'ações'} hoje. Energia atual: ${game.energy}.',
        ),
        const SizedBox(height: 16),
        for (final (icon, title, consequence, accent, enabled, id)
            in actions) ...[
          _BigChoiceCard(
            icon: icon,
            title: title,
            consequence: consequence,
            accent: accent,
            enabled: enabled,
            onTap: () => _perform(id),
          ),
          const SizedBox(height: 11),
        ],
      ],
    );
  }

  Widget _endingPanel(ExpeditionGameEngine game) {
    final won = game.status == CampaignStatus.won;
    final color = won ? const Color(0xFF9DB5A0) : const Color(0xFFD17B6D);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResultBanner(
          title: game.statusLabel.toUpperCase(),
          body: won
              ? 'A equipe de resgate confirmou sua posição. A expedição foi concluída.'
              : 'Os recursos ou o prazo chegaram ao limite antes que o sinal pudesse ser concluído.',
          accent: color,
        ),
        const SizedBox(height: 14),
        _CampaignButton(
          label: 'Iniciar nova expedição',
          accent: _accent,
          onTap: _restart,
        ),
      ],
    );
  }
}

// CONSELHO DE FERRO — uma crise por vez; reino e crônica sob demanda.

class _CouncilGameScreen extends StatefulWidget {
  const _CouncilGameScreen();

  @override
  State<_CouncilGameScreen> createState() => _CouncilGameScreenState();
}

class _CouncilGameScreenState extends State<_CouncilGameScreen> {
  static const _saveKey = 'turmora_solo_council';
  static const _accent = Color(0xFFC08A6B);
  CouncilGameEngine _game = CouncilGameEngine();
  String? _lastDecree;

  static const _labels = {
    'gold': 'Tesouro',
    'grain': 'Abastecimento',
    'authority': 'Autoridade',
    'army': 'Exército',
    'unrest': 'Instabilidade',
  };

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final saved = await _loadCampaign(_saveKey);
    if (saved == null || !mounted) return;
    setState(() => _game = CouncilGameEngine.fromJson(saved));
  }

  void _persist() => _saveCampaign(_saveKey, _game.toJson());

  void _restart() {
    setState(() {
      _game.reset();
      _lastDecree = null;
    });
    _persist();
  }

  String _effectSummary(CouncilChoice choice) => choice.effects.entries
      .map((e) {
        final good = e.key == 'unrest' ? e.value < 0 : e.value > 0;
        return '${_labels[e.key] ?? e.key} ${good ? '↑' : '↓'}';
      })
      .join('  ·  ');

  String _effectNumbers(CouncilChoice choice) => choice.effects.entries
      .map(
        (e) => '${_labels[e.key] ?? e.key} ${e.value > 0 ? '+' : ''}${e.value}',
      )
      .join('  ·  ');

  void _confirmDecision(CouncilChoice choice) {
    _showDetailsSheet(
      context,
      title: choice.title,
      accent: _accent,
      children: [
        Text(
          choice.description,
          style: const TextStyle(
            color: Color(0xFFF0E8D8),
            fontSize: 15,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'EFEITOS NO REINO',
          style: TextStyle(
            color: _accent,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final effect in choice.effects.entries)
              _EffectTag(
                label:
                    '${_labels[effect.key] ?? effect.key} ${effect.value > 0 ? '+' : ''}${effect.value}',
                positive: effect.key == 'unrest'
                    ? effect.value < 0
                    : effect.value > 0,
              ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'Os efeitos desta decisão são permanentes nesta campanha.',
          style: TextStyle(color: Color(0xFFB8AFA0), fontSize: 13),
        ),
        const SizedBox(height: 20),
        _CampaignButton(
          label: 'Confirmar decreto',
          accent: _accent,
          onTap: () {
            Navigator.of(context).pop();
            setState(() {
              _game.choose(choice.id);
              _lastDecree = '${choice.title} — ${_effectNumbers(choice)}.';
            });
            _persist();
          },
        ),
        const SizedBox(height: 10),
        _DetailsButton(
          label: 'Voltar e pensar melhor',
          accent: _accent,
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  void _showKingdom() {
    final game = _game;
    _showDetailsSheet(
      context,
      title: 'O reino em números',
      accent: _accent,
      children: [
        _CampaignMeter(
          label: 'Estabilidade geral',
          value: game.stability,
          max: 100,
          accent: _accent,
        ),
        const SizedBox(height: 14),
        _CampaignMeter(
          label: 'Tesouro (dívida derruba abaixo de -25)',
          value: game.gold,
          max: 100,
          accent: const Color(0xFFD0B16E),
        ),
        const SizedBox(height: 14),
        _CampaignMeter(
          label: 'Abastecimento (meta final: 10+)',
          value: game.grain,
          max: 100,
          accent: const Color(0xFFB99A73),
        ),
        const SizedBox(height: 14),
        _CampaignMeter(
          label: 'Autoridade (meta final: 35+)',
          value: game.authority,
          max: 100,
          accent: _accent,
        ),
        const SizedBox(height: 14),
        _CampaignMeter(
          label: 'Força militar (meta final: 25+)',
          value: game.army,
          max: 100,
          accent: const Color(0xFF8EA0A2),
        ),
        const SizedBox(height: 14),
        _CampaignMeter(
          label: 'Instabilidade social (meta final: abaixo de 75)',
          value: game.unrest,
          max: 100,
          accent: const Color(0xFFD17B6D),
        ),
        const SizedBox(height: 18),
        const Text(
          'COMO VENCER',
          style: TextStyle(
            color: _accent,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Durante oito anos, responda a uma crise por ano. Para estabilizar o reino, termine o oitavo ano com tesouro sem dívida, abastecimento de pelo menos 10, autoridade de pelo menos 35, exército de pelo menos 25 e instabilidade abaixo de 75. Tesouro abaixo de -25, abastecimento, autoridade ou exército zerados, ou instabilidade em 100 derrubam o governo na hora.',
          style: TextStyle(color: Color(0xFFC2B8A6), fontSize: 13, height: 1.5),
        ),
        const SizedBox(height: 18),
        const Text(
          'CRÔNICA DO CONSELHO',
          style: TextStyle(
            color: _accent,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        for (final item in game.chronicle)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Icon(Icons.circle, color: _accent, size: 7),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    item,
                    style: const TextStyle(
                      color: Color(0xFFC2B8A6),
                      fontSize: 13,
                      height: 1.45,
                    ),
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
    final game = _game;
    return _CampaignShell(
      title: 'Conselho de Ferro',
      subtitle: 'ESTRATÉGIA  /  ADMINISTRAÇÃO',
      accent: _accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SceneHero(
            asset: 'assets/images/solo-conselho/cena.webp',
            accent: _accent,
            kicker: 'COROA · CONSELHO CENTRAL',
            title: 'Um reino não se governa apenas pela força.',
          ),
          const SizedBox(height: 16),
          _StepProgress(
            label: 'ANO ${game.year} DE 8',
            done: game.year,
            total: 8,
            accent: _accent,
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatChip(
                icon: Icons.balance_rounded,
                label: 'Estabilidade ${game.stability}/100',
                accent: _accent,
              ),
              _StatChip(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Tesouro ${game.gold}',
                accent: _accent,
              ),
              _StatChip(
                icon: Icons.gavel_rounded,
                label: 'Ordem ${100 - game.unrest}',
                accent: _accent,
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_lastDecree != null && game.isActive) ...[
            _ResultBanner(
              title: 'DECRETO APLICADO',
              body: _lastDecree!,
              accent: _accent,
              onDismiss: () => setState(() => _lastDecree = null),
            ),
            const SizedBox(height: 16),
          ],
          _StageSwitcher(
            stageKey: game.isActive ? 'crise-${game.year}' : 'fim',
            child: game.isActive ? _crisisStage(game) : _endingPanel(game),
          ),
          const SizedBox(height: 16),
          _DetailsButton(
            label: 'Ver o reino, as metas e a crônica',
            accent: _accent,
            onTap: _showKingdom,
          ),
        ],
      ),
    );
  }

  Widget _crisisStage(CouncilGameEngine game) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'CRISE ${game.year.toString().padLeft(2, '0')} · DECISÃO DO CONSELHO',
        style: const TextStyle(
          color: _accent,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.3,
        ),
      ),
      const SizedBox(height: 8),
      _StepQuestion(game.crisis.title, hint: game.crisis.briefing),
      const SizedBox(height: 16),
      const Text(
        'Escolha um decreto:',
        style: TextStyle(
          color: Color(0xFFB8AFA0),
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 10),
      for (final choice in game.crisis.choices) ...[
        _BigChoiceCard(
          icon: Icons.gavel_rounded,
          title: choice.title,
          consequence: '${choice.description}\n${_effectSummary(choice)}',
          accent: _accent,
          onTap: () => _confirmDecision(choice),
        ),
        const SizedBox(height: 11),
      ],
    ],
  );

  Widget _endingPanel(CouncilGameEngine game) {
    final won = game.status == CampaignStatus.won;
    final color = won ? const Color(0xFF9DB5A0) : const Color(0xFFD17B6D);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResultBanner(
          title: game.statusLabel.toUpperCase(),
          body: won
              ? 'O governo atravessou oito anos de crises com instituições e reservas suficientes para manter a sucessão.'
              : 'O equilíbrio entre economia, abastecimento, autoridade e força foi perdido.',
          accent: color,
        ),
        const SizedBox(height: 14),
        _CampaignButton(
          label: 'Nova campanha',
          accent: _accent,
          onTap: _restart,
        ),
      ],
    );
  }
}

class _EffectTag extends StatelessWidget {
  const _EffectTag({required this.label, required this.positive});
  final String label;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final color = positive ? const Color(0xFF9DB5A0) : const Color(0xFFD17B6D);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
