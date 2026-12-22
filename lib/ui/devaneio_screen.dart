/// **DEVANEIO** (dica, carta e sonho) — telas do jogo:
/// configuração do anfitrião por etapas, partida em tela inteira
/// e modo solo simulado.
///
/// Direção visual própria: **arquipélago de sonhos**. Noite
/// índigo profunda, lua dourada, ilhas flutuantes com cachoeiras
/// que despencam no vazio, escadas e portas suspensas, baleias e
/// raposas do arquipélago. As cartas são 192 cenas surrealistas
/// geradas por IA a pedido do Cainã, originais e sem arte de
/// terceiros; as etiquetas de `devaneio_content.dart` continuam
/// descrevendo cada imagem para bots e dicas. Cards creme com borda tinta e
/// sombra dura, títulos serifados espaçados como capa de livro
/// de sonhos.
///
/// Regras que o visual respeita: explicação de cada rodada em
/// tela inteira só avança no toque e espera todo mundo confirmar;
/// tempo só respondendo (dica, escolha, votação); enviou, travou;
/// nenhuma rolagem vertical e **sempre em pé** (pedido do Cainã):
/// mão, mesa da votação e revelação são carrosséis de cartas
/// grandes que passam para o lado, com espiada das vizinhas.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/devaneio_content.dart';
import '../game/devaneio_engine.dart';
import '../game/devaneio_solo.dart';
import '../game/stop_solo.dart' show stopCorIndice, stopPersonagemIndice;
import '../multiplayer/devaneio_adapter.dart';
import '../services/sound_service.dart';
import 'capa_jogo.dart' show JogoTurmora;
import 'celebracao.dart';
import 'game_guide.dart';
import 'host_room_screen.dart';
import 'integracao_turmora.dart'
    show RegistradorFimDePartida, carregarPerfilLocal;
import 'join_room_screen.dart';
import 'motion.dart';
import 'party_common.dart';
import 'player_avatar.dart';
import 'sound_control.dart';

const String devaneioGameId = 'devaneio';
const String devaneioCapa = 'assets/images/devaneio/capa.webp';

// ---------------------------------------------------------------------------
// Paleta do arquipélago de sonhos
// ---------------------------------------------------------------------------

const Color _noite = Color(0xFF141033);
const Color _noiteClara = Color(0xFF2A1B5E);
const Color _indigo = Color(0xFF3D2C8D);
const Color _lavanda = Color(0xFFB8A9E8);
const Color _lua = Color(0xFFF6C453);
const Color _luaClara = Color(0xFFFFE3A3);
const Color _coral = Color(0xFFFF7A66);
const Color _turquesa = Color(0xFF2EC4B6);
const Color _creme = Color(0xFFFFF3DC);
const Color _tinta = Color(0xFF221243);

TextStyle _tituloSonho({
  double tamanho = 26,
  Color cor = _creme,
  double respiro = 1.6,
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

TextStyle _textoSonho({
  double tamanho = 14.5,
  Color cor = _creme,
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

TextStyle _rotuloSonho({double tamanho = 11, Color cor = _lua}) {
  return TextStyle(
    color: cor,
    fontSize: tamanho,
    fontWeight: FontWeight.w900,
    letterSpacing: 2.4,
  );
}

// ---------------------------------------------------------------------------
// Fundo: noite, estrelas, lua e ilhas flutuantes
// ---------------------------------------------------------------------------

class _FundoSonho extends StatelessWidget {
  const _FundoSonho({this.intensidade = 1});
  final double intensidade;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _FundoSonhoPainter(intensidade),
      size: Size.infinite,
    );
  }
}

class _FundoSonhoPainter extends CustomPainter {
  const _FundoSonhoPainter(this.intensidade);
  final double intensidade;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_noiteClara, _noite],
        ).createShader(rect),
    );
    final random = math.Random(42);
    final estrela = Paint()..color = _creme.withValues(alpha: 0.75);
    for (var i = 0; i < 90; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height * 0.8;
      canvas.drawCircle(Offset(x, y), 0.8 + random.nextDouble() * 1.6, estrela);
    }
    // Lua crescente no canto.
    final luaCentro = Offset(size.width * 0.93, size.height * 0.055);
    canvas.drawCircle(
      luaCentro,
      26,
      Paint()..color = _lua.withValues(alpha: 0.22 * intensidade),
    );
    canvas.drawCircle(luaCentro, 18, Paint()..color = _luaClara);
    canvas.drawCircle(
      luaCentro + const Offset(8, -5),
      15,
      Paint()..color = _noiteClara,
    );
    // Ilhas flutuantes nas bordas (silhuetas com cachoeira).
    _ilha(canvas, Offset(size.width * 0.08, size.height * 0.3), 54);
    _ilha(canvas, Offset(size.width * 0.94, size.height * 0.55), 44);
    _ilha(canvas, Offset(size.width * 0.12, size.height * 0.78), 38);
    // Nuvens baixas.
    final nuvem = Paint()..color = _lavanda.withValues(alpha: 0.16);
    for (final fracao in [0.16, 0.5, 0.84]) {
      final centro = Offset(size.width * fracao, size.height * 0.96);
      canvas.drawOval(
        Rect.fromCenter(center: centro, width: size.width * 0.55, height: 54),
        nuvem,
      );
    }
  }

  void _ilha(Canvas canvas, Offset topo, double largura) {
    final caminho = Path()
      ..moveTo(topo.dx - largura / 2, topo.dy)
      ..quadraticBezierTo(topo.dx, topo.dy - 12, topo.dx + largura / 2, topo.dy)
      ..lineTo(topo.dx + largura * 0.16, topo.dy + largura * 0.72)
      ..lineTo(topo.dx - largura * 0.1, topo.dy + largura * 0.5)
      ..close();
    canvas.drawPath(
      caminho,
      Paint()..color = _indigo.withValues(alpha: 0.65 * intensidade),
    );
    canvas.drawLine(
      topo + const Offset(0, 4),
      topo + Offset(0, largura * 1.15),
      Paint()
        ..color = _turquesa.withValues(alpha: 0.4 * intensidade)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_FundoSonhoPainter oldDelegate) =>
      oldDelegate.intensidade != intensidade;
}

// ---------------------------------------------------------------------------
// Arte gerada da carta
// ---------------------------------------------------------------------------

/// A carta ilustrada do DEVANEIO: imagem gerada por IA própria de
/// cada carta do baralho, mantendo a moldura tinta/dourada e a
/// sombra dura da identidade do jogo.
class DevaneioCartaArte extends StatelessWidget {
  const DevaneioCartaArte({
    super.key,
    required this.carta,
    this.selecionada = false,
    this.apagada = false,
    this.selo,
  });

  final DevaneioCarta carta;
  final bool selecionada;
  final bool apagada;

  /// Selo redondo no canto (ex.: voto, dono, “sua carta”).
  final Widget? selo;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: apagada ? 0.55 : 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selecionada ? _lua : _tinta,
            width: selecionada ? 4 : 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: selecionada ? _lua : _tinta.withValues(alpha: 0.55),
              offset: const Offset(3, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                carta.imagem,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                semanticLabel: 'Carta ilustrada do DEVANEIO',
                // No checkout limpo as cartas ainda não foram
                // materializadas do base64; o APK sempre as traz.
                errorBuilder: (context, erro, pilha) =>
                    const ColoredBox(color: _tinta),
              ),
              if (selo != null) Positioned(right: 5, top: 5, child: selo!),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Peças da tela
// ---------------------------------------------------------------------------

class _BotaoSonho extends StatelessWidget {
  const _BotaoSonho({
    required this.rotulo,
    required this.onPressed,
    this.icone,
    this.cor = _lua,
    this.corTexto = _tinta,
    this.compacto = false,
  });

  final String rotulo;
  final VoidCallback? onPressed;
  final IconData? icone;
  final Color cor;
  final Color corTexto;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPressed != null;
    return TurmoraPressable(
      scale: 0.97,
      child: GestureDetector(
        onTap: habilitado
            ? () {
                ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                onPressed!();
              }
            : null,
        child: Opacity(
          opacity: habilitado ? 1 : 0.45,
          child: Container(
            height: compacto ? 46 : 56,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: cor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _tinta, width: 2.5),
              boxShadow: const [BoxShadow(color: _tinta, offset: Offset(3, 3))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icone != null) ...[
                  Icon(icone, size: 20, color: corTexto),
                  const SizedBox(width: 9),
                ],
                Flexible(
                  child: Text(
                    rotulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: corTexto,
                      fontSize: compacto ? 14.5 : 16,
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

class _CardSonho extends StatelessWidget {
  const _CardSonho({
    required this.child,
    this.cor = _creme,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final Color cor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _tinta, width: 2.5),
        boxShadow: const [BoxShadow(color: _tinta, offset: Offset(4, 4))],
      ),
      child: child,
    );
  }
}

/// Carrossel de cartas grandes: uma carta central ocupando a
/// tela, espiada das vizinhas nas bordas, arrastar para o lado
/// (ou tocar numa vizinha / nas setas) para passar. A carta
/// central é a selecionada — [onCentral] avisa a cada parada,
/// inclusive a inicial.
class _CarrosselCartas extends StatefulWidget {
  const _CarrosselCartas({
    super.key,
    required this.total,
    required this.item,
    this.indiceInicial = 0,
    this.onCentral,
  });

  final int total;
  final Widget Function(int indice, bool central) item;
  final int indiceInicial;
  final ValueChanged<int>? onCentral;

  @override
  State<_CarrosselCartas> createState() => _CarrosselCartasState();
}

class _CarrosselCartasState extends State<_CarrosselCartas> {
  late int _atual = widget.total == 0
      ? 0
      : widget.indiceInicial.clamp(0, widget.total - 1);
  late final PageController _controller = PageController(
    viewportFraction: 0.80,
    initialPage: _atual,
  );

  @override
  void initState() {
    super.initState();
    // Sincroniza a seleção com a carta central inicial.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.total > 0) widget.onCentral?.call(_atual);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _irPara(int indice) {
    if (widget.total == 0) return;
    _controller.animateToPage(
      indice.clamp(0, widget.total - 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _aoParar(int indice) {
    if (indice == _atual) return;
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    setState(() => _atual = indice);
    widget.onCentral?.call(indice);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.total == 0) return const SizedBox.shrink();
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _controller,
            onPageChanged: _aoParar,
            itemCount: widget.total,
            itemBuilder: (context, i) {
              final central = i == _atual;
              return GestureDetector(
                onTap: () {
                  if (central) {
                    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                    widget.onCentral?.call(i);
                  } else {
                    _irPara(i);
                  }
                },
                child: AnimatedOpacity(
                  opacity: central ? 1 : 0.65,
                  duration: const Duration(milliseconds: 220),
                  child: AnimatedScale(
                    scale: central ? 1 : 0.92,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 6,
                      ),
                      child: widget.item(i, central),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Carta anterior',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left_rounded, color: _lavanda),
                onPressed: _atual > 0 ? () => _irPara(_atual - 1) : null,
              ),
              Text(
                '${_atual + 1} de ${widget.total}',
                style: _textoSonho(
                  tamanho: 12.5,
                  cor: _luaClara,
                  peso: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 10),
              for (var i = 0; i < widget.total; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  width: i == _atual ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == _atual ? _lua : _creme.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              const SizedBox(width: 10),
              const Icon(Icons.swipe_rounded, size: 16, color: _lavanda),
              IconButton(
                tooltip: 'Próxima carta',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right_rounded, color: _lavanda),
                onPressed: _atual < widget.total - 1
                    ? () => _irPara(_atual + 1)
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

DevaneioCarta? _cartaDaVisao(Object? json) => DevaneioCarta.fromJson(json);

// ---------------------------------------------------------------------------
// Configuração por etapas
// ---------------------------------------------------------------------------

class DevaneioSetupScreen extends StatefulWidget {
  const DevaneioSetupScreen({super.key, this.modoInicial});
  final ModoDeJogo? modoInicial;

  @override
  State<DevaneioSetupScreen> createState() => _DevaneioSetupScreenState();
}

class _DevaneioSetupScreenState extends State<DevaneioSetupScreen> {
  static const _etapas = ['Meta', 'Ritmo', 'Mundos', 'Dica', 'Resumo'];
  DevaneioConfig _config = const DevaneioConfig();
  int _etapa = 0;
  int _bots = 5;
  late ModoDeJogo? _modo = widget.modoInicial;
  late ModoDeJogo? _modoAnterior = widget.modoInicial;

  @override
  void initState() {
    super.initState();
    ServicoDeSom.instancia.tocarMomento(
      MomentoSonoro.escrita,
      jogo: devaneioGameId,
    );
  }

  void _abrir(Widget tela) {
    Navigator.of(context).push(turmoraRoute<void>(tela));
  }

  void _escolherModo(ModoDeJogo modo) {
    if (modo == ModoDeJogo.entrar) {
      _abrir(const JoinRoomScreen());
      return;
    }
    setState(() {
      _modo = modo;
      _modoAnterior = modo;
    });
  }

  bool get _ultima => _etapa >= _etapas.length - 1;

  @override
  Widget build(BuildContext context) {
    if (_modo == null) {
      final identidade = devaneioGuide.identidade;
      return EscolhaModoDeJogo(
        nomeJogo: devaneioGuide.title,
        subtituloJogo: devaneioGuide.subtitle,
        capa: devaneioCapa,
        fundo: identidade.fundo,
        fundoClaro: identidade.fundoClaro,
        destaque: identidade.destaque,
        destaqueSecundario: identidade.destaqueSecundario,
        papel: identidade.papel,
        tinta: identidade.tinta,
        onEscolher: _escolherModo,
        onComoJogar: () => showGameGuide(context, devaneioGuide),
        selecionado: _modoAnterior,
      );
    }
    return Scaffold(
      backgroundColor: _noite,
      body: Stack(
        children: [
          const Positioned.fill(child: _FundoSonho(intensidade: 0.7)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Material(
                        color: _creme.withValues(alpha: 0.14),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Voltar',
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: _creme,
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
                              'DEVANEIO',
                              style: _tituloSonho(tamanho: 24, respiro: 2.4),
                            ),
                            Text(
                              'dica, carta e sonho',
                              style: _textoSonho(tamanho: 12.5, cor: _lavanda),
                            ),
                          ],
                        ),
                      ),
                      const BotaoDeSom(tamanho: 36),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (var i = 0; i < _etapas.length; i++) ...[
                        if (i > 0) const SizedBox(width: 7),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _etapa = i),
                            child: Column(
                              children: [
                                Container(
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: i <= _etapa
                                        ? _lua
                                        : _creme.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _etapas[i],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: i == _etapa ? _creme : _lavanda,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: switch (_etapa) {
                        0 => _etapaMeta(),
                        1 => _etapaRitmo(),
                        2 => _etapaMundos(),
                        3 => _etapaDica(),
                        _ => _etapaResumo(),
                      },
                    ),
                  ),
                  if (!_ultima) ...[
                    _BotaoSonho(
                      rotulo: 'Continuar',
                      icone: Icons.arrow_forward_rounded,
                      onPressed: () => setState(() => _etapa++),
                    ),
                    if (_etapa == 0)
                      TrocarModoButton(
                        onPressed: () => setState(() {
                          _modoAnterior = _modo;
                          _modo = null;
                        }),
                        cor: _luaClara,
                      ),
                  ] else ...[
                    if (_modo == ModoDeJogo.sala)
                      _BotaoSonho(
                        rotulo: 'Criar sala e mostrar QR codes',
                        icone: Icons.qr_code_2_rounded,
                        onPressed: () {
                          ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
                          _abrir(
                            HostRoomScreen(
                              adapter: DevaneioAdapter(config: _config),
                            ),
                          );
                        },
                      )
                    else
                      _BotaoSonho(
                        rotulo: 'Começar com $_bots bots',
                        icone: Icons.smart_toy_rounded,
                        cor: _turquesa,
                        onPressed: () => _abrir(
                          DevaneioSoloScreen(
                            config: _config,
                            quantidadeBots: _bots,
                          ),
                        ),
                      ),
                    TrocarModoButton(
                      onPressed: () => setState(() {
                        _modoAnterior = _modo;
                        _modo = null;
                      }),
                      cor: _luaClara,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pergunta(String titulo, String detalhe) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: _tituloSonho(tamanho: 23, respiro: 0.4)),
        const SizedBox(height: 6),
        Text(detalhe, style: _textoSonho(cor: _lavanda, tamanho: 14)),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _opcoes(
    List<(String, String)> opcoes,
    String selecionada,
    void Function(String) onEscolher,
  ) {
    return PartyEscolha(
      opcoes: opcoes,
      selecionada: selecionada,
      cor: _lua,
      onEscolher: onEscolher,
    );
  }

  Widget _etapaMeta() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pergunta(
          'Quantos pontos para vencer?',
          'Quem bater a meta primeiro leva o sonho. Se ninguém '
              'chegar lá, vence quem tiver mais ao fim das rodadas.',
        ),
        _opcoes(
          const [('20', '20 pontos'), ('30', '30 pontos'), ('40', '40 pontos')],
          '${_config.metaPontos}',
          (id) => setState(
            () => _config = _config.copyWith(metaPontos: int.parse(id)),
          ),
        ),
        const SizedBox(height: 16),
        Text('Rodadas no máximo', style: _textoSonho(peso: FontWeight.w900)),
        const SizedBox(height: 10),
        _opcoes(
          const [
            ('8', '8 rodadas'),
            ('12', '12 rodadas'),
            ('16', '16 rodadas'),
          ],
          '${_config.rodadasMaximas}',
          (id) => setState(
            () => _config = _config.copyWith(rodadasMaximas: int.parse(id)),
          ),
        ),
        const Spacer(),
      ],
    );
  }

  Widget _etapaRitmo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pergunta(
          'Ritmo do sonho',
          'O relógio só corre respondendo. Explicação e revelação '
              'esperam todo mundo confirmar.',
        ),
        Text('Tempo para responder', style: _textoSonho(peso: FontWeight.w900)),
        const SizedBox(height: 10),
        _opcoes(
          const [('45', '45s'), ('60', '60s'), ('90', '90s')],
          '${_config.segundosResposta}',
          (id) => setState(
            () => _config = _config.copyWith(segundosResposta: int.parse(id)),
          ),
        ),
        const SizedBox(height: 16),
        Text('Cartas na mão', style: _textoSonho(peso: FontWeight.w900)),
        const SizedBox(height: 10),
        _opcoes(
          const [('5', '5 cartas'), ('6', '6 cartas'), ('7', '7 cartas')],
          '${_config.tamanhoMao}',
          (id) => setState(
            () => _config = _config.copyWith(tamanhoMao: int.parse(id)),
          ),
        ),
        const Spacer(),
        if (_modo == ModoDeJogo.solo) ...[
          Text('Quantos bots?', style: _textoSonho(peso: FontWeight.w900)),
          const SizedBox(height: 10),
          _opcoes(
            [for (var n = 3; n <= 9; n++) ('$n', '$n bots')],
            '$_bots',
            (id) => setState(() => _bots = int.parse(id)),
          ),
        ],
      ],
    );
  }

  Widget _etapaMundos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pergunta(
          'Quais mundos entram?',
          'Cada carta mistura céu, astro, paisagem, '
              'estrutura, criatura e objeto — 16 cartas por mundo.',
        ),
        Expanded(
          child: GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.55,
            physics: const NeverScrollableScrollPhysics(),
            children: [for (final mundo in devaneioMundos) _mundoCard(mundo)],
          ),
        ),
      ],
    );
  }

  Widget _mundoCard(DevaneioMundo mundo) {
    final ligado = _config.mundos.contains(mundo.id);
    final carta = devaneioBaralho.firstWhere((c) => c.mundo == mundo.id);
    return GestureDetector(
      onTap: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
        setState(() {
          final mundos = [..._config.mundos];
          if (ligado) {
            if (mundos.length > 1) mundos.remove(mundo.id);
          } else {
            mundos.add(mundo.id);
          }
          _config = _config.copyWith(mundos: mundos);
        });
      },
      child: Container(
        decoration: BoxDecoration(
          color: ligado ? _creme : _creme.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: ligado ? _lua : _tinta,
            width: ligado ? 3 : 2,
          ),
          boxShadow: const [BoxShadow(color: _tinta, offset: Offset(3, 3))],
        ),
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            SizedBox(
              width: 42,
              height: 58,
              child: DevaneioCartaArte(carta: carta),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mundo.nome,
                    maxLines: 2,
                    style: _textoSonho(
                      cor: _tinta,
                      tamanho: 14,
                      peso: FontWeight.w900,
                      altura: 1.15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    ligado ? 'no baralho' : 'fora',
                    style: _textoSonho(
                      cor: ligado ? _indigo : _tinta.withValues(alpha: 0.6),
                      tamanho: 11.5,
                      peso: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              ligado ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: ligado ? _indigo : _tinta.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _etapaDica() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pergunta(
          'Como pode ser a dica?',
          'O narrador escolhe uma carta da mão e dá a dica. Os '
              'outros tentam achar a carta dele no meio das iscas.',
        ),
        for (final (id, titulo, detalhe, icone) in const [
          (
            'livre',
            'Livre',
            'Uma palavra, uma frase, um verso — o narrador decide.',
            Icons.auto_awesome_rounded,
          ),
          (
            'uma_palavra',
            'Uma palavra só',
            'Direto ao ponto: um único termo por dica.',
            Icons.abc_rounded,
          ),
          (
            'frase',
            'Frase poética',
            'Pelo menos três palavras, clima de poema.',
            Icons.menu_book_rounded,
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () {
                ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                setState(() => _config = _config.copyWith(modoDica: id));
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _config.modoDica == id ? _lua : _creme,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _tinta, width: 2.5),
                  boxShadow: const [
                    BoxShadow(color: _tinta, offset: Offset(3, 3)),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(icone, color: _tinta, size: 28),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titulo,
                            style: _textoSonho(
                              cor: _tinta,
                              tamanho: 16,
                              peso: FontWeight.w900,
                            ),
                          ),
                          Text(
                            detalhe,
                            style: _textoSonho(
                              cor: _tinta.withValues(alpha: 0.72),
                              tamanho: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_config.modoDica == id)
                      const Icon(Icons.check_circle_rounded, color: _tinta),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _etapaResumo() {
    final modoDica = switch (_config.modoDica) {
      'uma_palavra' => 'uma palavra só',
      'frase' => 'frase poética',
      _ => 'livre',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pergunta(
          'O sonho está montado',
          _modo == ModoDeJogo.sala
              ? 'Crie a sala e mostre os QR codes: a turma entra '
                    'cada um no seu celular, no mesmo Wi-Fi.'
              : 'Você e a turma de bots, para testar e treinar.',
        ),
        _CardSonho(
          child: Column(
            children: [
              _linhaResumo('Meta', '${_config.metaPontos} pontos'),
              _linhaResumo('Rodadas', 'até ${_config.rodadasMaximas}'),
              _linhaResumo(
                'Tempo',
                '${_config.segundosResposta}s para responder',
              ),
              _linhaResumo('Mão', '${_config.tamanhoMao} cartas'),
              _linhaResumo(
                'Mundos',
                _config.mundos.map(devaneioNomeMundo).join(', '),
              ),
              _linhaResumo('Dica', modoDica, ultima: true),
            ],
          ),
        ),
        const Spacer(),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: SizedBox(
                  width: 54,
                  height: 75,
                  child: DevaneioCartaArte(
                    carta:
                        devaneioBaralho[(i * 29 + 5) % devaneioBaralho.length],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _linhaResumo(String rotulo, String valor, {bool ultima = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: ultima ? 0 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              rotulo.toUpperCase(),
              style: _rotuloSonho(tamanho: 10, cor: _indigo),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: _textoSonho(
                cor: _tinta,
                tamanho: 14,
                peso: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Solo
// ---------------------------------------------------------------------------

class DevaneioSoloScreen extends StatefulWidget {
  const DevaneioSoloScreen({
    super.key,
    required this.config,
    required this.quantidadeBots,
  });

  final DevaneioConfig config;
  final int quantidadeBots;

  @override
  State<DevaneioSoloScreen> createState() => _DevaneioSoloScreenState();
}

class _DevaneioSoloScreenState extends State<DevaneioSoloScreen> {
  DevaneioSoloSession? _session;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _comecar();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _comecar() async {
    final profile = await carregarPerfilLocal();
    if (!mounted) return;
    setState(() {
      _session = DevaneioSoloSession(
        config: widget.config,
        nomeHumano: profile.nome.trim().isEmpty ? 'Você' : profile.nome,
        personagemHumano: stopPersonagemIndice(profile.avatarId),
        corHumano: stopCorIndice(profile.corId),
        estiloHumano: profile.estilo.encode(),
        quantidadeBots: widget.quantidadeBots,
      );
    });
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _session?.tick();
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      backgroundColor: _noite,
      body: Stack(
        children: [
          Positioned.fill(
            child: session == null
                ? const Center(child: CircularProgressIndicator(color: _lua))
                : DevaneioView(
                    view: session.view,
                    isHost: true,
                    topInset: 52,
                    onAction: (action) {
                      final tipo = pvStr(action['tipo'], pvStr(action['kind']));
                      if (tipo.isEmpty) return;
                      session.action(tipo, action);
                      if (mounted) setState(() {});
                    },
                  ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 14, top: 4),
                child: Material(
                  color: _noite.withValues(alpha: 0.75),
                  shape: CircleBorder(
                    side: BorderSide(color: _lua.withValues(alpha: 0.7)),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: _creme,
                    tooltip: 'Sair da partida solo',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Partida
// ---------------------------------------------------------------------------

class DevaneioView extends StatefulWidget {
  const DevaneioView({
    super.key,
    required this.view,
    required this.onAction,
    required this.isHost,
    this.topInset = 16,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;
  final bool isHost;
  final double topInset;

  @override
  State<DevaneioView> createState() => _DevaneioViewState();
}

class _DevaneioViewState extends State<DevaneioView> {
  final _registradorFim = RegistradorFimDePartida();
  final _dicaController = TextEditingController();
  int? _cartaSelecionada;
  String _faseSom = '';
  String _chaveSelecao = '';
  int _ultimoSegundo = -1;

  String get _fase => pvStr(widget.view['fase'], 'aguardando');

  @override
  void initState() {
    super.initState();
    _aplicarFase();
  }

  @override
  void didUpdateWidget(DevaneioView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _aplicarFase();
    final chave = '$_fase-${pvInt(widget.view['rodada'])}';
    if (chave != _chaveSelecao) {
      _chaveSelecao = chave;
      _cartaSelecionada = null;
      if (_fase == 'dica') _dicaController.clear();
    }
    final segundos = pvInt(widget.view['segundosRestantes']);
    if ((_fase == 'dica' || _fase == 'escolha' || _fase == 'votacao') &&
        segundos > 0 &&
        segundos <= 5 &&
        segundos != _ultimoSegundo) {
      _ultimoSegundo = segundos;
      ServicoDeSom.instancia.efeito(EfeitoSonoro.contagem, volumeRelativo: 0.8);
    }
  }

  void _aplicarFase() {
    // Só vertical, em todas as fases (pedido do Cainã).
    partyAplicarOrientacao(false);
    if (_fase == _faseSom) return;
    final anterior = _faseSom;
    _faseSom = _fase;
    final momento = switch (_fase) {
      'votacao' => MomentoSonoro.votacao,
      'revelacao' => MomentoSonoro.revelacao,
      'fim' => MomentoSonoro.podio,
      _ => MomentoSonoro.escrita,
    };
    ServicoDeSom.instancia.tocarMomento(momento, jogo: devaneioGameId);
    if (_fase == 'revelacao' && anterior == 'votacao') {
      ServicoDeSom.instancia.efeito(
        EfeitoSonoro.revelacao,
        volumeRelativo: 0.9,
      );
    }
  }

  @override
  void dispose() {
    _dicaController.dispose();
    partyAplicarOrientacao(false);
    super.dispose();
  }

  void _agir(String tipo, [Map<String, Object?> dados = const {}]) {
    widget.onAction({'kind': tipo, 'tipo': tipo, ...dados});
  }

  Map<String, Object?> _jogador(String? id) {
    for (final jogador in pvMapList(widget.view['jogadores'])) {
      if (pvStr(jogador['id']) == id) return jogador;
    }
    return const {};
  }

  @override
  Widget build(BuildContext context) {
    _registradorFim.observar(
      context,
      jogo: JogoTurmora.devaneio,
      view: widget.view,
    );
    return Material(
      color: _noite,
      child: Stack(
        children: [
          const Positioned.fill(child: _FundoSonho()),
          Positioned.fill(
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(18, widget.topInset, 18, 16),
                child: switch (_fase) {
                  'explicacao' => _explicacao(),
                  'dica' => _dica(),
                  'escolha' => _escolha(),
                  'votacao' => _votacao(),
                  'revelacao' => _revelacao(),
                  'fim' => ConfeteTurmora(child: _fim()),
                  _ => const Center(
                    child: CircularProgressIndicator(color: _lua),
                  ),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topo(String rotulo) {
    final view = widget.view;
    final segundos = pvInt(view['segundosRestantes']);
    final total = pvInt(view['tempoDaFase']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'DEVANEIO · RODADA ${pvInt(view['rodada'], 1)}',
                style: _rotuloSonho(tamanho: 10.5),
              ),
            ),
            Text(
              'meta ${pvInt(view['metaPontos'], 30)}',
              style: _textoSonho(
                tamanho: 12,
                cor: _lavanda,
                peso: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 10),
            const BotaoDeSom(tamanho: 30),
          ],
        ),
        const SizedBox(height: 6),
        Text(rotulo, style: _tituloSonho(tamanho: 24, respiro: 0.3)),
        if (total > 0) ...[
          const SizedBox(height: 8),
          PartyCronometro(segundos: segundos, total: total, cor: _lua),
        ],
      ],
    );
  }

  Widget _confirmarBar(String rotulo, {bool compacto = false}) {
    if (compacto) {
      final confirmados = pvStrList(widget.view['confirmados']).length;
      final total = pvMapList(widget.view['jogadores']).length;
      final euConfirmei = pvBool(widget.view['euConfirmei']);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$confirmados de $total confirmaram',
            textAlign: TextAlign.center,
            style: _textoSonho(tamanho: 12.5, cor: _lavanda),
          ),
          const SizedBox(height: 4),
          _BotaoSonho(
            rotulo: euConfirmei ? 'Aguardando a turma…' : rotulo,
            icone: Icons.arrow_forward_rounded,
            cor: _turquesa,
            compacto: true,
            onPressed: euConfirmei ? null : () => _agir('confirmar'),
          ),
        ],
      );
    }
    return PartyConfirmBar(
      jogadores: pvMapList(widget.view['jogadores']),
      confirmados: pvStrList(widget.view['confirmados']),
      euConfirmei: pvBool(widget.view['euConfirmei']),
      rotulo: rotulo,
      cor: _turquesa,
      compacto: false,
      onConfirmar: () => _agir('confirmar'),
    );
  }

  // ---------------------------------------------------------- Explicação
  Widget _explicacao() {
    final view = widget.view;
    final souNarrador = pvBool(view['souNarrador']);
    final narrador = _jogador(pvStr(view['narradorId']));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _topo(souNarrador ? 'Você é o narrador!' : 'Nova rodada do sonho'),
        const SizedBox(height: 14),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final conteudo = <Widget>[
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    PlayerAvatar(
                      avatarId: pvAvatarId(narrador),
                      corId: pvCorId(narrador),
                      estilo: pvEstilo(narrador),
                      size: 76,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      souNarrador
                          ? 'Sua dica guia a rodada'
                          : '${pvStr(view['narradorNome'])} narra esta rodada',
                      textAlign: TextAlign.center,
                      style: _textoSonho(tamanho: 17, peso: FontWeight.w900),
                    ),
                  ],
                ),
                _CardSonho(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 330,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _passo(
                            Icons.auto_awesome_rounded,
                            souNarrador
                                ? 'Escolha uma carta e dê a dica'
                                : 'Ouça a dica do narrador',
                            souNarrador
                                ? 'Nem óbvia demais, nem impossível: se todo '
                                      'mundo ou ninguém achar, você não pontua.'
                                : 'Ele escolheu uma carta da mão dele e '
                                      'inventou a dica para ela.',
                          ),
                          _passo(
                            Icons.style_rounded,
                            'Cada um põe uma carta isca',
                            'Escolha da sua mão a carta que melhor '
                                'combina com a dica. Enviou, travou.',
                          ),
                          _passo(
                            Icons.how_to_vote_rounded,
                            'Vote na carta do narrador',
                            'Acertou: +3. Voto na sua isca: +1. '
                                'Narrador pontua quando alguns acham.',
                            ultimo: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ];
              return Column(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(width: 330, child: conteudo[0]),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(flex: 2, child: conteudo[1]),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        _confirmarBar('Entendi, vamos sonhar!'),
      ],
    );
  }

  Widget _passo(
    IconData icone,
    String titulo,
    String texto, {
    bool ultimo = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: ultimo ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _lua,
              shape: BoxShape.circle,
              border: Border.all(color: _tinta, width: 2),
            ),
            child: Icon(icone, color: _tinta, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: _textoSonho(
                    cor: _tinta,
                    tamanho: 15,
                    peso: FontWeight.w900,
                  ),
                ),
                Text(
                  texto,
                  style: _textoSonho(
                    cor: _tinta.withValues(alpha: 0.72),
                    tamanho: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------- Dica
  Widget _dica() {
    final view = widget.view;
    final souNarrador = pvBool(view['souNarrador']);
    if (!souNarrador) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _topo('${pvStr(view['narradorNome'])} está sonhando a dica…'),
          const SizedBox(height: 8),
          Text(
            'Enquanto isso, passe suas cartas para o lado e imagine '
            'quais poderiam virar isca.',
            textAlign: TextAlign.center,
            style: _textoSonho(cor: _lavanda, tamanho: 14),
          ),
          const SizedBox(height: 10),
          Expanded(child: _minhaMao(selecionavel: false)),
        ],
      );
    }
    final modoDica = pvStr(pvMap(view['configuracao'])['modoDica'], 'livre');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _topo('Escolha a carta e dê a dica'),
        const SizedBox(height: 10),
        Expanded(child: _minhaMao(selecionavel: true)),
        const SizedBox(height: 12),
        TextField(
          controller: _dicaController,
          maxLength: 80,
          textInputAction: TextInputAction.done,
          style: _textoSonho(cor: _tinta, tamanho: 16, peso: FontWeight.w800),
          decoration: InputDecoration(
            filled: true,
            fillColor: _creme,
            counterText: '',
            hintText: switch (modoDica) {
              'uma_palavra' => 'Uma palavra só…',
              'frase' => 'Uma frase poética…',
              _ => 'Sua dica: palavra, frase ou verso…',
            },
            hintStyle: _textoSonho(cor: _tinta.withValues(alpha: 0.45)),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _tinta, width: 2.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _tinta, width: 2.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _lua, width: 3),
            ),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        _BotaoSonho(
          rotulo: 'Dar a dica',
          icone: Icons.auto_awesome_rounded,
          onPressed:
              _cartaSelecionada != null &&
                  _dicaController.text.trim().isNotEmpty
              ? () => _agir('dar_dica', {
                  'cartaId': _cartaSelecionada,
                  'dica': _dicaController.text.trim(),
                })
              : null,
        ),
      ],
    );
  }

  Widget _minhaMao({required bool selecionavel}) {
    final cartas = [
      for (final entrada in pvMapList(widget.view['minhaMao']))
        ?_cartaDaVisao(entrada),
    ];
    final indiceInicial = cartas.indexWhere((c) => c.id == _cartaSelecionada);
    return _CarrosselCartas(
      key: ValueKey(
        'mao-$_fase-${pvInt(widget.view['rodada'])}-'
        '${cartas.map((c) => c.id).join(',')}',
      ),
      total: cartas.length,
      indiceInicial: indiceInicial < 0 ? 0 : indiceInicial,
      onCentral: selecionavel
          ? (i) {
              if (_cartaSelecionada != cartas[i].id) {
                setState(() => _cartaSelecionada = cartas[i].id);
              }
            }
          : null,
      item: (i, central) => Center(
        child: AspectRatio(
          aspectRatio: 0.64,
          child: DevaneioCartaArte(carta: cartas[i], selecionada: central),
        ),
      ),
    );
  }

  Widget _bannerDica() {
    return _CardSonho(
      cor: _luaClara,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          const Icon(Icons.format_quote_rounded, color: _tinta, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              pvStr(widget.view['dica']),
              textAlign: TextAlign.center,
              style: _tituloSonho(tamanho: 18, cor: _tinta, respiro: 0.2),
            ),
          ),
          const SizedBox(width: 36),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ Escolha
  Widget _escolha() {
    final view = widget.view;
    final souNarrador = pvBool(view['souNarrador']);
    final jaEscolhi = pvBool(view['jaEscolhi']) && !souNarrador;
    final quemEscolheu = pvStrList(view['quemEscolheu']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _topo(
          souNarrador
              ? 'A turma está escolhendo as iscas…'
              : jaEscolhi
              ? 'Carta enviada! Aguardando a turma…'
              : 'Qual carta combina com a dica?',
        ),
        const SizedBox(height: 10),
        _bannerDica(),
        const SizedBox(height: 12),
        Expanded(
          child: souNarrador || jaEscolhi
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final jogador in pvMapList(view['jogadores']))
                          if (pvStr(jogador['id']) != pvStr(view['narradorId']))
                            PartyJogadorChip(
                              jogador: jogador,
                              tamanho: 46,
                              confirmado: quemEscolheu.contains(
                                pvStr(jogador['id']),
                              ),
                              apagado: jogador['conectado'] == false,
                            ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '${quemEscolheu.length} de '
                      '${pvMapList(view['jogadores']).length - 1} '
                      'já colocaram a carta',
                      style: _textoSonho(cor: _lavanda, peso: FontWeight.w900),
                    ),
                  ],
                )
              : _minhaMao(selecionavel: true),
        ),
        if (!souNarrador && !jaEscolhi) ...[
          const SizedBox(height: 12),
          _BotaoSonho(
            rotulo: 'Enviar esta carta',
            icone: Icons.style_rounded,
            cor: _turquesa,
            onPressed: _cartaSelecionada == null
                ? null
                : () => _agir('escolher_carta', {'cartaId': _cartaSelecionada}),
          ),
        ],
      ],
    );
  }

  // ------------------------------------------------------------ Votação
  Widget _votacao() {
    final view = widget.view;
    final souNarrador = pvBool(view['souNarrador']);
    final meuVoto = view['meuVoto'] is num
        ? (view['meuVoto'] as num).round()
        : null;
    final minhaCarta = view['minhaCartaId'] is num
        ? (view['minhaCartaId'] as num).round()
        : null;
    final cartas = [
      for (final entrada in pvMapList(view['mesa']))
        ?_cartaDaVisao(entrada['carta']),
    ];
    // Começa no voto já dado, ou na primeira carta votável
    // (nunca na própria); dá para passar por todas, inclusive a sua.
    var indiceInicial = cartas.indexWhere((c) => c.id == meuVoto);
    if (indiceInicial < 0) {
      indiceInicial = cartas.indexWhere((c) => c.id != minhaCarta);
    }
    if (indiceInicial < 0) indiceInicial = 0;
    final podeVotar = !souNarrador && meuVoto == null;
    final centralEhMinha =
        _cartaSelecionada != null && _cartaSelecionada == minhaCarta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _topo(
          souNarrador
              ? 'A turma procura a sua carta…'
              : meuVoto != null
              ? 'Voto enviado! Aguardando…'
              : 'Qual é a carta do narrador?',
        ),
        const SizedBox(height: 10),
        _bannerDica(),
        const SizedBox(height: 8),
        Expanded(
          child: _CarrosselCartas(
            key: ValueKey(
              'mesa-votacao-${pvInt(view['rodada'])}-'
              '${cartas.map((c) => c.id).join(',')}',
            ),
            total: cartas.length,
            indiceInicial: indiceInicial,
            onCentral: podeVotar
                ? (i) {
                    if (_cartaSelecionada != cartas[i].id) {
                      setState(() => _cartaSelecionada = cartas[i].id);
                    }
                  }
                : null,
            item: (i, central) {
              final carta = cartas[i];
              final ehMinha = carta.id == minhaCarta;
              final votada = carta.id == meuVoto;
              return Center(
                child: AspectRatio(
                  aspectRatio: 0.64,
                  child: DevaneioCartaArte(
                    carta: carta,
                    selecionada: central || votada,
                    apagada: ehMinha && !central,
                    selo: ehMinha
                        ? _selo('SUA', _turquesa)
                        : votada
                        ? _selo('VOTO', _lua)
                        : null,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (podeVotar)
          _BotaoSonho(
            rotulo: centralEhMinha
                ? 'Sua carta — passe para outra'
                : 'Votar nesta carta',
            icone: centralEhMinha
                ? Icons.swipe_rounded
                : Icons.how_to_vote_rounded,
            onPressed: _cartaSelecionada == null || centralEhMinha
                ? null
                : () => _agir('votar', {'cartaId': _cartaSelecionada}),
          )
        else
          Text(
            souNarrador
                ? 'Passe as cartas para o lado e veja as iscas da turma.'
                : 'Passe as cartas para o lado enquanto a turma vota.',
            textAlign: TextAlign.center,
            style: _textoSonho(cor: _lavanda, tamanho: 13.5),
          ),
      ],
    );
  }

  Widget _selo(String texto, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _tinta, width: 2),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          color: _tinta,
          fontSize: 12.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  // ---------------------------------------------------------- Revelação
  Widget _revelacao() {
    final view = widget.view;
    final mesa = pvMapList(view['mesa']);
    final tipo = pvStr(view['resultadoTipo']);
    final narradorNome = pvStr(view['narradorNome']);
    final resumo = switch (tipo) {
      'todos' =>
        'Todo mundo achou! $narradorNome não pontua e os outros ganham +2.',
      'ninguem' =>
        'Ninguém achou! $narradorNome não pontua e os outros ganham +2.',
      _ => 'Alguns acharam: $narradorNome e quem acertou ganham +3.',
    };
    final indiceNarrador = mesa.indexWhere((e) => pvBool(e['ehDoNarrador']));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _topo('A carta do narrador era…'),
        const SizedBox(height: 10),
        _bannerDica(),
        const SizedBox(height: 8),
        Expanded(
          child: _CarrosselCartas(
            key: ValueKey(
              'mesa-revelacao-${pvInt(view['rodada'])}-${mesa.length}',
            ),
            total: mesa.length,
            indiceInicial: indiceNarrador < 0 ? 0 : indiceNarrador,
            item: (i, central) {
              final entrada = mesa[i];
              final carta = _cartaDaVisao(entrada['carta']);
              if (carta == null) return const SizedBox.shrink();
              final ehNarrador = pvBool(entrada['ehDoNarrador']);
              final dono = _jogador(pvStr(entrada['donoId']));
              final votos = pvStrList(entrada['votos']);
              return Column(
                children: [
                  Expanded(
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: 0.64,
                        child: DevaneioCartaArte(
                          carta: carta,
                          selecionada: ehNarrador || central,
                          selo: ehNarrador ? _selo('NARRADOR', _lua) : null,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PlayerAvatar(
                        avatarId: pvAvatarId(dono),
                        corId: pvCorId(dono),
                        estilo: pvEstilo(dono),
                        size: 28,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          ehNarrador
                              ? '${pvStr(entrada['donoNome'])} · narrador'
                              : pvStr(entrada['donoNome']),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _textoSonho(
                            tamanho: 14.5,
                            peso: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(
                        Icons.how_to_vote_rounded,
                        color: votos.isEmpty ? _lavanda : _lua,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        votos.length == 1 ? '1 voto' : '${votos.length} votos',
                        style: _textoSonho(
                          tamanho: 13.5,
                          cor: votos.isEmpty ? _lavanda : _luaClara,
                          peso: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        _CardSonho(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Column(
            children: [
              Text(
                resumo,
                textAlign: TextAlign.center,
                style: _textoSonho(cor: _tinta, tamanho: 13),
              ),
              const SizedBox(height: 8),
              // Top 3 numa linha: o placar inteiro aparece no pódio.
              Row(
                children: [
                  for (final entrada in pvMapList(view['placar']).take(3))
                    Expanded(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.emoji_events_rounded,
                            size: 16,
                            color: _indigo,
                          ),
                          Text(
                            pvStr(entrada['nome']),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: _textoSonho(
                              cor: _tinta,
                              tamanho: 12.5,
                              peso: FontWeight.w900,
                            ),
                          ),
                          Text(
                            '${pvInt(entrada['pontos'])} pts',
                            style: _textoSonho(
                              cor: _indigo,
                              tamanho: 12,
                              peso: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _confirmarBar('Próxima rodada', compacto: true),
      ],
    );
  }

  // ---------------------------------------------------------------- Fim
  Widget _fim() {
    final view = widget.view;
    final placar = pvMapList(view['placar']);
    final vencedor = placar.isEmpty ? const <String, Object?>{} : placar.first;
    final euVenci = pvStr(vencedor['id']) == pvStr(view['meuId']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.nightlight_round, color: _lua, size: 52),
        const SizedBox(height: 8),
        Text(
          euVenci ? 'Você sonhou melhor!' : 'Fim do devaneio!',
          textAlign: TextAlign.center,
          style: _tituloSonho(tamanho: 29, respiro: 0.4),
        ),
        const SizedBox(height: 6),
        Text(
          euVenci
              ? 'A turma que se cuide na revanche.'
              : '${pvStr(vencedor['nome'])} venceu com '
                    '${pvInt(vencedor['pontos'])} pontos.',
          textAlign: TextAlign.center,
          style: _textoSonho(cor: _lavanda, tamanho: 15),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 354,
                child: PartyPlacar(
                  placar: placar,
                  meuId: pvStr(view['meuId']),
                  mostrarRodada: false,
                  compacto: placar.length > 8,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (widget.isHost)
          _BotaoSonho(
            rotulo: 'Revanche!',
            icone: Icons.replay_rounded,
            cor: _coral,
            corTexto: _creme,
            onPressed: () => _agir('revanche'),
          )
        else
          Text(
            'Esperando o anfitrião decidir a revanche…',
            textAlign: TextAlign.center,
            style: _textoSonho(cor: _lavanda, tamanho: 13.5),
          ),
        const SizedBox(height: 10),
        _BotaoSonho(
          rotulo: 'Voltar',
          icone: Icons.home_rounded,
          cor: _creme.withValues(alpha: 0.16),
          corTexto: _creme,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}
