/// Telas dos jogos para duas pessoas. Cada celular recebe a visão privada
/// do participante correspondente.
library;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';

class SintoniaView extends StatelessWidget {
  const SintoniaView({super.key, required this.view, required this.onAction});
  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  Widget build(BuildContext context) {
    final phase = view['phase'] as String? ?? 'answering';
    final options = (view['options'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final largestGroup = view['largestGroup'] as int? ?? 0;
    final matched = largestGroup >= 2;
    final allAnswers = (view['allAnswers'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (item) => item.map((key, value) => MapEntry(key.toString(), value)),
        )
        .toList();
    final players = (view['players'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (item) => item.map((key, value) => MapEntry(key.toString(), value)),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DuoHero(
          eyebrow: 'COOPERATIVO · 2 A 8 JOGADORES',
          title: phase == 'finished' ? 'Sintonia coletiva!' : 'Sintonia',
          subtitle:
              'Respostas secretas. Descubram quantas pessoas pensam igual.',
          accent: const Color(0xFF65E0C3),
          icon: Icons.graphic_eq,
        ),
        const SizedBox(height: 14),
        _DuoProgress(
          round: view['round'] as int? ?? 1,
          total: view['totalRounds'] as int? ?? 6,
          accent: const Color(0xFF65E0C3),
        ),
        const SizedBox(height: 14),
        if (phase == 'answering') ...[
          _DuoPaper(
            accent: const Color(0xFF65E0C3),
            eyebrow: 'PERGUNTA ${view['round'] ?? 1}',
            child: Text(
              view['prompt'] as String? ?? '',
              style: const TextStyle(
                color: TurmoraColors.ink,
                fontSize: 23,
                fontWeight: FontWeight.w900,
                height: 1.12,
              ),
            ),
          ),
          const SizedBox(height: 13),
          if (view['hasAnswered'] == true)
            _DuoWaiting(
              title: 'Sua escolha foi guardada',
              message:
                  'Já responderam ${view['answeredCount'] ?? 0} de ${view['playerCount'] ?? 0}. As respostas só aparecem quando todos terminarem.',
            )
          else
            for (var index = 0; index < options.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: _DuoEntrance(
                  key: ValueKey('${view['round']}-$index'),
                  delay: Duration(milliseconds: 60 * index),
                  child: _DuoOption(
                    index: index,
                    text: options[index],
                    accent: const Color(0xFF65E0C3),
                    onTap: () =>
                        onAction({'kind': 'responder', 'choice': index}),
                  ),
                ),
              ),
        ],
        if (phase == 'reveal') ...[
          _DuoPaper(
            accent: matched ? TurmoraColors.mint : TurmoraColors.coral,
            eyebrow: matched ? 'MESMA ESCOLHA!' : 'ESCOLHAS REVELADAS',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  matched
                      ? 'Vocês encontraram sintonia.'
                      : 'Desta vez, cada um foi para um lado.',
                  style: const TextStyle(
                    color: TurmoraColors.ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    height: 1.12,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  matched
                      ? 'O maior grupo teve $largestGroup pessoas na mesma opção. Quem combinou pontuou conforme o tamanho do grupo.'
                      : 'Ninguém coincidiu nesta pergunta — ninguém pontuou.',
                  style: const TextStyle(
                    color: Color(0xFF655C75),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                for (final answer in allAnswers)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: _DuoAnswerLine(
                      label: answer['name'] as String? ?? 'Jogador',
                      answer:
                          (answer['answer'] is int &&
                              (answer['answer'] as int) >= 0 &&
                              (answer['answer'] as int) < options.length)
                          ? options[answer['answer'] as int]
                          : '—',
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          _DuoLeaderboard(scores: players, title: 'PLACAR DO GRUPO'),
          const SizedBox(height: 15),
          if (view['canContinue'] == true)
            _DuoAction(
              label: 'Próxima pergunta',
              accent: const Color(0xFF65E0C3),
              onTap: () => onAction({'kind': 'continuar'}),
            )
          else
            const _DuoWaiting(
              title: 'Aguardando o grupo',
              message: 'A próxima pergunta começa quando todos confirmarem.',
            ),
        ],
        if (phase == 'finished') ...[
          _DuoPaper(
            accent: TurmoraColors.yellow,
            eyebrow: 'RESULTADO FINAL',
            child: Column(
              children: [
                const Icon(
                  Icons.emoji_events,
                  size: 52,
                  color: Color(0xFFB77A00),
                ),
                const SizedBox(height: 8),
                Text(
                  '${view['matches'] ?? 0} de ${view['totalRounds'] ?? 6}',
                  style: const TextStyle(
                    color: TurmoraColors.ink,
                    fontSize: 35,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  'perguntas com sintonia',
                  style: TextStyle(
                    color: TurmoraColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  view['result'] as String? ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF655C75),
                    fontSize: 12,
                  ),
                ),
                if (view['level'] != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    view['level'] as String,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF8D4C12),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
          _DuoLeaderboard(scores: players, title: 'PLACAR FINAL'),
          if (view['isHost'] == true) ...[
            const SizedBox(height: 14),
            _DuoAction(
              label: 'Jogar novamente',
              accent: const Color(0xFF65E0C3),
              onTap: () => onAction({'kind': 'jogar_de_novo'}),
            ),
          ] else ...[
            const SizedBox(height: 14),
            const _DuoWaiting(
              title: 'Fim da partida',
              message: 'O anfitrião pode começar uma nova rodada de perguntas para o grupo.',
            ),
          ],
        ],
      ],
    );
  }
}

class DueloPistasView extends StatefulWidget {
  const DueloPistasView({
    super.key,
    required this.view,
    required this.onAction,
  });
  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;
  @override
  State<DueloPistasView> createState() => _DueloPistasViewState();
}

class _DueloPistasViewState extends State<DueloPistasView> {
  final _clueController = TextEditingController();
  final _guessController = TextEditingController();

  @override
  void didUpdateWidget(covariant DueloPistasView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.view['round'] != widget.view['round'] ||
        oldWidget.view['phase'] != widget.view['phase']) {
      _clueController.clear();
      _guessController.clear();
    }
  }

  @override
  void dispose() {
    _clueController.dispose();
    _guessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = widget.view['phase'] as String? ?? 'clue';
    final isGiver = widget.view['isClueGiver'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DuoHero(
          eyebrow: 'DESAFIO · 2 A 8 JOGADORES',
          title: phase == 'finished' ? 'Fim do duelo' : 'Duelo de Pistas',
          subtitle: 'Uma palavra secreta, uma pista e três tentativas para cada pessoa. Acertar de primeira vale 3 pontos.',
          accent: const Color(0xFFFFC06A),
          icon: Icons.lightbulb_outline,
        ),
        const SizedBox(height: 14),
        _DuoProgress(
          round: widget.view['round'] as int? ?? 1,
          total: widget.view['totalRounds'] as int? ?? 6,
          accent: const Color(0xFFFFC06A),
        ),
        const SizedBox(height: 14),
        if (phase == 'clue') ...[
          _DuoPaper(
            accent: const Color(0xFFFFC06A),
            eyebrow: 'CATEGORIA · ${widget.view['category'] as String? ?? ''}',
            child: isGiver
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sua palavra secreta',
                        style: TextStyle(
                          color: Color(0xFF8D4C12),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.view['word'] as String? ?? '',
                        style: const TextStyle(
                          color: TurmoraColors.ink,
                          fontSize: 31,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Escreva uma pista curta. Não vale dizer a palavra nem uma parte dela.',
                        style: TextStyle(
                          color: Color(0xFF655C75),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 11),
                      TextField(
                        controller: _clueController,
                        maxLength: 60,
                        decoration: const InputDecoration(
                          hintText: 'Sua pista',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 10),
                      _DuoAction(
                        label: 'Enviar pista',
                        accent: const Color(0xFFFFC06A),
                        onTap: () {
                          final clue = _clueController.text.trim();
                          if (clue.isNotEmpty) {
                            widget.onAction({'kind': 'pista', 'text': clue});
                          }
                        },
                      ),
                    ],
                  )
                : const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Uma pessoa recebeu a palavra.',
                        style: TextStyle(
                          color: TurmoraColors.ink,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Aguarde a pista. A palavra secreta não aparece neste celular.',
                        style: TextStyle(
                          color: Color(0xFF655C75),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
        if (phase == 'guess') ...[
          if (isGiver)
            _DuoWaiting(
              title: 'Pista enviada',
              message:
                  'O grupo está tentando descobrir sua palavra (${widget.view['correctCount'] ?? 0} de ${widget.view['guesserCount'] ?? 0} já acertaram). Você ganha 2 pontos se alguém descobrir.',
            )
          else if (widget.view['canGuess'] == true)
            _DuoPaper(
              accent: const Color(0xFFFFC06A),
              eyebrow:
                  'SUA PISTA · ${(widget.view['category'] as String? ?? '').toUpperCase()}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.view['clue'] as String? ?? '',
                    style: const TextStyle(
                      color: TurmoraColors.ink,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    'Pista de ${widget.view['giverName'] ?? 'alguém'} · Tentativas restantes: ${widget.view['attemptsLeft'] ?? 3}',
                    style: const TextStyle(
                      color: Color(0xFF8D4C12),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if ((widget.view['myGuesses'] as List? ?? const [])
                      .isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Seus palpites: ${(widget.view['myGuesses'] as List).join(', ')}',
                      style: const TextStyle(
                        color: Color(0xFF655C75),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _guessController,
                    maxLength: 50,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'Qual é a palavra?',
                      counterText: '',
                    ),
                    onSubmitted: (_) => _sendGuess(),
                  ),
                  const SizedBox(height: 9),
                  _DuoAction(
                    label: 'Enviar palpite',
                    accent: const Color(0xFFFFC06A),
                    onTap: _sendGuess,
                  ),
                ],
              ),
            )
          else if (widget.view['iGuessedRight'] == true)
            const _DuoWaiting(
              title: 'Você descobriu!',
              message: 'Seu palpite estava certo. Aguarde o restante do grupo terminar a rodada.',
            )
          else
            const _DuoWaiting(
              title: 'Tentativas encerradas',
              message: 'Você já usou suas tentativas. Aguarde o restante do grupo terminar.',
            ),
        ],
        if (phase == 'reveal') ...[
          _DuoPaper(
            accent: widget.view['roundResult'] == 'correct'
                ? TurmoraColors.mint
                : TurmoraColors.coral,
            eyebrow: widget.view['roundResult'] == 'correct'
                ? 'PALAVRA DESCOBERTA'
                : 'RESPOSTA REVELADA',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.view['word'] as String? ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: TurmoraColors.ink,
                    fontSize: 31,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  widget.view['roundResult'] == 'correct'
                      ? 'Descobriram: ${(widget.view['winnerNames'] as List? ?? const []).join(', ')}. Quem deu a pista ganhou 2 pontos.'
                      : 'Ninguém descobriu. Pista difícil demais não pontua: quem deu a pista ficou sem pontos nesta rodada.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF655C75),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                if ((widget.view['allGuesses'] as List? ?? const [])
                    .isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final guess
                      in (widget.view['allGuesses'] as List).whereType<Map>())
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        "${guess['name']}: ${guess['text']}",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF655C75),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 13),
          _DuoLeaderboard(
            scores: (widget.view['scores'] as List? ?? const [])
                .whereType<Map>()
                .map(
                  (item) =>
                      item.map((key, value) => MapEntry(key.toString(), value)),
                )
                .toList(),
            title: 'PLACAR DO GRUPO',
          ),
          const SizedBox(height: 14),
          if (widget.view['canContinue'] == true)
            _DuoAction(
              label: 'Próxima rodada',
              accent: const Color(0xFFFFC06A),
              onTap: () => widget.onAction({'kind': 'continuar'}),
            )
          else
            const _DuoWaiting(
              title: 'Aguardando o grupo',
              message: 'A próxima rodada começa quando todos confirmarem.',
            ),
        ],
        if (phase == 'finished') ...[
          _DuoPaper(
            accent: TurmoraColors.yellow,
            eyebrow: 'PLACAR FINAL',
            child: Column(
              children: [
                const Icon(
                  Icons.emoji_events,
                  size: 48,
                  color: Color(0xFFB77A00),
                ),
                const SizedBox(height: 8),
                Text(
                  (widget.view['matchWinners'] as List? ?? const []).length > 1
                      ? 'Empate entre ${(widget.view['matchWinners'] as List).join(' e ')}!'
                      : '${(widget.view['matchWinners'] as List? ?? const ['']).first} venceu o duelo!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: TurmoraColors.ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                _DuoLeaderboard(
                  scores: (widget.view['scores'] as List? ?? const [])
                      .whereType<Map>()
                      .map(
                        (item) => item.map(
                          (key, value) => MapEntry(key.toString(), value),
                        ),
                      )
                      .toList(),
                  title: 'PLACAR FINAL',
                ),
              ],
            ),
          ),
          if (widget.view['isHost'] == true) ...[
            const SizedBox(height: 14),
            _DuoAction(
              label: 'Novo duelo',
              accent: const Color(0xFFFFC06A),
              onTap: () => widget.onAction({'kind': 'jogar_de_novo'}),
            ),
          ] else ...[
            const SizedBox(height: 14),
            const _DuoWaiting(
              title: 'Fim do duelo',
              message: 'O anfitrião pode começar um novo duelo para o grupo.',
            ),
          ],
        ],
      ],
    );
  }

  void _sendGuess() {
    final guess = _guessController.text.trim();
    if (guess.isNotEmpty) {
      widget.onAction({'kind': 'chute', 'text': guess});
      _guessController.clear();
    }
  }
}

class _DuoHero extends StatelessWidget {
  const _DuoHero({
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
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF302452), Color(0xFF17142F)],
      ),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: accent.withValues(alpha: 0.42)),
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
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                title,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 62,
          height: 66,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(19),
          ),
          child: Icon(icon, color: accent, size: 31),
        ),
      ],
    ),
  );
}

class _DuoProgress extends StatelessWidget {
  const _DuoProgress({
    required this.round,
    required this.total,
    required this.accent,
  });
  final int round;
  final int total;
  final Color accent;
  @override
  Widget build(BuildContext context) {
    final progress = total <= 0
        ? 0.0
        : (round / total).clamp(0.0, 1.0).toDouble();
    return Row(
      children: [
        Text(
          'RODADA $round DE $total',
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontWeight: FontWeight.w900,
            fontSize: 10,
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
              color: accent,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
            ),
          ),
        ),
      ],
    );
  }
}

class _DuoPaper extends StatelessWidget {
  const _DuoPaper({
    required this.accent,
    required this.eyebrow,
    required this.child,
  });
  final Color accent;
  final String eyebrow;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF7E8),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: accent, width: 2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x55000000),
          blurRadius: 16,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          eyebrow,
          style: TextStyle(
            color: accent == TurmoraColors.yellow
                ? const Color(0xFF9A6500)
                : const Color(0xFF8D4C12),
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

class _DuoOption extends StatelessWidget {
  const _DuoOption({
    required this.index,
    required this.text,
    required this.accent,
    required this.onTap,
  });
  final int index;
  final String text;
  final Color accent;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.zero,
    child: Material(
      color: const Color(0xFF30264F),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Container(
                width: 29,
                height: 29,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  String.fromCharCode(65 + index),
                  style: const TextStyle(
                    color: TurmoraColors.ink,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, color: accent, size: 21),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DuoAnswerLine extends StatelessWidget {
  const _DuoAnswerLine({required this.label, required this.answer});
  final String label;
  final String answer;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 83,
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF8D4C12),
            fontSize: 9,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      Expanded(
        child: Text(
          answer,
          style: const TextStyle(
            color: TurmoraColors.ink,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );
}

class _DuoAction extends StatelessWidget {
  const _DuoAction({
    required this.label,
    required this.accent,
    required this.onTap,
  });
  final String label;
  final Color accent;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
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
            const Icon(Icons.arrow_forward, color: TurmoraColors.ink, size: 19),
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
  );
}

class _DuoLeaderboard extends StatelessWidget {
  const _DuoLeaderboard({required this.scores, required this.title});
  final List<Map<String, Object?>> scores;
  final String title;

  @override
  Widget build(BuildContext context) {
    final sorted = List<Map<String, Object?>>.from(scores)
      ..sort(
        (a, b) => (b['score'] as int? ?? 0).compareTo(a['score'] as int? ?? 0),
      );
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TurmoraColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: TurmoraColors.muted,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 7),
          for (var index = 0; index < sorted.length; index++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 23,
                    height: 23,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: TurmoraColors.yellow.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _rankOf(sorted, index).toString(),
                      style: const TextStyle(
                        color: TurmoraColors.yellow,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      sorted[index]['name'] as String? ?? 'Jogador',
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    (sorted[index]['score'] as int? ?? 0).toString(),
                    style: const TextStyle(
                      color: TurmoraColors.yellow,
                      fontSize: 14,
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

  int _rankOf(List<Map<String, Object?>> sorted, int index) {
    final score = sorted[index]['score'] as int? ?? 0;
    return sorted
            .where((entry) => (entry['score'] as int? ?? 0) > score)
            .length +
        1;
  }
}

/// Entrada suave (subida + fade) das opções e revelações, com atraso
/// opcional para efeito em cascata.
class _DuoEntrance extends StatelessWidget {
  const _DuoEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });
  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 420) + delay,
    curve: Curves.easeOutCubic,
    builder: (context, value, child) {
      final total = 420 + delay.inMilliseconds;
      final progress = delay == Duration.zero
          ? value
          : ((value * total - delay.inMilliseconds) / 420)
                .clamp(0.0, 1.0)
                .toDouble();
      return Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - progress)),
          child: child,
        ),
      );
    },
    child: child,
  );
}

class _DuoWaiting extends StatelessWidget {
  const _DuoWaiting({required this.title, required this.message});
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.055),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: TurmoraColors.border),
    ),
    child: Row(
      children: [
        const Icon(Icons.hourglass_top, color: TurmoraColors.yellow, size: 23),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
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
