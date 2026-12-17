/// Camada apresentadora do Complete a frase: o Turi conduz a partida
/// como um programa de TV com quadros — recebe a turma, anuncia o clima
/// e cada quadro/rodada, ensina a regra em uma frase, chama a escrita
/// e a votação, segura o suspense antes de revelar os autores e celebra
/// o pódio e a grande final. O apresentador conduz; o jogador decide.
///
/// Regras da camada (UX):
/// * toda aparição é curta (2–4s) e pulável com um toque;
/// * balões ([showHostBanner]) não bloqueiam a tela: só o cartão recebe
///   toque, o resto continua jogável, e ele some sozinho;
/// * vinhetas e chamadas em tela cheia ([showHostOpening],
///   [showHostPhaseCall], [showHostSuspense], [showHostCelebration])
///   entram só nas viradas de fase, nunca no meio de uma decisão;
/// * movimento reduzido do sistema é respeitado: sem vídeo, sem
///   confete, sem perseguição de luzes, cenas mais curtas;
/// * [HostPresenter.enabled] desliga a camada inteira (as chamadas
///   completam na hora) e [HostPresenter.onMoment] é o gancho para a
///   frente de som ligar vinhetas/aplausos sem esta camada depender dela.
///
/// Uso típico na tela do jogo (API recomendada, por fase/quadro):
///
/// ```dart
/// await showClimaCall(context, clima: ClimaPartida.misto);
/// await showQuadroCall(context, desafio: DesafioFrase.piorDesculpa,
///     clima: clima, round: 2, totalRounds: 5);
/// // ...escrita; ao enviar, balão sem bloquear:
/// showCompleteFrasePhase(context, CompleteFrasePhase.respostaEnviada);
/// await showCompleteFrasePhase(context, CompleteFrasePhase.votacao);
/// await showCompleteFrasePhase(context,
///     CompleteFrasePhase.suspenseRevelacao);
/// // ...revela autores e votos; no fim:
/// await showCompleteFrasePhase(context, CompleteFrasePhase.podio,
///     entries: placar);
/// ```
///
/// Os textos moram em `lib/data/host_lines.dart` (reexportado aqui):
/// fases em [CompleteFraseLines], quadros/climas em
/// [QuadrosDoPrograma] e os pontos de ligação em
/// [CompleteFraseLines.recommendedCues]. As funções genéricas
/// [showHostOpening]/[showHostPhaseCall]/[showHostBanner] continuam
/// valendo para catálogo, sala e lobby.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../data/host_lines.dart';
import 'brand.dart';
import 'motion.dart';

export '../data/host_lines.dart';

/// Gancho de som genérico: chamado a cada aparição do apresentador.
/// Sem som ligado, nada acontece. Para o Complete a frase, prefira
/// [HostPhaseSoundHook]/[HostQuadroSoundHook], mais precisos; quando
/// eles estão ligados, este gancho não é chamado nas fases/quadros
/// (para o efeito não tocar duas vezes).
typedef HostSoundHook = void Function(HostMoment moment, HostFamily family);

/// Gancho de som por fase do Complete a frase. Ligação sugerida na
/// integração: `HostPresenter.onPhase = ServicoDeSom.instancia.tocarFase;`
typedef HostPhaseSoundHook = void Function(CompleteFrasePhase phase);

/// Gancho de som por quadro do programa (vinheta curta da rodada ou
/// fanfarra da grande final). Ligação sugerida:
/// `HostPresenter.onQuadro = (d, grandeFinal) =>
///     ServicoDeSom.instancia.tocarQuadro(d, grandeFinal: grandeFinal);`
typedef HostQuadroSoundHook = void Function(
  DesafioFrase desafio,
  bool grandeFinal,
);

/// Controle global da camada apresentadora.
abstract final class HostPresenter {
  /// Desliga vinhetas, chamadas e balões (as chamadas completam na
  /// hora). O placar embutido ([HostScoreboard]) continua disponível.
  static bool enabled = true;

  /// Gancho opcional de som genérico (momento/família).
  static HostSoundHook? onMoment;

  /// Gancho opcional de som por fase do Complete a frase.
  static HostPhaseSoundHook? onPhase;

  /// Gancho opcional de som por quadro do programa.
  static HostQuadroSoundHook? onQuadro;

  static int _seed = 0;

  /// Contador de sessão que gira as variantes de fala.
  static int nextSeed() => _seed++;

  static final Map<String, int> _lastVariantByKey = <String, int>{};

  /// Semente para a próxima fala de [key] entre [variantCount]
  /// variantes, garantindo que não repita a variante anterior da
  /// mesma chave — a turma não ouve a mesma frase duas vezes seguidas
  /// na mesma fase, mesmo com outras falas no meio.
  static int seedFor(String key, int variantCount) {
    if (variantCount <= 1) return 0;
    var variant = nextSeed() % variantCount;
    if (_lastVariantByKey[key] == variant) {
      variant = (variant + 1) % variantCount;
    }
    _lastVariantByKey[key] = variant;
    return variant;
  }

  static final Set<String> _openedThisSession = <String>{};

  /// Marca a abertura de um jogo nesta sessão. Retorna `true` na
  /// primeira vez (vinheta completa) e `false` nas seguintes (vinheta
  /// curta de "de volta ao programa"), para não atrasar quem rejoga.
  static bool markOpened(String slug) => _openedThisSession.add(slug);

  static final Map<String, DateTime> _lastShownAt = <String, DateTime>{};

  /// Trava de frequência: retorna `true` (e registra) se [key] não foi
  /// mostrada dentro de [cooldown]. Evita o apresentador repetir a
  /// mesma dica a cada reconstrução de tela.
  static bool claimCooldown(String key, Duration cooldown) {
    final now = DateTime.now();
    final last = _lastShownAt[key];
    if (last != null && now.difference(last) < cooldown) return false;
    _lastShownAt[key] = now;
    return true;
  }

  static void _announce(HostMoment moment, HostFamily family) {
    onMoment?.call(moment, family);
  }

  static void _announcePhase(CompleteFrasePhase phase) {
    final hook = onPhase;
    if (hook != null) {
      hook(phase);
    } else {
      _announce(CompleteFraseLines.cueFor(phase).moment, HostFamily.cartaz);
    }
  }

  static void _announceQuadro(DesafioFrase desafio, bool grandeFinal) {
    final hook = onQuadro;
    if (hook != null) {
      hook(desafio, grandeFinal);
    } else {
      _announce(
        grandeFinal ? HostMoment.ultimaRodada : HostMoment.comecou,
        HostFamily.cartaz,
      );
    }
  }
}

/// Humor/expressão do Turi em cada aparição.
enum HostMood {
  welcome,
  announce,
  writing,
  voting,
  suspense,
  celebrate,
  podium,
  tip,
}

HostMood hostMoodForMoment(HostMoment moment) => switch (moment) {
  HostMoment.boasVindas || HostMoment.espera => HostMood.welcome,
  HostMoment.comecou => HostMood.writing,
  HostMoment.votacao => HostMood.voting,
  HostMoment.suspense => HostMood.suspense,
  HostMoment.celebracao || HostMoment.revelacao => HostMood.celebrate,
  HostMoment.fimDeJogo => HostMood.podium,
  HostMoment.regra => HostMood.tip,
  _ => HostMood.announce,
};

/// Humor do Turi em cada fase do Complete a frase.
HostMood hostMoodForPhase(CompleteFrasePhase phase) => switch (phase) {
  CompleteFrasePhase.abertura => HostMood.welcome,
  CompleteFrasePhase.regraEscrita ||
  CompleteFrasePhase.regraVotacao => HostMood.tip,
  CompleteFrasePhase.escrita ||
  CompleteFrasePhase.escritaQuaseFim => HostMood.writing,
  CompleteFrasePhase.votacao ||
  CompleteFrasePhase.votoRegistrado => HostMood.voting,
  CompleteFrasePhase.suspenseRevelacao ||
  CompleteFrasePhase.todosVotaram => HostMood.suspense,
  CompleteFrasePhase.revelacaoAutores ||
  CompleteFrasePhase.celebracaoRodada ||
  CompleteFrasePhase.respostaEnviada ||
  CompleteFrasePhase.vitoria ||
  CompleteFrasePhase.empate => HostMood.celebrate,
  CompleteFrasePhase.podio => HostMood.podium,
  CompleteFrasePhase.roboVenceu => HostMood.suspense,
  _ => HostMood.announce,
};

/// Paleta e cenário de cada família de jogo.
class HostFamilyStyle {
  const HostFamilyStyle({
    required this.accent,
    required this.secondary,
    required this.background,
    required this.stageLabel,
  });

  final Color accent;
  final Color secondary;

  /// Gradiente de fundo das cenas em tela cheia.
  final List<Color> background;

  /// Nome do "palco" da família, usado nas chamadas.
  final String stageLabel;
}

HostFamilyStyle hostFamilyStyle(HostFamily family) => switch (family) {
  HostFamily.misterio => const HostFamilyStyle(
    accent: Color(0xFFB7A6FF),
    secondary: TurmoraColors.yellow,
    background: [Color(0xFF1B1436), Color(0xFF0D0A1F)],
    stageLabel: 'LUZ BAIXA',
  ),
  HostFamily.auditorio => const HostFamilyStyle(
    accent: TurmoraColors.yellow,
    secondary: TurmoraColors.coral,
    background: [Color(0xFF2A1A4E), Color(0xFF160F33)],
    stageLabel: 'DIRETO DO ESTÚDIO',
  ),
  HostFamily.palco => const HostFamilyStyle(
    accent: TurmoraColors.coral,
    secondary: TurmoraColors.mint,
    background: [Color(0xFF33163A), Color(0xFF180D2B)],
    stageLabel: 'NO PALCO',
  ),
  HostFamily.papel => const HostFamilyStyle(
    accent: TurmoraColors.mint,
    secondary: TurmoraColors.blue,
    background: [Color(0xFF12303A), Color(0xFF0C1B2E)],
    stageLabel: 'LÁPIS NA MÃO',
  ),
  HostFamily.cartaz => const HostFamilyStyle(
    accent: TurmoraColors.coral,
    secondary: TurmoraColors.yellow,
    background: [Color(0xFF3A1730), Color(0xFF1D0F2B)],
    stageLabel: 'CARTAZ NA PAREDE',
  ),
  HostFamily.estrategia => const HostFamilyStyle(
    accent: TurmoraColors.blue,
    secondary: TurmoraColors.mint,
    background: [Color(0xFF12283F), Color(0xFF0B1428)],
    stageLabel: 'MESA DE COMANDO',
  ),
  HostFamily.solo => const HostFamilyStyle(
    accent: TurmoraColors.mint,
    secondary: TurmoraColors.yellow,
    background: [Color(0xFF17302B), Color(0xFF0E1B26)],
    stageLabel: 'SÓ VOCÊ E A HISTÓRIA',
  ),
  HostFamily.geral => const HostFamilyStyle(
    accent: TurmoraColors.yellow,
    secondary: TurmoraColors.blue,
    background: [TurmoraColors.backgroundLight, TurmoraColors.background],
    stageLabel: 'TURMORA',
  ),
};

/// O Turi: mascote-apresentador desenhado em código — cabeça de
/// refletor aceso, gravata borboleta, microfone e um adereço por
/// família de jogo (chapéu de detetive, lápis, coroa de comando…).
/// Pisca e balança de leve; com movimento reduzido fica parado.
class TuriAvatar extends StatefulWidget {
  const TuriAvatar({
    super.key,
    this.size = 72,
    this.mood = HostMood.announce,
    this.family = HostFamily.geral,
    this.accent,
    this.animated = true,
  });

  final double size;
  final HostMood mood;
  final HostFamily family;

  /// Cor principal; sem valor, usa a cor da família.
  final Color? accent;
  final bool animated;

  @override
  State<TuriAvatar> createState() => _TuriAvatarState();
}

class _TuriAvatarState extends State<TuriAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldAnimate = widget.animated && !TurmoraMotion.reduced(context);
    if (shouldAnimate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldAnimate && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = hostFamilyStyle(widget.family);
    final accent = widget.accent ?? style.accent;
    return Semantics(
      label: '${HostCharacter.name}, ${HostCharacter.role}',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            // Piscada curta perto do fim do ciclo; balanço suave.
            final blink = t > 0.93 ? 1 - (t - 0.93) / 0.07 : 1.0;
            final bob = math.sin(t * math.pi * 2) * widget.size * 0.018;
            return Transform.translate(
              offset: Offset(0, bob),
              child: CustomPaint(
                painter: _TuriPainter(
                  mood: widget.mood,
                  family: widget.family,
                  accent: accent,
                  secondary: style.secondary,
                  eyeOpen: blink.clamp(0.08, 1.0),
                  wave: math.sin(t * math.pi * 2),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TuriPainter extends CustomPainter {
  const _TuriPainter({
    required this.mood,
    required this.family,
    required this.accent,
    required this.secondary,
    required this.eyeOpen,
    required this.wave,
  });

  final HostMood mood;
  final HostFamily family;
  final Color accent;
  final Color secondary;
  final double eyeOpen;
  final double wave;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.save();
    canvas.scale(s);

    // Halo de refletor atrás da cabeça.
    final halo = Paint()
      ..shader = RadialGradient(
        colors: [accent.withValues(alpha: 0.42), Colors.transparent],
      ).createShader(const Rect.fromLTWH(0, 0, 100, 100));
    canvas.drawCircle(const Offset(50, 48), 49, halo);

    // Raios de luz do palco.
    final beam = Paint()..color = accent.withValues(alpha: 0.16);
    for (final dx in const [-34.0, 34.0]) {
      final path = Path()
        ..moveTo(50 + dx, 2)
        ..lineTo(50 + dx * 0.28, 52)
        ..lineTo(50 + dx * 0.62, 52)
        ..close();
      canvas.drawPath(path, beam);
    }

    // Corpo: terno escuro com camisa clara.
    final suit = Paint()..color = const Color(0xFF2A2050);
    final bodyPath = Path()
      ..moveTo(26, 100)
      ..quadraticBezierTo(28, 76, 50, 74)
      ..quadraticBezierTo(72, 76, 74, 100)
      ..close();
    canvas.drawPath(bodyPath, suit);
    final shirt = Path()
      ..moveTo(42, 76)
      ..lineTo(58, 76)
      ..lineTo(50, 94)
      ..close();
    canvas.drawPath(shirt, Paint()..color = TurmoraColors.paper);

    // Braços conforme o humor.
    final arm = Paint()
      ..color = const Color(0xFF2A2050)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final hand = Paint()..color = const Color(0xFFFFD9A0);
    switch (mood) {
      case HostMood.writing:
        // Braço escrevendo no ar, com o lápis do adereço.
        final scribble = wave * 2.4;
        canvas.drawLine(const Offset(68, 84), Offset(84 + scribble, 72), arm);
        canvas.drawCircle(Offset(85 + scribble, 71), 5.5, hand);
        canvas.drawLine(const Offset(32, 84), const Offset(22, 94), arm);
        canvas.drawCircle(const Offset(21, 95), 5, hand);
      case HostMood.voting:
        // Apontando para a urna/cartaz de votação.
        canvas.drawLine(const Offset(68, 84), const Offset(88, 66), arm);
        canvas.drawCircle(const Offset(89, 64), 5.5, hand);
        canvas.drawLine(const Offset(32, 84), const Offset(22, 94), arm);
        canvas.drawCircle(const Offset(21, 95), 5, hand);
      case HostMood.podium:
        // Braços erguidos de campeão, como na celebração.
        final lift = wave * 3;
        canvas.drawLine(const Offset(32, 84), Offset(14, 54 - lift), arm);
        canvas.drawLine(const Offset(68, 84), Offset(86, 54 + lift), arm);
        canvas.drawCircle(Offset(13, 52 - lift), 5.5, hand);
        canvas.drawCircle(Offset(87, 52 + lift), 5.5, hand);
      case HostMood.celebrate:
        final lift = wave * 3;
        canvas.drawLine(const Offset(32, 84), Offset(14, 58 - lift), arm);
        canvas.drawLine(const Offset(68, 84), Offset(86, 58 + lift), arm);
        canvas.drawCircle(Offset(13, 56 - lift), 5.5, hand);
        canvas.drawCircle(Offset(87, 56 + lift), 5.5, hand);
      case HostMood.suspense:
        canvas.drawLine(const Offset(32, 84), const Offset(24, 62), arm);
        canvas.drawLine(const Offset(68, 84), const Offset(76, 62), arm);
        canvas.drawCircle(const Offset(23, 60), 5.5, hand);
        canvas.drawCircle(const Offset(77, 60), 5.5, hand);
      case HostMood.tip:
        canvas.drawLine(const Offset(68, 84), const Offset(84, 62), arm);
        canvas.drawCircle(const Offset(85, 59), 5.5, hand);
        canvas.drawLine(const Offset(32, 84), const Offset(22, 94), arm);
        canvas.drawCircle(const Offset(21, 95), 5, hand);
      case HostMood.welcome:
        canvas.drawLine(const Offset(68, 84), Offset(86, 64 + wave * 4), arm);
        canvas.drawCircle(Offset(87, 62 + wave * 4), 5.5, hand);
        canvas.drawLine(const Offset(32, 84), const Offset(22, 94), arm);
        canvas.drawCircle(const Offset(21, 95), 5, hand);
      case HostMood.announce:
        canvas.drawLine(const Offset(32, 84), const Offset(22, 94), arm);
        canvas.drawCircle(const Offset(21, 95), 5, hand);
        // Braço do microfone, erguido junto à boca.
        canvas.drawLine(const Offset(68, 84), const Offset(78, 70), arm);
        canvas.drawCircle(const Offset(79, 69), 5.5, hand);
    }

    // Cabeça de refletor: círculo quente com borda da família.
    final headRect = const Rect.fromLTWH(24, 14, 52, 52);
    final headPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.45),
        colors: [Color(0xFFFFF3D6), Color(0xFFFFD9A0), Color(0xFFF2B879)],
      ).createShader(headRect);
    canvas.drawCircle(const Offset(50, 40), 26, headPaint);
    canvas.drawCircle(
      const Offset(50, 40),
      26,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Bochechas.
    final cheek = Paint()..color = TurmoraColors.coral.withValues(alpha: 0.5);
    canvas.drawCircle(const Offset(35, 49), 4.6, cheek);
    canvas.drawCircle(const Offset(65, 49), 4.6, cheek);

    // Olhos (abertura animada; suspense arregala).
    final eyeH = (mood == HostMood.suspense ? 4.6 : 3.6) * eyeOpen;
    final eye = Paint()..color = TurmoraColors.ink;
    for (final x in const [41.0, 59.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 40), width: 5.4, height: eyeH * 2),
        eye,
      );
      if (eyeOpen > 0.5) {
        canvas.drawCircle(
          Offset(x + 1.2, 38.4),
          1.1,
          Paint()..color = Colors.white,
        );
      }
    }
    // Sobrancelhas conforme o humor.
    final brow = Paint()
      ..color = TurmoraColors.ink
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final browLift = mood == HostMood.suspense ? -3.0 : 0.0;
    canvas.drawLine(
      Offset(36.5, 33 + browLift),
      Offset(45.5, 31.6 + browLift),
      brow,
    );
    canvas.drawLine(
      Offset(54.5, 31.6 + browLift),
      Offset(63.5, 33 + browLift),
      brow,
    );

    // Boca conforme o humor.
    final mouth = Paint()
      ..color = const Color(0xFF8A4B2A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    switch (mood) {
      case HostMood.suspense:
        canvas.drawCircle(
          const Offset(50, 53),
          3.6,
          Paint()..color = const Color(0xFF8A4B2A),
        );
      case HostMood.podium:
        final openPodium = Path()
          ..moveTo(40, 50)
          ..quadraticBezierTo(50, 63, 60, 50)
          ..quadraticBezierTo(50, 55, 40, 50)
          ..close();
        canvas.drawPath(openPodium, Paint()..color = const Color(0xFF8A4B2A));
      case HostMood.writing:
        // Biquinho de concentração.
        canvas.drawCircle(
          const Offset(52, 53),
          2.6,
          Paint()..color = const Color(0xFF8A4B2A),
        );
      case HostMood.voting:
        canvas.drawArc(
          const Rect.fromLTWH(41, 45, 18, 13),
          0.3,
          2.5,
          false,
          mouth,
        );
      case HostMood.celebrate:
        final open = Path()
          ..moveTo(41, 51)
          ..quadraticBezierTo(50, 62, 59, 51)
          ..quadraticBezierTo(50, 55, 41, 51)
          ..close();
        canvas.drawPath(open, Paint()..color = const Color(0xFF8A4B2A));
      case HostMood.tip:
        canvas.drawArc(
          const Rect.fromLTWH(43, 46, 14, 11),
          0.25,
          2.4,
          false,
          mouth,
        );
      case HostMood.welcome || HostMood.announce:
        canvas.drawArc(
          const Rect.fromLTWH(40, 44, 20, 15),
          0.35,
          2.45,
          false,
          mouth,
        );
    }

    // Gravata borboleta da família.
    final bow = Paint()..color = accent;
    for (final dir in const [-1.0, 1.0]) {
      final wing = Path()
        ..moveTo(50, 74)
        ..lineTo(50 + dir * 11, 68.5)
        ..lineTo(50 + dir * 11, 79.5)
        ..close();
      canvas.drawPath(wing, bow);
    }
    canvas.drawCircle(const Offset(50, 74), 3.4, Paint()..color = secondary);

    // Microfone (anúncio e auditório).
    if (mood == HostMood.announce || family == HostFamily.auditorio) {
      final micHandle = Paint()
        ..color = TurmoraColors.ink
        ..strokeWidth = 4.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(79, 69), const Offset(74, 56), micHandle);
      canvas.drawCircle(
        const Offset(73, 51),
        6.4,
        Paint()..color = const Color(0xFF3A3464),
      );
      canvas.drawCircle(
        const Offset(73, 51),
        6.4,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.drawCircle(
        const Offset(70.8, 48.8),
        1.8,
        Paint()..color = Colors.white.withValues(alpha: 0.75),
      );
    }

    _paintProp(canvas);
    _paintMoodProp(canvas);
    canvas.restore();
  }

  /// Adereço do humor: lápis escrevendo, cédula de voto ou coroa do
  /// pódio — a fase se lê no Turi antes de ler o texto.
  void _paintMoodProp(Canvas canvas) {
    switch (mood) {
      case HostMood.writing:
        canvas.save();
        canvas.translate(88 + wave * 2.4, 66);
        canvas.rotate(0.7);
        canvas.drawRect(
          const Rect.fromLTWH(-2.8, -15, 5.6, 20),
          Paint()..color = TurmoraColors.yellow,
        );
        final tip = Path()
          ..moveTo(-2.8, 5)
          ..lineTo(2.8, 5)
          ..lineTo(0, 11)
          ..close();
        canvas.drawPath(tip, Paint()..color = const Color(0xFFFFD9A0));
        canvas.drawRect(
          const Rect.fromLTWH(-2.8, -18, 5.6, 3.6),
          Paint()..color = TurmoraColors.coral,
        );
        canvas.restore();
        // Pontinhos de ideia sobre a cabeça.
        final idea = Paint()..color = accent;
        for (final (x, y, r) in const [(74.0, 22.0, 2.0), (80.0, 15.0, 2.8)]) {
          canvas.drawCircle(Offset(x, y), r, idea);
        }
      case HostMood.voting:
        // Cédula com check, saindo da mão que aponta.
        canvas.save();
        canvas.translate(88, 46);
        canvas.rotate(-0.14);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-9, -12, 18, 24),
            const Radius.circular(3),
          ),
          Paint()..color = TurmoraColors.paper,
        );
        final check = Paint()
          ..color = TurmoraColors.mint
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
        final checkPath = Path()
          ..moveTo(-5, 0)
          ..lineTo(-1, 4.5)
          ..lineTo(6, -5);
        canvas.drawPath(checkPath, check);
        canvas.restore();
      case HostMood.podium:
        // Coroa do campeão sobre a cabeça de refletor.
        final crown = Path()
          ..moveTo(34, 16)
          ..lineTo(36, 4)
          ..lineTo(44, 11)
          ..lineTo(50, 2)
          ..lineTo(56, 11)
          ..lineTo(64, 4)
          ..lineTo(66, 16)
          ..close();
        canvas.drawPath(crown, Paint()..color = TurmoraColors.yellow);
        canvas.drawRect(
          const Rect.fromLTWH(34, 15, 32, 3.4),
          Paint()..color = accent,
        );
        _sparkle(canvas, const Offset(50, 9), 3.4, TurmoraColors.paper);
      case HostMood.welcome ||
          HostMood.announce ||
          HostMood.suspense ||
          HostMood.celebrate ||
          HostMood.tip:
        break;
    }
  }

  /// Adereço que muda com a família do jogo.
  void _paintProp(Canvas canvas) {
    switch (family) {
      case HostFamily.misterio:
        // Chapéu de detetive.
        final hat = Paint()..color = const Color(0xFF3A2E5C);
        canvas.drawOval(const Rect.fromLTWH(22, 16, 56, 9), hat);
        final crown = Path()
          ..moveTo(33, 19)
          ..quadraticBezierTo(35, 4, 50, 4)
          ..quadraticBezierTo(65, 4, 67, 19)
          ..close();
        canvas.drawPath(crown, hat);
        canvas.drawRect(
          const Rect.fromLTWH(33, 15.5, 34, 3.6),
          Paint()..color = accent,
        );
      case HostFamily.papel:
        // Lápis atrás da orelha.
        canvas.save();
        canvas.translate(76, 26);
        canvas.rotate(0.6);
        canvas.drawRect(
          const Rect.fromLTWH(-2.6, -14, 5.2, 20),
          Paint()..color = TurmoraColors.yellow,
        );
        final tip = Path()
          ..moveTo(-2.6, 6)
          ..lineTo(2.6, 6)
          ..lineTo(0, 12)
          ..close();
        canvas.drawPath(tip, Paint()..color = const Color(0xFFFFD9A0));
        canvas.drawRect(
          const Rect.fromLTWH(-2.6, -17, 5.2, 3.4),
          Paint()..color = TurmoraColors.coral,
        );
        canvas.restore();
      case HostFamily.cartaz:
        // Balão de frase.
        final bubble = RRect.fromRectAndRadius(
          const Rect.fromLTWH(70, 6, 27, 19),
          const Radius.circular(8),
        );
        canvas.drawRRect(bubble, Paint()..color = TurmoraColors.paper);
        final tail = Path()
          ..moveTo(76, 24)
          ..lineTo(72, 31)
          ..lineTo(83, 24)
          ..close();
        canvas.drawPath(tail, Paint()..color = TurmoraColors.paper);
        final dots = Paint()..color = accent;
        for (final x in const [78.0, 84.0, 90.0]) {
          canvas.drawCircle(Offset(x, 15.5), 2.1, dots);
        }
      case HostFamily.estrategia:
        // Estrela de comando no peito.
        _sparkle(canvas, const Offset(35, 88), 6, secondary);
      case HostFamily.solo:
        // Lanterninha de companhia.
        canvas.drawCircle(
          const Offset(18, 30),
          8,
          Paint()..color = accent.withValues(alpha: 0.28),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(13.5, 23, 9, 13),
            const Radius.circular(3),
          ),
          Paint()..color = const Color(0xFFFFE3A3),
        );
        canvas.drawRect(
          const Rect.fromLTWH(12.5, 21.4, 11, 2.6),
          Paint()..color = TurmoraColors.ink,
        );
      case HostFamily.palco:
        _sparkle(canvas, const Offset(82, 18), 7, secondary);
        _sparkle(canvas, const Offset(16, 14), 5, accent);
      case HostFamily.auditorio || HostFamily.geral:
        // Brilho da marca Turmora sobre a cabeça.
        _sparkle(canvas, const Offset(50, 8), 7.5, accent);
    }
  }

  void _sparkle(Canvas canvas, Offset center, double radius, Color color) {
    final r = radius;
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(
        center.dx + r * 0.22,
        center.dy - r * 0.22,
        center.dx + r,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + r * 0.22,
        center.dy + r * 0.22,
        center.dx,
        center.dy + r,
      )
      ..quadraticBezierTo(
        center.dx - r * 0.22,
        center.dy + r * 0.22,
        center.dx - r,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - r * 0.22,
        center.dy - r * 0.22,
        center.dx,
        center.dy - r,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _TuriPainter old) =>
      old.mood != mood ||
      old.family != family ||
      old.accent != accent ||
      old.secondary != secondary ||
      old.eyeOpen != eyeOpen ||
      old.wave != wave;
}

/// Balão de apresentação embutido na tela: avatar, placa com o nome do
/// Turi, chamada e texto curto. Entra deslizando, pode ser dispensado
/// no X e aceita uma ação opcional (ex.: "Ver guia completo").
///
/// Para avisos temporários por cima da tela, use [showHostBanner].
class HostSpeechCard extends StatefulWidget {
  const HostSpeechCard({
    super.key,
    required this.line,
    this.family = HostFamily.geral,
    this.mood,
    this.accent,
    this.compact = false,
    this.dismissible = true,
    this.onDismiss,
    this.actionLabel,
    this.onAction,
  });

  final HostLine line;
  final HostFamily family;

  /// Sem valor, o humor segue o tom padrão de anúncio.
  final HostMood? mood;
  final Color? accent;

  /// Versão menor, para lobby e listas.
  final bool compact;
  final bool dismissible;
  final VoidCallback? onDismiss;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  State<HostSpeechCard> createState() => _HostSpeechCardState();
}

class _HostSpeechCardState extends State<HostSpeechCard> {
  bool _dismissed = false;

  void _dismiss() {
    if (_dismissed) return;
    setState(() => _dismissed = true);
    widget.onDismiss?.call();
  }

  @override
  Widget build(BuildContext context) {
    final style = hostFamilyStyle(widget.family);
    final accent = widget.accent ?? style.accent;
    final reduced = TurmoraMotion.reduced(context);
    return AnimatedSize(
      duration: reduced ? Duration.zero : TurmoraMotion.swap,
      curve: TurmoraMotion.curve,
      alignment: Alignment.topCenter,
      child: _dismissed
          ? const SizedBox.shrink()
          : Semantics(
              liveRegion: true,
              label:
                  '${HostCharacter.name}: ${widget.line.title}. '
                  '${widget.line.body ?? ''}',
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: reduced ? Duration.zero : TurmoraMotion.entrance,
                curve: TurmoraMotion.curveSpring,
                builder: (context, value, child) => Opacity(
                  opacity: value.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(reduced ? 0 : -14 * (1 - value), 0),
                    child: child,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TuriAvatar(
                      size: widget.compact ? 52 : 66,
                      mood: widget.mood ?? HostMood.announce,
                      family: widget.family,
                      accent: accent,
                    ),
                    const SizedBox(width: 4),
                    Expanded(child: _bubble(accent)),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _bubble(Color accent) {
    final line = widget.line;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Rabinho do balão apontando para o Turi.
        Positioned(
          left: -5,
          top: widget.compact ? 20 : 26,
          child: Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                color: TurmoraColors.surfaceRaised,
                border: Border(
                  left: BorderSide(color: accent.withValues(alpha: 0.55)),
                  bottom: BorderSide(color: accent.withValues(alpha: 0.55)),
                ),
              ),
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            15,
            widget.compact ? 11 : 13,
            widget.dismissible ? 34 : 15,
            widget.compact ? 11 : 13,
          ),
          decoration: BoxDecoration(
            color: TurmoraColors.surfaceRaised.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.55)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      HostCharacter.name.toUpperCase(),
                      style: const TextStyle(
                        color: TurmoraColors.ink,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      line.eyebrow,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: accent,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                line.title,
                style: TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: widget.compact ? 16 : 18,
                  fontWeight: FontWeight.w900,
                  height: 1.12,
                ),
              ),
              if (line.body != null) ...[
                const SizedBox(height: 4),
                Text(
                  line.body!,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
              if (widget.actionLabel != null && widget.onAction != null) ...[
                const SizedBox(height: 9),
                TurmoraPressable(
                  scale: 0.96,
                  child: Material(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(99),
                      onTap: widget.onAction,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.65),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              size: 14,
                              color: accent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              widget.actionLabel!,
                              style: TextStyle(
                                color: TurmoraColors.paper,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (widget.dismissible)
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              tooltip: 'Dispensar o apresentador',
              visualDensity: VisualDensity.compact,
              iconSize: 17,
              color: TurmoraColors.muted,
              onPressed: _dismiss,
              icon: const Icon(Icons.close_rounded),
            ),
          ),
      ],
    );
  }
}

OverlayEntry? _activeBannerEntry;
VoidCallback? _dismissActiveBanner;

/// Mostra um balão do Turi flutuando sobre a tela, sem bloquear o jogo:
/// só o cartão recebe toque (tocar dispensa), ele some sozinho após
/// [duration] e um novo balão substitui o anterior. O Future completa
/// quando o balão sai, por tempo, toque ou substituição.
///
/// [cooldownKey]/[cooldown] evitam repetir o mesmo aviso em sequência
/// (ex.: dica de regra a cada reconstrução da fase).
Future<void> showHostBanner(
  BuildContext context, {
  required HostLine line,
  HostFamily family = HostFamily.geral,
  HostMoment moment = HostMoment.regra,
  Color? accent,
  Duration duration = const Duration(milliseconds: 3600),
  double bottomOffset = 88,
  String? actionLabel,
  VoidCallback? onAction,
  String? cooldownKey,
  Duration cooldown = const Duration(seconds: 45),
  HostMood? mood,
  bool announce = true,
}) {
  if (!HostPresenter.enabled) return Future<void>.value();
  if (cooldownKey != null &&
      !HostPresenter.claimCooldown(cooldownKey, cooldown)) {
    return Future<void>.value();
  }
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return Future<void>.value();
  _dismissActiveBanner?.call();
  if (announce) HostPresenter._announce(moment, family);

  final completer = Completer<void>();
  late final OverlayEntry entry;
  var removed = false;
  void dismiss() {
    if (removed) return;
    removed = true;
    if (identical(_activeBannerEntry, entry)) {
      _activeBannerEntry = null;
      _dismissActiveBanner = null;
    }
    try {
      entry.remove();
    } catch (_) {
      // A tela já saiu; o balão sai junto.
    }
    if (!completer.isCompleted) completer.complete();
  }

  entry = OverlayEntry(
    builder: (overlayContext) => Positioned(
      left: 16,
      right: 16,
      bottom: MediaQuery.paddingOf(overlayContext).bottom + bottomOffset,
      child: _HostBanner(
        line: line,
        family: family,
        mood: mood ?? hostMoodForMoment(moment),
        accent: accent,
        duration: duration,
        actionLabel: actionLabel,
        onAction: onAction == null
            ? null
            : () {
                dismiss();
                onAction();
              },
        onDismiss: dismiss,
      ),
    ),
  );
  _activeBannerEntry = entry;
  _dismissActiveBanner = dismiss;
  overlay.insert(entry);
  return completer.future;
}

/// Atalho: balão com a fala pronta de um momento.
Future<void> showHostMomentBanner(
  BuildContext context, {
  required HostMoment moment,
  String? slug,
  HostFamily? family,
  String? gameTitle,
  String? playerName,
  int? round,
  int? totalRounds,
  Color? accent,
  Duration duration = const Duration(milliseconds: 3600),
  double bottomOffset = 88,
  String? cooldownKey,
}) {
  final resolvedFamily = family ?? HostLines.familyForSlug(slug);
  return showHostBanner(
    context,
    line: HostLines.forMoment(
      moment,
      family: resolvedFamily,
      seed: HostPresenter.seedFor(
        'momento-${moment.name}',
        HostLines.variantCount(moment),
      ),
      gameTitle: gameTitle,
      playerName: playerName,
      round: round,
      totalRounds: totalRounds,
    ),
    family: resolvedFamily,
    moment: moment,
    accent: accent,
    duration: duration,
    bottomOffset: bottomOffset,
    cooldownKey: cooldownKey,
  );
}

/// Dica de regra no momento certo, com caminho para o guia completo.
/// A integração passa [tip] (dica/objetivo do guia do jogo) e
/// [onSeeGuide] abrindo `showGameGuide` da tela atual.
Future<void> showHostTip(
  BuildContext context, {
  required String tip,
  String? slug,
  HostFamily? family,
  Color? accent,
  VoidCallback? onSeeGuide,
  String? cooldownKey,
}) {
  final resolvedFamily = family ?? HostLines.familyForSlug(slug);
  return showHostBanner(
    context,
    line: HostLines.ruleTip(
      tip: tip,
      family: resolvedFamily,
      seed: HostPresenter.seedFor(
        'regra',
        HostLines.variantCount(HostMoment.regra),
      ),
    ),
    family: resolvedFamily,
    moment: HostMoment.regra,
    accent: accent,
    duration: const Duration(milliseconds: 5200),
    actionLabel: onSeeGuide == null ? null : 'Ver guia completo',
    onAction: onSeeGuide,
    cooldownKey: cooldownKey ?? 'dica-${slug ?? resolvedFamily.name}',
  );
}

class _HostBanner extends StatefulWidget {
  const _HostBanner({
    required this.line,
    required this.family,
    required this.mood,
    required this.accent,
    required this.duration,
    required this.actionLabel,
    required this.onAction,
    required this.onDismiss,
  });

  final HostLine line;
  final HostFamily family;
  final HostMood mood;
  final Color? accent;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismiss;

  @override
  State<_HostBanner> createState() => _HostBannerState();
}

class _HostBannerState extends State<_HostBanner> {
  Timer? _timer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, _leave);
  }

  void _leave() {
    if (_leaving || !mounted) return;
    _leaving = true;
    _timer?.cancel();
    // Deixa a saída animar antes de remover do overlay.
    final reduced = TurmoraMotion.reduced(context);
    if (reduced) {
      widget.onDismiss();
      return;
    }
    setState(() {});
    Timer(TurmoraMotion.micro, widget.onDismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = TurmoraMotion.reduced(context);
    return Material(
      color: Colors.transparent,
      child: AnimatedSlide(
        offset: _leaving && !reduced ? const Offset(0, 0.35) : Offset.zero,
        duration: reduced ? Duration.zero : TurmoraMotion.micro,
        curve: TurmoraMotion.curveIn,
        child: AnimatedOpacity(
          opacity: _leaving ? 0 : 1,
          duration: reduced ? Duration.zero : TurmoraMotion.micro,
          child: GestureDetector(
            // Tocar no balão dispensa; fora dele, o jogo continua.
            onTap: _leave,
            child: HostSpeechCard(
              line: widget.line,
              family: widget.family,
              mood: widget.mood,
              accent: widget.accent,
              compact: true,
              onDismiss: _leave,
              actionLabel: widget.actionLabel,
              onAction: widget.onAction,
            ),
          ),
        ),
      ),
    );
  }
}

/// Vinheta de abertura de um jogo, como a abertura de um programa:
/// luzes de marquise, o Turi apresentando, o nome do jogo em destaque e
/// a chamada própria daquele jogo. Aceita o vídeo/capa que o catálogo
/// já tem. Primeira abertura da sessão dura ~2,6s; repetir o mesmo jogo
/// mostra a versão curta de "de volta ao programa" (~1,6s). Toque pula.
Future<void> showHostOpening(
  BuildContext context, {
  String? slug,
  required String gameTitle,
  String? eyebrow,
  Color? accent,
  List<Color>? colors,
  String? videoAsset,
  String? posterAsset,
  Duration? duration,
}) {
  if (!HostPresenter.enabled) return Future<void>.value();
  final family = HostLines.familyForSlug(slug);
  final firstTime = slug == null || HostPresenter.markOpened(slug);
  final line = HostLines.openingFor(
    slug: slug,
    gameTitle: gameTitle,
    seed: HostPresenter.seedFor(
      'abertura',
      CompleteFraseLines.openingHooks.length,
    ),
    returning: !firstTime,
  );
  return _showHostScene(
    context,
    line: HostLine(
      eyebrow: eyebrow ?? line.eyebrow,
      title: line.title,
      body: line.body,
    ),
    family: family,
    moment: HostMoment.abertura,
    accent: accent,
    colors: colors,
    videoAsset: videoAsset,
    posterAsset: posterAsset,
    duration:
        duration ??
        (firstTime
            ? const Duration(milliseconds: 2600)
            : const Duration(milliseconds: 1600)),
  );
}

/// Chamada de fase em tela cheia ("Hora de votar!", "Última rodada!"):
/// curta (~2s), pulável, para viradas de fase — nunca no meio de uma
/// decisão. Título/texto próprios podem substituir a fala do roteiro.
Future<void> showHostPhaseCall(
  BuildContext context, {
  required HostMoment moment,
  String? slug,
  HostFamily? family,
  String? gameTitle,
  String? playerName,
  int? round,
  int? totalRounds,
  String? title,
  String? body,
  String? eyebrow,
  Color? accent,
  List<Color>? colors,
  Duration duration = const Duration(milliseconds: 2000),
}) {
  if (!HostPresenter.enabled) return Future<void>.value();
  final resolvedFamily = family ?? HostLines.familyForSlug(slug);
  final scripted = HostLines.forMoment(
    moment,
    family: resolvedFamily,
    seed: HostPresenter.seedFor(
      'momento-${moment.name}',
      HostLines.variantCount(moment),
    ),
    gameTitle: gameTitle,
    playerName: playerName,
    round: round,
    totalRounds: totalRounds,
  );
  return _showHostScene(
    context,
    line: HostLine(
      eyebrow: eyebrow ?? scripted.eyebrow,
      title: title ?? scripted.title,
      body: body ?? scripted.body,
    ),
    family: resolvedFamily,
    moment: moment,
    accent: accent,
    colors: colors,
    duration: duration,
  );
}

/// Suspense antes de uma revelação: luz baixa, o Turi segurando a
/// emoção e pontinhos contando. Complete o Future e só então revele —
/// ou deixe o jogador pular com um toque e revelar na hora.
Future<void> showHostSuspense(
  BuildContext context, {
  String? slug,
  HostFamily? family,
  String? title,
  String? body,
  Color? accent,
  List<Color>? colors,
  Duration duration = const Duration(milliseconds: 2200),
}) {
  return showHostPhaseCall(
    context,
    moment: HostMoment.suspense,
    slug: slug,
    family: family,
    title: title,
    body: body,
    accent: accent,
    colors: colors,
    duration: duration,
  );
}

/// Celebração de resultado: confete, o Turi comemorando e, se
/// [entries] vier, o placar de auditório logo abaixo. Pulável; dura
/// ~3,4s (mais com placar, para dar tempo de ler).
Future<void> showHostCelebration(
  BuildContext context, {
  String? slug,
  HostFamily? family,
  String? winnerName,
  String? title,
  String? body,
  List<HostScoreEntry>? entries,
  String unit = 'pontos',
  Color? accent,
  List<Color>? colors,
  Duration? duration,
}) {
  if (!HostPresenter.enabled) return Future<void>.value();
  final resolvedFamily = family ?? HostLines.familyForSlug(slug);
  final scripted = HostLines.forMoment(
    HostMoment.celebracao,
    family: resolvedFamily,
    seed: HostPresenter.seedFor(
      'momento-celebracao',
      HostLines.variantCount(HostMoment.celebracao),
    ),
    playerName: winnerName,
  );
  return _showHostScene(
    context,
    line: HostLine(
      eyebrow: scripted.eyebrow,
      title: title ?? scripted.title,
      body: body ?? scripted.body,
    ),
    family: resolvedFamily,
    moment: HostMoment.celebracao,
    accent: accent,
    colors: colors,
    entries: entries,
    unit: unit,
    duration:
        duration ??
        (entries == null
            ? const Duration(milliseconds: 3400)
            : const Duration(milliseconds: 4600)),
  );
}

/// Mostra a fase do Complete a frase do jeito certo para ela: vinheta
/// e chamada em tela cheia (puláveis, durações curtas de programa de
/// TV), balão flutuante que não bloqueia, ou — no placar embutido —
/// nenhum overlay, porque a tela já mostra o [HostScoreboard].
///
/// É a chamada principal da tela do jogo: uma por virada de fase, nos
/// instantes de [CompleteFraseLines.recommendedCues]. O som sai pelo
/// gancho [HostPresenter.onPhase] (ou, sem ele, pelo [onMoment]).
/// [entries] alimenta o placar de auditório no pódio/celebração;
/// [playerName]/[points]/[answerText] preenchem a fala quando já
/// revelados. Retorna quando a cena sai (tempo, toque ou balão fora).
Future<void> showCompleteFrasePhase(
  BuildContext context, {
  required CompleteFrasePhase phase,
  String? playerName,
  int? round,
  int? totalRounds,
  int? points,
  String? answerText,
  List<HostScoreEntry>? entries,
  String unit = 'pontos',
  Color? accent,
  List<Color>? colors,
  Duration? duration,
  CompleteFrasePresentation? presentation,
  String? cooldownKey,
  double bottomOffset = 88,
}) {
  if (!HostPresenter.enabled) return Future<void>.value();
  final cue = CompleteFraseLines.cueFor(phase);
  final line = CompleteFraseLines.forPhase(
    phase,
    seed: HostPresenter.seedFor(
      'fase-${phase.name}',
      CompleteFraseLines.variantCount(phase),
    ),
    playerName: playerName,
    round: round,
    totalRounds: totalRounds,
    points: points,
    answerText: answerText,
  );
  HostPresenter._announcePhase(phase);
  final effective = presentation ?? cue.presentation;
  return switch (effective) {
    CompleteFrasePresentation.vinheta ||
    CompleteFrasePresentation.chamada => _showHostScene(
      context,
      line: line,
      family: HostFamily.cartaz,
      moment: cue.moment,
      accent: accent,
      colors: colors,
      entries: entries,
      unit: unit,
      duration: duration ?? cue.duration,
      mood: hostMoodForPhase(phase),
      announce: false,
    ),
    CompleteFrasePresentation.balao => showHostBanner(
      context,
      line: line,
      family: HostFamily.cartaz,
      moment: cue.moment,
      mood: hostMoodForPhase(phase),
      accent: accent,
      duration: duration ?? cue.duration,
      bottomOffset: bottomOffset,
      cooldownKey: cooldownKey,
      announce: false,
    ),
    // Placar embutido: a tela mostra o HostScoreboard; aqui só o som.
    CompleteFrasePresentation.embutido => Future<void>.value(),
  };
}

/// Balão de ensino da regra da fase, no momento certo e uma vez por
/// partida (a trava de frequência usa a própria fase como chave).
/// Dispare junto da primeira escrita e da primeira votação.
Future<void> showCompleteFraseRule(
  BuildContext context, {
  required CompleteFrasePhase phase,
  Color? accent,
  VoidCallback? onSeeGuide,
  Duration cooldown = const Duration(hours: 2),
  double bottomOffset = 88,
}) {
  final line = CompleteFraseLines.ruleForPhase(
    phase,
    seed: HostPresenter.seedFor(
      'regra-fase-${phase.name}',
      CompleteFraseLines.ruleVariantCount(phase),
    ),
  );
  return showHostBanner(
    context,
    line: line,
    family: HostFamily.cartaz,
    moment: HostMoment.regra,
    mood: HostMood.tip,
    accent: accent,
    duration: const Duration(milliseconds: 5200),
    bottomOffset: bottomOffset,
    actionLabel: onSeeGuide == null ? null : 'Ver guia completo',
    onAction: onSeeGuide,
    cooldownKey: 'regra-frase-${phase.name}',
    cooldown: cooldown,
  );
}

/// Anuncia o quadro da rodada como num programa de TV ("Agora o
/// quadro: A Pior Desculpa!"), já ensinando a regra em uma frase no
/// corpo da chamada. Curta (~2,2 s) e pulável; o som sai pelo gancho
/// [HostPresenter.onQuadro] (vinheta curta de quadro novo).
Future<void> showQuadroCall(
  BuildContext context, {
  required DesafioFrase desafio,
  ClimaPartida clima = ClimaPartida.misto,
  int? round,
  int? totalRounds,
  Color? accent,
  List<Color>? colors,
  Duration duration = const Duration(milliseconds: 2200),
}) {
  if (!HostPresenter.enabled) return Future<void>.value();
  final line = QuadrosDoPrograma.anuncioDoQuadro(
    desafio,
    seed: HostPresenter.seedFor(
      'quadro-${desafio.name}',
      QuadrosDoPrograma.anuncioVariantCount(desafio),
    ),
    clima: clima,
    round: round,
    totalRounds: totalRounds,
  );
  HostPresenter._announceQuadro(desafio, false);
  return _showHostScene(
    context,
    line: line,
    family: HostFamily.cartaz,
    moment: HostMoment.comecou,
    accent: accent,
    colors: colors,
    duration: duration,
    mood: HostMood.announce,
    announce: false,
  );
}

/// Anuncia a grande final: o quadro da rodada final com pompa de
/// final de programa, valendo pontos em dobro (~2,6 s, pulável).
Future<void> showGrandeFinalCall(
  BuildContext context, {
  required DesafioFrase desafio,
  ClimaPartida clima = ClimaPartida.misto,
  Color? accent,
  List<Color>? colors,
  Duration duration = const Duration(milliseconds: 2600),
}) {
  if (!HostPresenter.enabled) return Future<void>.value();
  final line = QuadrosDoPrograma.anuncioDaGrandeFinal(
    desafio,
    seed: HostPresenter.nextSeed(),
    clima: clima,
  );
  HostPresenter._announceQuadro(desafio, true);
  return _showHostScene(
    context,
    line: line,
    family: HostFamily.cartaz,
    moment: HostMoment.ultimaRodada,
    accent: accent,
    colors: colors,
    duration: duration,
    mood: HostMood.podium,
    announce: false,
  );
}

/// Anuncia o clima da partida no início do programa (família,
/// polêmico ou misto), para a turma saber o tom da noite. Chamada
/// curta em tela cheia; use [banner] para a versão que não bloqueia.
Future<void> showClimaCall(
  BuildContext context, {
  required ClimaPartida clima,
  bool banner = false,
  Color? accent,
  List<Color>? colors,
  Duration? duration,
}) {
  if (!HostPresenter.enabled) return Future<void>.value();
  final line = QuadrosDoPrograma.aberturaParaClima(
    clima,
    seed: HostPresenter.seedFor(
      'clima-${clima.name}',
      QuadrosDoPrograma.aberturaDoClima[clima]!.length,
    ),
  );
  HostPresenter._announce(HostMoment.abertura, HostFamily.cartaz);
  if (banner) {
    return showHostBanner(
      context,
      line: line,
      family: HostFamily.cartaz,
      moment: HostMoment.abertura,
      mood: HostMood.welcome,
      accent: accent,
      duration: duration ?? const Duration(milliseconds: 4200),
      announce: false,
    );
  }
  return _showHostScene(
    context,
    line: line,
    family: HostFamily.cartaz,
    moment: HostMoment.abertura,
    accent: accent,
    colors: colors,
    duration: duration ?? const Duration(milliseconds: 2400),
    mood: HostMood.welcome,
    announce: false,
  );
}

/// Balão com o lembrete do clima no meio da partida (ex.: antes do
/// quadro de opinião no clima polêmico: debate bobo, sem ofensa).
/// Não bloqueia e tem trava de frequência por clima.
Future<void> showClimaReminder(
  BuildContext context, {
  required ClimaPartida clima,
  Color? accent,
  double bottomOffset = 88,
}) {
  return showHostBanner(
    context,
    line: QuadrosDoPrograma.lembreteDoClima(
      clima,
      seed: HostPresenter.seedFor('lembrete-clima-${clima.name}', 2),
    ),
    family: HostFamily.cartaz,
    moment: HostMoment.regra,
    mood: HostMood.tip,
    accent: accent,
    duration: const Duration(milliseconds: 4200),
    bottomOffset: bottomOffset,
    cooldownKey: 'lembrete-clima-${clima.name}',
    cooldown: const Duration(minutes: 10),
  );
}

Future<void> _showHostScene(
  BuildContext context, {
  required HostLine line,
  required HostFamily family,
  required HostMoment moment,
  Color? accent,
  List<Color>? colors,
  String? videoAsset,
  String? posterAsset,
  List<HostScoreEntry>? entries,
  String unit = 'pontos',
  required Duration duration,
  HostMood? mood,
  bool announce = true,
}) {
  if (announce) HostPresenter._announce(moment, family);
  if (moment == HostMoment.suspense ||
      moment == HostMoment.celebracao ||
      moment == HostMoment.comecou) {
    HapticFeedback.lightImpact();
  } else {
    HapticFeedback.selectionClick();
  }
  final completer = Completer<void>();
  Navigator.of(context)
      .push(
        PageRouteBuilder<void>(
          opaque: true,
          transitionDuration: TurmoraMotion.page,
          reverseTransitionDuration: TurmoraMotion.pageReverse,
          pageBuilder: (routeContext, _, _) => Scaffold(
            backgroundColor: TurmoraColors.background,
            body: _HostScene(
              line: line,
              family: family,
              moment: moment,
              accent: accent,
              colors: colors,
              videoAsset: videoAsset,
              posterAsset: posterAsset,
              entries: entries,
              unit: unit,
              duration: duration,
              mood: mood,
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

class _HostScene extends StatefulWidget {
  const _HostScene({
    required this.line,
    required this.family,
    required this.moment,
    required this.accent,
    required this.colors,
    required this.videoAsset,
    required this.posterAsset,
    required this.entries,
    required this.unit,
    required this.duration,
    required this.mood,
    required this.onDone,
  });

  final HostLine line;
  final HostFamily family;
  final HostMoment moment;
  final Color? accent;
  final List<Color>? colors;
  final String? videoAsset;
  final String? posterAsset;
  final List<HostScoreEntry>? entries;
  final String unit;
  final Duration duration;
  final HostMood? mood;
  final VoidCallback onDone;

  @override
  State<_HostScene> createState() => _HostSceneState();
}

class _HostSceneState extends State<_HostScene> with TickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  VideoPlayerController? _video;
  Timer? _safety;
  bool _videoReady = false;
  bool _finished = false;

  Duration get _effectiveDuration {
    if (!TurmoraMotion.reduced(context)) return widget.duration;
    // Cartão estático, ainda com tempo de ler (e de ver o placar).
    final cap = widget.entries == null
        ? const Duration(milliseconds: 2000)
        : const Duration(milliseconds: 3200);
    return widget.duration < cap ? widget.duration : cap;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start() {
    if (!mounted || _finished) return;
    final reduced = TurmoraMotion.reduced(context);
    final total = _effectiveDuration;
    _progress.duration = total;
    _progress.forward();
    if (!reduced) _loop.repeat();
    _safety = Timer(total, _finish);
    final asset = widget.videoAsset;
    if (asset != null && !reduced) {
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
            // Sem vídeo, capa/gradiente já estão de fundo.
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
    _loop.stop();
    _video?.pause();
    widget.onDone();
  }

  @override
  void dispose() {
    _safety?.cancel();
    _progress.dispose();
    _loop.dispose();
    _video?.removeListener(_onVideoTick);
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = hostFamilyStyle(widget.family);
    final accent = widget.accent ?? style.accent;
    final colors = widget.colors ?? style.background;
    final reduced = TurmoraMotion.reduced(context);
    final suspense = widget.moment == HostMoment.suspense;
    final celebration =
        widget.moment == HostMoment.celebracao ||
        widget.moment == HostMoment.fimDeJogo;
    final video = _video;
    return Semantics(
      liveRegion: true,
      label:
          '${widget.line.eyebrow}. ${widget.line.title}. '
          '${widget.line.body ?? ''}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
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
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: video.value.size.width,
                  height: video.value.size.height,
                  child: VideoPlayer(video),
                ),
              ),
            // Véu para o texto respirar sobre vídeo/capa.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: suspense ? 0.55 : 0.34),
                    Colors.black.withValues(alpha: suspense ? 0.42 : 0.18),
                    Colors.black.withValues(alpha: 0.78),
                  ],
                  stops: const [0, 0.45, 1],
                ),
              ),
            ),
            if (!suspense)
              Positioned.fill(
                child: CustomPaint(painter: _StageBeamsPainter(accent: accent)),
              ),
            if (celebration && !reduced)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _loop,
                  builder: (context, _) => CustomPaint(
                    painter: _ConfettiPainter(
                      progress: _loop.value,
                      colors: [accent, style.secondary, TurmoraColors.paper],
                    ),
                  ),
                ),
              ),
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  _MarqueeLights(
                    accent: accent,
                    secondary: style.secondary,
                    loop: _loop,
                    animated: !reduced && !suspense,
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(26, 12, 26, 12),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                TurmoraEntrance(
                                  index: 0,
                                  offsetY: 18,
                                  child: TuriAvatar(
                                    size: celebration ? 132 : 118,
                                    mood:
                                        widget.mood ??
                                        hostMoodForMoment(widget.moment),
                                    family: widget.family,
                                    accent: accent,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TurmoraEntrance(
                                  index: 1,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.34,
                                      ),
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: accent.withValues(alpha: 0.65),
                                      ),
                                    ),
                                    child: Text(
                                      widget.line.eyebrow,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: accent,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TurmoraEntrance(
                                  index: 2,
                                  offsetY: 16,
                                  child: Text(
                                    widget.line.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: TurmoraColors.paper,
                                      fontSize: 38,
                                      fontWeight: FontWeight.w900,
                                      height: 1.04,
                                      letterSpacing: -0.7,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black54,
                                          blurRadius: 18,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (widget.line.body != null) ...[
                                  const SizedBox(height: 10),
                                  TurmoraEntrance(
                                    index: 3,
                                    offsetY: 12,
                                    child: Text(
                                      widget.line.body!,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.9,
                                        ),
                                        fontSize: 15,
                                        height: 1.42,
                                        shadows: const [
                                          Shadow(
                                            color: Colors.black54,
                                            blurRadius: 12,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                                if (suspense) ...[
                                  const SizedBox(height: 22),
                                  _SuspenseDots(
                                    accent: accent,
                                    loop: _loop,
                                    animated: !reduced,
                                  ),
                                ],
                                if (widget.entries != null) ...[
                                  const SizedBox(height: 20),
                                  HostScoreboard(
                                    entries: widget.entries!,
                                    family: widget.family,
                                    accent: accent,
                                    unit: widget.unit,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(26, 4, 26, 22),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.34),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.55),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.touch_app_rounded,
                                size: 15,
                                color: TurmoraColors.paper,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'Toque para continuar',
                                style: TextStyle(
                                  color: TurmoraColors.paper,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!reduced) ...[
                          const SizedBox(height: 14),
                          SizedBox(
                            width: 132,
                            child: AnimatedBuilder(
                              animation: _progress,
                              builder: (context, _) => ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: _progress.value,
                                  minHeight: 4,
                                  color: accent,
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fileira de luzinhas de marquise perseguindo uma à outra.
class _MarqueeLights extends StatelessWidget {
  const _MarqueeLights({
    required this.accent,
    required this.secondary,
    required this.loop,
    required this.animated,
  });

  final Color accent;
  final Color secondary;
  final Animation<double> loop;
  final bool animated;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: loop,
      builder: (context, _) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 11; i++) ...[
            if (i > 0) const SizedBox(width: 13),
            _bulb(i),
          ],
        ],
      ),
    );
  }

  Widget _bulb(int index) {
    final phase = animated ? (loop.value * 2 + index * 0.5) % 1 : 0.0;
    final lit = !animated || phase < 0.5;
    final color = index.isEven ? accent : secondary;
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: lit ? 1 : 0.28),
        boxShadow: lit
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.75),
                  blurRadius: 9,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );
  }
}

/// Pontinhos do suspense, acendendo em sequência.
class _SuspenseDots extends StatelessWidget {
  const _SuspenseDots({
    required this.accent,
    required this.loop,
    required this.animated,
  });

  final Color accent;
  final Animation<double> loop;
  final bool animated;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: loop,
      builder: (context, _) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            _dot(i),
          ],
        ],
      ),
    );
  }

  Widget _dot(int index) {
    final step = animated ? (loop.value * 3).floor() % 3 : 2;
    final active = index <= step;
    return AnimatedContainer(
      duration: TurmoraMotion.micro,
      width: active ? 13 : 9,
      height: active ? 13 : 9,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: accent.withValues(alpha: active ? 1 : 0.3),
        boxShadow: active
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.7),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );
  }
}

/// Feixes de refletor cruzando o palco.
class _StageBeamsPainter extends CustomPainter {
  const _StageBeamsPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final beam = Paint()..color = accent.withValues(alpha: 0.07);
    for (final fromLeft in const [true, false]) {
      final origin = Offset(
        fromLeft ? size.width * 0.06 : size.width * 0.94,
        0,
      );
      final target = Offset(size.width * 0.5, size.height * 0.72);
      final spread = size.width * 0.16;
      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(target.dx - spread, target.dy)
        ..lineTo(target.dx + spread, target.dy)
        ..close();
      canvas.drawPath(path, beam);
    }
    // Brilho do chão do palco.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.74),
        width: size.width * 0.72,
        height: 46,
      ),
      Paint()..color = accent.withValues(alpha: 0.1),
    );
  }

  @override
  bool shouldRepaint(covariant _StageBeamsPainter old) => old.accent != accent;
}

/// Confete caindo na celebração (posições fixas por semente, para não
/// tremer a cada quadro).
class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress, required this.colors});

  final double progress;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(7);
    for (var i = 0; i < 64; i++) {
      final baseX = random.nextDouble();
      final speed = 0.55 + random.nextDouble() * 0.8;
      final offset = random.nextDouble();
      final pieceSize = 4 + random.nextDouble() * 5;
      final color = colors[i % colors.length];
      final y = ((offset + progress * speed) % 1) * (size.height + 30) - 15;
      final x =
          baseX * size.width +
          math.sin((progress * 2 + offset) * math.pi * 2) * 12;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((progress * 2 + offset) * math.pi);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: pieceSize,
            height: pieceSize * 0.55,
          ),
          const Radius.circular(1.5),
        ),
        Paint()..color = color.withValues(alpha: 0.9),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress || old.colors != colors;
}

/// Uma linha do placar de auditório.
class HostScoreEntry {
  const HostScoreEntry({
    required this.name,
    required this.score,
    this.delta,
    this.isMe = false,
    this.color,
  });

  final String name;
  final int score;

  /// Pontos ganhos (ou perdidos) na última rodada; vira selo "+100".
  final int? delta;
  final bool isMe;

  /// Cor do jogador/equipe; sem valor, gira pela paleta da casa.
  final Color? color;
}

/// Placar estilo programa de auditório: pódio dos três primeiros,
/// barras proporcionais, coroa para quem lidera e selo de pontos da
/// rodada. Reutilizável embutido em qualquer tela de resultado ou
/// dentro de [showHostCelebration].
class HostScoreboard extends StatelessWidget {
  const HostScoreboard({
    super.key,
    required this.entries,
    this.title,
    this.family = HostFamily.cartaz,
    this.accent,
    this.unit = 'pontos',
    this.showPodium = true,
    this.maxRows,
    this.seed = 0,
  });

  final List<HostScoreEntry> entries;

  /// Sem valor, usa a chamada de placar do roteiro da família.
  final String? title;
  final HostFamily family;
  final Color? accent;
  final String unit;
  final bool showPodium;

  /// Limita as linhas da lista (o pódio continua mostrando o topo).
  final int? maxRows;

  /// Gira a chamada do placar entre as variantes do roteiro.
  final int seed;

  static const _palette = <Color>[
    TurmoraColors.yellow,
    TurmoraColors.blue,
    TurmoraColors.coral,
    TurmoraColors.mint,
    Color(0xFFB7A6FF),
    Color(0xFFFF9F5A),
  ];

  Color _colorFor(HostScoreEntry entry, int index) =>
      entry.color ?? _palette[index % _palette.length];

  @override
  Widget build(BuildContext context) {
    final style = hostFamilyStyle(family);
    final accentColor = accent ?? style.accent;
    final sorted = [...entries]..sort((a, b) => b.score.compareTo(a.score));
    final line = HostLines.forMoment(
      HostMoment.placar,
      family: family,
      seed: seed,
    );
    final maxScore = sorted.isEmpty ? 0 : sorted.first.score;
    final rows = maxRows == null ? sorted : sorted.take(maxRows!).toList();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: TurmoraColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accentColor.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              TuriAvatar(
                size: 40,
                mood: HostMood.announce,
                family: family,
                accent: accentColor,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.eyebrow,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title ?? line.title,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (sorted.isEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Ainda sem pontos por aqui. A primeira rodada promete!',
              style: TextStyle(color: TurmoraColors.muted, fontSize: 12.5),
            ),
          ] else ...[
            if (showPodium && sorted.length >= 3) ...[
              const SizedBox(height: 16),
              _podium(sorted, accentColor),
              const SizedBox(height: 14),
            ] else
              const SizedBox(height: 12),
            for (var i = 0; i < rows.length; i++)
              _row(context, rows[i], i, maxScore, accentColor),
          ],
        ],
      ),
    );
  }

  Widget _podium(List<HostScoreEntry> sorted, Color accentColor) {
    // Ordem visual do pódio: 2º, 1º, 3º.
    final order = [1, 0, 2];
    final heights = [52.0, 74.0, 40.0];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var slot = 0; slot < 3; slot++) ...[
          if (slot > 0) const SizedBox(width: 9),
          Expanded(
            child: _podiumPlace(
              sorted[order[slot]],
              order[slot],
              heights[slot],
              accentColor,
            ),
          ),
        ],
      ],
    );
  }

  Widget _podiumPlace(
    HostScoreEntry entry,
    int rank,
    double height,
    Color accentColor,
  ) {
    final color = _colorFor(entry, rank);
    final leader = rank == 0;
    final initial = entry.name.trim().isEmpty
        ? '?'
        : entry.name.trim()[0].toUpperCase();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leader)
          Icon(Icons.emoji_events_rounded, size: 21, color: accentColor)
        else
          const SizedBox(height: 21),
        const SizedBox(height: 5),
        Container(
          width: leader ? 50 : 42,
          height: leader ? 50 : 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.2),
            border: Border.all(color: color, width: leader ? 2.4 : 1.6),
          ),
          child: Text(
            initial,
            style: TextStyle(
              color: color,
              fontSize: leader ? 20 : 17,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          entry.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          '${entry.score} $unit',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          height: height,
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: 7),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: leader ? 0.42 : 0.26),
                color.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border: Border.all(color: color.withValues(alpha: 0.55)),
          ),
          child: Text(
            '${rank + 1}º',
            style: TextStyle(
              color: TurmoraColors.paper,
              fontSize: leader ? 19 : 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    HostScoreEntry entry,
    int rank,
    int maxScore,
    Color accentColor,
  ) {
    final color = _colorFor(entry, rank);
    final fraction = maxScore > 0
        ? (entry.score / maxScore).clamp(0.0, 1.0).toDouble()
        : 0.0;
    final reduced = TurmoraMotion.reduced(context);
    return TurmoraEntrance(
      index: rank,
      offsetY: 12,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: entry.isMe
              ? accentColor.withValues(alpha: 0.13)
              : Colors.white.withValues(alpha: 0.045),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: entry.isMe
                ? accentColor.withValues(alpha: 0.65)
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: rank == 0
                  ? Icon(
                      Icons.emoji_events_rounded,
                      size: 19,
                      color: accentColor,
                    )
                  : Text(
                      '${rank + 1}º',
                      style: const TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.isMe ? '${entry.name} (você)' : entry.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: TurmoraColors.paper,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (entry.delta != null && entry.delta != 0) ...[
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (entry.delta! > 0
                                        ? TurmoraColors.mint
                                        : TurmoraColors.coral)
                                    .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            entry.delta! > 0
                                ? '+${entry.delta}'
                                : '${entry.delta}',
                            style: TextStyle(
                              color: entry.delta! > 0
                                  ? TurmoraColors.mint
                                  : TurmoraColors.coral,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 9),
                      TurmoraAnimatedNumber(
                        value: entry.score,
                        style: TextStyle(
                          color: color,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: fraction),
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 650),
                      curve: TurmoraMotion.curve,
                      builder: (context, value, _) => LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        color: color,
                        backgroundColor: Colors.white.withValues(alpha: 0.09),
                      ),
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
}
