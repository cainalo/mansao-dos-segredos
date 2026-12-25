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
const Color _azulTinta = Color(0xFF2E6DA4);
const Color _vermelhoCarimbo = Color(0xFFC0392B);
const Color _dourado = Color(0xFFD9A441);
const Color _kraft = Color(0xFFC8A165);
const Color _papel = Color(0xFFF7ECD2);
const Color _tinta = Color(0xFF22303F);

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

class _BotaoDossie extends StatelessWidget {
  const _BotaoDossie({
    required this.rotulo,
    required this.icone,
    required this.onPressed,
    this.cor = _vermelhoCarimbo,
    this.compacto = false,
  });

  final String rotulo;
  final IconData icone;
  final VoidCallback? onPressed;
  final Color cor;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      scale: 0.97,
      child: Material(
        color: onPressed == null ? cor.withValues(alpha: 0.45) : cor,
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
            padding: EdgeInsets.symmetric(
              horizontal: 18,
              vertical: compacto ? 12 : 16,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _tinta, width: 2),
              boxShadow: const [BoxShadow(color: _tinta, offset: Offset(0, 4))],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icone, color: _papel, size: compacto ? 20 : 23),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    rotulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _papel,
                      fontSize: compacto ? 15 : 17,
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
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: _papel,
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
                              style: _textoDossie(tamanho: 12.5, cor: _kraft),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Como jogar',
                        icon: const Icon(
                          Icons.help_outline_rounded,
                          color: _papel,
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
                              child: Icon(
                                Icons.search_rounded,
                                color: _dourado,
                                size: 72,
                              ),
                            ),
                          ),
                        );
                        final opcoes = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('CATEGORIAS', style: _rotuloDossie()),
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
                            Text('DIFICULDADE', style: _rotuloDossie()),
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
                    icone: Icons.style_rounded,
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
                  const SizedBox(height: 10),
                  Text(
                    'Um celular só, passando de mão em mão. '
                    'Pontos e rodízio ficam com o tabuleiro de vocês.',
                    textAlign: TextAlign.center,
                    style: _textoDossie(tamanho: 12.5, cor: _kraft),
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
      PerfilCategoria.pessoa => Icons.person_rounded,
      PerfilCategoria.lugar => Icons.place_rounded,
      PerfilCategoria.coisa => Icons.inventory_2_rounded,
      PerfilCategoria.ano => Icons.calendar_month_rounded,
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
              Icon(icone, size: 19, color: ligada ? _tinta : _papel),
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
  }

  void _proximaCarta() {
    setState(() {
      _indice++;
      if (_indice >= _baralho.length) {
        _embaralhar();
      } else {
        _lidas.clear();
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
                          icon: const Icon(Icons.close_rounded, color: _papel),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'PERFIL · CARTA ${_indice + 1} DE ${_baralho.length}',
                          style: _rotuloDossie(tamanho: 10.5),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Embaralhar o baralho',
                        icon: const Icon(Icons.shuffle_rounded, color: _papel),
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

  /// Ficha completa de quem lê: categoria, resposta e as 20
  /// dicas numeradas, tudo visível de uma vez. Toque numa dica
  /// para marcar como lida; a rolagem é só da lista de dicas.
  Widget _telaCarta(PerfilCarta carta) {
    final dicas = perfilItensDaCarta(carta);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: _papel,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _tinta, width: 2.5),
            boxShadow: const [BoxShadow(color: _tinta, offset: Offset(0, 5))],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${carta.categoria.rotulo.toUpperCase()} · '
                      '${carta.dificuldade.rotulo.toUpperCase()}',
                      style: _rotuloDossie(
                        tamanho: 10.5,
                        cor: _vermelhoCarimbo,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      carta.resposta,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _tituloDossie(
                        tamanho: 27,
                        cor: _tinta,
                        respiro: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Imagem da resposta, só para quem lê (pedido do
              // Cainã, 2026-12-25): pintura no estilo do Dabar,
              // toque amplia em tela cheia.
              GestureDetector(
                onTap: () => _ampliarImagemResposta(carta),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/perfil/respostas/${carta.imagem}',
                    width: 88,
                    height: 118,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Image.asset(
                      'assets/images/perfil/${carta.categoria.name}.webp',
                      width: 88,
                      height: 118,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(
                        width: 88,
                        height: 118,
                        child: Icon(
                          Icons.search_rounded,
                          color: _azulTinta,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                'ANUNCIE A CATEGORIA · TOQUE NO NÚMERO PEDIDO',
                style: _rotuloDossie(tamanho: 10),
              ),
            ),
            Text(
              'usadas ${_lidas.length} · restantes '
              '${dicas.length - _lidas.length}',
              style: _textoDossie(tamanho: 12.5, cor: _dourado),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
            decoration: BoxDecoration(
              color: _papel.withValues(alpha: 0.97),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _tinta, width: 2.2),
            ),
            child: ListView.builder(
              itemCount: dicas.length,
              itemBuilder: (context, i) => _linhaDica(dicas[i]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _BotaoDossie(
          rotulo: 'Acertou! Próxima carta',
          icone: Icons.arrow_forward_rounded,
          onPressed: _proximaCarta,
        ),
        const SizedBox(height: 9),
        _BotaoDossie(
          rotulo: 'Embaralhar e recomeçar o baralho',
          icone: Icons.shuffle_rounded,
          cor: _azulTinta,
          compacto: true,
          onPressed: () => setState(_embaralhar),
        ),
      ],
    );
  }

  void _ampliarImagemResposta(PerfilCarta carta) {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (dialogContext) => GestureDetector(
        onTap: () => Navigator.of(dialogContext).pop(),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/perfil/respostas/${carta.imagem}',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Image.asset(
                        'assets/images/perfil/${carta.categoria.name}.webp',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  carta.resposta,
                  textAlign: TextAlign.center,
                  style: _tituloDossie(tamanho: 26, respiro: 0.2),
                ),
                const SizedBox(height: 6),
                Text(
                  'Só quem lê vê · toque para fechar',
                  textAlign: TextAlign.center,
                  style: _textoDossie(tamanho: 12.5, cor: _kraft),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _linhaDica(PerfilItem item) {
    final indice = item.numero - 1;
    final lida = _lidas.contains(indice);
    return GestureDetector(
      onTap: () => setState(() {
        if (lida) {
          _lidas.remove(indice);
        } else {
          _lidas.add(indice);
          ServicoDeSom.instancia.efeito(
            EfeitoSonoro.toque,
            volumeRelativo: 0.7,
          );
        }
      }),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: item.ehInstrucao
              ? _vermelhoCarimbo.withValues(alpha: lida ? 0.45 : 0.28)
              : lida
              ? _kraft.withValues(alpha: 0.35)
              : _kraft.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: item.ehInstrucao || lida
                ? _vermelhoCarimbo
                : _kraft.withValues(alpha: 0.6),
            width: item.ehInstrucao || lida ? 1.8 : 1.2,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              key: ValueKey('${item.numero}-${item.ehInstrucao}-$lida'),
              radius: 14,
              backgroundColor: lida
                  ? _vermelhoCarimbo
                  : item.ehInstrucao
                  ? _dourado
                  : _azulTinta,
              child: lida
                  ? const Icon(Icons.check_rounded, size: 16, color: _papel)
                  : Text(
                      '${item.numero}',
                      style: TextStyle(
                        color: item.ehInstrucao ? _tinta : _papel,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                item.ehInstrucao ? 'INSTRUÇÃO · ${item.texto}' : item.texto,
                style: _textoDossie(
                  tamanho: 14.5,
                  cor: lida ? _tinta.withValues(alpha: 0.55) : _tinta,
                  peso: lida ? FontWeight.w600 : FontWeight.w800,
                  altura: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
