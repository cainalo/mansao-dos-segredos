/// **Impostor** — telas do jogo, com direção artística própria.
///
/// Arte: **suspense noir investigativo** — arquivo confidencial sobre
/// a mesa do detetive: fundo quase preto com cone de luz de abajur e
/// sombras de persiana, fichas de papel envelhecido com clipe e linha
/// de margem vermelha, carimbos (CONFIDENCIAL, SUSPEITO, CULPADO),
/// títulos datilografados (monoespaçada), fita de interdição,
/// impressões digitais e lupa desenhadas em [CustomPaint]. A votação
/// e a revelação acontecem no **quadro de cortiça**: fotos polaroid
/// dos suspeitos presas com alfinete e fios vermelhos; apontar o
/// suspeito risca a foto com um círculo de caneta vermelha e carimba
/// SUSPEITO. Paleta fechada: preto quente, vermelho de carimbo,
/// dourado de abajur e papel creme — nada do molde genérico dos
/// outros jogos; do `party_common` só vem a lógica (leitura da visão
/// e orientação), nenhum visual.
///
/// Fluxo: explicação da rodada em tela inteira só avançando no
/// toque (relógio pausado via `cena_aberta`/`cena_fechada`), pistas
/// uma por vez em pé, discussão com falas da turma, votação em pé,
/// revelação e placar **deitados cabendo inteiros sem rolagem**
/// (quadro de cortiça e relatório em duas colunas), chute do
/// impostor pego em pé e pódio "caso encerrado" com revanche.
///
/// Tempo só na hora de responder (pista e chute); discussão,
/// revelação e placar esperam todo mundo confirmar. Som por momento
/// com `tocarMomento(..., jogo: 'impostor')`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/impostor_content.dart';
import '../game/impostor_engine.dart';
import '../game/impostor_solo.dart';
import '../multiplayer/impostor_adapter.dart';
import '../services/sound_service.dart';
import 'capa_jogo.dart' show JogoTurmora;
import 'game_guide.dart';
import 'integracao_turmora.dart'
    show RegistradorFimDePartida, carregarPerfilLocal;
import 'host_room_screen.dart';
import 'join_room_screen.dart';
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
        pvMapList,
        pvStr,
        pvStrList;
import 'player_avatar.dart';
import 'sound_control.dart';

const String impostorGameId = 'impostor';
const String _capa = 'assets/images/impostor/capa.webp';
const String _chavePalavrasTurma = 'impostor_palavras_turma_v1';

// ---------------------------------------------------------------------------
// Paleta e tipografia do caso
// ---------------------------------------------------------------------------

abstract final class _Noir {
  /// Preto quente da sala de interrogatório.
  static const fundo = Color(0xFF0C0906);
  static const fundoClaro = Color(0xFF1D150D);

  /// Papel envelhecido das fichas e polaroids.
  static const papel = Color(0xFFEADFC2);
  static const papelClaro = Color(0xFFF4EAD2);
  static const papelSombra = Color(0xFFCDBb96);

  /// Tinta datilografada sobre o papel.
  static const tinta = Color(0xFF241A10);
  static const tintaSuave = Color(0xFF5C4B33);

  /// Vermelho de carimbo / fio do quadro.
  static const vermelho = Color(0xFFC1272D);
  static const vermelhoEscuro = Color(0xFF7E161C);

  /// Dourado da luz do abajur.
  static const dourado = Color(0xFFD9A441);
  static const luz = Color(0xFFF2C66D);

  /// Texto claro sobre o fundo escuro.
  static const claro = Color(0xFFF1E6CE);
  static const apagado = Color(0xFFB3A184);

  /// Cortiça do quadro de suspeitos.
  static const cortica = Color(0xFF4A3220);
  static const corticaClara = Color(0xFF6B4A2F);
}

/// Título datilografado: monoespaçada, caixa alta, espaçada.
TextStyle _maquina(
  double tamanho, {
  Color cor = _Noir.claro,
  double espacamento = 0.6,
  FontWeight peso = FontWeight.w900,
  double altura = 1.15,
}) => TextStyle(
  fontFamily: 'monospace',
  fontFamilyFallback: const ['Courier New', 'Courier'],
  color: cor,
  fontSize: tamanho,
  fontWeight: peso,
  letterSpacing: espacamento,
  height: altura,
);

/// Texto de leitura (sem serifa, para legibilidade no escuro).
TextStyle _leitura(
  double tamanho, {
  Color cor = _Noir.apagado,
  FontWeight peso = FontWeight.w700,
  double altura = 1.4,
}) =>
    TextStyle(color: cor, fontSize: tamanho, fontWeight: peso, height: altura);

void _abrirGuiaImpostor(BuildContext context) {
  final guide = gameGuideBySlug(impostorGameId);
  if (guide == null) return;
  showGameGuide(
    context,
    guide,
    colors: const [_Noir.fundoClaro, _Noir.fundo],
    accent: _Noir.vermelho,
  );
}

// ---------------------------------------------------------------------------
// Ícones próprios em CustomPaint (lupa, digital, olho, chave…)
// ---------------------------------------------------------------------------

enum _Icone {
  lupa,
  digital,
  olho,
  chave,
  alvo,
  mascara,
  distintivo,
  documento,
  pegada,
}

class _IconeNoir extends StatelessWidget {
  const _IconeNoir(this.icone, {this.tamanho = 26, this.cor = _Noir.dourado});

  final _Icone icone;
  final double tamanho;
  final Color cor;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: tamanho,
    height: tamanho,
    child: CustomPaint(painter: _IconePainter(icone, cor)),
  );
}

class _IconePainter extends CustomPainter {
  const _IconePainter(this.icone, this.cor);

  final _Icone icone;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.scale(s);
    final traco = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final cheio = Paint()..color = cor;

    switch (icone) {
      case _Icone.lupa:
        canvas.drawCircle(const Offset(42, 42), 30, traco);
        canvas.drawLine(const Offset(64, 64), const Offset(90, 90), traco);
        // Brilho da lente.
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(42, 42), radius: 20),
          math.pi * 0.9,
          math.pi * 0.55,
          false,
          Paint()
            ..color = cor.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round,
        );
      case _Icone.digital:
        // Arcos concêntricos da impressão digital, abertos embaixo.
        for (var i = 0; i < 4; i++) {
          final r = 12.0 + i * 11;
          canvas.drawArc(
            Rect.fromCenter(
              center: const Offset(50, 52),
              width: r * 1.7,
              height: r * 2.1,
            ),
            math.pi * (0.95 - i * 0.06),
            math.pi * (1.25 + i * 0.1),
            false,
            traco..strokeWidth = 6,
          );
        }
        canvas.drawLine(const Offset(50, 44), const Offset(50, 66), traco);
      case _Icone.olho:
        final olho = Path()
          ..moveTo(6, 50)
          ..quadraticBezierTo(50, 8, 94, 50)
          ..quadraticBezierTo(50, 92, 6, 50)
          ..close();
        canvas.drawPath(olho, traco);
        canvas.drawCircle(const Offset(50, 50), 13, cheio);
        // Risco diagonal: ninguém viu a palavra.
        canvas.drawLine(
          const Offset(14, 88),
          const Offset(86, 12),
          Paint()
            ..color = _Noir.vermelho
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9
            ..strokeCap = StrokeCap.round,
        );
      case _Icone.chave:
        canvas.drawCircle(const Offset(34, 34), 22, traco);
        canvas.drawLine(const Offset(50, 50), const Offset(88, 88), traco);
        canvas.drawLine(const Offset(72, 72), const Offset(88, 58), traco);
        canvas.drawLine(const Offset(84, 84), const Offset(98, 70), traco);
      case _Icone.alvo:
        canvas.drawCircle(const Offset(50, 50), 40, traco);
        canvas.drawCircle(const Offset(50, 50), 24, traco);
        canvas.drawCircle(const Offset(50, 50), 8, cheio);
        for (final (x, y) in [
          (50.0, 2.0),
          (50.0, 98.0),
          (2.0, 50.0),
          (98.0, 50.0),
        ]) {
          canvas.drawLine(
            Offset(
              x == 50 ? 50 : (x < 50 ? 2 : 84),
              y == 50 ? 50 : (y < 50 ? 2 : 84),
            ),
            Offset(
              x == 50 ? 50 : (x < 50 ? 16 : 98),
              y == 50 ? 50 : (y < 50 ? 16 : 98),
            ),
            traco,
          );
        }
      case _Icone.mascara:
        // Máscara de disfarce com fendas para os olhos.
        final mascara = Path()
          ..moveTo(8, 30)
          ..quadraticBezierTo(50, 14, 92, 30)
          ..quadraticBezierTo(90, 68, 50, 84)
          ..quadraticBezierTo(10, 68, 8, 30)
          ..close();
        canvas.drawPath(mascara, traco);
        canvas.drawLine(const Offset(24, 46), const Offset(40, 46), traco);
        canvas.drawLine(const Offset(60, 46), const Offset(76, 46), traco);
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(50, 58), width: 36, height: 22),
          math.pi * 0.15,
          math.pi * 0.7,
          false,
          traco,
        );
      case _Icone.distintivo:
        // Distintivo de detetive: estrela dentro do escudo.
        final escudo = Path()
          ..moveTo(50, 6)
          ..lineTo(88, 20)
          ..quadraticBezierTo(88, 66, 50, 94)
          ..quadraticBezierTo(12, 66, 12, 20)
          ..close();
        canvas.drawPath(escudo, traco);
        final estrela = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? 24.0 : 10.0;
          final a = -math.pi / 2 + i * math.pi / 5;
          final p = Offset(50 + r * math.cos(a), 48 + r * math.sin(a));
          i == 0 ? estrela.moveTo(p.dx, p.dy) : estrela.lineTo(p.dx, p.dy);
        }
        estrela.close();
        canvas.drawPath(estrela, cheio);
      case _Icone.documento:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(22, 8, 56, 84),
            const Radius.circular(4),
          ),
          traco,
        );
        for (var i = 0; i < 4; i++) {
          final y = 32.0 + i * 14;
          canvas.drawLine(
            Offset(34, y),
            Offset(i == 3 ? 56 : 66, y),
            traco..strokeWidth = 5,
          );
        }
      case _Icone.pegada:
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(50, 58), width: 34, height: 52),
          cheio,
        );
        for (var i = 0; i < 4; i++) {
          canvas.drawCircle(
            Offset(28 + i * 15.0, 24 - (i == 1 || i == 2 ? 6 : 0)),
            7,
            cheio,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_IconePainter old) => old.icone != icone || old.cor != cor;
}

/// Clipe de papel prendendo a ficha (desenhado, não é ícone da fonte).
class _Clipe extends StatelessWidget {
  const _Clipe({this.tamanho = 30});

  final double tamanho;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: tamanho * 0.42,
    height: tamanho,
    child: CustomPaint(painter: _ClipePainter()),
  );
}

class _ClipePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final metal = Paint()
      ..color = const Color(0xFFC9BFA8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2, w * 0.16)
      ..strokeCap = StrokeCap.round;
    final sombra = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = metal.strokeWidth
      ..strokeCap = StrokeCap.round;
    Path caminho(double dx, double dy) => Path()
      ..moveTo(w * 0.72 + dx, h * 0.92 + dy)
      ..lineTo(w * 0.72 + dx, h * 0.2 + dy)
      ..arcToPoint(
        Offset(w * 0.28 + dx, h * 0.2 + dy),
        radius: Radius.circular(w * 0.22),
        clockwise: false,
      )
      ..lineTo(w * 0.28 + dx, h * 0.78 + dy)
      ..arcToPoint(
        Offset(w * 0.58 + dx, h * 0.78 + dy),
        radius: Radius.circular(w * 0.15),
        clockwise: false,
      )
      ..lineTo(w * 0.58 + dx, h * 0.34 + dy);
    canvas.drawPath(caminho(1.2, 1.6), sombra);
    canvas.drawPath(caminho(0, 0), metal);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Círculo rabiscado de caneta vermelha sobre a foto do suspeito.
class _Rabisco extends StatelessWidget {
  const _Rabisco();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _RabiscoPainter(), size: Size.infinite);
}

class _RabiscoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final caneta = Paint()
      ..color = _Noir.vermelho.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    for (var volta = 0; volta < 2; volta++) {
      final rect = Rect.fromLTWH(
        4 + volta * 3,
        6 - volta * 2,
        size.width - 8 - volta * 5,
        size.height - 12 + volta * 3,
      );
      canvas.drawArc(rect, -0.4 + volta * 0.25, math.pi * 1.86, false, caneta);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Cenário: sala escura com abajur / quadro de cortiça
// ---------------------------------------------------------------------------

class _FundoNoir extends StatelessWidget {
  const _FundoNoir({required this.child, this.cortica = false});

  final Widget child;

  /// Quadro de cortiça com fios vermelhos (votação e revelação).
  final bool cortica;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: cortica
                  ? const [_Noir.corticaClara, _Noir.cortica, Color(0xFF2E1E12)]
                  : const [_Noir.fundoClaro, _Noir.fundo, Color(0xFF060403)],
            ),
          ),
        ),
        // Cone de luz do abajur, vindo do alto.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -1.25),
              radius: 1.15,
              colors: [
                Color(0x55F2C66D),
                Color(0x1AD9A441),
                Colors.transparent,
              ],
              stops: [0, 0.45, 1],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _CenarioPainter(cortica: cortica)),
          ),
        ),
        // Vinheta: os cantos somem no escuro.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 1.25,
              colors: [Colors.transparent, Color(0x8C000000)],
              stops: [0.62, 1],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _CenarioPainter extends CustomPainter {
  const _CenarioPainter({required this.cortica});

  final bool cortica;

  double _pseudo(int i, double salto) {
    final v = math.sin(i * 12.9898 + salto) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (cortica) {
      // Grão da cortiça.
      for (var i = 0; i < 420; i++) {
        final x = _pseudo(i, 1) * size.width;
        final y = _pseudo(i, 7) * size.height;
        canvas.drawCircle(
          Offset(x, y),
          0.8 + _pseudo(i, 13) * 2.2,
          Paint()
            ..color = (i.isEven ? Colors.black : _Noir.luz).withValues(
              alpha: 0.05 + _pseudo(i, 21) * 0.07,
            ),
        );
      }
      // Fios vermelhos ligando alfinetes pelo quadro (atrás das fotos).
      final pontos = [
        Offset(size.width * 0.08, size.height * 0.16),
        Offset(size.width * 0.38, size.height * 0.08),
        Offset(size.width * 0.72, size.height * 0.2),
        Offset(size.width * 0.94, size.height * 0.1),
        Offset(size.width * 0.55, size.height * 0.52),
        Offset(size.width * 0.16, size.height * 0.66),
        Offset(size.width * 0.88, size.height * 0.72),
        Offset(size.width * 0.42, size.height * 0.92),
      ];
      final fio = Paint()
        ..color = _Noir.vermelho.withValues(alpha: 0.5)
        ..strokeWidth = 1.6;
      for (var i = 0; i < pontos.length - 1; i++) {
        canvas.drawLine(pontos[i], pontos[i + 1], fio);
      }
      canvas.drawLine(pontos[1], pontos[4], fio);
      canvas.drawLine(pontos[2], pontos[6], fio);
      for (final p in pontos) {
        canvas.drawCircle(p, 4.5, Paint()..color = _Noir.vermelhoEscuro);
        canvas.drawCircle(
          p.translate(-1.2, -1.2),
          1.6,
          Paint()..color = _Noir.luz.withValues(alpha: 0.8),
        );
      }
    } else {
      // Sombras de persiana atravessando a parede.
      final sombra = Paint()..color = Colors.black.withValues(alpha: 0.22);
      for (var i = -2; i < 9; i++) {
        final y = i * size.height / 7.5;
        final faixa = Path()
          ..moveTo(size.width * 0.34, y)
          ..lineTo(size.width, y - size.height * 0.1)
          ..lineTo(size.width, y - size.height * 0.1 + 15)
          ..lineTo(size.width * 0.34, y + 15)
          ..close();
        canvas.drawPath(faixa, sombra);
      }
      // Impressão digital gigante, quase apagada, no canto.
      final digital = Paint()
        ..color = _Noir.dourado.withValues(alpha: 0.07)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5;
      final centro = Offset(size.width * 0.92, size.height * 0.94);
      for (var i = 0; i < 5; i++) {
        final r = 26.0 + i * 24;
        canvas.drawArc(
          Rect.fromCenter(center: centro, width: r * 1.6, height: r * 2),
          math.pi * 0.8,
          math.pi * 1.5,
          false,
          digital,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CenarioPainter old) => old.cortica != cortica;
}

/// Fita de interdição listrada (dourado/preto), com texto opcional.
class _FitaInterdicao extends StatelessWidget {
  const _FitaInterdicao({this.altura = 16, this.texto});

  final double altura;
  final String? texto;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: altura,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _FitaPainter()),
          if (texto != null)
            Center(
              child: Text(
                texto!,
                maxLines: 1,
                style: _maquina(
                  altura * 0.52,
                  cor: _Noir.fundo,
                  espacamento: 3,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FitaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _Noir.dourado);
    final preto = Paint()..color = const Color(0xFF17110A);
    const largura = 26.0;
    for (var x = -size.height; x < size.width + largura; x += largura * 2) {
      final faixa = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + size.height, 0)
        ..lineTo(x + size.height + largura, 0)
        ..lineTo(x + largura, size.height)
        ..close();
      canvas.drawPath(faixa, preto);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Peças do dossiê: carimbo, ficha de papel, botão, rótulo de arquivo
// ---------------------------------------------------------------------------

/// Carimbo de borracha: moldura dupla, datilografado, levemente torto.
class _Carimbo extends StatelessWidget {
  const _Carimbo(
    this.texto, {
    this.cor = _Noir.vermelho,
    this.angulo = -0.06,
    this.tamanho = 13,
  });

  final String texto;
  final Color cor;
  final double angulo;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angulo,
      child: Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          border: Border.all(color: cor.withValues(alpha: 0.9), width: 2.2),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: tamanho * 0.55,
            vertical: tamanho * 0.22,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: cor.withValues(alpha: 0.75), width: 1),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Text(
            texto,
            maxLines: 1,
            style: _maquina(tamanho, cor: cor, espacamento: 2),
          ),
        ),
      ),
    );
  }
}

/// Ficha do dossiê: papel envelhecido, margem vermelha, linhas de
/// pauta discretas, clipe prendendo no topo e sombra dura preta.
class _Ficha extends StatelessWidget {
  const _Ficha({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 18, 16),
    this.rotacao = 0,
  });

  final Widget child;
  final EdgeInsets padding;
  final double rotacao;

  @override
  Widget build(BuildContext context) {
    final ficha = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: padding,
          decoration: BoxDecoration(
            color: _Noir.papel,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: const Color(0xFF8A7550), width: 1),
            boxShadow: const [
              BoxShadow(
                color: Color(0xB3000000),
                offset: Offset(5, 6),
                blurRadius: 2,
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                left: -6,
                top: -8,
                bottom: -8,
                child: Container(
                  width: 1.6,
                  color: _Noir.vermelho.withValues(alpha: 0.45),
                ),
              ),
              child,
            ],
          ),
        ),
        const Positioned(top: -13, right: 22, child: _Clipe(tamanho: 32)),
      ],
    );
    if (rotacao == 0) return ficha;
    return Transform.rotate(angle: rotacao, child: ficha);
  }
}

enum _BotaoTipo { vermelho, dourado, papel, escuro }

/// Botão do caso: retângulo seco de carimbo, datilografado em caixa
/// alta, sombra dura. Nada de pílula arredondada genérica.
class _BotaoNoir extends StatelessWidget {
  const _BotaoNoir({
    required this.label,
    required this.onPressed,
    this.tipo = _BotaoTipo.vermelho,
    this.icone,
    this.compacto = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final _BotaoTipo tipo;
  final _Icone? icone;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPressed != null;
    final (fundo, texto, borda) = switch (tipo) {
      _BotaoTipo.vermelho => (
        _Noir.vermelhoEscuro,
        _Noir.claro,
        _Noir.vermelho,
      ),
      _BotaoTipo.dourado => (_Noir.dourado, _Noir.tinta, _Noir.luz),
      _BotaoTipo.papel => (_Noir.papel, _Noir.tinta, _Noir.papelSombra),
      _BotaoTipo.escuro => (
        const Color(0xFF241A10),
        _Noir.claro,
        _Noir.dourado.withValues(alpha: 0.65),
      ),
    };
    return GestureDetector(
      onTap: habilitado
          ? () {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
              onPressed!();
            }
          : null,
      child: Opacity(
        opacity: habilitado ? 1 : 0.42,
        child: Container(
          height: compacto ? 46 : 56,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: fundo,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: borda, width: 1.8),
            boxShadow: const [
              BoxShadow(color: Color(0xCC000000), offset: Offset(4, 4)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icone != null) ...[
                _IconeNoir(icone!, tamanho: compacto ? 18 : 21, cor: texto),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _maquina(
                    compacto ? 12.5 : 13.5,
                    cor: texto,
                    espacamento: 0.9,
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

/// Rótulo de arquivo: "CASO Nº 3/5 — PISTAS" com fio dourado.
class _RotuloCaso extends StatelessWidget {
  const _RotuloCaso(this.texto, {this.direita});

  final String texto;
  final String? direita;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 7, height: 7, color: _Noir.vermelho),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            texto.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _maquina(11, cor: _Noir.dourado, espacamento: 0.9),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            height: 1,
            color: _Noir.dourado.withValues(alpha: 0.35),
          ),
        ),
        if (direita != null) ...[
          const SizedBox(width: 10),
          Text(
            direita!.toUpperCase(),
            style: _maquina(11, cor: _Noir.apagado, espacamento: 0.9),
          ),
        ],
      ],
    );
  }
}

/// Campo de depoimento: escrever sobre o papel, datilografado.
class _CampoNoir extends StatelessWidget {
  const _CampoNoir({
    required this.controller,
    required this.rotulo,
    required this.icone,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String rotulo;
  final _Icone icone;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _Noir.papelClaro,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: _Noir.papelSombra, width: 1.2),
        boxShadow: const [
          BoxShadow(color: Color(0x99000000), offset: Offset(4, 4)),
        ],
      ),
      child: TextField(
        controller: controller,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.done,
        style: _maquina(15.5, cor: _Noir.tinta, espacamento: 0.4),
        cursorColor: _Noir.vermelho,
        decoration: InputDecoration(
          labelText: rotulo,
          labelStyle: _maquina(12.5, cor: _Noir.tintaSuave, espacamento: 1),
          floatingLabelStyle: _maquina(
            11.5,
            cor: _Noir.vermelhoEscuro,
            espacamento: 1.2,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(13),
            child: _IconeNoir(icone, tamanho: 22, cor: _Noir.tintaSuave),
          ),
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: _Noir.vermelho, width: 2.4),
          ),
          contentPadding: const EdgeInsets.fromLTRB(4, 14, 14, 12),
        ),
      ),
    );
  }
}

/// Cronômetro como fio vermelho queimando até a dinamite do tempo.
class _CronometroNoir extends StatelessWidget {
  const _CronometroNoir({required this.segundos, required this.total});

  final int segundos;
  final int total;

  @override
  Widget build(BuildContext context) {
    final fracao = total <= 0 ? 0.0 : (segundos / total).clamp(0.0, 1.0);
    final urgente = segundos <= 10;
    return Row(
      children: [
        _IconeNoir(
          _Icone.lupa,
          tamanho: 18,
          cor: urgente ? _Noir.vermelho : _Noir.dourado,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Container(
            height: 9,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              border: Border.all(color: _Noir.dourado.withValues(alpha: 0.4)),
              borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fracao,
              child: Container(color: urgente ? _Noir.vermelho : _Noir.dourado),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '${segundos.toString().padLeft(2, '0')}s',
          style: _maquina(15, cor: urgente ? _Noir.vermelho : _Noir.claro),
        ),
      ],
    );
  }
}

/// Foto polaroid do jogador: papel creme, retrato sobre fundo sépia,
/// nome datilografado embaixo; confirmado ganha carimbo de visto.
class _FotoJogador extends StatelessWidget {
  const _FotoJogador({
    required this.jogador,
    this.tamanho = 40,
    this.mostrarNome = true,
    this.confirmado = false,
    this.apagado = false,
    this.rotacao = 0,
  });

  final Map<String, Object?> jogador;
  final double tamanho;
  final bool mostrarNome;
  final bool confirmado;
  final bool apagado;
  final double rotacao;

  @override
  Widget build(BuildContext context) {
    final foto = Opacity(
      opacity: apagado ? 0.4 : 1,
      child: Container(
        padding: EdgeInsets.fromLTRB(3, 3, 3, mostrarNome ? 3 : 3),
        decoration: BoxDecoration(
          color: _Noir.papelClaro,
          borderRadius: BorderRadius.circular(2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x99000000),
              offset: Offset(3, 3),
              blurRadius: 1,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: tamanho,
                  height: tamanho,
                  color: const Color(0xFF3A2B1A),
                  alignment: Alignment.center,
                  child: PlayerAvatar(
                    avatarId: pvAvatarId(jogador),
                    corId: pvCorId(jogador),
                    estilo: pvEstilo(jogador),
                    size: tamanho * 0.94,
                  ),
                ),
                if (confirmado)
                  Positioned(
                    right: -7,
                    bottom: -7,
                    child: Transform.rotate(
                      angle: -0.18,
                      child: Container(
                        width: tamanho * 0.46,
                        height: tamanho * 0.46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _Noir.vermelho, width: 2),
                          color: _Noir.papelClaro.withValues(alpha: 0.88),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: tamanho * 0.34,
                          color: _Noir.vermelho,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (mostrarNome) ...[
              const SizedBox(height: 3),
              SizedBox(
                width: tamanho + 14,
                child: Text(
                  pvStr(jogador['nome']),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: _maquina(10, cor: _Noir.tinta, espacamento: 0.2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (rotacao == 0) return foto;
    return Transform.rotate(angle: rotacao, child: foto);
  }
}

/// Barra de confirmação do caso: as fotos de quem já assinou o
/// relatório + botão. Só passa quando todo mundo confirmar.
/// [compacto] é a fileira única das telas deitadas (sem rolagem).
class _ConfirmBarNoir extends StatelessWidget {
  const _ConfirmBarNoir({
    required this.jogadores,
    required this.confirmados,
    required this.euConfirmei,
    required this.onConfirmar,
    required this.rotulo,
    this.compacto = false,
  });

  final List<Map<String, Object?>> jogadores;
  final List<String> confirmados;
  final bool euConfirmei;
  final VoidCallback onConfirmar;
  final String rotulo;
  final bool compacto;

  int get _faltam => jogadores
      .where(
        (j) => j['conectado'] != false && !confirmados.contains(pvStr(j['id'])),
      )
      .length;

  String get _espera => _faltam == 0
      ? 'Todo mundo assinou!'
      : 'Esperando ${_faltam == 1 ? 'mais 1 assinatura' : 'mais $_faltam assinaturas'}…';

  @override
  Widget build(BuildContext context) {
    if (compacto) {
      return Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (var i = 0; i < jogadores.length; i++)
                  _FotoJogador(
                    jogador: jogadores[i],
                    tamanho: 27,
                    mostrarNome: false,
                    confirmado: confirmados.contains(pvStr(jogadores[i]['id'])),
                    apagado: jogadores[i]['conectado'] == false,
                    rotacao: i.isEven ? -0.03 : 0.03,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 232,
            child: euConfirmei
                ? Text(
                    _espera,
                    textAlign: TextAlign.center,
                    style: _maquina(12, cor: _Noir.apagado, espacamento: 0.6),
                  )
                : _BotaoNoir(
                    label: rotulo,
                    icone: _Icone.documento,
                    compacto: true,
                    onPressed: onConfirmar,
                  ),
          ),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 9,
          runSpacing: 8,
          children: [
            for (var i = 0; i < jogadores.length; i++)
              _FotoJogador(
                jogador: jogadores[i],
                tamanho: 38,
                confirmado: confirmados.contains(pvStr(jogadores[i]['id'])),
                apagado: jogadores[i]['conectado'] == false,
                rotacao: i.isEven ? -0.035 : 0.035,
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (euConfirmei)
          Text(
            _espera,
            textAlign: TextAlign.center,
            style: _maquina(13, cor: _Noir.apagado, espacamento: 0.8),
          )
        else
          _BotaoNoir(
            label: rotulo,
            icone: _Icone.documento,
            onPressed: onConfirmar,
          ),
      ],
    );
  }
}

/// Relatório de pontos datilografado sobre papel (placar e pódio).
class _PlacarNoir extends StatelessWidget {
  const _PlacarNoir({
    required this.placar,
    this.meuId = '',
    this.mostrarRodada = true,
    this.compacto = false,
  });

  final List<Map<String, Object?>> placar;
  final String meuId;
  final bool mostrarRodada;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < placar.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: compacto ? 4 : 8),
            child: _linha(i),
          ),
      ],
    );
  }

  Widget _linha(int i) {
    final jogador = placar[i];
    final souEu = pvStr(jogador['id']) == meuId;
    final primeiro = pvInt(jogador['posicao'], i + 1) == 1;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compacto ? 10 : 13,
        vertical: compacto ? 3 : 8,
      ),
      decoration: BoxDecoration(
        color: souEu ? _Noir.papelClaro : _Noir.papel.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: const Color(0xFF8A7550), width: 0.8),
        boxShadow: const [
          BoxShadow(color: Color(0x80000000), offset: Offset(3, 3)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: souEu ? 5 : 2,
            height: compacto ? 24 : 36,
            color: souEu ? _Noir.vermelho : _Noir.papelSombra,
          ),
          const SizedBox(width: 9),
          SizedBox(
            width: compacto ? 34 : 40,
            child: Text(
              '${pvInt(jogador['posicao'], i + 1)}º',
              style: _maquina(
                compacto ? 14 : 16,
                cor: primeiro ? _Noir.vermelhoEscuro : _Noir.tintaSuave,
              ),
            ),
          ),
          PlayerAvatar(
            avatarId: pvAvatarId(jogador),
            corId: pvCorId(jogador),
            estilo: pvEstilo(jogador),
            size: compacto ? 24 : 36,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              pvStr(jogador['nome']),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _maquina(
                compacto ? 13.5 : 15,
                cor: _Noir.tinta,
                espacamento: 0.2,
              ),
            ),
          ),
          if (primeiro)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _IconeNoir(
                _Icone.distintivo,
                tamanho: compacto ? 18 : 22,
                cor: _Noir.dourado,
              ),
            ),
          if (mostrarRodada && pvInt(jogador['pontosRodada']) != 0)
            Padding(
              padding: const EdgeInsets.only(right: 9),
              child: Text(
                '+${pvInt(jogador['pontosRodada'])}',
                style: _maquina(
                  compacto ? 12.5 : 13.5,
                  cor: _Noir.vermelhoEscuro,
                ),
              ),
            ),
          Text(
            '${pvInt(jogador['pontos'])} pts',
            style: _maquina(compacto ? 13.5 : 15.5, cor: _Noir.tinta),
          ),
        ],
      ),
    );
  }
}

/// Pílula discreta pedindo para girar o celular (visual do caso).
class _AvisoGirarNoir extends StatelessWidget {
  const _AvisoGirarNoir({required this.querDeitada});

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
          duration: const Duration(milliseconds: 260),
          opacity: visivel ? 1 : 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: _Noir.fundo,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: _Noir.dourado, width: 1.6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    querDeitada
                        ? Icons.stay_current_landscape_rounded
                        : Icons.stay_current_portrait_rounded,
                    size: 18,
                    color: _Noir.dourado,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    querDeitada
                        ? 'VIRE O CELULAR DEITADO'
                        : 'VIRE O CELULAR EM PÉ',
                    style: _maquina(12, cor: _Noir.claro, espacamento: 1.2),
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

// ---------------------------------------------------------------------------
// Configuração do anfitrião: abrir o dossiê por etapas
// ---------------------------------------------------------------------------

class ImpostorSetupScreen extends StatefulWidget {
  const ImpostorSetupScreen({super.key, this.modoInicial});

  /// Modo já decidido na home (ex.: "Jogar sozinho"): cai direto na
  /// configuração dele. Sem ele, a primeira decisão é o modo.
  final ModoDeJogo? modoInicial;

  @override
  State<ImpostorSetupScreen> createState() => _ImpostorSetupScreenState();
}

class _ImpostorSetupScreenState extends State<ImpostorSetupScreen> {
  static const _etapas = ['Partida', 'Categorias', 'Palavras', 'Resumo'];

  /// Primeiro decide como jogar, depois configura (2026-12-19).
  /// `null` = ainda não escolheu: a tela de escolha aparece.
  late ModoDeJogo? _modoDeJogo = widget.modoInicial;

  /// Voltou para trocar de modo: a escolha reaparece com o modo
  /// anterior marcado e a configuração (e a etapa) preservadas.
  bool _mostrarEscolhaModo = false;

  int _etapa = 0;
  int _rodadas = 5;
  int _tempoPista = 45;
  bool _dicaCategoria = true;
  bool _duasVoltas = false;
  bool _doisImpostores = false;
  bool _ultimaDobro = true;
  final Set<String> _categorias = {for (final c in impostorCategorias) c.id};
  List<ImpostorPalavraTurma> _palavrasTurma = const [];
  PlayerProfile _perfil = const PlayerProfile();
  final _palavraController = TextEditingController();
  final _categoriaController = TextEditingController();
  String? _avisoPalavra;

  ImpostorConfig get _config => ImpostorConfig(
    rodadas: _rodadas,
    categoriasIds: [
      for (final c in impostorCategorias)
        if (_categorias.contains(c.id)) c.id,
    ],
    dicaCategoria: _dicaCategoria,
    tempoPista: _tempoPista,
    duasVoltas: _duasVoltas,
    doisImpostores: _doisImpostores,
    ultimaDobro: _ultimaDobro,
    palavrasTurma: _palavrasTurma,
  );

  @override
  void initState() {
    super.initState();
    _carregar();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ServicoDeSom.instancia.tocarMomento(
        MomentoSonoro.escrita,
        jogo: impostorGameId,
      );
    });
  }

  Future<void> _carregar() async {
    final perfil = await carregarPerfilLocal();
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chavePalavrasTurma);
    var palavras = const <ImpostorPalavraTurma>[];
    if (bruto != null) {
      try {
        final lista = jsonDecode(bruto);
        if (lista is List) {
          palavras = [
            for (final item in lista) ?ImpostorPalavraTurma.fromJson(item),
          ];
        }
      } catch (_) {
        palavras = const [];
      }
    }
    if (!mounted) return;
    setState(() {
      _perfil = perfil;
      _palavrasTurma = palavras;
    });
  }

  Future<void> _guardarPalavras() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chavePalavrasTurma,
      jsonEncode([for (final p in _palavrasTurma) p.toJson()]),
    );
  }

  @override
  void dispose() {
    _palavraController.dispose();
    _categoriaController.dispose();
    super.dispose();
  }

  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    if (mounted) {
      ServicoDeSom.instancia.tocarMomento(
        MomentoSonoro.escrita,
        jogo: impostorGameId,
      );
    }
  }

  void _escolherModo(ModoDeJogo modo) {
    // Entrar numa sala não configura nada: vai direto ao QR code.
    if (modo == ModoDeJogo.entrar) {
      _abrir(const JoinRoomScreen());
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

  void _adicionarPalavra() {
    final palavra = _palavraController.text.trim();
    final categoria = _categoriaController.text.trim();
    if (palavra.isEmpty) {
      setState(() => _avisoPalavra = 'Escreva a palavra secreta da turma.');
      return;
    }
    if (palavra.length > 30) {
      setState(() => _avisoPalavra = 'Palavra muito longa (máx. 30 letras).');
      return;
    }
    ServicoDeSom.instancia.efeito(EfeitoSonoro.acerto, volumeRelativo: 0.7);
    setState(() {
      _avisoPalavra = null;
      _palavrasTurma = [
        ..._palavrasTurma,
        ImpostorPalavraTurma(
          palavra: palavra,
          categoria: categoria.isEmpty ? 'Da turma' : categoria,
        ),
      ];
      _palavraController.clear();
      _categoriaController.clear();
    });
    _guardarPalavras();
  }

  bool get _ultima => _etapa >= _etapas.length - 1;

  @override
  Widget build(BuildContext context) {
    if (_modoDeJogo == null || _mostrarEscolhaModo) {
      final identidade = impostorGuide.identidade;
      return EscolhaModoDeJogo(
        nomeJogo: impostorGuide.title,
        subtituloJogo: impostorGuide.subtitle,
        capa: 'assets/images/impostor/capa.webp',
        fundo: identidade.fundo,
        fundoClaro: identidade.fundoClaro,
        destaque: identidade.destaque,
        destaqueSecundario: identidade.destaqueSecundario,
        papel: identidade.papel,
        tinta: identidade.tinta,
        onEscolher: _escolherModo,
        onComoJogar: () => _abrirGuiaImpostor(context),
        selecionado: _modoDeJogo,
      );
    }
    return Scaffold(
      backgroundColor: _Noir.fundo,
      body: _FundoNoir(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cabecalhoCapa(),
              _abasArquivo(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: KeyedSubtree(
                    key: ValueKey(_etapa),
                    child: switch (_etapa) {
                      0 => _etapaPartida(),
                      1 => _etapaCategorias(),
                      2 => _etapaPalavras(),
                      _ => _etapaResumo(),
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_categorias.isEmpty) ...[
                      Text(
                        'Ligue pelo menos uma categoria para jogar.',
                        textAlign: TextAlign.center,
                        style: _maquina(
                          12.5,
                          cor: _Noir.vermelho,
                          espacamento: 0.6,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    ..._acoesSetup(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Ações do rodapé da configuração: continuar nas etapas e, no
  /// resumo, só a ação do modo escolhido no começo.
  List<Widget> _acoesSetup() {
    final trocarModo = Center(
      child: TrocarModoButton(
        onPressed: _voltarParaEscolhaModo,
        cor: _Noir.dourado,
      ),
    );
    if (!_ultima) {
      return [
        _BotaoNoir(
          label: 'Continuar',
          icone: _Icone.lupa,
          onPressed: () => setState(() => _etapa++),
        ),
        if (_etapa == 0) ...[const SizedBox(height: 4), trocarModo],
      ];
    }
    return [
      if (_modoDeJogo == ModoDeJogo.solo)
        _BotaoNoir(
          label: 'Jogar sozinho (simulado)',
          tipo: _BotaoTipo.dourado,
          icone: _Icone.mascara,
          onPressed: () => _abrir(
            _ImpostorSoloSetup(
              onComecar: (bots) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ImpostorSoloScreen(
                      config: _config,
                      quantidadeBots: bots,
                      nomeHumano: _perfil.nome,
                      personagemHumano: playerAvatarOptions.indexWhere(
                        (o) => o.id == _perfil.avatarId,
                      ),
                      corHumano: playerColorOptions.indexWhere(
                        (o) => o.id == _perfil.corId,
                      ),
                      estiloHumano: _perfil.estilo.encode(),
                    ),
                  ),
                );
              },
            ),
          ),
        )
      else
        _BotaoNoir(
          label: 'Criar sala e mostrar QR codes',
          icone: _Icone.digital,
          onPressed: _categorias.isEmpty
              ? null
              : () {
                  ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
                  _abrir(
                    HostRoomScreen(adapter: ImpostorAdapter(config: _config)),
                  );
                },
        ),
      const SizedBox(height: 4),
      trocarModo,
    ];
  }

  /// Capa do dossiê: foto do quadro, título datilografado e carimbo.
  Widget _cabecalhoCapa() {
    return SizedBox(
      height: 178,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(_capa, fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x590C0906), Color(0xF20C0906)],
                stops: [0.35, 1],
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 14,
            child: _botaoRedondo(
              icone: Icons.arrow_back_rounded,
              tooltip: 'Voltar',
              // Voltar da configuração é voltar à escolha do modo
              // (de lá, o voltar sai para o catálogo), sem perder
              // o que já foi configurado.
              onPressed: _voltarParaEscolhaModo,
            ),
          ),
          Positioned(
            top: 10,
            right: 14,
            child: Row(
              children: [
                const BotaoDeSom(tamanho: 38),
                const SizedBox(width: 8),
                _botaoRedondo(
                  icone: Icons.menu_book_rounded,
                  tooltip: 'Como jogar',
                  onPressed: () => _abrirGuiaImpostor(context),
                ),
              ],
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 12,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'ARQUIVO Nº 07 · SUSPEITOS: TODOS',
                        style: _maquina(
                          10.5,
                          cor: _Noir.dourado,
                          espacamento: 1.8,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'FARSANTE',
                        style: _maquina(34, espacamento: 3.5, altura: 1),
                      ),
                    ],
                  ),
                ),
                const _Carimbo('CONFIDENCIAL', angulo: -0.09, tamanho: 11.5),
              ],
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _FitaInterdicao(altura: 7),
          ),
        ],
      ),
    );
  }

  Widget _botaoRedondo({
    required IconData icone,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.black.withValues(alpha: 0.55),
      shape: CircleBorder(
        side: BorderSide(color: _Noir.dourado.withValues(alpha: 0.6)),
      ),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icone, color: _Noir.claro),
        onPressed: onPressed,
      ),
    );
  }

  /// Etapas como abas da pasta de arquivo.
  Widget _abasArquivo() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < _etapas.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                  setState(() => _etapa = i);
                },
                child: Container(
                  padding: const EdgeInsets.fromLTRB(6, 8, 6, 7),
                  decoration: BoxDecoration(
                    color: i == _etapa
                        ? _Noir.papel
                        : _Noir.fundoClaro.withValues(alpha: 0.85),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                    border: Border.all(
                      color: i == _etapa
                          ? _Noir.papelSombra
                          : _Noir.corticaClara,
                    ),
                  ),
                  child: Text(
                    _etapas[i].toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: _maquina(
                      10.5,
                      cor: i == _etapa ? _Noir.tinta : _Noir.apagado,
                      espacamento: 0.8,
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

  Widget _tituloEtapa(String titulo, String texto) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(titulo.toUpperCase(), style: _maquina(23, espacamento: 1)),
        const SizedBox(height: 8),
        Text(texto, style: _leitura(14.5)),
      ],
    );
  }

  Widget _rotuloSecao(String texto) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      texto.toUpperCase(),
      style: _maquina(14, cor: _Noir.dourado, espacamento: 1.6),
    ),
  );

  Widget _etapaPartida() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloEtapa(
          'Como vai ser a caçada?',
          'Todo mundo vê a palavra secreta, menos o impostor. '
              'Pistas de uma palavra, discussão e votação para desmascarar.',
        ),
        const SizedBox(height: 22),
        _rotuloSecao('Rodadas'),
        _EscolhaNoir(
          opcoes: const [
            ('3', '3 rodadas'),
            ('5', '5 rodadas'),
            ('7', '7 rodadas'),
          ],
          selecionada: '$_rodadas',
          onEscolher: (id) => setState(() => _rodadas = int.parse(id)),
        ),
        const SizedBox(height: 22),
        _rotuloSecao('Tempo para dar a pista'),
        _EscolhaNoir(
          opcoes: const [('30', '30s'), ('45', '45s'), ('60', '60s')],
          selecionada: '$_tempoPista',
          onEscolher: (id) => setState(() => _tempoPista = int.parse(id)),
        ),
        const SizedBox(height: 22),
        _InterruptorNoir(
          titulo: 'Dica de categoria',
          descricao:
              'O impostor vê a categoria (mas não a palavra). '
              'Desligado, ele joga totalmente no escuro.',
          ligado: _dicaCategoria,
          onMudar: (v) => setState(() => _dicaCategoria = v),
        ),
        const SizedBox(height: 12),
        _InterruptorNoir(
          titulo: 'Duas voltas de pistas',
          descricao:
              'Cada um dá duas pistas por rodada. '
              'Recomendado com 4 ou 5 jogadores.',
          ligado: _duasVoltas,
          onMudar: (v) => setState(() => _duasVoltas = v),
        ),
        const SizedBox(height: 12),
        _InterruptorNoir(
          titulo: 'Dois impostores',
          descricao: 'Só vale com 7 ou mais jogadores na sala.',
          ligado: _doisImpostores,
          onMudar: (v) => setState(() => _doisImpostores = v),
        ),
        const SizedBox(height: 12),
        _InterruptorNoir(
          titulo: 'Última rodada em dobro',
          descricao: 'Pontos dobrados na rodada final: virada garantida.',
          ligado: _ultimaDobro,
          onMudar: (v) => setState(() => _ultimaDobro = v),
        ),
      ],
    );
  }

  Widget _etapaCategorias() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloEtapa(
          'Categorias da palavra',
          '${_categorias.length} de ${impostorCategorias.length} ligadas. '
              'A palavra secreta sai das categorias ligadas.',
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < impostorCategorias.length; i++)
              _etiquetaCategoria(
                impostorCategorias[i].nome,
                _categorias.contains(impostorCategorias[i].id),
                i,
                () => setState(() {
                  final id = impostorCategorias[i].id;
                  if (!_categorias.remove(id)) _categorias.add(id);
                }),
              ),
          ],
        ),
      ],
    );
  }

  /// Etiqueta de arquivo: ligada é papel carimbado; desligada, escura
  /// e riscada como prova descartada.
  Widget _etiquetaCategoria(
    String nome,
    bool ligada,
    int indice,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
        onTap();
      },
      child: Transform.rotate(
        angle: indice.isEven ? -0.012 : 0.012,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
          decoration: BoxDecoration(
            color: ligada ? _Noir.papel : const Color(0xFF241A10),
            borderRadius: BorderRadius.circular(2),
            border: Border.all(
              color: ligada ? _Noir.papelSombra : _Noir.corticaClara,
            ),
            boxShadow: ligada
                ? const [
                    BoxShadow(color: Color(0x99000000), offset: Offset(3, 3)),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ligada ? _Noir.vermelho : Colors.transparent,
                  border: Border.all(
                    color: ligada ? _Noir.vermelhoEscuro : _Noir.apagado,
                    width: 1.6,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                nome,
                style:
                    _maquina(
                      13.5,
                      cor: ligada ? _Noir.tinta : _Noir.apagado,
                      espacamento: 0.3,
                    ).copyWith(
                      decoration: ligada ? null : TextDecoration.lineThrough,
                      decorationColor: _Noir.vermelho,
                      decorationThickness: 2,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _etapaPalavras() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloEtapa(
          'Palavras da turma',
          'Adicione palavras secretas de vocês (a piada interna, o '
              'apelido, o lugar do rolê). Elas ficam guardadas neste '
              'aparelho e entram no sorteio junto com o banco.',
        ),
        const SizedBox(height: 18),
        _CampoNoir(
          controller: _palavraController,
          rotulo: 'Palavra secreta',
          icone: _Icone.chave,
        ),
        const SizedBox(height: 10),
        _CampoNoir(
          controller: _categoriaController,
          rotulo: 'Categoria (ex.: Da turma)',
          icone: _Icone.documento,
        ),
        if (_avisoPalavra != null) ...[
          const SizedBox(height: 10),
          Text(
            _avisoPalavra!,
            style: _maquina(12.5, cor: _Noir.vermelho, espacamento: 0.4),
          ),
        ],
        const SizedBox(height: 14),
        _BotaoNoir(
          label: 'Adicionar palavra',
          tipo: _BotaoTipo.dourado,
          icone: _Icone.documento,
          onPressed: _adicionarPalavra,
        ),
        const SizedBox(height: 22),
        if (_palavrasTurma.isEmpty)
          Text(
            'Nenhuma palavra da turma ainda — o banco do jogo já tem '
            '252 palavras em 14 categorias.',
            style: _leitura(13.5),
          )
        else
          for (var i = 0; i < _palavrasTurma.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _Ficha(
                padding: const EdgeInsets.fromLTRB(20, 11, 8, 11),
                rotacao: i.isEven ? -0.006 : 0.006,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_palavrasTurma[i].palavra}  ·  ${_palavrasTurma[i].categoria}',
                        style: _maquina(
                          14.5,
                          cor: _Noir.tinta,
                          espacamento: 0.2,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Apagar',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: _Noir.vermelhoEscuro,
                      ),
                      onPressed: () {
                        setState(() {
                          _palavrasTurma = [..._palavrasTurma]..removeAt(i);
                        });
                        _guardarPalavras();
                      },
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _etapaResumo() {
    final linhas = <(String, String)>[
      ('Rodadas', '$_rodadas${_ultimaDobro ? ' (última em dobro)' : ''}'),
      ('Categorias', '${_categorias.length} ligadas'),
      ('Palavras da turma', '${_palavrasTurma.length} no sorteio'),
      ('Tempo de pista', '${_tempoPista}s por pessoa'),
      ('Voltas de pistas', _duasVoltas ? '2' : '1'),
      ('Impostores', _doisImpostores ? '2 (com 7+ jogadores)' : '1'),
      ('Dica de categoria', _dicaCategoria ? 'ligada' : 'desligada'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloEtapa(
          'Tudo pronto para desmascarar?',
          _modoDeJogo == ModoDeJogo.solo
              ? 'Confira o relatório do caso antes de enfrentar a '
                    'turma simulada.'
              : 'Confira o relatório do caso antes de abrir a sala.',
        ),
        const SizedBox(height: 20),
        _Ficha(
          rotacao: -0.005,
          padding: const EdgeInsets.fromLTRB(22, 18, 20, 14),
          child: Stack(
            children: [
              Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'RELATÓRIO DO CASO',
                      style: _maquina(
                        12,
                        cor: _Noir.tintaSuave,
                        espacamento: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final (rotulo, valor) in linhas)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            rotulo,
                            style: _maquina(
                              13.5,
                              cor: _Noir.tintaSuave,
                              espacamento: 0.2,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              height: 1,
                              color: _Noir.tintaSuave.withValues(alpha: 0.45),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            valor,
                            style: _maquina(
                              13.5,
                              cor: _Noir.tinta,
                              espacamento: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const Positioned(
                right: 0,
                top: 0,
                child: _Carimbo('APROVADO', tamanho: 11, angulo: 0.08),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          _modoDeJogo == ModoDeJogo.solo
              ? 'A turma simulada joga com você: bots dão pistas, '
                    'discutem e votam — e você pode ser o impostor!'
              : 'Na sala, cada um joga no seu celular pelo QR code '
                    '(4 a 12 jogadores).',
          style: _leitura(14),
        ),
      ],
    );
  }
}

/// Escolha única como fichas numeradas do arquivo.
class _EscolhaNoir extends StatelessWidget {
  const _EscolhaNoir({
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
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (id, rotulo) in opcoes)
          GestureDetector(
            onTap: () {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
              onEscolher(id);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
              decoration: BoxDecoration(
                color: id == selecionada
                    ? _Noir.papel
                    : const Color(0xFF241A10),
                borderRadius: BorderRadius.circular(2),
                border: Border.all(
                  color: id == selecionada
                      ? _Noir.vermelho
                      : _Noir.corticaClara,
                  width: id == selecionada ? 2 : 1.2,
                ),
                boxShadow: id == selecionada
                    ? const [
                        BoxShadow(
                          color: Color(0x99000000),
                          offset: Offset(3, 3),
                        ),
                      ]
                    : const [],
              ),
              child: Text(
                rotulo.toUpperCase(),
                style: _maquina(
                  13,
                  cor: id == selecionada ? _Noir.tinta : _Noir.apagado,
                  espacamento: 0.5,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Liga/desliga como carimbo LIGADO/DESLIGADO na ficha da regra.
class _InterruptorNoir extends StatelessWidget {
  const _InterruptorNoir({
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
    return GestureDetector(
      onTap: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
        onMudar(!ligado);
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
        decoration: BoxDecoration(
          color: ligado ? _Noir.papel : const Color(0xFF1D150D),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(
            color: ligado ? _Noir.papelSombra : _Noir.corticaClara,
          ),
          boxShadow: ligado
              ? const [
                  BoxShadow(color: Color(0x80000000), offset: Offset(4, 4)),
                ]
              : const [],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo.toUpperCase(),
                    style: _maquina(
                      13.5,
                      cor: ligado ? _Noir.tinta : _Noir.claro,
                      espacamento: 0.8,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    descricao,
                    style: _leitura(
                      12.5,
                      cor: ligado ? _Noir.tintaSuave : _Noir.apagado,
                      peso: FontWeight.w600,
                      altura: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _Carimbo(
              ligado ? 'LIGADO' : 'DESLIGADO',
              cor: ligado ? _Noir.vermelho : _Noir.apagado,
              tamanho: 10.5,
              angulo: ligado ? -0.07 : 0.05,
            ),
          ],
        ),
      ),
    );
  }
}

/// Solo simulado: quantos suspeitos simulados entram no caso.
class _ImpostorSoloSetup extends StatefulWidget {
  const _ImpostorSoloSetup({required this.onComecar});

  final void Function(int bots) onComecar;

  @override
  State<_ImpostorSoloSetup> createState() => _ImpostorSoloSetupState();
}

class _ImpostorSoloSetupState extends State<_ImpostorSoloSetup> {
  int _bots = 5;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Noir.fundo,
      body: _FundoNoir(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Material(
                      color: Colors.black.withValues(alpha: 0.5),
                      shape: CircleBorder(
                        side: BorderSide(
                          color: _Noir.dourado.withValues(alpha: 0.6),
                        ),
                      ),
                      child: IconButton(
                        tooltip: 'Voltar',
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: _Noir.claro,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'FARSANTE SOZINHO',
                        style: _maquina(19, espacamento: 1.4),
                      ),
                    ),
                    const BotaoDeSom(tamanho: 34),
                  ],
                ),
                const SizedBox(height: 22),
                const _FitaInterdicao(altura: 10),
                const SizedBox(height: 22),
                Text(
                  'A turma simulada entra com você: bots dão pistas, '
                  'acusam, votam e até disfarçam como impostor. '
                  'Você também pode cair como impostor!',
                  style: _leitura(15, altura: 1.45),
                ),
                const SizedBox(height: 26),
                Text(
                  'QUANTOS SUSPEITOS SIMULADOS?',
                  style: _maquina(14, cor: _Noir.dourado, espacamento: 1.4),
                ),
                const SizedBox(height: 14),
                _EscolhaNoir(
                  opcoes: [for (var n = 3; n <= 11; n++) ('$n', '$n bots')],
                  selecionada: '$_bots',
                  onEscolher: (id) => setState(() => _bots = int.parse(id)),
                ),
                const Spacer(),
                _BotaoNoir(
                  label: 'Começar a partida',
                  icone: _Icone.lupa,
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
// Explicação da rodada: abrir o dossiê, uma página por vez (só no toque)
// ---------------------------------------------------------------------------

class _PassoCaso {
  const _PassoCaso({
    required this.icone,
    required this.carimbo,
    required this.titulo,
    required this.texto,
  });

  final _Icone icone;
  final String carimbo;
  final String titulo;
  final String texto;
}

class _ExplicacaoCaso extends StatefulWidget {
  const _ExplicacaoCaso({
    required this.titulo,
    required this.passos,
    required this.rotuloFinal,
    required this.onDone,
  });

  final String titulo;
  final List<_PassoCaso> passos;
  final String rotuloFinal;
  final VoidCallback onDone;

  @override
  State<_ExplicacaoCaso> createState() => _ExplicacaoCasoState();
}

class _ExplicacaoCasoState extends State<_ExplicacaoCaso> {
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
      color: _Noir.fundo,
      child: _FundoNoir(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: _RotuloCaso(widget.titulo)),
                    const SizedBox(width: 12),
                    const BotaoDeSom(tamanho: 32),
                  ],
                ),
                const Spacer(),
                KeyedSubtree(
                  key: ValueKey(_passo),
                  child: _Ficha(
                    rotacao: _passo.isEven ? -0.008 : 0.008,
                    padding: const EdgeInsets.fromLTRB(26, 30, 24, 28),
                    child: Column(
                      children: [
                        // Ícone sob a luz do abajur.
                        Container(
                          width: 104,
                          height: 104,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [Color(0xFF3A2B1A), Color(0xFF1D150D)],
                            ),
                            border: Border.fromBorderSide(
                              BorderSide(color: _Noir.dourado, width: 1.6),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: _IconeNoir(
                            passo.icone,
                            tamanho: 56,
                            cor: _Noir.luz,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _Carimbo(passo.carimbo, tamanho: 12),
                        const SizedBox(height: 16),
                        Text(
                          passo.titulo.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: _maquina(
                            24,
                            cor: _Noir.tinta,
                            espacamento: 0.8,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          passo.texto,
                          textAlign: TextAlign.center,
                          style: _leitura(
                            16,
                            cor: _Noir.tintaSuave,
                            altura: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < widget.passos.length; i++)
                      Container(
                        width: i == _passo ? 26 : 10,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        color: i == _passo
                            ? _Noir.vermelho
                            : _Noir.corticaClara,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'PÁGINA ${_passo + 1} DE ${widget.passos.length} · SEM PRESSA, O RELÓGIO ESTÁ PAUSADO',
                  textAlign: TextAlign.center,
                  style: _maquina(10, cor: _Noir.apagado, espacamento: 1.2),
                ),
                const SizedBox(height: 16),
                _BotaoNoir(
                  label: ultimo ? widget.rotuloFinal : 'Continuar',
                  icone: ultimo ? _Icone.lupa : _Icone.documento,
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
// Tela da partida (sala e solo usam a mesma visão)
// ---------------------------------------------------------------------------

class ImpostorView extends StatefulWidget {
  const ImpostorView({
    super.key,
    required this.view,
    required this.isHost,
    this.topInset = 16,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final bool isHost;
  final double topInset;
  final void Function(Map<String, Object?> action) onAction;

  @override
  State<ImpostorView> createState() => _ImpostorViewState();
}

class _ImpostorViewState extends State<ImpostorView> {
  /// Ranking/missões/moedas do fim da partida: registra uma vez
  /// no pódio (solo e sala) e rearma na revanche (integração 4.4.0).
  final _registradorFim = RegistradorFimDePartida();

  final _pistaController = TextEditingController();
  final _chuteController = TextEditingController();
  String? _votoSelecionado;
  int _explicacaoVistaRodada = 0;
  bool _cenaAberta = false;
  String _faseAnterior = '';

  Map<String, Object?> get view => widget.view;
  String get _fase => pvStr(view['fase']);
  int get _rodada => pvInt(view['rodada']);
  bool get _deitada =>
      _fase == ImpostorFase.revelacao || _fase == ImpostorFase.placar;
  bool get _cortica =>
      _fase == ImpostorFase.votacao || _fase == ImpostorFase.revelacao;
  bool get _explicacaoAberta =>
      _fase == ImpostorFase.pistas && _explicacaoVistaRodada != _rodada;

  void _acao(String tipo, [Map<String, Object?> dados = const {}]) {
    widget.onAction({'kind': tipo, 'tipo': tipo, ...dados});
  }

  MomentoSonoro _momentoDaFase(String fase) => switch (fase) {
    ImpostorFase.votacao => MomentoSonoro.votacao,
    ImpostorFase.revelacao || ImpostorFase.chute => MomentoSonoro.revelacao,
    ImpostorFase.placar || ImpostorFase.fim => MomentoSonoro.podio,
    _ => MomentoSonoro.escrita,
  };

  void _sincronizar() {
    if (_fase != _faseAnterior) {
      _faseAnterior = _fase;
      partyAplicarOrientacao(_deitada);
      ServicoDeSom.instancia.tocarMomento(
        _momentoDaFase(_fase),
        jogo: impostorGameId,
      );
      if (_fase == ImpostorFase.votacao) _votoSelecionado = null;
      if (_fase == ImpostorFase.chute) _chuteController.clear();
    }
    // Explicação aberta pausa o relógio da rodada para todo mundo.
    if (_explicacaoAberta && !_cenaAberta) {
      _cenaAberta = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _acao('cena_aberta');
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _sincronizar();
  }

  @override
  void didUpdateWidget(ImpostorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sincronizar();
  }

  @override
  void dispose() {
    partyAplicarOrientacao(false);
    _pistaController.dispose();
    _chuteController.dispose();
    super.dispose();
  }

  List<Map<String, Object?>> get _jogadores => pvMapList(view['jogadores']);
  Map<String, Object?> _jogadorPorId(String id) {
    for (final j in _jogadores) {
      if (pvStr(j['id']) == id) return j;
    }
    return const {};
  }

  @override
  Widget build(BuildContext context) {
    _registradorFim.observar(context, jogo: JogoTurmora.farsante, view: view);
    if (_explicacaoAberta) {
      final souImpostor = pvBool(view['souImpostor']);
      final categoria = pvStr(view['categoria']);
      return _ExplicacaoCaso(
        titulo: 'Farsante · Rodada $_rodada de ${pvInt(view['totalRodadas'])}',
        rotuloFinal: souImpostor ? 'Disfarçar!' : 'Dar minha pista!',
        onDone: () {
          setState(() => _explicacaoVistaRodada = _rodada);
          _cenaAberta = false;
          _acao('cena_fechada');
        },
        passos: souImpostor
            ? [
                const _PassoCaso(
                  icone: _Icone.olho,
                  carimbo: 'SUSPEITO Nº 1',
                  titulo: 'Você é o impostor!',
                  texto:
                      'Todo mundo viu a palavra secreta, menos você. '
                      'Ninguém sabe que é você — ainda.',
                ),
                _PassoCaso(
                  icone: _Icone.documento,
                  carimbo: 'PISTA SOLTA',
                  titulo: categoria.isEmpty
                      ? 'Sem dica nenhuma'
                      : 'A categoria é $categoria',
                  texto: categoria.isEmpty
                      ? 'Nem a categoria você sabe. Ouça as pistas dos '
                            'outros e improvise uma que combine.'
                      : 'É só isso que você sabe. Ouça as pistas dos '
                            'outros e improvise uma que combine.',
                ),
                const _PassoCaso(
                  icone: _Icone.mascara,
                  carimbo: 'DISFARCE',
                  titulo: 'Disfarce e sobreviva',
                  texto:
                      'Dê uma pista vaga mas convincente. Se escaparem '
                      'de você na votação, +200 pontos. Se for pego, '
                      'ainda pode chutar a palavra e levar +150.',
                ),
              ]
            : [
                _PassoCaso(
                  icone: _Icone.chave,
                  carimbo: 'CONFIDENCIAL',
                  titulo: 'A palavra é "${pvStr(view['palavraSecreta'])}"',
                  texto:
                      'Categoria: $categoria. Todo mundo viu essa '
                      'palavra — menos o impostor, que está entre vocês.',
                ),
                const _PassoCaso(
                  icone: _Icone.digital,
                  carimbo: 'DEPOIMENTO',
                  titulo: 'Uma pista por vez',
                  texto:
                      'Na sua vez, escreva UMA palavra de pista: '
                      'específica o bastante para provar que sabe, '
                      'vaga o bastante para o impostor não descobrir.',
                ),
                const _PassoCaso(
                  icone: _Icone.lupa,
                  carimbo: 'ACUSAÇÃO',
                  titulo: 'Discuta e vote',
                  texto:
                      'Pista estranha, genérica ou vazia cheira a '
                      'impostor. Votar nele rende +100 pontos.',
                ),
              ],
      );
    }

    return Material(
      color: _Noir.fundo,
      child: _FundoNoir(
        cortica: _cortica,
        child: Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  _deitada ? 18 : 20,
                  widget.topInset,
                  _deitada ? 18 : 20,
                  _deitada ? 10 : 20,
                ),
                child: switch (_fase) {
                  ImpostorFase.discussao => _telaDiscussao(),
                  ImpostorFase.votacao => _telaVotacao(),
                  ImpostorFase.revelacao => _telaRevelacao(),
                  ImpostorFase.chute => _telaChute(),
                  ImpostorFase.placar => _telaPlacar(),
                  ImpostorFase.fim => ConfeteTurmora(child: _telaFim()),
                  _ => _telaPistas(),
                },
              ),
            ),
            _AvisoGirarNoir(querDeitada: _deitada),
          ],
        ),
      ),
    );
  }

  Widget _cabecalho(String titulo) {
    return _RotuloCaso(
      'Caso · Rodada $_rodada/${pvInt(view['totalRodadas'])}'
      '${pvBool(view['ultimaRodadaDobro']) ? ' · vale o dobro' : ''}',
      direita: titulo,
    );
  }

  /// Ficha da palavra secreta — ou o alerta carimbado do impostor.
  Widget _fichaPalavra() {
    final souImpostor = pvBool(view['souImpostor']);
    final categoria = pvStr(view['categoria']);
    if (souImpostor) {
      return Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
        decoration: BoxDecoration(
          color: const Color(0xFF2A0E10),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: _Noir.vermelho, width: 1.8),
          boxShadow: const [
            BoxShadow(color: Color(0xB3000000), offset: Offset(5, 6)),
          ],
        ),
        child: Row(
          children: [
            const _IconeNoir(_Icone.olho, tamanho: 40, cor: _Noir.claro),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'VOCÊ É O IMPOSTOR',
                    style: _maquina(19, espacamento: 1.2),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    categoria.isEmpty
                        ? 'Sem dica de categoria. Disfarce!'
                        : 'Categoria: $categoria · disfarce!',
                    style: _leitura(13.5, cor: _Noir.claro),
                  ),
                ],
              ),
            ),
            const _Carimbo('SUSPEITO', tamanho: 11, angulo: 0.07),
          ],
        ),
      );
    }
    return _Ficha(
      padding: const EdgeInsets.fromLTRB(22, 14, 16, 14),
      child: Row(
        children: [
          const _IconeNoir(
            _Icone.chave,
            tamanho: 38,
            cor: _Noir.vermelhoEscuro,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pvStr(view['palavraSecreta']).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _maquina(24, cor: _Noir.tinta, espacamento: 1.4),
                ),
                const SizedBox(height: 2),
                Text(
                  'Categoria: $categoria · não entregue!',
                  style: _leitura(13, cor: _Noir.tintaSuave),
                ),
              ],
            ),
          ),
          const _Carimbo('SECRETO', tamanho: 11, angulo: -0.08),
        ],
      ),
    );
  }

  /// Depoimento registrado: foto, nome datilografado e a pista
  /// sublinhada de caneta vermelha.
  Widget _linhaPista(Map<String, Object?> pista, int indice) {
    final vazia = pvStr(pista['texto']) == '—';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Transform.rotate(
        angle: indice.isEven ? -0.006 : 0.006,
        child: Container(
          padding: const EdgeInsets.fromLTRB(9, 7, 14, 7),
          decoration: BoxDecoration(
            color: _Noir.papel,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: const Color(0xFF8A7550), width: 0.8),
            boxShadow: const [
              BoxShadow(color: Color(0x80000000), offset: Offset(3, 3)),
            ],
          ),
          child: Row(
            children: [
              Container(width: 4, height: 40, color: _Noir.vermelho),
              const SizedBox(width: 9),
              _FotoJogador(jogador: pista, tamanho: 32, mostrarNome: false),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      pvStr(pista['nome']).toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _maquina(
                        10.5,
                        cor: _Noir.tintaSuave,
                        espacamento: 1,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      vazia
                          ? 'sem pista — silêncio suspeito'
                          : '"${pvStr(pista['texto'])}"',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          _maquina(
                            vazia ? 13 : 17,
                            cor: vazia ? _Noir.vermelhoEscuro : _Noir.tinta,
                            espacamento: 0.3,
                          ).copyWith(
                            decoration: vazia ? null : TextDecoration.underline,
                            decorationColor: _Noir.vermelho.withValues(
                              alpha: 0.65,
                            ),
                            decorationThickness: 2,
                          ),
                    ),
                  ],
                ),
              ),
              _IconeNoir(
                _Icone.digital,
                tamanho: 22,
                cor: _Noir.tintaSuave.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _listaPistas() {
    final pistas = pvMapList(view['pistas']);
    if (pistas.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _IconeNoir(
              _Icone.pegada,
              tamanho: 40,
              cor: _Noir.dourado.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 10),
            Text(
              'As pistas vão aparecer aqui, uma por vez…',
              textAlign: TextAlign.center,
              style: _leitura(14),
            ),
          ],
        ),
      );
    }
    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [
        for (var i = 0; i < pistas.length; i++) _linhaPista(pistas[i], i),
      ],
    );
  }

  Widget _telaPistas() {
    final minhaVez = pvBool(view['minhaVez']);
    final vezDe = _jogadorPorId(pvStr(view['vezDe']));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(
          pvInt(view['totalVoltas']) > 1
              ? 'Pistas · volta ${pvInt(view['volta'])}/2'
              : 'Pistas',
        ),
        const SizedBox(height: 14),
        _fichaPalavra(),
        const SizedBox(height: 16),
        _CronometroNoir(
          segundos: pvInt(view['segundosRestantes']),
          total: pvInt(view['tempoDaFase']),
        ),
        const SizedBox(height: 14),
        Expanded(child: _listaPistas()),
        const SizedBox(height: 10),
        if (minhaVez) ...[
          _CampoNoir(
            controller: _pistaController,
            rotulo: 'Sua pista (uma palavra)',
            icone: _Icone.digital,
            onSubmitted: (_) => _enviarPista(),
          ),
          const SizedBox(height: 10),
          _BotaoNoir(
            label: 'Enviar pista',
            icone: _Icone.documento,
            onPressed: _enviarPista,
          ),
        ] else
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (vezDe.isNotEmpty)
                _FotoJogador(jogador: vezDe, tamanho: 34, mostrarNome: false),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  'DEPOIMENTO DE ${pvStr(vezDe['nome']).toUpperCase()}…',
                  maxLines: 2,
                  style: _maquina(14, espacamento: 0.8),
                ),
              ),
            ],
          ),
      ],
    );
  }

  void _enviarPista() {
    final texto = _pistaController.text.trim();
    if (texto.isEmpty) return;
    ServicoDeSom.instancia.efeito(EfeitoSonoro.envio);
    _acao('pista', {'texto': texto});
    _pistaController.clear();
  }

  Widget _telaDiscussao() {
    final falas = pvMapList(view['falas']);
    final pistas = pvMapList(view['pistas']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho('Discussão'),
        const SizedBox(height: 12),
        Text('QUEM ESTÁ FINGINDO?', style: _maquina(26, espacamento: 0.8)),
        const SizedBox(height: 6),
        Text(
          'Conversem ao vivo: pista vaga, estranha ou vazia é suspeita. '
          'Quando a turma decidir, todo mundo confirma e abre a votação.',
          style: _leitura(14, altura: 1.35),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            children: [
              for (var i = 0; i < pistas.length; i++) _linhaPista(pistas[i], i),
              if (falas.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'DECLARAÇÕES DA TURMA',
                  style: _maquina(11, cor: _Noir.dourado, espacamento: 1.6),
                ),
                const SizedBox(height: 9),
                for (final fala in falas)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FotoJogador(
                          jogador: fala,
                          tamanho: 30,
                          mostrarNome: false,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(13, 9, 13, 9),
                            decoration: BoxDecoration(
                              color: _Noir.papelClaro,
                              borderRadius: BorderRadius.circular(2),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x80000000),
                                  offset: Offset(3, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              '${pvStr(fala['nome'])}: ${pvStr(fala['texto'])}',
                              style: _leitura(
                                13.5,
                                cor: _Noir.tinta,
                                altura: 1.3,
                              ),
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
        const SizedBox(height: 10),
        _ConfirmBarNoir(
          jogadores: _jogadores,
          confirmados: pvStrList(view['confirmados']),
          euConfirmei: pvBool(view['euConfirmei']),
          rotulo: 'Pronto, abrir votação',
          onConfirmar: () => _acao('confirmar'),
        ),
      ],
    );
  }

  /// Votação no quadro de cortiça: apontar a foto do suspeito.
  Widget _telaVotacao() {
    final meuId = pvStr(view['meuId']);
    final jaVotei = pvBool(view['jaVotei']);
    final candidatos = [
      for (final j in _jogadores)
        if (pvStr(j['id']) != meuId) j,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho('Votação'),
        const SizedBox(height: 12),
        Text('QUEM É O IMPOSTOR?', style: _maquina(26, espacamento: 0.8)),
        const SizedBox(height: 6),
        Text(
          jaVotei
              ? 'Acusação registrada! Esperando a turma '
                    '(${pvInt(view['votosRegistrados'])}/${_jogadores.length}).'
              : 'Aponte o suspeito no quadro. Voto enviado não muda!',
          style: _leitura(14, cor: _Noir.claro.withValues(alpha: 0.85)),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
            childAspectRatio: 0.86,
            physics: const BouncingScrollPhysics(),
            children: [
              for (var i = 0; i < candidatos.length; i++)
                _fotoSuspeito(candidatos[i], jaVotei, i),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _BotaoNoir(
          label: jaVotei
              ? 'Voto enviado'
              : (_votoSelecionado == null
                    ? 'Escolha alguém'
                    : 'Votar em ${pvStr(_jogadorPorId(_votoSelecionado!)['nome'])}'),
          icone: _Icone.alvo,
          onPressed: jaVotei || _votoSelecionado == null
              ? null
              : () {
                  ServicoDeSom.instancia.efeito(EfeitoSonoro.voto);
                  _acao('votar', {'alvoId': _votoSelecionado});
                },
        ),
      ],
    );
  }

  /// Polaroid presa no quadro com alfinete; selecionada ganha círculo
  /// de caneta vermelha e carimbo SUSPEITO.
  Widget _fotoSuspeito(
    Map<String, Object?> candidato,
    bool jaVotei,
    int indice,
  ) {
    final id = pvStr(candidato['id']);
    final selecionado = _votoSelecionado == id || pvStr(view['meuVoto']) == id;
    final pista = pvMapList(view['pistas'])
        .where((p) => pvStr(p['autorId']) == id)
        .map((p) => pvStr(p['texto']))
        .join(' · ');
    return GestureDetector(
      onTap: jaVotei
          ? null
          : () {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
              setState(() => _votoSelecionado = id);
            },
      child: Transform.rotate(
        angle: indice.isEven ? -0.022 : 0.022,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
              decoration: BoxDecoration(
                color: _Noir.papelClaro,
                borderRadius: BorderRadius.circular(2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xB3000000),
                    offset: Offset(4, 5),
                    blurRadius: 2,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    color: const Color(0xFF3A2B1A),
                    alignment: Alignment.center,
                    child: PlayerAvatar(
                      avatarId: pvAvatarId(candidato),
                      corId: pvCorId(candidato),
                      estilo: pvEstilo(candidato),
                      size: 49,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    pvStr(candidato['nome']).toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _maquina(12.5, cor: _Noir.tinta, espacamento: 0.4),
                  ),
                  Text(
                    pista.isEmpty ? 'sem pista' : '"$pista"',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _maquina(
                      11,
                      cor: pista.isEmpty
                          ? _Noir.vermelhoEscuro
                          : _Noir.tintaSuave,
                      espacamento: 0.2,
                    ),
                  ),
                ],
              ),
            ),
            // Alfinete vermelho prendendo a foto no quadro.
            Positioned(
              top: -6,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _Noir.vermelho,
                    border: Border.all(color: _Noir.vermelhoEscuro, width: 1.5),
                    boxShadow: const [
                      BoxShadow(color: Color(0x99000000), offset: Offset(2, 2)),
                    ],
                  ),
                  child: Align(
                    alignment: const Alignment(-0.4, -0.4),
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: _Noir.luz,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (selecionado) ...[
              const Positioned.fill(child: IgnorePointer(child: _Rabisco())),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 16,
                child: Center(
                  child: _Carimbo('SUSPEITO', tamanho: 11, angulo: -0.14),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Revelação deitada no quadro de cortiça: veredito carimbado à
  /// esquerda, fotos acusadas com os votantes à direita. Cabe
  /// inteira sem rolagem (até 12 jogadores, 844x390/800x360/915x412).
  Widget _telaRevelacao() {
    final impostores = pvMapList(view['impostores']);
    final votos = pvMapList(view['votos']);
    final escapou = pvBool(view['escapou']);
    final palavra = pvStr(view['palavraSecreta']);
    // Votos agrupados por alvo, mais votado primeiro.
    final porAlvo = <String, List<String>>{};
    for (final voto in votos) {
      porAlvo
          .putIfAbsent(pvStr(voto['paraId']), () => [])
          .add(pvStr(voto['deId']));
    }
    final alvos = porAlvo.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho('Revelação'),
        const SizedBox(height: 8),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 248,
                child: _Ficha(
                  rotacao: -0.008,
                  padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        escapou
                            ? 'O impostor escapou!'
                            : 'Impostor desmascarado!',
                        textAlign: TextAlign.center,
                        style: _maquina(17, cor: _Noir.tinta, espacamento: 0.4),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < impostores.length; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                              ),
                              child: _FotoJogador(
                                jogador: impostores[i],
                                tamanho: 38,
                                rotacao: i.isEven ? -0.04 : 0.04,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _Carimbo(
                        escapou ? 'ESCAPOU' : 'CULPADO',
                        tamanho: 13,
                        angulo: escapou ? 0.07 : -0.09,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        palavra.isEmpty
                            ? 'Ele ainda vai chutar a palavra…'
                            : 'A palavra era "$palavra"',
                        textAlign: TextAlign.center,
                        style: _leitura(13.5, cor: _Noir.tintaSuave),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final colunas = alvos.length <= 4 ? 2 : 3;
                    final linhas = (alvos.length / colunas).ceil().clamp(1, 99);
                    const espaco = 9.0;
                    final larguraCard =
                        (constraints.maxWidth - espaco * (colunas - 1)) /
                        colunas;
                    final alturaCard = math.min(
                      76.0,
                      (constraints.maxHeight - espaco * (linhas - 1)) / linhas,
                    );
                    return Wrap(
                      spacing: espaco,
                      runSpacing: espaco,
                      children: [
                        for (var i = 0; i < alvos.length; i++)
                          SizedBox(
                            width: larguraCard,
                            height: alturaCard,
                            child: _cardVotosRecebidos(
                              alvos[i].key,
                              alvos[i].value,
                              i,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _ConfirmBarNoir(
          jogadores: _jogadores,
          confirmados: pvStrList(view['confirmados']),
          euConfirmei: pvBool(view['euConfirmei']),
          rotulo: escapou ? 'Ver o placar' : 'Hora do chute!',
          compacto: true,
          onConfirmar: () => _acao('confirmar'),
        ),
      ],
    );
  }

  /// Foto acusada no quadro: quem foi apontado e quem apontou.
  Widget _cardVotosRecebidos(String alvoId, List<String> votantes, int indice) {
    final alvo = _jogadorPorId(alvoId);
    final ehImpostor = pvMapList(view['impostores'])
        .any((i) => pvStr(i['id']) == alvoId);
    return Transform.rotate(
      angle: indice.isEven ? -0.01 : 0.01,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(9, 7, 9, 7),
            decoration: BoxDecoration(
              color: ehImpostor ? const Color(0xFF3A1214) : _Noir.papelClaro,
              borderRadius: BorderRadius.circular(2),
              border: Border.all(
                color: ehImpostor ? _Noir.vermelho : _Noir.papelSombra,
                width: ehImpostor ? 2 : 1,
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x99000000), offset: Offset(3, 4)),
              ],
            ),
            child: Row(
              children: [
                PlayerAvatar(
                  avatarId: pvAvatarId(alvo),
                  corId: pvCorId(alvo),
                  estilo: pvEstilo(alvo),
                  size: 34,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${pvStr(alvo['nome'])} · ${votantes.length}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _maquina(
                          12.5,
                          cor: ehImpostor ? _Noir.claro : _Noir.tinta,
                          espacamento: 0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 2,
                        runSpacing: 2,
                        children: [
                          for (final votanteId in votantes)
                            PlayerAvatar(
                              avatarId: pvAvatarId(_jogadorPorId(votanteId)),
                              corId: pvCorId(_jogadorPorId(votanteId)),
                              estilo: pvEstilo(_jogadorPorId(votanteId)),
                              size: 16,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (ehImpostor)
                  const _IconeNoir(
                    _Icone.alvo,
                    tamanho: 20,
                    cor: _Noir.vermelho,
                  ),
              ],
            ),
          ),
          Positioned(
            top: -5,
            left: 10,
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _Noir.vermelho,
                border: Border.all(color: _Noir.vermelhoEscuro, width: 1.2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Chute final: interrogatório sob o abajur.
  Widget _telaChute() {
    final souPego = pvBool(view['souPego']);
    final jaChutei = pvBool(view['jaChutei']);
    final pegos = pvStrList(view['pegos']);
    final nomePego = pegos.isEmpty
        ? ''
        : pvStr(_jogadorPorId(pegos.first)['nome']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho('Chute final'),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          decoration: BoxDecoration(
            color: const Color(0xFF2A0E10),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: _Noir.vermelho, width: 1.8),
            boxShadow: const [
              BoxShadow(color: Color(0xB3000000), offset: Offset(5, 6)),
            ],
          ),
          child: Column(
            children: [
              const _IconeNoir(_Icone.alvo, tamanho: 46, cor: _Noir.luz),
              const SizedBox(height: 12),
              Text(
                souPego
                    ? 'Você foi pego! Qual era a palavra?'
                    : '$nomePego foi pego e vai chutar a palavra…',
                textAlign: TextAlign.center,
                style: _maquina(19, espacamento: 0.4),
              ),
              const SizedBox(height: 7),
              Text(
                souPego
                    ? 'Acertar rende +150 pontos. Pense nas pistas da turma!'
                    : 'Se ele acertar, leva +150. Torça (ou não)…',
                textAlign: TextAlign.center,
                style: _leitura(13.5, cor: _Noir.claro),
              ),
              const SizedBox(height: 12),
              const _Carimbo('ÚLTIMA CHANCE', tamanho: 11, angulo: -0.06),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _CronometroNoir(
          segundos: pvInt(view['segundosRestantes']),
          total: pvInt(view['tempoDaFase']),
        ),
        const SizedBox(height: 14),
        Expanded(child: _listaPistas()),
        const SizedBox(height: 10),
        if (souPego && !jaChutei) ...[
          _CampoNoir(
            controller: _chuteController,
            rotulo: 'Seu chute (a palavra secreta)',
            icone: _Icone.alvo,
            onSubmitted: (_) => _enviarChute(),
          ),
          const SizedBox(height: 10),
          _BotaoNoir(
            label: 'Chutar!',
            tipo: _BotaoTipo.dourado,
            icone: _Icone.alvo,
            onPressed: _enviarChute,
          ),
        ] else
          Text(
            jaChutei ? 'Chute enviado! Segura a emoção…' : 'Esperando o chute…',
            textAlign: TextAlign.center,
            style: _maquina(14, espacamento: 0.8),
          ),
      ],
    );
  }

  void _enviarChute() {
    final texto = _chuteController.text.trim();
    if (texto.isEmpty) return;
    ServicoDeSom.instancia.efeito(EfeitoSonoro.envio);
    _acao('chute', {'texto': texto});
  }

  /// Placar deitado: relatório datilografado em duas colunas, cabe
  /// inteiro sem rolagem.
  Widget _telaPlacar() {
    final placar = pvMapList(view['placar']);
    final metade = (placar.length / 2).ceil();
    final chutes = pvMapList(view['chutes']);
    final palavra = pvStr(view['palavraSecreta']);
    final resumo = [
      if (palavra.isNotEmpty) 'A palavra era "$palavra".',
      for (final chute in chutes)
        pvBool(chute['acertou'])
            ? 'O impostor chutou "${pvStr(chute['texto'])}" e acertou!'
            : 'O impostor chutou "${pvStr(chute['texto'])}" e errou!',
    ].join(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho('Placar da rodada'),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                resumo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _maquina(12.5, cor: _Noir.apagado, espacamento: 0.3),
              ),
            ),
            const SizedBox(width: 12),
            const _Carimbo('REGISTRADO', tamanho: 9.5, angulo: 0.05),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _PlacarNoir(
                  placar: placar.take(metade).toList(),
                  meuId: pvStr(view['meuId']),
                  compacto: true,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _PlacarNoir(
                  placar: placar.skip(metade).toList(),
                  meuId: pvStr(view['meuId']),
                  compacto: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        _ConfirmBarNoir(
          jogadores: _jogadores,
          confirmados: pvStrList(view['confirmados']),
          euConfirmei: pvBool(view['euConfirmei']),
          rotulo: _rodada >= pvInt(view['totalRodadas'])
              ? 'Ver o pódio'
              : 'Próxima rodada',
          compacto: true,
          onConfirmar: () => _acao('confirmar'),
        ),
      ],
    );
  }

  /// Pódio: caso encerrado, foto do melhor detetive e o relatório.
  Widget _telaFim() {
    final placar = pvMapList(view['placar']);
    final vencedor = placar.isEmpty ? const <String, Object?>{} : placar.first;
    final euVenci = pvStr(vencedor['id']) == pvStr(view['meuId']);
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cabecalho('Fim da caçada'),
          const SizedBox(height: 18),
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _FotoJogador(jogador: vencedor, tamanho: 92, rotacao: -0.03),
                const Positioned(
                  right: -46,
                  bottom: 6,
                  child: _Carimbo('CASO ENCERRADO', tamanho: 11, angulo: -0.12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'FIM DA CAÇADA!',
            textAlign: TextAlign.center,
            style: _maquina(30, espacamento: 1.6),
          ),
          const SizedBox(height: 8),
          Text(
            euVenci
                ? 'Você venceu! A turma que se cuide na revanche.'
                : '${pvStr(vencedor['nome'])} venceu com ${pvInt(vencedor['pontos'])} pontos.',
            textAlign: TextAlign.center,
            style: _leitura(15),
          ),
          const SizedBox(height: 14),
          const _FitaInterdicao(
            altura: 20,
            texto: 'NÃO ULTRAPASSE · CASO ENCERRADO · NÃO ULTRAPASSE',
          ),
          const SizedBox(height: 18),
          _PlacarNoir(
            placar: placar,
            meuId: pvStr(view['meuId']),
            mostrarRodada: false,
          ),
          const SizedBox(height: 16),
          if (widget.isHost)
            _BotaoNoir(
              label: 'Revanche!',
              icone: _Icone.lupa,
              onPressed: () => _acao('revanche'),
            )
          else
            Text(
              'Esperando o anfitrião decidir a revanche…',
              textAlign: TextAlign.center,
              style: _maquina(12.5, cor: _Noir.apagado, espacamento: 0.6),
            ),
          const SizedBox(height: 12),
          _BotaoNoir(
            label: 'Voltar ao catálogo',
            tipo: _BotaoTipo.escuro,
            icone: _Icone.documento,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Solo simulado
// ---------------------------------------------------------------------------

class ImpostorSoloScreen extends StatefulWidget {
  const ImpostorSoloScreen({
    super.key,
    required this.config,
    required this.quantidadeBots,
    this.nomeHumano = 'Você',
    this.personagemHumano = 0,
    this.corHumano = 0,
    this.estiloHumano = '',
  });

  final ImpostorConfig config;
  final int quantidadeBots;
  final String nomeHumano;
  final int personagemHumano;
  final int corHumano;
  final String estiloHumano;

  @override
  State<ImpostorSoloScreen> createState() => _ImpostorSoloScreenState();
}

class _ImpostorSoloScreenState extends State<ImpostorSoloScreen> {
  late final ImpostorSoloSession _sessao;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sessao = ImpostorSoloSession(
      config: widget.config,
      nomeHumano: widget.nomeHumano,
      personagemHumano: widget.personagemHumano < 0
          ? 0
          : widget.personagemHumano,
      corHumano: widget.corHumano < 0 ? 0 : widget.corHumano,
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

  void _aoAgir(Map<String, Object?> action) {
    final tipo = action['kind'] as String? ?? '';
    final erro = _sessao.action(tipo, action);
    if (erro != null && mounted) {
      ServicoDeSom.instancia.efeito(EfeitoSonoro.erro);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(erro, style: _maquina(13, cor: _Noir.claro)),
          backgroundColor: _Noir.vermelhoEscuro,
          duration: const Duration(seconds: 2),
        ),
      );
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Noir.fundo,
      body: Stack(
        children: [
          ImpostorView(
            view: _sessao.view,
            isHost: true,
            topInset: 62,
            onAction: _aoAgir,
          ),
          Positioned(
            top: 12,
            left: 14,
            child: SafeArea(
              child: Material(
                color: Colors.black.withValues(alpha: 0.55),
                shape: CircleBorder(
                  side: BorderSide(color: _Noir.dourado.withValues(alpha: 0.6)),
                ),
                child: IconButton(
                  tooltip: 'Sair da partida',
                  icon: const Icon(Icons.close_rounded, color: _Noir.claro),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
