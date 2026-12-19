/// Telas do **Quem sou eu?**: configuração do anfitrião por etapas,
/// partida em tela inteira (sala ou solo) e solo simulado.
///
/// Direção artística própria: **fichário de identidades**. Um arquivo
/// burocrático divertido — gavetas verde-petróleo ao fundo, fichas de
/// papel manila pautado com abas coloridas, retrato 3x4 em moldura de
/// documento, etiquetas adesivas, clipes de papel e carimbos de
/// SIM / NÃO / SIGILOSO batidos nas respostas. Perguntar é tirar uma
/// ficha nova do arquivo; palpitar é preencher o campo NOME da ficha;
/// a revelação vira as fichas e mostra a foto de todo mundo.
///
/// Família Turmora (tela inteira, poucos elementos, cor viva, sombra
/// dura), sem o molde genérico: todos os widgets de tema vivem neste
/// arquivo e os ícones são desenhados em [CustomPaint]. Do
/// `party_common` só vem lógica (leitura da visão e orientação).
///
/// Regras de fluxo: em pé para explicar, perguntar e palpitar;
/// deitado na revelação, que cabe inteira sem rolagem nem corte
/// (844x390, 800x360, 915x412). Tempo só na vez de perguntar ou
/// palpitar; resposta da turma e revelação avançam pela confirmação
/// de todos. A identidade de cada um só aparece para os outros — a
/// minha ficha fica carimbada SIGILOSO até eu acertar.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quem_sou_eu_content.dart';
import '../game/quem_sou_eu_engine.dart';
import '../game/quem_sou_eu_solo.dart';
import '../multiplayer/quem_sou_eu_adapter.dart';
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
        pvInt,
        pvMap,
        pvMapList,
        pvStr,
        pvStrList;
import 'player_avatar.dart';
import 'sound_control.dart';

const String quemSouEuGameId = 'quem-sou-eu';
const String quemSouEuCapa = 'assets/images/quem-sou-eu/capa.webp';

/// Verde-gaveta do arquivo (cor-assinatura do jogo).
const Color quemSouEuCor = Color(0xFF177E70);

/// Paleta do fichário: gaveta verde-petróleo, papel manila, tinta
/// azul de formulário e as cores de carimbo e de aba.
abstract final class _Arquivo {
  static const fundo = Color(0xFF0C2B27);
  static const fundoClaro = Color(0xFF14453C);
  static const gavetaLinha = Color(0xFF07201C);
  static const papel = Color(0xFFF6E7C8);
  static const papelClaro = Color(0xFFFFF6DE);
  static const papelSombra = Color(0xFFE3CB9C);
  static const tinta = Color(0xFF20304A);
  static const tintaSuave = Color(0xFF5A6B84);
  static const textoEscuro = Color(0xFFB9CFC4);
  static const carimboVermelho = Color(0xFFC63A32);
  static const carimboAzul = Color(0xFF2764A5);
  static const carimboVerde = Color(0xFF1E7A4F);
  static const mostarda = Color(0xFFE9B44C);
  static const metal = Color(0xFF9FB2BE);

  /// Cores das abas do fichário (uma por ficha/categoria/etapa).
  static const abas = [
    Color(0xFFE9B44C),
    Color(0xFF5FA88F),
    Color(0xFFE07856),
    Color(0xFF6C9BC5),
    Color(0xFFD96C85),
    Color(0xFF9B8BD4),
  ];
}

Color _corAba(int indice) => _Arquivo.abas[indice % _Arquivo.abas.length];

const _textoFicha = TextStyle(
  color: _Arquivo.tintaSuave,
  fontSize: 15,
  height: 1.45,
  fontWeight: FontWeight.w700,
);

const _textoFichaPequeno = TextStyle(
  color: _Arquivo.tintaSuave,
  fontSize: 13.5,
  height: 1.4,
  fontWeight: FontWeight.w700,
);

// ---------------------------------------------------------------------------
// Ícones próprios (CustomPaint)
// ---------------------------------------------------------------------------

enum _Icone {
  ficha,
  lupa,
  carimbo,
  clipe,
  retrato,
  interrogacao,
  check,
  x,
  relogio,
  pasta,
  qr,
  pessoas,
  voltar,
  livro,
  play,
  casa,
  trofeu,
  lapis,
  olho,
  seta,
  pular,
  megafone,
  lampada,
}

class _IconeFicha extends StatelessWidget {
  const _IconeFicha(this.icone, {this.cor = _Arquivo.tinta, this.tamanho = 22});

  final _Icone icone;
  final Color cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tamanho,
      height: tamanho,
      child: CustomPaint(painter: _IconePainter(icone, cor)),
    );
  }
}

class _IconePainter extends CustomPainter {
  const _IconePainter(this.icone, this.cor);

  final _Icone icone;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    Offset p(double x, double y) => Offset(x * s, y * s);
    Rect r(double x, double y, double w, double h) =>
        Rect.fromLTWH(x * s, y * s, w * s, h * s);
    final traco = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fino = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.07
      ..strokeCap = StrokeCap.round;
    final cheio = Paint()..color = cor;

    switch (icone) {
      case _Icone.ficha:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            r(0.14, 0.2, 0.42, 0.14),
            Radius.circular(s * 0.05),
          ),
          traco,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            r(0.14, 0.3, 0.72, 0.58),
            Radius.circular(s * 0.04),
          ),
          traco,
        );
        for (final y in [0.5, 0.65]) {
          canvas.drawLine(p(0.28, y), p(0.72, y), fino);
        }
        canvas.drawCircle(p(0.24, 0.42), s * 0.035, cheio);
      case _Icone.lupa:
        canvas.drawCircle(p(0.42, 0.42), s * 0.27, traco);
        canvas.drawLine(p(0.62, 0.62), p(0.88, 0.88), traco);
        canvas.drawArc(
          r(0.26, 0.26, 0.32, 0.32),
          math.pi * 0.9,
          math.pi * 0.7,
          false,
          fino,
        );
      case _Icone.carimbo:
        canvas.drawCircle(p(0.5, 0.2), s * 0.13, traco);
        final cabo = Path()
          ..moveTo(0.42 * s, 0.32 * s)
          ..lineTo(0.58 * s, 0.32 * s)
          ..lineTo(0.66 * s, 0.62 * s)
          ..lineTo(0.34 * s, 0.62 * s)
          ..close();
        canvas.drawPath(cabo, traco);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            r(0.16, 0.68, 0.68, 0.18),
            Radius.circular(s * 0.04),
          ),
          traco,
        );
        canvas.drawLine(p(0.16, 0.93), p(0.84, 0.93), fino);
      case _Icone.clipe:
        final externo = Path()
          ..moveTo(0.36 * s, 0.9 * s)
          ..lineTo(0.36 * s, 0.24 * s)
          ..arcToPoint(p(0.68, 0.24), radius: Radius.circular(s * 0.16))
          ..lineTo(0.68 * s, 0.78 * s)
          ..arcToPoint(p(0.44, 0.78), radius: Radius.circular(s * 0.12))
          ..lineTo(0.44 * s, 0.34 * s);
        canvas.drawPath(externo, traco);
      case _Icone.retrato:
        canvas.drawRect(r(0.18, 0.1, 0.64, 0.8), traco);
        canvas.drawCircle(p(0.5, 0.4), s * 0.14, traco);
        canvas.drawArc(
          r(0.28, 0.56, 0.44, 0.34),
          math.pi,
          math.pi,
          false,
          traco,
        );
      case _Icone.interrogacao:
        final caminho = Path()
          ..moveTo(0.34 * s, 0.34 * s)
          ..arcToPoint(p(0.66, 0.34), radius: Radius.circular(s * 0.17))
          ..arcToPoint(p(0.5, 0.56), radius: Radius.circular(s * 0.16))
          ..lineTo(0.5 * s, 0.68 * s);
        canvas.drawPath(caminho, traco);
        canvas.drawCircle(p(0.5, 0.86), s * 0.055, cheio);
      case _Icone.check:
        final caminho = Path()
          ..moveTo(0.16 * s, 0.54 * s)
          ..lineTo(0.4 * s, 0.78 * s)
          ..lineTo(0.86 * s, 0.24 * s);
        canvas.drawPath(caminho, traco);
      case _Icone.x:
        canvas.drawLine(p(0.24, 0.24), p(0.76, 0.76), traco);
        canvas.drawLine(p(0.76, 0.24), p(0.24, 0.76), traco);
      case _Icone.relogio:
        canvas.drawCircle(p(0.5, 0.52), s * 0.36, traco);
        canvas.drawLine(p(0.5, 0.52), p(0.5, 0.3), traco);
        canvas.drawLine(p(0.5, 0.52), p(0.66, 0.6), traco);
        canvas.drawLine(p(0.38, 0.1), p(0.62, 0.1), fino);
      case _Icone.pasta:
        final caminho = Path()
          ..moveTo(0.1 * s, 0.82 * s)
          ..lineTo(0.1 * s, 0.28 * s)
          ..lineTo(0.4 * s, 0.28 * s)
          ..lineTo(0.52 * s, 0.42 * s)
          ..lineTo(0.9 * s, 0.42 * s)
          ..lineTo(0.9 * s, 0.82 * s)
          ..close();
        canvas.drawPath(caminho, traco);
        canvas.drawLine(p(0.1, 0.56), p(0.9, 0.56), fino);
      case _Icone.qr:
        for (final (x, y) in [(0.14, 0.14), (0.62, 0.14), (0.14, 0.62)]) {
          canvas.drawRect(r(x, y, 0.24, 0.24), traco);
          canvas.drawRect(r(x + 0.07, y + 0.07, 0.1, 0.1), cheio);
        }
        for (final (x, y) in [
          (0.62, 0.62),
          (0.78, 0.62),
          (0.62, 0.78),
          (0.5, 0.5),
        ]) {
          canvas.drawRect(r(x, y, 0.09, 0.09), cheio);
        }
      case _Icone.pessoas:
        canvas.drawCircle(p(0.36, 0.36), s * 0.16, traco);
        canvas.drawArc(
          r(0.12, 0.56, 0.48, 0.36),
          math.pi,
          math.pi,
          false,
          traco,
        );
        canvas.drawCircle(p(0.7, 0.4), s * 0.13, fino);
        canvas.drawArc(
          r(0.52, 0.58, 0.38, 0.32),
          math.pi,
          math.pi,
          false,
          fino,
        );
      case _Icone.voltar:
        canvas.drawLine(p(0.84, 0.5), p(0.2, 0.5), traco);
        final ponta = Path()
          ..moveTo(0.42 * s, 0.26 * s)
          ..lineTo(0.18 * s, 0.5 * s)
          ..lineTo(0.42 * s, 0.74 * s);
        canvas.drawPath(ponta, traco);
      case _Icone.livro:
        final esquerda = Path()
          ..moveTo(0.5 * s, 0.3 * s)
          ..quadraticBezierTo(0.32 * s, 0.18 * s, 0.14 * s, 0.24 * s)
          ..lineTo(0.14 * s, 0.8 * s)
          ..quadraticBezierTo(0.32 * s, 0.74 * s, 0.5 * s, 0.86 * s)
          ..close();
        final direita = Path()
          ..moveTo(0.5 * s, 0.3 * s)
          ..quadraticBezierTo(0.68 * s, 0.18 * s, 0.86 * s, 0.24 * s)
          ..lineTo(0.86 * s, 0.8 * s)
          ..quadraticBezierTo(0.68 * s, 0.74 * s, 0.5 * s, 0.86 * s)
          ..close();
        canvas.drawPath(esquerda, traco);
        canvas.drawPath(direita, traco);
      case _Icone.play:
        final caminho = Path()
          ..moveTo(0.3 * s, 0.18 * s)
          ..lineTo(0.84 * s, 0.5 * s)
          ..lineTo(0.3 * s, 0.82 * s)
          ..close();
        canvas.drawPath(caminho, cheio);
      case _Icone.casa:
        final telhado = Path()
          ..moveTo(0.12 * s, 0.48 * s)
          ..lineTo(0.5 * s, 0.14 * s)
          ..lineTo(0.88 * s, 0.48 * s);
        canvas.drawPath(telhado, traco);
        canvas.drawRect(r(0.24, 0.46, 0.52, 0.42), traco);
        canvas.drawRect(r(0.43, 0.64, 0.14, 0.24), fino);
      case _Icone.trofeu:
        canvas.drawArc(r(0.26, 0.14, 0.48, 0.52), 0, math.pi, false, traco);
        canvas.drawLine(p(0.26, 0.14), p(0.74, 0.14), traco);
        canvas.drawArc(
          r(0.08, 0.18, 0.2, 0.26),
          math.pi * 0.5,
          math.pi,
          false,
          fino,
        );
        canvas.drawArc(
          r(0.72, 0.18, 0.2, 0.26),
          -math.pi * 0.5,
          math.pi,
          false,
          fino,
        );
        canvas.drawLine(p(0.5, 0.66), p(0.5, 0.8), traco);
        canvas.drawLine(p(0.32, 0.88), p(0.68, 0.88), traco);
      case _Icone.lapis:
        final corpo = Path()
          ..moveTo(0.66 * s, 0.12 * s)
          ..lineTo(0.88 * s, 0.34 * s)
          ..lineTo(0.4 * s, 0.82 * s)
          ..lineTo(0.16 * s, 0.88 * s)
          ..lineTo(0.22 * s, 0.64 * s)
          ..close();
        canvas.drawPath(corpo, traco);
        canvas.drawLine(p(0.56, 0.22), p(0.78, 0.44), fino);
      case _Icone.olho:
        final caminho = Path()
          ..moveTo(0.08 * s, 0.5 * s)
          ..quadraticBezierTo(0.5 * s, 0.12 * s, 0.92 * s, 0.5 * s)
          ..quadraticBezierTo(0.5 * s, 0.88 * s, 0.08 * s, 0.5 * s)
          ..close();
        canvas.drawPath(caminho, traco);
        canvas.drawCircle(p(0.5, 0.5), s * 0.13, cheio);
      case _Icone.seta:
        canvas.drawLine(p(0.16, 0.5), p(0.8, 0.5), traco);
        final ponta = Path()
          ..moveTo(0.58 * s, 0.26 * s)
          ..lineTo(0.82 * s, 0.5 * s)
          ..lineTo(0.58 * s, 0.74 * s);
        canvas.drawPath(ponta, traco);
      case _Icone.pular:
        final caminho = Path()
          ..moveTo(0.2 * s, 0.2 * s)
          ..lineTo(0.62 * s, 0.5 * s)
          ..lineTo(0.2 * s, 0.8 * s)
          ..close();
        canvas.drawPath(caminho, cheio);
        canvas.drawLine(p(0.76, 0.2), p(0.76, 0.8), traco);
      case _Icone.megafone:
        final cone = Path()
          ..moveTo(0.14 * s, 0.42 * s)
          ..lineTo(0.68 * s, 0.18 * s)
          ..lineTo(0.68 * s, 0.82 * s)
          ..lineTo(0.14 * s, 0.58 * s)
          ..close();
        canvas.drawPath(cone, traco);
        canvas.drawLine(p(0.3, 0.6), p(0.36, 0.86), traco);
        canvas.drawArc(
          r(0.72, 0.34, 0.2, 0.32),
          -math.pi * 0.4,
          math.pi * 0.8,
          false,
          fino,
        );
      case _Icone.lampada:
        canvas.drawCircle(p(0.5, 0.42), s * 0.26, traco);
        canvas.drawLine(p(0.4, 0.72), p(0.6, 0.72), traco);
        canvas.drawLine(p(0.42, 0.84), p(0.58, 0.84), fino);
        for (final angulo in [-2.4, -1.57, -0.74]) {
          final inicio = p(
            0.5 + math.cos(angulo) * 0.36,
            0.42 + math.sin(angulo) * 0.36,
          );
          final fim = p(
            0.5 + math.cos(angulo) * 0.46,
            0.42 + math.sin(angulo) * 0.46,
          );
          canvas.drawLine(inicio, fim, fino);
        }
    }
  }

  @override
  bool shouldRepaint(_IconePainter old) => old.icone != icone || old.cor != cor;
}

// ---------------------------------------------------------------------------
// Fundo de gavetas, ficha, carimbo, etiqueta
// ---------------------------------------------------------------------------

/// Fundo do jogo: o arquivo de gavetas verde-petróleo.
class _FundoArquivo extends StatelessWidget {
  const _FundoArquivo({required this.child});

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
              colors: [_Arquivo.fundoClaro, _Arquivo.fundo, Color(0xFF08211D)],
            ),
          ),
        ),
        const Positioned.fill(child: CustomPaint(painter: _GavetasPainter())),
        child,
      ],
    );
  }
}

class _GavetasPainter extends CustomPainter {
  const _GavetasPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linha = Paint()
      ..color = _Arquivo.gavetaLinha.withValues(alpha: 0.55)
      ..strokeWidth = 3;
    final detalhe = Paint()
      ..color = _Arquivo.papel.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const alturaGaveta = 168.0;
    var linhaIndice = 0;
    for (var y = 0.0; y < size.height; y += alturaGaveta, linhaIndice++) {
      canvas.drawLine(
        Offset(0, y + alturaGaveta),
        Offset(size.width, y + alturaGaveta),
        linha,
      );
      // Emenda vertical alternada entre as gavetas.
      final emendaX = linhaIndice.isEven ? size.width * 0.52 : size.width * 0.3;
      canvas.drawLine(
        Offset(emendaX, y),
        Offset(emendaX, y + alturaGaveta),
        linha,
      );
      // Porta-etiqueta e puxador de cada gaveta.
      for (final centroX in [size.width * 0.26, size.width * 0.78]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(centroX, y + 52),
              width: 92,
              height: 34,
            ),
            const Radius.circular(4),
          ),
          detalhe,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(centroX, y + 116),
              width: 120,
              height: 16,
            ),
            const Radius.circular(8),
          ),
          detalhe,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GavetasPainter old) => false;
}

/// Pauta de ficha: linhas de formulário e furos do fichário.
class _PautaPainter extends CustomPainter {
  const _PautaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linha = Paint()
      ..color = _Arquivo.carimboAzul.withValues(alpha: 0.14)
      ..strokeWidth = 1.4;
    for (var y = 34.0; y < size.height - 8; y += 30) {
      canvas.drawLine(Offset(30, y), Offset(size.width - 14, y), linha);
    }
    final furo = Paint()..color = _Arquivo.papelSombra;
    final bordaFuro = Paint()
      ..color = _Arquivo.tinta.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final fracao in [0.22, 0.78]) {
      final centro = Offset(16, size.height * fracao);
      canvas.drawCircle(centro, 6, furo);
      canvas.drawCircle(centro, 6, bordaFuro);
    }
  }

  @override
  bool shouldRepaint(_PautaPainter old) => false;
}

/// Clipe de papel prendendo a ficha.
class _Clipe extends StatelessWidget {
  const _Clipe({this.tamanho = 20});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 0.14,
      child: SizedBox(
        width: tamanho,
        height: tamanho * 2.2,
        child: CustomPaint(painter: _ClipePainter()),
      ),
    );
  }
}

class _ClipePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final metal = Paint()
      ..color = _Arquivo.metal
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.16
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    final externo = Path()
      ..moveTo(w * 0.28, h * 0.96)
      ..lineTo(w * 0.28, h * 0.14)
      ..arcToPoint(
        Offset(w * 0.78, h * 0.14),
        radius: Radius.circular(w * 0.25),
      )
      ..lineTo(w * 0.78, h * 0.8)
      ..arcToPoint(Offset(w * 0.46, h * 0.8), radius: Radius.circular(w * 0.16))
      ..lineTo(w * 0.46, h * 0.3);
    canvas.drawPath(externo, metal);
  }

  @override
  bool shouldRepaint(_ClipePainter old) => false;
}

/// Uma ficha do arquivo: papel manila pautado, aba colorida no topo,
/// borda de tinta, sombra dura e clipe opcional.
class _Ficha extends StatelessWidget {
  const _Ficha({
    required this.child,
    this.aba,
    this.corAba = _Arquivo.mostarda,
    this.deslocamentoAba = 18,
    this.padding = const EdgeInsets.fromLTRB(34, 20, 20, 20),
    this.clipe = false,
    this.bordaCor = _Arquivo.tinta,
    this.bordaLargura = 2.5,
  });

  final Widget child;
  final String? aba;
  final Color corAba;
  final double deslocamentoAba;
  final EdgeInsets padding;
  final bool clipe;
  final Color bordaCor;
  final double bordaLargura;

  @override
  Widget build(BuildContext context) {
    final corpo = Container(
      margin: EdgeInsets.only(top: aba == null ? 0 : 19),
      decoration: BoxDecoration(
        color: _Arquivo.papel,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: bordaCor, width: bordaLargura),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), offset: Offset(5, 6)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _PautaPainter())),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
    final ficha = Stack(
      clipBehavior: Clip.none,
      children: [
        corpo,
        if (aba != null)
          Positioned(
            top: 0,
            left: deslocamentoAba,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 210),
              height: 27,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: corAba,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(9),
                ),
                border: Border.all(color: _Arquivo.tinta, width: 2.5),
              ),
              child: Text(
                aba!.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _Arquivo.tinta,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        if (clipe) const Positioned(top: -12, right: 22, child: _Clipe()),
      ],
    );
    return ficha;
  }
}

/// Carimbo de borracha batido na ficha (SIM, NÃO, SIGILOSO…).
class _Carimbo extends StatelessWidget {
  const _Carimbo(
    this.texto, {
    required this.cor,
    this.tamanho = 14,
    this.rotacao = -0.06,
    this.animado = false,
  });

  final String texto;
  final Color cor;
  final double tamanho;
  final double rotacao;
  final bool animado;

  @override
  Widget build(BuildContext context) {
    final selo = Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: cor.withValues(alpha: 0.92), width: 2.6),
      ),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: tamanho * 0.65,
          vertical: tamanho * 0.22,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: cor.withValues(alpha: 0.75), width: 1.2),
        ),
        child: Text(
          texto.toUpperCase(),
          maxLines: 1,
          style: TextStyle(
            color: cor.withValues(alpha: 0.95),
            fontSize: tamanho,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
            height: 1.1,
          ),
        ),
      ),
    );
    final girado = Transform.rotate(
      angle: rotacao,
      child: FittedBox(fit: BoxFit.scaleDown, child: selo),
    );
    if (!animado) return girado;
    // A batida do carimbo: entra grande e assenta na ficha.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutBack,
      builder: (context, valor, child) {
        return Opacity(
          opacity: valor.clamp(0.0, 1.0),
          child: Transform.scale(scale: 1 + (1 - valor) * 0.55, child: child),
        );
      },
      child: girado,
    );
  }
}

/// Etiqueta adesiva colada na ficha ou na gaveta.
class _Etiqueta extends StatelessWidget {
  const _Etiqueta(
    this.texto, {
    this.cor = _Arquivo.mostarda,
    this.corTexto = _Arquivo.tinta,
    this.icone,
    this.rotacao = 0,
    this.tamanho = 12,
  });

  final String texto;
  final Color cor;
  final Color corTexto;
  final _Icone? icone;
  final double rotacao;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotacao,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: cor,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: _Arquivo.tinta, width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0x55000000), offset: Offset(2, 3)),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icone != null) ...[
                _IconeFicha(icone!, cor: corTexto, tamanho: tamanho + 4),
                const SizedBox(width: 6),
              ],
              Text(
                texto.toUpperCase(),
                maxLines: 1,
                style: TextStyle(
                  color: corTexto,
                  fontSize: tamanho,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Título como timbre do arquivo: pesado, com filete de carimbo.
class _TituloTimbre extends StatelessWidget {
  const _TituloTimbre(
    this.texto, {
    this.tamanho = 24,
    this.cor = _Arquivo.tinta,
    this.centro = false,
    this.filete = false,
  });

  final String texto;
  final double tamanho;
  final Color cor;
  final bool centro;
  final bool filete;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: centro
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          texto,
          textAlign: centro ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            color: cor,
            fontSize: tamanho,
            height: 1.08,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
        if (filete) ...[
          const SizedBox(height: 7),
          Transform.rotate(
            angle: -0.012,
            child: Container(
              width: 58,
              height: 5,
              decoration: BoxDecoration(
                color: _Arquivo.carimboVermelho,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Rótulo de campo de formulário (NOME, IDENTIDADE, CATEGORIA…).
class _Rotulo extends StatelessWidget {
  const _Rotulo(this.texto, {this.cor = _Arquivo.tintaSuave});

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto.toUpperCase(),
      style: TextStyle(
        color: cor,
        fontSize: 11,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.6,
      ),
    );
  }
}

/// Botão do arquivo: retângulo de etiqueta/carimbo com sombra dura.
class _BotaoArquivo extends StatelessWidget {
  const _BotaoArquivo({
    required this.label,
    required this.onPressed,
    this.icone,
    this.cor = _Arquivo.mostarda,
    this.corTexto = _Arquivo.tinta,
    this.compacto = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final _Icone? icone;
  final Color cor;
  final Color corTexto;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPressed != null;
    return Opacity(
      opacity: habilitado ? 1 : 0.45,
      child: Container(
        height: compacto ? 46 : 56,
        decoration: BoxDecoration(
          color: cor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _Arquivo.tinta, width: 2.5),
          boxShadow: habilitado
              ? const [
                  BoxShadow(color: Color(0x66000000), offset: Offset(4, 5)),
                ]
              : const [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icone != null) ...[
                    _IconeFicha(
                      icone!,
                      cor: corTexto,
                      tamanho: compacto ? 20 : 23,
                    ),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          color: corTexto,
                          fontSize: compacto ? 15 : 16.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                        ),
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
}

/// Botãozinho quadrado de etiqueta (voltar, como jogar, sair).
class _BotaoIconeArquivo extends StatelessWidget {
  const _BotaoIconeArquivo({
    required this.icone,
    required this.tooltip,
    required this.onPressed,
  });

  final _Icone icone;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _Arquivo.papel,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: _Arquivo.tinta, width: 2.2),
          boxShadow: const [
            BoxShadow(color: Color(0x55000000), offset: Offset(3, 4)),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(3),
            onTap: onPressed,
            child: Center(child: _IconeFicha(icone, tamanho: 20)),
          ),
        ),
      ),
    );
  }
}

/// Campo de formulário da ficha (rótulo + linha para preencher).
class _CampoFicha extends StatelessWidget {
  const _CampoFicha({
    required this.controller,
    required this.rotulo,
    required this.hint,
    this.maxLength,
    this.grande = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String rotulo;
  final String hint;
  final int? maxLength;
  final bool grande;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Rotulo(rotulo),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          maxLength: maxLength,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => onSubmitted?.call(),
          cursorColor: _Arquivo.carimboAzul,
          style: TextStyle(
            color: _Arquivo.tinta,
            fontSize: grande ? 19 : 16,
            fontWeight: FontWeight.w900,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: _Arquivo.tintaSuave,
              fontWeight: FontWeight.w700,
            ),
            filled: true,
            fillColor: _Arquivo.papelClaro,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: _Arquivo.tinta, width: 2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: _Arquivo.tinta, width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(
                color: _Arquivo.carimboAzul,
                width: 3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Escolha como abas do fichário: a escolhida sobe e ganha cor.
class _EscolhaAbas extends StatelessWidget {
  const _EscolhaAbas({
    required this.opcoes,
    required this.selecionada,
    required this.onEscolher,
  });

  final List<(String, String)> opcoes;
  final String selecionada;
  final void Function(String id) onEscolher;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < opcoes.length; i++)
          _abaEscolha(opcoes[i].$1, opcoes[i].$2, i),
      ],
    );
  }

  Widget _abaEscolha(String id, String rotulo, int indice) {
    final escolhida = id == selecionada;
    return GestureDetector(
      onTap: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque, volumeRelativo: 0.7);
        onEscolher(id);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, escolhida ? -3 : 0, 0),
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 9),
        decoration: BoxDecoration(
          color: escolhida ? _corAba(indice) : _Arquivo.papelClaro,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(10),
            bottom: Radius.circular(3),
          ),
          border: Border.all(
            color: escolhida
                ? _Arquivo.tinta
                : _Arquivo.tinta.withValues(alpha: 0.45),
            width: escolhida ? 2.5 : 1.8,
          ),
          boxShadow: escolhida
              ? const [
                  BoxShadow(color: Color(0x44000000), offset: Offset(3, 4)),
                ]
              : const [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (escolhida) ...[
              const _IconeFicha(_Icone.check, tamanho: 16),
              const SizedBox(width: 6),
            ],
            Text(
              rotulo,
              style: TextStyle(
                color: escolhida ? _Arquivo.tinta : _Arquivo.tintaSuave,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interruptor como carimbo LIGADO/DESLIGADO da ficha.
class _InterruptorFicha extends StatelessWidget {
  const _InterruptorFicha({
    required this.titulo,
    required this.descricao,
    required this.ligado,
    required this.onMudar,
  });

  final String titulo;
  final String descricao;
  final bool ligado;
  final void Function(bool valor) onMudar;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  color: _Arquivo.tinta,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(descricao, style: _textoFichaPequeno),
            ],
          ),
        ),
        const SizedBox(width: 14),
        GestureDetector(
          onTap: () {
            ServicoDeSom.instancia.efeito(
              EfeitoSonoro.toque,
              volumeRelativo: 0.7,
            );
            onMudar(!ligado);
          },
          child: Container(
            width: 66,
            height: 36,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: ligado ? _Arquivo.carimboVerde : _Arquivo.papelSombra,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: _Arquivo.tinta, width: 2.2),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: ligado ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 28,
                height: 26,
                decoration: BoxDecoration(
                  color: _Arquivo.papelClaro,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: _Arquivo.tinta, width: 1.8),
                ),
                child: Center(
                  child: _IconeFicha(
                    ligado ? _Icone.check : _Icone.x,
                    tamanho: 15,
                    cor: ligado
                        ? _Arquivo.carimboVerde
                        : _Arquivo.carimboVermelho,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Retrato 3x4 em moldura de documento.
class _RetratoDocumento extends StatelessWidget {
  const _RetratoDocumento({
    required this.avatarId,
    required this.corId,
    this.estilo,
    this.tamanho = 54,
  });

  final String avatarId;
  final String corId;

  /// Estilo personalizado codificado, quando o mapa do jogador traz.
  final String? estilo;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho * 1.18,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _Arquivo.papelClaro,
        border: Border.all(color: _Arquivo.tinta, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x44000000), offset: Offset(3, 4)),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: PlayerAvatar(
                avatarId: avatarId,
                corId: corId,
                estilo: AvatarStyle.decode(estilo),
                size: tamanho - 12,
              ),
            ),
          ),
          Container(
            height: 3,
            margin: const EdgeInsets.only(top: 3),
            color: _Arquivo.papelSombra,
          ),
        ],
      ),
    );
  }
}

/// Mini retrato de quem já carimbou/confirmou, com visto verde.
class _MiniRetrato extends StatelessWidget {
  const _MiniRetrato({
    required this.jogador,
    this.confirmado = false,
    this.apagado = false,
    this.tamanho = 36,
  });

  final Map<String, Object?> jogador;
  final bool confirmado;
  final bool apagado;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: apagado ? 0.35 : 1,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _RetratoDocumento(
            avatarId: pvAvatarId(jogador),
            corId: pvCorId(jogador),
            estilo: jogador['estilo'] as String?,
            tamanho: tamanho,
          ),
          if (confirmado)
            Positioned(
              right: -6,
              bottom: -6,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: _Arquivo.carimboVerde,
                  shape: BoxShape.circle,
                  border: Border.all(color: _Arquivo.papelClaro, width: 2),
                ),
                child: const Center(
                  child: _IconeFicha(
                    _Icone.check,
                    tamanho: 12,
                    cor: _Arquivo.papelClaro,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Cronômetro como régua do arquivo, com etiqueta de segundos.
/// Só aparece na vez de responder.
class _CronometroFicha extends StatelessWidget {
  const _CronometroFicha({required this.segundos, required this.total});

  final int segundos;
  final int total;

  @override
  Widget build(BuildContext context) {
    final fracao = total <= 0 ? 0.0 : (segundos / total).clamp(0.0, 1.0);
    final urgente = segundos <= 10;
    final cor = urgente ? _Arquivo.carimboVermelho : _Arquivo.mostarda;
    return Row(
      children: [
        _IconeFicha(_Icone.relogio, cor: cor, tamanho: 22),
        const SizedBox(width: 9),
        Expanded(
          child: Container(
            height: 16,
            decoration: BoxDecoration(
              color: _Arquivo.gavetaLinha.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(3),
              border: Border.all(
                color: _Arquivo.papel.withValues(alpha: 0.5),
                width: 1.6,
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: constraints.maxWidth * fracao,
                      decoration: BoxDecoration(
                        color: cor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Positioned.fill(
                      child: CustomPaint(painter: _ReguaPainter()),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 10),
        _Etiqueta('${segundos}s', cor: cor, tamanho: 12),
      ],
    );
  }
}

class _ReguaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final marca = Paint()
      ..color = _Arquivo.tinta.withValues(alpha: 0.45)
      ..strokeWidth = 1.4;
    for (var x = 14.0; x < size.width; x += 14) {
      canvas.drawLine(
        Offset(x, size.height - 6),
        Offset(x, size.height),
        marca,
      );
    }
  }

  @override
  bool shouldRepaint(_ReguaPainter old) => false;
}

/// Barra de confirmação de todos: retratos carimbados + botão.
/// No modo compacto (revelação deitada) fica numa linha só.
class _ConfirmacaoArquivo extends StatelessWidget {
  const _ConfirmacaoArquivo({
    required this.jogadores,
    required this.confirmados,
    required this.euConfirmei,
    required this.rotulo,
    required this.onConfirmar,
    this.compacto = false,
  });

  final List<Map<String, Object?>> jogadores;
  final List<String> confirmados;
  final bool euConfirmei;
  final String rotulo;
  final VoidCallback onConfirmar;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final faltam = jogadores
        .where(
          (j) =>
              j['conectado'] != false && !confirmados.contains(pvStr(j['id'])),
        )
        .length;
    final retratos = Wrap(
      alignment: compacto ? WrapAlignment.start : WrapAlignment.center,
      spacing: 9,
      runSpacing: 7,
      children: [
        for (final jogador in jogadores)
          _MiniRetrato(
            jogador: jogador,
            tamanho: compacto ? 32 : 38,
            confirmado: confirmados.contains(pvStr(jogador['id'])),
            apagado: jogador['conectado'] == false,
          ),
      ],
    );
    final acao = euConfirmei
        ? Text(
            faltam == 0
                ? 'Todo mundo carimbou!'
                : 'Esperando ${faltam == 1 ? 'mais 1 pessoa' : 'mais $faltam pessoas'} carimbar…',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _Arquivo.textoEscuro,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          )
        : _BotaoArquivo(
            label: rotulo,
            icone: _Icone.carimbo,
            cor: _Arquivo.mostarda,
            compacto: compacto,
            onPressed: onConfirmar,
          );
    if (compacto) {
      return Row(
        children: [
          Expanded(child: retratos),
          const SizedBox(width: 14),
          SizedBox(width: 238, child: acao),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [retratos, const SizedBox(height: 14), acao],
    );
  }
}

/// Etiqueta discreta pedindo para girar o celular.
class _AvisoGirarArquivo extends StatelessWidget {
  const _AvisoGirarArquivo({required this.querDeitada});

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
          duration: const Duration(milliseconds: 300),
          opacity: visivel ? 1 : 0,
          child: Center(
            child: _Etiqueta(
              querDeitada ? 'Vire o celular deitado' : 'Vire o celular em pé',
              cor: _Arquivo.mostarda,
              icone: _Icone.ficha,
              tamanho: 13,
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Explicação da rodada (ficha de instruções, só avança no toque)
// ---------------------------------------------------------------------------

class _PassoInstrucao {
  const _PassoInstrucao(this.icone, this.titulo, this.texto);

  final _Icone icone;
  final String titulo;
  final String texto;
}

/// Uma ficha de instruções por rodada: um passo por vez, sem relógio.
class _ExplicacaoArquivo extends StatefulWidget {
  const _ExplicacaoArquivo({
    required this.titulo,
    required this.passos,
    required this.onDone,
  });

  final String titulo;
  final List<_PassoInstrucao> passos;
  final VoidCallback onDone;

  @override
  State<_ExplicacaoArquivo> createState() => _ExplicacaoArquivoState();
}

class _ExplicacaoArquivoState extends State<_ExplicacaoArquivo> {
  int _passo = 0;

  void _avancar() {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    if (_passo >= widget.passos.length - 1) {
      widget.onDone();
    } else {
      setState(() => _passo++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final passo = widget.passos[_passo];
    final ultimo = _passo == widget.passos.length - 1;
    return Material(
      color: _Arquivo.fundo,
      child: _FundoArquivo(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Rotulo(widget.titulo, cor: _Arquivo.mostarda),
                    ),
                    const BotaoDeSom(tamanho: 32),
                  ],
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 22),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: _Ficha(
                            aba: 'Instruções',
                            corAba: _Arquivo.mostarda,
                            clipe: true,
                            padding: const EdgeInsets.fromLTRB(36, 30, 26, 30),
                            child: TurmoraAnimatedSwap(
                              child: KeyedSubtree(
                                key: ValueKey(_passo),
                                child: Column(
                                  children: [
                                    Container(
                                      width: 92,
                                      height: 92,
                                      decoration: BoxDecoration(
                                        color: _Arquivo.papelClaro,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _Arquivo.carimboAzul,
                                          width: 3,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x44000000),
                                            offset: Offset(4, 5),
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: _IconeFicha(
                                          passo.icone,
                                          tamanho: 46,
                                          cor: _Arquivo.carimboAzul,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    _TituloTimbre(
                                      passo.titulo,
                                      tamanho: 28,
                                      centro: true,
                                      filete: true,
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      passo.texto,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: _Arquivo.tintaSuave,
                                        fontSize: 16.5,
                                        height: 1.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < widget.passos.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: i == _passo ? 34 : 16,
                        height: 12,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: i == _passo ? _corAba(i) : _Arquivo.fundoClaro,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                            bottom: Radius.circular(2),
                          ),
                          border: Border.all(
                            color: _Arquivo.papel.withValues(alpha: 0.55),
                            width: 1.4,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                _BotaoArquivo(
                  label: ultimo ? 'Entendi, vamos jogar!' : 'Continuar',
                  icone: _Icone.seta,
                  cor: _Arquivo.mostarda,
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
// Casca da configuração: pasta do arquivo com abas de etapa
// ---------------------------------------------------------------------------

/// Pasta do jogo: capa presa com clipe, título em etiqueta de papel,
/// etapas como abas do fichário e a ficha da etapa embaixo delas.
class _CascaArquivo extends StatelessWidget {
  const _CascaArquivo({
    required this.etapas,
    required this.etapaAtual,
    required this.onEtapa,
    required this.child,
    required this.modo,
    required this.onCriarSala,
    required this.onSolo,
    required this.onTrocarModo,
    required this.onComoJogar,
    required this.criarSalaHabilitado,
    this.aviso,
  });

  final List<String> etapas;
  final int etapaAtual;
  final void Function(int etapa) onEtapa;
  final Widget child;

  /// Modo já decidido antes de configurar: o resumo mostra só a
  /// ação dele (criar sala ou jogar sozinho).
  final ModoDeJogo modo;
  final VoidCallback onCriarSala;
  final VoidCallback onSolo;
  final VoidCallback onTrocarModo;
  final VoidCallback onComoJogar;
  final bool criarSalaHabilitado;
  final String? aviso;

  bool get _ultima => etapaAtual >= etapas.length - 1;

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height;
    final baixo = altura < 560;
    return Scaffold(
      backgroundColor: _Arquivo.fundo,
      body: _FundoArquivo(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    _BotaoIconeArquivo(
                      icone: _Icone.voltar,
                      tooltip: 'Voltar',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _Etiqueta(
                          'Arquivo de identidades',
                          cor: _Arquivo.papel,
                          icone: _Icone.pasta,
                          rotacao: -0.015,
                        ),
                      ),
                    ),
                    const BotaoDeSom(tamanho: 36),
                    const SizedBox(width: 8),
                    _BotaoIconeArquivo(
                      icone: _Icone.livro,
                      tooltip: 'Como jogar',
                      onPressed: onComoJogar,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: SizedBox(
                  height: baixo ? 92 : 152,
                  child: Stack(
                    clipBehavior: Clip.none,
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.asset(quemSouEuCapa, fit: BoxFit.cover),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: _Arquivo.tinta, width: 2.5),
                        ),
                      ),
                      const Positioned(
                        top: -14,
                        right: 26,
                        child: _Clipe(tamanho: 22),
                      ),
                      Positioned(
                        left: 14,
                        bottom: 12,
                        child: Transform.rotate(
                          angle: -0.018,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 8, 16, 9),
                            decoration: BoxDecoration(
                              color: _Arquivo.papel,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: _Arquivo.tinta,
                                width: 2.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x66000000),
                                  offset: Offset(4, 5),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Codinome',
                                  style: TextStyle(
                                    color: _Arquivo.tinta,
                                    fontSize: baixo ? 22 : 29,
                                    height: 1,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                const _Rotulo(
                                  'descubra quem você é',
                                  cor: _Arquivo.carimboVermelho,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Abas das etapas, coladas no topo da ficha.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < etapas.length; i++) ...[
                      if (i > 0) const SizedBox(width: 5),
                      Expanded(child: _abaEtapa(i)),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: _Ficha(
                    corAba: _corAba(etapaAtual),
                    padding: EdgeInsets.zero,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(36, 22, 22, 24),
                      child: TurmoraAnimatedSwap(
                        child: KeyedSubtree(
                          key: ValueKey(etapaAtual),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (aviso != null) ...[
                      Center(
                        child: _Etiqueta(
                          aviso!,
                          cor: _Arquivo.carimboVermelho,
                          corTexto: _Arquivo.papelClaro,
                          tamanho: 11.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (!_ultima) ...[
                      _BotaoArquivo(
                        label: 'Continuar',
                        icone: _Icone.seta,
                        cor: _Arquivo.mostarda,
                        onPressed: () => onEtapa(etapaAtual + 1),
                      ),
                      if (etapaAtual == 0)
                        TrocarModoButton(
                          onPressed: onTrocarModo,
                          cor: _Arquivo.papel,
                        ),
                    ] else ...[
                      // Só a ação do modo já escolhido no início.
                      if (modo == ModoDeJogo.sala)
                        _BotaoArquivo(
                          label: 'Criar sala e mostrar QR codes',
                          icone: _Icone.qr,
                          cor: _Arquivo.carimboVermelho,
                          corTexto: _Arquivo.papelClaro,
                          compacto: baixo,
                          onPressed: criarSalaHabilitado ? onCriarSala : null,
                        )
                      else
                        _BotaoArquivo(
                          label: 'Jogar sozinho (simulado)',
                          icone: _Icone.pessoas,
                          cor: _Arquivo.papel,
                          compacto: baixo,
                          onPressed: onSolo,
                        ),
                      TrocarModoButton(
                        onPressed: onTrocarModo,
                        cor: _Arquivo.papel,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _abaEtapa(int indice) {
    final atual = indice == etapaAtual;
    return GestureDetector(
      onTap: () => onEtapa(indice),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: atual ? 42 : 33,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: atual
              ? _corAba(indice)
              : _corAba(indice).withValues(alpha: 0.55),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
          border: Border.all(color: _Arquivo.tinta, width: 2.2),
        ),
        child: Text(
          etapas[indice],
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: _Arquivo.tinta.withValues(alpha: atual ? 1 : 0.75),
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

/// Escolher quantos bots entram no arquivo do solo simulado.
class _SoloArquivoScreen extends StatefulWidget {
  const _SoloArquivoScreen({
    required this.texto,
    required this.minBots,
    required this.maxBots,
    required this.botsInicial,
    required this.onComecar,
  });

  final String texto;
  final int minBots;
  final int maxBots;
  final int botsInicial;
  final void Function(int bots) onComecar;

  @override
  State<_SoloArquivoScreen> createState() => _SoloArquivoScreenState();
}

class _SoloArquivoScreenState extends State<_SoloArquivoScreen> {
  late int _bots = widget.botsInicial;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Arquivo.fundo,
      body: _FundoArquivo(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _BotaoIconeArquivo(
                      icone: _Icone.voltar,
                      tooltip: 'Voltar',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: _TituloTimbre(
                        'Codinome sozinho',
                        tamanho: 22,
                        cor: _Arquivo.papel,
                      ),
                    ),
                    const BotaoDeSom(tamanho: 34),
                  ],
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: _Ficha(
                      aba: 'Solo simulado',
                      corAba: _corAba(1),
                      clipe: true,
                      padding: const EdgeInsets.fromLTRB(36, 24, 22, 26),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _TituloTimbre(
                            'A turma entra no arquivo com você',
                            tamanho: 21,
                            filete: true,
                          ),
                          const SizedBox(height: 12),
                          Text(widget.texto, style: _textoFicha),
                          const SizedBox(height: 26),
                          const _Rotulo('Quantos bots?'),
                          const SizedBox(height: 12),
                          _EscolhaAbas(
                            opcoes: [
                              for (
                                var n = widget.minBots;
                                n <= widget.maxBots;
                                n++
                              )
                                ('$n', '$n bots'),
                            ],
                            selecionada: '$_bots',
                            onEscolher: (id) =>
                                setState(() => _bots = int.parse(id)),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Cada bot ganha uma ficha secreta e deduz a '
                            'própria identidade eliminando candidatos a '
                            'cada carimbo de SIM ou NÃO.',
                            style: _textoFichaPequeno,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _BotaoArquivo(
                  label: 'Começar a partida',
                  icone: _Icone.play,
                  cor: _Arquivo.carimboVerde,
                  corTexto: _Arquivo.papelClaro,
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

// ---------------------------------------------------------------------------
// Identidades da turma guardadas no aparelho
// ---------------------------------------------------------------------------

const String _chaveIdentidadesTurma =
    'turmora_quem_sou_eu_identidades_turma_v1';

Future<List<QuemSouEuIdentidadeTurma>> _carregarIdentidadesTurma() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveIdentidadesTurma);
    if (bruto == null || bruto.isEmpty) return const [];
    final decoded = jsonDecode(bruto);
    if (decoded is! List) return const [];
    return [
      for (final item in decoded) ?QuemSouEuIdentidadeTurma.fromJson(item),
    ];
  } catch (_) {
    return const [];
  }
}

Future<void> _guardarIdentidadesTurma(
  List<QuemSouEuIdentidadeTurma> identidades,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chaveIdentidadesTurma,
      jsonEncode([for (final i in identidades) i.toJson()]),
    );
  } catch (_) {
    // Sem guardar, a identidade vale só para esta partida.
  }
}

// ---------------------------------------------------------------------------
// Configuração do anfitrião
// ---------------------------------------------------------------------------

/// Tela do jogo no catálogo: primeiro decidir o modo (sozinho,
/// criar sala ou entrar numa sala), depois configurar por etapas
/// (abas do fichário); o resumo mostra só a ação do modo escolhido.
class QuemSouEuSetupScreen extends StatefulWidget {
  const QuemSouEuSetupScreen({super.key, this.modoInicial});

  /// Modo já decidido na home (ex.: "Jogar sozinho"): cai direto na
  /// configuração dele. Sem ele, a primeira decisão é o modo.
  final ModoDeJogo? modoInicial;

  @override
  State<QuemSouEuSetupScreen> createState() => _QuemSouEuSetupScreenState();
}

class _QuemSouEuSetupScreenState extends State<QuemSouEuSetupScreen> {
  static const _etapas = [
    'Rodadas',
    'Categorias',
    'Ritmo',
    'Da turma',
    'Resumo',
  ];

  int _etapa = 0;

  /// Modo decidido antes de configurar (inversão de fluxo):
  /// `null` mostra a escolha de modo; a configuração fica
  /// preservada no estado ao trocar de modo.
  late ModoDeJogo? _modoDeJogo = widget.modoInicial;

  /// Último modo escolhido, para marcar o card ao voltar à
  /// escolha sem perder a configuração já feita.
  late ModoDeJogo? _modoAnterior = widget.modoInicial;

  int _rodadas = 2;
  final Set<String> _categoriasLigadas = {
    for (final categoria in quemSouEuCategorias) categoria.id,
  };
  int _tetoPerguntas = 15;
  int _segundosVez = 90;
  bool _perguntaLivre = true;

  List<QuemSouEuIdentidadeTurma> _turmaGuardadas = const [];
  final Set<String> _turmaSelecionadas = {};
  final TextEditingController _novaIdentidade = TextEditingController();
  String _categoriaNova = quemSouEuCategoriaTurma;
  String? _avisoTurma;

  PlayerProfile _perfil = const PlayerProfile();

  bool get _temIdentidades =>
      _categoriasLigadas.isNotEmpty || _turmaSelecionadas.isNotEmpty;

  int get _totalIdentidades {
    final doBanco = quemSouEuIdentidades
        .where((i) => _categoriasLigadas.contains(i.categoria))
        .length;
    return doBanco + _turmaSelecionadas.length;
  }

  QuemSouEuConfig get _config => QuemSouEuConfig(
    rodadas: _rodadas,
    categorias: [
      for (final categoria in quemSouEuCategorias)
        if (_categoriasLigadas.contains(categoria.id)) categoria.id,
    ],
    tetoPerguntas: _tetoPerguntas,
    segundosVez: _segundosVez,
    perguntaLivre: _perguntaLivre,
    identidadesTurma: [
      for (final identidade in _turmaGuardadas)
        if (_turmaSelecionadas.contains(identidade.nome)) identidade,
    ],
  );

  @override
  void initState() {
    super.initState();
    _carregarIdentidadesTurma().then((guardadas) {
      if (mounted) setState(() => _turmaGuardadas = guardadas);
    });
    carregarPerfilLocal().then((perfil) {
      if (mounted) setState(() => _perfil = perfil);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ServicoDeSom.instancia.tocarMomento(
        MomentoSonoro.escrita,
        jogo: quemSouEuGameId,
      );
    });
  }

  @override
  void dispose() {
    _novaIdentidade.dispose();
    super.dispose();
  }

  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    if (mounted) {
      ServicoDeSom.instancia.tocarMomento(
        MomentoSonoro.escrita,
        jogo: quemSouEuGameId,
      );
    }
  }

  void _comoJogar() {
    final guide = gameGuideBySlug(quemSouEuGameId);
    if (guide == null) return;
    showGameGuide(
      context,
      guide,
      colors: const [_Arquivo.fundoClaro, _Arquivo.fundo],
      accent: quemSouEuCor,
    );
  }

  void _adicionarIdentidadeTurma() {
    final nome = _novaIdentidade.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (nome.length < 2) {
      setState(() => _avisoTurma = 'Escreva um nome com pelo menos 2 letras.');
      return;
    }
    if (nome.length > 40) {
      setState(() => _avisoTurma = 'Nome muito longo (máx. 40 letras).');
      return;
    }
    final jaExiste = _turmaGuardadas.any(
      (i) => i.nome.toLowerCase() == nome.toLowerCase(),
    );
    ServicoDeSom.instancia.efeito(EfeitoSonoro.acerto, volumeRelativo: 0.7);
    setState(() {
      _avisoTurma = null;
      if (!jaExiste) {
        _turmaGuardadas = [
          ..._turmaGuardadas,
          QuemSouEuIdentidadeTurma(nome: nome, categoria: _categoriaNova),
        ];
        _guardarIdentidadesTurma(_turmaGuardadas);
      }
      _turmaSelecionadas.add(
        _turmaGuardadas
            .firstWhere((i) => i.nome.toLowerCase() == nome.toLowerCase())
            .nome,
      );
      _novaIdentidade.clear();
    });
  }

  void _apagarIdentidadeTurma(QuemSouEuIdentidadeTurma identidade) {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    setState(() {
      _turmaGuardadas = [
        for (final i in _turmaGuardadas)
          if (i.nome != identidade.nome) i,
      ];
      _turmaSelecionadas.remove(identidade.nome);
    });
    _guardarIdentidadesTurma(_turmaGuardadas);
  }

  void _escolherModo(ModoDeJogo modo) {
    if (modo == ModoDeJogo.entrar) {
      // Entrar numa sala não configura nada: QR code direto.
      _abrir(const JoinRoomScreen());
      return;
    }
    setState(() {
      _modoDeJogo = modo;
      _modoAnterior = modo;
    });
  }

  void _trocarModo() {
    setState(() {
      _modoAnterior = _modoDeJogo ?? _modoAnterior;
      _modoDeJogo = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_modoDeJogo == null) {
      final identidade = quemSouEuGuide.identidade;
      return EscolhaModoDeJogo(
        nomeJogo: quemSouEuGuide.title,
        subtituloJogo: quemSouEuGuide.subtitle,
        capa: quemSouEuCapa,
        fundo: identidade.fundo,
        fundoClaro: identidade.fundoClaro,
        destaque: identidade.destaque,
        destaqueSecundario: identidade.destaqueSecundario,
        papel: identidade.papel,
        tinta: identidade.tinta,
        onEscolher: _escolherModo,
        onComoJogar: _comoJogar,
        selecionado: _modoDeJogo ?? _modoAnterior,
      );
    }
    return _CascaArquivo(
      modo: _modoDeJogo!,
      etapas: _etapas,
      etapaAtual: _etapa,
      onEtapa: (etapa) => setState(() => _etapa = etapa),
      criarSalaHabilitado: _temIdentidades,
      aviso: _temIdentidades
          ? null
          : 'Ligue uma categoria ou escolha uma ficha da turma',
      onCriarSala: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
        _abrir(HostRoomScreen(adapter: QuemSouEuAdapter(config: _config)));
      },
      onSolo: () {
        if (!_temIdentidades) {
          setState(() => _etapa = 1);
          return;
        }
        _abrir(
          _SoloArquivoScreen(
            minBots: 2,
            maxBots: 11,
            botsInicial: 5,
            texto:
                'Os bots deduzem a própria identidade eliminando '
                'candidatos a cada resposta — e votam nas suas '
                'perguntas livres. Você vê a testa de todo mundo, '
                'menos a sua.',
            onComecar: (bots) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => QuemSouEuSoloScreen(
                    config: _config,
                    quantidadeBots: bots,
                    perfil: _perfil,
                  ),
                ),
              );
            },
          ),
        );
      },
      onTrocarModo: _trocarModo,
      onComoJogar: _comoJogar,
      child: switch (_etapa) {
        0 => _etapaRodadas(),
        1 => _etapaCategorias(),
        2 => _etapaRitmo(),
        3 => _etapaTurma(),
        _ => _etapaResumo(),
      },
    );
  }

  Widget _etapaRodadas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Rotulo('Ficha de abertura', cor: _Arquivo.carimboVermelho),
        const SizedBox(height: 8),
        const _TituloTimbre(
          'Quem é você… sem você saber?',
          tamanho: 25,
          filete: true,
        ),
        const SizedBox(height: 14),
        const Text(
          'Cada um recebe uma identidade secreta na testa: todo mundo '
          'vê a sua, menos você. Na sua vez, faça uma pergunta de '
          'sim ou não — ou arrisque o palpite. Quanto menos '
          'perguntas usar, mais pontos.',
          style: _textoFicha,
        ),
        const SizedBox(height: 28),
        const _Rotulo('Quantas rodadas?'),
        const SizedBox(height: 12),
        _EscolhaAbas(
          opcoes: const [
            ('1', '1 rodada'),
            ('2', '2 rodadas'),
            ('3', '3 rodadas'),
          ],
          selecionada: '$_rodadas',
          onEscolher: (id) => setState(() => _rodadas = int.parse(id)),
        ),
        const SizedBox(height: 16),
        const Text(
          'Identidades novas a cada rodada; quem começa gira, para '
          'ninguém ter vantagem fixa.',
          style: _textoFichaPequeno,
        ),
      ],
    );
  }

  Widget _etapaCategorias() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Rotulo('Gavetas do arquivo', cor: _Arquivo.carimboVermelho),
        const SizedBox(height: 8),
        const _TituloTimbre(
          'Quem pode estar na sua testa?',
          tamanho: 25,
          filete: true,
        ),
        const SizedBox(height: 14),
        Text(
          '$_totalIdentidades fichas no sorteio. Toque numa gaveta '
          'para abrir ou fechar a categoria.',
          style: _textoFicha,
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < quemSouEuCategorias.length; i++) ...[
          _categoriaFicha(quemSouEuCategorias[i], i),
          const SizedBox(height: 11),
        ],
      ],
    );
  }

  Widget _categoriaFicha(QuemSouEuCategoria categoria, int indice) {
    final ligada = _categoriasLigadas.contains(categoria.id);
    final total = quemSouEuIdentidades
        .where((i) => i.categoria == categoria.id)
        .length;
    return Opacity(
      opacity: ligada ? 1 : 0.62,
      child: GestureDetector(
        onTap: () => setState(() {
          if (ligada) {
            _categoriasLigadas.remove(categoria.id);
          } else {
            _categoriasLigadas.add(categoria.id);
          }
        }),
        child: Container(
          decoration: BoxDecoration(
            color: _Arquivo.papelClaro,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: _Arquivo.tinta, width: 2.2),
            boxShadow: ligada
                ? const [
                    BoxShadow(color: Color(0x44000000), offset: Offset(3, 4)),
                  ]
                : const [],
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 12, color: _corAba(indice)),
                const SizedBox(width: 12),
                Center(
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: ligada
                          ? _Arquivo.carimboVerde
                          : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ligada
                            ? _Arquivo.carimboVerde
                            : _Arquivo.tintaSuave,
                        width: 2.2,
                      ),
                    ),
                    child: ligada
                        ? const Center(
                            child: _IconeFicha(
                              _Icone.check,
                              tamanho: 17,
                              cor: _Arquivo.papelClaro,
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          categoria.nome,
                          style: const TextStyle(
                            color: _Arquivo.tinta,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(categoria.descricao, style: _textoFichaPequeno),
                      ],
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: _Etiqueta(
                      '$total fichas',
                      cor: _corAba(indice),
                      tamanho: 11,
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

  Widget _etapaRitmo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Rotulo('Regras do arquivo', cor: _Arquivo.carimboVermelho),
        const SizedBox(height: 8),
        const _TituloTimbre('Ritmo da dedução', tamanho: 25, filete: true),
        const SizedBox(height: 24),
        const _Rotulo('Perguntas por jogador em cada rodada'),
        const SizedBox(height: 12),
        _EscolhaAbas(
          opcoes: const [
            ('10', '10 perguntas'),
            ('15', '15 perguntas'),
            ('20', '20 perguntas'),
          ],
          selecionada: '$_tetoPerguntas',
          onEscolher: (id) => setState(() => _tetoPerguntas = int.parse(id)),
        ),
        const SizedBox(height: 10),
        const Text(
          'Atingiu o teto, tem uma última vez só para palpitar ou passar.',
          style: _textoFichaPequeno,
        ),
        const SizedBox(height: 28),
        const _Rotulo('Tempo da sua vez'),
        const SizedBox(height: 12),
        _EscolhaAbas(
          opcoes: const [
            ('60', '60 segundos'),
            ('90', '90 segundos'),
            ('0', 'Sem tempo'),
          ],
          selecionada: '$_segundosVez',
          onEscolher: (id) => setState(() => _segundosVez = int.parse(id)),
        ),
        const SizedBox(height: 10),
        const Text(
          'O relógio só anda na vez de perguntar ou palpitar. '
          'Estourou, a vez passa.',
          style: _textoFichaPequeno,
        ),
        const SizedBox(height: 28),
        _InterruptorFicha(
          titulo: 'Pergunta livre',
          descricao:
              'Além das perguntas prontas, cada um pode escrever a '
              'própria pergunta de sim ou não — a turma carimba a resposta.',
          ligado: _perguntaLivre,
          onMudar: (valor) => setState(() => _perguntaLivre = valor),
        ),
      ],
    );
  }

  Widget _etapaTurma() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Rotulo('Fichas inventadas', cor: _Arquivo.carimboVermelho),
        const SizedBox(height: 8),
        const _TituloTimbre('Identidades da turma', tamanho: 25, filete: true),
        const SizedBox(height: 14),
        const Text(
          'Inventem quem pode aparecer na testa: o apelido do grupo, '
          'o cachorro da casa, um personagem de vocês. As fichas '
          'ficam guardadas neste aparelho para as próximas partidas.',
          style: _textoFicha,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: _Arquivo.mostarda.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: _Arquivo.tinta, width: 2),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _IconeFicha(
                _Icone.interrogacao,
                tamanho: 24,
                cor: _Arquivo.carimboVermelho,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Identidade da turma não tem atributos: para ela, '
                  'pergunta pronta responde "não sei". Quem responde '
                  'de verdade é a turma, nas perguntas livres.',
                  style: TextStyle(
                    color: _Arquivo.tinta,
                    fontSize: 13.5,
                    height: 1.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _CampoFicha(
          controller: _novaIdentidade,
          rotulo: 'Nome da nova ficha',
          hint: 'Ex.: Tio Zé',
          maxLength: 40,
          onSubmitted: _adicionarIdentidadeTurma,
        ),
        const SizedBox(height: 16),
        const _Rotulo('Gaveta da ficha'),
        const SizedBox(height: 10),
        _EscolhaAbas(
          opcoes: [
            (quemSouEuCategoriaTurma, 'Da turma'),
            for (final categoria in quemSouEuCategorias)
              (categoria.id, categoria.nome),
          ],
          selecionada: _categoriaNova,
          onEscolher: (id) => setState(() => _categoriaNova = id),
        ),
        const SizedBox(height: 18),
        _BotaoArquivo(
          label: 'Adicionar identidade',
          icone: _Icone.ficha,
          cor: quemSouEuCor,
          corTexto: _Arquivo.papelClaro,
          onPressed: _adicionarIdentidadeTurma,
        ),
        if (_avisoTurma != null) ...[
          const SizedBox(height: 12),
          Text(
            _avisoTurma!,
            style: const TextStyle(
              color: _Arquivo.carimboVermelho,
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
        if (_turmaGuardadas.isNotEmpty) ...[
          const SizedBox(height: 26),
          const _TituloTimbre('Guardadas neste aparelho', tamanho: 19),
          const SizedBox(height: 6),
          const Text(
            'Toque na etiqueta para marcar as que entram nesta partida.',
            style: _textoFichaPequeno,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _turmaGuardadas.length; i++)
                _etiquetaTurma(_turmaGuardadas[i], i),
            ],
          ),
        ],
      ],
    );
  }

  Widget _etiquetaTurma(QuemSouEuIdentidadeTurma identidade, int indice) {
    final selecionada = _turmaSelecionadas.contains(identidade.nome);
    return Transform.rotate(
      angle: indice.isEven ? -0.018 : 0.02,
      child: GestureDetector(
        onTap: () {
          ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
          setState(() {
            if (selecionada) {
              _turmaSelecionadas.remove(identidade.nome);
            } else {
              _turmaSelecionadas.add(identidade.nome);
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
          decoration: BoxDecoration(
            color: selecionada ? _corAba(indice) : _Arquivo.papelClaro,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: _Arquivo.tinta, width: 2.2),
            boxShadow: selecionada
                ? const [
                    BoxShadow(color: Color(0x44000000), offset: Offset(3, 4)),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selecionada) ...[
                const _IconeFicha(_Icone.check, tamanho: 16),
                const SizedBox(width: 6),
              ],
              Text(
                '${identidade.nome} · '
                '${quemSouEuNomeCategoria(identidade.categoria)}',
                style: TextStyle(
                  color: selecionada ? _Arquivo.tinta : _Arquivo.tintaSuave,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () => _apagarIdentidadeTurma(identidade),
                child: const _IconeFicha(_Icone.x, tamanho: 17),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _etapaResumo() {
    final categoriasNomes = [
      for (final categoria in quemSouEuCategorias)
        if (_categoriasLigadas.contains(categoria.id)) categoria.nome,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Rotulo('Conferência final', cor: _Arquivo.carimboVermelho),
        const SizedBox(height: 8),
        const _TituloTimbre('Pronto para deduzir?', tamanho: 25, filete: true),
        const SizedBox(height: 20),
        _linhaResumo(
          _Icone.pasta,
          'Rodadas',
          '$_rodadas ${_rodadas == 1 ? 'rodada' : 'rodadas'}',
        ),
        _linhaResumo(
          _Icone.ficha,
          'Gavetas abertas',
          categoriasNomes.isEmpty
              ? 'Só identidades da turma'
              : categoriasNomes.join(', '),
        ),
        _linhaResumo(
          _Icone.pessoas,
          'Fichas no sorteio',
          '$_totalIdentidades identidades'
              '${_turmaSelecionadas.isEmpty ? '' : ' (${_turmaSelecionadas.length} da turma)'}',
        ),
        _linhaResumo(
          _Icone.interrogacao,
          'Perguntas',
          'Até $_tetoPerguntas por jogador em cada rodada',
        ),
        _linhaResumo(
          _Icone.relogio,
          'Tempo da vez',
          _segundosVez == 0
              ? 'Sem tempo na vez'
              : '$_segundosVez segundos por vez',
        ),
        _linhaResumo(
          _Icone.lapis,
          'Pergunta livre',
          _perguntaLivre ? 'Ligada (a turma carimba)' : 'Só perguntas prontas',
        ),
        const SizedBox(height: 8),
        Text(
          'Pontos: acertou, ganha 200 menos 10 por pergunta feita '
          '(mínimo 50); o primeiro a acertar na rodada leva +50 de '
          'bônus. '
          '${_modoDeJogo == ModoDeJogo.sala ? 'Na sala, cada um joga no próprio celular pelo QR code.' : 'Os bots entram no arquivo com você.'}',
          style: _textoFicha,
        ),
      ],
    );
  }

  Widget _linhaResumo(_Icone icone, String rotulo, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _Arquivo.papelClaro,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: _Arquivo.carimboAzul, width: 2),
            ),
            child: Center(
              child: _IconeFicha(icone, tamanho: 20, cor: _Arquivo.carimboAzul),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Rotulo(rotulo),
                const SizedBox(height: 3),
                Text(
                  valor,
                  style: const TextStyle(
                    color: _Arquivo.tinta,
                    fontSize: 15.5,
                    height: 1.35,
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

// ---------------------------------------------------------------------------
// Solo simulado
// ---------------------------------------------------------------------------

/// Partida solo contra os bots (mesma tela da sala).
class QuemSouEuSoloScreen extends StatefulWidget {
  const QuemSouEuSoloScreen({
    super.key,
    required this.config,
    required this.quantidadeBots,
    required this.perfil,
    this.seed,
  });

  final QuemSouEuConfig config;
  final int quantidadeBots;
  final PlayerProfile perfil;
  final int? seed;

  @override
  State<QuemSouEuSoloScreen> createState() => _QuemSouEuSoloScreenState();
}

class _QuemSouEuSoloScreenState extends State<QuemSouEuSoloScreen> {
  late final QuemSouEuSoloSession _session;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final personagem = playerAvatarOptions.indexWhere(
      (o) => o.id == widget.perfil.avatarId,
    );
    final cor = playerColorOptions.indexWhere(
      (o) => o.id == widget.perfil.corId,
    );
    _session = QuemSouEuSoloSession(
      config: widget.config,
      nomeHumano: widget.perfil.nome.trim().isEmpty
          ? 'Você'
          : widget.perfil.nome.trim(),
      personagemHumano: personagem < 0 ? 0 : personagem,
      corHumano: cor < 0 ? 0 : cor,
      estiloHumano: widget.perfil.estilo.encode(),
      quantidadeBots: widget.quantidadeBots,
      seed: widget.seed,
    );
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _session.tick();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Arquivo.fundo,
      body: Stack(
        children: [
          Positioned.fill(
            child: QuemSouEuView(
              view: _session.view,
              isHost: true,
              topInset: 56,
              onAction: (action) {
                final tipo = pvStr(action['tipo'], pvStr(action['kind']));
                if (tipo.isEmpty) return;
                _session.action(tipo, action);
                if (mounted) setState(() {});
              },
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 12, top: 8),
                child: _BotaoIconeArquivo(
                  icone: _Icone.x,
                  tooltip: 'Sair da partida solo',
                  onPressed: () => Navigator.of(context).pop(),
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
// Partida em tela inteira
// ---------------------------------------------------------------------------

/// A partida a partir da visão enviada para este jogador (sala ou
/// solo). Devolve ações por [onAction] com `kind` e `tipo` iguais.
class QuemSouEuView extends StatefulWidget {
  const QuemSouEuView({
    super.key,
    required this.view,
    required this.isHost,
    required this.onAction,
    this.topInset = 16,
  });

  final Map<String, Object?> view;
  final bool isHost;
  final void Function(Map<String, Object?> action) onAction;
  final double topInset;

  @override
  State<QuemSouEuView> createState() => _QuemSouEuViewState();
}

class _QuemSouEuViewState extends State<QuemSouEuView> {
  /// Ranking/missões/moedas do fim da partida: registra uma vez
  /// no pódio (solo e sala) e rearma na revanche (integração 4.4.0).
  final _registradorFim = RegistradorFimDePartida();

  final TextEditingController _palpite = TextEditingController();
  final TextEditingController _perguntaLivre = TextEditingController();

  /// Aba da minha vez: perguntar ou palpitar.
  bool _abaPalpite = false;

  final Set<int> _explicacoesMostradas = {};
  bool _explicacaoAberta = false;
  bool? _deitadaAplicada;
  MomentoSonoro? _ultimoMomento;
  String _ultimaAssinaturaSom = '';

  Map<String, Object?> get view => widget.view;
  String get _fase => pvStr(view['fase'], 'aguardando');
  int get _rodada => pvInt(view['rodada'], 1);
  int get _totalRodadas => pvInt(view['totalRodadas'], 2);
  String get _meuId => pvStr(view['meuId']);
  List<Map<String, Object?>> get _jogadores => pvMapList(view['jogadores']);
  List<Map<String, Object?>> get _placar => pvMapList(view['placar']);
  bool get _minhaVez => pvBool(view['minhaVez']);
  bool get _deitada => _fase == 'revelacao';

  Map<String, Object?>? _jogadorPorId(String id) {
    for (final jogador in _jogadores) {
      if (pvStr(jogador['id']) == id) return jogador;
    }
    return null;
  }

  void _acao(String tipo, [Map<String, Object?> dados = const {}]) {
    widget.onAction({'kind': tipo, 'tipo': tipo, ...dados});
  }

  @override
  void initState() {
    super.initState();
    _sincronizarOrientacao();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sincronizarMomento();
      _talvezExplicacao();
    });
  }

  @override
  void didUpdateWidget(QuemSouEuView old) {
    super.didUpdateWidget(old);
    final faseAntiga = pvStr(old.view['fase'], 'aguardando');
    if (faseAntiga == 'fim' && _fase == 'vez') {
      // Revanche: explicação de novo e campos limpos.
      _explicacoesMostradas.clear();
      _palpite.clear();
      _perguntaLivre.clear();
      _abaPalpite = false;
    }
    if (_minhaVez && !pvBool(old.view['minhaVez'])) {
      _abaPalpite = pvBool(view['chanceFinal']);
    }
    _sincronizarOrientacao();
    _reagirMudancas(old);
    _sincronizarMomento();
    _talvezExplicacao();
  }

  @override
  void dispose() {
    partyAplicarOrientacao(false);
    _palpite.dispose();
    _perguntaLivre.dispose();
    super.dispose();
  }

  void _sincronizarOrientacao() {
    if (_deitadaAplicada == _deitada) return;
    _deitadaAplicada = _deitada;
    partyAplicarOrientacao(_deitada);
  }

  MomentoSonoro get _momentoAtual => switch (_fase) {
    'revelacao' => MomentoSonoro.revelacao,
    'fim' => MomentoSonoro.podio,
    _ => MomentoSonoro.escrita,
  };

  void _sincronizarMomento() {
    final momento = _momentoAtual;
    if (momento == _ultimoMomento) return;
    _ultimoMomento = momento;
    ServicoDeSom.instancia.tocarMomento(momento, jogo: quemSouEuGameId);
  }

  /// Explicação da rodada em tela inteira, uma por rodada, só
  /// avançando no toque; enquanto aberta, o relógio pausa.
  void _talvezExplicacao() {
    if (!mounted || _explicacaoAberta) return;
    if (_fase != 'vez' && _fase != 'resposta') return;
    if (_explicacoesMostradas.contains(_rodada)) return;
    _explicacoesMostradas.add(_rodada);
    ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta, volumeRelativo: 0.8);
    setState(() => _explicacaoAberta = true);
    _acao('cena_aberta');
  }

  void _fecharExplicacao() {
    setState(() => _explicacaoAberta = false);
    _acao('cena_fechada');
  }

  /// Sons nas viradas (a visão chega a cada segundo pelo
  /// cronômetro; nada aqui pode repetir).
  void _reagirMudancas(QuemSouEuView old) {
    final som = ServicoDeSom.instancia;
    final faseAntiga = pvStr(old.view['fase'], 'aguardando');
    if (faseAntiga != _fase) {
      switch (_fase) {
        case 'revelacao':
          som.efeito(EfeitoSonoro.revelacao, volumeRelativo: 0.9);
        case 'fim':
          som.efeito(EfeitoSonoro.vitoria, volumeRelativo: 0.9);
        case 'resposta':
          som.efeito(EfeitoSonoro.tensao, volumeRelativo: 0.6);
      }
    }
    if (_minhaVez && !pvBool(old.view['minhaVez']) && _fase == 'vez') {
      som.efeito(EfeitoSonoro.confronto, volumeRelativo: 0.7);
    }
    // Meu último palpite: acerto ou erro, uma vez só.
    final meuHistorico = pvMapList(_jogadorPorId(_meuId)?['historico']);
    if (meuHistorico.isNotEmpty) {
      final ultimo = meuHistorico.last;
      final assinatura =
          '$_rodada-${meuHistorico.length}-${ultimo['tipo']}-'
          '${ultimo['palpite']}-${ultimo['resposta']}';
      if (assinatura != _ultimaAssinaturaSom) {
        final primeira = _ultimaAssinaturaSom.isEmpty;
        _ultimaAssinaturaSom = assinatura;
        if (!primeira && ultimo['tipo'] == 'palpite') {
          som.efeito(
            ultimo['acertou'] == true ? EfeitoSonoro.acerto : EfeitoSonoro.erro,
            volumeRelativo: 0.9,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _registradorFim.observar(context, jogo: JogoTurmora.codinome, view: view);
    return Material(
      color: _Arquivo.fundo,
      child: _FundoArquivo(
        child: Stack(
          children: [
            Positioned.fill(
              child: switch (_fase) {
                'revelacao' => _telaRevelacao(),
                'fim' => ConfeteTurmora(child: _telaFim()),
                _ => _telaMesa(),
              },
            ),
            _AvisoGirarArquivo(querDeitada: _deitada),
            if (_explicacaoAberta)
              Positioned.fill(
                child: _ExplicacaoArquivo(
                  titulo: 'Codinome · Rodada $_rodada de $_totalRodadas',
                  onDone: _fecharExplicacao,
                  passos: const [
                    _PassoInstrucao(
                      _Icone.retrato,
                      'Uma identidade na sua testa',
                      'Todo mundo vê quem você é, menos você. Nas '
                          'fichas do arquivo estão as identidades dos '
                          'outros — a sua está carimbada SIGILOSO.',
                    ),
                    _PassoInstrucao(
                      _Icone.interrogacao,
                      'Pergunte sim ou não',
                      'Na sua vez, tire uma ficha de pergunta: pronta '
                          '(o app carimba a resposta na hora) ou escrita '
                          'por você (a turma carimba SIM ou NÃO).',
                    ),
                    _PassoInstrucao(
                      _Icone.lampada,
                      'Palpite quando souber',
                      'Preencha o campo NOME da sua ficha. Acertou, '
                          'pontua: 200 menos 10 por pergunta feita, e '
                          '+50 para o primeiro da rodada. Errou, perde '
                          'a vez.',
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------
  // Mesa do arquivo (vez, resposta, aguardando) — em pé
  // -----------------------------------------------------------------

  Widget _telaMesa() {
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18, widget.topInset, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cabecalho(),
            const SizedBox(height: 14),
            _mesaFichas(),
            const SizedBox(height: 18),
            switch (_fase) {
              'vez' => _painelVez(),
              'resposta' => _painelResposta(),
              _ => _painelAguardando(),
            },
            const SizedBox(height: 26),
            _historicoDoArquivo(),
          ],
        ),
      ),
    );
  }

  Widget _cabecalho() {
    final tempoDaFase = pvInt(view['tempoDaFase']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _Etiqueta(
              'Rodada $_rodada de $_totalRodadas',
              cor: _Arquivo.mostarda,
              icone: _Icone.pasta,
              rotacao: -0.015,
            ),
            const Spacer(),
            const BotaoDeSom(tamanho: 34),
          ],
        ),
        if (_fase == 'vez' && tempoDaFase > 0) ...[
          const SizedBox(height: 14),
          _CronometroFicha(
            segundos: pvInt(view['segundosRestantes']),
            total: tempoDaFase,
          ),
          if (pvBool(view['relogioPausado']))
            const Padding(
              padding: EdgeInsets.only(top: 7),
              child: Text(
                'Relógio pausado: alguém está lendo as instruções.',
                style: TextStyle(
                  color: _Arquivo.textoEscuro,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ],
    );
  }

  /// As fichas da mesa: retrato 3x4, nome na aba e o campo
  /// IDENTIDADE de cada um (o meu, carimbado SIGILOSO).
  Widget _mesaFichas() {
    final vezDe = pvStr(view['vezDe']);
    return SizedBox(
      height: 224,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        padding: const EdgeInsets.only(top: 6, right: 6),
        itemCount: _jogadores.length,
        separatorBuilder: (_, _) => const SizedBox(width: 13),
        itemBuilder: (context, indice) {
          final jogador = _jogadores[indice];
          final souEu = pvStr(jogador['id']) == _meuId;
          final naVez = pvStr(jogador['id']) == vezDe && _fase == 'vez';
          final acertou = pvBool(jogador['acertou']);
          final identidade = jogador['identidade'];
          final sigilosa = identidade is! String;
          return SizedBox(
            width: 128,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: _Ficha(
                    aba: souEu ? 'Você' : pvStr(jogador['nome']),
                    corAba: souEu ? _Arquivo.carimboVermelho : _corAba(indice),
                    deslocamentoAba: 10,
                    padding: const EdgeInsets.fromLTRB(30, 12, 10, 10),
                    bordaCor: naVez ? _Arquivo.carimboVermelho : _Arquivo.tinta,
                    bordaLargura: naVez ? 3.5 : 2.5,
                    child: Column(
                      children: [
                        _RetratoDocumento(
                          avatarId: pvAvatarId(jogador),
                          corId: pvCorId(jogador),
                          estilo: jogador['estilo'] as String?,
                          tamanho: 46,
                        ),
                        const SizedBox(height: 9),
                        const _Rotulo('Identidade'),
                        const SizedBox(height: 3),
                        Expanded(
                          child: Center(
                            child: sigilosa
                                ? const Text(
                                    '???',
                                    style: TextStyle(
                                      color: _Arquivo.carimboAzul,
                                      fontSize: 25,
                                      height: 1,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2,
                                    ),
                                  )
                                : Text(
                                    identidade,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: _Arquivo.tinta,
                                      fontSize: 15,
                                      height: 1.15,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                          ),
                        ),
                        if (sigilosa) ...[
                          const _Carimbo(
                            'Sigiloso',
                            cor: _Arquivo.carimboVermelho,
                            tamanho: 10,
                            rotacao: -0.09,
                          ),
                          const SizedBox(height: 7),
                        ],
                        _Etiqueta(
                          acertou
                              ? 'Acertou! +${pvInt(jogador['pontosRodada'])}'
                              : pvBool(jogador['encerrado'])
                              ? 'Fora da rodada'
                              : '${pvInt(jogador['perguntasFeitas'])} perguntas',
                          cor: acertou
                              ? _Arquivo.carimboVerde
                              : _Arquivo.papelSombra,
                          corTexto: acertou
                              ? _Arquivo.papelClaro
                              : _Arquivo.tinta,
                          tamanho: 10,
                        ),
                      ],
                    ),
                  ),
                ),
                if (naVez)
                  const Positioned(
                    top: -2,
                    right: -7,
                    child: _Etiqueta(
                      'Na vez',
                      cor: _Arquivo.carimboVermelho,
                      corTexto: _Arquivo.papelClaro,
                      rotacao: 0.09,
                      tamanho: 10.5,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _painelAguardando() {
    return const _Ficha(
      aba: 'Arquivo',
      corAba: _Arquivo.mostarda,
      clipe: true,
      padding: EdgeInsets.fromLTRB(36, 26, 22, 28),
      child: Column(
        children: [
          _IconeFicha(_Icone.pasta, tamanho: 42, cor: _Arquivo.carimboAzul),
          SizedBox(height: 14),
          _TituloTimbre(
            'Esperando a partida começar…',
            tamanho: 20,
            centro: true,
          ),
          SizedBox(height: 8),
          Text(
            'As fichas já estão separadas na gaveta.',
            textAlign: TextAlign.center,
            style: _textoFicha,
          ),
        ],
      ),
    );
  }

  Widget _painelVez() {
    final vezDe = pvStr(view['vezDe']);
    final jogadorDaVez = _jogadorPorId(vezDe);
    if (!_minhaVez) {
      final nome = pvStr(jogadorDaVez?['nome'], 'Alguém');
      final euAcertei = pvBool(_jogadorPorId(_meuId)?['acertou']);
      return _Ficha(
        aba: 'Vez de $nome',
        corAba: _corAba(3),
        clipe: true,
        padding: const EdgeInsets.fromLTRB(36, 24, 22, 26),
        child: Column(
          children: [
            if (jogadorDaVez != null)
              _RetratoDocumento(
                avatarId: pvAvatarId(jogadorDaVez),
                corId: pvCorId(jogadorDaVez),
                estilo: jogadorDaVez['estilo'] as String?,
                tamanho: 58,
              ),
            const SizedBox(height: 14),
            _TituloTimbre(
              'Vez de $nome',
              tamanho: 24,
              centro: true,
              filete: true,
            ),
            const SizedBox(height: 12),
            Text(
              euAcertei
                  ? 'Você já acertou a sua! Continue carimbando as '
                        'respostas das perguntas livres da turma.'
                  : '$nome está folheando o arquivo atrás da próxima '
                        'pergunta. Acompanhe os carimbos e prepare a '
                        'sua dedução.',
              textAlign: TextAlign.center,
              style: _textoFicha,
            ),
          ],
        ),
      );
    }

    final chanceFinal = pvBool(view['chanceFinal']);
    final restantes = pvInt(_jogadorPorId(_meuId)?['perguntasRestantes']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Ficha(
          aba: chanceFinal ? 'Última chance' : 'Sua vez',
          corAba: _Arquivo.carimboVermelho,
          clipe: true,
          padding: const EdgeInsets.fromLTRB(36, 22, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TituloTimbre(
                chanceFinal ? 'Última chance!' : 'Sua vez! Quem é você?',
                tamanho: 25,
                filete: true,
              ),
              const SizedBox(height: 12),
              Text(
                chanceFinal
                    ? 'Suas perguntas acabaram: preencha o campo NOME '
                          'da sua ficha ou passe a vez e encerre a rodada.'
                    : 'Restam $restantes ${restantes == 1 ? 'pergunta' : 'perguntas'} '
                          'na sua ficha. Pergunte, palpite ou passe.',
                style: _textoFicha,
              ),
              const SizedBox(height: 20),
              if (!chanceFinal) ...[
                _EscolhaAbas(
                  opcoes: const [
                    ('perguntar', 'Perguntar'),
                    ('palpitar', 'Palpitar'),
                  ],
                  selecionada: _abaPalpite ? 'palpitar' : 'perguntar',
                  onEscolher: (id) =>
                      setState(() => _abaPalpite = id == 'palpitar'),
                ),
                const SizedBox(height: 20),
              ],
              TurmoraAnimatedSwap(
                child: KeyedSubtree(
                  key: ValueKey(_abaPalpite || chanceFinal),
                  child: (_abaPalpite || chanceFinal)
                      ? _formularioPalpite()
                      : _formularioPergunta(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _BotaoArquivo(
          label: 'Passar a vez',
          icone: _Icone.pular,
          cor: _Arquivo.fundoClaro,
          corTexto: _Arquivo.papel,
          compacto: true,
          onPressed: () => _acao('passar'),
        ),
      ],
    );
  }

  Widget _formularioPergunta() {
    final perguntas = pvMapList(view['perguntasProntas']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Rotulo('Fichas de pergunta prontas'),
        const SizedBox(height: 7),
        const Text(
          'Toque numa etiqueta: o arquivo carimba a resposta na '
          'hora, pela sua identidade secreta.',
          style: _textoFichaPequeno,
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 9,
          runSpacing: 10,
          children: [
            for (var i = 0; i < perguntas.length; i++)
              _etiquetaPergunta(perguntas[i], i),
          ],
        ),
        if (pvBool(view['perguntaLivreLigada'])) ...[
          const SizedBox(height: 26),
          _CampoFicha(
            controller: _perguntaLivre,
            rotulo: 'Ou escreva a sua pergunta',
            hint: 'Ex.: Eu uso chapéu?',
            maxLength: 120,
            onSubmitted: _enviarPerguntaLivre,
          ),
          const SizedBox(height: 8),
          const Text(
            'A turma carimba Sim, Não ou Não sei — a maioria decide.',
            style: _textoFichaPequeno,
          ),
          const SizedBox(height: 14),
          _BotaoArquivo(
            label: 'Perguntar para a turma',
            icone: _Icone.megafone,
            cor: _Arquivo.mostarda,
            onPressed: _enviarPerguntaLivre,
          ),
        ],
      ],
    );
  }

  Widget _etiquetaPergunta(Map<String, Object?> pergunta, int indice) {
    final jaPerguntei = pvBool(pergunta['jaPerguntei']);
    return Transform.rotate(
      angle: indice.isEven ? -0.016 : 0.02,
      child: GestureDetector(
        onTap: jaPerguntei
            ? null
            : () {
                ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                _acao('pergunta_pronta', {'perguntaId': pvStr(pergunta['id'])});
              },
        child: Opacity(
          opacity: jaPerguntei ? 0.45 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: _corAba(indice),
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: _Arquivo.tinta, width: 2.2),
              boxShadow: jaPerguntei
                  ? const []
                  : const [
                      BoxShadow(color: Color(0x44000000), offset: Offset(3, 4)),
                    ],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (jaPerguntei) ...[
                    const _IconeFicha(_Icone.check, tamanho: 15),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    pvStr(pergunta['texto']),
                    style: TextStyle(
                      color: _Arquivo.tinta,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      decoration: jaPerguntei
                          ? TextDecoration.lineThrough
                          : null,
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

  void _enviarPerguntaLivre() {
    final texto = _perguntaLivre.text.trim();
    if (texto.length < 3) return;
    _acao('pergunta_livre', {'texto': texto});
    _perguntaLivre.clear();
  }

  Widget _formularioPalpite() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Rotulo('Preencha a sua ficha'),
        const SizedBox(height: 12),
        _CampoFicha(
          controller: _palpite,
          rotulo: 'Nome',
          hint: 'Ex.: Dragão',
          maxLength: 60,
          grande: true,
          onSubmitted: _enviarPalpite,
        ),
        const SizedBox(height: 14),
        _BotaoArquivo(
          label: 'Palpitar!',
          icone: _Icone.carimbo,
          cor: _Arquivo.carimboVerde,
          corTexto: _Arquivo.papelClaro,
          onPressed: _enviarPalpite,
        ),
        const SizedBox(height: 10),
        const Text(
          'Errou, perde a vez e o palpite fica arquivado no histórico.',
          textAlign: TextAlign.center,
          style: _textoFichaPequeno,
        ),
      ],
    );
  }

  void _enviarPalpite() {
    final texto = _palpite.text.trim();
    if (texto.length < 2) return;
    _acao('palpite', {'texto': texto});
    _palpite.clear();
  }

  Widget _painelResposta() {
    final pergunta = pvMap(view['perguntaAtual']);
    final autor = _jogadorPorId(pvStr(pergunta['autorId']));
    final souAutor = pvBool(pergunta['souAutor']);
    final meuVoto = pergunta['meuVoto'];
    final votaram = pvStrList(pergunta['votaram']);
    return _Ficha(
      aba: 'Pergunta para a turma',
      corAba: _corAba(2),
      clipe: true,
      padding: const EdgeInsets.fromLTRB(36, 24, 22, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Rotulo(
            souAutor
                ? 'Você perguntou para a turma'
                : '${pvStr(autor?['nome'], 'Alguém')} perguntou',
            cor: _Arquivo.carimboVermelho,
          ),
          const SizedBox(height: 10),
          Text(
            pvStr(pergunta['texto']),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _Arquivo.tinta,
              fontSize: 24,
              height: 1.25,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 22),
          if (souAutor) ...[
            const Center(
              child: _Carimbo(
                'Aguardando carimbos',
                cor: _Arquivo.carimboAzul,
                tamanho: 13,
                animado: true,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'A turma está carimbando a resposta…',
              textAlign: TextAlign.center,
              style: _textoFicha,
            ),
          ] else if (meuVoto is String) ...[
            Center(
              child: _Carimbo(
                _rotuloResposta(meuVoto),
                cor: _corResposta(meuVoto),
                tamanho: 20,
                animado: true,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Seu carimbo está na ficha — esperando a turma…',
              textAlign: TextAlign.center,
              style: _textoFicha,
            ),
          ] else ...[
            const _TituloTimbre(
              'Qual é a resposta?',
              tamanho: 20,
              centro: true,
            ),
            const SizedBox(height: 8),
            const Text(
              'Olhe a identidade na ficha de quem perguntou e bata o '
              'carimbo. O voto trava.',
              textAlign: TextAlign.center,
              style: _textoFichaPequeno,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _botaoCarimboVoto(
                    'Sim',
                    _Icone.check,
                    _Arquivo.carimboVerde,
                    -0.03,
                    () => _acao('votar_resposta', {'voto': 'sim'}),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _botaoCarimboVoto(
                    'Não',
                    _Icone.x,
                    _Arquivo.carimboVermelho,
                    0.025,
                    () => _acao('votar_resposta', {'voto': 'nao'}),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _botaoCarimboVoto(
                    'Não sei',
                    _Icone.interrogacao,
                    const Color(0xFFB07E14),
                    -0.02,
                    () => _acao('votar_resposta', {'voto': 'nao_sei'}),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 22),
          const Center(child: _Rotulo('Quem já carimbou')),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 11,
            runSpacing: 9,
            children: [
              for (final jogador in _jogadores)
                if (pvStr(jogador['id']) != pvStr(pergunta['autorId']))
                  _MiniRetrato(
                    jogador: jogador,
                    tamanho: 36,
                    confirmado: votaram.contains(pvStr(jogador['id'])),
                    apagado: jogador['conectado'] == false,
                  ),
            ],
          ),
        ],
      ),
    );
  }

  /// Botão de voto como carimbo grande pronto para bater na ficha.
  Widget _botaoCarimboVoto(
    String rotulo,
    _Icone icone,
    Color cor,
    double rotacao,
    VoidCallback onTap,
  ) {
    return Transform.rotate(
      angle: rotacao,
      child: Container(
        height: 70,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: cor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: cor, width: 3.2),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), offset: Offset(3, 4)),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: () {
              ServicoDeSom.instancia.efeito(
                EfeitoSonoro.toque,
                volumeRelativo: 0.8,
              );
              onTap();
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: cor.withValues(alpha: 0.7),
                  width: 1.4,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _IconeFicha(icone, tamanho: 22, cor: cor),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      rotulo.toUpperCase(),
                      maxLines: 1,
                      style: TextStyle(
                        color: cor,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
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

  String _rotuloResposta(String resposta) => switch (resposta) {
    'sim' => 'Sim',
    'nao' => 'Não',
    _ => 'Não sei',
  };

  Color _corResposta(String resposta) => switch (resposta) {
    'sim' => _Arquivo.carimboVerde,
    'nao' => _Arquivo.carimboVermelho,
    _ => const Color(0xFFB07E14),
  };

  /// Histórico público arquivado, uma ficha por jogador, com o
  /// carimbo de cada resposta batido na linha.
  Widget _historicoDoArquivo() {
    final comHistorico = [
      for (final jogador in _jogadores)
        if (pvMapList(jogador['historico']).isNotEmpty) jogador,
    ];
    if (comHistorico.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: _Etiqueta(
            'Arquivo de perguntas',
            cor: _Arquivo.papel,
            icone: _Icone.ficha,
            rotacao: -0.015,
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < comHistorico.length; i++) ...[
          _fichaHistorico(comHistorico[i], i),
          const SizedBox(height: 18),
        ],
      ],
    );
  }

  Widget _fichaHistorico(Map<String, Object?> jogador, int indice) {
    final souEu = pvStr(jogador['id']) == _meuId;
    return _Ficha(
      aba: souEu ? 'Você' : pvStr(jogador['nome']),
      corAba: souEu ? _Arquivo.carimboVermelho : _corAba(indice),
      padding: const EdgeInsets.fromLTRB(36, 16, 18, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RetratoDocumento(
            avatarId: pvAvatarId(jogador),
            corId: pvCorId(jogador),
            estilo: jogador['estilo'] as String?,
            tamanho: 40,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final entrada in pvMapList(jogador['historico']))
                  _linhaHistorico(entrada),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _linhaHistorico(Map<String, Object?> entrada) {
    final tipo = pvStr(entrada['tipo']);
    final (texto, selo, corSelo) = switch (tipo) {
      'pronta' || 'livre' => (
        pvStr(entrada['pergunta']),
        _rotuloResposta(pvStr(entrada['resposta'], 'nao_sei')),
        _corResposta(pvStr(entrada['resposta'], 'nao_sei')),
      ),
      'palpite' => (
        'Palpitou "${pvStr(entrada['palpite'])}"',
        entrada['acertou'] == true
            ? 'Acertou! +${pvInt(entrada['pontos'])}'
            : 'Não era',
        entrada['acertou'] == true
            ? _Arquivo.carimboVerde
            : _Arquivo.carimboVermelho,
      ),
      _ => (pvStr(entrada['texto'], 'Passou a vez.'), null, null),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                color: _Arquivo.tinta,
                fontSize: 14,
                height: 1.35,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (selo != null) ...[
            const SizedBox(width: 12),
            _Carimbo(selo, cor: corSelo!, tamanho: 11.5, animado: true),
          ],
        ],
      ),
    );
  }

  // -----------------------------------------------------------------
  // Revelação (deitada): as fichas viradas, foto à mostra.
  // Cabe inteira sem rolagem nem corte.
  // -----------------------------------------------------------------

  Widget _telaRevelacao() {
    final revelacao = pvMapList(view['revelacao']);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          widget.topInset > 20 ? 58 : 18,
          10,
          18,
          12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const _Carimbo(
                  'Revelação',
                  cor: _Arquivo.carimboVermelho,
                  tamanho: 15,
                  rotacao: -0.04,
                  animado: true,
                ),
                const SizedBox(width: 14),
                _Etiqueta(
                  'Rodada $_rodada de $_totalRodadas',
                  cor: _Arquivo.mostarda,
                  tamanho: 11.5,
                ),
                const Spacer(),
                const BotaoDeSom(tamanho: 30),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final total = revelacao.length;
                  if (total == 0) return const SizedBox.shrink();
                  final colunas = total <= 3
                      ? total
                      : total <= 6
                      ? 3
                      : total <= 8
                      ? 4
                      : 6;
                  final linhas = (total / colunas).ceil();
                  const espacamento = 10.0;
                  final alturaCard =
                      (constraints.maxHeight - espacamento * (linhas - 1)) /
                      linhas;
                  return GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: colunas,
                      mainAxisSpacing: espacamento,
                      crossAxisSpacing: espacamento,
                      mainAxisExtent: alturaCard,
                    ),
                    itemCount: total,
                    itemBuilder: (context, indice) =>
                        _fichaRevelacao(revelacao[indice], indice),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            _ConfirmacaoArquivo(
              jogadores: _jogadores,
              confirmados: pvStrList(view['confirmados']),
              euConfirmei: pvBool(view['euConfirmei']),
              compacto: true,
              rotulo: _rodada >= _totalRodadas
                  ? 'Ver o pódio'
                  : 'Próxima rodada',
              onConfirmar: () => _acao('confirmar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fichaRevelacao(Map<String, Object?> item, int indice) {
    final jogador = _jogadorPorId(pvStr(item['jogadorId']));
    final souEu = pvStr(item['jogadorId']) == _meuId;
    final acertou = pvBool(item['acertou']);
    return _Ficha(
      aba: souEu ? 'Você' : pvStr(item['nome']),
      corAba: souEu ? _Arquivo.carimboVermelho : _corAba(indice),
      deslocamentoAba: 8,
      padding: const EdgeInsets.fromLTRB(24, 8, 8, 8),
      bordaCor: souEu ? _Arquivo.carimboVermelho : _Arquivo.tinta,
      bordaLargura: souEu ? 3.2 : 2.5,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (jogador != null)
                  _RetratoDocumento(
                    avatarId: pvAvatarId(jogador),
                    corId: pvCorId(jogador),
                    estilo: jogador['estilo'] as String?,
                    tamanho: 34,
                  ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _Rotulo('Identidade'),
                    const SizedBox(height: 2),
                    SizedBox(
                      width: 98,
                      child: Text(
                        pvStr(item['identidade'], '???'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _Arquivo.tinta,
                          fontSize: 18,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    SizedBox(
                      width: 98,
                      child: Text(
                        '${pvStr(item['categoriaNome'])} · '
                        '${pvInt(item['perguntasFeitas'])} perguntas',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _Arquivo.tintaSuave,
                          fontSize: 11,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            _Carimbo(
              acertou
                  ? 'Acertou! +${pvInt(item['pontosRodada'])} pts'
                  : 'Não descobriu',
              cor: acertou ? _Arquivo.carimboVerde : _Arquivo.carimboVermelho,
              tamanho: 12,
              rotacao: acertou ? -0.05 : 0.04,
              animado: true,
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------
  // Pódio: arquivo encerrado, ficha do vencedor carimbada
  // -----------------------------------------------------------------

  Widget _telaFim() {
    final vencedor = _placar.isEmpty
        ? const <String, Object?>{}
        : _placar.first;
    final euVenci = pvStr(vencedor['id']) == _meuId;
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20, widget.topInset, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: _Carimbo(
                'Arquivo encerrado',
                cor: _Arquivo.carimboAzul,
                tamanho: 13,
                animado: true,
              ),
            ),
            const SizedBox(height: 18),
            _Ficha(
              aba: 'Pódio',
              corAba: _Arquivo.mostarda,
              clipe: true,
              padding: const EdgeInsets.fromLTRB(36, 18, 22, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _RetratoDocumento(
                          avatarId: pvAvatarId(vencedor),
                          corId: pvCorId(vencedor),
                          estilo: vencedor['estilo'] as String?,
                          tamanho: 86,
                        ),
                        const Positioned(
                          right: -52,
                          bottom: 6,
                          child: _Carimbo(
                            'Vencedor',
                            cor: _Arquivo.carimboVerde,
                            tamanho: 14,
                            rotacao: -0.1,
                            animado: true,
                          ),
                        ),
                        const Positioned(
                          left: -34,
                          top: -14,
                          child: _IconeFicha(
                            _Icone.trofeu,
                            tamanho: 34,
                            cor: Color(0xFFB07E14),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _TituloTimbre(
                    'Fim do Codinome',
                    tamanho: 28,
                    centro: true,
                    filete: true,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    euVenci
                        ? 'Você venceu! A turma que se cuide na revanche.'
                        : '${pvStr(vencedor['nome'])} venceu com '
                              '${pvInt(vencedor['pontos'])} pontos.',
                    textAlign: TextAlign.center,
                    style: _textoFicha,
                  ),
                  const SizedBox(height: 24),
                  const _Rotulo('Classificação arquivada'),
                  const SizedBox(height: 12),
                  for (var i = 0; i < _placar.length; i++)
                    _linhaPlacar(_placar[i], i),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (widget.isHost)
              _BotaoArquivo(
                label: 'Revanche!',
                icone: _Icone.pasta,
                cor: _Arquivo.carimboVermelho,
                corTexto: _Arquivo.papelClaro,
                onPressed: () => _acao('revanche'),
              )
            else
              const Text(
                'Esperando o anfitrião decidir a revanche…',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _Arquivo.textoEscuro,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            const SizedBox(height: 11),
            _BotaoArquivo(
              label: 'Voltar ao catálogo',
              icone: _Icone.casa,
              cor: _Arquivo.fundoClaro,
              corTexto: _Arquivo.papel,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _linhaPlacar(Map<String, Object?> linha, int indice) {
    final souEu = pvStr(linha['id']) == _meuId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: souEu
              ? _Arquivo.mostarda.withValues(alpha: 0.4)
              : _Arquivo.papelClaro,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: souEu
                ? _Arquivo.tinta
                : _Arquivo.tinta.withValues(alpha: 0.4),
            width: souEu ? 2.4 : 1.8,
          ),
          boxShadow: souEu
              ? const [
                  BoxShadow(color: Color(0x44000000), offset: Offset(3, 4)),
                ]
              : const [],
        ),
        child: Row(
          children: [
            _Etiqueta(
              '${pvInt(linha['posicao'], indice + 1)}º',
              cor: _corAba(indice),
              tamanho: 12,
            ),
            const SizedBox(width: 11),
            _RetratoDocumento(
              avatarId: pvAvatarId(linha),
              corId: pvCorId(linha),
              estilo: linha['estilo'] as String?,
              tamanho: 34,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                souEu ? 'Você' : pvStr(linha['nome']),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _Arquivo.tinta,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            _Carimbo(
              '${pvInt(linha['pontos'])} pts',
              cor: _Arquivo.carimboAzul,
              tamanho: 11.5,
              rotacao: -0.03,
            ),
          ],
        ),
      ),
    );
  }
}
