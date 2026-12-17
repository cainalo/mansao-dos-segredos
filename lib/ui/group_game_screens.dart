// ignore_for_file: prefer_interpolation_to_compose_strings
/// Telas dos novos jogos de grupo e desenho.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../multiplayer/drawing_games_adapter.dart';
import 'brand.dart';

Map<String, Object?> _creativeMap(Object? value) {
  if (value is! Map) return {};
  return value.map((key, item) => MapEntry(key.toString(), item));
}

List<Map<String, Object?>> _creativeMaps(Object? value) {
  if (value is! List) return [];
  return value.whereType<Map>().map(_creativeMap).toList();
}

List<String> _creativeStrings(Object? value) =>
    value is List ? value.whereType<String>().toList() : [];

DrawingStrokes _creativeStrokes(Object? value) {
  if (value is! List) return [];
  final result = <Map<String, Object?>>[];
  for (final rawStroke in value) {
    final rawPoints = rawStroke is Map ? rawStroke['points'] : rawStroke;
    if (rawPoints is! List) continue;
    final points = <List<double>>[];
    for (final point in rawPoints) {
      if (point is List &&
          point.length >= 2 &&
          point[0] is num &&
          point[1] is num) {
        points.add([
          (point[0] as num).toDouble(),
          (point[1] as num).toDouble(),
        ]);
      }
    }
    if (points.isNotEmpty) {
      final rawColor = rawStroke is Map ? rawStroke['color'] : null;
      final rawWidth = rawStroke is Map ? rawStroke['width'] : null;
      result.add({
        'points': points,
        'color': rawColor is int ? rawColor : 0xFF292147,
        'width': rawWidth is num ? rawWidth.toDouble() : 4.2,
      });
    }
  }
  return result;
}

class _CreativeHero extends StatelessWidget {
  const _CreativeHero({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.icon,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF34245D), Color(0xFF17142F)],
      ),
      borderRadius: BorderRadius.circular(25),
      border: Border.all(color: accent.withValues(alpha: 0.48)),
      boxShadow: [
        BoxShadow(
          color: accent.withValues(alpha: 0.08),
          blurRadius: 22,
          offset: const Offset(0, 9),
        ),
      ],
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: TextStyle(
                  color: accent,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 62,
          height: 66,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Icon(icon, color: accent, size: 31),
        ),
      ],
    ),
  );
}

class _CreativePanel extends StatelessWidget {
  const _CreativePanel({
    super.key,
    required this.child,
    this.accent = TurmoraColors.border,
  });

  final Widget child;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: const Color(0xFF292147),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: accent.withValues(alpha: 0.68)),
    ),
    child: child,
  );
}

class _CreativeAction extends StatelessWidget {
  const _CreativeAction({
    required this.label,
    required this.onTap,
    required this.accent,
    this.icon = Icons.arrow_forward_rounded,
  });

  final String label;
  final VoidCallback? onTap;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onTap == null ? 0.45 : 1,
    child: Material(
      color: accent,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: SizedBox(
          height: 54,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: TurmoraColors.ink, size: 20),
              const SizedBox(width: 9),
              Text(
                label,
                style: const TextStyle(
                  color: TurmoraColors.ink,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CreativeWaiting extends StatelessWidget {
  const _CreativeWaiting({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => _CreativePanel(
    accent: TurmoraColors.blue,
    child: Row(
      children: [
        const Icon(
          Icons.hourglass_top_rounded,
          color: TurmoraColors.yellow,
          size: 25,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _RoundMeter extends StatelessWidget {
  const _RoundMeter({
    required this.round,
    required this.total,
    required this.accent,
  });

  final int round;
  final int total;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0
        ? 0.0
        : (round / total).clamp(0.0, 1.0).toDouble();
    return Row(
      children: [
        Text(
          'RODADA $round / $total',
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              color: accent,
            ),
          ),
        ),
      ],
    );
  }
}

class _TeamScoreStrip extends StatelessWidget {
  const _TeamScoreStrip({required this.sun, required this.moon});

  final int sun;
  final int moon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _TeamScore(
          name: 'EQUIPE SOL',
          score: sun,
          color: TurmoraColors.yellow,
        ),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: _TeamScore(
          name: 'EQUIPE LUA',
          score: moon,
          color: const Color(0xFF9F9BFF),
        ),
      ),
    ],
  );
}

class _TeamScore extends StatelessWidget {
  const _TeamScore({
    required this.name,
    required this.score,
    required this.color,
  });

  final String name;
  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Column(
      children: [
        Text(
          name,
          style: TextStyle(
            color: color,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          score.toString(),
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}

/// Quiz em Equipe em clima de programa de auditório: placar Sol × Lua,
/// contagem regressiva dourada, valor da pergunta caindo a cada erro da
/// equipe e revelação com as alternativas marcadas.
class QuizEmEquipeView extends StatelessWidget {
  const QuizEmEquipeView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  int _int(String key, [int fallback = 0]) {
    final value = view[key];
    return value is num ? value.toInt() : fallback;
  }

  @override
  Widget build(BuildContext context) {
    final phase = view['phase'] as String? ?? 'answering';
    final options = _creativeStrings(view['options']);
    final canAnswer = view['canAnswer'] == true;
    final revealed = phase == 'reveal' || phase == 'finished';
    final finished = phase == 'finished';
    final round = _int('round', 1);
    final totalRounds = _int('totalRounds', 8);
    final secondsLeft = _int('secondsLeft');
    final questionSeconds = _int('questionSeconds', 20);
    final correctAnswer = _int('correctAnswer', -1);
    final myAnswer = _int('myAnswer', -1);
    final myTeamValue = view['myTeamValue'] is num
        ? (view['myTeamValue'] as num).toInt()
        : null;
    final teamScored =
        view['scoredTeams'] is List &&
        (view['scoredTeams'] as List).contains(view['teamIndex']);
    final winners = _creativeStrings(view['winners']);
    final answers = _creativeMaps(view['answers']);
    final sunMembers = _creativeStrings(view['sunMembers']);
    final moonMembers = _creativeStrings(view['moonMembers']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CreativeHero(
          eyebrow: 'DUAS EQUIPES · VALENDO PONTOS',
          title: 'Quiz em Equipe',
          subtitle:
              'O primeiro acerto marca para a equipe. Marcar antes da rival '
              'vale +25, mas cada erro da equipe tira 25 do valor da pergunta.',
          accent: TurmoraColors.yellow,
          icon: Icons.emoji_events_rounded,
        ),
        const SizedBox(height: 14),
        _RoundMeter(
          round: round,
          total: totalRounds,
          accent: TurmoraColors.yellow,
        ),
        const SizedBox(height: 13),
        _TeamScoreStrip(sun: _int('sunScore'), moon: _int('moonScore')),
        if (sunMembers.isNotEmpty || moonMembers.isNotEmpty) ...[
          const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  sunMembers.join(' · '),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 9,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  moonMembers.join(' · '),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 9,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 13),
        if (phase == 'answering') ...[
          _QuizCountdown(
            secondsLeft: secondsLeft,
            totalSeconds: questionSeconds,
          ),
          const SizedBox(height: 13),
        ],
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.08),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: _CreativePanel(
            key: ValueKey<String>('quiz-equipe-$round-$phase'),
            accent: TurmoraColors.yellow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        ((view['team'] as String? ?? 'SUA EQUIPE'))
                            .toUpperCase(),
                        style: const TextStyle(
                          color: TurmoraColors.yellow,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    Text(
                      (view['category'] as String? ?? '').toUpperCase(),
                      style: const TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  view['prompt'] as String? ?? '',
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    height: 1.18,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    _QuizChip(
                      icon: Icons.stars_rounded,
                      label: 'Vale ${_int('basePoints', 100)} pts',
                    ),
                    if (myTeamValue != null)
                      _QuizChip(
                        icon: Icons.bolt_rounded,
                        label: 'Sua equipe leva $myTeamValue se acertar agora',
                      ),
                    if (_int('myTeamWrongCount') > 0)
                      _QuizChip(
                        icon: Icons.trending_down_rounded,
                        label:
                            '${_int('myTeamWrongCount')} erro(s) da sua equipe',
                      ),
                    _QuizChip(
                      icon: Icons.person_rounded,
                      label: 'Você: ${_int('personalScore')} pts',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (var index = 0; index < options.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _QuizOption(
              letter: String.fromCharCode(65 + index),
              label: options[index],
              enabled: canAnswer,
              mine: index == myAnswer,
              correct: revealed && index == correctAnswer,
              wrong: revealed && index == myAnswer && index != correctAnswer,
              onTap: canAnswer
                  ? () => onAction({'kind': 'responder', 'choice': index})
                  : null,
            ),
          ),
        if (phase == 'answering' && !canAnswer) ...[
          _CreativeWaiting(
            title: teamScored ? 'Sua equipe já marcou!' : 'Resposta registrada',
            message: teamScored
                ? 'Agora é torcer: a equipe rival ainda pode marcar nesta pergunta.'
                : 'Aguarde as outras respostas. A correção aparece quando o tempo acabar ou todos responderem.',
          ),
          const SizedBox(height: 10),
        ],
        if (phase == 'answering' && view['canForceReveal'] == true) ...[
          _CreativeAction(
            label: 'Encerrar pergunta e revelar',
            accent: TurmoraColors.yellow,
            icon: Icons.visibility_rounded,
            onTap: () => onAction({'kind': 'encerrar_pergunta'}),
          ),
          const SizedBox(height: 10),
        ],
        if (revealed) ...[
          _CreativePanel(
            accent: TurmoraColors.mint,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  finished ? 'RESULTADO FINAL' : 'RESPOSTA CERTA',
                  style: const TextStyle(
                    color: TurmoraColors.mint,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  correctAnswer >= 0 && correctAnswer < options.length
                      ? options[correctAnswer]
                      : '',
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  view['explanation'] as String? ?? '',
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    _QuizChip(
                      icon: Icons.wb_sunny_rounded,
                      label: 'Sol +${_int('sunRoundPoints')}',
                    ),
                    _QuizChip(
                      icon: Icons.nightlight_round,
                      label: 'Lua +${_int('moonRoundPoints')}',
                    ),
                    if (view['scorerName'] is String)
                      _QuizChip(
                        icon: Icons.bolt_rounded,
                        label: 'Marcou primeiro: ${view['scorerName']}',
                      ),
                  ],
                ),
                if (answers.isNotEmpty) ...[
                  const SizedBox(height: 11),
                  for (final answer in answers)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        children: [
                          Icon(
                            answer['correct'] == true
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            size: 15,
                            color: answer['correct'] == true
                                ? TurmoraColors.mint
                                : TurmoraColors.coral,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              '${answer['name'] ?? ''} · ${answer['team'] ?? ''}',
                              style: const TextStyle(
                                color: TurmoraColors.paper,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 13),
          if (finished) ...[
            _CreativePanel(
              accent: TurmoraColors.yellow,
              child: Column(
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    color: TurmoraColors.yellow,
                    size: 40,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    winners.isEmpty
                        ? 'Fim do quiz'
                        : winners.length > 1
                        ? 'Empate!'
                        : winners.first,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    winners.length > 1
                        ? '${winners.join(' e ')} terminaram com o mesmo placar.'
                        : 'Venceu o Quiz em Equipe.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 13),
          ],
          if (view['canContinue'] == true || view['canPlayAgain'] == true)
            _CreativeAction(
              label: finished
                  ? 'Jogar de novo'
                  : round >= totalRounds
                  ? 'Ver resultado final'
                  : 'Próxima pergunta',
              accent: TurmoraColors.yellow,
              icon: finished
                  ? Icons.replay_rounded
                  : Icons.arrow_forward_rounded,
              onTap: () =>
                  onAction({'kind': finished ? 'jogar_de_novo' : 'continuar'}),
            )
          else
            _CreativeWaiting(
              title: finished ? 'Fim do quiz' : 'Correção na tela',
              message: finished
                  ? 'Aguarde o anfitrião começar outra partida.'
                  : 'Aguarde o anfitrião liberar a próxima pergunta.',
            ),
        ],
      ],
    );
  }
}

/// Barra de contagem regressiva dourada que avermelha nos últimos segundos.
class _QuizCountdown extends StatelessWidget {
  const _QuizCountdown({required this.secondsLeft, required this.totalSeconds});

  final int secondsLeft;
  final int totalSeconds;

  @override
  Widget build(BuildContext context) {
    final fraction = totalSeconds <= 0
        ? 0.0
        : (secondsLeft / totalSeconds).clamp(0.0, 1.0).toDouble();
    final urgent = secondsLeft <= 5;
    final color = urgent ? TurmoraColors.coral : TurmoraColors.yellow;
    return Row(
      children: [
        Icon(Icons.timer_rounded, color: color, size: 19),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: fraction, end: fraction),
              duration: const Duration(milliseconds: 450),
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                color: color,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        TweenAnimationBuilder<double>(
          key: ValueKey<int>(secondsLeft),
          tween: Tween<double>(begin: urgent ? 1.35 : 1.12, end: 1),
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Text(
            '$secondsLeft s',
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuizChip extends StatelessWidget {
  const _QuizChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: TurmoraColors.yellow.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: TurmoraColors.yellow.withValues(alpha: 0.35)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: TurmoraColors.yellow),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 9,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _QuizOption extends StatelessWidget {
  const _QuizOption({
    required this.letter,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.mine = false,
    this.correct = false,
    this.wrong = false,
  });

  final String letter;
  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  final bool mine;
  final bool correct;
  final bool wrong;

  @override
  Widget build(BuildContext context) {
    final accent = correct
        ? TurmoraColors.mint
        : wrong
        ? TurmoraColors.coral
        : TurmoraColors.yellow;
    final dimmed = !enabled && !correct && !mine;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: correct ? 0.96 : 1, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Opacity(
        opacity: dimmed ? 0.55 : 1,
        child: Material(
          color: correct
              ? TurmoraColors.mint.withValues(alpha: 0.16)
              : wrong
              ? TurmoraColors.coral.withValues(alpha: 0.14)
              : const Color(0xFF30264F),
          borderRadius: BorderRadius.circular(17),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(17),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: accent.withValues(
                    alpha: correct || wrong || mine ? 0.9 : 0.25,
                  ),
                  width: correct || wrong || mine ? 1.6 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 31,
                    height: 31,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      letter,
                      style: const TextStyle(
                        color: TurmoraColors.ink,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (correct)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: TurmoraColors.mint,
                    )
                  else if (wrong)
                    const Icon(Icons.cancel_rounded, color: TurmoraColors.coral)
                  else if (mine)
                    const Icon(
                      Icons.how_to_vote_rounded,
                      color: TurmoraColors.yellow,
                    )
                  else if (enabled)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: TurmoraColors.yellow,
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

// ---------------------------------------------------------------------------
// Jogos Relâmpago (Mímica e Desenho): componentes próprios das duas frentes.
// Mímica = palco de teatro (cortina, holofote, letreiro de lâmpadas).
// Desenho = caderno de esboços em aquarela (papel creme, espiral, manchas).
// ---------------------------------------------------------------------------

/// Relógio da fase de palpites, igual nos dois jogos Relâmpago.
class _RelampagoCountdown extends StatelessWidget {
  const _RelampagoCountdown({
    required this.seconds,
    required this.total,
    required this.accent,
  });

  final int seconds;
  final int total;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final urgent = seconds <= 10;
    final color = urgent ? TurmoraColors.coral : accent;
    final fraction = total <= 0
        ? 0.0
        : (seconds / total).clamp(0.0, 1.0).toDouble();
    return Row(
      children: [
        AnimatedScale(
          scale: urgent && seconds.isEven ? 1.16 : 1,
          duration: const Duration(milliseconds: 240),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: color.withValues(alpha: 0.65)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer_rounded, size: 14, color: color),
                const SizedBox(width: 5),
                Text(
                  '${seconds}s',
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'acerto rápido vale 3',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Linha curta de regras/pontuação, para ninguém precisar adivinhar a regra.
class _RelampagoRules extends StatelessWidget {
  const _RelampagoRules(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: const TextStyle(
      color: TurmoraColors.muted,
      fontSize: 10.5,
      height: 1.45,
    ),
  );
}

/// Palpites já enviados por esta pessoa + retorno quente/frio.
class _RelampagoGuessChips extends StatelessWidget {
  const _RelampagoGuessChips({
    required this.guesses,
    required this.feedback,
    required this.accent,
  });

  final List<String> guesses;
  final String? feedback;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (guesses.isEmpty) return const SizedBox.shrink();
    final near = feedback == 'perto';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final guess in guesses)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: accent.withValues(alpha: 0.4)),
                ),
                child: Text(
                  guess,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        if (feedback != null) ...[
          const SizedBox(height: 7),
          Text(
            near
                ? 'Quase! Você está perto — ajuste a palavra ou a escrita.'
                : 'Ainda não… mude de ideia no próximo palpite.',
            style: TextStyle(
              color: near ? TurmoraColors.yellow : TurmoraColors.muted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ],
    );
  }
}

/// Placar ordenado; no fim vira pódio com vencedor ou empate declarado.
class _RelampagoScoreboard extends StatelessWidget {
  const _RelampagoScoreboard({
    required this.scores,
    required this.finished,
    required this.accent,
  });

  final List<Map<String, Object?>> scores;
  final bool finished;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final sorted = List<Map<String, Object?>>.from(scores)
      ..sort(
        (a, b) => (b['score'] as int? ?? 0).compareTo(a['score'] as int? ?? 0),
      );
    final topScore = sorted.isEmpty ? 0 : sorted.first['score'] as int? ?? 0;
    final leaders = sorted
        .where((e) => (e['score'] as int? ?? 0) == topScore)
        .toList();
    return _CreativePanel(
      accent: finished ? accent : TurmoraColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            finished ? 'PÓDIO FINAL' : 'PLACAR',
            style: TextStyle(
              color: accent,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          if (finished && sorted.isNotEmpty) ...[
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.85, end: 1),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Text(
                leaders.length == 1
                    ? '${leaders.first['name']} venceu com $topScore pontos!'
                    : 'Empate no topo: ${leaders.map((e) => e['name']).join(', ')} com $topScore pontos!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  height: 1.3,
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          for (var i = 0; i < sorted.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: finished && i == 0
                          ? TurmoraColors.yellow
                          : Colors.white.withValues(alpha: 0.09),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: finished && i == 0
                            ? TurmoraColors.ink
                            : TurmoraColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      sorted[i]['name'] as String? ?? 'Jogador',
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${sorted[i]['score'] ?? 0}',
                    style: TextStyle(
                      color: accent,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Botões da revelação: continuar (todos confirmam), avanço do anfitrião
/// quando alguém caiu/desconectou, e jogar de novo no fim.
class _RelampagoContinueBar extends StatelessWidget {
  const _RelampagoContinueBar({
    required this.view,
    required this.accent,
    required this.nextLabel,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final Color accent;
  final String nextLabel;
  final void Function(Map<String, Object?>) onAction;

  @override
  Widget build(BuildContext context) {
    final phase = view['phase'] as String? ?? '';
    final isHost = view['isHost'] == true;
    if (phase == 'finished') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CreativeAction(
            label: 'Jogar novamente',
            accent: accent,
            icon: Icons.replay_rounded,
            onTap: isHost ? () => onAction({'kind': 'jogar_de_novo'}) : null,
          ),
          if (!isHost) ...[
            const SizedBox(height: 7),
            const _RelampagoRules(
              'O anfitrião pode começar outra partida com a mesma turma.',
            ),
          ],
        ],
      );
    }
    final continued = view['continuedCount'] as int? ?? 0;
    final total = view['playerCount'] as int? ?? 0;
    final canContinue = view['canContinue'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CreativeAction(
          label: canContinue ? nextLabel : 'Aguardando a turma…',
          accent: accent,
          icon: Icons.arrow_forward_rounded,
          onTap: canContinue ? () => onAction({'kind': 'continuar'}) : null,
        ),
        const SizedBox(height: 7),
        _RelampagoRules(
          '$continued de $total pessoas prontas para a próxima rodada.',
        ),
        if (isHost && continued < total) ...[
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () => onAction({'kind': 'forcar_continuar'}),
            icon: const Icon(Icons.skip_next_rounded, size: 16),
            label: const Text('Avançar sem esperar (anfitrião)'),
            style: TextButton.styleFrom(foregroundColor: TurmoraColors.muted),
          ),
        ],
      ],
    );
  }
}

/// Botão discreto de encerrar a rodada sem pontos (ator/desenhista ou
/// anfitrião), para a partida nunca travar numa carta impossível.
class _RelampagoGiveUpButton extends StatelessWidget {
  const _RelampagoGiveUpButton({required this.onAction});

  final void Function(Map<String, Object?>) onAction;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => onAction({'kind': 'desistir'}),
    icon: const Icon(Icons.flag_rounded, size: 15),
    label: const Text('Encerrar rodada sem pontos'),
    style: TextButton.styleFrom(foregroundColor: TurmoraColors.muted),
  );
}

// --- Palco de teatro (Mímica) ---

/// Letreiro do palco: cortina vermelha, lâmpadas douradas em perseguição.
class _StageHero extends StatefulWidget {
  const _StageHero();

  @override
  State<_StageHero> createState() => _StageHeroState();
}

class _StageHeroState extends State<_StageHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bulbs = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _bulbs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(19, 15, 19, 17),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF5E1220), Color(0xFF380A16)],
      ),
      borderRadius: BorderRadius.circular(25),
      border: Border.all(
        color: const Color(0xFFE8B34B).withValues(alpha: 0.55),
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x55000000),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      children: [
        AnimatedBuilder(
          animation: _bulbs,
          builder: (context, _) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 11; i++)
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (i + (_bulbs.value * 2).floor()).isEven
                        ? const Color(0xFFFFD66B)
                        : const Color(0xFF8A5A1E),
                    boxShadow: [
                      if ((i + (_bulbs.value * 2).floor()).isEven)
                        const BoxShadow(
                          color: Color(0xAAFFD66B),
                          blurRadius: 7,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'IMPROVISO · GESTOS · RISADAS',
          style: TextStyle(
            color: Color(0xFFFFD66B),
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Mímica Relâmpago',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFFFFF3D6),
            fontSize: 27,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Uma pessoa interpreta sem falar. O grupo descobre pelo celular.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFFE8C9C9), fontSize: 11, height: 1.4),
        ),
      ],
    ),
  );
}

/// Boca de cena: cortinas que abrem quando a mímica começa, holofote
/// sobre o conteúdo e piso de madeira do palco.
class _StageFrame extends StatelessWidget {
  const _StageFrame({required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF241126), Color(0xFF3A1E14)],
      ),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFE8B34B).withValues(alpha: 0.4)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _SpotlightPainter())),
        Padding(
          padding: const EdgeInsets.fromLTRB(34, 20, 34, 20),
          child: child,
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeInOutCubic,
            width: open ? 24 : 46,
            child: CustomPaint(
              painter: _CurtainPainter(flip: false),
              size: Size.infinite,
            ),
          ),
        ),
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeInOutCubic,
            width: open ? 24 : 46,
            child: CustomPaint(
              painter: _CurtainPainter(flip: true),
              size: Size.infinite,
            ),
          ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 15,
          child: CustomPaint(painter: _ValancePainter()),
        ),
      ],
    ),
  );
}

class _CurtainPainter extends CustomPainter {
  const _CurtainPainter({required this.flip});

  final bool flip;

  @override
  void paint(Canvas canvas, Size size) {
    const folds = 5;
    final foldWidth = size.width / folds;
    for (var i = 0; i < folds; i++) {
      final light = i.isEven;
      final paint = Paint()
        ..color = light ? const Color(0xFF8E1B30) : const Color(0xFF5E1220);
      final x = flip ? size.width - (i + 1) * foldWidth : i * foldWidth;
      canvas.drawRect(Rect.fromLTWH(x, 0, foldWidth + 1, size.height), paint);
    }
    final edge = Paint()
      ..color = const Color(0xFFE8B34B).withValues(alpha: 0.75);
    final edgeX = flip ? 0.0 : size.width - 2.5;
    canvas.drawRect(Rect.fromLTWH(edgeX, 0, 2.5, size.height), edge);
  }

  @override
  bool shouldRepaint(covariant _CurtainPainter oldDelegate) =>
      oldDelegate.flip != flip;
}

class _ValancePainter extends CustomPainter {
  const _ValancePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF7A1628);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.45), paint);
    const scallops = 9;
    final scallopWidth = size.width / scallops;
    for (var i = 0; i < scallops; i++) {
      canvas.drawCircle(
        Offset(scallopWidth * (i + 0.5), size.height * 0.45),
        scallopWidth * 0.52,
        paint,
      );
    }
    final trim = Paint()
      ..color = const Color(0xFFE8B34B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (var i = 0; i < scallops; i++) {
      canvas.drawArc(
        Rect.fromCircle(
          center: Offset(scallopWidth * (i + 0.5), size.height * 0.45),
          radius: scallopWidth * 0.52,
        ),
        0,
        3.14159,
        false,
        trim,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ValancePainter oldDelegate) => false;
}

class _SpotlightPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cone = Path()
      ..moveTo(size.width * 0.42, 0)
      ..lineTo(size.width * 0.58, 0)
      ..lineTo(size.width * 0.86, size.height)
      ..lineTo(size.width * 0.14, size.height)
      ..close();
    canvas.drawPath(
      cone,
      Paint()..color = const Color(0xFFFFE9A8).withValues(alpha: 0.13),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.94),
        width: size.width * 0.72,
        height: 26,
      ),
      Paint()..color = const Color(0xFFFFE9A8).withValues(alpha: 0.16),
    );
    // Tábuas do piso do palco.
    final plank = Paint()
      ..color = Colors.black.withValues(alpha: 0.22)
      ..strokeWidth = 1;
    for (var i = 1; i < 6; i++) {
      final y = size.height * (0.82 + i * 0.03);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), plank);
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) => false;
}

// --- Caderno de esboços em aquarela (Desenho) ---

/// Capa do caderno: papel creme, manchas de aquarela e fita adesiva.
class _SketchHero extends StatelessWidget {
  const _SketchHero();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(19, 17, 19, 17),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF6E3),
      borderRadius: BorderRadius.circular(25),
      border: Border.all(color: const Color(0xFF83B6FF).withValues(alpha: 0.6)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x44000000),
          blurRadius: 16,
          offset: Offset(0, 8),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _WatercolorPainter())),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Transform.rotate(
              angle: -0.03,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE29A).withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: const Text(
                  'DESENHE · ADIVINHE · PONTUE',
                  style: TextStyle(
                    color: Color(0xFF6B5410),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Desenho Relâmpago',
              style: TextStyle(
                color: Color(0xFF2B2A4A),
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Uma palavra secreta vira desenho no caderno. O grupo tenta acertar em 60 segundos.',
              style: TextStyle(
                color: Color(0xFF5A5878),
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Página do caderno com espiral à esquerda e margem vermelha.
class _SketchbookFrame extends StatelessWidget {
  const _SketchbookFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: const Color(0xFFFFFBF0),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFD8CDB4)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x33000000),
          blurRadius: 12,
          offset: Offset(0, 6),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: _WatercolorPainter(faint: true)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(30, 14, 14, 14),
          child: child,
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 22,
          child: CustomPaint(painter: _SpiralPainter()),
        ),
      ],
    ),
  );
}

class _SpiralPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final margin = Paint()
      ..color = const Color(0xFFE88A8A).withValues(alpha: 0.65)
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(size.width - 1, 0),
      Offset(size.width - 1, size.height),
      margin,
    );
    final ring = Paint()
      ..color = const Color(0xFF8A87A8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final hole = Paint()..color = const Color(0xFFE9E0C8);
    const spacing = 34.0;
    for (var y = spacing * 0.7; y < size.height; y += spacing) {
      canvas.drawCircle(Offset(11, y), 4.2, hole);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(11, y), radius: 6.4),
        2.4,
        4.4,
        false,
        ring,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpiralPainter oldDelegate) => false;
}

class _WatercolorPainter extends CustomPainter {
  const _WatercolorPainter({this.faint = false});

  final bool faint;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = faint ? 0.10 : 0.20;
    final blobs = <(Offset, double, Color)>[
      (
        Offset(size.width * 0.88, size.height * 0.12),
        52,
        const Color(0xFF83B6FF),
      ),
      (
        Offset(size.width * 0.97, size.height * 0.42),
        34,
        const Color(0xFFB79CFF),
      ),
      (
        Offset(size.width * 0.06, size.height * 0.92),
        44,
        const Color(0xFFFFB3C7),
      ),
      (
        Offset(size.width * 0.72, size.height * 0.96),
        30,
        const Color(0xFF9ADBC0),
      ),
    ];
    for (final (center, radius, color) in blobs) {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = color.withValues(alpha: alpha),
      );
      canvas.drawCircle(
        center.translate(radius * 0.35, radius * 0.2),
        radius * 0.62,
        Paint()..color = color.withValues(alpha: alpha * 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WatercolorPainter oldDelegate) =>
      oldDelegate.faint != faint;
}

class MimicaRelampagoView extends StatefulWidget {
  const MimicaRelampagoView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<MimicaRelampagoView> createState() => _MimicaRelampagoViewState();
}

class _MimicaRelampagoViewState extends State<MimicaRelampagoView> {
  static const _accent = Color(0xFFFFD66B);
  final _guessController = TextEditingController();

  @override
  void didUpdateWidget(covariant MimicaRelampagoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.view['round'] != widget.view['round'] ||
        oldWidget.view['phase'] != widget.view['phase']) {
      _guessController.clear();
    }
  }

  @override
  void dispose() {
    _guessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final phase = view['phase'] as String? ?? 'acting';
    final isActor = view['isActor'] == true;
    final reveal = phase == 'reveal' || phase == 'finished';
    final attempts = view['attemptsPerPlayer'] as int? ?? 2;
    final myAttempts = view['myAttempts'] as int? ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StageHero(),
        const SizedBox(height: 14),
        _RoundMeter(
          round: view['round'] as int? ?? 1,
          total: view['totalRounds'] as int? ?? 2,
          accent: _accent,
        ),
        const SizedBox(height: 12),
        _StageFrame(
          open: phase != 'acting',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isActor ? 'É VOCÊ NO PALCO' : 'NO PALCO AGORA',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _accent,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                view['actorName'] as String? ?? 'Jogador',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFFFF3D6),
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Categoria: ${view['category'] ?? ''} · ${view['level'] ?? ''}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFE8C9C9),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 480),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(scale: animation, child: child),
                ),
                child: KeyedSubtree(
                  key: ValueKey('$phase-${view['round']}'),
                  child: _stageContent(phase, isActor, reveal),
                ),
              ),
            ],
          ),
        ),
        if (phase == 'guessing') ...[
          const SizedBox(height: 12),
          _RelampagoCountdown(
            seconds: view['secondsLeft'] as int? ?? 60,
            total: view['guessingSeconds'] as int? ?? 60,
            accent: _accent,
          ),
        ],
        if (phase == 'guessing' && !isActor) ...[
          const SizedBox(height: 12),
          if (view['canGuess'] == true) ...[
            Text(
              'Seus palpites: $myAttempts de $attempts usados',
              style: const TextStyle(
                color: _accent,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _guessController,
              maxLength: 60,
              textInputAction: TextInputAction.send,
              decoration: const InputDecoration(
                hintText: 'O que a pessoa está imitando?',
                counterText: '',
              ),
              onSubmitted: (_) => _sendGuess(),
            ),
            const SizedBox(height: 9),
            _CreativeAction(
              label: 'Enviar palpite',
              accent: _accent,
              icon: Icons.send_rounded,
              onTap: _sendGuess,
            ),
          ] else
            const _CreativeWaiting(
              title: 'Suas tentativas acabaram',
              message: 'Torça (em silêncio!) enquanto o resto da turma tenta.',
            ),
          const SizedBox(height: 10),
          _RelampagoGuessChips(
            guesses: _creativeStrings(view['myGuesses']),
            feedback: view['myLastFeedback'] as String?,
            accent: _accent,
          ),
        ],
        if (phase == 'acting' && isActor) ...[
          const SizedBox(height: 13),
          _CreativeAction(
            label: 'Abrir a cortina e começar',
            accent: _accent,
            icon: Icons.play_arrow_rounded,
            onTap: () => widget.onAction({'kind': 'iniciar_mimica'}),
          ),
          if (view['canSwap'] == true)
            TextButton.icon(
              onPressed: () => widget.onAction({'kind': 'trocar_carta'}),
              icon: const Icon(Icons.swap_horiz_rounded, size: 16),
              label: const Text('Trocar esta carta (1 vez por rodada)'),
              style: TextButton.styleFrom(foregroundColor: TurmoraColors.muted),
            ),
        ],
        if (phase == 'acting' && !isActor) ...[
          const SizedBox(height: 13),
          const _CreativeWaiting(
            title: 'A cortina ainda está fechada',
            message: 'O ator está lendo a palavra secreta. Quando a cortina abrir, valem 60 segundos de palpites.',
          ),
        ],
        if (phase == 'guessing' && isActor) ...[
          const SizedBox(height: 13),
          const _CreativeWaiting(
            title: 'A plateia está adivinhando',
            message: 'Continue interpretando! Você ganha 2 pontos se alguém descobrir.',
          ),
        ],
        if (view['canGiveUp'] == true)
          _RelampagoGiveUpButton(onAction: widget.onAction),
        const SizedBox(height: 13),
        _RelampagoScoreboard(
          scores: _creativeMaps(view['scores']),
          finished: phase == 'finished',
          accent: _accent,
        ),
        const SizedBox(height: 10),
        _RelampagoRules(
          '60 segundos de palpites · acerto nos primeiros 20s vale 3, depois vale 2 · '
          'o ator ganha 2 se o grupo acertar · $attempts palpites por pessoa · '
          'se ninguém acertar, ninguém pontua.',
        ),
        if (reveal) ...[
          const SizedBox(height: 13),
          _RelampagoContinueBar(
            view: view,
            accent: _accent,
            nextLabel: 'Próxima mímica',
            onAction: widget.onAction,
          ),
        ],
      ],
    );
  }

  Widget _stageContent(String phase, bool isActor, bool reveal) {
    final view = widget.view;
    if (isActor && phase == 'acting') {
      return Column(
        children: [
          const SizedBox(height: 14),
          const Text(
            'SUA PALAVRA SECRETA',
            style: TextStyle(
              color: _accent,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            view['word'] as String? ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.w900,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'Dica de palco: ${view['tip'] ?? ''}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFE8C9C9),
              fontSize: 11.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Sem falar, escrever ou mostrar a palavra.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFFC9A8B8),
              fontSize: 10.5,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );
    }
    if (reveal) {
      final winner = view['winnerName'] as String?;
      final message = winner != null
          ? '$winner descobriu e fez ${view['winnerPoints']} pontos · o ator fez ${view['actorPoints']}.'
          : view['timedOut'] == true
          ? 'O tempo acabou e ninguém descobriu. Ninguém pontuou nesta rodada.'
          : view['gaveUp'] == true
          ? 'A rodada foi encerrada sem pontos.'
          : 'Ninguém acertou desta vez. Ninguém pontuou nesta rodada.';
      return Column(
        children: [
          const SizedBox(height: 14),
          const Text(
            'A RESPOSTA ERA',
            style: TextStyle(
              color: _accent,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            view['word'] as String? ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFE8C9C9),
              fontSize: 11.5,
              height: 1.45,
            ),
          ),
          for (final guess in _creativeMaps(view['allGuesses']))
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '${guess['name']}: ${guess['text']}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFC9A8B8),
                  fontSize: 10.5,
                ),
              ),
            ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        phase == 'guessing'
            ? (isActor
                  ? 'Valendo! Mime sem parar até alguém acertar.'
                  : 'Observe os gestos e mande seu palpite.')
            : 'Preparando a cena…',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Color(0xFFE8C9C9),
          fontSize: 12,
          height: 1.45,
        ),
      ),
    );
  }

  void _sendGuess() {
    final guess = _guessController.text.trim();
    if (guess.isEmpty) return;
    widget.onAction({'kind': 'chute', 'text': guess});
    _guessController.clear();
  }
}

/// Stop da Turma em papel pautado: folha creme com linhas e margem
/// vermelha, tinta azul, letra carimbada e pontos carimbados na
/// revelação (+10 única, +5 repetida, 0 fora da letra).
class StopDaTurmaView extends StatefulWidget {
  const StopDaTurmaView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<StopDaTurmaView> createState() => _StopDaTurmaViewState();
}

class _StopDaTurmaViewState extends State<StopDaTurmaView>
    with SingleTickerProviderStateMixin {
  static const _paper = Color(0xFFFFF6E0);
  static const _ink = Color(0xFF24306E);
  static const _stampRed = Color(0xFFC62F3B);
  static const _stampGreen = Color(0xFF1E7A4F);
  static const _stampBlue = Color(0xFF2456A6);

  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _answers = {};
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..repeat(reverse: true);
  Timer? _draftTimer;
  int? _lastRound;

  List<String> get _categories {
    final fromView = _creativeStrings(widget.view['categories']);
    return fromView.isEmpty
        ? const ['Nome', 'Cidade', 'Animal', 'Comida', 'Objeto']
        : fromView;
  }

  String get _letter => widget.view['letter'] as String? ?? 'A';

  @override
  void initState() {
    super.initState();
    _lastRound = widget.view['round'] as int? ?? 1;
    _loadAnswers();
  }

  @override
  void didUpdateWidget(covariant StopDaTurmaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Pulso do STOP só enquanto a folha está aberta.
    if (widget.view['phase'] == 'writing') {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
    }
    final round = widget.view['round'] as int? ?? 1;
    // Nova rodada (ou reconexão com outra folha): recarrega o rascunho
    // guardado no anfitrião em vez de mostrar campos vazios.
    if (_lastRound != round) {
      _lastRound = round;
      _loadAnswers();
    }
  }

  void _loadAnswers() {
    final incoming = _creativeMap(widget.view['myAnswers']);
    _answers.clear();
    for (final category in _categories) {
      final value = incoming[category] as String? ?? '';
      _answers[category] = value;
      _controllerFor(category).text = value;
    }
  }

  TextEditingController _controllerFor(String category) =>
      _controllers.putIfAbsent(category, TextEditingController.new);

  @override
  void dispose() {
    _draftTimer?.cancel();
    _pulse.dispose();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  static String _normalise(String value) {
    const accents = {
      'á': 'a',
      'à': 'a',
      'ã': 'a',
      'â': 'a',
      'ä': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'í': 'i',
      'ì': 'i',
      'î': 'i',
      'ï': 'i',
      'ó': 'o',
      'ò': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'ú': 'u',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ç': 'c',
      'ñ': 'n',
    };
    final buffer = StringBuffer();
    for (final char in value.toLowerCase().split('')) {
      final plain = accents[char] ?? char;
      if (RegExp(r'[a-z0-9]').hasMatch(plain)) buffer.write(plain);
    }
    return buffer.toString();
  }

  bool _valid(String value) {
    final normalised = _normalise(value);
    return normalised.length >= 2 &&
        normalised.startsWith(_letter.toLowerCase());
  }

  bool get _allValid =>
      _categories.every((category) => _valid(_answers[category] ?? ''));

  void _onChanged(String category, String value) {
    setState(() => _answers[category] = value);
    // Rascunho com respiro: não inunda a rede a cada tecla, mas chega
    // ao anfitrião antes de qualquer STOP plausível.
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 250), () {
      widget.onAction({
        'kind': 'rascunho',
        'answers': {for (final item in _categories) item: _answers[item] ?? ''},
      });
    });
  }

  void _stop() {
    _draftTimer?.cancel();
    widget.onAction({
      'kind': 'parar',
      'answers': {for (final item in _categories) item: _answers[item] ?? ''},
    });
  }

  @override
  Widget build(BuildContext context) {
    final phase = widget.view['phase'] as String? ?? 'writing';
    final reveal = phase == 'reveal' || phase == 'finished';
    final round = widget.view['round'] as int? ?? 1;
    final isHost = widget.view['isHost'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CreativeHero(
          eyebrow: 'PAPEL · TINTA · VELOCIDADE',
          title: 'Stop da Turma',
          subtitle: 'Uma letra carimbada, cinco categorias na folha e uma corrida para gritar STOP.',
          accent: Color(0xFFFFC83D),
          icon: Icons.abc_rounded,
        ),
        const SizedBox(height: 14),
        _RoundMeter(
          round: round,
          total: widget.view['totalRounds'] as int? ?? 5,
          accent: const Color(0xFFFFC83D),
        ),
        const SizedBox(height: 13),
        _paperSheet(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'A LETRA DA RODADA',
                          style: TextStyle(
                            color: _stampRed,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          phase == 'writing'
                              ? '${widget.view['readyCount'] ?? 0} de ${widget.view['playerCount'] ?? 0} já completaram a folha'
                              : 'Resposta única +${widget.view['uniquePoints'] ?? 10} · repetida +${widget.view['repeatedPoints'] ?? 5}',
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _letterStamp(round),
                ],
              ),
              const SizedBox(height: 8),
              if (phase == 'writing') ..._writingFields(),
              if (reveal) ..._revealSheets(phase),
            ],
          ),
        ),
        const SizedBox(height: 13),
        if (phase == 'writing') ...[
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) => Transform.scale(
              scale: _allValid ? 1 + _pulse.value * 0.03 : 1,
              child: child,
            ),
            child: _stampButton(
              label: 'STOP!',
              color: _stampRed,
              onTap: _allValid ? _stop : null,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            _allValid
                ? 'Folha completa! Grite STOP e congele a turma.'
                : 'Preencha as cinco categorias começando com a letra $_letter para liberar o STOP.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TurmoraColors.muted,
              fontSize: 10,
              height: 1.4,
            ),
          ),
          if (isHost) ...[
            const SizedBox(height: 8),
            _hostLink(
              'Encerrar a rodada agora (vale o rascunho de cada um)',
              () => widget.onAction({'kind': 'encerrar'}),
            ),
          ],
        ],
        if (phase == 'reveal') ...[
          _stampButton(
            label: widget.view['canContinue'] == true
                ? 'Próxima letra'
                : 'Aguardando a turma (${widget.view['continuedCount'] ?? 0}/${widget.view['playerCount'] ?? 0})',
            color: _stampBlue,
            onTap: widget.view['canContinue'] == true
                ? () => widget.onAction({'kind': 'continuar'})
                : null,
          ),
          if (isHost) ...[
            const SizedBox(height: 8),
            _hostLink(
              'Avançar sem esperar quem desconectou',
              () => widget.onAction({'kind': 'avancar'}),
            ),
          ],
        ],
        if (phase == 'finished')
          _stampButton(
            label: isHost ? 'Jogar novamente' : 'Aguardando o anfitrião',
            color: _stampGreen,
            onTap: isHost
                ? () => widget.onAction({'kind': 'jogar_de_novo'})
                : null,
          ),
      ],
    );
  }

  /// Folha de caderno: creme, linhas azuis claras e margem vermelha.
  Widget _paperSheet({required Widget child}) => Container(
    decoration: BoxDecoration(
      color: _paper,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x33000000),
          blurRadius: 16,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: CustomPaint(
        painter: const _RuledPaperPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(34, 16, 16, 18),
          child: child,
        ),
      ),
    ),
  );

  /// Letra como carimbo redondo, batido com elástico a cada rodada.
  Widget _letterStamp(int round) => TweenAnimationBuilder<double>(
    key: ValueKey('letra-$round-$_letter'),
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 650),
    curve: Curves.elasticOut,
    builder: (context, value, child) => Transform.rotate(
      angle: -0.14 + (1 - value) * 0.5,
      child: Transform.scale(scale: 0.4 + value * 0.6, child: child),
    ),
    child: Container(
      width: 74,
      height: 74,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _stampRed, width: 3),
      ),
      child: Container(
        width: 62,
        height: 62,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: _stampRed.withValues(alpha: 0.55),
            width: 1.4,
          ),
        ),
        child: Text(
          _letter,
          style: const TextStyle(
            color: _stampRed,
            fontSize: 34,
            height: 1,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    ),
  );

  List<Widget> _writingFields() => [
    for (final category in _categories)
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox(
              width: 104,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  category.toUpperCase(),
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
            Expanded(
              child: TextField(
                controller: _controllerFor(category),
                maxLength: 30,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  counterText: '',
                  hintText: '$_letter…',
                  hintStyle: TextStyle(
                    color: _ink.withValues(alpha: 0.3),
                    fontSize: 15,
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: _ink.withValues(alpha: 0.35)),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: _stampRed, width: 2),
                  ),
                ),
                onChanged: (value) => _onChanged(category, value),
              ),
            ),
            SizedBox(
              width: 26,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: _valid(_answers[category] ?? '')
                      ? const Icon(
                          Icons.check_circle_rounded,
                          key: ValueKey('ok'),
                          color: _stampGreen,
                          size: 19,
                        )
                      : const SizedBox(key: ValueKey('vazio'), width: 19),
                ),
              ),
            ),
          ],
        ),
      ),
  ];

  List<Widget> _revealSheets(String phase) {
    final submissions = _creativeMaps(widget.view['submissions']);
    final scores = _creativeMaps(widget.view['scores'])
      ..sort(
        (a, b) => (b['score'] as int? ?? 0).compareTo(a['score'] as int? ?? 0),
      );
    final winners = _creativeStrings(widget.view['winners']);
    return [
      Text(
        widget.view['stopperName'] == null
            ? 'RODADA ENCERRADA PELO ANFITRIÃO'
            : 'STOP DE ${widget.view['stopperName']}!',
        style: const TextStyle(
          color: _stampRed,
          fontSize: 12,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
        ),
      ),
      if (phase == 'finished' && winners.isNotEmpty) ...[
        const SizedBox(height: 10),
        Transform.rotate(
          angle: -0.03,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              border: Border.all(color: _stampGreen, width: 2.4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              winners.length == 1
                  ? 'VITÓRIA DE ${winners.first.toUpperCase()}'
                  : 'EMPATE: ${winners.join(' · ').toUpperCase()}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _stampGreen,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
      ],
      const SizedBox(height: 10),
      for (var index = 0; index < submissions.length; index++)
        TweenAnimationBuilder<double>(
          key: ValueKey('folha-$index-${widget.view['round']}'),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 420 + index * 140),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => Opacity(
            opacity: value.clamp(0, 1),
            child: Transform.translate(
              offset: Offset(0, (1 - value) * 14),
              child: child,
            ),
          ),
          child: _playerSheet(submissions[index]),
        ),
      const Divider(color: Color(0x3324306E), height: 22),
      const Text(
        'PLACAR DA TURMA',
        style: TextStyle(
          color: _ink,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
        ),
      ),
      const SizedBox(height: 4),
      for (var index = 0; index < scores.length; index++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '${index + 1}º',
                  style: const TextStyle(
                    color: _stampRed,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  scores[index]['name'] as String? ?? 'Jogador',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${scores[index]['score'] ?? 0}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
    ];
  }

  Widget _playerSheet(Map<String, Object?> player) {
    final answers = _creativeMap(player['answers']);
    final points = _creativeMap(player['points']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (player['name'] as String? ?? 'Jogador').toUpperCase(),
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              if (player['isStopper'] == true) _pointsStamp('STOP!', _stampRed),
              const SizedBox(width: 6),
              Text(
                '+${player['roundScore'] ?? 0} na rodada',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          for (final category in _categories)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.5),
              child: Row(
                children: [
                  SizedBox(
                    width: 104,
                    child: Text(
                      category.toUpperCase(),
                      style: TextStyle(
                        color: _ink.withValues(alpha: 0.55),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      (answers[category] as String?)?.isNotEmpty == true
                          ? answers[category] as String
                          : '—',
                      style: TextStyle(
                        color: (points[category] as int? ?? 0) == 0
                            ? _ink.withValues(alpha: 0.4)
                            : _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        decoration:
                            (points[category] as int? ?? 0) == 0 &&
                                (answers[category] as String?)?.isNotEmpty ==
                                    true
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                  _pointsStamp(
                    '+${points[category] ?? 0}',
                    switch (points[category] as int? ?? 0) {
                      >= 10 => _stampGreen,
                      > 0 => _stampBlue,
                      _ => _stampRed,
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _pointsStamp(String label, Color color) => Transform.rotate(
    angle: -0.08,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.8),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
        ),
      ),
    ),
  );

  Widget _stampButton({
    required String label,
    required Color color,
    required VoidCallback? onTap,
  }) => Opacity(
    opacity: onTap == null ? 0.4 : 1,
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 56,
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                color: _paper,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _hostLink(String label, VoidCallback onTap) => Center(
    child: TextButton(
      onPressed: onTap,
      child: Text(
        label,
        style: const TextStyle(
          color: TurmoraColors.muted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.underline,
        ),
      ),
    ),
  );
}

/// Linhas de caderno e margem vermelha da folha do Stop.
class _RuledPaperPainter extends CustomPainter {
  const _RuledPaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0xFFB9C8E8).withValues(alpha: 0.55)
      ..strokeWidth = 1;
    for (var y = 30.0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    final margin = Paint()
      ..color = const Color(0xFFE58A92).withValues(alpha: 0.8)
      ..strokeWidth = 1.6;
    canvas.drawLine(const Offset(24, 0), Offset(24, size.height), margin);
  }

  @override
  bool shouldRepaint(covariant _RuledPaperPainter oldDelegate) => false;
}

class DesenhoRelampagoView extends StatefulWidget {
  const DesenhoRelampagoView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<DesenhoRelampagoView> createState() => _DesenhoRelampagoViewState();
}

class _DesenhoRelampagoViewState extends State<DesenhoRelampagoView> {
  static const _accent = Color(0xFF83B6FF);
  final _guessController = TextEditingController();

  @override
  void didUpdateWidget(covariant DesenhoRelampagoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.view['round'] != widget.view['round'] ||
        oldWidget.view['phase'] != widget.view['phase']) {
      _guessController.clear();
    }
  }

  @override
  void dispose() {
    _guessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final phase = view['phase'] as String? ?? 'drawing';
    final isDrawer = view['isDrawer'] == true;
    final reveal = phase == 'reveal' || phase == 'finished';
    final strokes = _creativeStrokes(view['strokes']);
    final attempts = view['attemptsPerPlayer'] as int? ?? 3;
    final myAttempts = view['myAttempts'] as int? ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SketchHero(),
        const SizedBox(height: 14),
        _RoundMeter(
          round: view['round'] as int? ?? 1,
          total: view['totalRounds'] as int? ?? 2,
          accent: _accent,
        ),
        const SizedBox(height: 12),
        _SketchbookFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isDrawer
                    ? 'É A SUA VEZ DE DESENHAR'
                    : 'DESENHISTA · ${view['drawerName'] ?? 'Jogador'}',
                style: const TextStyle(
                  color: Color(0xFF4A7FB5),
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Categoria: ${view['category'] ?? ''} · ${view['level'] ?? ''}',
                style: const TextStyle(
                  color: Color(0xFF5A5878),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (isDrawer && phase == 'drawing') ...[
                const SizedBox(height: 10),
                Transform.rotate(
                  angle: -0.015,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE29A).withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SUA PALAVRA SECRETA',
                          style: TextStyle(
                            color: Color(0xFF6B5410),
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          view['word'] as String? ?? '',
                          style: const TextStyle(
                            color: Color(0xFF2B2A4A),
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'Dica da prancheta: ${view['tip'] ?? ''} Sem escrever letras ou números.',
                  style: const TextStyle(
                    color: Color(0xFF5A5878),
                    fontSize: 11,
                    height: 1.45,
                  ),
                ),
              ],
              if (!isDrawer && phase == 'drawing') ...[
                const SizedBox(height: 8),
                const Text(
                  'O desenhista está com o lápis na mão. A palavra continua secreta — prepare os palpites!',
                  style: TextStyle(
                    color: Color(0xFF5A5878),
                    fontSize: 11.5,
                    height: 1.45,
                  ),
                ),
              ],
              if (phase == 'guessing' || reveal) ...[
                const SizedBox(height: 10),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.04),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey('sketch-$phase-${view['round']}'),
                    child: _DrawingPreview(strokes: strokes, height: 245),
                  ),
                ),
              ],
              if (reveal) ...[
                const SizedBox(height: 11),
                Transform.rotate(
                  angle: -0.02,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDFF2E4),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'A palavra era: ${view['word'] ?? ''}',
                          style: const TextStyle(
                            color: Color(0xFF24513A),
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          view['winnerName'] != null
                              ? '${view['winnerName']} descobriu e fez ${view['winnerPoints']} pontos · o desenhista fez ${view['drawerPoints']}.'
                              : view['timedOut'] == true
                              ? 'O tempo acabou e ninguém descobriu. Ninguém pontuou nesta rodada.'
                              : view['gaveUp'] == true
                              ? 'A rodada foi encerrada sem pontos.'
                              : 'Ninguém acertou desta vez. Ninguém pontuou nesta rodada.',
                          style: const TextStyle(
                            color: Color(0xFF3E6B52),
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                for (final guess in _creativeMaps(view['allGuesses']))
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      '${guess['name']}: ${guess['text']}',
                      style: const TextStyle(
                        color: Color(0xFF5A5878),
                        fontSize: 10.5,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (phase == 'drawing' && isDrawer) ...[
          const SizedBox(height: 12),
          _SketchbookFrame(
            child: _DrawingEditor(
              key: ValueKey('draw-${view['round']}-${view['word']}'),
              onSubmit: (strokes) => widget.onAction({
                'kind': 'enviar_desenho',
                'strokes': strokes,
              }),
              submitLabel: 'Enviar desenho',
              accent: _accent,
            ),
          ),
          if (view['canSwap'] == true)
            TextButton.icon(
              onPressed: () => widget.onAction({'kind': 'trocar_carta'}),
              icon: const Icon(Icons.swap_horiz_rounded, size: 16),
              label: const Text('Trocar esta palavra (1 vez por rodada)'),
              style: TextButton.styleFrom(foregroundColor: TurmoraColors.muted),
            ),
        ],
        if (phase == 'drawing' && !isDrawer) ...[
          const SizedBox(height: 12),
          const _CreativeWaiting(
            title: 'Aguarde o desenho',
            message: 'Quando a ilustração for enviada, ela aparece aqui e começam 60 segundos de palpites.',
          ),
        ],
        if (phase == 'guessing') ...[
          const SizedBox(height: 12),
          _RelampagoCountdown(
            seconds: view['secondsLeft'] as int? ?? 60,
            total: view['guessingSeconds'] as int? ?? 60,
            accent: _accent,
          ),
        ],
        if (phase == 'guessing' && !isDrawer) ...[
          const SizedBox(height: 12),
          if (view['canGuess'] == true) ...[
            Text(
              'Seus palpites: $myAttempts de $attempts usados',
              style: const TextStyle(
                color: _accent,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _guessController,
              maxLength: 60,
              textInputAction: TextInputAction.send,
              decoration: const InputDecoration(
                hintText: 'O que foi desenhado?',
                counterText: '',
              ),
              onSubmitted: (_) => _sendGuess(),
            ),
            const SizedBox(height: 9),
            _CreativeAction(
              label: 'Enviar palpite',
              accent: _accent,
              icon: Icons.send_rounded,
              onTap: _sendGuess,
            ),
          ] else
            const _CreativeWaiting(
              title: 'Suas tentativas acabaram',
              message: 'Observe o desenho com calma enquanto o resto da turma tenta.',
            ),
          const SizedBox(height: 10),
          _RelampagoGuessChips(
            guesses: _creativeStrings(view['myGuesses']),
            feedback: view['myLastFeedback'] as String?,
            accent: _accent,
          ),
        ],
        if (phase == 'guessing' && isDrawer) ...[
          const SizedBox(height: 12),
          const _CreativeWaiting(
            title: 'O grupo está tentando',
            message: 'Você ganha 2 pontos se alguém descobrir o desenho.',
          ),
        ],
        if (view['canGiveUp'] == true)
          _RelampagoGiveUpButton(onAction: widget.onAction),
        const SizedBox(height: 13),
        _RelampagoScoreboard(
          scores: _creativeMaps(view['scores']),
          finished: phase == 'finished',
          accent: _accent,
        ),
        const SizedBox(height: 10),
        _RelampagoRules(
          'Depois do envio são 60 segundos de palpites · acerto nos primeiros 20s vale 3, depois vale 2 · '
          'o desenhista ganha 2 se o grupo acertar · $attempts palpites por pessoa · '
          'se ninguém acertar, ninguém pontua.',
        ),
        if (reveal) ...[
          const SizedBox(height: 13),
          _RelampagoContinueBar(
            view: view,
            accent: _accent,
            nextLabel: 'Próximo desenho',
            onAction: widget.onAction,
          ),
        ],
      ],
    );
  }

  void _sendGuess() {
    final guess = _guessController.text.trim();
    if (guess.isEmpty) return;
    widget.onAction({'kind': 'chute', 'text': guess});
    _guessController.clear();
  }
}

class TelefoneDesenhadoView extends StatefulWidget {
  const TelefoneDesenhadoView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<TelefoneDesenhadoView> createState() => _TelefoneDesenhadoViewState();
}

class _TelefoneDesenhadoViewState extends State<TelefoneDesenhadoView> {
  final _textController = TextEditingController();
  int? _lastRound;
  int _selectedChain = 0;

  @override
  void didUpdateWidget(covariant TelefoneDesenhadoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final round = widget.view['round'] as int? ?? 1;
    if (_lastRound != round) {
      _lastRound = round;
      _textController.clear();
    }
    // Nova partida depois do álbum: volta para a primeira cadeia.
    if (oldWidget.view['phase'] == 'finished' &&
        widget.view['phase'] != 'finished') {
      _selectedChain = 0;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = widget.view['phase'] as String? ?? 'write';
    final submitted = widget.view['submitted'] == true;
    final previous = _creativeMap(widget.view['previousStep']);
    final chains = _creativeMaps(widget.view['chains']);
    final suggestions = _creativeStrings(widget.view['suggestions']);
    final waitingFor = _creativeStrings(widget.view['waitingFor']);
    final submittedCount = widget.view['submittedCount'] as int? ?? 0;
    final totalPlayers = widget.view['totalPlayers'] as int? ?? 0;
    const accent = Color(0xFFD6A4FF);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CreativeHero(
          eyebrow: 'TELEFONE SEM FIO · CRIATIVIDADE',
          title: 'Telefone Desenhado',
          subtitle: 'Cada pessoa abre uma cadeia. A frase vira desenho, o desenho vira interpretação — e todo mundo joga ao mesmo tempo.',
          accent: Color(0xFFD6A4FF),
          icon: Icons.auto_awesome_rounded,
        ),
        const SizedBox(height: 14),
        _RoundMeter(
          round: widget.view['round'] as int? ?? 1,
          total: widget.view['maxRounds'] as int? ?? 5,
          accent: accent,
        ),
        if (phase == 'finished') ...[
          const SizedBox(height: 13),
          _CreativePanel(
            accent: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'O ÁLBUM DAS CADEIAS',
                  style: TextStyle(
                    color: Color(0xFFD6A4FF),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Escolha uma cadeia e veja como a frase original se transformou.',
                  style: TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (var index = 0; index < chains.length; index++)
                      Material(
                        color: index == _selectedChain
                            ? accent
                            : const Color(0xFF3A2C63),
                        borderRadius: BorderRadius.circular(99),
                        child: InkWell(
                          onTap: () => setState(() => _selectedChain = index),
                          borderRadius: BorderRadius.circular(99),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 8,
                            ),
                            child: Text(
                              'Cadeia de ' +
                                  (chains[index]['owner']?.toString() ??
                                      'jogador'),
                              style: TextStyle(
                                color: index == _selectedChain
                                    ? TurmoraColors.ink
                                    : TurmoraColors.paper,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (chains.isNotEmpty)
                  _buildChain(
                    chains[_selectedChain.clamp(0, chains.length - 1)],
                  ),
                const SizedBox(height: 4),
                _CreativeAction(
                  label: widget.view['isHost'] == true
                      ? 'Jogar novamente'
                      : 'Aguardando o anfitrião',
                  accent: accent,
                  icon: Icons.replay_rounded,
                  onTap: widget.view['isHost'] == true
                      ? () => widget.onAction({'kind': 'jogar_de_novo'})
                      : null,
                ),
              ],
            ),
          ),
        ] else if (submitted) ...[
          const SizedBox(height: 13),
          _CreativeWaiting(
            title: 'Você já enviou! $submittedCount de $totalPlayers prontos',
            message: waitingFor.isEmpty
                ? 'Virando a página para a próxima rodada...'
                : 'Faltam: ' + waitingFor.join(', ') + '. Quando todo mundo enviar, as cadeias giram ao mesmo tempo.',
          ),
        ] else ...[
          const SizedBox(height: 13),
          _CreativePanel(
            accent: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  phase == 'write'
                      ? 'ABRA A SUA CADEIA'
                      : phase == 'draw'
                      ? 'DESENHE O QUE LEU'
                      : 'O QUE VOCÊ ESTÁ VENDO?',
                  style: const TextStyle(
                    color: Color(0xFFD6A4FF),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  phase == 'write'
                      ? 'Escreva uma frase com ação e personagem. Ela vai passar de celular em celular até ficar irreconhecível.'
                      : phase == 'draw'
                      ? 'Desenhe a frase sem escrever palavras: a próxima pessoa só verá o desenho.'
                      : 'Interprete o desenho com uma frase nova, do jeito que você entendeu.',
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
                if (phase == 'draw') ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: TurmoraColors.paper,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      previous['text'] as String? ?? '',
                      style: const TextStyle(
                        color: TurmoraColors.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
                if (phase == 'guess') ...[
                  const SizedBox(height: 10),
                  _DrawingPreview(
                    strokes: _creativeStrokes(previous['strokes']),
                    height: 235,
                  ),
                ],
                if (phase == 'write' || phase == 'guess') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _textController,
                    maxLength: 110,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: phase == 'write'
                          ? 'Ex.: Um pato astronauta perdeu o ônibus.'
                          : 'Descreva o que esse desenho parece mostrar.',
                      counterText: '',
                    ),
                  ),
                  if (phase == 'write' && suggestions.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'SEM IDEIA? TOQUE NUMA SUGESTÃO',
                      style: TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 7),
                    for (final suggestion in suggestions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Material(
                          color: const Color(0xFF3A2C63),
                          borderRadius: BorderRadius.circular(13),
                          child: InkWell(
                            onTap: () => setState(() {
                              _textController.text = suggestion;
                              _textController.selection =
                                  TextSelection.collapsed(
                                    offset: suggestion.length,
                                  );
                            }),
                            borderRadius: BorderRadius.circular(13),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.lightbulb_outline_rounded,
                                    color: Color(0xFFD6A4FF),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      suggestion,
                                      style: const TextStyle(
                                        color: TurmoraColors.paper,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 9),
                  _CreativeAction(
                    label: phase == 'write'
                        ? 'Enviar frase'
                        : 'Enviar interpretação',
                    accent: accent,
                    onTap: _sendText,
                  ),
                ],
              ],
            ),
          ),
          if (phase == 'draw') ...[
            const SizedBox(height: 12),
            _DrawingEditor(
              key: ValueKey('telephone-${widget.view['round']}'),
              onSubmit: (strokes) =>
                  widget.onAction({'kind': 'desenhar', 'strokes': strokes}),
              submitLabel: 'Passar desenho adiante',
              accent: accent,
            ),
          ],
          if (totalPlayers > 0) ...[
            const SizedBox(height: 12),
            Text(
              '$submittedCount de $totalPlayers já enviaram nesta rodada.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: TurmoraColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildChain(Map<String, Object?> chain) {
    final steps = _creativeMaps(chain['steps']);
    return Column(
      key: ValueKey('cadeia-${chain['owner']}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < steps.length; index++)
          TweenAnimationBuilder<double>(
            key: ValueKey('passo-${chain['owner']}-$index'),
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 420 + index * 160),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 16 * (1 - value)),
                child: child,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${index + 1}. ${steps[index]['author'] ?? 'Jogador'}' +
                      (index == 0
                          ? ' escreveu'
                          : steps[index]['type'] == 'drawing'
                          ? ' desenhou'
                          : ' interpretou'),
                  style: const TextStyle(
                    color: TurmoraColors.yellow,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                if (steps[index]['type'] == 'drawing')
                  _DrawingPreview(
                    strokes: _creativeStrokes(steps[index]['strokes']),
                    height: 185,
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: TurmoraColors.paper,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      steps[index]['text'] as String? ?? '',
                      style: TextStyle(
                        color: TurmoraColors.ink,
                        fontSize: index == 0 || index == steps.length - 1
                            ? 16
                            : 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                if (index < steps.length - 1) ...[
                  const SizedBox(height: 6),
                  const Icon(
                    Icons.arrow_downward_rounded,
                    color: Color(0xFFD6A4FF),
                    size: 18,
                  ),
                  const SizedBox(height: 6),
                ] else
                  const SizedBox(height: 12),
              ],
            ),
          ),
      ],
    );
  }

  void _sendText() {
    final text = _textController.text.trim();
    if (text.length < 3) return;
    final phase = widget.view['phase'];
    widget.onAction({
      'kind': phase == 'write' ? 'escrever' : 'descrever',
      'text': text,
    });
    _textController.clear();
  }
}

class _DrawingEditor extends StatefulWidget {
  const _DrawingEditor({
    super.key,
    required this.onSubmit,
    required this.submitLabel,
    required this.accent,
  });

  final ValueChanged<DrawingStrokes> onSubmit;
  final String submitLabel;
  final Color accent;

  @override
  State<_DrawingEditor> createState() => _DrawingEditorState();
}

class _DrawingEditorState extends State<_DrawingEditor> {
  static const _palette = [
    0xFF292147,
    0xFFE64A73,
    0xFFFF8B45,
    0xFF2F9C78,
    0xFF3685D6,
    0xFF8A55C7,
    0xFF252525,
    0xFFFFF8EB,
  ];

  final DrawingStrokes _strokes = [];
  int _currentColor = _palette.first;
  double _brushWidth = 4.2;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        height: 255,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8EB),
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: widget.accent, width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x44000000),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (details) {
                if (_strokes.length >= 40) return;
                setState(() {
                  _strokes.add({
                    'points': <List<double>>[
                      _normalPoint(details.localPosition, size),
                    ],
                    'color': _currentColor,
                    'width': _brushWidth,
                  });
                });
              },
              onPanUpdate: (details) {
                if (_strokes.isEmpty) return;
                final current = _strokes.last;
                final points = current['points'] as List<List<double>>;
                final pointCount = _strokes.fold<int>(
                  0,
                  (total, stroke) =>
                      total + ((stroke['points'] as List?)?.length ?? 0),
                );
                if (points.length >= 80 || pointCount >= 700) return;
                setState(
                  () => points.add(_normalPoint(details.localPosition, size)),
                );
              },
              child: CustomPaint(
                size: size,
                painter: _StrokePainter(strokes: _cloneStrokes(_strokes)),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          const Text(
            'TINTA',
            style: TextStyle(
              color: TurmoraColors.muted,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final colorValue in _palette)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => setState(() => _currentColor = colorValue),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Color(colorValue),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _currentColor == colorValue
                                  ? TurmoraColors.yellow
                                  : Colors.white38,
                              width: _currentColor == colorValue ? 3 : 1,
                            ),
                          ),
                          child: _currentColor == colorValue
                              ? Icon(
                                  Icons.check,
                                  size: 14,
                                  color: colorValue == 0xFFFFF8EB
                                      ? TurmoraColors.ink
                                      : Colors.white,
                                )
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 7),
      Row(
        children: [
          const Text(
            'PINCEL',
            style: TextStyle(
              color: TurmoraColors.muted,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          Expanded(
            child: Slider(
              value: _brushWidth,
              min: 2,
              max: 12,
              divisions: 5,
              label: _brushWidth.toStringAsFixed(0),
              activeColor: widget.accent,
              inactiveColor: TurmoraColors.border,
              onChanged: (value) => setState(() => _brushWidth = value),
            ),
          ),
          Text(
            _brushWidth.toStringAsFixed(0),
            style: const TextStyle(
              color: TurmoraColors.paper,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
      const SizedBox(height: 5),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _strokes.isEmpty
                  ? null
                  : () => setState(_strokes.removeLast),
              icon: const Icon(Icons.undo_rounded, size: 17),
              label: const Text('Desfazer traço'),
              style: OutlinedButton.styleFrom(
                foregroundColor: TurmoraColors.paper,
                side: const BorderSide(color: TurmoraColors.border),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Apagar desenho',
            onPressed: _strokes.isEmpty ? null : () => setState(_strokes.clear),
            icon: const Icon(Icons.delete_outline_rounded),
            color: TurmoraColors.coral,
          ),
          const SizedBox(width: 4),
          FilledButton.icon(
            onPressed: _strokes.isEmpty
                ? null
                : () => widget.onSubmit(_cloneStrokes(_strokes)),
            icon: const Icon(Icons.send_rounded, size: 17),
            label: Text(
              widget.submitLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: widget.accent,
              foregroundColor: TurmoraColors.ink,
              textStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

List<double> _normalPoint(Offset point, Size size) => [
  (point.dx / size.width).clamp(0.0, 1.0).toDouble(),
  (point.dy / size.height).clamp(0.0, 1.0).toDouble(),
];

DrawingStrokes _cloneStrokes(DrawingStrokes source) => [
  for (final stroke in source)
    {
      'points': [
        for (final point
            in (stroke['points'] as List? ?? const []).whereType<List>())
          List<double>.from(point.map((value) => (value as num).toDouble())),
      ],
      'color': stroke['color'] as int? ?? 0xFF292147,
      'width': stroke['width'] as double? ?? 4.2,
    },
];

class _DrawingPreview extends StatelessWidget {
  const _DrawingPreview({required this.strokes, this.height = 220});

  final DrawingStrokes strokes;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8EB),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF9A83C5), width: 1.5),
    ),
    clipBehavior: Clip.antiAlias,
    child: CustomPaint(
      size: Size.infinite,
      painter: _StrokePainter(strokes: strokes),
    ),
  );
}

class _StrokePainter extends CustomPainter {
  const _StrokePainter({required this.strokes});

  final DrawingStrokes strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    for (final stroke in strokes) {
      final points = (stroke['points'] as List? ?? const [])
          .whereType<List>()
          .where((point) => point.length >= 2)
          .toList();
      if (points.isEmpty) continue;

      final colorValue = stroke['color'] as int? ?? 0xFF292147;
      final widthValue = stroke['width'] as num? ?? 4.2;
      paint
        ..color = Color(colorValue)
        ..strokeWidth = widthValue.toDouble()
        ..style = PaintingStyle.stroke;

      Offset toOffset(List point) => Offset(
        (point[0] as num).toDouble() * size.width,
        (point[1] as num).toDouble() * size.height,
      );

      if (points.length == 1) {
        paint.style = PaintingStyle.fill;
        canvas.drawCircle(
          toOffset(points.first),
          widthValue.toDouble() / 2,
          paint,
        );
        continue;
      }

      final path = Path()
        ..moveTo(toOffset(points.first).dx, toOffset(points.first).dy);
      for (final point in points.skip(1)) {
        final offset = toOffset(point);
        path.lineTo(offset.dx, offset.dy);
      }
      canvas.drawPath(path, paint);
    }

    final borderPaint = Paint()
      ..color = const Color(0x149A83C5)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const step = 25.0;
    for (var x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), borderPaint);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StrokePainter oldDelegate) => true;
}
