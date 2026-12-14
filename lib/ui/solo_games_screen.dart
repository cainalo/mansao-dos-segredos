/// Jogos individuais da Turmora — funcionam localmente, sem sala ou conexão.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';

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
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    style: IconButton.styleFrom(
                      foregroundColor: TurmoraColors.paper,
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'MODO SOLO',
                      style: TextStyle(
                        color: TurmoraColors.yellow,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const Icon(Icons.wifi_off_rounded, color: TurmoraColors.mint, size: 19),
                  const SizedBox(width: 6),
                  const Text(
                    'OFFLINE',
                    style: TextStyle(color: TurmoraColors.mint, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Sua próxima\npartida começa aqui.',
                style: TextStyle(color: TurmoraColors.paper, fontSize: 30, fontWeight: FontWeight.w900, height: 1.04, letterSpacing: -0.8),
              ),
              const SizedBox(height: 9),
              const Text(
                'Desafios individuais para jogar no seu ritmo. Sem sala, sem espera e sem precisar de outro celular.',
                style: TextStyle(color: TurmoraColors.muted, fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 22),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.82,
                children: [
                  _SoloGameCard(
                    title: 'Memória',
                    detail: 'Encontre os oito pares com o menor número de movimentos.',
                    eyebrow: 'ATENÇÃO',
                    icon: Icons.grid_view_rounded,
                    accent: const Color(0xFF55D7B1),
                    onTap: () => _open(context, const _MemoryGameScreen()),
                  ),
                  _SoloGameCard(
                    title: 'Palavras',
                    detail: 'Desembaralhe letras, descubra a palavra e use as pistas.',
                    eyebrow: 'VOCABULÁRIO',
                    icon: Icons.spellcheck_rounded,
                    accent: const Color(0xFFFFC857),
                    onTap: () => _open(context, const _WordGameScreen()),
                  ),
                  _SoloGameCard(
                    title: 'Quiz solo',
                    detail: 'Dez perguntas de conhecimentos gerais. Quantas você acerta?',
                    eyebrow: 'CONHECIMENTO',
                    icon: Icons.quiz_rounded,
                    accent: const Color(0xFF69A9FF),
                    onTap: () => _open(context, const _QuizGameScreen()),
                  ),
                  _SoloGameCard(
                    title: 'Sequência',
                    detail: 'Observe o padrão de luzes e repita sem errar.',
                    eyebrow: 'RACIOCÍNIO',
                    icon: Icons.bolt_rounded,
                    accent: const Color(0xFFFF7E91),
                    onTap: () => _open(context, const _SequenceGameScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: TurmoraColors.surface.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: TurmoraColors.border),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.phone_android_rounded, color: TurmoraColors.mint, size: 23),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Seu progresso acontece neste aparelho. Os jogos solo não abrem salas nem aguardam participantes.',
                        style: TextStyle(color: TurmoraColors.muted, fontSize: 11, height: 1.4),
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

class _SoloGameCard extends StatelessWidget {
  const _SoloGameCard({
    required this.title,
    required this.detail,
    required this.eyebrow,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String detail;
  final String eyebrow;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TurmoraColors.surface,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(23),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: accent.withValues(alpha: 0.42)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: 0.19),
                TurmoraColors.surface,
                TurmoraColors.backgroundLight,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 47,
                height: 47,
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(15)),
                child: Icon(icon, color: accent, size: 27),
              ),
              const Spacer(),
              Text(eyebrow, style: TextStyle(color: accent, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.15)),
              const SizedBox(height: 5),
              Text(title, style: const TextStyle(color: TurmoraColors.paper, fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Expanded(
                child: Text(detail, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(color: TurmoraColors.muted, fontSize: 10.5, height: 1.35)),
              ),
              Row(
                children: [
                  Text('JOGAR', style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const Spacer(),
                  Icon(Icons.arrow_forward_rounded, color: accent, size: 17),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoloGamePage extends StatelessWidget {
  const _SoloGamePage({
    required this.title,
    required this.eyebrow,
    required this.accent,
    required this.child,
  });

  final String title;
  final String eyebrow;
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 7, 18, 10),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      style: IconButton.styleFrom(
                        foregroundColor: TurmoraColors.paper,
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(eyebrow, style: TextStyle(color: accent, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                          Text(title, style: const TextStyle(color: TurmoraColors.paper, fontSize: 19, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                    const Icon(Icons.person_rounded, color: TurmoraColors.mint, size: 19),
                    const SizedBox(width: 5),
                    const Text('SOLO', style: TextStyle(color: TurmoraColors.mint, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(17, 8, 17, 28),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoloPanel extends StatelessWidget {
  const _SoloPanel({required this.child, this.padding = const EdgeInsets.all(16), this.accent});
  final Widget child;
  final EdgeInsets padding;
  final Color? accent;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: TurmoraColors.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: (accent ?? TurmoraColors.border).withValues(alpha: accent == null ? 1 : 0.48)),
          boxShadow: const [BoxShadow(color: Color(0x30000000), blurRadius: 16, offset: Offset(0, 7))],
        ),
        child: child,
      );
}

class _SoloStat extends StatelessWidget {
  const _SoloStat({required this.label, required this.value, required this.accent});
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.055), borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              Text(value, style: TextStyle(color: accent, fontSize: 21, fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(color: TurmoraColors.muted, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
            ],
          ),
        ),
      );
}

class _SoloAction extends StatelessWidget {
  const _SoloAction({required this.label, required this.accent, required this.onTap, this.icon = Icons.arrow_forward_rounded});
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 51,
        child: FilledButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 18),
          label: Text(label, style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.3)),
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: TurmoraColors.ink,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
      );
}

class _MemoryGameScreen extends StatefulWidget {
  const _MemoryGameScreen();

  @override
  State<_MemoryGameScreen> createState() => _MemoryGameScreenState();
}

class _MemoryGameScreenState extends State<_MemoryGameScreen> {
  static const _symbols = <IconData>[
    Icons.bolt_rounded,
    Icons.pets_rounded,
    Icons.wb_sunny_rounded,
    Icons.diamond_rounded,
    Icons.local_florist_rounded,
    Icons.rocket_launch_rounded,
    Icons.music_note_rounded,
    Icons.sports_basketball_rounded,
  ];
  static const _symbolColors = <Color>[
    Color(0xFFFFC857),
    Color(0xFF55D7B1),
    Color(0xFF69A9FF),
    Color(0xFFD6A4FF),
    Color(0xFFFF7E91),
    Color(0xFFFF9E62),
    Color(0xFF79D8E8),
    Color(0xFFE5D16B),
  ];

  final _random = math.Random();
  List<int> _deck = [];
  final Set<int> _matched = {};
  final List<int> _revealed = [];
  bool _locked = false;
  int _moves = 0;

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  void _newGame() {
    final cards = <int>[for (var value = 0; value < 8; value++) value, for (var value = 0; value < 8; value++) value];
    cards.shuffle(_random);
    setState(() {
      _deck = cards;
      _matched.clear();
      _revealed.clear();
      _locked = false;
      _moves = 0;
    });
  }

  Future<void> _flip(int index) async {
    if (_locked || _matched.contains(index) || _revealed.contains(index)) return;
    setState(() => _revealed.add(index));
    if (_revealed.length < 2) return;

    setState(() => _moves++);
    final first = _revealed[0];
    final second = _revealed[1];
    if (_deck[first] == _deck[second]) {
      setState(() {
        _matched.add(first);
        _matched.add(second);
        _revealed.clear();
      });
      return;
    }

    setState(() => _locked = true);
    await Future<void>.delayed(const Duration(milliseconds: 720));
    if (!mounted) return;
    setState(() {
      _revealed.clear();
      _locked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final complete = _matched.length == 16;
    return _SoloGamePage(
      title: 'Memória',
      eyebrow: 'ATENÇÃO · CONCENTRAÇÃO',
      accent: const Color(0xFF55D7B1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SoloPanel(
            accent: const Color(0xFF55D7B1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ENCONTRE OS PARES', style: TextStyle(color: Color(0xFF55D7B1), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 6),
                const Text('Vire duas cartas por vez. Memorize as posições e encontre os oito pares.', style: TextStyle(color: TurmoraColors.muted, fontSize: 12, height: 1.4)),
                const SizedBox(height: 13),
                Row(
                  children: [
                    _SoloStat(label: 'MOVIMENTOS', value: _moves.toString(), accent: const Color(0xFF55D7B1)),
                    const SizedBox(width: 8),
                    _SoloStat(label: 'PARES', value: (_matched.length ~/ 2).toString(), accent: const Color(0xFFFFC857)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _deck.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.83),
            itemBuilder: (context, index) {
              final faceUp = _revealed.contains(index) || _matched.contains(index);
              final symbol = _deck[index];
              final color = _symbolColors[symbol];
              return GestureDetector(
                onTap: complete ? null : () => _flip(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: faceUp ? color.withValues(alpha: 0.18) : TurmoraColors.surfaceRaised,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: faceUp ? color : TurmoraColors.border, width: faceUp ? 2 : 1),
                    boxShadow: faceUp ? [BoxShadow(color: color.withValues(alpha: 0.13), blurRadius: 12)] : null,
                  ),
                  child: Center(
                    child: faceUp
                        ? Icon(_symbols[symbol], color: color, size: 31)
                        : Icon(Icons.question_mark_rounded, color: TurmoraColors.muted.withValues(alpha: 0.7), size: 24),
                  ),
                ),
              );
            },
          ),
          if (complete) ...[
            const SizedBox(height: 15),
            _SoloPanel(
              accent: const Color(0xFFFFC857),
              child: Column(
                children: [
                  const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFC857), size: 38),
                  const SizedBox(height: 7),
                  const Text('Todos os pares encontrados!', style: TextStyle(color: TurmoraColors.paper, fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text('Você terminou em ' + _moves.toString() + ' movimentos.', style: const TextStyle(color: TurmoraColors.muted, fontSize: 12)),
                  const SizedBox(height: 13),
                  _SoloAction(label: 'Jogar novamente', accent: const Color(0xFFFFC857), icon: Icons.replay_rounded, onTap: _newGame),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 13),
            _SoloAction(label: 'Recomeçar partida', accent: const Color(0xFF55D7B1), icon: Icons.refresh_rounded, onTap: _newGame),
          ],
        ],
      ),
    );
  }
}

class _WordPuzzle {
  const _WordPuzzle(this.answer, this.clue, this.hint);
  final String answer;
  final String clue;
  final String hint;
}

class _WordGameScreen extends StatefulWidget {
  const _WordGameScreen();

  @override
  State<_WordGameScreen> createState() => _WordGameScreenState();
}

class _WordGameScreenState extends State<_WordGameScreen> {
  static const _bank = <_WordPuzzle>[
    _WordPuzzle('PLANETA', 'Corpo celeste que orbita uma estrela.', 'A Terra é um deles.'),
    _WordPuzzle('TECLADO', 'Conjunto de teclas usado para digitar.', 'Pode ser de computador ou instrumento musical.'),
    _WordPuzzle('GIRASSOL', 'Flor que costuma acompanhar a direção do sol.', 'Seu nome lembra um astro.'),
    _WordPuzzle('BIBLIOTECA', 'Lugar onde livros são organizados e consultados.', 'Tem estantes e leitores.'),
    _WordPuzzle('ABACAXI', 'Fruta tropical de casca áspera e coroa.', 'É comum em sucos e sobremesas.'),
    _WordPuzzle('TEATRO', 'Arte de contar histórias diante de uma plateia.', 'Tem palco e atores.'),
    _WordPuzzle('PIRAMIDE', 'Construção de base poligonal e faces triangulares.', 'É um símbolo famoso do Egito antigo.'),
    _WordPuzzle('BORBOLETA', 'Inseto conhecido pelas asas coloridas.', 'Passa por metamorfose.'),
    _WordPuzzle('ASTRONAUTA', 'Profissional treinado para viajar ao espaço.', 'Usa traje espacial.'),
    _WordPuzzle('MONTANHA', 'Grande elevação natural do terreno.', 'Pode ter um pico nevado.'),
    _WordPuzzle('CHOCOLATE', 'Alimento feito a partir do cacau.', 'Pode ser amargo, ao leite ou branco.'),
    _WordPuzzle('VIOLINO', 'Instrumento de cordas tocado com arco.', 'É menor que a viola e o violoncelo.'),
  ];

  final _random = math.Random();
  final _controller = TextEditingController();
  late List<_WordPuzzle> _deck;
  late String _scrambled;
  int _index = 0;
  int _score = 0;
  bool _hintVisible = false;
  bool _resolved = false;
  bool _finished = false;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _deck = List<_WordPuzzle>.of(_bank)..shuffle(_random);
    _deck = _deck.take(10).toList();
    _loadWord();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _loadWord() {
    final letters = _deck[_index].answer.split('')..shuffle(_random);
    if (letters.join() == _deck[_index].answer) {
      letters.add(letters.removeAt(0));
    }
    _scrambled = letters.join('  ');
    _controller.clear();
    _hintVisible = false;
    _resolved = false;
    _feedback = null;
  }

  String _normalize(String value) {
    return value.toUpperCase()
        .replaceAll(RegExp('[ÁÀÂÃ]'), 'A')
        .replaceAll('É', 'E')
        .replaceAll(RegExp('[ÍÌ]'), 'I')
        .replaceAll(RegExp('[ÓÒÔÕ]'), 'O')
        .replaceAll(RegExp('[ÚÙ]'), 'U')
        .replaceAll('Ç', 'C')
        .replaceAll(RegExp('[^A-Z]'), '');
  }

  void _checkAnswer() {
    if (_resolved || _finished) return;
    if (_normalize(_controller.text) == _deck[_index].answer) {
      setState(() {
        _score += _hintVisible ? 5 : 10;
        _resolved = true;
        _feedback = 'Boa! Você encontrou a palavra.';
      });
    } else {
      setState(() => _feedback = 'Ainda não. Tente reorganizar as letras.');
    }
  }

  void _next() {
    if (_index + 1 >= _deck.length) {
      setState(() => _finished = true);
      return;
    }
    setState(() {
      _index++;
      _loadWord();
    });
  }

  void _skip() {
    setState(() {
      _resolved = true;
      _feedback = 'A resposta era ' + _deck[_index].answer + '.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = const Color(0xFFFFC857);
    return _SoloGamePage(
      title: 'Palavras embaralhadas',
      eyebrow: 'VOCABULÁRIO · AGILIDADE',
      accent: accent,
      child: _finished
          ? _SoloPanel(
              accent: accent,
              child: Column(
                children: [
                  const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFC857), size: 42),
                  const SizedBox(height: 8),
                  const Text('Desafio concluído', style: TextStyle(color: TurmoraColors.paper, fontSize: 21, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  Text('Pontuação: ' + _score.toString() + ' de 100', style: const TextStyle(color: TurmoraColors.muted, fontSize: 13)),
                  const SizedBox(height: 15),
                  _SoloAction(label: 'Jogar novamente', accent: accent, icon: Icons.replay_rounded, onTap: () {
                    setState(() {
                      _deck = List<_WordPuzzle>.of(_bank)..shuffle(_random);
                      _deck = _deck.take(10).toList();
                      _index = 0;
                      _score = 0;
                      _finished = false;
                      _loadWord();
                    });
                  }),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SoloPanel(
                  accent: accent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('PALAVRA ' + (_index + 1).toString() + ' / ' + _deck.length.toString(), style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                          const Spacer(),
                          Text(_score.toString() + ' PTS', style: const TextStyle(color: TurmoraColors.paper, fontSize: 11, fontWeight: FontWeight.w900)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(value: (_index + 1) / _deck.length, minHeight: 6, color: accent, backgroundColor: Colors.white.withValues(alpha: 0.1)),
                      ),
                      const SizedBox(height: 17),
                      const Text('DESCUBRA A PALAVRA', style: TextStyle(color: TurmoraColors.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                      const SizedBox(height: 9),
                      Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(_scrambled, style: const TextStyle(color: TurmoraColors.paper, fontSize: 27, fontWeight: FontWeight.w900, letterSpacing: 2)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.055), borderRadius: BorderRadius.circular(14)),
                        child: Text(_deck[_index].clue, style: const TextStyle(color: TurmoraColors.paper, fontSize: 13, height: 1.4)),
                      ),
                      if (_hintVisible) ...[
                        const SizedBox(height: 8),
                        Text('PISTA: ' + _deck[_index].hint, style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                TextField(
                  controller: _controller,
                  enabled: !_resolved,
                  textCapitalization: TextCapitalization.characters,
                  onSubmitted: (_) => _checkAnswer(),
                  decoration: const InputDecoration(labelText: 'Sua resposta', hintText: 'Digite a palavra'),
                ),
                if (_feedback != null) ...[
                  const SizedBox(height: 9),
                  Text(_feedback!, style: TextStyle(color: _resolved ? TurmoraColors.mint : TurmoraColors.coral, fontSize: 12, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 12),
                if (_resolved)
                  _SoloAction(label: _index + 1 == _deck.length ? 'Ver resultado' : 'Próxima palavra', accent: accent, onTap: _next)
                else
                  _SoloAction(label: 'Conferir resposta', accent: accent, onTap: _checkAnswer, icon: Icons.check_rounded),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _hintVisible || _resolved ? null : () => setState(() => _hintVisible = true),
                        icon: const Icon(Icons.lightbulb_outline_rounded, size: 17),
                        label: const Text('Ver pista · 5 pts'),
                        style: OutlinedButton.styleFrom(foregroundColor: accent, side: BorderSide(color: accent.withValues(alpha: 0.45))),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(onPressed: _resolved ? null : _skip, child: const Text('Pular')),
                  ],
                ),
              ],
            ),
    );
  }
}

class _QuizQuestion {
  const _QuizQuestion(this.question, this.options, this.answer, this.explanation);
  final String question;
  final List<String> options;
  final int answer;
  final String explanation;
}

class _QuizGameScreen extends StatefulWidget {
  const _QuizGameScreen();

  @override
  State<_QuizGameScreen> createState() => _QuizGameScreenState();
}

class _QuizGameScreenState extends State<_QuizGameScreen> {
  static const _bank = <_QuizQuestion>[
    _QuizQuestion('Qual é o maior planeta do Sistema Solar?', ['Terra', 'Júpiter', 'Saturno', 'Netuno'], 1, 'Júpiter é o maior planeta do nosso Sistema Solar.'),
    _QuizQuestion('Qual é a capital do Canadá?', ['Toronto', 'Vancouver', 'Ottawa', 'Montreal'], 2, 'A capital canadense é Ottawa.'),
    _QuizQuestion('Quantos lados tem um hexágono?', ['Cinco', 'Seis', 'Sete', 'Oito'], 1, 'O prefixo hexa significa seis.'),
    _QuizQuestion('Quem escreveu Dom Casmurro?', ['Machado de Assis', 'José de Alencar', 'Clarice Lispector', 'Mário de Andrade'], 0, 'Dom Casmurro é um romance de Machado de Assis.'),
    _QuizQuestion('Qual é o símbolo químico do ouro?', ['Ag', 'Fe', 'Au', 'O'], 2, 'Au vem do nome latino aurum.'),
    _QuizQuestion('Em qual continente fica o Egito?', ['Europa', 'África', 'Ásia', 'Oceania'], 1, 'O Egito fica no nordeste do continente africano.'),
    _QuizQuestion('Qual destes animais é um mamífero que põe ovos?', ['Morcego', 'Ornitorrinco', 'Golfinho', 'Coala'], 1, 'O ornitorrinco é um monotremado.'),
    _QuizQuestion('Qual é o resultado de 9 × 8?', ['64', '70', '72', '81'], 2, 'Nove vezes oito é igual a 72.'),
    _QuizQuestion('Qual oceano banha a costa leste do Brasil?', ['Pacífico', 'Índico', 'Ártico', 'Atlântico'], 3, 'O litoral brasileiro é banhado pelo Oceano Atlântico.'),
    _QuizQuestion('Qual é o processo pelo qual plantas produzem alimento usando luz?', ['Fermentação', 'Fotossíntese', 'Respiração', 'Evaporação'], 1, 'Na fotossíntese, a energia luminosa ajuda a produzir açúcares.'),
    _QuizQuestion('Em que país surgiu o tango?', ['Brasil', 'Argentina', 'Portugal', 'México'], 1, 'O tango nasceu na região do Rio da Prata, especialmente na Argentina e no Uruguai.'),
    _QuizQuestion('Qual instrumento mede a temperatura?', ['Barômetro', 'Termômetro', 'Anemômetro', 'Higrômetro'], 1, 'O termômetro mede a temperatura.'),
  ];

  late List<_QuizQuestion> _questions;
  int _index = 0;
  int _score = 0;
  int? _selected;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  void _newGame() {
    _questions = List<_QuizQuestion>.of(_bank)..shuffle(math.Random());
    _questions = _questions.take(10).toList();
    _index = 0;
    _score = 0;
    _selected = null;
    _finished = false;
  }

  void _answer(int choice) {
    if (_selected != null || _finished) return;
    setState(() {
      _selected = choice;
      if (choice == _questions[_index].answer) _score++;
    });
  }

  void _next() {
    if (_index + 1 == _questions.length) {
      setState(() => _finished = true);
      return;
    }
    setState(() {
      _index++;
      _selected = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF69A9FF);
    return _SoloGamePage(
      title: 'Quiz solo',
      eyebrow: 'CONHECIMENTO · 10 RODADAS',
      accent: accent,
      child: _finished
          ? _SoloPanel(
              accent: accent,
              child: Column(
                children: [
                  Icon(_score >= 8 ? Icons.emoji_events_rounded : Icons.school_rounded, color: accent, size: 44),
                  const SizedBox(height: 8),
                  const Text('Fim do desafio', style: TextStyle(color: TurmoraColors.paper, fontSize: 21, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  Text(_score.toString() + ' de 10 respostas corretas', style: TextStyle(color: accent, fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text(_score >= 8 ? 'Excelente resultado. Você conhece muitos assuntos!' : 'Boa partida. Tente outra rodada para melhorar sua pontuação.', textAlign: TextAlign.center, style: const TextStyle(color: TurmoraColors.muted, fontSize: 12, height: 1.4)),
                  const SizedBox(height: 15),
                  _SoloAction(label: 'Novo quiz', accent: accent, icon: Icons.replay_rounded, onTap: () => setState(_newGame)),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SoloPanel(
                  accent: accent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('PERGUNTA ' + (_index + 1).toString() + ' / 10', style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                          const Spacer(),
                          Text(_score.toString() + ' ACERTOS', style: const TextStyle(color: TurmoraColors.paper, fontSize: 10, fontWeight: FontWeight.w900)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(value: (_index + 1) / 10, minHeight: 6, color: accent, backgroundColor: Colors.white.withValues(alpha: 0.1)),
                      ),
                      const SizedBox(height: 18),
                      Text(_questions[_index].question, style: const TextStyle(color: TurmoraColors.paper, fontSize: 19, fontWeight: FontWeight.w900, height: 1.25)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (var option = 0; option < _questions[_index].options.length; option++) ...[
                  _QuizOption(
                    label: _questions[_index].options[option],
                    index: option,
                    selected: _selected == option,
                    correct: _questions[_index].answer == option,
                    revealed: _selected != null,
                    accent: accent,
                    onTap: () => _answer(option),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_selected != null) ...[
                  const SizedBox(height: 5),
                  _SoloPanel(
                    accent: _selected == _questions[_index].answer ? TurmoraColors.mint : TurmoraColors.coral,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(_selected == _questions[_index].answer ? Icons.check_circle_rounded : Icons.info_outline_rounded, color: _selected == _questions[_index].answer ? TurmoraColors.mint : TurmoraColors.coral, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(_questions[_index].explanation, style: const TextStyle(color: TurmoraColors.paper, fontSize: 12, height: 1.4)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SoloAction(label: _index == 9 ? 'Ver resultado' : 'Próxima pergunta', accent: accent, onTap: _next),
                ],
              ],
            ),
    );
  }
}

class _QuizOption extends StatelessWidget {
  const _QuizOption({
    required this.label,
    required this.index,
    required this.selected,
    required this.correct,
    required this.revealed,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final int index;
  final bool selected;
  final bool correct;
  final bool revealed;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = revealed && correct
        ? TurmoraColors.mint
        : selected
            ? TurmoraColors.coral
            : TurmoraColors.border;
    return Material(
      color: revealed && correct ? TurmoraColors.mint.withValues(alpha: 0.13) : TurmoraColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: revealed ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: color, width: selected || (revealed && correct) ? 1.6 : 1)),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(9)),
                child: Text(String.fromCharCode(65 + index), style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 11),
              Expanded(child: Text(label, style: const TextStyle(color: TurmoraColors.paper, fontSize: 13, fontWeight: FontWeight.w700))),
              if (revealed && correct) const Icon(Icons.check_circle_rounded, color: TurmoraColors.mint, size: 19),
              if (selected && !correct) const Icon(Icons.cancel_rounded, color: TurmoraColors.coral, size: 19),
            ],
          ),
        ),
      ),
    );
  }
}

class _SequenceGameScreen extends StatefulWidget {
  const _SequenceGameScreen();

  @override
  State<_SequenceGameScreen> createState() => _SequenceGameScreenState();
}

class _SequenceGameScreenState extends State<_SequenceGameScreen> {
  static const _padColors = <Color>[
    Color(0xFF3FAE91),
    Color(0xFF478FE0),
    Color(0xFFFFB84D),
    Color(0xFFE65A76),
  ];
  static const _padIcons = <IconData>[
    Icons.circle_rounded,
    Icons.square_rounded,
    Icons.change_history_rounded,
    Icons.star_rounded,
  ];

  final _random = math.Random();
  final List<int> _sequence = [];
  int _inputIndex = 0;
  int _activePad = -1;
  int _level = 0;
  bool _started = false;
  bool _showing = false;
  bool _betweenRounds = false;
  bool _finished = false;

  Future<void> _start() async {
    setState(() {
      _sequence.clear();
      _inputIndex = 0;
      _activePad = -1;
      _level = 0;
      _started = true;
      _finished = false;
    });
    await _nextRound();
  }

  Future<void> _nextRound() async {
    if (!mounted || _finished) return;
    setState(() {
      _betweenRounds = false;
      _showing = true;
      _inputIndex = 0;
      if (_sequence.isEmpty) {
        _sequence.addAll(List<int>.generate(3, (_) => _random.nextInt(4)));
      } else {
        _sequence.add(_random.nextInt(4));
      }
    });

    for (final pad in _sequence) {
      if (!mounted) return;
      setState(() => _activePad = pad);
      await Future<void>.delayed(const Duration(milliseconds: 520));
      if (!mounted) return;
      setState(() => _activePad = -1);
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }

    if (!mounted) return;
    setState(() => _showing = false);
  }

  Future<void> _pressPad(int pad) async {
    if (!_started || _showing || _betweenRounds || _finished) return;
    if (_sequence[_inputIndex] != pad) {
      setState(() {
        _finished = true;
        _activePad = pad;
      });
      await Future<void>.delayed(const Duration(milliseconds: 280));
      if (!mounted) return;
      setState(() => _activePad = -1);
      return;
    }

    setState(() => _inputIndex++);
    if (_inputIndex == _sequence.length) {
      setState(() {
        _level++;
        _betweenRounds = true;
      });
      await Future<void>.delayed(const Duration(milliseconds: 550));
      await _nextRound();
    }
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF7E91);
    final status = !_started
        ? 'Toque em começar e observe as três primeiras luzes.'
        : _finished
            ? 'Você chegou ao nível ' + _level.toString() + '. Tente superar seu recorde!'
            : _showing
                ? 'Observe a sequência e memorize a ordem.'
                : _betweenRounds
                    ? 'Muito bem! Preparando a próxima rodada.'
                    : 'Agora repita a sequência tocando nas luzes.';

    return _SoloGamePage(
      title: 'Sequência',
      eyebrow: 'MEMÓRIA · REFLEXO',
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SoloPanel(
            accent: accent,
            child: Column(
              children: [
                const Text('OLHE. MEMORIZE. REPITA.', style: TextStyle(color: Color(0xFFFF7E91), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 8),
                Text(status, textAlign: TextAlign.center, style: const TextStyle(color: TurmoraColors.muted, fontSize: 12, height: 1.45)),
                const SizedBox(height: 13),
                Row(
                  children: [
                    _SoloStat(label: 'NÍVEL', value: _level.toString(), accent: accent),
                    const SizedBox(width: 8),
                    _SoloStat(label: 'SEQUÊNCIA', value: _sequence.length.toString(), accent: const Color(0xFFFFC857)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.12),
            itemBuilder: (context, index) {
              final active = _activePad == index;
              final color = _padColors[index];
              return AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                decoration: BoxDecoration(
                  color: active ? color : color.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: color, width: active ? 4 : 1.5),
                  boxShadow: active ? [BoxShadow(color: color.withValues(alpha: 0.48), blurRadius: 24, spreadRadius: 2)] : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    onTap: () => _pressPad(index),
                    borderRadius: BorderRadius.circular(24),
                    child: Center(
                      child: Icon(_padIcons[index], color: active ? TurmoraColors.ink : color, size: 38),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 17),
          if (!_started || _finished)
            _SoloAction(label: _finished ? 'Tentar novamente' : 'Começar sequência', accent: accent, icon: _finished ? Icons.replay_rounded : Icons.play_arrow_rounded, onTap: _start)
          else
            OutlinedButton.icon(
              onPressed: _showing || _betweenRounds ? null : () => setState(() {
                _finished = true;
                _activePad = -1;
              }),
              icon: const Icon(Icons.flag_outlined),
              label: const Text('Encerrar partida'),
              style: OutlinedButton.styleFrom(foregroundColor: TurmoraColors.muted, side: const BorderSide(color: TurmoraColors.border)),
            ),
        ],
      ),
    );
  }
}
