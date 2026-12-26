/// **PERFIL** — baralho de cartas digital para um celular só,
/// passando de mão em mão, para usar com o tabuleiro físico.
///
/// Pedido do Cainã (2026-12-25): "Quero a opção de jogar o
/// Perfil em apenas um celular, e vou passando de mão em mão. O
/// tabuleiro já temos, queremos só as cartas, por enquanto".
/// Então aqui não há pontuação, rodízio nem ranking no app — o
/// tabuleiro cuida disso. O celular é só o baralho: categoria e
/// dicas progressivas reveladas uma a uma no toque, resposta
/// escondida até revelar, próxima carta e embaralhar.
///
/// Direção visual própria: **dossiê confidencial**. Pasta kraft,
/// fichas creme numeradas, carimbo vermelho, azul tinta e
/// dourado, artes geradas da capa e das categorias. Sempre em
/// pé, sem rolagem vertical, nada cortado.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/perfil_content.dart';
import '../data/perfil_dicas.dart';
import '../game/perfil_engine.dart' show PerfilConfig;
import '../services/sound_service.dart';
import 'game_guide.dart';
import 'motion.dart';
import 'party_common.dart';
import 'sound_control.dart';

const String perfilGameId = 'perfil';
const String perfilCapa = 'assets/images/perfil/capa.webp';

// ---------------------------------------------------------------------------
// Paleta do dossiê
// ---------------------------------------------------------------------------

const Color _tintaNoite = Color(0xFF0E1E33);
const Color _tintaNoiteClara = Color(0xFF1D3A5F);
const Color _vermelhoCarimbo = Color(0xFFC0392B);
const Color _dourado = Color(0xFFD9A441);
const Color _kraft = Color(0xFFC8A165);
const Color _papel = Color(0xFFF7ECD2);
const Color _tinta = Color(0xFF22303F);

// Cores vivas do verso da carta e do modal da dica expandida
// (pedido do Cainã em 2026-12-26: o verso inteiro no mesmo
// estilo do modal, cores vivas e vibrantes bem marcadas;
// a imagem fica só na frente).
const Color _azulVivo = Color(0xFF1565C0);
const Color _azulVivoFundo = Color(0xFF0D47A1);
const Color _vermelhoVivo = Color(0xFFD63A2F);
const Color _vermelhoVivoFundo = Color(0xFFB71C1C);

TextStyle _tituloDossie({
  double tamanho = 26,
  Color cor = _papel,
  double respiro = 1.4,
}) {
  return TextStyle(
    fontFamily: 'serif',
    fontFamilyFallback: const ['Georgia', 'Times New Roman'],
    color: cor,
    fontSize: tamanho,
    height: 1.12,
    fontWeight: FontWeight.w900,
    letterSpacing: respiro,
  );
}

TextStyle _textoDossie({
  double tamanho = 14.5,
  Color cor = _papel,
  FontWeight peso = FontWeight.w700,
  double altura = 1.35,
}) {
  return TextStyle(
    color: cor,
    fontSize: tamanho,
    height: altura,
    fontWeight: peso,
  );
}

TextStyle _rotuloDossie({double tamanho = 11, Color cor = _dourado}) {
  return TextStyle(
    color: cor,
    fontSize: tamanho,
    fontWeight: FontWeight.w900,
    letterSpacing: 2.4,
  );
}

class _FundoDossie extends StatelessWidget {
  const _FundoDossie();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_tintaNoiteClara, _tintaNoite],
        ),
      ),
      child: CustomPaint(painter: _FundoDossiePainter(), size: Size.infinite),
    );
  }
}

class _FundoDossiePainter extends CustomPainter {
  const _FundoDossiePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fio = Paint()
      ..color = _vermelhoCarimbo.withValues(alpha: 0.35)
      ..strokeWidth = 1.6;
    final pino = Paint()..color = _vermelhoCarimbo.withValues(alpha: 0.8);
    final pontos = [
      Offset(size.width * 0.12, size.height * 0.16),
      Offset(size.width * 0.55, size.height * 0.08),
      Offset(size.width * 0.88, size.height * 0.22),
      Offset(size.width * 0.3, size.height * 0.88),
      Offset(size.width * 0.78, size.height * 0.94),
    ];
    for (var i = 0; i < pontos.length - 1; i++) {
      canvas.drawLine(pontos[i], pontos[i + 1], fio);
    }
    for (final ponto in pontos) {
      canvas.drawCircle(ponto, 5, pino);
      canvas.drawCircle(
        ponto,
        5,
        Paint()
          ..color = _dourado.withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ícones próprios do PERFIL, desenhados em código no traço do
/// dossiê (sem ícone genérico de biblioteca).
enum _IconePerfil {
  voltar,
  ajuda,
  baralho,
  pessoa,
  lugar,
  coisa,
  ano,
  fechar,
  embaralhar,
  proxima,
  check,
  lupa,
}

class _IconeDossie extends StatelessWidget {
  const _IconeDossie(this.tipo, {required this.cor, this.tamanho = 22});

  final _IconePerfil tipo;
  final Color cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(tamanho),
    painter: _IconeDossiePainter(tipo, cor),
  );
}

class _IconeDossiePainter extends CustomPainter {
  const _IconeDossiePainter(this.tipo, this.cor);

  final _IconePerfil tipo;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final traco = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final cheio = Paint()..color = cor;
    Offset o(double x, double y) => Offset(w * x, h * y);
    switch (tipo) {
      case _IconePerfil.voltar:
        canvas.drawLine(o(0.68, 0.18), o(0.34, 0.5), traco);
        canvas.drawLine(o(0.34, 0.5), o(0.68, 0.82), traco);
      case _IconePerfil.ajuda:
        canvas.drawCircle(o(0.5, 0.5), w * 0.42, traco);
        final arco = Path()
          ..moveTo(w * 0.38, h * 0.38)
          ..quadraticBezierTo(w * 0.4, h * 0.24, w * 0.52, h * 0.26)
          ..quadraticBezierTo(w * 0.66, h * 0.3, w * 0.62, h * 0.44)
          ..quadraticBezierTo(w * 0.58, h * 0.54, w * 0.5, h * 0.58);
        canvas.drawPath(arco, traco);
        canvas.drawCircle(o(0.5, 0.74), w * 0.055, cheio);
      case _IconePerfil.baralho:
        for (final (dx, ang) in [(0.38, -0.2), (0.62, 0.2)]) {
          canvas.save();
          canvas.translate(w * dx, h * 0.52);
          canvas.rotate(ang);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: w * 0.5,
                height: h * 0.72,
              ),
              Radius.circular(w * 0.09),
            ),
            traco,
          );
          canvas.restore();
        }
        canvas.drawCircle(o(0.62, 0.48), w * 0.07, cheio);
      case _IconePerfil.pessoa:
        canvas.drawCircle(o(0.5, 0.34), w * 0.19, cheio);
        final ombros = Path()
          ..moveTo(w * 0.16, h * 0.88)
          ..quadraticBezierTo(w * 0.2, h * 0.6, w * 0.5, h * 0.6)
          ..quadraticBezierTo(w * 0.8, h * 0.6, w * 0.84, h * 0.88)
          ..close();
        canvas.drawPath(ombros, cheio);
      case _IconePerfil.lugar:
        final pino = Path()
          ..moveTo(w * 0.5, h * 0.92)
          ..quadraticBezierTo(w * 0.16, h * 0.58, w * 0.2, h * 0.36)
          ..quadraticBezierTo(w * 0.24, h * 0.12, w * 0.5, h * 0.12)
          ..quadraticBezierTo(w * 0.76, h * 0.12, w * 0.8, h * 0.36)
          ..quadraticBezierTo(w * 0.84, h * 0.58, w * 0.5, h * 0.92)
          ..close();
        canvas.drawPath(pino, traco);
        canvas.drawCircle(o(0.5, 0.38), w * 0.13, cheio);
      case _IconePerfil.coisa:
        canvas.drawCircle(o(0.36, 0.36), w * 0.2, traco);
        canvas.drawLine(o(0.5, 0.5), o(0.84, 0.84), traco);
        canvas.drawLine(o(0.68, 0.68), o(0.84, 0.6), traco);
        canvas.drawLine(o(0.78, 0.78), o(0.9, 0.68), traco);
      case _IconePerfil.ano:
        canvas.drawLine(o(0.24, 0.14), o(0.76, 0.14), traco);
        canvas.drawLine(o(0.24, 0.86), o(0.76, 0.86), traco);
        final ampulheta = Path()
          ..moveTo(w * 0.3, h * 0.14)
          ..quadraticBezierTo(w * 0.34, h * 0.38, w * 0.5, h * 0.5)
          ..quadraticBezierTo(w * 0.66, h * 0.38, w * 0.7, h * 0.14)
          ..moveTo(w * 0.3, h * 0.86)
          ..quadraticBezierTo(w * 0.34, h * 0.62, w * 0.5, h * 0.5)
          ..quadraticBezierTo(w * 0.66, h * 0.62, w * 0.7, h * 0.86);
        canvas.drawPath(ampulheta, traco);
        canvas.drawCircle(o(0.5, 0.72), w * 0.06, cheio);
      case _IconePerfil.fechar:
        canvas.drawLine(o(0.26, 0.26), o(0.74, 0.74), traco);
        canvas.drawLine(o(0.74, 0.26), o(0.26, 0.74), traco);
      case _IconePerfil.embaralhar:
        canvas.drawLine(o(0.14, 0.3), o(0.5, 0.3), traco);
        canvas.drawLine(o(0.5, 0.3), o(0.78, 0.68), traco);
        canvas.drawLine(o(0.14, 0.7), o(0.5, 0.7), traco);
        canvas.drawLine(o(0.5, 0.7), o(0.78, 0.32), traco);
        canvas.drawLine(o(0.66, 0.62), o(0.8, 0.7), traco);
        canvas.drawLine(o(0.8, 0.7), o(0.68, 0.8), traco);
        canvas.drawLine(o(0.66, 0.38), o(0.8, 0.3), traco);
        canvas.drawLine(o(0.8, 0.3), o(0.68, 0.2), traco);
      case _IconePerfil.proxima:
        canvas.drawLine(o(0.16, 0.5), o(0.78, 0.5), traco);
        canvas.drawLine(o(0.56, 0.28), o(0.8, 0.5), traco);
        canvas.drawLine(o(0.8, 0.5), o(0.56, 0.72), traco);
      case _IconePerfil.check:
        canvas.drawLine(o(0.2, 0.54), o(0.42, 0.74), traco);
        canvas.drawLine(o(0.42, 0.74), o(0.82, 0.28), traco);
      case _IconePerfil.lupa:
        canvas.drawCircle(o(0.42, 0.42), w * 0.28, traco);
        canvas.drawLine(o(0.62, 0.62), o(0.86, 0.86), traco);
    }
  }

  @override
  bool shouldRepaint(covariant _IconeDossiePainter old) =>
      old.tipo != tipo || old.cor != cor;
}

class _BotaoDossie extends StatelessWidget {
  const _BotaoDossie({
    required this.rotulo,
    required this.icone,
    required this.onPressed,
  });

  final String rotulo;
  final _IconePerfil icone;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      scale: 0.97,
      child: Material(
        color: onPressed == null
            ? _vermelhoCarimbo.withValues(alpha: 0.45)
            : _vermelhoCarimbo,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed == null
              ? null
              : () {
                  ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                  onPressed!();
                },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: onPressed == null
                  ? _vermelhoCarimbo.withValues(alpha: 0.45)
                  : _vermelhoCarimbo,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _tinta, width: 2),
              boxShadow: const [BoxShadow(color: _tinta, offset: Offset(0, 4))],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _IconeDossie(icone, cor: _papel, tamanho: 23),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    rotulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _papel,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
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

// ---------------------------------------------------------------------------
// Configuração do baralho
// ---------------------------------------------------------------------------

class PerfilSetupScreen extends StatefulWidget {
  const PerfilSetupScreen({super.key, this.modoInicial});
  final ModoDeJogo? modoInicial;

  @override
  State<PerfilSetupScreen> createState() => _PerfilSetupScreenState();
}

class _PerfilSetupScreenState extends State<PerfilSetupScreen> {
  PerfilConfig _config = const PerfilConfig();

  @override
  void initState() {
    super.initState();
    partyAplicarOrientacao(false);
    ServicoDeSom.instancia.tocarMomento(
      MomentoSonoro.escrita,
      jogo: perfilGameId,
    );
  }

  int get _cartasNoBaralho => perfilCartas
      .where(
        (carta) =>
            _config.categorias.contains(carta.categoria.name) &&
            carta.dificuldade.nivel <= _config.dificuldadeMaxima,
      )
      .length;

  void _alternarCategoria(String id) {
    final categorias = [..._config.categorias];
    if (categorias.contains(id)) {
      if (categorias.length == 1) return;
      categorias.remove(id);
    } else {
      categorias.add(id);
    }
    setState(() => _config = _config.copyWith(categorias: categorias));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _tintaNoite,
      body: Stack(
        children: [
          const Positioned.fill(child: _FundoDossie()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Material(
                        color: _papel.withValues(alpha: 0.14),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Voltar',
                          icon: const _IconeDossie(
                            _IconePerfil.voltar,
                            cor: _papel,
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PERFIL',
                              style: _tituloDossie(tamanho: 26, respiro: 3),
                            ),
                            Text(
                              'só as cartas, um celular só',
                              style: _textoDossie(tamanho: 15, cor: _kraft),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Como jogar',
                        icon: const _IconeDossie(
                          _IconePerfil.ajuda,
                          cor: _papel,
                        ),
                        onPressed: () => showGameGuide(context, perfilGuide),
                      ),
                      const BotaoDeSom(tamanho: 36),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final deitada = constraints.maxWidth > 700;
                        final capa = ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            perfilCapa,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const ColoredBox(
                              color: _tintaNoiteClara,
                              child: Center(
                                child: _IconeDossie(
                                  _IconePerfil.lupa,
                                  cor: _dourado,
                                  tamanho: 72,
                                ),
                              ),
                            ),
                          ),
                        );
                        final opcoes = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Categorias',
                              style: _textoDossie(tamanho: 17, cor: _dourado),
                            ),
                            const SizedBox(height: 9),
                            Wrap(
                              spacing: 9,
                              runSpacing: 9,
                              children: [
                                for (final categoria in PerfilCategoria.values)
                                  _chipCategoria(categoria),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'Dificuldade',
                              style: _textoDossie(tamanho: 17, cor: _dourado),
                            ),
                            const SizedBox(height: 9),
                            PartyEscolha(
                              opcoes: const [
                                ('1', 'Só fáceis'),
                                ('2', 'Até médias'),
                                ('3', 'Todas'),
                              ],
                              selecionada: '${_config.dificuldadeMaxima}',
                              cor: _dourado,
                              onEscolher: (id) => setState(
                                () => _config = _config.copyWith(
                                  dificuldadeMaxima: int.parse(id),
                                ),
                              ),
                            ),
                          ],
                        );
                        if (deitada) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: capa),
                              const SizedBox(width: 22),
                              Expanded(child: opcoes),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 5, child: capa),
                            const SizedBox(height: 16),
                            Expanded(flex: 6, child: opcoes),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  _BotaoDossie(
                    rotulo: 'Pegar o baralho · $_cartasNoBaralho cartas',
                    icone: _IconePerfil.baralho,
                    onPressed: _cartasNoBaralho == 0
                        ? null
                        : () {
                            ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
                            Navigator.of(context).push(
                              turmoraRoute<void>(
                                PerfilCartasScreen(config: _config),
                              ),
                            );
                          },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipCategoria(PerfilCategoria categoria) {
    final ligada = _config.categorias.contains(categoria.name);
    final icone = switch (categoria) {
      PerfilCategoria.pessoa => _IconePerfil.pessoa,
      PerfilCategoria.lugar => _IconePerfil.lugar,
      PerfilCategoria.coisa => _IconePerfil.coisa,
      PerfilCategoria.ano => _IconePerfil.ano,
    };
    return TurmoraPressable(
      scale: 0.95,
      child: GestureDetector(
        onTap: () {
          ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
          _alternarCategoria(categoria.name);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            color: ligada ? _dourado : _papel.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: ligada ? _tinta : _dourado.withValues(alpha: 0.7),
              width: ligada ? 2.5 : 1.3,
            ),
            boxShadow: ligada
                ? const [BoxShadow(color: _tinta, offset: Offset(0, 3))]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _IconeDossie(icone, tamanho: 20, cor: ligada ? _tinta : _papel),
              const SizedBox(width: 7),
              Text(
                categoria.rotulo,
                style: TextStyle(
                  color: ligada ? _tinta : _papel,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Baralho: uma carta por vez, passando de mão em mão
// ---------------------------------------------------------------------------

class PerfilCartasScreen extends StatefulWidget {
  const PerfilCartasScreen({super.key, required this.config, this.seed});

  final PerfilConfig config;
  final int? seed;

  @override
  State<PerfilCartasScreen> createState() => _PerfilCartasScreenState();
}

class _PerfilCartasScreenState extends State<PerfilCartasScreen> {
  late final math.Random _random = math.Random(widget.seed);
  List<PerfilCarta> _baralho = [];
  int _indice = 0;

  final Set<int> _lidas = {};
  bool _virada = false;
  PerfilItem? _expandida;

  PerfilConfig get _config => widget.config.sanitized();
  PerfilCarta? get _carta =>
      _baralho.isEmpty ? null : _baralho[_indice % _baralho.length];

  @override
  void initState() {
    super.initState();
    partyAplicarOrientacao(false);
    _embaralhar();
    ServicoDeSom.instancia.tocarMomento(
      MomentoSonoro.votacao,
      jogo: perfilGameId,
    );
  }

  void _embaralhar() {
    _baralho = [
      for (final carta in perfilCartas)
        if (_config.categorias.contains(carta.categoria.name) &&
            carta.dificuldade.nivel <= _config.dificuldadeMaxima)
          carta,
    ]..shuffle(_random);
    _indice = 0;
    _lidas.clear();
    _virada = false;
    _expandida = null;
  }

  void _proximaCarta() {
    setState(() {
      _indice++;
      if (_indice >= _baralho.length) {
        _embaralhar();
      } else {
        _lidas.clear();
        _virada = false;
        _expandida = null;
      }
    });
    ServicoDeSom.instancia.tocarMomento(
      MomentoSonoro.votacao,
      jogo: perfilGameId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final carta = _carta;
    return Scaffold(
      backgroundColor: _tintaNoite,
      body: Stack(
        children: [
          const Positioned.fill(child: _FundoDossie()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Material(
                        color: _papel.withValues(alpha: 0.14),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Voltar',
                          icon: const _IconeDossie(
                            _IconePerfil.fechar,
                            cor: _papel,
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Carta ${_indice + 1} de ${_baralho.length}',
                          style: _textoDossie(tamanho: 15, cor: _dourado),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Embaralhar o baralho',
                        icon: const _IconeDossie(
                          _IconePerfil.embaralhar,
                          cor: _papel,
                        ),
                        onPressed: () => setState(_embaralhar),
                      ),
                      const BotaoDeSom(tamanho: 32),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: carta == null
                        ? Center(
                            child: Text(
                              'Nenhuma carta com esses filtros.',
                              style: _textoDossie(),
                            ),
                          )
                        : _telaCarta(carta),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Carta de verdade (pedido do Cainã, 2026-12-26): preenche
  /// quase a tela inteira, pontas arredondadas. Frente: imagem
  /// inteira com título estilizado da resposta. Toque vira a
  /// carta; atrás, cores vivas no estilo do modal da dica
  /// expandida, as 20 dicas/instruções escritas, sem rolagem.
  Widget _telaCarta(PerfilCarta carta) {
    final dicas = perfilItensDaCarta(carta);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    ServicoDeSom.instancia.efeito(
                      EfeitoSonoro.vinheta,
                      volumeRelativo: 0.6,
                    );
                    setState(() => _virada = !_virada);
                  },
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: _virada ? 1 : 0),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeInOut,
                    builder: (context, t, _) {
                      final angulo = t * math.pi;
                      final verso = t > 0.5;
                      return Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0012)
                          ..rotateY(angulo),
                        child: verso
                            ? Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()..rotateY(math.pi),
                                child: _versoCarta(carta, dicas),
                              )
                            : _frenteCarta(carta),
                      );
                    },
                  ),
                ),
              ),
              if (_expandida != null)
                Positioned.fill(child: _dicaExpandida(_expandida!)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                'usadas ${_lidas.length} · restantes ${dicas.length - _lidas.length}',
                style: _textoDossie(tamanho: 15, cor: _dourado),
              ),
            ),
            IconButton(
              tooltip: 'Embaralhar e recomeçar',
              icon: const _IconeDossie(_IconePerfil.embaralhar, cor: _papel),
              onPressed: () => setState(_embaralhar),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _BotaoDossie(
          rotulo: 'Acertou! Próxima carta',
          icone: _IconePerfil.proxima,
          onPressed: _proximaCarta,
        ),
      ],
    );
  }

  Widget _imagemCarta(PerfilCarta carta) => Image.asset(
    'assets/images/perfil/respostas/${carta.imagem}',
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => Image.asset(
      'assets/images/perfil/${carta.categoria.name}.webp',
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const ColoredBox(color: _tintaNoiteClara),
    ),
  );

  BoxDecoration get _decoracaoCarta => BoxDecoration(
    borderRadius: BorderRadius.circular(28),
    border: Border.all(color: _dourado, width: 2.5),
    boxShadow: const [
      BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 8)),
    ],
  );

  Widget _frenteCarta(PerfilCarta carta) {
    return Container(
      decoration: _decoracaoCarta,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _imagemCarta(carta),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.transparent,
                    Color(0xE60E1E33),
                  ],
                  stops: [0, 0.52, 1],
                ),
              ),
            ),
            Positioned(
              top: 16,
              left: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: _vermelhoCarimbo,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${carta.categoria.rotulo.toUpperCase()} · ${carta.dificuldade.rotulo.toUpperCase()}',
                  style: _rotuloDossie(tamanho: 13, cor: _papel),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 22,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    carta.resposta,
                    style: _tituloDossie(tamanho: 40, respiro: 0.2).copyWith(
                      shadows: const [
                        Shadow(
                          color: Colors.black,
                          blurRadius: 12,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(width: 64, height: 4, color: _dourado),
                  const SizedBox(height: 10),
                  Text(
                    'Toque para virar a carta',
                    style: _textoDossie(tamanho: 15, cor: _kraft),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Verso no mesmo estilo do modal da dica expandida: cor
  /// sólida viva e vibrante, borda dourada, círculo dourado e
  /// texto creme. A imagem fica só na frente da carta.
  Widget _versoCarta(PerfilCarta carta, List<PerfilItem> dicas) {
    return Container(
      decoration: _decoracaoCarta,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_azulVivoFundo, _tintaNoite],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          carta.resposta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _tituloDossie(tamanho: 23, respiro: 0.2),
                        ),
                      ),
                      Text(
                        carta.categoria.rotulo.toUpperCase(),
                        style: _rotuloDossie(tamanho: 12, cor: _dourado),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(child: _colunaDicas(dicas)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dicaExpandida(PerfilItem item) {
    final indice = item.numero - 1;
    final lida = _lidas.contains(indice);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _expandida = null),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(28),
        ),
        padding: const EdgeInsets.all(22),
        child: Center(
          child: GestureDetector(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: item.ehInstrucao ? _vermelhoVivo : _azulVivo,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _dourado, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: _dourado,
                        child: Text(
                          '${item.numero}',
                          style: const TextStyle(
                            color: _tinta,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item.ehInstrucao
                              ? 'INSTRUÇÃO'
                              : 'DICA ${item.numero}',
                          style: _rotuloDossie(tamanho: 16, cor: _dourado),
                        ),
                      ),
                      if (lida)
                        const _IconeDossie(
                          _IconePerfil.check,
                          tamanho: 26,
                          cor: _dourado,
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    item.texto,
                    style: _textoDossie(tamanho: 27, altura: 1.25),
                  ),
                  const SizedBox(height: 24),
                  _BotaoDossie(
                    rotulo: lida ? 'Lida · Voltar' : 'Marcar como lida',
                    icone: _IconePerfil.check,
                    onPressed: () => setState(() {
                      _lidas.add(indice);
                      _expandida = null;
                    }),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => setState(() {
                      _lidas.remove(indice);
                      _expandida = null;
                    }),
                    child: Text(
                      'Desmarcar',
                      style: _textoDossie(tamanho: 15, cor: _kraft),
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

  Widget _colunaDicas(List<PerfilItem> itens) {
    return Column(
      children: [for (final item in itens) Expanded(child: _linhaDica(item))],
    );
  }

  Widget _linhaDica(PerfilItem item) {
    final indice = item.numero - 1;
    final lida = _lidas.contains(indice);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() {
        _expandida = item;
        if (!lida) {
          _lidas.add(indice);
          ServicoDeSom.instancia.efeito(
            EfeitoSonoro.toque,
            volumeRelativo: 0.7,
          );
        }
      }),
      child: Container(
        margin: const EdgeInsets.only(bottom: 3),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          // Mesmo estilo do modal: cor sólida viva, dica em
          // azul vivo e instrução em vermelho vivo; lida
          // escurece um tom e ganha borda dourada cheia.
          color: item.ehInstrucao
              ? (lida ? _vermelhoVivoFundo : _vermelhoVivo)
              : (lida ? _azulVivoFundo : _azulVivo),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: lida ? _dourado : _dourado.withValues(alpha: 0.55),
            width: lida ? 1.8 : 1.2,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 11,
              // Círculo dourado igual ao do modal.
              backgroundColor: _dourado,
              child: lida
                  ? const _IconeDossie(
                      _IconePerfil.check,
                      tamanho: 13,
                      cor: _tinta,
                    )
                  : Text(
                      '${item.numero}',
                      style: const TextStyle(
                        color: _tinta,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 300,
                  child: Text(
                    item.ehInstrucao ? 'INSTRUÇÃO · ${item.texto}' : item.texto,
                    style: _textoDossie(
                      tamanho: 12.2,
                      cor: _papel.withValues(alpha: lida ? 0.82 : 1),
                      peso: lida ? FontWeight.w600 : FontWeight.w800,
                      altura: 1.08,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
