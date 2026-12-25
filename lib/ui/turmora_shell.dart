/// Casca geral da Turmora, na linguagem do Dabar (referência de
/// estrutura, sem copiar marca nem conteúdo):
///
/// - **fundo fixo escuro de caverna** atravessando as páginas
///   principais — ao arrastar, só os elementos trocam;
/// - **casca sempre visível, sem barra superior fixa**: só três
///   elementos no topo — perfil/personagem à esquerda, logo
///   Turmora no centro e configurações à direita — flutuando em
///   vidro translúcido com degradê de sombra atrás;
/// - **barra inferior flutuante translúcida, só ícones**, um pouco
///   acima da base; páginas principais arrastando para o lado
///   ([PageView]) com som também ao arrastar e ao tocar na barra;
/// - conteúdo ocupando a tela inteira e rolando por baixo do
///   topo e da barra inferior, sem corte nas bordas, com
///   degradê de sombra em cima e embaixo (por baixo dos
///   elementos flutuantes, nunca tampando-os); o respiro inicial/
///   final é padding interno da rolagem ([respiroTopoCasca]/
///   [respiroBaseCasca]), não uma faixa fixa;
/// - cards transparentes de vidro com borda fina chamativa na cor
///   da seção/jogo, simetria, textos centrados/justificados
///   quando corridos, poucos elementos por página e sem letrinha
///   miúda; modais em folha escura flutuante com medalhão e
///   título centrado.
///
/// A identidade colorida própria de cada jogo continua: a casca
/// empresta fundo, vidro, botões e modais, nunca apaga a cor.
library;

import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../services/sound_service.dart';
import 'brand.dart';
import 'motion.dart';

/// Card de vidro transparente com borda fina chamativa na cor da
/// seção/jogo.
class TurmoraVidroCard extends StatelessWidget {
  const TurmoraVidroCard({
    super.key,
    required this.child,
    this.cor = TurmoraColors.yellow,
    this.padding = const EdgeInsets.all(16),
    this.raio = 20,
    this.onTap,
    this.sombra = true,
  });

  final Widget child;
  final Color cor;
  final EdgeInsets padding;
  final double raio;
  final VoidCallback? onTap;

  /// Sombra tingida na cor do card. Desligar quando o card tem
  /// arte dentro: a sombra apareceria através do vidro
  /// transparente e tingiria a faixa de texto.
  final bool sombra;

  @override
  Widget build(BuildContext context) {
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(raio),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.055),
            borderRadius: BorderRadius.circular(raio),
            border: Border.all(color: cor.withValues(alpha: 0.75), width: 1.3),
            boxShadow: sombra
                ? [
                    BoxShadow(
                      color: cor.withValues(alpha: 0.14),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: child,
        ),
      ),
    );
    if (onTap == null) return card;
    return TurmoraPressable(
      scale: 0.985,
      child: GestureDetector(
        onTap: () {
          ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
          onTap!();
        },
        child: card,
      ),
    );
  }
}

/// Botão redondo flutuante de vidro (filtros à esquerda, ação à
/// direita, perto da barra inferior — simétricos).
class TurmoraBotaoRedondo extends StatelessWidget {
  const TurmoraBotaoRedondo({
    super.key,
    required this.icone,
    required this.onTap,
    this.cor = TurmoraColors.yellow,
    this.tooltip,
    this.selo,
    this.tamanho = 52,
  });

  final IconData icone;
  final VoidCallback? onTap;
  final Color cor;
  final String? tooltip;
  final String? selo;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final botao = Semantics(
      button: true,
      label: tooltip,
      child: TurmoraPressable(
        scale: 0.92,
        child: GestureDetector(
          onTap: onTap == null
              ? null
              : () {
                  ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                  onTap!();
                },
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                width: tamanho,
                height: tamanho,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: cor.withValues(alpha: 0.85),
                    width: 1.4,
                  ),
                ),
                child: Icon(icone, color: cor, size: tamanho * 0.46),
              ),
            ),
          ),
        ),
      ),
    );
    if (selo == null) return botao;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        botao,
        Positioned(
          top: -5,
          right: -5,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: TurmoraColors.coral,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: TurmoraColors.ink, width: 1.3),
            ),
            child: Text(
              selo!,
              style: const TextStyle(
                color: TurmoraColors.paper,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Título de página que rola/recolhe com o conteúdo (sem card
/// atrás, centrado).
class TurmoraTituloPagina extends StatelessWidget {
  const TurmoraTituloPagina(this.texto, {super.key, this.cor});

  final String texto;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
      child: Text(
        texto,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: cor ?? TurmoraColors.paper,
          fontSize: 26,
          height: 1.1,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.4,
          shadows: const [
            Shadow(
              color: Color(0xAA000000),
              offset: Offset(0, 2),
              blurRadius: 8,
            ),
          ],
        ),
      ),
    );
  }
}

/// Respiro interno inicial das páginas da casca: a rolagem
/// ocupa a tela inteira e passa por baixo do topo flutuante;
/// este valor só afasta o primeiro elemento no repouso.
double respiroTopoCasca(BuildContext context) =>
    MediaQuery.paddingOf(context).top + 64;

/// Respiro interno final das páginas da casca: idem para a
/// barra inferior flutuante.
double respiroBaseCasca(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom + 76;

/// Ícones próprios da barra, desenhados em código (sem ícone
/// genérico de biblioteca): cartas, lua, troféu, bandeira e
/// silhueta.
enum TurmoraIconeCasca { jogos, noite, ranking, missoes, perfil }

class _IconeCasca extends StatelessWidget {
  const _IconeCasca(this.tipo, {required this.cor, this.tamanho = 21});

  final TurmoraIconeCasca tipo;
  final Color cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(tamanho),
    painter: _IconeCascaPainter(tipo, cor),
  );
}

class _IconeCascaPainter extends CustomPainter {
  const _IconeCascaPainter(this.tipo, this.cor);

  final TurmoraIconeCasca tipo;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final traco = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final cheio = Paint()..color = cor;
    switch (tipo) {
      case TurmoraIconeCasca.jogos:
        canvas.save();
        canvas.translate(w * 0.36, h * 0.52);
        canvas.rotate(-0.22);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: w * 0.52,
              height: h * 0.74,
            ),
            Radius.circular(w * 0.1),
          ),
          traco,
        );
        canvas.restore();
        canvas.save();
        canvas.translate(w * 0.64, h * 0.48);
        canvas.rotate(0.22);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: w * 0.52,
              height: h * 0.74,
            ),
            Radius.circular(w * 0.1),
          ),
          traco,
        );
        canvas.drawCircle(Offset.zero, w * 0.09, cheio);
        canvas.restore();
      case TurmoraIconeCasca.noite:
        final lua = Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(w * 0.44, h * 0.52),
              radius: w * 0.36,
            ),
          );
        final corte = Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(w * 0.64, h * 0.4),
              radius: w * 0.32,
            ),
          );
        canvas.drawPath(
          Path.combine(PathOperation.difference, lua, corte),
          cheio,
        );
        canvas.drawCircle(Offset(w * 0.8, h * 0.22), w * 0.07, cheio);
        canvas.drawCircle(Offset(w * 0.88, h * 0.42), w * 0.05, cheio);
      case TurmoraIconeCasca.ranking:
        final taca = Path()
          ..moveTo(w * 0.28, h * 0.16)
          ..lineTo(w * 0.72, h * 0.16)
          ..lineTo(w * 0.68, h * 0.48)
          ..quadraticBezierTo(w * 0.64, h * 0.66, w * 0.5, h * 0.68)
          ..quadraticBezierTo(w * 0.36, h * 0.66, w * 0.32, h * 0.48)
          ..close();
        canvas.drawPath(taca, traco);
        canvas.drawArc(
          Rect.fromLTWH(w * 0.08, h * 0.2, w * 0.24, h * 0.3),
          -1.2,
          2.4,
          false,
          traco,
        );
        canvas.drawArc(
          Rect.fromLTWH(w * 0.68, h * 0.2, w * 0.24, h * 0.3),
          1.9,
          2.4,
          false,
          traco,
        );
        canvas.drawLine(
          Offset(w * 0.5, h * 0.68),
          Offset(w * 0.5, h * 0.82),
          traco,
        );
        canvas.drawLine(
          Offset(w * 0.32, h * 0.88),
          Offset(w * 0.68, h * 0.88),
          traco,
        );
      case TurmoraIconeCasca.missoes:
        canvas.drawLine(
          Offset(w * 0.3, h * 0.12),
          Offset(w * 0.3, h * 0.9),
          traco,
        );
        final bandeira = Path()
          ..moveTo(w * 0.3, h * 0.16)
          ..quadraticBezierTo(w * 0.55, h * 0.06, w * 0.82, h * 0.2)
          ..quadraticBezierTo(w * 0.58, h * 0.34, w * 0.3, h * 0.44)
          ..close();
        canvas.drawPath(bandeira, cheio);
      case TurmoraIconeCasca.perfil:
        canvas.drawCircle(Offset(w * 0.5, h * 0.36), w * 0.2, cheio);
        final ombros = Path()
          ..moveTo(w * 0.16, h * 0.88)
          ..quadraticBezierTo(w * 0.2, h * 0.6, w * 0.5, h * 0.6)
          ..quadraticBezierTo(w * 0.8, h * 0.6, w * 0.84, h * 0.88)
          ..close();
        canvas.drawPath(ombros, cheio);
    }
  }

  @override
  bool shouldRepaint(covariant _IconeCascaPainter old) =>
      old.tipo != tipo || old.cor != cor;
}

/// Uma página principal da casca.
class TurmoraPaginaCasca {
  const TurmoraPaginaCasca({
    required this.icone,
    required this.rotulo,
    required this.cor,
    required this.conteudo,
    this.selo,
  });

  final TurmoraIconeCasca icone;

  /// Só para acessibilidade — a barra mostra só ícones.
  final String rotulo;
  final Color cor;
  final Widget conteudo;
  final String? selo;
}

/// A casca: fundo fixo, topo flutuante, páginas arrastando para o
/// lado e barra inferior flutuante só de ícones.
class TurmoraCasca extends StatefulWidget {
  const TurmoraCasca({
    super.key,
    required this.paginas,
    required this.perfil,
    required this.acoesTopo,
    this.paginaInicial = 0,
    this.onPaginaMudou,
  });

  final List<TurmoraPaginaCasca> paginas;

  /// Perfil/personagem flutuante à esquerda do topo.
  final Widget perfil;

  /// Configurações flutuantes à direita do topo (um botão só).
  final Widget acoesTopo;

  final int paginaInicial;
  final void Function(int pagina)? onPaginaMudou;

  @override
  State<TurmoraCasca> createState() => _TurmoraCascaState();
}

class _TurmoraCascaState extends State<TurmoraCasca> {
  late final PageController _controller = PageController(
    initialPage: widget.paginaInicial,
  );
  late int _pagina = widget.paginaInicial;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _irPara(int pagina) {
    if (pagina == _pagina) return;
    _controller.animateToPage(
      pagina,
      duration: TurmoraMotion.swap,
      curve: TurmoraMotion.curve,
    );
  }

  @override
  Widget build(BuildContext context) {
    final topo = MediaQuery.paddingOf(context).top;
    final base = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const TurmoraFundoCaverna(),
          // Páginas arrastando para o lado sobre o fundo fixo.
          PageView(
            controller: _controller,
            onPageChanged: (pagina) {
              // Som também ao arrastar.
              ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
              setState(() => _pagina = pagina);
              widget.onPaginaMudou?.call(pagina);
            },
            // Tela inteira, sem faixa fixa: cada página rola por
            // baixo do topo e da barra inferior, sem corte; o
            // respiro de repouso é padding interno da rolagem.
            children: [for (final pagina in widget.paginas) pagina.conteudo],
          ),
          // Degradê atrás do topo flutuante.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topo + 134,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xE6000000),
                      Color(0xA6000000),
                      Colors.transparent,
                    ],
                    stops: [0, 0.55, 1],
                  ),
                ),
              ),
            ),
          ),
          // Degradê atrás da barra inferior.
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: base + 138,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Color(0xE6000000),
                      Color(0x8C000000),
                      Colors.transparent,
                    ],
                    stops: [0, 0.55, 1],
                  ),
                ),
              ),
            ),
          ),
          // Topo flutuante, só três elementos: perfil | logo |
          // configurações.
          Positioned(
            top: topo + 8,
            left: 14,
            right: 14,
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: widget.perfil,
                  ),
                ),
                const TurmoraLogo(
                  markSize: 34,
                  showTagline: false,
                  compact: true,
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: widget.acoesTopo,
                  ),
                ),
              ],
            ),
          ),
          // Barra inferior flutuante, só ícones, acima da base.
          Positioned(
            bottom: base + 10,
            left: 0,
            right: 0,
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < widget.paginas.length; i++)
                          _itemBarra(i),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemBarra(int indice) {
    final pagina = widget.paginas[indice];
    final ativa = indice == _pagina;
    return Semantics(
      button: true,
      selected: ativa,
      label: pagina.rotulo,
      child: GestureDetector(
        onTap: () {
          ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
          _irPara(indice);
        },
        child: AnimatedContainer(
          duration: TurmoraMotion.micro,
          curve: TurmoraMotion.curve,
          width: ativa ? 46 : 40,
          height: 38,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: ativa
                ? pagina.cor.withValues(alpha: 0.22)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: ativa
                  ? pagina.cor.withValues(alpha: 0.9)
                  : Colors.transparent,
              width: 1.3,
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              _IconeCasca(
                pagina.icone,
                cor: ativa ? pagina.cor : TurmoraColors.muted,
                tamanho: 21,
              ),
              if (pagina.selo != null)
                Positioned(
                  top: 2,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: TurmoraColors.coral,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      pagina.selo!,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Modal em folha escura flutuante: medalhão e título centrados,
/// vidro translúcido, borda fina na cor da seção.
Future<T?> mostrarFolhaTurmora<T>(
  BuildContext context, {
  required String titulo,
  required IconData icone,
  required Color cor,
  required Widget child,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        bottom: MediaQuery.paddingOf(sheetContext).bottom + 14,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.86,
            ),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            decoration: BoxDecoration(
              color: const Color(0xE612141C),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: cor.withValues(alpha: 0.8), width: 1.4),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: cor.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: cor.withValues(alpha: 0.9),
                          width: 1.6,
                        ),
                      ),
                      child: Icon(icone, color: cor, size: 29),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    titulo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 16),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
