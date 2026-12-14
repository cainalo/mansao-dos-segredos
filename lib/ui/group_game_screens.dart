// ignore_for_file: prefer_interpolation_to_compose_strings
/// Telas dos novos jogos de grupo e desenho.
library;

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
      if (point is List && point.length >= 2 && point[0] is num && point[1] is num) {
        points.add([(point[0] as num).toDouble(), (point[1] as num).toDouble()]);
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
            const Icon(Icons.hourglass_top_rounded, color: TurmoraColors.yellow, size: 25),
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
  const _RoundMeter({required this.round, required this.total, required this.accent});

  final int round;
  final int total;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : (round / total).clamp(0.0, 1.0).toDouble();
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
          Expanded(child: _TeamScore(name: 'EQUIPE SOL', score: sun, color: TurmoraColors.yellow)),
          const SizedBox(width: 9),
          Expanded(child: _TeamScore(name: 'EQUIPE LUA', score: moon, color: const Color(0xFF9F9BFF))),
        ],
      );
}

class _TeamScore extends StatelessWidget {
  const _TeamScore({required this.name, required this.score, required this.color});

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
              style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 0.8),
            ),
            const SizedBox(height: 4),
            Text(
              score.toString(),
              style: const TextStyle(color: TurmoraColors.paper, fontSize: 24, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      );
}

class QuizEmEquipeView extends StatelessWidget {
  const QuizEmEquipeView({super.key, required this.view, required this.onAction});

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  Widget build(BuildContext context) {
    final phase = view['phase'] as String? ?? 'answering';
    final options = _creativeStrings(view['options']);
    final canAnswer = view['canAnswer'] == true;
    final revealed = phase == 'reveal' || phase == 'finished';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CreativeHero(
          eyebrow: 'DUAS EQUIPES · CONHECIMENTO RÁPIDO',
          title: 'Quiz em Equipe',
          subtitle: 'Cada pessoa responde no próprio celular. O primeiro acerto garante o ponto da equipe.',
          accent: TurmoraColors.yellow,
          icon: Icons.bolt_rounded,
        ),
        const SizedBox(height: 14),
        _RoundMeter(round: view['round'] as int? ?? 1, total: view['totalRounds'] as int? ?? 8, accent: TurmoraColors.yellow),
        const SizedBox(height: 13),
        _TeamScoreStrip(sun: view['sunScore'] as int? ?? 0, moon: view['moonScore'] as int? ?? 0),
        const SizedBox(height: 13),
        _CreativePanel(
          accent: TurmoraColors.yellow,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                (view['team'] as String? ?? 'SUA EQUIPE').toUpperCase(),
                style: const TextStyle(color: TurmoraColors.yellow, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2),
              ),
              const SizedBox(height: 9),
              Text(
                view['prompt'] as String? ?? '',
                style: const TextStyle(color: TurmoraColors.paper, fontSize: 20, fontWeight: FontWeight.w900, height: 1.18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (phase == 'answering' && canAnswer) ...[
          for (var index = 0; index < options.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _QuizOption(
                letter: String.fromCharCode(65 + index),
                label: options[index],
                onTap: () => onAction({'kind': 'responder', 'choice': index}),
              ),
            ),
        ] else if (phase == 'answering') ...[
          _CreativeWaiting(
            title: view['scoredTeams'] is List && (view['scoredTeams'] as List).contains(view['teamIndex'])
                ? 'Sua equipe já marcou!'
                : 'Resposta registrada',
            message: 'Aguarde as outras respostas. O resultado aparece quando as equipes terminarem.',
          ),
        ],
        if (revealed) ...[
          _CreativePanel(
            accent: TurmoraColors.mint,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('RESPOSTA CERTA', style: TextStyle(color: TurmoraColors.mint, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 6),
                Text(
                  options.length > (view['correctAnswer'] as int? ?? -1) && (view['correctAnswer'] as int? ?? -1) >= 0
                      ? options[view['correctAnswer'] as int]
                      : '',
                  style: const TextStyle(color: TurmoraColors.paper, fontSize: 19, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(view['explanation'] as String? ?? '', style: const TextStyle(color: TurmoraColors.muted, fontSize: 12, height: 1.4)),
              ],
            ),
          ),
          const SizedBox(height: 13),
          _CreativeAction(
            label: phase == 'finished' ? 'Reiniciar quiz' : 'Próxima pergunta',
            accent: TurmoraColors.yellow,
            icon: phase == 'finished' ? Icons.replay_rounded : Icons.arrow_forward_rounded,
            onTap: phase == 'finished'
                ? (view['isHost'] == true ? () => onAction({'kind': 'jogar_de_novo'}) : null)
                : () => onAction({'kind': 'continuar'}),
          ),
        ],
      ],
    );
  }
}

class _QuizOption extends StatelessWidget {
  const _QuizOption({required this.letter, required this.label, required this.onTap});

  final String letter;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF30264F),
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: TurmoraColors.yellow.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Container(
                  width: 31,
                  height: 31,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: TurmoraColors.yellow, shape: BoxShape.circle),
                  child: Text(letter, style: const TextStyle(color: TurmoraColors.ink, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(label, style: const TextStyle(color: TurmoraColors.paper, fontSize: 13, fontWeight: FontWeight.w800))),
                const Icon(Icons.chevron_right_rounded, color: TurmoraColors.yellow),
              ],
            ),
          ),
        ),
      );
}

class MimicaRelampagoView extends StatefulWidget {
  const MimicaRelampagoView({super.key, required this.view, required this.onAction});

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<MimicaRelampagoView> createState() => _MimicaRelampagoViewState();
}

class _MimicaRelampagoViewState extends State<MimicaRelampagoView> {
  final _guessController = TextEditingController();

  @override
  void didUpdateWidget(covariant MimicaRelampagoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.view['round'] != widget.view['round'] || oldWidget.view['phase'] != widget.view['phase']) {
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
    final phase = widget.view['phase'] as String? ?? 'acting';
    final isActor = widget.view['isActor'] == true;
    final scores = _creativeMaps(widget.view['scores']);
    final reveal = phase == 'reveal' || phase == 'finished';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CreativeHero(
          eyebrow: 'IMPROVISO · GESTOS · RISADAS',
          title: 'Mímica Relâmpago',
          subtitle: 'Uma pessoa interpreta sem falar. O grupo tenta descobrir pelo próprio celular.',
          accent: Color(0xFFFF8B68),
          icon: Icons.theater_comedy_rounded,
        ),
        const SizedBox(height: 14),
        _RoundMeter(round: widget.view['round'] as int? ?? 1, total: widget.view['totalRounds'] as int? ?? 2, accent: const Color(0xFFFF8B68)),
        const SizedBox(height: 13),
        _CreativePanel(
          accent: const Color(0xFFFF8B68),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('QUEM ESTÁ INTERPRETANDO', style: TextStyle(color: Color(0xFFFF8B68), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
              const SizedBox(height: 6),
              Text(widget.view['actorName'] as String? ?? 'Jogador', style: const TextStyle(color: TurmoraColors.paper, fontSize: 20, fontWeight: FontWeight.w900)),
              if (isActor && phase == 'acting') ...[
                const SizedBox(height: 15),
                const Text('SUA PALAVRA SECRETA', style: TextStyle(color: Color(0xFFFF8B68), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 6),
                Text(widget.view['word'] as String? ?? '', style: const TextStyle(color: TurmoraColors.paper, fontSize: 28, fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                Text('Categoria: ${widget.view['category'] ?? ''}. Faça a mímica para o grupo sem falar, escrever ou mostrar a palavra.', style: const TextStyle(color: TurmoraColors.muted, fontSize: 12, height: 1.4)),
              ] else if (!isActor && phase == 'acting') ...[
                const SizedBox(height: 8),
                const Text('A pessoa está lendo a palavra e se preparando. Assim que começar, envie seus palpites.', style: TextStyle(color: TurmoraColors.muted, fontSize: 12, height: 1.4)),
              ],
              if (phase == 'guessing' && !isActor) ...[
                const SizedBox(height: 10),
                Text('Categoria: ${widget.view['category'] ?? ''} · Tentativas: ${widget.view['myAttempts'] ?? 0}/${widget.view['attemptsPerPlayer'] ?? 2}', style: const TextStyle(color: TurmoraColors.yellow, fontSize: 10, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                TextField(
                  controller: _guessController,
                  maxLength: 60,
                  decoration: const InputDecoration(hintText: 'O que a pessoa está imitando?', counterText: ''),
                  onSubmitted: (_) => _sendGuess(),
                ),
                const SizedBox(height: 8),
                _CreativeAction(label: 'Enviar palpite', accent: const Color(0xFFFF8B68), onTap: _sendGuess),
              ],
              if (phase == 'guessing' && isActor) ...[
                const SizedBox(height: 8),
                const Text('Continue interpretando! Os palpites chegam nos celulares dos outros participantes.', style: TextStyle(color: TurmoraColors.muted, fontSize: 12, height: 1.4)),
              ],
              if (phase == 'reveal' || phase == 'finished') ...[
                const SizedBox(height: 13),
                const Text('A RESPOSTA ERA', style: TextStyle(color: Color(0xFFFF8B68), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 5),
                Text(widget.view['word'] as String? ?? '', style: const TextStyle(color: TurmoraColors.paper, fontSize: 25, fontWeight: FontWeight.w900)),
                Text(
                  widget.view['winnerName'] == null ? 'Ninguém acertou desta vez.' : '${widget.view['winnerName']} descobriu!',
                  style: const TextStyle(color: TurmoraColors.muted, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 13),
        _CreativePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('PLACAR', style: TextStyle(color: TurmoraColors.yellow, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
              const SizedBox(height: 8),
              for (final entry in scores)
                _ScoreLine(name: entry['name'] as String? ?? 'Jogador', score: entry['score'] as int? ?? 0),
            ],
          ),
        ),
        if (phase == 'acting' && isActor) ...[
          const SizedBox(height: 13),
          _CreativeAction(label: 'Começar a mímica', accent: const Color(0xFFFF8B68), icon: Icons.play_arrow_rounded, onTap: () => widget.onAction({'kind': 'iniciar_mimica'})),
        ],
        if (phase == 'acting' && !isActor) ...[
          const SizedBox(height: 13),
          const _CreativeWaiting(title: 'Aguardando a interpretação', message: 'O ator inicia a rodada quando estiver pronto.'),
        ],
        if (phase == 'guessing' && isActor) ...[
          const SizedBox(height: 13),
          const _CreativeWaiting(title: 'O grupo está adivinhando', message: 'Aguarde alguém acertar ou todos usarem suas tentativas.'),
        ],
        if (reveal) ...[
          const SizedBox(height: 13),
          _CreativeAction(
            label: phase == 'finished' ? 'Jogar novamente' : 'Próxima mímica',
            accent: const Color(0xFFFF8B68),
            onTap: phase == 'finished'
                ? (widget.view['isHost'] == true ? () => widget.onAction({'kind': 'jogar_de_novo'}) : null)
                : () => widget.onAction({'kind': 'continuar'}),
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

class _ScoreLine extends StatelessWidget {
  const _ScoreLine({required this.name, required this.score});

  final String name;
  final int score;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(name, style: const TextStyle(color: TurmoraColors.paper, fontSize: 12, fontWeight: FontWeight.w700))),
            Text(score.toString(), style: const TextStyle(color: TurmoraColors.yellow, fontSize: 14, fontWeight: FontWeight.w900)),
          ],
        ),
      );
}

class StopDaTurmaView extends StatefulWidget {
  const StopDaTurmaView({super.key, required this.view, required this.onAction});

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<StopDaTurmaView> createState() => _StopDaTurmaViewState();
}

class _StopDaTurmaViewState extends State<StopDaTurmaView> {
  static const _categories = ['Nome', 'Cidade', 'Animal', 'Comida', 'Objeto'];
  late final Map<String, TextEditingController> _controllers = {
    for (final category in _categories) category: TextEditingController(),
  };
  Map<String, String> _answers = {for (final category in _categories) category: ''};
  int? _lastRound;

  @override
  void didUpdateWidget(covariant StopDaTurmaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final round = widget.view['round'] as int? ?? 1;
    if (_lastRound != round) {
      _lastRound = round;
      final incoming = _creativeMap(widget.view['myAnswers']);
      _answers = {for (final category in _categories) category: incoming[category] as String? ?? ''};
      for (final category in _categories) {
        _controllers[category]!.text = _answers[category]!;
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = widget.view['phase'] as String? ?? 'writing';
    final reveal = phase == 'reveal' || phase == 'finished';
    final scores = _creativeMaps(widget.view['scores']);
    final allFilled = _categories.every((category) => _answers[category]!.trim().isNotEmpty);
    final round = widget.view['round'] as int? ?? 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CreativeHero(
          eyebrow: 'LETRAS · CATEGORIAS · VELOCIDADE',
          title: 'Stop da Turma',
          subtitle: 'Uma letra sorteada, cinco categorias e uma corrida para apertar STOP.',
          accent: Color(0xFF8BE0A8),
          icon: Icons.abc_rounded,
        ),
        const SizedBox(height: 14),
        _RoundMeter(round: round, total: widget.view['totalRounds'] as int? ?? 5, accent: const Color(0xFF8BE0A8)),
        const SizedBox(height: 13),
        _CreativePanel(
          accent: const Color(0xFF8BE0A8),
          child: Column(
            children: [
              const Text('A LETRA DA RODADA', style: TextStyle(color: Color(0xFF8BE0A8), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
              const SizedBox(height: 2),
              Text(
                widget.view['letter'] as String? ?? 'A',
                style: const TextStyle(color: TurmoraColors.paper, fontSize: 66, height: 1.05, fontWeight: FontWeight.w900),
              ),
              Text(
                '${widget.view['submittedCount'] ?? 0} de ${widget.view['playerCount'] ?? 0} pessoas ainda na rodada',
                style: const TextStyle(color: TurmoraColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        if (phase == 'writing') ...[
          const SizedBox(height: 12),
          for (final category in _categories)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: TextField(
                controller: _controllers[category],
                maxLength: 30,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: category,
                  hintText: 'Uma resposta com a letra ${widget.view['letter'] ?? 'A'}',
                  counterText: '',
                  prefixIcon: const Icon(Icons.edit_rounded, size: 18),
                ),
                onChanged: (value) {
                  _answers[category] = value;
                  widget.onAction({'kind': 'rascunho', 'answers': Map<String, String>.from(_answers)});
                },
              ),
            ),
          _CreativeAction(
            label: 'STOP!',
            accent: const Color(0xFF8BE0A8),
            icon: Icons.stop_circle_rounded,
            onTap: allFilled ? () => widget.onAction({'kind': 'parar', 'answers': Map<String, String>.from(_answers)}) : null,
          ),
          const SizedBox(height: 6),
          const Text(
            'O primeiro que completar tudo encerra a rodada para todos. Respostas precisam começar com a letra sorteada.',
            textAlign: TextAlign.center,
            style: TextStyle(color: TurmoraColors.muted, fontSize: 10, height: 1.4),
          ),
        ],
        if (reveal) ...[
          const SizedBox(height: 13),
          _CreativePanel(
            accent: const Color(0xFF8BE0A8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.view['stopperName'] == null ? 'RODADA ENCERRADA' : 'STOP DE ${widget.view['stopperName']}!',
                  style: const TextStyle(color: Color(0xFF8BE0A8), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1),
                ),
                const SizedBox(height: 10),
                for (final player in _creativeMaps(widget.view['submissions'])) ...[
                  Text(player['name'] as String? ?? 'Jogador', style: const TextStyle(color: TurmoraColors.yellow, fontSize: 12, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  for (final category in _categories)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 67, child: Text(category, style: const TextStyle(color: TurmoraColors.muted, fontSize: 10))),
                          Expanded(child: Text((_creativeMap(player['answers'])[category] as String?)?.isNotEmpty == true ? _creativeMap(player['answers'])[category] as String : '—', style: const TextStyle(color: TurmoraColors.paper, fontSize: 11, fontWeight: FontWeight.w700))),
                        ],
                      ),
                    ),
                  const Divider(color: TurmoraColors.border, height: 16),
                ],
                const Text('PLACAR', style: TextStyle(color: TurmoraColors.yellow, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                for (final entry in scores) _ScoreLine(name: entry['name'] as String? ?? 'Jogador', score: entry['score'] as int? ?? 0),
              ],
            ),
          ),
          const SizedBox(height: 13),
          _CreativeAction(
            label: phase == 'finished' ? 'Jogar novamente' : 'Próxima letra',
            accent: const Color(0xFF8BE0A8),
            onTap: phase == 'finished'
                ? (widget.view['isHost'] == true ? () => widget.onAction({'kind': 'jogar_de_novo'}) : null)
                : () => widget.onAction({'kind': 'continuar'}),
          ),
        ],
      ],
    );
  }
}

class DesenhoRelampagoView extends StatefulWidget {
  const DesenhoRelampagoView({super.key, required this.view, required this.onAction});

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<DesenhoRelampagoView> createState() => _DesenhoRelampagoViewState();
}

class _DesenhoRelampagoViewState extends State<DesenhoRelampagoView> {
  final _guessController = TextEditingController();

  @override
  void didUpdateWidget(covariant DesenhoRelampagoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.view['round'] != widget.view['round'] || oldWidget.view['phase'] != widget.view['phase']) {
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
    final phase = widget.view['phase'] as String? ?? 'drawing';
    final isDrawer = widget.view['isDrawer'] == true;
    final reveal = phase == 'reveal' || phase == 'finished';
    final strokes = _creativeStrokes(widget.view['strokes']);
    final scores = _creativeMaps(widget.view['scores']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CreativeHero(
          eyebrow: 'DESENHE · ADIVINHE · PONTUE',
          title: 'Desenho Relâmpago',
          subtitle: 'Uma palavra secreta vira desenho. Os outros tentam acertar antes das tentativas acabarem.',
          accent: Color(0xFF83B6FF),
          icon: Icons.draw_rounded,
        ),
        const SizedBox(height: 14),
        _RoundMeter(round: widget.view['round'] as int? ?? 1, total: widget.view['totalRounds'] as int? ?? 2, accent: const Color(0xFF83B6FF)),
        const SizedBox(height: 13),
        _CreativePanel(
          accent: const Color(0xFF83B6FF),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('DESENHISTA · ${widget.view['drawerName'] ?? 'Jogador'}', style: const TextStyle(color: Color(0xFF83B6FF), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
              if (isDrawer && phase == 'drawing') ...[
                const SizedBox(height: 8),
                Text('Sua palavra: ${widget.view['word'] ?? ''}', style: const TextStyle(color: TurmoraColors.paper, fontSize: 22, fontWeight: FontWeight.w900)),
                Text('Categoria: ${widget.view['category'] ?? ''}. Desenhe sem escrever letras ou números.', style: const TextStyle(color: TurmoraColors.muted, fontSize: 11, height: 1.4)),
              ],
              if (!isDrawer && phase == 'drawing') ...[
                const SizedBox(height: 6),
                const Text('O desenhista está preparando a ilustração. A palavra permanece secreta.', style: TextStyle(color: TurmoraColors.muted, fontSize: 11, height: 1.4)),
              ],
              if (phase == 'guessing' || reveal) ...[
                const SizedBox(height: 8),
                _DrawingPreview(strokes: strokes, height: 245),
              ],
              if (reveal) ...[
                const SizedBox(height: 9),
                Text('A palavra era: ${widget.view['word'] ?? ''}', style: const TextStyle(color: TurmoraColors.yellow, fontSize: 17, fontWeight: FontWeight.w900)),
                Text(widget.view['winnerName'] == null ? 'Ninguém acertou desta vez.' : '${widget.view['winnerName']} descobriu!', style: const TextStyle(color: TurmoraColors.muted, fontSize: 11)),
                for (final guess in _creativeMaps(widget.view['allGuesses']))
                  Text('${guess['name']}: ${guess['text']}', style: const TextStyle(color: TurmoraColors.muted, fontSize: 10)),
              ],
            ],
          ),
        ),
        if (phase == 'drawing' && isDrawer) ...[
          const SizedBox(height: 12),
          _DrawingEditor(
            key: ValueKey('draw-${widget.view['round']}'),
            onSubmit: (strokes) => widget.onAction({'kind': 'enviar_desenho', 'strokes': strokes}),
            submitLabel: 'Enviar desenho',
            accent: const Color(0xFF83B6FF),
          ),
        ],
        if (phase == 'drawing' && !isDrawer) ...[
          const SizedBox(height: 12),
          const _CreativeWaiting(title: 'Aguarde o desenho', message: 'Quando a ilustração for enviada, ela aparecerá aqui para todos tentarem adivinhar.'),
        ],
        if (phase == 'guessing' && !isDrawer) ...[
          const SizedBox(height: 12),
          Text('Tentativas: ${widget.view['myAttempts'] ?? 0}/${widget.view['attemptsPerPlayer'] ?? 3}', style: const TextStyle(color: TurmoraColors.yellow, fontSize: 10, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          TextField(controller: _guessController, maxLength: 60, decoration: const InputDecoration(hintText: 'O que foi desenhado?', counterText: ''), onSubmitted: (_) => _sendGuess()),
          const SizedBox(height: 9),
          _CreativeAction(label: 'Enviar palpite', accent: const Color(0xFF83B6FF), onTap: _sendGuess),
        ],
        if (phase == 'guessing' && isDrawer) ...[
          const SizedBox(height: 12),
          const _CreativeWaiting(title: 'O grupo está tentando', message: 'Aguarde alguém acertar ou todos usarem suas tentativas.'),
        ],
        const SizedBox(height: 13),
        _CreativePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('PLACAR', style: TextStyle(color: TurmoraColors.yellow, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
              for (final entry in scores) _ScoreLine(name: entry['name'] as String? ?? 'Jogador', score: entry['score'] as int? ?? 0),
            ],
          ),
        ),
        if (reveal) ...[
          const SizedBox(height: 13),
          _CreativeAction(
            label: phase == 'finished' ? 'Jogar novamente' : 'Próximo desenho',
            accent: const Color(0xFF83B6FF),
            onTap: phase == 'finished'
                ? (widget.view['isHost'] == true ? () => widget.onAction({'kind': 'jogar_de_novo'}) : null)
                : () => widget.onAction({'kind': 'continuar'}),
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
  const TelefoneDesenhadoView({super.key, required this.view, required this.onAction});

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<TelefoneDesenhadoView> createState() => _TelefoneDesenhadoViewState();
}

class _TelefoneDesenhadoViewState extends State<TelefoneDesenhadoView> {
  final _textController = TextEditingController();
  int? _lastTurn;

  @override
  void didUpdateWidget(covariant TelefoneDesenhadoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final turn = widget.view['turn'] as int? ?? 1;
    if (_lastTurn != turn) {
      _lastTurn = turn;
      _textController.clear();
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
    final yourTurn = widget.view['yourTurn'] == true;
    final previous = _creativeMap(widget.view['previousStep']);
    final story = _creativeMaps(widget.view['story']);
    final accent = const Color(0xFFD6A4FF);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CreativeHero(
          eyebrow: 'TELEFONE SEM FIO · CRIATIVIDADE',
          title: 'Telefone Desenhado',
          subtitle: 'Uma frase vira desenho, o desenho vira interpretação e a história muda a cada pessoa.',
          accent: Color(0xFFD6A4FF),
          icon: Icons.auto_awesome_rounded,
        ),
        const SizedBox(height: 14),
        _RoundMeter(round: widget.view['turn'] as int? ?? 1, total: widget.view['maxTurns'] as int? ?? 6, accent: accent),
        if (phase == 'finished') ...[
          const SizedBox(height: 13),
          _CreativePanel(
            accent: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('A CADEIA COMPLETA', style: TextStyle(color: Color(0xFFD6A4FF), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 8),
                for (var index = 0; index < story.length; index++) ...[
                  Text(
                    '${index + 1}. ${story[index]['author'] ?? 'Jogador'}',
                    style: const TextStyle(color: TurmoraColors.yellow, fontSize: 10, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 5),
                  if (story[index]['type'] == 'drawing')
                    _DrawingPreview(strokes: _creativeStrokes(story[index]['strokes']), height: 185)
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(color: TurmoraColors.paper, borderRadius: BorderRadius.circular(14)),
                      child: Text(story[index]['text'] as String? ?? '', style: const TextStyle(color: TurmoraColors.ink, fontSize: 14, fontWeight: FontWeight.w800)),
                    ),
                  const SizedBox(height: 12),
                ],
                _CreativeAction(label: 'Jogar novamente', accent: accent, icon: Icons.replay_rounded, onTap: widget.view['isHost'] == true ? () => widget.onAction({'kind': 'jogar_de_novo'}) : null),
              ],
            ),
          ),
        ] else if (!yourTurn) ...[
          const SizedBox(height: 13),
          _CreativeWaiting(
            title: 'Aguardando ${widget.view['currentPlayer'] ?? 'participante'}',
            message: 'A próxima etapa está sendo preparada no celular dessa pessoa. Cada contribuição fica escondida até o álbum final.',
          ),
        ] else ...[
          const SizedBox(height: 13),
          _CreativePanel(
            accent: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  phase == 'write' ? 'COMECE A HISTÓRIA' : phase == 'draw' ? 'DESENHE O QUE LEU' : 'O QUE VOCÊ ESTÁ VENDO?',
                  style: const TextStyle(color: Color(0xFFD6A4FF), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1),
                ),
                if (phase == 'draw') ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(color: TurmoraColors.paper, borderRadius: BorderRadius.circular(14)),
                    child: Text(previous['text'] as String? ?? '', style: const TextStyle(color: TurmoraColors.ink, fontSize: 17, fontWeight: FontWeight.w900)),
                  ),
                ],
                if (phase == 'guess') ...[
                  const SizedBox(height: 10),
                  _DrawingPreview(strokes: _creativeStrokes(previous['strokes']), height: 235),
                ],
                if (phase == 'write' || phase == 'guess') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _textController,
                    maxLength: 110,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: phase == 'write' ? 'Ex.: Um pato astronauta perdeu o ônibus.' : 'Descreva o que esse desenho parece mostrar.',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 9),
                  _CreativeAction(
                    label: phase == 'write' ? 'Enviar frase' : 'Enviar interpretação',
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
              key: ValueKey('telephone-${widget.view['turn']}'),
              onSubmit: (strokes) => widget.onAction({'kind': 'desenhar', 'strokes': strokes}),
              submitLabel: 'Passar desenho adiante',
              accent: accent,
            ),
          ],
        ],
      ],
    );
  }

  void _sendText() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    final phase = widget.view['phase'];
    widget.onAction({'kind': phase == 'write' ? 'escrever' : 'descrever', 'text': text});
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
              boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 12, offset: Offset(0, 5))],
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
                        'points': <List<double>>[_normalPoint(details.localPosition, size)],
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
                      (total, stroke) => total + ((stroke['points'] as List?)?.length ?? 0),
                    );
                    if (points.length >= 80 || pointCount >= 700) return;
                    setState(() => points.add(_normalPoint(details.localPosition, size)));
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
                style: TextStyle(color: TurmoraColors.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1),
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
                                  color: _currentColor == colorValue ? TurmoraColors.yellow : Colors.white38,
                                  width: _currentColor == colorValue ? 3 : 1,
                                ),
                              ),
                              child: _currentColor == colorValue
                                  ? Icon(Icons.check, size: 14, color: colorValue == 0xFFFFF8EB ? TurmoraColors.ink : Colors.white)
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
                style: TextStyle(color: TurmoraColors.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1),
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
                style: const TextStyle(color: TurmoraColors.paper, fontSize: 11, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _strokes.isEmpty ? null : () => setState(_strokes.removeLast),
                  icon: const Icon(Icons.undo_rounded, size: 17),
                  label: const Text('Desfazer traço'),
                  style: OutlinedButton.styleFrom(foregroundColor: TurmoraColors.paper, side: const BorderSide(color: TurmoraColors.border)),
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
                onPressed: _strokes.isEmpty ? null : () => widget.onSubmit(_cloneStrokes(_strokes)),
                icon: const Icon(Icons.send_rounded, size: 17),
                label: Text(widget.submitLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                style: FilledButton.styleFrom(
                  backgroundColor: widget.accent,
                  foregroundColor: TurmoraColors.ink,
                  textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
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
            for (final point in (stroke['points'] as List? ?? const []).whereType<List>())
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
        canvas.drawCircle(toOffset(points.first), widthValue.toDouble() / 2, paint);
        continue;
      }

      final path = Path()..moveTo(toOffset(points.first).dx, toOffset(points.first).dy);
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
