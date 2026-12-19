/// **Desenho** — telas do telefone desenhado (estilo Gartic Phone).
///
/// Arte do jogo: **ateliê / galeria** — parede verde-petróleo com
/// focos de luz e rodapé de madeira, folhas de papel de desenho
/// texturizado presas com fita adesiva, quadros em moldura de
/// madeira e dourado com passe-partout, plaquinhas de latão de
/// galeria, paleta de guache (vermelho, ocre, ultramar, verde
/// folha, rosa giz), títulos como escritos a pincel (serifa
/// itálica com sublinhado de pincelada), botões como pincelada de
/// tinta com pingos, potes de tinta no canvas sobre prancheta de
/// madeira, ícones desenhados à mão em [CustomPaint] (traço
/// tremido de lápis) e transições de virar folha. Nada do molde
/// visual genérico: os widgets de tema são próprios deste arquivo;
/// de `party_common` vêm só a leitura da visão e a orientação.
///
/// Fluxo: explicação em tela inteira só avançando no toque (pausa
/// o relógio com `cena_aberta`/`cena_fechada`) → escolher/escrever
/// o tema → desenhar no canvas (cores, espessuras, borracha,
/// desfazer, limpar; enviar trava) → palpitar vendo só o desenho
/// → revelação deitada corrente por corrente, passo a passo,
/// todo mundo confirmando para o próximo → votação deitada no
/// finalista mais engraçado → placar → pódio com revanche.
///
/// Orientação: em pé para explicar, tema, desenhar e palpitar;
/// deitado para revelação e votação, cabendo inteiro **sem
/// rolagem nem corte** (plaquinha pequenininha no topo, grade de
/// quadros calculada pelo espaço, avatares e botão menores
/// embaixo). Tempo só na hora de responder; o resto espera todo
/// mundo confirmar. Som por momento com `tocarMomento(...,
/// jogo: 'desenho')` e efeitos existentes.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/desenho_content.dart';
import '../game/desenho_engine.dart';
import '../game/desenho_solo.dart';
import '../multiplayer/desenho_adapter.dart';
import '../services/sound_service.dart';
import 'capa_jogo.dart' show JogoTurmora;
import 'game_guide.dart';
import 'integracao_turmora.dart'
    show RegistradorFimDePartida, carregarPerfilLocal;
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'motion.dart';
import 'celebracao.dart';
import 'party_common.dart'
    show
        EscolhaModoDeJogo,
        ModoDeJogo,
        TrocarModoButton,
        partyAplicarOrientacao,
        pvAvatarId,
        pvBool,
        pvCorId,
        pvEstilo,
        pvInt,
        pvMap,
        pvMapList,
        pvStr,
        pvStrList;
import 'player_avatar.dart';
import 'sound_control.dart';

/// Paleta própria do Desenho: parede de galeria, papel de desenho
/// e tintas guache.
abstract final class DesenhoColors {
  /// Parede verde-petróleo da galeria.
  static const parede = Color(0xFF1E4A44);
  static const paredeClara = Color(0xFF2A6157);
  static const paredeEscura = Color(0xFF14332E);

  /// Papel de desenho creme e sua sombra quente.
  static const papel = Color(0xFFF7ECD2);
  static const papelClaro = Color(0xFFFFF8E7);
  static const papelEscuro = Color(0xFFEBD9B4);

  /// Grafite/tinta dos contornos e do texto sobre papel.
  static const tinta = Color(0xFF2B2620);
  static const grafiteSuave = Color(0xFF6B5D4F);

  /// Madeira da moldura/prancheta e dourado do filete/plaquinha.
  static const madeira = Color(0xFF8A5A33);
  static const madeiraEscura = Color(0xFF5E3B1F);
  static const dourado = Color(0xFFC9973F);
  static const latao = Color(0xFFE3B95C);

  /// Fita adesiva translúcida dos cantos das folhas.
  static const fita = Color(0xFFE8C87E);

  /// Guaches.
  static const vermelho = Color(0xFFD64541);
  static const rosa = Color(0xFFE85D8A);
  static const amarelo = Color(0xFFE9B44C);
  static const ocre = Color(0xFFD98E32);
  static const turquesa = Color(0xFF2AA198);
  static const azul = Color(0xFF2E5EAA);
  static const verde = Color(0xFF3E9B6B);
  static const roxo = Color(0xFF7B5EA7);
}

/// Cores da canetinha (ARGB iguais aos dos bots).
const List<Color> desenhoCoresCanvas = [
  Color(0xFF21183E),
  Color(0xFFE63B4E),
  Color(0xFFFF8A3D),
  Color(0xFFFFC83D),
  Color(0xFF2EA471),
  Color(0xFF2ED3C6),
  Color(0xFF3196FF),
  Color(0xFF9B6BFF),
  Color(0xFFFF7AC6),
  Color(0xFF8A5A33),
];

/// Tons claros de guache para folhas coloridas (texto grafite
/// continua legível por cima).
const List<Color> _folhasColoridas = [
  Color(0xFFF6D98B), // ocre claro
  Color(0xFFF4B8C9), // rosa giz
  Color(0xFFA8DCD2), // turquesa claro
  Color(0xFFB9CDEB), // ultramar claro
  Color(0xFFBFE3C8), // verde folha claro
];

Color _escurecer(Color cor, [double fracao = 0.22]) =>
    Color.lerp(cor, DesenhoColors.tinta, fracao)!;

Color _clarear(Color cor, [double fracao = 0.25]) =>
    Color.lerp(cor, Colors.white, fracao)!;

/// Título como escrito a pincel: serifa itálica pesada, leve
/// inclinação e sublinhado de pincelada na cor de destaque.
TextStyle _estiloPincel({
  required Color cor,
  required double tamanho,
  bool italico = true,
}) => TextStyle(
  color: cor,
  fontFamily: 'serif',
  fontSize: tamanho,
  height: 1.12,
  fontWeight: FontWeight.w900,
  fontStyle: italico ? FontStyle.italic : FontStyle.normal,
  letterSpacing: -0.2,
);

/// Texto de apoio sobre a parede (claro) ou sobre papel (grafite).
TextStyle _estiloApoio({required bool sobrePapel, double tamanho = 14}) =>
    TextStyle(
      color: sobrePapel
          ? DesenhoColors.grafiteSuave
          : DesenhoColors.papel.withValues(alpha: 0.88),
      fontSize: tamanho,
      height: 1.42,
      fontWeight: FontWeight.w700,
    );

// ---------------------------------------------------------------------------
// Parede da galeria (fundo de todas as telas do jogo)
// ---------------------------------------------------------------------------

/// Parede verde-petróleo com focos de luz, boiserie, rodapé e
/// assoalho de madeira pintados à mão.
class _ParedeGaleria extends StatelessWidget {
  const _ParedeGaleria({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                DesenhoColors.paredeClara,
                DesenhoColors.parede,
                DesenhoColors.paredeEscura,
              ],
              stops: [0, 0.55, 1],
            ),
          ),
        ),
        const Positioned.fill(child: CustomPaint(painter: _ParedePainter())),
        child,
      ],
    );
  }
}

class _ParedePainter extends CustomPainter {
  const _ParedePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final assoalhoY = h * 0.92;

    // Focos de luz quentes descendo do teto.
    for (final fracao in [0.22, 0.5, 0.78]) {
      final topo = Offset(w * fracao, -10);
      final cone = Path()
        ..moveTo(topo.dx - 14, topo.dy)
        ..lineTo(topo.dx + 14, topo.dy)
        ..lineTo(topo.dx + w * 0.17, h * 0.62)
        ..lineTo(topo.dx - w * 0.17, h * 0.62)
        ..close();
      canvas.drawPath(
        cone,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              DesenhoColors.latao.withValues(alpha: 0.16),
              DesenhoColors.latao.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(0, 0, w, h * 0.62)),
      );
      // Lumináriazinha no teto.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(topo.dx, 4), width: 30, height: 12),
          const Radius.circular(4),
        ),
        Paint()..color = DesenhoColors.tinta.withValues(alpha: 0.85),
      );
    }

    // Textura de reboco: pontinhos determinísticos bem discretos.
    var semente = 1234567;
    double proximo() {
      semente = (semente * 1103515245 + 12345) & 0x7fffffff;
      return semente / 0x7fffffff;
    }

    final reboco = Paint()..color = Colors.white.withValues(alpha: 0.045);
    final rebocoEscuro = Paint()
      ..color = DesenhoColors.paredeEscura.withValues(alpha: 0.35);
    for (var i = 0; i < 260; i++) {
      final x = proximo() * w;
      final y = proximo() * assoalhoY;
      canvas.drawCircle(
        Offset(x, y),
        0.8 + proximo() * 1.6,
        i.isEven ? reboco : rebocoEscuro,
      );
    }

    // Boiserie: moldura de parede na parte de baixo.
    final molduraParede = Paint()
      ..color = DesenhoColors.papel.withValues(alpha: 0.13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final topoBoiserie = h * 0.74;
    canvas.drawLine(
      Offset(0, topoBoiserie),
      Offset(w, topoBoiserie),
      molduraParede,
    );
    final larguraPainel = w / 3;
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTRB(
          i * larguraPainel + 16,
          topoBoiserie + 14,
          (i + 1) * larguraPainel - 16,
          assoalhoY - 12,
        ),
        molduraParede,
      );
    }

    // Assoalho de madeira com tábuas em perspectiva simples.
    canvas.drawRect(
      Rect.fromLTRB(0, assoalhoY, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [DesenhoColors.madeira, DesenhoColors.madeiraEscura],
        ).createShader(Rect.fromLTRB(0, assoalhoY, w, h)),
    );
    final tabua = Paint()
      ..color = DesenhoColors.madeiraEscura.withValues(alpha: 0.55)
      ..strokeWidth = 1.6;
    canvas.drawLine(Offset(0, assoalhoY), Offset(w, assoalhoY), tabua);
    for (var i = -2; i <= 6; i++) {
      canvas.drawLine(
        Offset(w * i / 4, assoalhoY),
        Offset(w * (i / 4 - 0.06), h),
        tabua,
      );
    }
    // Rodapé claro entre parede e assoalho.
    canvas.drawRect(
      Rect.fromLTRB(0, assoalhoY - 7, w, assoalhoY),
      Paint()..color = DesenhoColors.papelEscuro.withValues(alpha: 0.8),
    );

    // Vinheta suave nas bordas.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          radius: 1.15,
          colors: [
            Colors.transparent,
            DesenhoColors.paredeEscura.withValues(alpha: 0.42),
          ],
          stops: const [0.62, 1],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Textura de papel de desenho: fibras curtas e pontinhos.
class _TexturaPapelPainter extends CustomPainter {
  const _TexturaPapelPainter({this.semente = 987654});

  final int semente;

  @override
  void paint(Canvas canvas, Size size) {
    var s = semente;
    double proximo() {
      s = (s * 1103515245 + 12345) & 0x7fffffff;
      return s / 0x7fffffff;
    }

    final fibra = Paint()
      ..color = DesenhoColors.grafiteSuave.withValues(alpha: 0.07)
      ..strokeWidth = 1;
    for (var i = 0; i < 90; i++) {
      final x = proximo() * size.width;
      final y = proximo() * size.height;
      final angulo = proximo() * math.pi;
      final comp = 3 + proximo() * 7;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + math.cos(angulo) * comp, y + math.sin(angulo) * comp),
        fibra,
      );
    }
    final ponto = Paint()..color = DesenhoColors.ocre.withValues(alpha: 0.08);
    for (var i = 0; i < 60; i++) {
      canvas.drawCircle(
        Offset(proximo() * size.width, proximo() * size.height),
        0.7 + proximo(),
        ponto,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TexturaPapelPainter oldDelegate) =>
      oldDelegate.semente != semente;
}

/// Pedaço de fita adesiva translúcida com bordas rasgadas.
class _Fita extends StatelessWidget {
  const _Fita({this.angulo = -0.6});

  final double angulo;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angulo,
      child: ClipPath(
        clipper: const _FitaClipper(),
        child: Container(
          width: 54,
          height: 18,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                DesenhoColors.fita.withValues(alpha: 0.72),
                DesenhoColors.fita.withValues(alpha: 0.5),
                DesenhoColors.fita.withValues(alpha: 0.68),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FitaClipper extends CustomClipper<Path> {
  const _FitaClipper();

  @override
  Path getClip(Size size) {
    final caminho = Path()..moveTo(3, 0);
    // Bordas curtas serrilhadas, como fita rasgada na mão.
    for (var y = 0.0; y < size.height; y += 4.5) {
      caminho.lineTo(y % 9 < 4.5 ? 0 : 3.5, y + 4.5);
    }
    caminho.lineTo(size.width - 3, size.height);
    for (var y = size.height; y > 0; y -= 4.5) {
      caminho.lineTo(size.width - (y % 9 < 4.5 ? 0 : 3.5), y - 4.5);
    }
    caminho.close();
    return caminho;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Folha de papel de desenho presa na parede: textura, sombra
/// suave, leve rotação e fita nos cantos de cima.
class _FolhaPapel extends StatelessWidget {
  const _FolhaPapel({
    required this.child,
    this.cor = DesenhoColors.papel,
    this.padding = const EdgeInsets.all(18),
    this.rotacao = 0,
    this.bordaCor,
    this.bordaLargura = 1.6,
    this.onTap,
  });

  final Widget child;
  final Color cor;
  final EdgeInsets padding;
  final double rotacao;
  final Color? bordaCor;
  final double bordaLargura;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final folha = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: padding,
          decoration: BoxDecoration(
            color: cor,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color:
                  bordaCor ??
                  DesenhoColors.grafiteSuave.withValues(alpha: 0.45),
              width: bordaLargura,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                offset: const Offset(3, 6),
                blurRadius: 10,
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: const _TexturaPapelPainter()),
                ),
              ),
              child,
            ],
          ),
        ),
        ...[
          const Positioned(top: -8, left: 10, child: _Fita(angulo: -0.55)),
          const Positioned(top: -8, right: 10, child: _Fita(angulo: 0.55)),
        ],
      ],
    );
    final girada = rotacao == 0
        ? folha
        : Transform.rotate(angle: rotacao, child: folha);
    if (onTap == null) return girada;
    return TurmoraPressable(
      scale: 0.985,
      child: GestureDetector(onTap: onTap, child: girada),
    );
  }
}

/// Quadro emoldurado: madeira por fora, filete dourado,
/// passe-partout creme e a obra dentro.
class _Moldura extends StatelessWidget {
  const _Moldura({
    required this.child,
    this.dourada = false,
    this.espessura = 9,
    this.passePartout = 8,
    this.rotacao = 0,
  });

  final Widget child;
  final bool dourada;
  final double espessura;
  final double passePartout;
  final double rotacao;

  @override
  Widget build(BuildContext context) {
    final quadro = Container(
      padding: EdgeInsets.all(espessura),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dourada
              ? const [
                  Color(0xFFE3B95C),
                  Color(0xFFB07F2E),
                  Color(0xFFD9A94A),
                  Color(0xFF8F641F),
                ]
              : const [
                  Color(0xFF9A6A3D),
                  DesenhoColors.madeiraEscura,
                  Color(0xFF7C4F28),
                  Color(0xFF4E3016),
                ],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DesenhoColors.tinta, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            offset: const Offset(3, 7),
            blurRadius: 12,
          ),
        ],
      ),
      child: Container(
        padding: EdgeInsets.all(passePartout),
        decoration: BoxDecoration(
          color: DesenhoColors.papelClaro,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: DesenhoColors.dourado, width: 1.4),
        ),
        child: child,
      ),
    );
    if (rotacao == 0) return quadro;
    return Transform.rotate(angle: rotacao, child: quadro);
  }
}

/// Plaquinha de latão de galeria (nome da obra / etapa).
class _Plaquinha extends StatelessWidget {
  const _Plaquinha(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF0D189), DesenhoColors.latao, Color(0xFFB98A35)],
        ),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: DesenhoColors.madeiraEscura, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            offset: const Offset(2, 3),
            blurRadius: 5,
          ),
        ],
      ),
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: DesenhoColors.tinta,
          fontSize: 12,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

/// Sublinhado de pincelada: traço afunilado e ondulado.
class _PinceladaPainter extends CustomPainter {
  const _PinceladaPainter(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final caminho = Path()
      ..moveTo(1, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.3,
        size.height * 0.1,
        size.width * 0.58,
        size.height * 0.45,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.75,
        size.width - 1,
        size.height * 0.3,
      )
      ..quadraticBezierTo(
        size.width * 0.6,
        size.height * 0.95,
        size.width * 0.3,
        size.height * 0.8,
      )
      ..quadraticBezierTo(
        size.width * 0.12,
        size.height * 0.72,
        1,
        size.height * 0.62,
      )
      ..close();
    canvas.drawPath(caminho, Paint()..color = cor.withValues(alpha: 0.9));
    // Cerdas: risquinhos mais claros dentro da pincelada.
    final cerda = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final y = size.height * (0.32 + i * 0.16);
      canvas.drawLine(
        Offset(size.width * 0.08, y),
        Offset(size.width * (0.55 + i * 0.09), y - size.height * 0.14),
        cerda,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PinceladaPainter oldDelegate) =>
      oldDelegate.cor != cor;
}

/// Título a pincel com sublinhado de tinta.
class _TituloPincel extends StatelessWidget {
  const _TituloPincel(
    this.texto, {
    this.cor = DesenhoColors.papel,
    this.destaque = DesenhoColors.amarelo,
    this.tamanho = 27,
    this.alinhamento = TextAlign.left,
  });

  final String texto;
  final Color cor;
  final Color destaque;
  final double tamanho;
  final TextAlign alinhamento;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.008,
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: alinhamento == TextAlign.center
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            texto,
            textAlign: alinhamento,
            style: _estiloPincel(cor: cor, tamanho: tamanho).copyWith(
              shadows: [
                Shadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  offset: const Offset(1.5, 2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          SizedBox(
            width: math.min(190, 44 + texto.length * tamanho * 0.34),
            height: 9,
            child: CustomPaint(painter: _PinceladaPainter(destaque)),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ícones desenhados à mão (traço tremido de lápis/giz)
// ---------------------------------------------------------------------------

enum _IconeMaoTipo {
  pincel,
  lapis,
  lampada,
  olho,
  trofeu,
  ampulheta,
  aviao,
  check,
  dado,
  borracha,
  desfazer,
  balde,
  seta,
  casa,
  revanche,
  livro,
  sombras,
}

/// Ícone desenhado à mão: cada traço é pintado duas vezes, a
/// segunda deslocada e translúcida, como esboço a lápis.
class _IconeMao extends StatelessWidget {
  const _IconeMao(
    this.tipo, {
    this.cor = DesenhoColors.tinta,
    this.tamanho = 24,
  });

  final _IconeMaoTipo tipo;
  final Color cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tamanho,
      height: tamanho,
      child: CustomPaint(
        painter: _IconeMaoPainter(
          tipo: tipo,
          cor: cor,
          espessura: 2.6 * tamanho / 24,
        ),
      ),
    );
  }
}

class _IconeMaoPainter extends CustomPainter {
  const _IconeMaoPainter({
    required this.tipo,
    required this.cor,
    required this.espessura,
  });

  final _IconeMaoTipo tipo;
  final Color cor;
  final double espessura;

  @override
  void paint(Canvas canvas, Size size) {
    final escala = size.width / 48;
    canvas.scale(escala);
    final traco = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessura / escala * 0.62
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final esboco = Paint()
      ..color = cor.withValues(alpha: 0.32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = traco.strokeWidth * 0.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final preenchimento = Paint()..color = cor;

    void desenhar(Path caminho, {bool preencher = false}) {
      canvas.save();
      canvas.translate(1.1, 0.8);
      canvas.drawPath(caminho, esboco);
      canvas.restore();
      canvas.drawPath(caminho, preencher ? preenchimento : traco);
    }

    Path linha(List<Offset> pontos, {bool fechar = false}) {
      final caminho = Path()..moveTo(pontos.first.dx, pontos.first.dy);
      for (final ponto in pontos.skip(1)) {
        caminho.lineTo(ponto.dx, ponto.dy);
      }
      if (fechar) caminho.close();
      return caminho;
    }

    switch (tipo) {
      case _IconeMaoTipo.pincel:
        // Cabo diagonal, virola e cerdas com gota de tinta.
        desenhar(linha([const Offset(33, 5), const Offset(20, 25)]));
        desenhar(
          linha([
            const Offset(15, 21),
            const Offset(25, 27),
            const Offset(21, 33),
            const Offset(12, 27),
          ], fechar: true),
        );
        desenhar(
          Path()
            ..moveTo(12, 27)
            ..quadraticBezierTo(6, 36, 7, 43)
            ..quadraticBezierTo(15, 40, 21, 33),
        );
        canvas.drawCircle(const Offset(9, 45), 2.2, preenchimento);
      case _IconeMaoTipo.lapis:
        desenhar(
          linha([
            const Offset(36, 6),
            const Offset(42, 12),
            const Offset(18, 36),
            const Offset(8, 40),
            const Offset(12, 30),
          ], fechar: true),
        );
        desenhar(linha([const Offset(12, 30), const Offset(18, 36)]));
        desenhar(linha([const Offset(32, 10), const Offset(38, 16)]));
      case _IconeMaoTipo.lampada:
        desenhar(
          Path()
            ..moveTo(16, 34)
            ..quadraticBezierTo(8, 28, 9, 19)
            ..quadraticBezierTo(11, 8, 24, 7)
            ..quadraticBezierTo(37, 8, 39, 19)
            ..quadraticBezierTo(40, 28, 32, 34),
        );
        desenhar(linha([const Offset(18, 39), const Offset(30, 39)]));
        desenhar(linha([const Offset(20, 44), const Offset(28, 44)]));
        for (final (x, y) in [(6.0, 10.0), (42.0, 10.0), (24.0, 2.5)]) {
          canvas.drawCircle(Offset(x, y), 1.8, preenchimento);
        }
      case _IconeMaoTipo.olho:
        desenhar(
          Path()
            ..moveTo(4, 24)
            ..quadraticBezierTo(16, 10, 24, 10)
            ..quadraticBezierTo(34, 10, 44, 24)
            ..quadraticBezierTo(34, 37, 24, 37)
            ..quadraticBezierTo(15, 37, 4, 24),
        );
        canvas.drawCircle(
          const Offset(24, 24),
          6.5,
          Paint()
            ..color = cor
            ..style = PaintingStyle.stroke
            ..strokeWidth = traco.strokeWidth,
        );
        canvas.drawCircle(const Offset(24, 24), 2.6, preenchimento);
      case _IconeMaoTipo.trofeu:
        desenhar(
          Path()
            ..moveTo(14, 7)
            ..lineTo(34, 7)
            ..quadraticBezierTo(34, 22, 24, 25)
            ..quadraticBezierTo(14, 22, 14, 7),
        );
        desenhar(
          Path()
            ..moveTo(14, 11)
            ..quadraticBezierTo(5, 12, 7, 18)
            ..quadraticBezierTo(9, 23, 15, 22),
        );
        desenhar(
          Path()
            ..moveTo(34, 11)
            ..quadraticBezierTo(43, 12, 41, 18)
            ..quadraticBezierTo(39, 23, 33, 22),
        );
        desenhar(linha([const Offset(24, 25), const Offset(24, 34)]));
        desenhar(linha([const Offset(15, 41), const Offset(33, 41)]));
        desenhar(linha([const Offset(18, 34), const Offset(30, 34)]));
      case _IconeMaoTipo.ampulheta:
        desenhar(linha([const Offset(13, 6), const Offset(35, 6)]));
        desenhar(linha([const Offset(13, 42), const Offset(35, 42)]));
        desenhar(
          Path()
            ..moveTo(16, 6)
            ..quadraticBezierTo(17, 17, 24, 23)
            ..quadraticBezierTo(31, 17, 32, 6),
        );
        desenhar(
          Path()
            ..moveTo(16, 42)
            ..quadraticBezierTo(17, 31, 24, 25)
            ..quadraticBezierTo(31, 31, 32, 42),
        );
        canvas.drawCircle(const Offset(24, 37), 2.4, preenchimento);
      case _IconeMaoTipo.aviao:
        desenhar(
          linha([
            const Offset(5, 24),
            const Offset(43, 7),
            const Offset(33, 42),
            const Offset(23, 30),
          ], fechar: true),
        );
        desenhar(linha([const Offset(23, 30), const Offset(43, 7)]));
      case _IconeMaoTipo.check:
        desenhar(
          Path()
            ..moveTo(8, 26)
            ..quadraticBezierTo(15, 33, 19, 38)
            ..quadraticBezierTo(27, 24, 41, 10),
        );
      case _IconeMaoTipo.dado:
        desenhar(
          Path()..addRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTRB(8, 8, 40, 40),
              const Radius.circular(8),
            ),
          ),
        );
        for (final (x, y) in [
          (17.0, 17.0),
          (31.0, 17.0),
          (24.0, 24.0),
          (17.0, 31.0),
          (31.0, 31.0),
        ]) {
          canvas.drawCircle(Offset(x, y), 2.8, preenchimento);
        }
      case _IconeMaoTipo.borracha:
        desenhar(
          linha([
            const Offset(10, 36),
            const Offset(28, 14),
            const Offset(40, 24),
            const Offset(28, 38),
            const Offset(14, 38),
          ], fechar: true),
        );
        desenhar(linha([const Offset(20, 25), const Offset(32, 35)]));
        desenhar(linha([const Offset(8, 44), const Offset(42, 44)]));
      case _IconeMaoTipo.desfazer:
        desenhar(
          Path()
            ..moveTo(17, 13)
            ..quadraticBezierTo(34, 8, 39, 20)
            ..quadraticBezierTo(43, 32, 32, 38)
            ..quadraticBezierTo(22, 43, 13, 36),
        );
        desenhar(
          linha([
            const Offset(8, 22),
            const Offset(17, 12),
            const Offset(27, 19),
          ]),
        );
      case _IconeMaoTipo.balde:
        desenhar(
          linha([
            const Offset(12, 15),
            const Offset(36, 15),
            const Offset(33, 41),
            const Offset(15, 41),
          ], fechar: true),
        );
        desenhar(
          Path()
            ..moveTo(15, 15)
            ..quadraticBezierTo(24, 4, 33, 15),
        );
        canvas.drawCircle(const Offset(24, 27), 3, preenchimento);
      case _IconeMaoTipo.seta:
        desenhar(
          Path()
            ..moveTo(7, 24)
            ..quadraticBezierTo(22, 22, 40, 24),
        );
        desenhar(
          linha([
            const Offset(30, 13),
            const Offset(41, 24),
            const Offset(30, 35),
          ]),
        );
      case _IconeMaoTipo.casa:
        desenhar(
          linha([
            const Offset(8, 25),
            const Offset(24, 9),
            const Offset(40, 25),
          ]),
        );
        desenhar(
          linha([
            const Offset(14, 21),
            const Offset(14, 40),
            const Offset(34, 40),
            const Offset(34, 21),
          ]),
        );
        desenhar(
          linha([
            const Offset(20, 40),
            const Offset(20, 29),
            const Offset(28, 29),
            const Offset(28, 40),
          ]),
        );
      case _IconeMaoTipo.revanche:
        desenhar(
          Path()
            ..moveTo(38, 15)
            ..quadraticBezierTo(30, 7, 20, 10)
            ..quadraticBezierTo(8, 14, 10, 27)
            ..quadraticBezierTo(12, 40, 25, 41)
            ..quadraticBezierTo(35, 41, 39, 33),
        );
        desenhar(
          linha([
            const Offset(29, 6),
            const Offset(39, 14),
            const Offset(29, 21),
          ]),
        );
      case _IconeMaoTipo.livro:
        desenhar(
          Path()
            ..moveTo(24, 13)
            ..quadraticBezierTo(16, 8, 8, 10)
            ..lineTo(8, 38)
            ..quadraticBezierTo(16, 36, 24, 40)
            ..quadraticBezierTo(32, 36, 40, 38)
            ..lineTo(40, 10)
            ..quadraticBezierTo(32, 8, 24, 13),
        );
        desenhar(linha([const Offset(24, 13), const Offset(24, 40)]));
      case _IconeMaoTipo.sombras:
        // Aspas desenhadas, para o palpite em destaque.
        desenhar(
          Path()
            ..moveTo(18, 12)
            ..quadraticBezierTo(9, 16, 10, 27)
            ..quadraticBezierTo(11, 35, 18, 35)
            ..quadraticBezierTo(24, 35, 24, 28)
            ..quadraticBezierTo(24, 22, 17, 22),
        );
        desenhar(
          Path()
            ..moveTo(38, 12)
            ..quadraticBezierTo(29, 16, 30, 27)
            ..quadraticBezierTo(31, 35, 38, 35)
            ..quadraticBezierTo(44, 35, 44, 28)
            ..quadraticBezierTo(44, 22, 37, 22),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _IconeMaoPainter oldDelegate) =>
      oldDelegate.tipo != tipo ||
      oldDelegate.cor != cor ||
      oldDelegate.espessura != espessura;
}

// ---------------------------------------------------------------------------
// Botões, escolhas, interruptor e campo de texto do ateliê
// ---------------------------------------------------------------------------

/// Botão-pincelada: tinta guache com degradê, pingos escorrendo,
/// contorno de grafite e sombra dura curta.
class _BotaoAtelie extends StatelessWidget {
  const _BotaoAtelie({
    required this.label,
    required this.onPressed,
    this.cor = DesenhoColors.vermelho,
    this.icone,
    this.iconeMaterial,
    this.compacto = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color cor;
  final _IconeMaoTipo? icone;
  final IconData? iconeMaterial;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPressed != null;
    return TurmoraPressable(
      scale: 0.97,
      enabled: habilitado,
      child: GestureDetector(
        onTap: habilitado
            ? () {
                ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                onPressed!();
              }
            : null,
        child: AnimatedOpacity(
          duration: TurmoraMotion.micro,
          opacity: habilitado ? 1 : 0.42,
          child: Container(
            height: compacto ? 46 : 57,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_clarear(cor, 0.16), cor, _escurecer(cor, 0.16)],
              ),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: DesenhoColors.tinta, width: 2.6),
              boxShadow: habilitado
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        offset: const Offset(3, 5),
                        blurRadius: 7,
                      ),
                    ]
                  : const [],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _PingosPainter(_clarear(cor, 0.3)),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icone != null) ...[
                      _IconeMao(
                        icone!,
                        cor: DesenhoColors.papelClaro,
                        tamanho: 21,
                      ),
                      const SizedBox(width: 9),
                    ] else if (iconeMaterial != null) ...[
                      Icon(
                        iconeMaterial,
                        size: 20,
                        color: DesenhoColors.papelClaro,
                      ),
                      const SizedBox(width: 9),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: DesenhoColors.papelClaro,
                          fontSize: compacto ? 14.5 : 16.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                          shadows: [
                            Shadow(
                              color: DesenhoColors.tinta.withValues(alpha: 0.3),
                              offset: const Offset(1.2, 1.6),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pingos e brilho de tinta molhada dentro do botão.
class _PingosPainter extends CustomPainter {
  const _PingosPainter(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final brilho = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(16, 7), Offset(size.width * 0.42, 5), brilho);
    final pingo = Paint()..color = cor.withValues(alpha: 0.55);
    for (final fracao in [0.16, 0.78, 0.9]) {
      final x = size.width * fracao;
      canvas.drawCircle(Offset(x, size.height - 6), 2.6, pingo);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 1.6, size.height - 15, 3.2, 10),
          const Radius.circular(2),
        ),
        pingo,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PingosPainter oldDelegate) =>
      oldDelegate.cor != cor;
}

/// Escolha única em amostras de tinta: etiquetas de papel
/// levemente tortas; a escolhida vem pintada de guache com o
/// traço de "certo" desenhado à mão.
class _EscolhaAtelie extends StatelessWidget {
  const _EscolhaAtelie({
    required this.opcoes,
    required this.selecionada,
    required this.onEscolher,
    this.cor = DesenhoColors.vermelho,
  });

  final List<(String, String)> opcoes;
  final String selecionada;
  final void Function(String id) onEscolher;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var i = 0; i < opcoes.length; i++)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth),
              child: _amostra(opcoes[i].$1, opcoes[i].$2, i),
            ),
        ],
      ),
    );
  }

  Widget _amostra(String id, String rotulo, int indice) {
    final escolhida = id == selecionada;
    return Transform.rotate(
      angle: indice.isEven ? -0.012 : 0.012,
      child: TurmoraPressable(
        scale: 0.95,
        child: GestureDetector(
          onTap: () {
            ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
            onEscolher(id);
          },
          child: AnimatedContainer(
            duration: TurmoraMotion.micro,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
            decoration: BoxDecoration(
              color: escolhida ? cor : DesenhoColors.papelClaro,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: DesenhoColors.tinta,
                width: escolhida ? 2.6 : 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: escolhida ? 0.35 : 0.18,
                  ),
                  offset: const Offset(2, 4),
                  blurRadius: 5,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (escolhida) ...[
                  const _IconeMao(
                    _IconeMaoTipo.check,
                    cor: DesenhoColors.papelClaro,
                    tamanho: 17,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    rotulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: escolhida
                          ? DesenhoColors.papelClaro
                          : DesenhoColors.tinta,
                      fontSize: 14.5,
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

/// Liga/desliga como anotação na folha: contorno tracejado de
/// lápis e chave que vira gota de tinta quando ligada.
class _InterruptorAtelie extends StatelessWidget {
  const _InterruptorAtelie({
    required this.titulo,
    required this.descricao,
    required this.ligado,
    required this.onMudar,
    this.cor = DesenhoColors.verde,
  });

  final String titulo;
  final String descricao;
  final bool ligado;
  final void Function(bool valor) onMudar;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
        onMudar(!ligado);
      },
      child: CustomPaint(
        painter: const _TracejadoPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        color: DesenhoColors.tinta,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      descricao,
                      style: const TextStyle(
                        color: DesenhoColors.grafiteSuave,
                        fontSize: 12.5,
                        height: 1.32,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              AnimatedContainer(
                duration: TurmoraMotion.swap,
                width: 56,
                height: 32,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: ligado ? cor : DesenhoColors.papelEscuro,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: DesenhoColors.tinta, width: 2.2),
                ),
                alignment: ligado
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: DesenhoColors.papelClaro,
                    shape: BoxShape.circle,
                    border: Border.all(color: DesenhoColors.tinta, width: 1.6),
                  ),
                  child: ligado
                      ? const Center(
                          child: _IconeMao(
                            _IconeMaoTipo.check,
                            cor: DesenhoColors.tinta,
                            tamanho: 14,
                          ),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TracejadoPainter extends CustomPainter {
  const _TracejadoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final traco = Paint()
      ..color = DesenhoColors.grafiteSuave.withValues(alpha: 0.65)
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    const passo = 9.0;
    const risco = 5.0;
    for (var x = 4.0; x < size.width - 4; x += passo) {
      canvas.drawLine(Offset(x, 1.5), Offset(x + risco, 1.5), traco);
      canvas.drawLine(
        Offset(x, size.height - 1.5),
        Offset(x + risco, size.height - 1.5),
        traco,
      );
    }
    for (var y = 4.0; y < size.height - 4; y += passo) {
      canvas.drawLine(Offset(1.5, y), Offset(1.5, y + risco), traco);
      canvas.drawLine(
        Offset(size.width - 1.5, y),
        Offset(size.width - 1.5, y + risco),
        traco,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Campo de escrita sobre folha pautada à mão.
class _CampoAtelie extends StatelessWidget {
  const _CampoAtelie({
    required this.controller,
    required this.hint,
    this.maxLength = 60,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final int maxLength;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: DesenhoColors.papelClaro,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DesenhoColors.tinta, width: 2.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            offset: const Offset(2, 4),
            blurRadius: 6,
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: const _TexturaPapelPainter()),
            ),
          ),
          TextField(
            controller: controller,
            maxLength: maxLength,
            autofocus: autofocus,
            style: TextStyle(
              color: DesenhoColors.tinta,
              fontFamily: 'serif',
              fontSize: 18,
              fontWeight: FontWeight.w800,
              fontStyle: FontStyle.italic,
            ),
            decoration: InputDecoration(
              hintText: hint,
              counterText: '',
              filled: false,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              hintStyle: TextStyle(
                color: DesenhoColors.grafiteSuave.withValues(alpha: 0.75),
                fontFamily: 'serif',
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w700,
              ),
            ),
            onChanged: onChanged,
            onSubmitted: onSubmitted,
          ),
        ],
      ),
    );
  }
}

/// Cronômetro como pincelada que encolhe, com os segundos numa
/// gota de tinta (só nas etapas de responder).
class _CronometroTinta extends StatelessWidget {
  const _CronometroTinta({required this.segundos, required this.total});

  final int segundos;
  final int total;

  @override
  Widget build(BuildContext context) {
    final fracao = total <= 0 ? 0.0 : (segundos / total).clamp(0.0, 1.0);
    final urgente = segundos <= 10;
    final corAtual = urgente ? DesenhoColors.vermelho : DesenhoColors.ocre;
    return Row(
      children: [
        Container(
          width: 44,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: corAtual,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(17),
              topRight: Radius.circular(17),
              bottomLeft: Radius.circular(17),
              bottomRight: Radius.circular(5),
            ),
            border: Border.all(color: DesenhoColors.tinta, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                offset: const Offset(2, 3),
                blurRadius: 5,
              ),
            ],
          ),
          child: Text(
            '${segundos}s',
            style: const TextStyle(
              color: DesenhoColors.papelClaro,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 16,
            child: CustomPaint(
              painter: _PinceladaCronometroPainter(
                fracao: fracao,
                cor: corAtual,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PinceladaCronometroPainter extends CustomPainter {
  const _PinceladaCronometroPainter({required this.fracao, required this.cor});

  final double fracao;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final meio = size.height / 2;
    // Rastro apagado da pincelada inteira.
    canvas.drawLine(
      Offset(2, meio),
      Offset(size.width - 2, meio),
      Paint()
        ..color = DesenhoColors.papel.withValues(alpha: 0.22)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    if (fracao <= 0) return;
    final fim = 2 + (size.width - 4) * fracao;
    // Pincelada viva, ondulada e afunilando na ponta.
    final caminho = Path()
      ..moveTo(2, meio - 4.5)
      ..quadraticBezierTo(fim * 0.4, meio - 7, fim - 8, meio - 2.5)
      ..quadraticBezierTo(fim + 2, meio, fim - 8, meio + 2.5)
      ..quadraticBezierTo(fim * 0.4, meio + 7, 2, meio + 4.5)
      ..close();
    canvas.drawPath(caminho, Paint()..color = cor);
    final cerda = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(8, meio - 2),
      Offset(math.max(10, fim - 16), meio - 3.4),
      cerda,
    );
  }

  @override
  bool shouldRepaint(covariant _PinceladaCronometroPainter oldDelegate) =>
      oldDelegate.fracao != fracao || oldDelegate.cor != cor;
}

/// Jogador como retratinho pendurado: avatar, nome em etiqueta de
/// papel e selo de "certo" pintado quando já confirmou/enviou.
class _ChipJogadorAtelie extends StatelessWidget {
  const _ChipJogadorAtelie({
    required this.jogador,
    this.tamanho = 42,
    this.mostrarNome = true,
    this.confirmado = false,
    this.apagado = false,
  });

  final Map<String, Object?> jogador;
  final double tamanho;
  final bool mostrarNome;
  final bool confirmado;
  final bool apagado;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: apagado ? 0.42 : 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: DesenhoColors.papelClaro,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: confirmado
                        ? DesenhoColors.verde
                        : DesenhoColors.dourado,
                    width: 2.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      offset: const Offset(1.5, 3),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: PlayerAvatar(
                  avatarId: pvAvatarId(jogador),
                  corId: pvCorId(jogador),
                  estilo: pvEstilo(jogador),
                  size: tamanho,
                ),
              ),
              if (confirmado)
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Container(
                    width: tamanho * 0.46,
                    height: tamanho * 0.46,
                    decoration: BoxDecoration(
                      color: DesenhoColors.verde,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: DesenhoColors.tinta,
                        width: 1.8,
                      ),
                    ),
                    child: Center(
                      child: _IconeMao(
                        _IconeMaoTipo.check,
                        cor: DesenhoColors.papelClaro,
                        tamanho: tamanho * 0.34,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (mostrarNome) ...[
            const SizedBox(height: 4),
            Container(
              constraints: BoxConstraints(maxWidth: tamanho + 30),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: DesenhoColors.papel,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(
                  color: DesenhoColors.grafiteSuave.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                pvStr(jogador['nome']),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: DesenhoColors.tinta,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Transição de virar folha: a etapa nova entra girando sobre a
/// borda esquerda, como página de caderno de desenho.
class _VirarFolha extends StatelessWidget {
  const _VirarFolha({required this.chave, required this.child});

  final Object chave;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduzido = TurmoraMotion.reduced(context);
    return AnimatedSwitcher(
      duration: reduzido ? Duration.zero : const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      // Sem StackFit.expand: dentro de coluna/rolagem a altura é
      // livre e a folha se dimensiona pelo conteúdo.
      layoutBuilder: (atual, anteriores) => Stack(
        alignment: Alignment.topCenter,
        children: [...anteriores, ?atual],
      ),
      transitionBuilder: (filho, animacao) {
        final giro = Tween<double>(begin: -0.32, end: 0).animate(animacao);
        return AnimatedBuilder(
          animation: giro,
          child: filho,
          builder: (context, filho) => Opacity(
            opacity: animacao.value.clamp(0.0, 1.0),
            child: Transform(
              alignment: Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0009)
                ..rotateY(giro.value),
              child: filho,
            ),
          ),
        );
      },
      child: KeyedSubtree(key: ValueKey(chave), child: child),
    );
  }
}

/// Etiqueta pedindo para girar o celular (some quando já girou).
class _AvisoGirarAtelie extends StatelessWidget {
  const _AvisoGirarAtelie({required this.querDeitada});

  final bool querDeitada;

  @override
  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    final deitada = tamanho.width > tamanho.height;
    final visivel = querDeitada != deitada;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 14,
      child: IgnorePointer(
        child: AnimatedOpacity(
          duration: TurmoraMotion.swap,
          opacity: visivel ? 1 : 0,
          child: Center(
            child: Transform.rotate(
              angle: -0.015,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: DesenhoColors.papel,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: DesenhoColors.tinta, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      offset: const Offset(2, 4),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      querDeitada
                          ? Icons.stay_current_landscape_rounded
                          : Icons.stay_current_portrait_rounded,
                      size: 19,
                      color: DesenhoColors.tinta,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      querDeitada
                          ? 'Gire o celular para ver a galeria'
                          : 'Gire o celular de volta, em pé',
                      style: const TextStyle(
                        color: DesenhoColors.tinta,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão redondo de folha para voltar / fechar / guia.
class _BotaoRedondoFolha extends StatelessWidget {
  const _BotaoRedondoFolha({
    required this.onPressed,
    this.icone,
    this.iconeMaterial,
    this.tooltip,
  });

  final VoidCallback onPressed;
  final _IconeMaoTipo? icone;
  final IconData? iconeMaterial;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final botao = TurmoraPressable(
      scale: 0.92,
      child: GestureDetector(
        onTap: () {
          ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
          onPressed();
        },
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: DesenhoColors.papel,
            shape: BoxShape.circle,
            border: Border.all(color: DesenhoColors.tinta, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                offset: const Offset(2, 3),
                blurRadius: 5,
              ),
            ],
          ),
          child: Center(
            child: icone != null
                ? Transform.rotate(
                    angle: icone == _IconeMaoTipo.seta ? math.pi : 0,
                    child: _IconeMao(
                      icone!,
                      cor: DesenhoColors.tinta,
                      tamanho: 21,
                    ),
                  )
                : Icon(iconeMaterial, size: 20, color: DesenhoColors.tinta),
          ),
        ),
      ),
    );
    if (tooltip == null) return botao;
    return Tooltip(message: tooltip!, child: botao);
  }
}

// ---------------------------------------------------------------------------
// Configuração do anfitrião por etapas (quadro pendurado + folha)
// ---------------------------------------------------------------------------

class DesenhoSetupScreen extends StatefulWidget {
  const DesenhoSetupScreen({super.key, this.modoInicial});

  /// Modo já decidido na home (ex.: "Jogar sozinho"): cai direto na
  /// configuração dele. Sem ele, a primeira decisão é o modo.
  final ModoDeJogo? modoInicial;

  @override
  State<DesenhoSetupScreen> createState() => _DesenhoSetupScreenState();
}

class _DesenhoSetupScreenState extends State<DesenhoSetupScreen> {
  static const _chaveTemasTurma = 'desenho_temas_turma';
  static const _etapas = ['Corrente', 'Tempos', 'Temas', 'Resumo'];

  /// Primeiro decide como jogar, depois configura (2026-12-19).
  /// `null` = ainda não escolheu: a tela de escolha aparece.
  late ModoDeJogo? _modoDeJogo = widget.modoInicial;

  /// Voltou para trocar de modo: a escolha reaparece com o modo
  /// anterior marcado e a configuração (e a etapa) preservadas.
  bool _mostrarEscolhaModo = false;

  int _etapa = 0;
  String _comprimento = 'media';
  int _tempoDesenho = 90;
  int _tempoPalpite = 45;
  final Set<String> _categorias = {...desenhoCategoriasIds};
  bool _temaProprio = true;
  bool _votacao = true;
  List<String> _temasTurma = [];
  PlayerProfile _perfil = const PlayerProfile();
  final _novoTemaController = TextEditingController();

  DesenhoConfig get _config => DesenhoConfig(
    comprimento: _comprimento,
    tempoDesenho: _tempoDesenho,
    tempoPalpite: _tempoPalpite,
    categorias: _categorias.toList(),
    temaProprio: _temaProprio,
    votacao: _votacao,
    temasTurma: _temasTurma,
  ).sanitized();

  bool get _ultima => _etapa >= _etapas.length - 1;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final prefs = await SharedPreferences.getInstance();
    final perfil = await carregarPerfilLocal();
    if (!mounted) return;
    final salvos = prefs.getString(_chaveTemasTurma);
    setState(() {
      _perfil = perfil;
      if (salvos != null) {
        try {
          final lista = jsonDecode(salvos);
          if (lista is List) {
            _temasTurma = [
              for (final t in lista)
                if (t is String) t,
            ];
          }
        } catch (_) {
          // Tema guardado ilegível: começa sem, sem travar a tela.
        }
      }
    });
  }

  Future<void> _guardarTemasTurma() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chaveTemasTurma, jsonEncode(_temasTurma));
  }

  @override
  void dispose() {
    _novoTemaController.dispose();
    super.dispose();
  }

  void _abrirGuia() {
    final guide = gameGuideBySlug('desenho');
    if (guide == null) return;
    showGameGuide(
      context,
      guide,
      colors: const [DesenhoColors.paredeClara, DesenhoColors.paredeEscura],
      accent: DesenhoColors.vermelho,
    );
  }

  void _escolherModo(ModoDeJogo modo) {
    // Entrar numa sala não configura nada: vai direto ao QR code.
    if (modo == ModoDeJogo.entrar) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const JoinRoomScreen()));
      return;
    }
    setState(() {
      _modoDeJogo = modo;
      _mostrarEscolhaModo = false;
    });
  }

  void _voltarParaEscolhaModo() {
    setState(() => _mostrarEscolhaModo = true);
  }

  void _abrirSolo() {
    final config = _config;
    final perfil = _perfil;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (soloContext) => _SoloSetupAtelie(
          onComecar: (bots) {
            Navigator.of(soloContext).push(
              MaterialPageRoute<void>(
                builder: (_) => DesenhoSoloScreen(
                  config: config,
                  quantidadeBots: bots,
                  nomeHumano: perfil.nome,
                  personagemHumano: _indiceAvatar(perfil.avatarId),
                  corHumano: _indiceCor(perfil.corId),
                  estiloHumano: perfil.estilo.encode(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  int _indiceAvatar(String id) {
    final i = playerAvatarOptions.indexWhere((o) => o.id == id);
    return i < 0 ? 0 : i;
  }

  int _indiceCor(String id) {
    final i = playerColorOptions.indexWhere((o) => o.id == id);
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context) {
    if (_modoDeJogo == null || _mostrarEscolhaModo) {
      final identidade = desenhoGuide.identidade;
      return EscolhaModoDeJogo(
        nomeJogo: desenhoGuide.title,
        subtituloJogo: desenhoGuide.subtitle,
        capa: 'assets/images/desenho/capa.webp',
        fundo: identidade.fundo,
        fundoClaro: identidade.fundoClaro,
        destaque: identidade.destaque,
        destaqueSecundario: identidade.destaqueSecundario,
        papel: identidade.papel,
        tinta: identidade.tinta,
        onEscolher: _escolherModo,
        onComoJogar: _abrirGuia,
        selecionado: _modoDeJogo,
      );
    }
    return Scaffold(
      backgroundColor: DesenhoColors.paredeEscura,
      body: _ParedeGaleria(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cabecalhoQuadro(),
              _etiquetasEtapas(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                  child: _VirarFolha(
                    chave: 'setup-$_etapa',
                    child: _FolhaPapel(
                      rotacao: -0.004,
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                      child: switch (_etapa) {
                        0 => _etapaCorrente(),
                        1 => _etapaTempos(),
                        2 => _etapaTemas(),
                        _ => _etapaResumo(),
                      },
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 2, 18, 18),
                child: _acoesSetup(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Capa como quadro pendurado na parede, com fio, plaquinha de
  /// latão com o nome e botões de folha nos cantos.
  Widget _cabecalhoQuadro() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            children: [
              // Fio de pendurar o quadro.
              SizedBox(
                height: 16,
                width: double.infinity,
                child: CustomPaint(painter: const _FioQuadroPainter()),
              ),
              _Moldura(
                espessura: 10,
                passePartout: 6,
                child: SizedBox(
                  height: 132,
                  width: double.infinity,
                  child: Image.asset(
                    'assets/images/desenho/capa.webp',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            top: 22,
            left: 10,
            child: _BotaoRedondoFolha(
              tooltip: 'Voltar',
              icone: _IconeMaoTipo.seta,
              // Voltar da configuração é voltar à escolha do modo
              // (de lá, o voltar sai para o catálogo), sem perder
              // o que já foi configurado.
              onPressed: _voltarParaEscolhaModo,
            ),
          ),
          Positioned(
            top: 22,
            right: 10,
            child: Row(
              children: [
                const BotaoDeSom(tamanho: 38),
                const SizedBox(width: 8),
                _BotaoRedondoFolha(
                  tooltip: 'Como jogar',
                  icone: _IconeMaoTipo.livro,
                  onPressed: _abrirGuia,
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: -14,
            child: Center(
              child: Transform.rotate(
                angle: -0.012,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFF0D189),
                        DesenhoColors.latao,
                        Color(0xFFB98A35),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: DesenhoColors.madeiraEscura,
                      width: 1.6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        offset: const Offset(2, 4),
                        blurRadius: 7,
                      ),
                    ],
                  ),
                  child: Text(
                    'RABISCO',
                    style: _estiloPincel(cor: DesenhoColors.tinta, tamanho: 27),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Etapas como etiquetinhas de papel presas com fita.
  Widget _etiquetasEtapas() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 26, 18, 0),
      child: Row(
        children: [
          for (var i = 0; i < _etapas.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Transform.rotate(
                angle: i.isEven ? -0.02 : 0.02,
                child: GestureDetector(
                  onTap: () => setState(() => _etapa = i),
                  child: AnimatedContainer(
                    duration: TurmoraMotion.micro,
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: i == _etapa
                          ? _folhasColoridas[i % _folhasColoridas.length]
                          : DesenhoColors.papel.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: DesenhoColors.tinta,
                        width: i == _etapa ? 2.2 : 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          offset: const Offset(1.5, 3),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Text(
                      _etapas[i],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: DesenhoColors.tinta,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _acoesSetup() {
    final trocarModo = Center(
      child: TrocarModoButton(
        onPressed: _voltarParaEscolhaModo,
        cor: DesenhoColors.papel,
      ),
    );
    if (!_ultima) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BotaoAtelie(
            label: 'Continuar',
            icone: _IconeMaoTipo.seta,
            cor: DesenhoColors.vermelho,
            onPressed: () => setState(() => _etapa++),
          ),
          if (_etapa == 0) ...[const SizedBox(height: 4), trocarModo],
        ],
      );
    }
    // Resumo: só a ação do modo escolhido no começo.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_modoDeJogo == ModoDeJogo.solo)
          _BotaoAtelie(
            label: 'Jogar sozinho (simulado)',
            icone: _IconeMaoTipo.pincel,
            cor: DesenhoColors.azul,
            onPressed: _abrirSolo,
          )
        else
          _BotaoAtelie(
            label: 'Criar sala e mostrar QR codes',
            iconeMaterial: Icons.qr_code_2_rounded,
            cor: DesenhoColors.vermelho,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    HostRoomScreen(adapter: DesenhoAdapter(config: _config)),
              ),
            ),
          ),
        const SizedBox(height: 4),
        trocarModo,
      ],
    );
  }

  Widget _tituloFolha(String texto, {Color destaque = DesenhoColors.vermelho}) {
    return _TituloPincel(
      texto,
      cor: DesenhoColors.tinta,
      destaque: destaque,
      tamanho: 24,
    );
  }

  Widget _etapaCorrente() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloFolha('Como gira a corrente?'),
        const SizedBox(height: 10),
        Text(
          'Cada um começa uma corrente com um tema. Ela gira: o '
          'próximo desenha, o seguinte palpita vendo só o desenho, '
          'e assim vai até o fim. Depois a turma revela tudo e vota '
          'no passo mais engraçado.',
          style: _estiloApoio(sobrePapel: true, tamanho: 14.5),
        ),
        const SizedBox(height: 20),
        _TituloPincel(
          'Comprimento da corrente',
          cor: DesenhoColors.tinta,
          destaque: DesenhoColors.amarelo,
          tamanho: 19,
        ),
        const SizedBox(height: 12),
        _EscolhaAtelie(
          opcoes: const [
            ('curta', 'Curta · até 5 passos'),
            ('media', 'Média · até 7 passos'),
            ('completa', 'Completa · todo mundo'),
          ],
          selecionada: _comprimento,
          cor: DesenhoColors.vermelho,
          onEscolher: (id) => setState(() => _comprimento = id),
        ),
        const SizedBox(height: 10),
        Text(
          'Sem ninguém repetir na mesma corrente: com pouca gente, '
          'a corrente encurta sozinha.',
          style: _estiloApoio(sobrePapel: true, tamanho: 12.5),
        ),
        const SizedBox(height: 18),
        _InterruptorAtelie(
          titulo: 'Votação no mais engraçado',
          descricao:
              'Depois da revelação, um finalista de cada corrente '
              'disputa o voto da turma. Cada voto vale 100 pontos.',
          ligado: _votacao,
          cor: DesenhoColors.rosa,
          onMudar: (valor) => setState(() => _votacao = valor),
        ),
        const SizedBox(height: 14),
        _InterruptorAtelie(
          titulo: 'Tema próprio',
          descricao:
              'Além de escolher 1 dos 3 temas sorteados, cada '
              'jogador pode escrever o tema da própria corrente.',
          ligado: _temaProprio,
          cor: DesenhoColors.ocre,
          onMudar: (valor) => setState(() => _temaProprio = valor),
        ),
      ],
    );
  }

  Widget _etapaTempos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloFolha('Tempo de desenhar'),
        const SizedBox(height: 10),
        Text(
          'Tempo só na hora de responder: revelação, votação e '
          'placar esperam todo mundo confirmar, sem relógio.',
          style: _estiloApoio(sobrePapel: true, tamanho: 14.5),
        ),
        const SizedBox(height: 18),
        _EscolhaAtelie(
          opcoes: const [
            ('60', '60s · rabisco'),
            ('90', '90s'),
            ('120', '120s · capricho'),
          ],
          selecionada: '$_tempoDesenho',
          cor: DesenhoColors.vermelho,
          onEscolher: (id) => setState(() => _tempoDesenho = int.parse(id)),
        ),
        const SizedBox(height: 26),
        _TituloPincel(
          'Tempo de palpitar',
          cor: DesenhoColors.tinta,
          destaque: DesenhoColors.turquesa,
          tamanho: 20,
        ),
        const SizedBox(height: 12),
        _EscolhaAtelie(
          opcoes: const [('30', '30s'), ('45', '45s'), ('60', '60s')],
          selecionada: '$_tempoPalpite',
          cor: DesenhoColors.turquesa,
          onEscolher: (id) => setState(() => _tempoPalpite = int.parse(id)),
        ),
        const SizedBox(height: 16),
        Text(
          'Escolher o tema inicial tem 45 segundos.',
          style: _estiloApoio(sobrePapel: true, tamanho: 13),
        ),
      ],
    );
  }

  Widget _etapaTemas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloFolha('Categorias de temas'),
        const SizedBox(height: 10),
        Text(
          'Os três temas sorteados de cada jogador saem das '
          'categorias ligadas (são mais de 250 temas no banco).',
          style: _estiloApoio(sobrePapel: true, tamanho: 14.5),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < desenhoCategorias.length; i++)
              _chipCategoria(desenhoCategorias[i], i),
          ],
        ),
        const SizedBox(height: 26),
        _TituloPincel(
          'Temas da turma',
          cor: DesenhoColors.tinta,
          destaque: DesenhoColors.amarelo,
          tamanho: 20,
        ),
        const SizedBox(height: 8),
        Text(
          'Crie temas com a cara da turma: ficam guardados neste '
          'aparelho e entram no sorteio das próximas partidas.',
          style: _estiloApoio(sobrePapel: true, tamanho: 13.5),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _CampoAtelie(
                controller: _novoTemaController,
                hint: 'Ex.: o professor de química de patins',
                onSubmitted: (_) => _adicionarTemaTurma(),
              ),
            ),
            const SizedBox(width: 10),
            _BotaoAtelie(
              label: 'Adicionar',
              iconeMaterial: Icons.add_rounded,
              cor: DesenhoColors.ocre,
              compacto: true,
              onPressed: _adicionarTemaTurma,
            ),
          ],
        ),
        if (_temasTurma.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _temasTurma.length; i++)
                Transform.rotate(
                  angle: i.isEven ? -0.015 : 0.015,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _temasTurma.remove(_temasTurma[i]));
                        _guardarTemasTurma();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _folhasColoridas[i % _folhasColoridas.length],
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: DesenhoColors.tinta,
                            width: 1.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              offset: const Offset(1.5, 3),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                _temasTurma[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: DesenhoColors.tinta,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: DesenhoColors.tinta,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _chipCategoria(DesenhoCategoria categoria, int indice) {
    final ligada = _categorias.contains(categoria.id);
    const cores = [
      DesenhoColors.vermelho,
      DesenhoColors.azul,
      DesenhoColors.verde,
      DesenhoColors.rosa,
      DesenhoColors.roxo,
      DesenhoColors.ocre,
      DesenhoColors.turquesa,
    ];
    final cor = cores[indice % cores.length];
    return Transform.rotate(
      angle: indice.isEven ? -0.014 : 0.014,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: TurmoraPressable(
          scale: 0.95,
          child: GestureDetector(
            onTap: () {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
              setState(() {
                if (ligada && _categorias.length > 1) {
                  _categorias.remove(categoria.id);
                } else {
                  _categorias.add(categoria.id);
                }
              });
            },
            child: AnimatedContainer(
              duration: TurmoraMotion.micro,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              decoration: BoxDecoration(
                color: ligada ? cor : DesenhoColors.papelClaro,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: DesenhoColors.tinta,
                  width: ligada ? 2.6 : 1.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: ligada ? 0.32 : 0.16),
                    offset: const Offset(2, 4),
                    blurRadius: 5,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (ligada) ...[
                    const _IconeMao(
                      _IconeMaoTipo.check,
                      cor: DesenhoColors.papelClaro,
                      tamanho: 16,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      categoria.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ligada
                            ? DesenhoColors.papelClaro
                            : DesenhoColors.tinta,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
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

  void _adicionarTemaTurma() {
    final tema = _novoTemaController.text.trim();
    if (tema.length < 2 || _temasTurma.contains(tema)) return;
    setState(() {
      _temasTurma = [..._temasTurma, tema];
      _novoTemaController.clear();
    });
    _guardarTemasTurma();
  }

  Widget _etapaResumo() {
    final comprimento = switch (_comprimento) {
      'curta' => 'Curta (até 5 passos)',
      'completa' => 'Completa (todo mundo na corrente)',
      _ => 'Média (até 7 passos)',
    };
    final categorias = desenhoCategorias
        .where((c) => _categorias.contains(c.id))
        .map((c) => c.nome)
        .join(', ');
    Widget linha(String rotulo, String valor) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
            child: Text(
              rotulo,
              style: const TextStyle(
                color: DesenhoColors.grafiteSuave,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(
                color: DesenhoColors.tinta,
                fontSize: 14.5,
                height: 1.35,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloFolha('Pronto para rabiscar?'),
        const SizedBox(height: 18),
        linha('Corrente', comprimento),
        linha('Desenhar', '${_tempoDesenho}s por desenho'),
        linha('Palpitar', '${_tempoPalpite}s por palpite'),
        linha('Categorias', categorias),
        linha(
          'Tema próprio',
          _temaProprio ? 'Cada um pode escrever o seu' : 'Só os sorteados',
        ),
        linha(
          'Votação',
          _votacao ? 'No passo mais engraçado (+100 por voto)' : 'Sem votação',
        ),
        if (_temasTurma.isNotEmpty)
          linha('Temas da turma', '${_temasTurma.length} no sorteio'),
        const SizedBox(height: 6),
        Text(
          'Acerte o tema original no palpite e ganhe +50 (quem '
          'desenhou ganha +50 também). Enviar trava: sem edição '
          'depois de mandar.',
          style: _estiloApoio(sobrePapel: true, tamanho: 13.5),
        ),
      ],
    );
  }
}

/// Fio em V que pendura o quadro da capa, com o preguinho no topo.
class _FioQuadroPainter extends CustomPainter {
  const _FioQuadroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fio = Paint()
      ..color = DesenhoColors.tinta.withValues(alpha: 0.75)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final prego = Offset(size.width / 2, 3);
    canvas.drawLine(prego, Offset(size.width * 0.14, size.height), fio);
    canvas.drawLine(prego, Offset(size.width * 0.86, size.height), fio);
    canvas.drawCircle(prego, 3.2, Paint()..color = DesenhoColors.dourado);
    canvas.drawCircle(
      prego,
      3.2,
      Paint()
        ..color = DesenhoColors.tinta
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Solo: escolher quantos bots e a partida simulada
// ---------------------------------------------------------------------------

class _SoloSetupAtelie extends StatefulWidget {
  const _SoloSetupAtelie({required this.onComecar});

  final void Function(int bots) onComecar;

  @override
  State<_SoloSetupAtelie> createState() => _SoloSetupAtelieState();
}

class _SoloSetupAtelieState extends State<_SoloSetupAtelie> {
  int _bots = 5;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DesenhoColors.paredeEscura,
      body: _ParedeGaleria(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _BotaoRedondoFolha(
                      tooltip: 'Voltar',
                      icone: _IconeMaoTipo.seta,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: _TituloPincel(
                        'Rabisco sozinho',
                        tamanho: 24,
                        destaque: DesenhoColors.rosa,
                      ),
                    ),
                    const BotaoDeSom(tamanho: 36),
                  ],
                ),
                const SizedBox(height: 26),
                _FolhaPapel(
                  rotacao: -0.006,
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            color: _folhasColoridas[1],
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: DesenhoColors.tinta,
                              width: 2.4,
                            ),
                          ),
                          child: const Center(
                            child: _IconeMao(
                              _IconeMaoTipo.pincel,
                              cor: DesenhoColors.tinta,
                              tamanho: 44,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'A turma simulada desenha, palpita e vota com '
                        'você: bots com personalidade, ritmo e '
                        'habilidade próprios. Dá para testar o jogo '
                        'inteiro sozinho.',
                        textAlign: TextAlign.center,
                        style: _estiloApoio(sobrePapel: true, tamanho: 15),
                      ),
                      const SizedBox(height: 24),
                      _TituloPincel(
                        'Quantos bots?',
                        cor: DesenhoColors.tinta,
                        destaque: DesenhoColors.azul,
                        tamanho: 20,
                      ),
                      const SizedBox(height: 14),
                      _EscolhaAtelie(
                        opcoes: [
                          for (var n = 2; n <= 11; n++) ('$n', '$n bots'),
                        ],
                        selecionada: '$_bots',
                        cor: DesenhoColors.azul,
                        onEscolher: (id) =>
                            setState(() => _bots = int.parse(id)),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                _BotaoAtelie(
                  label: 'Começar a partida',
                  icone: _IconeMaoTipo.pincel,
                  cor: DesenhoColors.vermelho,
                  onPressed: () => widget.onComecar(_bots),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DesenhoSoloScreen extends StatefulWidget {
  const DesenhoSoloScreen({
    super.key,
    required this.config,
    required this.quantidadeBots,
    this.nomeHumano = 'Você',
    this.personagemHumano = 0,
    this.corHumano = 0,
    this.estiloHumano = '',
  });

  final DesenhoConfig config;
  final int quantidadeBots;
  final String nomeHumano;
  final int personagemHumano;
  final int corHumano;
  final String estiloHumano;

  @override
  State<DesenhoSoloScreen> createState() => _DesenhoSoloScreenState();
}

class _DesenhoSoloScreenState extends State<DesenhoSoloScreen> {
  late final DesenhoSoloSession _sessao;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sessao = DesenhoSoloSession(
      config: widget.config,
      nomeHumano: widget.nomeHumano,
      personagemHumano: widget.personagemHumano,
      corHumano: widget.corHumano,
      estiloHumano: widget.estiloHumano,
      quantidadeBots: widget.quantidadeBots,
    );
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _sessao.tick();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    partyAplicarOrientacao(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DesenhoColors.paredeEscura,
      body: Stack(
        children: [
          DesenhoView(
            view: _sessao.view,
            isHost: true,
            onAction: (acao) {
              final tipo = acao['tipo'] as String? ?? '';
              final dados = Map<String, Object?>.of(acao)
                ..remove('kind')
                ..remove('tipo');
              _sessao.action(tipo, dados);
              if (mounted) setState(() {});
            },
            onSair: () => Navigator.of(context).maybePop(),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            left: 12,
            child: _BotaoRedondoFolha(
              tooltip: 'Sair da partida',
              iconeMaterial: Icons.close_rounded,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Explicação em folha presa na parede (só avança no toque)
// ---------------------------------------------------------------------------

class _PassoExplicacao {
  const _PassoExplicacao({
    required this.icone,
    required this.corFolha,
    required this.titulo,
    required this.texto,
  });

  final _IconeMaoTipo icone;
  final Color corFolha;
  final String titulo;
  final String texto;
}

class _ExplicacaoAtelie extends StatefulWidget {
  const _ExplicacaoAtelie({required this.onDone});

  final VoidCallback onDone;

  static const passos = [
    _PassoExplicacao(
      icone: _IconeMaoTipo.lampada,
      corFolha: Color(0xFFF6D98B),
      titulo: 'Comece sua corrente',
      texto:
          'Escolha 1 dos 3 temas sorteados — ou escreva o seu. '
          'Esse é o segredo que vai girar pela turma.',
    ),
    _PassoExplicacao(
      icone: _IconeMaoTipo.pincel,
      corFolha: Color(0xFFF4B8C9),
      titulo: 'Desenhe o que chegou',
      texto:
          'Você recebe um tema ou um palpite e desenha do seu '
          'jeito. Capricha: o próximo só vê o desenho!',
    ),
    _PassoExplicacao(
      icone: _IconeMaoTipo.olho,
      corFolha: Color(0xFFA8DCD2),
      titulo: 'Palpite sem espiar',
      texto:
          'Você vê só o desenho e escreve o que acha que é. '
          'Acertar o tema original vale pontos extras.',
    ),
    _PassoExplicacao(
      icone: _IconeMaoTipo.trofeu,
      corFolha: Color(0xFFB9CDEB),
      titulo: 'Revele e vote',
      texto:
          'No fim, cada corrente é revelada passo a passo e a '
          'turma vota no desenho ou palpite mais engraçado.',
    ),
  ];

  @override
  State<_ExplicacaoAtelie> createState() => _ExplicacaoAtelieState();
}

class _ExplicacaoAtelieState extends State<_ExplicacaoAtelie> {
  int _passo = 0;

  void _avancar() {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    if (_passo >= _ExplicacaoAtelie.passos.length - 1) {
      widget.onDone();
    } else {
      setState(() => _passo++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final passo = _ExplicacaoAtelie.passos[_passo];
    final ultimo = _passo == _ExplicacaoAtelie.passos.length - 1;
    return Material(
      color: DesenhoColors.paredeEscura,
      child: _ParedeGaleria(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const _Plaquinha('RABISCO · COMO JOGA'),
                    const Spacer(),
                    const BotaoDeSom(tamanho: 34),
                  ],
                ),
                const Spacer(),
                _VirarFolha(
                  chave: 'explicacao-$_passo',
                  child: _FolhaPapel(
                    rotacao: _passo.isEven ? -0.01 : 0.01,
                    padding: const EdgeInsets.fromLTRB(24, 30, 24, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 102,
                          height: 102,
                          decoration: BoxDecoration(
                            color: passo.corFolha,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: DesenhoColors.tinta,
                              width: 2.6,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.22),
                                offset: const Offset(2, 4),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: Center(
                            child: _IconeMao(
                              passo.icone,
                              cor: DesenhoColors.tinta,
                              tamanho: 54,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        _TituloPincel(
                          passo.titulo,
                          cor: DesenhoColors.tinta,
                          destaque: DesenhoColors.vermelho,
                          tamanho: 29,
                          alinhamento: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          passo.texto,
                          textAlign: TextAlign.center,
                          style: _estiloApoio(sobrePapel: true, tamanho: 16),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _ExplicacaoAtelie.passos.length; i++)
                      AnimatedContainer(
                        duration: TurmoraMotion.micro,
                        width: i == _passo ? 26 : 11,
                        height: 11,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: i == _passo
                              ? DesenhoColors.vermelho
                              : DesenhoColors.papel.withValues(alpha: 0.4),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(6),
                            topRight: Radius.circular(6),
                            bottomLeft: Radius.circular(6),
                            bottomRight: Radius.circular(2),
                          ),
                          border: Border.all(
                            color: DesenhoColors.tinta.withValues(alpha: 0.6),
                            width: 1.2,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                _BotaoAtelie(
                  label: ultimo ? 'Entendi, vamos jogar!' : 'Continuar',
                  icone: _IconeMaoTipo.seta,
                  cor: DesenhoColors.vermelho,
                  onPressed: _avancar,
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
// Visão do jogo (sala e solo usam a mesma)
// ---------------------------------------------------------------------------

class DesenhoView extends StatefulWidget {
  const DesenhoView({
    super.key,
    required this.view,
    required this.isHost,
    this.topInset = 0,
    required this.onAction,
    this.onSair,
  });

  final Map<String, Object?> view;
  final bool isHost;
  final double topInset;
  final void Function(Map<String, Object?> action) onAction;
  final VoidCallback? onSair;

  @override
  State<DesenhoView> createState() => _DesenhoViewState();
}

class _DesenhoViewState extends State<DesenhoView> {
  /// Ranking/missões/moedas do fim da partida: registra uma vez
  /// no pódio (solo e sala) e rearma na revanche (integração 4.4.0).
  final _registradorFim = RegistradorFimDePartida();

  late bool _mostrandoExplicacao;
  final _temaController = TextEditingController();
  final _palpiteController = TextEditingController();
  String? _temaSelecionado;
  bool _escrevendoTema = false;
  String? _votoSelecionado;

  Map<String, Object?> get view => widget.view;
  String get _fase => pvStr(view['fase'], 'aguardando');
  bool get _deitada => _fase == 'revelacao' || _fase == 'votacao';

  void _acao(String tipo, [Map<String, Object?> dados = const {}]) {
    widget.onAction({'kind': tipo, 'tipo': tipo, ...dados});
  }

  @override
  void initState() {
    super.initState();
    _mostrandoExplicacao = _fase == 'tema';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      partyAplicarOrientacao(_deitada);
      _tocarMomento(_fase);
      if (_mostrandoExplicacao) _acao('cena_aberta');
    });
  }

  @override
  void didUpdateWidget(DesenhoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final faseAntiga = pvStr(oldWidget.view['fase'], 'aguardando');
    final passoAntigo = pvInt(oldWidget.view['passoAtual']);
    if (_fase != faseAntiga || pvInt(view['passoAtual']) != passoAntigo) {
      _temaSelecionado = null;
      _escrevendoTema = false;
      _votoSelecionado = null;
      _temaController.clear();
      _palpiteController.clear();
    }
    if (_fase != faseAntiga) {
      partyAplicarOrientacao(_deitada);
      _tocarMomento(_fase);
      if (_fase == 'fim') {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.vitoria);
      }
      if (_fase == 'tema' && faseAntiga == 'fim' && !_mostrandoExplicacao) {
        // Revanche: explica de novo rapidinho, relógio pausado.
        _mostrandoExplicacao = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _acao('cena_aberta');
        });
      }
    } else if (_fase == 'revelacao' &&
        (pvInt(view['passoRevelado']) !=
                pvInt(oldWidget.view['passoRevelado']) ||
            pvInt(view['correnteAtual']) !=
                pvInt(oldWidget.view['correnteAtual']))) {
      ServicoDeSom.instancia.efeito(EfeitoSonoro.revelacao);
    }
  }

  void _tocarMomento(String fase) {
    final momento = switch (fase) {
      'votacao' => MomentoSonoro.votacao,
      'revelacao' || 'placar' => MomentoSonoro.revelacao,
      'fim' => MomentoSonoro.podio,
      _ => MomentoSonoro.escrita,
    };
    ServicoDeSom.instancia.tocarMomento(momento, jogo: 'desenho');
  }

  @override
  void dispose() {
    partyAplicarOrientacao(false);
    _temaController.dispose();
    _palpiteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _registradorFim.observar(context, jogo: JogoTurmora.rabisco, view: view);
    if (_mostrandoExplicacao) {
      return _ExplicacaoAtelie(
        onDone: () {
          setState(() => _mostrandoExplicacao = false);
          _acao('cena_fechada');
        },
      );
    }
    return Material(
      color: DesenhoColors.paredeEscura,
      child: _ParedeGaleria(
        child: Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(18, widget.topInset + 10, 18, 14),
                child: _VirarFolha(
                  chave:
                      'fase-$_fase-${pvInt(view['passoAtual'])}-'
                      '${pvInt(view['correnteAtual'])}-'
                      '${pvInt(view['passoRevelado'])}-'
                      '${pvBool(view['jaEnviei'])}',
                  child: switch (_fase) {
                    'tema' => _faseTema(),
                    'desenho' => _faseDesenho(),
                    'palpite' => _fasePalpite(),
                    'revelacao' => _faseRevelacao(),
                    'votacao' => _faseVotacao(),
                    'placar' => _fasePlacar(),
                    'fim' => ConfeteTurmora(child: _faseFim()),
                    _ => Center(
                      child: _FolhaPapel(
                        rotacao: -0.01,
                        child: Text(
                          'Esperando a partida começar…',
                          textAlign: TextAlign.center,
                          style: _estiloPincel(
                            cor: DesenhoColors.tinta,
                            tamanho: 19,
                          ),
                        ),
                      ),
                    ),
                  },
                ),
              ),
            ),
            _AvisoGirarAtelie(querDeitada: _deitada),
          ],
        ),
      ),
    );
  }

  // --- peças comuns ---------------------------------------------------------

  List<Map<String, Object?>> get _jogadores => pvMapList(view['jogadores']);

  Widget _cabecalho(
    String titulo, {
    bool cronometro = false,
    Color destaque = DesenhoColors.amarelo,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _TituloPincel(titulo, tamanho: 26, destaque: destaque),
            ),
            const BotaoDeSom(tamanho: 34),
          ],
        ),
        if (cronometro) ...[
          const SizedBox(height: 12),
          _CronometroTinta(
            segundos: pvInt(view['segundosRestantes']),
            total: pvInt(view['tempoDaFase']),
          ),
        ],
      ],
    );
  }

  Widget _aguardando(String titulo, String texto) {
    final enviados = pvStrList(view['enviados']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(titulo, cronometro: true),
        const Spacer(),
        _FolhaPapel(
          rotacao: -0.008,
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
          child: Column(
            children: [
              const _IconeMao(
                _IconeMaoTipo.ampulheta,
                cor: DesenhoColors.vermelho,
                tamanho: 52,
              ),
              const SizedBox(height: 14),
              Text(
                texto,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: DesenhoColors.tinta,
                  fontSize: 16,
                  height: 1.42,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final jogador in _jogadores)
              _ChipJogadorAtelie(
                jogador: jogador,
                tamanho: 42,
                confirmado: enviados.contains(pvStr(jogador['id'])),
                apagado: jogador['conectado'] == false,
              ),
          ],
        ),
        const Spacer(),
      ],
    );
  }

  /// Barra de confirmação deitada: retratinhos menores + botão ao
  /// lado, sem empurrar o conteúdo para fora da tela.
  Widget _barraConfirmarDeitada({
    required String rotulo,
    required VoidCallback? onConfirmar,
  }) {
    final confirmados = pvStrList(view['confirmados']);
    final euConfirmei = pvBool(view['euConfirmei']);
    final faltam = _jogadores
        .where(
          (j) =>
              j['conectado'] != false && !confirmados.contains(pvStr(j['id'])),
        )
        .length;
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final jogador in _jogadores)
                _ChipJogadorAtelie(
                  jogador: jogador,
                  tamanho: 26,
                  mostrarNome: false,
                  confirmado: confirmados.contains(pvStr(jogador['id'])),
                  apagado: jogador['conectado'] == false,
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (euConfirmei)
          Text(
            faltam == 0 ? 'Todo mundo confirmou!' : 'Esperando mais $faltam…',
            style: TextStyle(
              color: DesenhoColors.papel.withValues(alpha: 0.9),
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          )
        else
          _BotaoAtelie(
            label: rotulo,
            icone: _IconeMaoTipo.seta,
            cor: DesenhoColors.verde,
            compacto: true,
            onPressed: onConfirmar,
          ),
      ],
    );
  }

  /// Barra de confirmação em pé (placar): retratinhos + botão.
  Widget _barraConfirmarPe({required String rotulo}) {
    final confirmados = pvStrList(view['confirmados']);
    final euConfirmei = pvBool(view['euConfirmei']);
    final faltam = _jogadores
        .where(
          (j) =>
              j['conectado'] != false && !confirmados.contains(pvStr(j['id'])),
        )
        .length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final jogador in _jogadores)
              _ChipJogadorAtelie(
                jogador: jogador,
                tamanho: 38,
                confirmado: confirmados.contains(pvStr(jogador['id'])),
                apagado: jogador['conectado'] == false,
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (euConfirmei)
          Text(
            faltam == 0
                ? 'Todo mundo confirmou!'
                : 'Esperando ${faltam == 1 ? 'mais 1 pessoa' : 'mais $faltam pessoas'} confirmar…',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: DesenhoColors.papel.withValues(alpha: 0.9),
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          )
        else
          _BotaoAtelie(
            label: rotulo,
            icone: _IconeMaoTipo.seta,
            cor: DesenhoColors.verde,
            onPressed: () => _acao('confirmar'),
          ),
      ],
    );
  }

  // --- tema -----------------------------------------------------------------

  Widget _faseTema() {
    if (pvBool(view['jaEnviei'])) {
      final meuTema = pvStr(view['meuTema']);
      return _aguardando(
        'Tema enviado!',
        meuTema.isEmpty
            ? 'Esperando a turma escolher os temas…'
            : 'Sua corrente começa com “$meuTema”. '
                  'Esperando a turma escolher os temas…',
      );
    }
    final opcoes = pvStrList(view['opcoesTema']);
    final podeProprio = pvBool(view['temaProprioPermitido']);
    final textoProprio = _temaController.text.trim();
    final podeEnviar = _escrevendoTema
        ? textoProprio.length >= 2
        : _temaSelecionado != null;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cabecalho('Qual é o tema da sua corrente?', cronometro: true),
          const SizedBox(height: 10),
          Text(
            'Escolha um tema para desenhar a imaginação da turma. '
            'Enviar trava, sem edição.',
            style: _estiloApoio(sobrePapel: false, tamanho: 14),
          ),
          const SizedBox(height: 20),
          if (!_escrevendoTema)
            for (var i = 0; i < opcoes.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _folhaTema(opcoes[i], i),
              )
          else ...[
            _CampoAtelie(
              controller: _temaController,
              hint: 'Ex.: um gato de óculos de sol',
              autofocus: true,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            Text(
              'Tema bom é desenhável e um pouquinho absurdo.',
              style: _estiloApoio(sobrePapel: false, tamanho: 12.5),
            ),
          ],
          if (podeProprio) ...[
            const SizedBox(height: 8),
            _BotaoAtelie(
              label: _escrevendoTema
                  ? 'Voltar aos temas sorteados'
                  : 'Escrever o meu tema',
              icone: _escrevendoTema ? _IconeMaoTipo.dado : _IconeMaoTipo.lapis,
              cor: DesenhoColors.azul,
              compacto: true,
              onPressed: () =>
                  setState(() => _escrevendoTema = !_escrevendoTema),
            ),
          ],
          const SizedBox(height: 16),
          _BotaoAtelie(
            label: 'Enviar tema',
            icone: _IconeMaoTipo.aviao,
            cor: DesenhoColors.vermelho,
            onPressed: podeEnviar
                ? () {
                    ServicoDeSom.instancia.efeito(EfeitoSonoro.envio);
                    _acao('escolher_tema', {
                      'texto': _escrevendoTema
                          ? textoProprio
                          : _temaSelecionado,
                    });
                  }
                : null,
          ),
        ],
      ),
    );
  }

  /// Tema sorteado como folha colorida presa com fita; a escolhida
  /// ganha contorno grosso de grafite e selo de "certo" pintado.
  Widget _folhaTema(String opcao, int indice) {
    final escolhida = _temaSelecionado == opcao;
    return _FolhaPapel(
      cor: _folhasColoridas[indice % _folhasColoridas.length],
      rotacao: indice.isEven ? -0.01 : 0.01,
      bordaCor: DesenhoColors.tinta,
      bordaLargura: escolhida ? 3.2 : 1.8,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      onTap: () => setState(() => _temaSelecionado = opcao),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: escolhida
                  ? DesenhoColors.verde
                  : DesenhoColors.papelClaro.withValues(alpha: 0.75),
              shape: BoxShape.circle,
              border: Border.all(color: DesenhoColors.tinta, width: 2.2),
            ),
            child: Center(
              child: _IconeMao(
                escolhida ? _IconeMaoTipo.check : _IconeMaoTipo.lampada,
                cor: escolhida ? DesenhoColors.papelClaro : DesenhoColors.tinta,
                tamanho: 24,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              opcao,
              style: _estiloPincel(cor: DesenhoColors.tinta, tamanho: 19),
            ),
          ),
        ],
      ),
    );
  }

  // --- desenho --------------------------------------------------------------

  Widget _faseDesenho() {
    if (pvBool(view['jaEnviei'])) {
      return _aguardando(
        'Desenho enviado!',
        'Esperando a turma terminar de desenhar…',
      );
    }
    final tema = pvStr(view['temaParaDesenhar']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Transform.rotate(
                angle: -0.008,
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFF0D189),
                        DesenhoColors.latao,
                        Color(0xFFC79A42),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: DesenhoColors.madeiraEscura,
                      width: 1.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        offset: const Offset(2, 4),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Text(
                    'Desenhe: $tema',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _estiloPincel(cor: DesenhoColors.tinta, tamanho: 18),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const BotaoDeSom(tamanho: 34),
          ],
        ),
        const SizedBox(height: 12),
        _CronometroTinta(
          segundos: pvInt(view['segundosRestantes']),
          total: pvInt(view['tempoDaFase']),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: _CanvasDesenho(
            key: ValueKey(
              'canvas-${pvInt(view['partida'])}-${pvInt(view['passoAtual'])}',
            ),
            onEnviar: (desenho) {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.envio);
              _acao('enviar_desenho', {'desenho': desenho});
            },
          ),
        ),
      ],
    );
  }

  // --- palpite --------------------------------------------------------------

  Widget _fasePalpite() {
    if (pvBool(view['jaEnviei'])) {
      final meuPalpite = pvStr(view['meuPalpite']);
      return _aguardando(
        'Palpite enviado!',
        meuPalpite.isEmpty
            ? 'Esperando a turma palpitar…'
            : 'Você palpitou “$meuPalpite”. Esperando a turma…',
      );
    }
    final texto = _palpiteController.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(
          'O que é isso?',
          cronometro: true,
          destaque: DesenhoColors.turquesa,
        ),
        const SizedBox(height: 8),
        Text(
          'Você só vê o desenho. Escreva o que acha que é — o '
          'próximo vai desenhar o seu palpite!',
          style: _estiloApoio(sobrePapel: false, tamanho: 14),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: DesenhoExibicao(
                desenho: pvMap(view['desenhoParaPalpitar']),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _CampoAtelie(
          controller: _palpiteController,
          hint: 'Meu palpite é…',
          maxLength: 80,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (texto.isNotEmpty) _enviarPalpite(texto);
          },
        ),
        const SizedBox(height: 12),
        _BotaoAtelie(
          label: 'Enviar palpite',
          icone: _IconeMaoTipo.aviao,
          cor: DesenhoColors.turquesa,
          onPressed: texto.isEmpty ? null : () => _enviarPalpite(texto),
        ),
      ],
    );
  }

  void _enviarPalpite(String texto) {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.envio);
    _acao('enviar_palpite', {'texto': texto});
  }

  // --- revelação (deitada): galeria de quadros da corrente ------------------

  Widget _faseRevelacao() {
    final corrente = pvMap(view['corrente']);
    final passos = pvMapList(corrente['passos']);
    final atual = pvInt(view['correnteAtual']) + 1;
    final total = pvInt(view['totalCorrentes']);
    final dono = _jogadores.firstWhere(
      (j) => pvStr(j['id']) == pvStr(corrente['donoId']),
      orElse: () => const {},
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _Plaquinha('CORRENTE $atual DE $total'),
            const SizedBox(width: 12),
            if (dono.isNotEmpty) ...[
              PlayerAvatar(
                avatarId: pvAvatarId(dono),
                corId: pvCorId(dono),
                estilo: pvEstilo(dono),
                size: 24,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  'começou com ${pvStr(dono['nome'])}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: DesenhoColors.papel.withValues(alpha: 0.9),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
            const Spacer(),
            Text(
              'passo ${pvInt(view['passoRevelado']) + 1} de '
              '${pvInt(view['totalPassos'])}',
              style: TextStyle(
                color: DesenhoColors.papel.withValues(alpha: 0.75),
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 10),
            const BotaoDeSom(tamanho: 28),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(child: _gradePassos(passos)),
        const SizedBox(height: 10),
        _barraConfirmarDeitada(
          rotulo: 'Próximo passo',
          onConfirmar: () => _acao('confirmar'),
        ),
      ],
    );
  }

  /// Grade de quadros que cabe inteira no espaço (sem rolagem):
  /// colunas e linhas calculadas pela quantidade de passos.
  Widget _gradePassos(List<Map<String, Object?>> passos) {
    if (passos.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final n = passos.length;
        final cols = n <= 3 ? n : (n <= 8 ? 4 : 6);
        final rows = (n / cols).ceil();
        const gap = 10.0;
        final largura = (constraints.maxWidth - gap * (cols - 1)) / cols;
        final altura = (constraints.maxHeight - gap * (rows - 1)) / rows;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < passos.length; i++)
              SizedBox(
                width: largura,
                height: altura,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: _quadroPasso(
                    passos[i],
                    destaque: pvBool(passos[i]['novo']),
                    rotacao: i.isEven ? -0.012 : 0.012,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Um passo da corrente como quadro emoldurado com plaquinha do
  /// autor; tema em folha ocre, palpite em folha turquesa e
  /// desenho no papel, dentro da moldura.
  Widget _quadroPasso(
    Map<String, Object?> passo, {
    bool destaque = false,
    double rotacao = 0,
  }) {
    final tipo = pvStr(passo['tipo']);
    final autor = _jogadores.firstWhere(
      (j) => pvStr(j['id']) == pvStr(passo['autorId']),
      orElse: () => const {},
    );
    final corFolha = switch (tipo) {
      'tema' => _folhasColoridas[0],
      'palpite' => _folhasColoridas[2],
      _ => DesenhoColors.papel,
    };
    final texto = pvStr(passo['texto']);
    return LayoutBuilder(
      builder: (context, constraints) {
        final larguraQuadro = constraints.maxWidth;
        return _Moldura(
          dourada: destaque,
          espessura: destaque ? 8 : 6,
          passePartout: 5,
          rotacao: rotacao,
          child: Container(
            color: corFolha,
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (autor.isNotEmpty)
                      PlayerAvatar(
                        avatarId: pvAvatarId(autor),
                        corId: pvCorId(autor),
                        estilo: pvEstilo(autor),
                        size: 21,
                      ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        pvStr(passo['autorNome']),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: DesenhoColors.tinta,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    // Em quadro estreito (grade de 6 colunas) a
                    // etiqueta sai para o nome do autor caber.
                    if (larguraQuadro > 150)
                      Text(
                        switch (tipo) {
                          'tema' => 'TEMA',
                          'palpite' => 'PALPITE',
                          _ => 'DESENHO',
                        },
                        style: TextStyle(
                          color: DesenhoColors.grafiteSuave.withValues(
                            alpha: 0.85,
                          ),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: tipo == 'desenho'
                      ? DesenhoExibicao(
                          desenho: pvMap(passo['desenho']),
                          semBorda: true,
                        )
                      : Center(
                          child: Text(
                            texto.isEmpty ? 'não palpitou…' : texto,
                            textAlign: TextAlign.center,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: _estiloPincel(
                              cor: texto.isEmpty
                                  ? DesenhoColors.grafiteSuave
                                  : DesenhoColors.tinta,
                              tamanho: 15.5,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- votação (deitada) ----------------------------------------------------

  Widget _faseVotacao() {
    final candidatos = pvMapList(view['candidatos']);
    final meuVoto = view['meuVoto'] as String?;
    final euConfirmei = pvBool(view['euConfirmei']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const _Plaquinha('VOTE NO PASSO MAIS ENGRAÇADO'),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                'um finalista de cada corrente · não vale o seu',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: DesenhoColors.papel.withValues(alpha: 0.85),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Spacer(),
            const BotaoDeSom(tamanho: 28),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final n = candidatos.length;
              if (n == 0) return const SizedBox.shrink();
              final cols = n <= 3 ? n : (n <= 6 ? 3 : (n <= 8 ? 4 : 6));
              final rows = (n / cols).ceil();
              const gap = 10.0;
              final largura = (constraints.maxWidth - gap * (cols - 1)) / cols;
              final altura = (constraints.maxHeight - gap * (rows - 1)) / rows;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < candidatos.length; i++)
                    SizedBox(
                      width: largura,
                      height: altura,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: _quadroCandidato(candidatos[i], meuVoto, i),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        _barraConfirmarDeitada(
          rotulo: meuVoto == null ? 'Votar nesse' : 'Confirmar voto',
          onConfirmar: euConfirmei
              ? null
              : () {
                  if (meuVoto == null) {
                    if (_votoSelecionado == null) return;
                    ServicoDeSom.instancia.efeito(EfeitoSonoro.voto);
                    _acao('votar', {'passoId': _votoSelecionado});
                  }
                  _acao('confirmar');
                },
        ),
      ],
    );
  }

  Widget _quadroCandidato(
    Map<String, Object?> candidato,
    String? meuVoto,
    int indice,
  ) {
    final passoId = pvStr(candidato['passoId']);
    final meu = pvBool(candidato['meu']);
    final selecionado = _votoSelecionado == passoId || meuVoto == passoId;
    return Opacity(
      opacity: meu ? 0.55 : 1,
      child: TurmoraPressable(
        scale: 0.97,
        child: GestureDetector(
          onTap: meu || meuVoto != null
              ? null
              : () {
                  ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                  setState(() => _votoSelecionado = passoId);
                },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: _quadroPasso(
                  candidato,
                  destaque: selecionado,
                  rotacao: indice.isEven ? -0.012 : 0.012,
                ),
              ),
              if (meu)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Transform.rotate(
                    angle: -0.04,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: DesenhoColors.papel,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                          color: DesenhoColors.tinta,
                          width: 1.6,
                        ),
                      ),
                      child: const Text(
                        'seu passo',
                        style: TextStyle(
                          color: DesenhoColors.tinta,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              if (selecionado)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: DesenhoColors.verde,
                      shape: BoxShape.circle,
                      border: Border.all(color: DesenhoColors.tinta, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          offset: const Offset(1.5, 3),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: _IconeMao(
                        _IconeMaoTipo.check,
                        cor: DesenhoColors.papelClaro,
                        tamanho: 18,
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

  // --- placar e fim ---------------------------------------------------------

  Widget _fasePlacar() {
    final destaques = pvMapList(view['destaques']);
    final acertos = pvMapList(view['acertos']);
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cabecalho('Placar', destaque: DesenhoColors.rosa),
          if (destaques.isNotEmpty) ...[
            const SizedBox(height: 18),
            const _TituloPincel(
              'Os mais engraçados',
              tamanho: 20,
              destaque: DesenhoColors.amarelo,
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < destaques.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _quadroDestaque(destaques[i], i),
              ),
          ],
          if (acertos.isNotEmpty) ...[
            const SizedBox(height: 4),
            for (final acerto in acertos)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _FolhaPapel(
                  cor: _folhasColoridas[4],
                  rotacao: -0.006,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      const _IconeMao(
                        _IconeMaoTipo.olho,
                        cor: DesenhoColors.verde,
                        tamanho: 26,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${pvStr(acerto['autorNome'])} acertou o tema '
                          '“${pvStr(acerto['tema'])}” (+50, e quem desenhou +50)',
                          style: const TextStyle(
                            color: DesenhoColors.tinta,
                            fontSize: 13.5,
                            height: 1.35,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 14),
          _placarEtiquetas(
            placar: pvMapList(view['placar']),
            meuId: pvStr(view['meuId']),
          ),
          const SizedBox(height: 18),
          _barraConfirmarPe(rotulo: 'Ver o pódio'),
        ],
      ),
    );
  }

  /// Destaque da votação como quadro pequeno com plaquinha.
  Widget _quadroDestaque(Map<String, Object?> destaque, int indice) {
    final ehDesenho = pvStr(destaque['tipo']) == 'desenho';
    return _Moldura(
      dourada: indice == 0,
      espessura: 8,
      passePartout: 6,
      rotacao: indice.isEven ? -0.008 : 0.008,
      child: Container(
        color: DesenhoColors.papel,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            if (ehDesenho)
              SizedBox(
                width: 84,
                height: 84,
                child: DesenhoExibicao(
                  desenho: pvMap(destaque['desenho']),
                  semBorda: true,
                ),
              )
            else
              const Icon(
                Icons.format_quote_rounded,
                color: DesenhoColors.rosa,
                size: 44,
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!ehDesenho)
                    Text(
                      '“${pvStr(destaque['texto'])}”',
                      style: _estiloPincel(
                        cor: DesenhoColors.tinta,
                        tamanho: 17,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    '${pvStr(destaque['autorNome'])} · '
                    '${pvInt(destaque['votos'])} '
                    '${pvInt(destaque['votos']) == 1 ? 'voto' : 'votos'} '
                    '(+${pvInt(destaque['votos']) * 100} pts)',
                    style: const TextStyle(
                      color: DesenhoColors.grafiteSuave,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const _IconeMao(
              _IconeMaoTipo.trofeu,
              cor: DesenhoColors.dourado,
              tamanho: 30,
            ),
          ],
        ),
      ),
    );
  }

  /// Placar como etiquetas de galeria numeradas, uma por artista.
  Widget _placarEtiquetas({
    required List<Map<String, Object?>> placar,
    required String meuId,
    bool mostrarRodada = true,
  }) {
    return Column(
      children: [
        for (var i = 0; i < placar.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Transform.rotate(
              angle: i.isEven ? -0.006 : 0.006,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: pvStr(placar[i]['id']) == meuId
                      ? _folhasColoridas[0]
                      : DesenhoColors.papel,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: DesenhoColors.tinta,
                    width: pvStr(placar[i]['id']) == meuId ? 2.6 : 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      offset: const Offset(2, 4),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text(
                        '${pvInt(placar[i]['posicao'], i + 1)}º',
                        style: _estiloPincel(
                          cor: i == 0
                              ? DesenhoColors.ocre
                              : DesenhoColors.grafiteSuave,
                          tamanho: 18,
                        ),
                      ),
                    ),
                    PlayerAvatar(
                      avatarId: pvAvatarId(placar[i]),
                      corId: pvCorId(placar[i]),
                      estilo: pvEstilo(placar[i]),
                      size: 38,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        pvStr(placar[i]['nome']),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: DesenhoColors.tinta,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (mostrarRodada && pvInt(placar[i]['pontosRodada']) != 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 9),
                        child: Text(
                          '+${pvInt(placar[i]['pontosRodada'])}',
                          style: const TextStyle(
                            color: DesenhoColors.verde,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    Text(
                      '${pvInt(placar[i]['pontos'])} pts',
                      style: const TextStyle(
                        color: DesenhoColors.tinta,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _faseFim() {
    final placar = pvMapList(view['placar']);
    final meuId = pvStr(view['meuId']);
    final vencedor = placar.isEmpty ? const <String, Object?>{} : placar.first;
    final euVenci = pvStr(vencedor['id']) == meuId;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: _IconeMao(
              _IconeMaoTipo.trofeu,
              cor: DesenhoColors.latao,
              tamanho: 58,
            ),
          ),
          const SizedBox(height: 12),
          const Center(
            child: _TituloPincel(
              'Fim do Desenho!',
              tamanho: 31,
              destaque: DesenhoColors.vermelho,
              alinhamento: TextAlign.center,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            euVenci
                ? 'Você venceu! Sua obra vai para a parede principal '
                      'da galeria.'
                : '${pvStr(vencedor['nome'])} venceu com '
                      '${pvInt(vencedor['pontos'])} pontos e pendura a '
                      'obra na parede principal.',
            textAlign: TextAlign.center,
            style: _estiloApoio(sobrePapel: false, tamanho: 15),
          ),
          const SizedBox(height: 24),
          if (placar.length >= 2) _podioQuadros(placar, meuId),
          const SizedBox(height: 20),
          _placarEtiquetas(placar: placar, meuId: meuId, mostrarRodada: false),
          const SizedBox(height: 16),
          if (widget.isHost)
            _BotaoAtelie(
              label: 'Revanche!',
              icone: _IconeMaoTipo.revanche,
              cor: DesenhoColors.vermelho,
              onPressed: () => _acao('revanche'),
            )
          else
            Text(
              'Esperando o anfitrião decidir a revanche…',
              textAlign: TextAlign.center,
              style: _estiloApoio(sobrePapel: false, tamanho: 13.5),
            ),
          const SizedBox(height: 12),
          _BotaoAtelie(
            label: 'Voltar ao catálogo',
            icone: _IconeMaoTipo.casa,
            cor: DesenhoColors.azul,
            onPressed: () {
              if (widget.onSair != null) {
                widget.onSair!();
              } else {
                Navigator.of(context).maybePop();
              }
            },
          ),
        ],
      ),
    );
  }

  /// Pódio como três quadros pendurados: o vencedor no meio, maior
  /// e em moldura dourada; segundo e terceiro dos lados, tortinhos.
  Widget _podioQuadros(List<Map<String, Object?>> placar, String meuId) {
    Widget quadro(int indice, {required bool vencedor}) {
      final jogador = placar[indice];
      return Expanded(
        flex: vencedor ? 12 : 10,
        child: Padding(
          padding: EdgeInsets.only(top: vencedor ? 0 : 26),
          child: _Moldura(
            dourada: vencedor,
            espessura: vencedor ? 9 : 7,
            passePartout: 6,
            rotacao: vencedor ? 0 : (indice == 1 ? -0.03 : 0.03),
            child: Container(
              color: pvStr(jogador['id']) == meuId
                  ? _folhasColoridas[0]
                  : DesenhoColors.papel,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${indice + 1}º',
                    style: _estiloPincel(
                      cor: vencedor
                          ? DesenhoColors.ocre
                          : DesenhoColors.grafiteSuave,
                      tamanho: vencedor ? 22 : 18,
                    ),
                  ),
                  const SizedBox(height: 6),
                  PlayerAvatar(
                    avatarId: pvAvatarId(jogador),
                    corId: pvCorId(jogador),
                    estilo: pvEstilo(jogador),
                    size: vencedor ? 62 : 50,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    pvStr(jogador['nome']),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: DesenhoColors.tinta,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    '${pvInt(jogador['pontos'])} pts',
                    style: const TextStyle(
                      color: DesenhoColors.grafiteSuave,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        quadro(1, vencedor: false),
        const SizedBox(width: 12),
        quadro(0, vencedor: true),
        const SizedBox(width: 12),
        if (placar.length >= 3)
          quadro(2, vencedor: false)
        else
          const Expanded(flex: 10, child: SizedBox.shrink()),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Exibição de desenho (reutilizável) e canvas na prancheta
// ---------------------------------------------------------------------------

/// Mostra um desenho no formato da rede: emoldurado como quadro da
/// galeria, ou só no papel texturizado quando já está dentro de
/// uma moldura ([semBorda]).
class DesenhoExibicao extends StatelessWidget {
  const DesenhoExibicao({
    super.key,
    required this.desenho,
    this.semBorda = false,
  });

  final Map<String, Object?> desenho;
  final bool semBorda;

  @override
  Widget build(BuildContext context) {
    final tracos = desenho['tracos'];
    final vazio = tracos is! List || tracos.isEmpty;
    final papel = Container(
      decoration: BoxDecoration(
        color: DesenhoColors.papel,
        borderRadius: BorderRadius.circular(semBorda ? 4 : 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (vazio)
            Center(
              child: Text(
                'folha em branco…',
                style: _estiloPincel(
                  cor: DesenhoColors.grafiteSuave,
                  tamanho: 15,
                ),
              ),
            )
          else
            CustomPaint(painter: DesenhoPainter(desenho), size: Size.infinite),
          const IgnorePointer(
            child: CustomPaint(painter: _TexturaPapelPainter(semente: 424242)),
          ),
        ],
      ),
    );
    if (semBorda) return papel;
    return _Moldura(espessura: 10, passePartout: 9, child: papel);
  }
}

/// Pinta os traços normalizados (0..1000) no tamanho disponível.
class DesenhoPainter extends CustomPainter {
  const DesenhoPainter(this.desenho);

  final Map<String, Object?> desenho;

  @override
  void paint(Canvas canvas, Size size) {
    final tracos = desenho['tracos'];
    if (tracos is! List) return;
    final escala = size.shortestSide / 1000;
    final deslocX = (size.width - size.shortestSide) / 2;
    final deslocY = (size.height - size.shortestSide) / 2;
    for (final traco in tracos) {
      if (traco is! Map) continue;
      final cor = traco['cor'];
      final espessura = traco['espessura'];
      final pontos = traco['pontos'];
      if (pontos is! List || pontos.isEmpty) continue;
      final paint = Paint()
        ..color = Color(cor is num ? cor.round() : 0xFF21183E)
        ..strokeWidth = (espessura is num ? espessura.toDouble() : 10) * escala
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      Offset converter(Object? ponto) {
        if (ponto is List && ponto.length >= 2) {
          final x = ponto[0], y = ponto[1];
          return Offset(
            deslocX + (x is num ? x.toDouble() : 0) * escala,
            deslocY + (y is num ? y.toDouble() : 0) * escala,
          );
        }
        return Offset(deslocX, deslocY);
      }

      if (pontos.length == 1) {
        canvas.drawCircle(
          converter(pontos.first),
          paint.strokeWidth / 2,
          Paint()..color = paint.color,
        );
        continue;
      }
      final caminho = Path();
      final primeiro = converter(pontos.first);
      caminho.moveTo(primeiro.dx, primeiro.dy);
      for (final ponto in pontos.skip(1)) {
        final convertido = converter(ponto);
        caminho.lineTo(convertido.dx, convertido.dy);
      }
      canvas.drawPath(caminho, paint);
    }
  }

  @override
  bool shouldRepaint(DesenhoPainter oldDelegate) =>
      oldDelegate.desenho != desenho;
}

class _TracoCanvas {
  _TracoCanvas({required this.cor, required this.espessura});

  final Color cor;
  final double espessura;
  final List<Offset> pontos = []; // normalizados 0..1000

  Map<String, Object?> toJson() => {
    'cor': cor.toARGB32(),
    'espessura': espessura,
    'pontos': [
      for (final ponto in pontos) [ponto.dx.round(), ponto.dy.round()],
    ],
  };
}

/// Canvas de desenho: folha de papel presa na prancheta de
/// madeira, potes de tinta guache, pontas de pincel para a
/// espessura, borracha, desfazer e limpar. Pontos reduzidos por
/// distância mínima para o desenho viajar leve na rede.
class _CanvasDesenho extends StatefulWidget {
  const _CanvasDesenho({super.key, required this.onEnviar});

  final void Function(Map<String, Object?> desenho) onEnviar;

  @override
  State<_CanvasDesenho> createState() => _CanvasDesenhoState();
}

class _CanvasDesenhoState extends State<_CanvasDesenho> {
  final List<_TracoCanvas> _tracos = [];
  Color _cor = desenhoCoresCanvas.first;
  double _espessura = 12;
  bool _borracha = false;
  _TracoCanvas? _atual;

  Map<String, Object?> get _desenho => {
    'tracos': [for (final traco in _tracos) traco.toJson()],
  };

  void _comecar(Offset local, Size tamanho) {
    final traco = _TracoCanvas(
      cor: _borracha ? DesenhoColors.papel : _cor,
      espessura: _borracha ? 38 : _espessura,
    );
    traco.pontos.add(_normalizar(local, tamanho));
    setState(() {
      _tracos.add(traco);
      _atual = traco;
    });
  }

  void _continuar(Offset local, Size tamanho) {
    final traco = _atual;
    if (traco == null) return;
    final ponto = _normalizar(local, tamanho);
    if (traco.pontos.isNotEmpty && (ponto - traco.pontos.last).distance < 9) {
      return;
    }
    setState(() => traco.pontos.add(ponto));
  }

  Offset _normalizar(Offset local, Size tamanho) => Offset(
    (local.dx / tamanho.width * 1000).clamp(0, 1000),
    (local.dy / tamanho.height * 1000).clamp(0, 1000),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: Center(child: _prancheta())),
        const SizedBox(height: 14),
        // Fileira de potes de tinta guache.
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [for (final cor in desenhoCoresCanvas) _poteDeTinta(cor)],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final espessura in [6.0, 12.0, 22.0])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _pontaDePincel(espessura),
              ),
            const SizedBox(width: 8),
            _botaoFerramenta(
              icone: _IconeMaoTipo.borracha,
              rotulo: 'Borracha',
              ativo: _borracha,
              onTap: () => setState(() => _borracha = !_borracha),
            ),
            _botaoFerramenta(
              icone: _IconeMaoTipo.desfazer,
              rotulo: 'Desfazer',
              ativo: false,
              onTap: _tracos.isEmpty
                  ? null
                  : () => setState(() => _tracos.removeLast()),
            ),
            _botaoFerramenta(
              icone: _IconeMaoTipo.balde,
              rotulo: 'Limpar',
              ativo: false,
              onTap: _tracos.isEmpty
                  ? null
                  : () => setState(() => _tracos.clear()),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _BotaoAtelie(
          label: _tracos.isEmpty ? 'Desenhe alguma coisa' : 'Enviar desenho',
          icone: _IconeMaoTipo.aviao,
          cor: DesenhoColors.vermelho,
          onPressed: _tracos.isEmpty ? null : () => widget.onEnviar(_desenho),
        ),
      ],
    );
  }

  /// Prancheta de madeira com presilha de metal segurando a folha.
  Widget _prancheta() {
    return AspectRatio(
      aspectRatio: 0.96,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(13, 20, 13, 13),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFA87444),
                  DesenhoColors.madeira,
                  Color(0xFF6E4525),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: DesenhoColors.madeiraEscura, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  offset: const Offset(3, 8),
                  blurRadius: 14,
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final tamanho = Size(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                return GestureDetector(
                  onPanStart: (detalhes) =>
                      _comecar(detalhes.localPosition, tamanho),
                  onPanUpdate: (detalhes) =>
                      _continuar(detalhes.localPosition, tamanho),
                  onPanEnd: (_) => _atual = null,
                  child: Container(
                    decoration: BoxDecoration(
                      color: DesenhoColors.papel,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: DesenhoColors.grafiteSuave.withValues(
                          alpha: 0.55,
                        ),
                        width: 1.4,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(
                          painter: DesenhoPainter(_desenho),
                          size: Size.infinite,
                        ),
                        const IgnorePointer(
                          child: CustomPaint(
                            painter: _TexturaPapelPainter(semente: 13579),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Presilha de metal no topo da prancheta.
          Positioned(
            top: -9,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 92,
                height: 26,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFD8DDE3),
                      Color(0xFF9AA3AD),
                      Color(0xFF6E7780),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: DesenhoColors.tinta, width: 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      offset: const Offset(1.5, 3),
                      blurRadius: 5,
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 34,
                    height: 7,
                    decoration: BoxDecoration(
                      color: DesenhoColors.tinta.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(4),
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

  /// Pote de tinta: corpo de vidro com a tinta dentro, aro e
  /// brilho; o escolhido ganha anel de grafite e pingo escorrendo.
  Widget _poteDeTinta(Color cor) {
    final escolhido = !_borracha && _cor == cor;
    return GestureDetector(
      onTap: () => setState(() {
        _cor = cor;
        _borracha = false;
      }),
      child: AnimatedContainer(
        duration: TurmoraMotion.micro,
        width: 36,
        height: 38,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_clarear(cor, 0.28), cor, _escurecer(cor, 0.18)],
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(7),
            topRight: Radius.circular(7),
            bottomLeft: Radius.circular(11),
            bottomRight: Radius.circular(11),
          ),
          border: Border.all(
            color: escolhido ? DesenhoColors.papelClaro : DesenhoColors.tinta,
            width: escolhido ? 3.2 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.38),
              offset: const Offset(1.5, 3),
              blurRadius: 4,
            ),
          ],
        ),
        child: Stack(
          children: [
            // Boca do pote com a tinta brilhando.
            Positioned(
              top: 3,
              left: 5,
              right: 5,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: _clarear(cor, 0.42),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: DesenhoColors.tinta.withValues(alpha: 0.45),
                    width: 1.1,
                  ),
                ),
              ),
            ),
            if (escolhido)
              Positioned(
                top: 10,
                right: 4,
                child: Container(
                  width: 5,
                  height: 13,
                  decoration: BoxDecoration(
                    color: _clarear(cor, 0.3),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Espessura como ponta de pincel mergulhada na cor atual.
  Widget _pontaDePincel(double espessura) {
    final escolhida = !_borracha && _espessura == espessura;
    return GestureDetector(
      onTap: () => setState(() {
        _espessura = espessura;
        _borracha = false;
      }),
      child: AnimatedContainer(
        duration: TurmoraMotion.micro,
        width: 44,
        height: 46,
        decoration: BoxDecoration(
          color: escolhida
              ? _folhasColoridas[0]
              : DesenhoColors.papel.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: DesenhoColors.tinta,
            width: escolhida ? 2.8 : 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              offset: const Offset(1.5, 3),
              blurRadius: 4,
            ),
          ],
        ),
        child: Center(
          child: SizedBox(
            width: 30,
            height: 34,
            child: CustomPaint(
              painter: _PontaPincelPainter(
                cor: _borracha ? DesenhoColors.grafiteSuave : _cor,
                espessura: espessura,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _botaoFerramenta({
    required _IconeMaoTipo icone,
    required String rotulo,
    required bool ativo,
    required VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: onTap == null
            ? null
            : () {
                ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                onTap();
              },
        child: Opacity(
          opacity: onTap == null ? 0.4 : 1,
          child: Container(
            width: 50,
            height: 46,
            decoration: BoxDecoration(
              color: ativo
                  ? _folhasColoridas[0]
                  : DesenhoColors.papel.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: DesenhoColors.tinta,
                width: ativo ? 2.8 : 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  offset: const Offset(1.5, 3),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Center(
              child: Semantics(
                label: rotulo,
                child: _IconeMao(icone, cor: DesenhoColors.tinta, tamanho: 25),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ponta de pincel: cabo, virola e cerdas com a tinta da cor atual;
/// a largura das cerdas mostra a espessura do traço.
class _PontaPincelPainter extends CustomPainter {
  const _PontaPincelPainter({required this.cor, required this.espessura});

  final Color cor;
  final double espessura;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.width / 2;
    final larguraCerda = 3 + espessura * 0.55;
    // Cabo.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(centro - 2.6, 0, 5.2, 13),
        const Radius.circular(2.5),
      ),
      Paint()..color = DesenhoColors.madeira,
    );
    // Virola de metal.
    canvas.drawRect(
      Rect.fromLTWH(centro - 4.4, 12, 8.8, 6),
      Paint()..color = const Color(0xFF9AA3AD),
    );
    // Cerdas afunilando até a ponta com tinta.
    final cerdas = Path()
      ..moveTo(centro - 4.4, 18)
      ..quadraticBezierTo(
        centro - larguraCerda / 2,
        27,
        centro,
        size.height - 1,
      )
      ..quadraticBezierTo(centro + larguraCerda / 2, 27, centro + 4.4, 18)
      ..close();
    canvas.drawPath(cerdas, Paint()..color = cor);
    canvas.drawPath(
      cerdas,
      Paint()
        ..color = DesenhoColors.tinta.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(covariant _PontaPincelPainter oldDelegate) =>
      oldDelegate.cor != cor || oldDelegate.espessura != espessura;
}
