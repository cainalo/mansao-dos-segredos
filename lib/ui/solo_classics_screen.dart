/// Jogos individuais clássicos da Turmora, com capas vetoriais e progresso local.
library;

// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/quiz_content.dart';
import '../game/valedorn_story.dart';
import '../game/word_content.dart';
import '../multiplayer/board_games_adapter.dart';
import 'multiplayer_entry.dart';

const _sBg = Color(0xFF121927);
const _sPanel = Color(0xFF202D40);
const _sPaper = Color(0xFFF4EBDD);
const _sMuted = Color(0xFFB9C2CD);
const _sGold = Color(0xFFE0B86F);

class SoloClassicsScreen extends StatelessWidget {
  const SoloClassicsScreen({super.key});
  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _sBg,
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded, color: _sPaper),
              ),
              const Expanded(
                child: Text(
                  'JOGOS INDIVIDUAIS',
                  style: TextStyle(
                    color: _sGold,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ),
              const Icon(Icons.sports_esports_rounded, color: _sGold),
            ],
          ),
          Container(
            height: 155,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF293B56),
                  Color(0xFF172336),
                  Color(0xFF342A36),
                ],
              ),
              border: Border.all(color: _sGold.withValues(alpha: .4)),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _SoloShelfPainter()),
                ),
                const Positioned(
                  left: 17,
                  top: 17,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SEU PRÓXIMO\nDESAFIO COMEÇA AQUI',
                        style: TextStyle(
                          color: _sPaper,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Quiz, aventura, memória e palavras.',
                        style: TextStyle(color: _sMuted, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                const Positioned(
                  left: 17,
                  bottom: 12,
                  child: _SoloTag('PROGRESSO SALVO NO APARELHO'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 19),
          const Text(
            'ESCOLHA UM JOGO',
            style: TextStyle(
              color: _sGold,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          _SoloCard(
            title: 'Quiz de Conhecimento',
            subtitle: 'Categorias, rodadas, pontuação e recordes.',
            meta: '10 CATEGORIAS · 8 PERGUNTAS POR RODADA',
            tone: 0,
            onTap: () => _open(context, const SoloQuizScreen()),
          ),
          const SizedBox(height: 11),
          _SoloCard(
            title: 'Crônicas de Valedorn',
            subtitle: 'RPG de história: escolhas, aliados, combate e finais.',
            meta: 'AVENTURA · 5 CAPÍTULOS · ESCOLHAS COM CONSEQUÊNCIA',
            tone: 1,
            onTap: () => _open(context, const SoloRpgScreen()),
          ),
          const SizedBox(height: 11),
          _SoloCard(
            title: 'Memória',
            subtitle: 'Encontre os pares com o menor número de movimentos.',
            meta: '6 A 10 PARES · RECORDE POR NÍVEL',
            tone: 2,
            onTap: () => _open(context, const SoloMemoryScreen()),
          ),
          const SizedBox(height: 11),
          _SoloCard(
            title: 'Palavra Oculta',
            subtitle: 'Descubra a palavra usando a pista e suas tentativas.',
            meta: 'RODADAS · DICAS · PONTUAÇÃO',
            tone: 3,
            onTap: () => _open(context, const SoloWordScreen()),
          ),
          const SizedBox(height: 11),
          _SoloCard(
            title: 'Perfil Secreto',
            subtitle:
                'Resolva enigmas de pessoas, lugares e objetos usando pistas.',
            meta: 'DEDUÇÃO · PISTAS PROGRESSIVAS · RECORDES',
            tone: 2,
            onTap: () => _open(context, const SoloProfileScreen()),
          ),
        ],
      ),
    ),
  );
}

class _SoloTag extends StatelessWidget {
  const _SoloTag(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .28),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: _sGold,
        fontSize: 7,
        fontWeight: FontWeight.w900,
        letterSpacing: 1,
      ),
    ),
  );
}

class _SoloCard extends StatelessWidget {
  const _SoloCard({
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.tone,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final String meta;
  final int tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xFFE2A64D),
      Color(0xFF9D8BC6),
      Color(0xFF65B6B0),
      Color(0xFFE17C67),
    ];
    final color = colors[tone];
    return Material(
      color: _sPanel,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: color.withValues(alpha: .5)),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 100,
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                  child: CustomPaint(painter: _SoloCoverPainter(kind: tone)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 11, 13, 12),
                child: Row(
                  children: [
                    Icon(
                      [
                        Icons.quiz_rounded,
                        Icons.shield_rounded,
                        Icons.grid_view_rounded,
                        Icons.spellcheck_rounded,
                      ][tone],
                      color: color,
                      size: 25,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: _sPaper,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: _sMuted,
                              fontSize: 10,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            meta,
                            style: TextStyle(
                              color: color,
                              fontSize: 7,
                              fontWeight: FontWeight.w900,
                              letterSpacing: .6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: _sMuted),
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

class _SoloShelfPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    const colors = [
      Color(0xFFBD8E56),
      Color(0xFF5A7D90),
      Color(0xFF82719D),
      Color(0xFFB56F62),
    ];
    for (var i = 0; i < colors.length; i++) {
      final x = size.width * .63 + i * 21;
      p.color = colors[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 28 + (i % 2) * 9, 15, 100),
          const Radius.circular(3),
        ),
        p,
      );
    }
    canvas.drawCircle(
      Offset(size.width * .88, 42),
      34,
      Paint()..color = _sGold.withValues(alpha: .22),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SoloCoverPainter extends CustomPainter {
  _SoloCoverPainter({required this.kind});
  final int kind;
  @override
  void paint(Canvas canvas, Size size) {
    const palettes = [
      [Color(0xFF5B371E), Color(0xFFBD7839)],
      [Color(0xFF252340), Color(0xFF6F5F91)],
      [Color(0xFF164A52), Color(0xFF3F958F)],
      [Color(0xFF5F2E36), Color(0xFFBD6757)],
    ];
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: palettes[kind],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );
    if (kind == 0) {
      final gold = Paint()..color = const Color(0xFFFFD67C);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width * .72, 18, 34, 38),
          const Radius.circular(7),
        ),
        gold,
      );
      canvas.drawRect(Rect.fromLTWH(size.width * .79, 56, 18, 8), gold);
      canvas.drawRect(Rect.fromLTWH(size.width * .75, 64, 26, 5), gold);
      for (var i = 0; i < 4; i++) {
        final x = size.width * .43 + i * 21;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, 73, 16, 17),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFFFFF2DD),
        );
      }
    } else if (kind == 1) {
      final mountain = Path()
        ..moveTo(size.width * .4, 94)
        ..lineTo(size.width * .62, 12)
        ..lineTo(size.width * .82, 94)
        ..close();
      canvas.drawPath(mountain, Paint()..color = const Color(0xFFAAA1C4));
      final stone = Paint()..color = const Color(0xFFD7C6A4);
      canvas.drawRect(Rect.fromLTWH(size.width * .69, 43, 50, 48), stone);
      for (var i = 0; i < 3; i++) {
        canvas.drawRect(
          Rect.fromLTWH(size.width * .69 + i * 18, 30, 11, 19),
          stone,
        );
      }
      canvas.drawLine(
        Offset(size.width * .54, 26),
        Offset(size.width * .54, 83),
        Paint()
          ..color = const Color(0xFFF0E0C3)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    } else if (kind == 2) {
      for (var i = 0; i < 6; i++) {
        final x = size.width * .62 + (i % 3) * 32.0;
        final y = 13.0 + (i ~/ 3) * 37.0;
        final card = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, 25.0, 29.0),
          const Radius.circular(4),
        );
        canvas.drawRRect(
          card,
          Paint()
            ..color = i.isEven
                ? const Color(0xFFF4EBDD)
                : const Color(0xFFCFDAD4),
        );
        canvas.drawCircle(
          Offset(x + 12.5, y + 14),
          5,
          Paint()..color = const Color(0xFF5E8880),
        );
      }
    } else {
      for (var i = 0; i < 6; i++) {
        final x = size.width * .57 + (i % 3) * 31.0;
        final y = 13.0 + (i ~/ 3) * 37.0;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, 25.0, 29.0),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFFF4EBDD),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SoloCoverPainter oldDelegate) =>
      oldDelegate.kind != kind;
}

class SoloQuizScreen extends StatefulWidget {
  const SoloQuizScreen({super.key});
  @override
  State<SoloQuizScreen> createState() => _SoloQuizScreenState();
}

class _SoloQuizScreenState extends State<SoloQuizScreen> {
  String? _category;
  List<QuizQuestion> _questions = [];
  int _round = 0;
  int _score = 0;
  int _streak = 0;
  int _record = 0;
  int? _answer;
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        setState(() => _record = p.getInt('turmora_quiz_record_v2') ?? 0);
      }
    });
  }

  void _start(String category) {
    final deck = buildQuizDeck(count: 8, random: Random(), category: category);
    setState(() {
      _category = category;
      _questions = [for (final entry in deck) entry.question];
      _round = 0;
      _score = 0;
      _streak = 0;
      _answer = null;
      _answered = false;
    });
  }

  void _choose(int index) {
    if (_answered) return;
    setState(() {
      _answer = index;
      _answered = true;
      if (index == _questions[_round].answer) {
        _score += _questions[_round].basePoints + min(30, _streak * 10);
        _streak++;
      } else {
        _streak = 0;
      }
    });
  }

  Future<void> _next() async {
    if (_round == _questions.length - 1) {
      final prefs = await SharedPreferences.getInstance();
      if (_score > _record) {
        await prefs.setInt('turmora_quiz_record_v2', _score);
        _record = _score;
      }
      if (mounted) setState(() => _round = _questions.length);
      return;
    }
    setState(() {
      _round++;
      _answer = null;
      _answered = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final finished =
        _category != null &&
        _questions.isNotEmpty &&
        _round == _questions.length;
    final q = _category != null && !finished ? _questions[_round] : null;
    return Scaffold(
      backgroundColor: _sBg,
      appBar: AppBar(
        backgroundColor: _sBg,
        foregroundColor: _sPaper,
        title: const Text('Quiz de Conhecimento'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_category == null) ...[
              const _QuizArt(),
              const SizedBox(height: 15),
              const Text(
                'ESCOLHA UMA CATEGORIA',
                style: TextStyle(
                  color: _sGold,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              for (final category in quizBank.keys)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _CategoryRow(
                    label: category,
                    onTap: () => _start(category),
                  ),
                ),
              const SizedBox(height: 7),
              _SoloButton(
                label: 'Disputar online com outras pessoas',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        MultiplayerEntryScreen(adapter: QuizClassicoAdapter()),
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Text(
                'Recorde pessoal: $_record pontos',
                style: const TextStyle(color: _sMuted, fontSize: 11),
              ),
            ] else if (finished) ...[
              const _QuizArt(),
              const SizedBox(height: 15),
              const Text(
                'RODADA CONCLUÍDA',
                style: TextStyle(color: _sGold, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 7),
              Text(
                '$_score pontos',
                style: const TextStyle(
                  color: _sPaper,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'Recorde: $_record pontos',
                style: const TextStyle(color: _sMuted),
              ),
              const SizedBox(height: 14),
              _SoloButton(
                label: 'Jogar novamente',
                onTap: () => _start(_category!),
              ),
              const SizedBox(height: 8),
              _SoloButton(
                label: 'Trocar categoria',
                quiet: true,
                onTap: () => setState(() => _category = null),
              ),
            ] else if (q != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _category!.toUpperCase(),
                      style: const TextStyle(
                        color: _sGold,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    'QUESTÃO ' +
                        (_round + 1).toString() +
                        '/' +
                        _questions.length.toString(),
                    style: const TextStyle(color: _sMuted, fontSize: 9),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (_round + 1) / _questions.length,
                backgroundColor: _sPanel,
                color: _sGold,
                minHeight: 5,
              ),
              const SizedBox(height: 12),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 360),
                switchInCurve: Curves.easeOutBack,
                child: SizedBox(
                  key: ValueKey<String>(_category! + _round.toString()),
                  height: 112,
                  width: double.infinity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CustomPaint(
                      painter: _QuizQuestionScenePainter(
                        category: _category!,
                        variant: _round,
                        prompt: q.prompt,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 13),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _sPanel,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _sGold.withValues(alpha: .35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PONTOS  $_score     SEQUÊNCIA  $_streak     VALE  ${q.basePoints} PTS',
                      style: const TextStyle(
                        color: _sGold,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 13),
                    Text(
                      q.prompt,
                      style: const TextStyle(
                        color: _sPaper,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < q.options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _AnswerOption(
                    label: q.options[i],
                    letter: String.fromCharCode(65 + i),
                    chosen: _answer == i,
                    right: _answered && i == q.answer,
                    wrong: _answered && _answer == i && i != q.answer,
                    onTap: () => _choose(i),
                  ),
                ),
              if (_answered) ...[
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: _sPanel,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _answer == q.answer
                            ? 'RESPOSTA CERTA'
                            : 'NÃO FOI DESSA VEZ',
                        style: const TextStyle(
                          color: _sGold,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        q.fact,
                        style: const TextStyle(
                          color: _sPaper,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _SoloButton(
                        label: _round == _questions.length - 1
                            ? 'Ver resultado'
                            : 'Próxima questão',
                        onTap: _next,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _QuizArt extends StatelessWidget {
  const _QuizArt();
  @override
  Widget build(BuildContext context) => Container(
    height: 112,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: const LinearGradient(
        colors: [Color(0xFF694522), Color(0xFFB97836), Color(0xFF4B3431)],
      ),
    ),
    child: CustomPaint(
      painter: _TrophyPainter(),
      child: const SizedBox.expand(),
    ),
  );
}

class _QuizQuestionScenePainter extends CustomPainter {
  _QuizQuestionScenePainter({
    required this.category,
    required this.variant,
    required this.prompt,
  });
  final String category;
  final int variant;
  final String prompt;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final base = category == 'História'
        ? const Color(0xFF55402F)
        : category == 'Ciência'
        ? const Color(0xFF244B65)
        : category == 'Geografia'
        ? const Color(0xFF245B58)
        : category == 'Cultura e artes'
        ? const Color(0xFF74436B)
        : category == 'Literatura'
        ? const Color(0xFF5B493C)
        : category == 'Cinema e TV'
        ? const Color(0xFF433A66)
        : category == 'Matemática e lógica'
        ? const Color(0xFF34516D)
        : category == 'Natureza e animais'
        ? const Color(0xFF315B45)
        : category == 'Esportes'
        ? const Color(0xFF365B4D)
        : const Color(0xFF5B4A36);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [base, base.withValues(alpha: .72), const Color(0xFF172233)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );

    final cx = size.width * .76;
    final cy = size.height * .52;
    final p = Paint()..isAntiAlias = true;

    if (category == 'História') {
      p.color = const Color(0xFFD6BE91);
      canvas.drawRect(Rect.fromLTWH(cx - 48, cy + 15, 100, 9), p);
      canvas.drawRect(Rect.fromLTWH(cx - 42, cy - 42, 10, 58), p);
      canvas.drawRect(Rect.fromLTWH(cx - 5, cy - 42, 10, 58), p);
      canvas.drawRect(Rect.fromLTWH(cx + 32, cy - 42, 10, 58), p);
      final roof = Path()
        ..moveTo(cx - 55, cy - 42)
        ..lineTo(cx, cy - 70)
        ..lineTo(cx + 58, cy - 42)
        ..close();
      canvas.drawPath(roof, Paint()..color = const Color(0xFFEBD9B5));
      p.color = const Color(0xFFFFD477);
      canvas.drawCircle(Offset(cx - 67, cy - 47), 5, p);
    } else if (category == 'Ciência') {
      p.color = const Color(0xFF8DD5E7);
      for (var i = 0; i < 3; i++) {
        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(i * 1.05);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 120, height: 42),
          Paint()
            ..color = p.color.withValues(alpha: .8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
        canvas.restore();
      }
      canvas.drawCircle(
        Offset(cx, cy),
        10,
        Paint()..color = const Color(0xFFFFD477),
      );
      canvas.drawCircle(
        Offset(cx + 59, cy - 10),
        5,
        Paint()..color = const Color(0xFFE6A6B4),
      );
      canvas.drawCircle(
        Offset(cx - 51, cy + 20),
        5,
        Paint()..color = const Color(0xFFB8E6A5),
      );
    } else if (category == 'Geografia') {
      p.color = const Color(0xFF9BD4C0);
      canvas.drawCircle(
        Offset(cx, cy),
        49,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: 24, height: 96),
        p,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: 95, height: 31),
        p,
      );
      canvas.drawLine(Offset(cx - 48, cy), Offset(cx + 48, cy), p);
      p.style = PaintingStyle.fill;
      final continent = Path()
        ..moveTo(cx - 24, cy - 25)
        ..lineTo(cx - 3, cy - 39)
        ..lineTo(cx + 18, cy - 20)
        ..lineTo(cx + 11, cy + 2)
        ..lineTo(cx - 7, cy + 16)
        ..lineTo(cx - 24, cy - 2)
        ..close();
      canvas.drawPath(continent, Paint()..color = const Color(0xFF477C61));
    } else if (category == 'Cultura e artes') {
      p.color = const Color(0xFFFFE6C2);
      canvas.drawCircle(Offset(cx, cy), 43, p);
      canvas.drawCircle(Offset(cx + 30, cy + 31), 17, Paint()..color = base);
      const colors = [
        Color(0xFFE97B70),
        Color(0xFFFFD477),
        Color(0xFF78C7B7),
        Color(0xFF9D8BE0),
        Color(0xFF8DC1E0),
      ];
      for (var i = 0; i < colors.length; i++) {
        final a = -2.8 + i * .75;
        canvas.drawCircle(
          Offset(cx + cos(a) * 24, cy + sin(a) * 24),
          8,
          Paint()..color = colors[i],
        );
      }
      p.color = const Color(0xFFB98C59);
      p.strokeWidth = 7;
      p.strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx + 47, cy - 29), Offset(cx + 73, cy - 58), p);
    } else if (category == 'Literatura') {
      p.color = const Color(0xFFFFE9C8);
      final left = Path()
        ..moveTo(cx, cy - 34)
        ..quadraticBezierTo(cx - 42, cy - 53, cx - 76, cy - 34)
        ..lineTo(cx - 76, cy + 38)
        ..quadraticBezierTo(cx - 35, cy + 20, cx, cy + 43)
        ..close();
      final right = Path()
        ..moveTo(cx, cy - 34)
        ..quadraticBezierTo(cx + 42, cy - 53, cx + 76, cy - 34)
        ..lineTo(cx + 76, cy + 38)
        ..quadraticBezierTo(cx + 35, cy + 20, cx, cy + 43)
        ..close();
      canvas.drawPath(left, p);
      canvas.drawPath(right, p);
      p.color = const Color(0xFF86664A);
      p.strokeWidth = 2;
      for (var i = 0; i < 3; i++) {
        canvas.drawLine(
          Offset(cx - 60, cy - 16 + i * 16),
          Offset(cx - 12, cy - 16 + i * 16),
          p,
        );
        canvas.drawLine(
          Offset(cx + 12, cy - 16 + i * 16),
          Offset(cx + 60, cy - 16 + i * 16),
          p,
        );
      }
      canvas.drawLine(Offset(cx, cy - 33), Offset(cx, cy + 41), p);
    } else if (category == 'Cinema e TV') {
      p.color = const Color(0xFFFFE9C8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + 8), width: 133, height: 73),
          const Radius.circular(8),
        ),
        p,
      );
      p.color = const Color(0xFF34304C);
      canvas.drawRect(Rect.fromLTWH(cx - 66, cy - 46, 132, 26), p);
      for (var i = 0; i < 4; i++) {
        final x = cx - 54 + i * 34;
        final path = Path()
          ..moveTo(x, cy - 46)
          ..lineTo(x + 18, cy - 46)
          ..lineTo(x + 7, cy - 20)
          ..lineTo(x - 11, cy - 20)
          ..close();
        canvas.drawPath(path, Paint()..color = const Color(0xFFFFD477));
      }
      p.color = const Color(0xFFB95D66);
      canvas.drawCircle(Offset(cx, cy + 8), 20, p);
    } else if (category == 'Matemática e lógica') {
      p.color = const Color(0xFFFFD477);
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4;
      canvas.drawCircle(Offset(cx, cy), 42, p);
      final triangle = Path()
        ..moveTo(cx, cy - 53)
        ..lineTo(cx + 49, cy + 35)
        ..lineTo(cx - 49, cy + 35)
        ..close();
      canvas.drawPath(
        triangle,
        Paint()
          ..color = const Color(0xFF91D3D0)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, cy), width: 37, height: 37),
        Paint()
          ..color = const Color(0xFFE8B6D4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      p.style = PaintingStyle.fill;
    } else if (category == 'Natureza e animais') {
      final trunk = Paint()..color = const Color(0xFF9D7046);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + 19), width: 17, height: 57),
          const Radius.circular(5),
        ),
        trunk,
      );
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(
          Offset(cx - 23 + i * 23, cy - 21 - (i == 1 ? 16 : 0)),
          27,
          Paint()..color = const Color(0xFF8BC17E),
        );
      }
      p.color = const Color(0xFFFFD477);
      canvas.drawCircle(Offset(cx + 66, cy - 36), 12, p);
      canvas.drawCircle(
        Offset(cx + 62, cy - 40),
        2,
        Paint()..color = const Color(0xFF385843),
      );
    } else if (category == 'Esportes') {
      p.color = const Color(0xFF9BD5A1);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: 138, height: 85),
          const Radius.circular(15),
        ),
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      canvas.drawCircle(Offset(cx, cy), 24, p);
      canvas.drawLine(Offset(cx, cy - 41), Offset(cx, cy + 41), p);
      p.style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(cx + 54, cy - 26),
        17,
        Paint()..color = const Color(0xFFFFD477),
      );
    } else {
      p.color = const Color(0xFFFFD477);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + 14), width: 105, height: 56),
          const Radius.circular(9),
        ),
        p,
      );
      p.color = const Color(0xFF8E5E37);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy - 9), width: 91, height: 24),
          const Radius.circular(8),
        ),
        p,
      );
      p.color = const Color(0xFFFFF0C8);
      canvas.drawCircle(Offset(cx, cy + 14), 9, p);
      for (var i = 0; i < 5; i++) {
        canvas.drawCircle(
          Offset(
            size.width * (.54 + i * .09),
            size.height * (.2 + (i % 2) * .13),
          ),
          3,
          Paint()..color = const Color(0xFFFFE7A4),
        );
      }
    }

    // Um pequeno objeto muda com o enunciado para aproximar a arte do tema da pergunta.
    final subject = prompt.toLowerCase();
    final objectCenter = Offset(size.width * .16, size.height * .68);
    final objectPaint = Paint()..isAntiAlias = true;
    if (subject.contains('oceano') ||
        subject.contains('rio') ||
        subject.contains('mar')) {
      objectPaint
        ..color = const Color(0xFF9BD5E8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      for (var i = 0; i < 3; i++) {
        final wave = Path()
          ..moveTo(objectCenter.dx - 25, objectCenter.dy - 10 + i * 9)
          ..quadraticBezierTo(
            objectCenter.dx - 12,
            objectCenter.dy - 19 + i * 9,
            objectCenter.dx,
            objectCenter.dy - 10 + i * 9,
          )
          ..quadraticBezierTo(
            objectCenter.dx + 13,
            objectCenter.dy - 1 + i * 9,
            objectCenter.dx + 25,
            objectCenter.dy - 10 + i * 9,
          );
        canvas.drawPath(wave, objectPaint);
      }
    } else if (subject.contains('livro') ||
        subject.contains('romance') ||
        subject.contains('escritor')) {
      objectPaint.color = const Color(0xFFFFE9C8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: objectCenter, width: 48, height: 36),
          const Radius.circular(5),
        ),
        objectPaint,
      );
      objectPaint
        ..color = const Color(0xFF87664B)
        ..strokeWidth = 2;
      canvas.drawLine(
        Offset(objectCenter.dx, objectCenter.dy - 17),
        Offset(objectCenter.dx, objectCenter.dy + 17),
        objectPaint,
      );
      for (var i = 0; i < 2; i++) {
        canvas.drawLine(
          Offset(objectCenter.dx - 18, objectCenter.dy - 6 + i * 10),
          Offset(objectCenter.dx - 4, objectCenter.dy - 6 + i * 10),
          objectPaint,
        );
        canvas.drawLine(
          Offset(objectCenter.dx + 4, objectCenter.dy - 6 + i * 10),
          Offset(objectCenter.dx + 18, objectCenter.dy - 6 + i * 10),
          objectPaint,
        );
      }
    } else if (subject.contains('filme') ||
        subject.contains('série') ||
        subject.contains('saga') ||
        subject.contains('cinema')) {
      objectPaint.color = const Color(0xFFFFE9C8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: objectCenter, width: 49, height: 33),
          const Radius.circular(5),
        ),
        objectPaint,
      );
      objectPaint.color = const Color(0xFF37314D);
      canvas.drawRect(
        Rect.fromCenter(
          center: objectCenter.translate(0, -13),
          width: 49,
          height: 8,
        ),
        objectPaint,
      );
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(
          Offset(objectCenter.dx - 15 + i * 15, objectCenter.dy - 13),
          2,
          Paint()..color = const Color(0xFFFFD477),
        );
      }
    } else if (subject.contains('animal') ||
        subject.contains('mamífero') ||
        subject.contains('abelh') ||
        subject.contains('felino') ||
        subject.contains('borboleta')) {
      objectPaint.color = const Color(0xFFFFD477);
      canvas.drawCircle(objectCenter, 18, objectPaint);
      canvas.drawCircle(
        objectCenter.translate(-7, -4),
        3,
        Paint()..color = const Color(0xFF364338),
      );
      canvas.drawCircle(
        objectCenter.translate(7, -4),
        3,
        Paint()..color = const Color(0xFF364338),
      );
      final muzzle = Path()
        ..moveTo(objectCenter.dx - 6, objectCenter.dy + 5)
        ..lineTo(objectCenter.dx + 6, objectCenter.dy + 5)
        ..lineTo(objectCenter.dx, objectCenter.dy + 12)
        ..close();
      canvas.drawPath(muzzle, Paint()..color = const Color(0xFF8A6550));
    } else if (subject.contains('planeta') ||
        subject.contains('espaço') ||
        subject.contains('estrela')) {
      objectPaint.color = const Color(0xFF82B7E6);
      canvas.drawCircle(objectCenter, 16, objectPaint);
      objectPaint
        ..color = const Color(0xFFFFD477)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawOval(
        Rect.fromCenter(center: objectCenter, width: 57, height: 18),
        objectPaint,
      );
      canvas.drawCircle(
        objectCenter.translate(-27, -12),
        3,
        Paint()..color = const Color(0xFFFFE7A4),
      );
    } else if (subject.contains('número') ||
        subject.contains('ângulo') ||
        subject.contains('raiz') ||
        subject.contains('triângulo')) {
      objectPaint
        ..color = const Color(0xFFBBDCEB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      final shape = Path()
        ..moveTo(objectCenter.dx, objectCenter.dy - 22)
        ..lineTo(objectCenter.dx + 21, objectCenter.dy + 17)
        ..lineTo(objectCenter.dx - 21, objectCenter.dy + 17)
        ..close();
      canvas.drawPath(shape, objectPaint);
    } else {
      objectPaint.color = const Color(0xFFFFD477);
      for (var i = 0; i < 3 + (variant % 3); i++) {
        canvas.drawCircle(
          Offset(
            objectCenter.dx - 20 + i * 13,
            objectCenter.dy - (i.isEven ? 12 : 0),
          ),
          i.isEven ? 3 : 2,
          objectPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QuizQuestionScenePainter oldDelegate) =>
      oldDelegate.category != category ||
      oldDelegate.variant != variant ||
      oldDelegate.prompt != prompt;
}

class _TrophyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()..color = const Color(0xFFFFD77B);
    final cx = size.width * .78;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 25, 20, 50, 43),
        const Radius.circular(7),
      ),
      gold,
    );
    canvas.drawArc(
      Rect.fromLTWH(cx - 39, 24, 23, 30),
      1.5,
      3,
      false,
      Paint()
        ..color = gold.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawArc(
      Rect.fromLTWH(cx + 16, 24, 23, 30),
      4.6,
      3,
      false,
      Paint()
        ..color = gold.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawRect(Rect.fromLTWH(cx - 8, 63, 16, 16), gold);
    canvas.drawRect(Rect.fromLTWH(cx - 20, 79, 40, 6), gold);
    for (var i = 0; i < 4; i++) {
      final x = size.width * .4 + i * 30;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 75, 23, 23),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFFFFF2DD),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: _sPanel,
    borderRadius: BorderRadius.circular(11),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            const Icon(Icons.stars_rounded, color: _sGold, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: _sPaper,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _sMuted),
          ],
        ),
      ),
    ),
  );
}

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({
    required this.label,
    required this.letter,
    required this.onTap,
    this.chosen = false,
    this.right = false,
    this.wrong = false,
  });
  final String label;
  final String letter;
  final VoidCallback onTap;
  final bool chosen, right, wrong;
  @override
  Widget build(BuildContext context) {
    final color = right
        ? const Color(0xFF78B88C)
        : wrong
        ? const Color(0xFFD87869)
        : chosen
        ? _sGold
        : const Color(0xFF667A92);
    return Material(
      color: const Color(0xFF253348),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: color, width: chosen || right ? 2 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 27,
                height: 27,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  letter,
                  style: TextStyle(color: color, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: _sPaper,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (right)
                const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF78B88C),
                ),
              if (wrong)
                const Icon(Icons.cancel_rounded, color: Color(0xFFD87869)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoloButton extends StatelessWidget {
  const _SoloButton({
    required this.label,
    required this.onTap,
    this.quiet = false,
  });
  final String label;
  final VoidCallback onTap;
  final bool quiet;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: quiet
        ? OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              foregroundColor: _sPaper,
              side: const BorderSide(color: _sMuted),
            ),
            child: Text(label.toUpperCase()),
          )
        : FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              backgroundColor: _sGold,
              foregroundColor: _sBg,
            ),
            child: Text(label.toUpperCase()),
          ),
  );
}

class SoloRpgScreen extends StatefulWidget {
  const SoloRpgScreen({super.key});
  @override
  State<SoloRpgScreen> createState() => _SoloRpgScreenState();
}

class _SoloRpgScreenState extends State<SoloRpgScreen> {
  // [nome, local, vida, ataque]. Balanceado por simulação: com a estratégia
  // simples (especial sempre que possível) a vitória é provável, mas o
  // golpe pesado a cada 3 turnos e a vida que não se renova entre capítulos
  // punem quem nunca defende nem usa poção. A campanha narrativa
  // (valedorn_story.dart) insere estes quatro combates nos capítulos
  // 1, 2, 4 e 5; o capítulo 3 é a vila, sem combate.
  static const _enemies = [
    ['Saqueador das Cinzas', 'Estrada de Valedorn', '46', '11'],
    ['Lobo de Vidro', 'Bosque dos Sussurros', '64', '14'],
    ['Guardião Oco', 'Cripta de Marfim', '84', '17'],
    ['Cavaleiro da Brasa', 'Fortaleza do Eclipse', '120', '21'],
  ];
  static const _potionPrice = 15;
  String? _class;
  int _hp = 100, _energy = 5, _enemyHp = 46, _xp = 0, _gold = 0, _potions = 2;
  int _battleBeat = 0;
  int _turnInBattle = 0;
  int _lastEnemyIndex = 0;
  bool _won = false, _lost = false, _guarding = false;
  String _log = 'Escolha sua classe para começar a aventura.';
  ValedornStoryState _story = ValedornStoryState();

  ValedornNode get _node => _story.node;
  int get _chapter => _node.chapter - 1;
  int get _enemyIndex => _node.enemyIndex ?? _lastEnemyIndex;
  int get _maxHp => _class == 'Guardião'
      ? 125
      : _class == 'Arcanista'
      ? 90
      : 105;
  int get _maxEnergy => _class == 'Arcanista' ? 8 : 5;
  int get _basicDamage => _class == 'Guardião'
      ? 23
      : _class == 'Arcanista'
      ? 17
      : 20;
  int get _specialCost => _class == 'Batedor' ? 3 : 2;
  int get _specialDamage => _class == 'Arcanista'
      ? 42
      : _class == 'Guardião'
      ? 35
      : 38;
  int get _level => 1 + (_xp ~/ 60);
  int get _levelBonus => (_level - 1) * 2;
  bool get _heavyIncoming =>
      _node.kind == ValedornNodeKind.combat &&
      !_won &&
      !_lost &&
      (_turnInBattle + 1) % 3 == 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('turmora_classic_rpg');
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        final savedClass = data['class'] as String?;
        _class = const ['Guardião', 'Arcanista', 'Batedor'].contains(savedClass)
            ? savedClass
            : null;
        final savedStory = data['story'];
        if (savedStory is Map<String, dynamic>) {
          _story = ValedornStoryState.fromJson(savedStory);
        } else {
          // Save antigo (só combate, 4 capítulos): retoma no combate ou no
          // desfecho equivalente da campanha narrativa.
          final oldChapter = ((data['chapter'] as num?)?.toInt() ?? 0)
              .clamp(0, 3)
              .toInt();
          const combatNodes = [
            'c1_combate',
            'c2_combate',
            'c4_combate',
            'c5_combate',
          ];
          const afterNodes = [
            'c1_desfecho',
            'c2_desfecho',
            'c4_desfecho',
            'c5_final',
          ];
          _story = ValedornStoryState(
            nodeId: data['won'] == true
                ? afterNodes[oldChapter]
                : combatNodes[oldChapter],
          );
        }
        _lastEnemyIndex =
            ((data['enemyIndex'] as num?)?.toInt() ?? _node.enemyIndex ?? 0)
                .clamp(0, 3)
                .toInt();
        _hp = ((data['hp'] as num?)?.toInt() ?? _maxHp)
            .clamp(0, _maxHp)
            .toInt();
        _energy = ((data['energy'] as num?)?.toInt() ?? 5)
            .clamp(0, _maxEnergy)
            .toInt();
        _enemyHp = ((data['enemy'] as num?)?.toInt() ?? 46)
            .clamp(0, int.parse(_enemies[_enemyIndex][2]))
            .toInt();
        _xp = max(0, (data['xp'] as num?)?.toInt() ?? 0);
        _gold = max(0, (data['gold'] as num?)?.toInt() ?? 0);
        _potions = max(0, (data['potions'] as num?)?.toInt() ?? 2);
        _battleBeat = max(0, (data['battleBeat'] as num?)?.toInt() ?? 0);
        _turnInBattle = max(0, (data['turnInBattle'] as num?)?.toInt() ?? 0);
        _guarding = data['guarding'] == true;
        _lost = data['lost'] == true || (_class != null && _hp <= 0);
        _won =
            !_lost &&
            data['won'] == true &&
            _node.kind == ValedornNodeKind.combat;
        _log = data['log'] as String? ?? _log;
      });
    } catch (_) {
      // Save ilegível ou indisponível: começa uma aventura nova.
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'turmora_classic_rpg',
        jsonEncode({
          'class': _class,
          'chapter': _chapter,
          'enemyIndex': _enemyIndex,
          'hp': _hp,
          'energy': _energy,
          'enemy': _enemyHp,
          'xp': _xp,
          'gold': _gold,
          'potions': _potions,
          'battleBeat': _battleBeat,
          'turnInBattle': _turnInBattle,
          'guarding': _guarding,
          'won': _won,
          'lost': _lost,
          'log': _log,
          'story': _story.toJson(),
        }),
      );
    } catch (_) {
      // Sem persistência disponível, a aventura segue em memória.
    }
  }

  /// Entra num nó da história: prepara combate, descanso entre capítulos
  /// (+15 de vida e +2 de energia, como no avanço original) e o cue de som.
  void _enterNode(String nodeId, {required int fromChapter}) {
    _story.nodeId = nodeId;
    final node = _node;
    if (node.chapter > fromChapter) {
      _hp = min(_maxHp, _hp + 15);
      _energy = min(_maxEnergy, _energy + 2);
    }
    _won = false;
    _lost = false;
    _guarding = false;
    _battleBeat++;
    if (node.kind == ValedornNodeKind.combat) {
      _lastEnemyIndex = node.enemyIndex ?? 0;
      _enemyHp = int.parse(_enemies[_lastEnemyIndex][2]);
      _turnInBattle = 0;
      _log = valedornCombatContexts[_lastEnemyIndex].intro;
      emitValedornCue(ValedornCue.combatStart, node.id);
    } else if (node.kind == ValedornNodeKind.ending) {
      emitValedornCue(ValedornCue.ending, node.id);
    } else {
      emitValedornCue(ValedornCue.scene, node.id);
    }
  }

  Future<void> _newHero(String hero) async {
    setState(() {
      _class = hero;
      _story = ValedornStoryState();
      _hp = hero == 'Guardião'
          ? 125
          : hero == 'Arcanista'
          ? 90
          : 105;
      _energy = hero == 'Arcanista' ? 8 : 5;
      _enemyHp = 46;
      _lastEnemyIndex = 0;
      _xp = 0;
      _gold = 0;
      _potions = 2;
      _battleBeat = 0;
      _turnInBattle = 0;
      _guarding = false;
      _won = false;
      _lost = false;
      _log = 'A névoa cobre a estrada de Valedorn.';
      emitValedornCue(ValedornCue.scene, _story.nodeId);
    });
    await _save();
  }

  Future<void> _choose(ValedornChoice choice) async {
    if (_class == null) return;
    final fromChapter = _node.chapter;
    final levelBefore = _level;
    setState(() {
      final applied = _story.choose(choice.id);
      if (applied == null) return;
      final effects = applied.effects;
      _gold = max(0, _gold + effects.gold);
      _potions = max(0, _potions + effects.potions);
      _hp = (_hp + effects.heal).clamp(1, _maxHp).toInt();
      _energy = (_energy + effects.energy).clamp(0, _maxEnergy).toInt();
      _xp = max(0, _xp + effects.xp);
      if (_level > levelBefore) {
        _story.lastConsequence =
            (_story.lastConsequence ?? '') +
            '\n\n' +
            valedornGrowthLine(_class!, _level);
      }
      emitValedornCue(ValedornCue.choice, applied.id);
      _enterNode(_story.nodeId, fromChapter: fromChapter);
    });
    await _save();
  }

  Future<void> _continueAfterVictory() async {
    final next = _node.nextOnVictory;
    if (!_won || next == null) return;
    final fromChapter = _node.chapter;
    setState(() => _enterNode(next, fromChapter: fromChapter));
    await _save();
  }

  Future<void> _perform(String kind) async {
    if (_class == null || _won || _lost) return;
    if (_node.kind != ValedornNodeKind.combat) return;
    final enemy = _enemies[_enemyIndex];
    final context = valedornCombatContexts[_enemyIndex];
    final levelBefore = _level;
    setState(() {
      var damage = 0;
      if (kind == 'potion') {
        if (_potions <= 0 || _hp >= _maxHp) {
          _log =
              'Você não tem poções disponíveis ou já está com a vida completa.';
          return;
        }
        final heal = min(38, _maxHp - _hp);
        _hp += heal;
        _potions--;
        _log =
            'Você quebrou o selo da poção e recuperou ' +
            heal.toString() +
            ' pontos de vida.';
      } else if (kind == 'guard') {
        _guarding = true;
        _energy = min(_maxEnergy, _energy + 2);
        _log = 'Você ergueu a guarda. O próximo golpe será amortecido e sua energia se recompõe.';
      } else {
        if (kind == 'special') {
          if (_energy < _specialCost) {
            _log = 'Energia insuficiente. Use um ataque básico ou recupere energia defendendo.';
            return;
          }
          _energy -= _specialCost;
          damage = _specialDamage + _levelBonus + Random().nextInt(7);
          _log = _class == 'Arcanista'
              ? 'Você desenhou um selo arcano no ar. A explosão atingiu o inimigo.'
              : _class == 'Guardião'
              ? 'Você avançou com um golpe pesado de escudo e espada.'
              : 'Você encontrou uma abertura e executou um ataque preciso.';
        } else {
          damage = _basicDamage + _levelBonus + Random().nextInt(7);
          _energy = min(_maxEnergy, _energy + 1);
          _log = _class == 'Arcanista'
              ? 'Você lançou um projétil de energia contra o inimigo.'
              : _class == 'Guardião'
              ? 'Você avançou protegendo o flanco e atingiu o inimigo.'
              : 'Você disparou rapidamente e recuou para uma posição segura.';
        }
        _enemyHp = max(0, _enemyHp - damage);
        _log += ' Dano causado: ' + damage.toString() + '.';
      }
      _battleBeat++;
      _turnInBattle++;
      if (_enemyHp <= 0) {
        _won = true;
        _guarding = false;
        final xpReward = 35 + (_enemyIndex * 20);
        final goldReward = 12 + (_enemyIndex * 9);
        _xp += xpReward;
        _gold += goldReward;
        _log +=
            ' ' +
            context.victory +
            ' Você recebeu ' +
            xpReward.toString() +
            ' XP e ' +
            goldReward.toString() +
            ' moedas.';
        if (_level > levelBefore) {
          _log += ' ' + valedornGrowthLine(_class!, _level);
        }
        emitValedornCue(ValedornCue.victory, _node.id);
      } else {
        final heavy = _turnInBattle % 3 == 0;
        var rawDamage = max(4, int.parse(enemy[3]) - Random().nextInt(4));
        if (heavy) rawDamage = (rawDamage * 1.8).round();
        final dodged = _class == 'Batedor' && Random().nextDouble() < 0.20;
        final received = dodged
            ? 0
            : _guarding
            ? max(2, (rawDamage / 2).ceil())
            : rawDamage;
        _hp = max(0, _hp - received);
        _log += dodged
            ? ' O inimigo contra-atacou' +
                  (heavy ? ' com ' + context.heavyName : '') +
                  ', mas você se esquivou.'
            : _guarding
            ? ' O inimigo contra-atacou' +
                  (heavy ? ' com ' + context.heavyName : '') +
                  ', mas sua guarda reduziu o dano para ' +
                  received.toString() +
                  '.'
            : ' O inimigo contra-atacou' +
                  (heavy ? ' com ' + context.heavyName : '') +
                  ' e causou ' +
                  received.toString() +
                  ' de dano.';
        _guarding = false;
        if (_hp <= 0) {
          _lost = true;
          _log += ' ' + context.defeat;
          emitValedornCue(ValedornCue.defeat, _node.id);
        } else if (_heavyIncoming) {
          emitValedornCue(ValedornCue.heavyTelegraph, _node.id);
        }
      }
    });
    await _save();
  }

  Future<void> _reset() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('turmora_classic_rpg');
    } catch (_) {}
    if (mounted) {
      setState(() {
        _class = null;
        _story = ValedornStoryState();
        _hp = 100;
        _energy = 5;
        _enemyHp = 46;
        _lastEnemyIndex = 0;
        _xp = 0;
        _gold = 0;
        _potions = 2;
        _battleBeat = 0;
        _turnInBattle = 0;
        _guarding = false;
        _won = false;
        _lost = false;
        _log = 'Escolha sua classe para começar a aventura.';
      });
    }
  }

  Future<void> _buyPotion() async {
    if (_gold < _potionPrice) return;
    setState(() {
      _gold -= _potionPrice;
      _potions++;
      _log =
          'Você comprou uma poção por ' +
          _potionPrice.toString() +
          ' moedas. Poções: ' +
          _potions.toString() +
          '.';
    });
    await _save();
  }

  Widget _sceneArt() {
    final node = _node;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      child: SizedBox(
        key: ValueKey<String>(
          _class == null
              ? 'class-select'
              : node.id + '-' + _battleBeat.toString(),
        ),
        height: 205,
        width: double.infinity,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                _class == null
                    ? 'assets/images/valedorn/estrada-cinzas.webp'
                    : node.image,
                fit: BoxFit.cover,
                cacheWidth: 960,
                errorBuilder: (context, error, stackTrace) => CustomPaint(
                  painter: _class == null
                      ? _RpgArtPainter()
                      : _RpgBattlePainter(
                          heroClass: _class!,
                          chapter: _enemyIndex,
                          beat: _battleBeat,
                          guarding: _guarding,
                        ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xCC121927)],
                    stops: [0.45, 1],
                  ),
                ),
              ),
              if (_class != null)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 11,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CAPÍTULO ' +
                            node.chapter.toString() +
                            ' DE 5 · ' +
                            node.place.toUpperCase(),
                        style: const TextStyle(
                          color: _sGold,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        node.title,
                        style: const TextStyle(
                          color: _sPaper,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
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

  Widget _choiceCard(ValedornChoice choice) {
    final lockedByFlag =
        choice.requiresFlag != null && !_story.has(choice.requiresFlag!);
    final lockedByGold =
        choice.effects.gold < 0 && _gold < -choice.effects.gold;
    final locked = lockedByFlag || lockedByGold;
    final detail = lockedByFlag
        ? (choice.lockedDetail ?? choice.detail)
        : lockedByGold
        ? 'Moedas insuficientes: custa ' +
              (-choice.effects.gold).toString() +
              ' e você tem ' +
              _gold.toString() +
              '.'
        : choice.detail;
    final summary = choice.effects.summary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Opacity(
        opacity: locked ? 0.45 : 1,
        child: Material(
          color: _sPanel,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: locked ? null : () => _choose(choice),
            borderRadius: BorderRadius.circular(13),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: _sGold.withValues(alpha: .35)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    locked ? Icons.lock_rounded : Icons.auto_stories_rounded,
                    color: _sGold,
                    size: 20,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          choice.label,
                          style: const TextStyle(
                            color: _sPaper,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          detail,
                          style: const TextStyle(
                            color: _sMuted,
                            fontSize: 10,
                            height: 1.4,
                          ),
                        ),
                        if (summary.isNotEmpty && !locked) ...[
                          const SizedBox(height: 5),
                          Text(
                            summary,
                            style: const TextStyle(
                              color: _sGold,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: _sMuted,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _storyCard() {
    final node = _node;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF29374B),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _sGold.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_story.lastConsequence != null &&
              node.kind != ValedornNodeKind.ending) ...[
            Text(
              _story.lastConsequence!,
              style: const TextStyle(
                color: Color(0xFFE8D9B8),
                fontSize: 11,
                height: 1.5,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 10),
            const Divider(color: Color(0x33E0B86F), height: 1),
            const SizedBox(height: 10),
          ],
          if (node.speaker != null) ...[
            Text(
              node.speaker!.toUpperCase(),
              style: const TextStyle(
                color: _sGold,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 5),
          ],
          Text(
            valedornNodeText(node, _story, level: _level),
            style: const TextStyle(color: _sPaper, fontSize: 12, height: 1.55),
          ),
        ],
      ),
    );
  }

  Widget _endingCard() {
    final ending = valedornEnding(
      _story,
      heroClass: _class!,
      level: _level,
      hpRatio: _hp / _maxHp,
      potions: _potions,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF29374B),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _sGold.withValues(alpha: .45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ending.title,
            style: const TextStyle(
              color: _sPaper,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          for (final paragraph in ending.paragraphs) ...[
            Text(
              paragraph,
              style: const TextStyle(
                color: _sPaper,
                fontSize: 12,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 9),
          ],
          const Divider(color: Color(0x33E0B86F), height: 1),
          const SizedBox(height: 10),
          Text(
            'Classificação da crônica: ' + ending.rank,
            style: const TextStyle(
              color: _sGold,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Caminho de ' +
                _story.dominantVirtue +
                ' · Compaixão ' +
                _story.compaixao.toString() +
                ' · Coragem ' +
                _story.coragem.toString() +
                ' · Astúcia ' +
                _story.astucia.toString() +
                '\nVida restante: ' +
                _hp.toString() +
                '/' +
                _maxHp.toString() +
                ' · Poções: ' +
                _potions.toString() +
                ' · Ouro: ' +
                _gold.toString() +
                ' · Nível ' +
                _level.toString(),
            style: const TextStyle(color: _sMuted, fontSize: 10, height: 1.5),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enemy = _enemies[_enemyIndex];
    final node = _node;
    return Scaffold(
      backgroundColor: _sBg,
      appBar: AppBar(
        backgroundColor: _sBg,
        foregroundColor: _sPaper,
        title: const Text('Crônicas de Valedorn'),
        actions: [
          if (_class != null)
            IconButton(
              onPressed: _reset,
              icon: const Icon(Icons.restart_alt_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sceneArt(),
            const SizedBox(height: 13),
            if (_class == null) ...[
              const Text(
                'A BRASA QUE NÃO APAGA',
                style: TextStyle(
                  color: _sGold,
                  fontWeight: FontWeight.w900,
                  fontSize: 10,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Há sete dias o Sino Maior calou e a névoa de cinzas apaga as estradas de Valedorn — e as memórias de quem as percorria. Você leva a carta selada da Irmã Sálvia por cinco lugares, decide quem ajuda, quem poupa e em quem confia, e enfrenta o Cavaleiro da Brasa na Fortaleza do Eclipse. Suas escolhas voltam: aliados, reputação e finais diferentes.',
                style: TextStyle(color: _sPaper, fontSize: 12, height: 1.55),
              ),
              const SizedBox(height: 12),
              const Text(
                'ESCOLHA SUA CLASSE',
                style: TextStyle(
                  color: _sGold,
                  fontWeight: FontWeight.w900,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Cinco capítulos de história e combate por turnos. A cada 3 turnos o inimigo prepara um golpe pesado: Defender reduz o dano pela metade. Entre capítulos você recupera 15 de vida; o ouro compra poções e o XP sobe seu nível (+2 de dano por nível) — e muda como Valedorn te chama.',
                style: TextStyle(color: _sMuted, fontSize: 10, height: 1.45),
              ),
              const SizedBox(height: 10),
              _ClassChoice(
                name: 'Guardião',
                desc: '125 de vida, ataque firme e especial barato. O mais resistente.',
                icon: Icons.shield_rounded,
                tap: () => _newHero('Guardião'),
              ),
              _ClassChoice(
                name: 'Arcanista',
                desc: '90 de vida, 8 de energia e o especial mais forte. Frágil, mas devastador.',
                icon: Icons.auto_awesome_rounded,
                tap: () => _newHero('Arcanista'),
              ),
              _ClassChoice(
                name: 'Batedor',
                desc: '105 de vida e 20% de chance de se esquivar de cada contra-ataque.',
                icon: Icons.bolt_rounded,
                tap: () => _newHero('Batedor'),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      valedornLevelTitle(_class!, _level).toUpperCase(),
                      style: const TextStyle(
                        color: _sGold,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  Text(
                    (_class! + ' · Nível ' + _level.toString()).toUpperCase(),
                    style: const TextStyle(
                      color: _sMuted,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  _RpgMeter(
                    label: 'VIDA',
                    value: _hp.toString() + '/' + _maxHp.toString(),
                    color: const Color(0xFFE47A73),
                  ),
                  const SizedBox(width: 7),
                  _RpgMeter(
                    label: 'ENERGIA',
                    value: _energy.toString() + '/' + _maxEnergy.toString(),
                    color: const Color(0xFF80B9D5),
                  ),
                  const SizedBox(width: 7),
                  _RpgMeter(
                    label: 'OURO',
                    value: _gold.toString(),
                    color: _sGold,
                  ),
                  const SizedBox(width: 7),
                  _RpgMeter(
                    label: 'POÇÕES',
                    value: _potions.toString(),
                    color: const Color(0xFF9FD3A8),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Compaixão ' +
                    _story.compaixao.toString() +
                    ' · Coragem ' +
                    _story.coragem.toString() +
                    ' · Astúcia ' +
                    _story.astucia.toString() +
                    (_story.allies.isEmpty
                        ? ''
                        : ' · Aliados: ' + _story.allies.join(', ')),
                style: const TextStyle(
                  color: _sMuted,
                  fontSize: 9,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 11),
              if (node.kind == ValedornNodeKind.ending) ...[
                _endingCard(),
                const SizedBox(height: 12),
                _SoloButton(label: 'Jogar outra aventura', onTap: _reset),
              ] else if (node.kind == ValedornNodeKind.choice) ...[
                _storyCard(),
                const SizedBox(height: 13),
                const Text(
                  'O QUE VOCÊ FAZ?',
                  style: TextStyle(
                    color: _sGold,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: 9),
                for (final choice in node.choices) _choiceCard(choice),
                if (_gold >= _potionPrice) ...[
                  const SizedBox(height: 2),
                  _SoloButton(
                    label:
                        'Comprar poção por ' +
                        _potionPrice.toString() +
                        ' moedas (ouro: ' +
                        _gold.toString() +
                        ')',
                    onTap: _buyPotion,
                  ),
                ],
              ] else ...[
                _storyCard(),
                const SizedBox(height: 11),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _sPanel,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _won
                            ? 'Vitória'
                            : _lost
                            ? 'Você caiu em combate'
                            : enemy[0],
                        style: const TextStyle(
                          color: _sPaper,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        child: Text(
                          _log,
                          key: ValueKey<String>(_log),
                          style: const TextStyle(
                            color: _sMuted,
                            fontSize: 11,
                            height: 1.45,
                          ),
                        ),
                      ),
                      if (!_won && !_lost) ...[
                        const SizedBox(height: 12),
                        if (_heavyIncoming) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4A2E2A),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: const Color(0xFFC96E63),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Color(0xFFF0A49B),
                                  size: 16,
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    valedornCombatContexts[_enemyIndex]
                                        .heavyWarning,
                                    style: const TextStyle(
                                      color: Color(0xFFF3D9D2),
                                      fontSize: 10,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'VIDA DO INIMIGO',
                                style: TextStyle(
                                  color: _sMuted,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            Text(
                              _enemyHp.toString() + '/' + enemy[2],
                              style: const TextStyle(
                                color: _sPaper,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        LinearProgressIndicator(
                          value: _enemyHp / int.parse(enemy[2]),
                          backgroundColor: const Color(0xFF4A3B48),
                          color: const Color(0xFFC96E63),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (_lost)
                  _SoloButton(
                    label: 'Tentar novamente',
                    onTap: () => _newHero(_class!),
                  )
                else if (_won)
                  Column(
                    children: [
                      _SoloButton(
                        label: 'Continuar a história',
                        onTap: _continueAfterVictory,
                      ),
                      if (_gold >= _potionPrice) ...[
                        const SizedBox(height: 8),
                        _SoloButton(
                          label:
                              'Comprar poção por ' +
                              _potionPrice.toString() +
                              ' moedas (ouro: ' +
                              _gold.toString() +
                              ')',
                          onTap: _buyPotion,
                        ),
                      ],
                    ],
                  )
                else
                  Row(
                    children: [
                      _RpgAction(
                        label: 'Ataque',
                        icon: Icons.flash_on_rounded,
                        detail:
                            (_basicDamage + _levelBonus).toString() +
                            '–' +
                            (_basicDamage + _levelBonus + 6).toString() +
                            ' dano',
                        tap: () => _perform('attack'),
                      ),
                      const SizedBox(width: 5),
                      _RpgAction(
                        label: 'Especial',
                        icon: Icons.auto_awesome_rounded,
                        detail: _specialCost.toString() + ' energia',
                        enabled: _energy >= _specialCost,
                        tap: () => _perform('special'),
                      ),
                      const SizedBox(width: 5),
                      _RpgAction(
                        label: 'Defender',
                        icon: Icons.shield_rounded,
                        detail: '+2 energia',
                        tap: () => _perform('guard'),
                      ),
                      const SizedBox(width: 5),
                      _RpgAction(
                        label: 'Poção',
                        icon: Icons.local_drink_rounded,
                        detail: _potions.toString() + ' restantes',
                        enabled: _potions > 0 && _hp < _maxHp,
                        tap: () => _perform('potion'),
                      ),
                    ],
                  ),
              ],
              const SizedBox(height: 10),
              Text(
                'Nível ' +
                    _level.toString() +
                    ' · ' +
                    _xp.toString() +
                    ' XP' +
                    (_levelBonus > 0
                        ? ' · +' + _levelBonus.toString() + ' de dano'
                        : ' · próximo nível aos 60 XP') +
                    ' · Progresso e escolhas salvos no aparelho',
                style: const TextStyle(color: _sMuted, fontSize: 10),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClassChoice extends StatelessWidget {
  const _ClassChoice({
    required this.name,
    required this.desc,
    required this.icon,
    required this.tap,
  });
  final String name, desc;
  final IconData icon;
  final VoidCallback tap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: _sPanel,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Icon(icon, color: _sGold, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: _sPaper,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      desc,
                      style: const TextStyle(color: _sMuted, fontSize: 9),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _sMuted),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RpgMeter extends StatelessWidget {
  const _RpgMeter({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label, value;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: _sPanel,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: _sMuted,
              fontSize: 7,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    ),
  );
}

class _RpgAction extends StatelessWidget {
  const _RpgAction({
    required this.label,
    required this.icon,
    required this.detail,
    required this.tap,
    this.enabled = true,
  });
  final String label, detail;
  final IconData icon;
  final VoidCallback tap;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Opacity(
      opacity: enabled ? 1 : 0.38,
      child: Material(
        color: const Color(0xFF2B3B50),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: enabled ? tap : null,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 5),
            child: Column(
              children: [
                Icon(icon, color: _sGold, size: 20),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: const TextStyle(
                    color: _sPaper,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  detail,
                  style: const TextStyle(color: _sMuted, fontSize: 7),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _RpgArtPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF39485B), Color(0xFF131C2B)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(rect),
    );
    final hills = Path()
      ..moveTo(0, size.height * .8)
      ..lineTo(size.width * .18, size.height * .35)
      ..lineTo(size.width * .36, size.height * .8)
      ..lineTo(size.width * .55, size.height * .2)
      ..lineTo(size.width * .8, size.height * .8)
      ..lineTo(size.width, size.height * .43)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(hills, Paint()..color = const Color(0xFF242D3D));
    final stone = Paint()..color = const Color(0xFFD7C6A4);
    final x = size.width * .68;
    canvas.drawRect(Rect.fromLTWH(x, 60, 72, 74), stone);
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(Rect.fromLTWH(x + i * 25, 43, 14, 25), stone);
    }
    canvas.drawCircle(
      Offset(size.width * .3, size.height * .47),
      12,
      Paint()..color = const Color(0xFFC9B99D),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * .26, size.height * .55, 28, 53),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFC9B99D),
    );
    canvas.drawLine(
      Offset(size.width * .39, size.height * .59),
      Offset(size.width * .48, size.height * .31),
      Paint()
        ..color = _sGold
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RpgBattlePainter extends CustomPainter {
  _RpgBattlePainter({
    required this.heroClass,
    required this.chapter,
    required this.beat,
    required this.guarding,
  });

  final String heroClass;
  final int chapter;
  final int beat;
  final bool guarding;

  void _drawHero(Canvas canvas, Size size, Offset center) {
    final p = Paint()..isAntiAlias = true;
    final outfit = heroClass == 'Guardião'
        ? const Color(0xFF557B8E)
        : heroClass == 'Arcanista'
        ? const Color(0xFF8060A6)
        : const Color(0xFF66865D);
    p.color = guarding
        ? const Color(0xFF9FD3E5).withValues(alpha: .45)
        : outfit.withValues(alpha: .65);
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(0, 53), width: 68, height: 12),
      p,
    );
    p.color = guarding ? const Color(0xFF8EC8DD) : outfit;
    final cloak = Path()
      ..moveTo(center.dx - 18, center.dy + 4)
      ..lineTo(center.dx + 18, center.dy + 4)
      ..lineTo(center.dx + 32, center.dy + 58)
      ..lineTo(center.dx - 33, center.dy + 58)
      ..close();
    canvas.drawPath(cloak, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center.translate(0, 26), width: 37, height: 43),
        const Radius.circular(10),
      ),
      p,
    );
    p.strokeWidth = 9;
    p.strokeCap = StrokeCap.round;
    canvas.drawLine(center.translate(-12, 42), center.translate(-19, 65), p);
    canvas.drawLine(center.translate(12, 42), center.translate(20, 65), p);
    p.color = const Color(0xFFDAB18E);
    canvas.drawCircle(center, 12, p);
    p.color = const Color(0xFF382B38);
    canvas.drawArc(
      Rect.fromCenter(center: center.translate(0, -5), width: 29, height: 22),
      3.1,
      3.2,
      false,
      Paint()
        ..color = p.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    if (heroClass == 'Guardião') {
      p.color = const Color(0xFFC7D1D7);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center.translate(29, 29),
            width: 22,
            height: 36,
          ),
          const Radius.circular(5),
        ),
        p,
      );
      p.color = _sGold;
      canvas.drawLine(
        center.translate(24, 5),
        center.translate(44, -43),
        p..strokeWidth = 4,
      );
    } else if (heroClass == 'Arcanista') {
      p.color = const Color(0xFFB9A1E6);
      canvas.drawCircle(center.translate(34, 3), 8, p);
      canvas.drawLine(
        center.translate(27, 17),
        center.translate(42, -35),
        Paint()
          ..color = const Color(0xFFB98B65)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    } else {
      p.color = const Color(0xFFE0D2B0);
      canvas.drawLine(
        center.translate(19, 18),
        center.translate(54, -9),
        p..strokeWidth = 4,
      );
      canvas.drawCircle(
        center.translate(54, -9),
        5,
        Paint()..color = const Color(0xFFE0D2B0),
      );
    }
    if (guarding) {
      p.color = const Color(0xFFB6E9F2).withValues(alpha: .65);
      p.style = PaintingStyle.stroke;
      p.strokeWidth = 3;
      canvas.drawArc(
        Rect.fromCircle(center: center.translate(0, 26), radius: 49),
        4.1,
        1.9,
        false,
        p,
      );
      p.style = PaintingStyle.fill;
    }
  }

  void _drawEnemy(Canvas canvas, Size size, Offset center) {
    final p = Paint()..isAntiAlias = true;
    final color = chapter == 0
        ? const Color(0xFF9C6459)
        : chapter == 1
        ? const Color(0xFF879B94)
        : chapter == 2
        ? const Color(0xFF9BA7B0)
        : const Color(0xFFB95F45);
    p.color = color.withValues(alpha: .35);
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(0, 53), width: 76, height: 13),
      p,
    );
    if (chapter == 1) {
      p.color = color;
      canvas.drawOval(
        Rect.fromCenter(
          center: center.translate(-5, 25),
          width: 75,
          height: 34,
        ),
        p,
      );
      canvas.drawCircle(center.translate(27, 4), 18, p);
      p.strokeWidth = 8;
      p.strokeCap = StrokeCap.round;
      canvas.drawLine(center.translate(-25, 39), center.translate(-39, 58), p);
      canvas.drawLine(center.translate(14, 39), center.translate(34, 56), p);
      p.color = const Color(0xFFE7DDAE);
      canvas.drawLine(
        center.translate(28, -3),
        center.translate(39, -19),
        p..strokeWidth = 5,
      );
      canvas.drawCircle(
        center.translate(32, 1),
        3,
        Paint()..color = const Color(0xFFE56E66),
      );
    } else {
      p.color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center.translate(0, 30),
            width: 52,
            height: 53,
          ),
          const Radius.circular(12),
        ),
        p,
      );
      canvas.drawCircle(center.translate(0, 0), 20, p);
      p.strokeWidth = 10;
      p.strokeCap = StrokeCap.round;
      canvas.drawLine(center.translate(-17, 22), center.translate(-34, 46), p);
      canvas.drawLine(center.translate(17, 22), center.translate(35, 45), p);
      if (chapter == 2) {
        p.color = const Color(0xFFE4DDD0);
        canvas.drawCircle(center.translate(-7, 1), 4, p);
        canvas.drawCircle(center.translate(8, 1), 4, p);
        canvas.drawLine(
          center.translate(-9, 12),
          center.translate(9, 12),
          Paint()
            ..color = const Color(0xFF443D42)
            ..strokeWidth = 3,
        );
      } else {
        p.color = const Color(0xFFFFD477);
        canvas.drawLine(
          center.translate(22, 16),
          center.translate(41, -30),
          p..strokeWidth = 5,
        );
        final flame = Path()
          ..moveTo(center.dx + 33, center.dy - 31)
          ..quadraticBezierTo(
            center.dx + 52,
            center.dy - 55,
            center.dx + 45,
            center.dy - 70,
          )
          ..quadraticBezierTo(
            center.dx + 22,
            center.dy - 52,
            center.dx + 33,
            center.dy - 31,
          )
          ..close();
        canvas.drawPath(flame, Paint()..color = const Color(0xFFE77A4D));
      }
    }
    p.color = const Color(0xFFFFD477);
    canvas.drawCircle(center.translate(-7, -1), 3, p);
    canvas.drawCircle(center.translate(8, -1), 3, p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: chapter == 0
              ? const [Color(0xFF695244), Color(0xFF1B2734)]
              : chapter == 1
              ? const [Color(0xFF355848), Color(0xFF182531)]
              : chapter == 2
              ? const [Color(0xFF53556A), Color(0xFF1C2230)]
              : const [Color(0xFF7C4537), Color(0xFF211D2D)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(rect),
    );

    final moon = Paint()
      ..color = const Color(0xFFFFDFA0).withValues(alpha: .82);
    canvas.drawCircle(Offset(size.width * .78, size.height * .22), 24, moon);
    final ridge = Path()
      ..moveTo(0, size.height * .74)
      ..lineTo(size.width * .18, size.height * .38)
      ..lineTo(size.width * .36, size.height * .74)
      ..lineTo(size.width * .54, size.height * .31)
      ..lineTo(size.width * .76, size.height * .74)
      ..lineTo(size.width, size.height * .42)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      ridge,
      Paint()..color = const Color(0xFF202B37).withValues(alpha: .85),
    );

    final ground = Paint()..color = const Color(0xFF171F2B);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * .78, size.width, size.height * .22),
      ground,
    );

    final heroCenter = Offset(size.width * .28, size.height * .49);
    final enemyCenter = Offset(size.width * .75, size.height * .48);
    _drawHero(canvas, size, heroCenter);
    _drawEnemy(canvas, size, enemyCenter);

    final slash = Paint()
      ..color = const Color(0xFFFFE4A4)
          .withValues(alpha: beat.isEven ? .85 : .35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    if (beat > 0 && beat.isOdd) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(size.width * .53, size.height * .49),
          width: 58,
          height: 46,
        ),
        -.7,
        1.6,
        false,
        slash,
      );
      canvas.drawCircle(
        Offset(size.width * .54, size.height * .38),
        3,
        Paint()..color = const Color(0xFFFFD477),
      );
      canvas.drawCircle(
        Offset(size.width * .58, size.height * .53),
        2.5,
        Paint()..color = const Color(0xFFFFE9C2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RpgBattlePainter oldDelegate) =>
      oldDelegate.heroClass != heroClass ||
      oldDelegate.chapter != chapter ||
      oldDelegate.beat != beat ||
      oldDelegate.guarding != guarding;
}

class SoloProfileScreen extends StatefulWidget {
  const SoloProfileScreen({super.key});

  @override
  State<SoloProfileScreen> createState() => _SoloProfileScreenState();
}

class _SoloProfileScreenState extends State<SoloProfileScreen> {
  final TextEditingController _guessController = TextEditingController();
  late List<PerfilSecretoCard> _deck;
  int _round = 0;
  int _clueIndex = 0;
  int _score = 0;
  int _record = 0;
  bool _solved = false;
  bool _revealed = false;
  bool _guessUsed = false;
  String _feedback = 'Leia a pista e descubra o perfil.';

  PerfilSecretoCard get _card => _deck[_round];
  bool get _roundDone => _solved || _revealed;
  int get _pointsAvailable => max(0, 20 - (_clueIndex + 1));

  @override
  void initState() {
    super.initState();
    _deck = PerfilSecretoAdapter.cards.toList()..shuffle(Random());
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) {
        setState(() => _record = prefs.getInt('turmora_profile_record') ?? 0);
      }
    });
  }

  @override
  void dispose() {
    _guessController.dispose();
    super.dispose();
  }

  String _normalize(String value) {
    var result = value.toLowerCase().trim();
    const substitutions = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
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
    };
    for (final entry in substitutions.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    return result
        .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceFirst(RegExp(r'^(o|a|os|as|um|uma) '), '');
  }

  void _submit() {
    if (_roundDone || _guessUsed || _guessController.text.trim().isEmpty) {
      return;
    }
    final candidate = _normalize(_guessController.text);
    final correct =
        candidate == _normalize(_card.answer) ||
        _card.aliases.any((alias) => candidate == _normalize(alias));
    setState(() {
      if (correct) {
        _solved = true;
        _score += _pointsAvailable;
        _feedback =
            'Você acertou com ' +
            (_clueIndex + 1).toString() +
            (_clueIndex == 0 ? ' pista' : ' pistas') +
            ' e ganhou ' +
            _pointsAvailable.toString() +
            ' pontos.';
      } else {
        _guessUsed = true;
        _feedback =
            'Não era esse perfil. Revele outra pista para tentar novamente.';
      }
      _guessController.clear();
    });
  }

  void _nextClue() {
    if (_roundDone || !_guessUsed && _clueIndex > 0) {
      // A primeira pista é liberada automaticamente. Nas seguintes, o jogador
      // confirma que deseja abrir outra etapa do enigma.
    }
    if (_roundDone) return;
    setState(() {
      if (_clueIndex + 1 >= _card.clues.length) {
        _revealed = true;
        _feedback =
            'As vinte pistas foram usadas. Confira a resposta e avance.';
      } else {
        _clueIndex++;
        _guessUsed = false;
        _feedback =
            'Nova pista revelada. Agora o acerto vale ' +
            _pointsAvailable.toString() +
            ' pontos.';
      }
      _guessController.clear();
    });
  }

  Future<void> _nextRound() async {
    if (_round == 7) {
      final prefs = await SharedPreferences.getInstance();
      if (_score > _record) {
        await prefs.setInt('turmora_profile_record', _score);
        _record = _score;
      }
      if (!mounted) return;
      setState(() => _round = 8);
      return;
    }
    setState(() {
      _round++;
      _clueIndex = 0;
      _solved = false;
      _revealed = false;
      _guessUsed = false;
      _feedback = 'Novo perfil. Comece com a primeira pista.';
    });
  }

  void _restart() {
    setState(() {
      _deck = PerfilSecretoAdapter.cards.toList()..shuffle(Random());
      _round = 0;
      _clueIndex = 0;
      _score = 0;
      _solved = false;
      _revealed = false;
      _guessUsed = false;
      _feedback = 'Leia a pista e descubra o perfil.';
      _guessController.clear();
    });
  }

  Widget _cover({required bool reveal}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(19),
      child: SizedBox(
        height: 174,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (reveal)
              Image.network(
                _card.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const ColoredBox(
                  color: Color(0xFF29374A),
                  child: _SoloProfileArt(),
                ),
              )
            else
              const ColoredBox(
                color: Color(0xFF29374A),
                child: _SoloProfileArt(),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: .08),
                    Colors.black.withValues(alpha: .72),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 15,
              top: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .36),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: const Color(0xFFE0B86F).withValues(alpha: .65),
                  ),
                ),
                child: Text(
                  reveal ? 'ARQUIVO REVELADO' : 'ARQUIVO CONFIDENCIAL',
                  style: const TextStyle(
                    color: Color(0xFFFFD994),
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Categoria sim, tema não: o tema entregaria o perfil.
                  Text(
                    reveal ? _card.theme : _card.category,
                    style: const TextStyle(
                      color: Color(0xFFFFD994),
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    reveal ? _card.answer : 'Descubra o perfil oculto',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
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

  @override
  Widget build(BuildContext context) {
    final finished = _round >= 8;
    return Scaffold(
      backgroundColor: _sBg,
      appBar: AppBar(
        backgroundColor: _sBg,
        foregroundColor: _sPaper,
        title: const Text('Perfil Secreto'),
        actions: [
          IconButton(
            tooltip: 'Recomeçar',
            onPressed: _restart,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(15, 8, 15, 25),
          children: [
            if (finished) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _sPanel,
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(color: _sGold.withValues(alpha: .45)),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.workspace_premium_rounded,
                      color: _sGold,
                      size: 48,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'ARQUIVOS CONCLUÍDOS',
                      style: TextStyle(
                        color: _sGold,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _score.toString() + ' pontos',
                      style: const TextStyle(
                        color: _sPaper,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Recorde pessoal: ' + _record.toString(),
                      style: const TextStyle(color: _sMuted, fontSize: 11),
                    ),
                    const SizedBox(height: 16),
                    _SoloButton(label: 'Nova sequência', onTap: _restart),
                  ],
                ),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'PERFIL ' + (_round + 1).toString() + ' / 8',
                      style: const TextStyle(
                        color: _sGold,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  Text(
                    'PONTUAÇÃO  ' + _score.toString(),
                    style: const TextStyle(
                      color: _sMuted,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              _cover(reveal: _roundDone),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
                decoration: BoxDecoration(
                  color: _sPanel,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: _sGold.withValues(alpha: .3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.sell_outlined,
                          color: _sGold,
                          size: 17,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          _card.category,
                          style: const TextStyle(
                            color: _sGold,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '20 PISTAS',
                          style: const TextStyle(
                            color: _sMuted,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'PISTA ' +
                                (_clueIndex + 1).toString().padLeft(2, '0') +
                                ' / 20',
                            style: const TextStyle(
                              color: _sPaper,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Text(
                          _roundDone
                              ? (_solved
                                    ? '+' + _pointsAvailable.toString() + ' PTS'
                                    : '0 PTS')
                              : 'ACERTO AGORA: ' +
                                    _pointsAvailable.toString() +
                                    ' PTS',
                          style: const TextStyle(
                            color: _sGold,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (var index = 0; index < 20; index++)
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              height: 5,
                              margin: EdgeInsets.only(
                                right: index == 19 ? 0 : 3,
                              ),
                              decoration: BoxDecoration(
                                color: index <= _clueIndex
                                    ? _sGold
                                    : const Color(0xFF405168),
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      switchInCurve: Curves.easeOutCubic,
                      child: Container(
                        key: ValueKey('solo-clue-' + _clueIndex.toString()),
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2EBDD),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFD2B77C)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .12),
                              blurRadius: 9,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.article_outlined,
                                  color: Color(0xFF715D3E),
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'PISTA ATUAL',
                                  style: TextStyle(
                                    color: Color(0xFF715D3E),
                                    fontSize: 8,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '#' +
                                      (_clueIndex + 1).toString().padLeft(
                                        2,
                                        '0',
                                      ),
                                  style: const TextStyle(
                                    color: Color(0xFF715D3E),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _card.clues[_clueIndex],
                              style: const TextStyle(
                                color: Color(0xFF263243),
                                fontSize: 14,
                                height: 1.45,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_clueIndex > 0) ...[
                      const SizedBox(height: 7),
                      Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: const EdgeInsets.only(bottom: 4),
                          title: Text(
                            'Ver pistas anteriores (' +
                                _clueIndex.toString() +
                                ')',
                            style: const TextStyle(
                              color: _sMuted,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          iconColor: _sGold,
                          collapsedIconColor: _sGold,
                          children: [
                            for (var index = 0; index < _clueIndex; index++)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2C3D53),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (index + 1).toString().padLeft(2, '0'),
                                      style: const TextStyle(
                                        color: _sGold,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _card.clues[index],
                                        style: const TextStyle(
                                          color: _sPaper,
                                          fontSize: 10,
                                          height: 1.4,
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
                    if (_roundDone) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF314D45),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _solved
                                  ? Icons.check_circle_rounded
                                  : Icons.visibility_rounded,
                              color: const Color(0xFFB9E2C5),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _solved
                                    ? 'Você descobriu o perfil.'
                                    : 'Resposta revelada: ' + _card.answer,
                                style: const TextStyle(
                                  color: Color(0xFFF3EBDD),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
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
              const SizedBox(height: 11),
              if (!_roundDone && !_guessUsed) ...[
                TextField(
                  controller: _guessController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  maxLength: 80,
                  onSubmitted: (_) => _submit(),
                  style: const TextStyle(
                    color: _sPaper,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Quem ou o que é?',
                    hintStyle: const TextStyle(color: _sMuted, fontSize: 11),
                    counterText: '',
                    filled: true,
                    fillColor: _sPanel,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _SoloButton(label: 'Confirmar palpite', onTap: _submit),
              ],
              if (!_roundDone && _guessUsed) ...[
                const SizedBox(height: 2),
                _SoloButton(
                  label: _clueIndex == 19
                      ? 'Revelar resposta'
                      : 'Revelar próxima pista',
                  onTap: _nextClue,
                ),
              ],
              if (_roundDone) ...[
                _SoloButton(
                  label: _round == 7 ? 'Ver resultado final' : 'Próximo perfil',
                  onTap: _nextRound,
                ),
              ],
              const SizedBox(height: 9),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: Text(
                  _feedback,
                  key: ValueKey<String>(_feedback),
                  style: const TextStyle(
                    color: _sMuted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'REGRA: cada pista usada reduz em 1 ponto o valor do acerto. Um palpite por pista.',
                style: TextStyle(color: _sMuted, fontSize: 8, height: 1.35),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SoloProfileArt extends StatelessWidget {
  const _SoloProfileArt();

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      CustomPaint(painter: _SoloProfilePainter()),
      Positioned(
        right: 24,
        top: 18,
        child: Icon(
          Icons.fingerprint_rounded,
          size: 90,
          color: Colors.white.withValues(alpha: .07),
        ),
      ),
      const Positioned(
        left: 17,
        bottom: 23,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TURMORA · ARQUIVO 20',
              style: TextStyle(
                color: Color(0xFFFFD994),
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'QUEM SOU EU?',
              style: TextStyle(
                color: Color(0xFFF5EBD9),
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: -.5,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _SoloProfilePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    paint.color = const Color(0xFF344A62);
    canvas.drawCircle(
      Offset(size.width * .79, size.height * .33),
      size.height * .44,
      paint,
    );
    paint.color = const Color(0xFF6C5262).withValues(alpha: .75);
    canvas.drawCircle(
      Offset(size.width * .92, size.height * .88),
      size.height * .42,
      paint,
    );
    paint
      ..color = const Color(0xFFE1BF7D).withValues(alpha: .45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var index = 0; index < 5; index++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            size.width * (.57 + index * .045),
            size.height * (.1 + index * .09),
            size.width * .27,
            size.height * .52,
          ),
          const Radius.circular(7),
        ),
        paint,
      );
    }
    paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFFFD994);
    canvas.drawCircle(Offset(size.width * .79, size.height * .31), 4, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(Offset(size.width * .79, size.height * .31), 18, paint);
    canvas.drawLine(
      Offset(size.width * .82, size.height * .44),
      Offset(size.width * .91, size.height * .56),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SoloMemoryScreen extends StatefulWidget {
  const SoloMemoryScreen({super.key});
  @override
  State<SoloMemoryScreen> createState() => _SoloMemoryScreenState();
}

class _MemoryTile {
  const _MemoryTile(this.pair, this.icon);
  final int pair;
  final IconData icon;
}

class _SoloMemoryScreenState extends State<SoloMemoryScreen> {
  static const _icons = [
    Icons.key_rounded,
    Icons.anchor_rounded,
    Icons.diamond_rounded,
    Icons.bolt_rounded,
    Icons.pets_rounded,
    Icons.public_rounded,
    Icons.music_note_rounded,
    Icons.rocket_launch_rounded,
    Icons.favorite_rounded,
    Icons.eco_rounded,
  ];
  static const _iconNames = [
    'chave',
    'âncora',
    'diamante',
    'raio',
    'patinha',
    'globo',
    'nota musical',
    'foguete',
    'coração',
    'folha',
  ];
  static const _pairColors = [
    Color(0xFFB8860B),
    Color(0xFF2E6E8E),
    Color(0xFF7A4E9E),
    Color(0xFFC25E10),
    Color(0xFF8E4A2E),
    Color(0xFF2E7D6B),
    Color(0xFF9E3A5C),
    Color(0xFF3A5C9E),
    Color(0xFFC23A3A),
    Color(0xFF4A7D2E),
  ];
  static const _levels = [6, 8, 10];
  static const _teal = Color(0xFF65B6B0);

  int _pairs = 6;
  late List<_MemoryTile> _tiles;
  final Set<int> _matched = {};
  int? _first, _second;
  int _moves = 0, _record = 0;
  bool _lock = false;
  // Invalida esperas pendentes quando a partida reinicia no meio da virada.
  int _generation = 0;

  String get _recordKey =>
      _pairs == 6 ? 'turmora_memory_record' : 'turmora_memory_record_$_pairs';

  int get _columns => _pairs == 10 ? 5 : 4;
  int get _foundPairs => _matched.length ~/ 2;

  String get _rating {
    final ratio = _moves / _pairs;
    if (ratio <= 1.6) return 'Memória prodigiosa';
    if (ratio <= 2.2) return 'Excelente';
    if (ratio <= 3) return 'Muito bem';
    return 'Tabuleiro completo';
  }

  @override
  void initState() {
    super.initState();
    _tiles = _newDeck();
    _loadRecord();
  }

  Future<void> _loadRecord() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) setState(() => _record = prefs.getInt(_recordKey) ?? 0);
    } catch (_) {
      // Sem persistência disponível, joga sem recorde.
    }
  }

  List<_MemoryTile> _newDeck() {
    final list = <_MemoryTile>[
      for (var i = 0; i < _pairs; i++) ...[
        _MemoryTile(i, _icons[i]),
        _MemoryTile(i, _icons[i]),
      ],
    ]..shuffle(Random());
    return list;
  }

  void _restart() {
    setState(() {
      _generation++;
      _tiles = _newDeck();
      _matched.clear();
      _first = null;
      _second = null;
      _moves = 0;
      _lock = false;
    });
  }

  void _setLevel(int pairs) {
    if (pairs == _pairs) return;
    setState(() {
      _pairs = pairs;
      _record = 0;
    });
    _restart();
    _loadRecord();
  }

  Future<void> _tap(int index) async {
    if (_lock || _matched.contains(index) || _first == index) return;
    final generation = _generation;
    setState(() {
      if (_first == null) {
        _first = index;
      } else {
        _second = index;
        _moves++;
        _lock = true;
      }
    });
    if (_second == null) return;
    if (_tiles[_first!].pair == _tiles[_second!].pair) {
      // Pequena pausa para a virada da segunda carta ser vista.
      await Future<void>.delayed(const Duration(milliseconds: 260));
      if (!mounted || generation != _generation) return;
      setState(() {
        _matched.add(_first!);
        _matched.add(_second!);
        _first = null;
        _second = null;
        _lock = false;
      });
      if (_matched.length == _tiles.length) {
        try {
          final prefs = await SharedPreferences.getInstance();
          if (_record == 0 || _moves < _record) {
            await prefs.setInt(_recordKey, _moves);
            if (mounted && generation == _generation) {
              setState(() => _record = _moves);
            }
          }
        } catch (_) {}
      }
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (!mounted || generation != _generation) return;
      setState(() {
        _first = null;
        _second = null;
        _lock = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final complete = _matched.length == _tiles.length;
    return Scaffold(
      backgroundColor: _sBg,
      appBar: AppBar(
        backgroundColor: _sBg,
        foregroundColor: _sPaper,
        title: const Text('Memória'),
        actions: [
          IconButton(
            onPressed: _restart,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Embaralhar de novo',
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 132,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF164A52),
                            Color(0xFF1E3A44),
                            Color(0xFF12242E),
                          ],
                        ),
                      ),
                    ),
                    Image.asset(
                      'assets/images/solo-memoria/cena.webp',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) =>
                          const SizedBox.shrink(),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xB3121E24)],
                          stops: [0.4, 1],
                        ),
                      ),
                    ),
                    const Positioned(
                      left: 16,
                      right: 16,
                      bottom: 13,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'JOGO DA MEMÓRIA',
                            style: TextStyle(
                              color: _teal,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.6,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Encontre os pares.',
                            style: TextStyle(
                              color: _sPaper,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Vire duas cartas por vez. Par igual fica aberto; diferente, vira de volta.',
              style: TextStyle(color: _sMuted, fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final level in _levels) ...[
                  Expanded(
                    child: _MemoryLevelChip(
                      label: '$level pares',
                      selected: _pairs == level,
                      onTap: () => _setLevel(level),
                    ),
                  ),
                  if (level != _levels.last) const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'PARES ENCONTRADOS',
                    style: TextStyle(
                      color: _teal,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.3,
                    ),
                  ),
                ),
                Text(
                  '$_foundPairs/$_pairs',
                  style: const TextStyle(
                    color: _sPaper,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < _pairs; i++) ...[
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i < _foundPairs
                            ? _teal
                            : Colors.white.withValues(alpha: .13),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  if (i != _pairs - 1) const SizedBox(width: 4),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SmallStat(
                    label: 'MOVIMENTOS',
                    value: _moves.toString(),
                  ),
                ),
                Expanded(
                  child: _SmallStat(
                    label: 'RECORDE',
                    value: _record == 0 ? '—' : _record.toString(),
                  ),
                ),
                Expanded(
                  child: _SmallStat(
                    label: 'FALTAM',
                    value: (_pairs - _foundPairs).toString(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween(begin: 0.97, end: 1.0).animate(animation),
                  child: child,
                ),
              ),
              child: GridView.builder(
                key: ValueKey<String>('memoria-$_pairs-$_generation'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _tiles.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _columns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: .8,
                ),
                itemBuilder: (context, index) {
                  final matched = _matched.contains(index);
                  final visible =
                      matched || _first == index || _second == index;
                  return _MemoryCard(
                    icon: _tiles[index].icon,
                    name: _iconNames[_tiles[index].pair],
                    color: _pairColors[_tiles[index].pair],
                    visible: visible,
                    matched: matched,
                    onTap: () => _tap(index),
                  );
                },
              ),
            ),
            if (complete) ...[
              const SizedBox(height: 22),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 650),
                curve: Curves.elasticOut,
                builder: (context, value, child) =>
                    Transform.scale(scale: value, child: child),
                child: const Center(
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: _sGold,
                    size: 54,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  _rating.toUpperCase(),
                  style: const TextStyle(
                    color: _sGold,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Center(
                child: Text(
                  'Todos os ' +
                      _pairs.toString() +
                      ' pares em ' +
                      _moves.toString() +
                      ' movimentos. Parabéns!',
                  style: const TextStyle(color: _sMuted, fontSize: 13),
                ),
              ),
              const SizedBox(height: 16),
              _SoloButton(label: 'Jogar novamente', onTap: _restart),
              if (_pairs != _levels.last) ...[
                const SizedBox(height: 9),
                _SoloButton(
                  label:
                      'Subir para ${_levels[_levels.indexOf(_pairs) + 1]} pares',
                  quiet: true,
                  onTap: () => _setLevel(_levels[_levels.indexOf(_pairs) + 1]),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _MemoryLevelChip extends StatelessWidget {
  const _MemoryLevelChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: selected ? const Color(0xFF2E5A56) : _sPanel,
    borderRadius: BorderRadius.circular(13),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected
                ? _SoloMemoryScreenState._teal
                : const Color(0xFF3A4A5E),
            width: selected ? 2 : 1,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? const Color(0xFFBDF8E7) : _sMuted,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    ),
  );
}

/// Carta grande com virada em 3D: verso verde-azulado, frente em papel
/// com o símbolo colorido do par; par encontrado ganha brilho e escala.
class _MemoryCard extends StatelessWidget {
  const _MemoryCard({
    required this.icon,
    required this.name,
    required this.color,
    required this.visible,
    required this.matched,
    required this.onTap,
  });
  final IconData icon;
  final String name;
  final Color color;
  final bool visible;
  final bool matched;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: visible ? 'Carta virada: $name' : 'Carta oculta',
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: matched ? 1.04 : 1,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutBack,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: visible ? 1 : 0),
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            final showFace = value > 0.5;
            final angle = pi * (1 - value);
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(showFace ? angle - pi : angle),
              child: Container(
                decoration: BoxDecoration(
                  gradient: showFace
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: matched
                              ? const [Color(0xFFE4F0DC), Color(0xFFCFE3C4)]
                              : const [Color(0xFFF6EDD8), Color(0xFFEADFC4)],
                        )
                      : const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF1E5A5E), Color(0xFF123A44)],
                        ),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: showFace
                        ? (matched ? _SoloMemoryScreenState._teal : _sGold)
                        : const Color(0xFF4E8A8E),
                    width: matched ? 2.2 : 1.4,
                  ),
                  boxShadow: matched
                      ? [
                          BoxShadow(
                            color: _SoloMemoryScreenState._teal.withValues(
                              alpha: .45,
                            ),
                            blurRadius: 14,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: showFace
                      ? Icon(icon, color: color, size: 38)
                      : CustomPaint(
                          painter: _MemoryBackPainter(),
                          child: const SizedBox(width: 44, height: 44),
                        ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// Ornamento do verso da carta: moldura e folha douradas, sem texto.
class _MemoryBackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()
      ..color = const Color(0xFFE0B86F).withValues(alpha: .85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3, 3, size.width - 6, size.height - 6),
        const Radius.circular(7),
      ),
      gold,
    );
    final cx = size.width / 2;
    final cy = size.height / 2;
    final leaf = Path()
      ..moveTo(cx, cy - 11)
      ..quadraticBezierTo(cx + 11, cy - 4, cx, cy + 11)
      ..quadraticBezierTo(cx - 11, cy - 4, cx, cy - 11)
      ..close();
    canvas.drawPath(leaf, gold);
    canvas.drawLine(Offset(cx, cy - 9), Offset(cx, cy + 10), gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SmallStat extends StatelessWidget {
  const _SmallStat({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label,
        style: const TextStyle(
          color: _sMuted,
          fontSize: 8,
          fontWeight: FontWeight.w900,
          letterSpacing: .8,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          color: _sPaper,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
    ],
  );
}

class SoloWordScreen extends StatefulWidget {
  const SoloWordScreen({super.key});
  @override
  State<SoloWordScreen> createState() => _SoloWordScreenState();
}

class _SoloWordScreenState extends State<SoloWordScreen> {
  final Set<String> _lettersUsed = {};
  static const _categories = [
    'TODAS',
    'CINEMA',
    'LITERATURA',
    'HISTÓRIA',
    'CIÊNCIA',
    'GEOGRAFIA',
    'NATUREZA',
    'CULTURA',
    'TECNOLOGIA',
    'MITOLOGIA',
  ];
  String _wordCategory = 'TODAS';
  int _round = 0, _mistakes = 0, _score = 0;
  bool _done = false, _success = false;
  List<WordPuzzle> get _activeWords => _wordCategory == 'TODAS'
      ? wordBank
      : wordBank.where((puzzle) => puzzle.category == _wordCategory).toList();
  WordPuzzle get _puzzle => _activeWords[_round % _activeWords.length];
  static const _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  void _guess(String letter) {
    if (_done || _lettersUsed.contains(letter)) return;
    setState(() {
      _lettersUsed.add(letter);
      if (!_puzzle.word.contains(letter)) _mistakes++;
      if (_puzzle.word.split('').every(_lettersUsed.contains)) {
        _done = true;
        _success = true;
        _score += max(10, 70 - _mistakes * 10);
      } else if (_mistakes >= 7) {
        _done = true;
        _success = false;
      }
    });
  }

  void _next() {
    setState(() {
      _round++;
      _mistakes = 0;
      _lettersUsed.clear();
      _done = false;
      _success = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final word = _puzzle.word;
    return Scaffold(
      backgroundColor: _sBg,
      appBar: AppBar(
        backgroundColor: _sBg,
        foregroundColor: _sPaper,
        title: const Text('Palavra Oculta'),
        actions: [
          IconButton(
            onPressed: () => setState(() {
              _round = 0;
              _mistakes = 0;
              _score = 0;
              _lettersUsed.clear();
              _done = false;
              _success = false;
            }),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SoloButton(
              label: 'Jogar em grupo · Forca Cooperativa',
              quiet: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MultiplayerEntryScreen(
                    adapter: ForcaCooperativaAdapter(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'RODADA ' + (_round + 1).toString(),
                    style: const TextStyle(
                      color: _sGold,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _wordCategory,
                    isDense: true,
                    dropdownColor: _sPanel,
                    style: const TextStyle(
                      color: _sPaper,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                    items: [
                      for (final category in _categories)
                        DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                    ],
                    onChanged: (category) {
                      if (category == null) return;
                      setState(() {
                        _wordCategory = category;
                        _round = 0;
                        _mistakes = 0;
                        _score = 0;
                        _lettersUsed.clear();
                        _done = false;
                        _success = false;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  '$_score PTS',
                  style: const TextStyle(
                    color: _sMuted,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              height: 112,
              decoration: BoxDecoration(
                color: _sPanel,
                borderRadius: BorderRadius.circular(14),
              ),
              child: CustomPaint(
                painter: _HangmanArt(mistakes: _mistakes),
                child: const SizedBox.expand(),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: _sPanel,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _puzzle.category,
                    style: const TextStyle(
                      color: _sGold,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _puzzle.hint,
                    style: const TextStyle(color: _sPaper, fontSize: 13),
                  ),
                  const SizedBox(height: 15),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    runSpacing: 10,
                    children: [
                      for (final letter in word.split(''))
                        SizedBox(
                          width: 26,
                          child: Container(
                            padding: const EdgeInsets.only(bottom: 5),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: _sGold, width: 2),
                              ),
                            ),
                            child: Text(
                              _lettersUsed.contains(letter) ||
                                      (_done && !_success)
                                  ? letter
                                  : '',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _sPaper,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (!_done) ...[
              Wrap(
                spacing: 5,
                runSpacing: 7,
                children: [
                  for (final letter in _alphabet.split(''))
                    SizedBox(
                      width: 39,
                      height: 39,
                      child: Material(
                        color: _lettersUsed.contains(letter)
                            ? const Color(0xFF35445A)
                            : const Color(0xFF28394F),
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          onTap: _lettersUsed.contains(letter)
                              ? null
                              : () => _guess(letter),
                          child: Center(
                            child: Text(
                              letter,
                              style: const TextStyle(
                                color: _sPaper,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Erros: $_mistakes / 7',
                style: const TextStyle(color: _sMuted, fontSize: 10),
              ),
            ] else ...[
              Center(
                child: Icon(
                  _success
                      ? Icons.check_circle_rounded
                      : Icons.lightbulb_rounded,
                  color: _sGold,
                  size: 40,
                ),
              ),
              Center(
                child: Text(
                  _success ? 'PALAVRA DESCOBERTA' : 'FIM DAS TENTATIVAS',
                  style: const TextStyle(
                    color: _sGold,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                  ),
                ),
              ),
              Center(
                child: Text(
                  word,
                  style: const TextStyle(
                    color: _sPaper,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SoloButton(label: 'Próxima palavra', onTap: _next),
            ],
          ],
        ),
      ),
    );
  }
}

class _HangmanArt extends CustomPainter {
  _HangmanArt({required this.mistakes});
  final int mistakes;
  @override
  void paint(Canvas canvas, Size size) {
    final wood = Paint()
      ..color = const Color(0xFFB98C59)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final chalk = Paint()
      ..color = const Color(0xFFE9DCC6)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final x = size.width * .28, base = size.height * .84;
    canvas.drawLine(Offset(x - 36, base), Offset(x + 35, base), wood);
    canvas.drawLine(Offset(x, base), Offset(x, 19), wood);
    canvas.drawLine(Offset(x, 19), Offset(size.width * .58, 19), wood);
    canvas.drawLine(
      Offset(size.width * .58, 19),
      Offset(size.width * .58, 32),
      wood,
    );
    if (mistakes >= 1) {
      canvas.drawCircle(
        Offset(size.width * .58, 43),
        11,
        chalk..style = PaintingStyle.stroke,
      );
    }
    if (mistakes >= 2) {
      canvas.drawLine(
        Offset(size.width * .58, 54),
        Offset(size.width * .58, 79),
        chalk,
      );
    }
    if (mistakes >= 3) {
      canvas.drawLine(
        Offset(size.width * .58, 61),
        Offset(size.width * .55, 75),
        chalk,
      );
    }
    if (mistakes >= 4) {
      canvas.drawLine(
        Offset(size.width * .58, 61),
        Offset(size.width * .62, 75),
        chalk,
      );
    }
    if (mistakes >= 5) {
      canvas.drawLine(
        Offset(size.width * .58, 78),
        Offset(size.width * .55, 98),
        chalk,
      );
    }
    if (mistakes >= 6) {
      canvas.drawLine(
        Offset(size.width * .58, 78),
        Offset(size.width * .62, 98),
        chalk,
      );
    }
    for (var i = 0; i < 7; i++) {
      canvas.drawCircle(
        Offset(size.width * .75 + (i % 4) * 14, 42 + (i ~/ 4) * 15),
        4,
        Paint()
          ..color = i < mistakes
              ? const Color(0xFFE17C67)
              : const Color(0xFF617389),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HangmanArt oldDelegate) =>
      oldDelegate.mistakes != mistakes;
}
