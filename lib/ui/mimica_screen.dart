/// **Mímica** — telas do jogo: configuração do anfitrião por
/// etapas, partida em tela inteira e modo solo simulado.
///
/// Direção visual própria: **palco de teatro clássico**. Cortina
/// de veludo bordô nas bordas com sanefa e franja dourada,
/// tábuas do palco no chão, holofote quente seguindo o ator da
/// vez, marquise de teatro com lâmpadas que piscam em volta do
/// cartaz, máscaras de comédia e tragédia desenhadas em
/// [CustomPaint], cards como ingressos picotados e programas de
/// peça antigos (marfim, moldura dupla dourada, tipografia de
/// cartaz), plateia sentada nas poltronas para confirmar e
/// aplausos na revelação, que abre como cortina. Paleta do
/// espetáculo: bordô, dourado e roxo de bastidor — nada do molde
/// genérico dos outros jogos; do `party_common` só a lógica
/// (leitura da visão e orientação).
///
/// Regras que o visual respeita: tempo só atuando (preparo espera
/// o ator, revelação espera a plateia confirmar), explicação em
/// tela inteira só avança no toque, poucos elementos por tela e
/// telas deitadas (revelação e fim) cabendo inteiras sem rolagem
/// nem corte. Celular em pé para preparar/atuar/palpitar; deitado
/// na revelação e no encerramento.
///
/// Som por momento com `tocarMomento(..., jogo: 'mimica')`
/// (atuação, revelação, pódio) e efeitos de acerto/contagem.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mimica_content.dart';
import '../game/mimica_engine.dart';
import '../game/mimica_solo.dart';
import '../game/stop_solo.dart' show stopCorIndice, stopPersonagemIndice;
import '../multiplayer/mimica_adapter.dart';
import '../services/sound_service.dart';
import 'capa_jogo.dart' show JogoTurmora;
import 'game_guide.dart';
import 'integracao_turmora.dart'
    show RegistradorFimDePartida, carregarPerfilLocal;
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'celebracao.dart';
import 'party_common.dart';
import 'player_avatar.dart';
import 'sound_control.dart';

const String mimicaGameId = 'mimica';

// ---------------------------------------------------------------------------
// Paleta do espetáculo
// ---------------------------------------------------------------------------

/// Bordô do veludo da cortina.
const Color _bordo = Color(0xFF7A0E22);

/// Bordô profundo das sombras das dobras.
const Color _bordoEscuro = Color(0xFF42060F);

/// Vermelho vivo onde a luz bate no veludo.
const Color _veludo = Color(0xFFA81C34);

/// Dourado da marquise, da franja e dos filetes.
const Color _dourado = Color(0xFFE3B341);

/// Dourado claro das lâmpadas acesas.
const Color _douradoClaro = Color(0xFFF9E29A);

/// Roxo de bastidor do fundo do palco.
const Color _roxoPalco = Color(0xFF2A1140);

/// Roxo quase preto do fundo da sala.
const Color _roxoFundo = Color(0xFF150726);

/// Marfim do papel dos programas e ingressos.
const Color _marfim = Color(0xFFF7EBD2);

/// Tinta marrom-preta impressa no programa.
const Color _tinta = Color(0xFF33200F);

/// Roxo de destaque (segunda cor do cartaz).
const Color _roxoVivo = Color(0xFF7B3FA0);

/// Cores das categorias, na paleta do espetáculo.
const List<Color> _coresCategorias = [
  _dourado,
  _veludo,
  _roxoVivo,
  Color(0xFF1F7A6D),
  Color(0xFFC25E2E),
  Color(0xFF37579E),
];

/// Tipografia de cartaz de peça antiga: serifada, caixa alta,
/// respiro largo entre letras.
TextStyle _cartaz({
  double tamanho = 24,
  Color cor = _marfim,
  FontWeight peso = FontWeight.w900,
  double respiro = 1.2,
  double altura = 1.12,
}) {
  return TextStyle(
    fontFamily: 'serif',
    fontFamilyFallback: const ['Georgia', 'Times New Roman'],
    color: cor,
    fontSize: tamanho,
    height: altura,
    fontWeight: peso,
    letterSpacing: respiro,
  );
}

/// Texto miúdo do programa impresso.
TextStyle _programa({
  double tamanho = 14,
  Color cor = _tinta,
  FontWeight peso = FontWeight.w700,
  double altura = 1.35,
}) {
  return TextStyle(
    fontFamily: 'serif',
    fontFamilyFallback: const ['Georgia', 'Times New Roman'],
    color: cor,
    fontSize: tamanho,
    height: altura,
    fontWeight: peso,
  );
}

/// Rótulo dourado de bastidor (caixa alta, bem espaçado).
TextStyle _rotuloBastidor({double tamanho = 11.5, Color cor = _dourado}) {
  return TextStyle(
    color: cor,
    fontSize: tamanho,
    fontWeight: FontWeight.w900,
    letterSpacing: 2.2,
  );
}

/// Mapa da lista fechada de ícones do banco de palavras.
const Map<String, IconData> _icones = {
  'pets': Icons.pets_rounded,
  'work': Icons.work_rounded,
  'sports_soccer': Icons.sports_soccer_rounded,
  'sports_basketball': Icons.sports_basketball_rounded,
  'sports_volleyball': Icons.sports_volleyball_rounded,
  'sports_tennis': Icons.sports_tennis_rounded,
  'sports_handball': Icons.sports_handball_rounded,
  'sports_rugby': Icons.sports_rugby_rounded,
  'sports_baseball': Icons.sports_baseball_rounded,
  'sports_hockey': Icons.sports_hockey_rounded,
  'restaurant': Icons.restaurant_rounded,
  'home': Icons.home_rounded,
  'flight': Icons.flight_rounded,
  'music_note': Icons.music_note_rounded,
  'directions_car': Icons.directions_car_rounded,
  'directions_bike': Icons.directions_bike_rounded,
  'directions_run': Icons.directions_run_rounded,
  'school': Icons.school_rounded,
  'beach_access': Icons.beach_access_rounded,
  'movie': Icons.movie_rounded,
  'fitness_center': Icons.fitness_center_rounded,
  'local_hospital': Icons.local_hospital_rounded,
  'local_cafe': Icons.local_cafe_rounded,
  'brush': Icons.brush_rounded,
  'camera_alt': Icons.camera_alt_rounded,
  'phone': Icons.phone_rounded,
  'computer': Icons.computer_rounded,
  'chair': Icons.chair_rounded,
  'bed': Icons.bed_rounded,
  'shower': Icons.shower_rounded,
  'pool': Icons.pool_rounded,
  'kitchen': Icons.kitchen_rounded,
  'tv': Icons.tv_rounded,
  'sailing': Icons.sailing_rounded,
  'surfing': Icons.surfing_rounded,
  'skateboarding': Icons.skateboarding_rounded,
  'rowing': Icons.rowing_rounded,
  'self_improvement': Icons.self_improvement_rounded,
  'icecream': Icons.icecream_rounded,
  'cake': Icons.cake_rounded,
  'content_cut': Icons.content_cut_rounded,
  'science': Icons.science_rounded,
  'child_care': Icons.child_care_rounded,
  'elderly': Icons.elderly_rounded,
  'emoji_people': Icons.emoji_people_rounded,
  'theater_comedy': Icons.theater_comedy_rounded,
};

IconData _icone(String nome) => _icones[nome] ?? Icons.theater_comedy_rounded;

// ---------------------------------------------------------------------------
// Cenário: cortina, sanefa, tábuas e holofote (CustomPaint)
// ---------------------------------------------------------------------------

/// O palco inteiro atrás do conteúdo: fundo roxo de bastidor,
/// cortina de veludo bordô dos dois lados (dobras sombreadas e
/// borda interna ondulada), sanefa no topo com franja dourada,
/// tábuas do palco no chão e o cone quente do holofote caindo no
/// centro. [abertura] de 0 (cortina quase fechada) a 1 (aberta
/// nas bordas); [holofote] controla a força da luz.
class _PalcoFundo extends StatelessWidget {
  const _PalcoFundo({this.abertura = 1, this.holofote = 0.55});

  final double abertura;
  final double holofote;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _PalcoPainter(abertura: abertura, holofote: holofote),
        size: Size.infinite,
      ),
    );
  }
}

class _PalcoPainter extends CustomPainter {
  const _PalcoPainter({required this.abertura, required this.holofote});

  final double abertura;
  final double holofote;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final deitada = w > h;

    // Fundo da sala: roxo de bastidor escurecendo para as bordas.
    final fundo = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.35),
        radius: 1.25,
        colors: const [_roxoPalco, _roxoFundo],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, fundo);

    // Poeira no feixe de luz.
    final poeira = Paint()..color = _douradoClaro.withValues(alpha: 0.16);
    final aleatorio = math.Random(7);
    for (var i = 0; i < 42; i++) {
      final x = w * (0.18 + aleatorio.nextDouble() * 0.64);
      final y = h * aleatorio.nextDouble() * 0.8;
      canvas.drawCircle(
        Offset(x, y),
        0.8 + aleatorio.nextDouble() * 1.4,
        poeira,
      );
    }

    // Tábuas do palco no chão, com veios e emendas.
    final chaoTopo = h * (deitada ? 0.86 : 0.9);
    final tabua = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Color(0xFF5A3A1E), Color(0xFF3A2410)],
      ).createShader(Rect.fromLTRB(0, chaoTopo, w, h));
    canvas.drawRect(Rect.fromLTRB(0, chaoTopo, w, h), tabua);
    final emenda = Paint()
      ..color = const Color(0xFF241304).withValues(alpha: 0.85)
      ..strokeWidth = 1.6;
    final veio = Paint()
      ..color = const Color(0xFF7A5228).withValues(alpha: 0.5)
      ..strokeWidth = 1;
    final linhas = deitada ? 3 : 4;
    for (var i = 0; i <= linhas; i++) {
      final y = chaoTopo + (h - chaoTopo) * i / linhas;
      canvas.drawLine(Offset(0, y), Offset(w, y), emenda);
    }
    final larguraTabua = w / (deitada ? 9 : 6);
    for (var i = 0; i <= 10; i++) {
      final xBase = i * larguraTabua;
      canvas.drawLine(
        Offset(xBase + larguraTabua * 0.18, chaoTopo),
        Offset(xBase - larguraTabua * 0.12, h),
        veio,
      );
      canvas.drawLine(
        Offset(xBase + larguraTabua * 0.62, chaoTopo),
        Offset(xBase + larguraTabua * 0.4, h),
        emenda,
      );
    }
    // Brilho da ribalta na beira do palco.
    final ribalta = Paint()
      ..shader = LinearGradient(
        colors: [
          _dourado.withValues(alpha: 0),
          _dourado.withValues(alpha: 0.55),
          _dourado.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTRB(0, chaoTopo - 2, w, chaoTopo + 2));
    canvas.drawRect(
      Rect.fromLTRB(0, chaoTopo - 1.5, w, chaoTopo + 1.5),
      ribalta,
    );

    // Cone do holofote e a poça de luz no chão.
    if (holofote > 0) {
      final foco = Offset(w * 0.5, chaoTopo + (h - chaoTopo) * 0.35);
      final origem = Offset(w * 0.5, -h * 0.06);
      final aberturaCone = w * (deitada ? 0.2 : 0.34);
      final cone = Path()
        ..moveTo(origem.dx - 10, origem.dy)
        ..lineTo(foco.dx - aberturaCone, foco.dy)
        ..lineTo(foco.dx + aberturaCone, foco.dy)
        ..lineTo(origem.dx + 10, origem.dy)
        ..close();
      final luz = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _douradoClaro.withValues(alpha: 0.34 * holofote),
            _douradoClaro.withValues(alpha: 0.1 * holofote),
          ],
        ).createShader(Offset.zero & size)
        ..blendMode = BlendMode.plus;
      canvas.drawPath(cone, luz);
      final poca = Paint()
        ..shader =
            RadialGradient(
              colors: [
                _douradoClaro.withValues(alpha: 0.5 * holofote),
                _douradoClaro.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCenter(
                center: foco,
                width: aberturaCone * 2.3,
                height: (h - chaoTopo) * 1.5,
              ),
            )
        ..blendMode = BlendMode.plus;
      canvas.drawOval(
        Rect.fromCenter(
          center: foco,
          width: aberturaCone * 2.3,
          height: (h - chaoTopo) * 1.5,
        ),
        poca,
      );
    }

    // Cortinas laterais: largura conforme a abertura.
    final larguraFechada = w * 0.46;
    final larguraAberta = math.min(w * (deitada ? 0.085 : 0.13), 92.0);
    final larguraCortina =
        larguraFechada + (larguraAberta - larguraFechada) * abertura;
    _cortina(canvas, size, larguraCortina, esquerda: true);
    _cortina(canvas, size, larguraCortina, esquerda: false);

    // Sanefa no topo, com festões e franja dourada.
    _sanefa(canvas, size);
  }

  void _cortina(
    Canvas canvas,
    Size size,
    double largura, {
    required bool esquerda,
  }) {
    final h = size.height;
    final sinal = esquerda ? 1.0 : -1.0;
    final x0 = esquerda ? 0.0 : size.width;

    // Silhueta da cortina: borda interna ondulada, amarrada no
    // meio com um laço (a cintura do veludo).
    final caminho = Path()..moveTo(x0, 0);
    const passos = 28;
    for (var i = 0; i <= passos; i++) {
      final t = i / passos;
      final y = h * t;
      // Amarrada a 62% da altura: estreita ali, abre em cima/baixo.
      final amarra = 1 - 0.42 * math.exp(-math.pow((t - 0.62) / 0.13, 2));
      final onda = math.sin(t * math.pi * 7) * largura * 0.07;
      final x = x0 + sinal * (largura * amarra + onda);
      caminho.lineTo(x, y);
    }
    caminho
      ..lineTo(x0, h)
      ..close();

    canvas.save();
    canvas.clipPath(caminho);
    // Base do veludo.
    canvas.drawRect(
      Rect.fromLTRB(
        esquerda ? 0 : size.width - largura * 1.3,
        0,
        esquerda ? largura * 1.3 : size.width,
        h,
      ),
      Paint()..color = _bordo,
    );
    // Dobras verticais: faixas de luz e sombra alternadas.
    const dobras = 7;
    for (var i = 0; i < dobras; i++) {
      final fracao = i / dobras;
      final cx = x0 + sinal * largura * (fracao + 0.5 / dobras);
      final meia = largura / dobras * 0.62;
      final luzDobra = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            _bordoEscuro.withValues(alpha: 0.9),
            _veludo.withValues(alpha: 0.95),
            _bordoEscuro.withValues(alpha: 0.9),
          ],
        ).createShader(Rect.fromLTRB(cx - meia, 0, cx + meia, h));
      canvas.drawRect(Rect.fromLTRB(cx - meia, 0, cx + meia, h), luzDobra);
    }
    // Sombra caindo para dentro do palco.
    final sombra = Paint()
      ..shader =
          LinearGradient(
            begin: esquerda ? Alignment.centerLeft : Alignment.centerRight,
            end: esquerda ? Alignment.centerRight : Alignment.centerLeft,
            colors: [Colors.transparent, Colors.black.withValues(alpha: 0.45)],
          ).createShader(
            Rect.fromLTRB(
              esquerda ? 0 : size.width - largura,
              0,
              esquerda ? largura : size.width,
              h,
            ),
          );
    canvas.drawRect(
      Rect.fromLTRB(
        esquerda ? 0 : size.width - largura,
        0,
        esquerda ? largura : size.width,
        h,
      ),
      sombra,
    );
    canvas.restore();

    // Cordão dourado com borla na amarra.
    final yAmarra = h * 0.62;
    final xAmarra = x0 + sinal * largura * 0.58;
    final cordao = Paint()
      ..color = _dourado
      ..strokeWidth = 3.4
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(xAmarra, yAmarra),
        width: largura * 0.36,
        height: 26,
      ),
      esquerda ? -0.4 : math.pi - 2.7,
      2.7,
      false,
      cordao,
    );
    final borla = Paint()..color = _dourado;
    final xBorla = x0 + sinal * largura * 0.72;
    canvas.drawCircle(Offset(xBorla, yAmarra + 14), 5, borla);
    for (var i = -2; i <= 2; i++) {
      canvas.drawLine(
        Offset(xBorla, yAmarra + 18),
        Offset(xBorla + i * 3.2, yAmarra + 34),
        Paint()
          ..color = _dourado
          ..strokeWidth = 1.8,
      );
    }
  }

  void _sanefa(Canvas canvas, Size size) {
    final w = size.width;
    final deitada = w > size.height;
    final altura = deitada ? 30.0 : 44.0;
    final festoes = deitada ? 7 : 5;
    final larguraFestao = w / festoes;

    final caminho = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0);
    for (var i = festoes - 1; i >= 0; i--) {
      final xDir = (i + 1) * larguraFestao;
      final xEsq = i * larguraFestao;
      caminho.quadraticBezierTo(
        (xDir + xEsq) / 2,
        altura * 1.9,
        xEsq,
        altura * 0.55,
      );
    }
    caminho.close();

    canvas.save();
    canvas.clipPath(caminho);
    canvas.drawRect(
      Rect.fromLTRB(0, 0, w, altura * 2),
      Paint()..color = _bordo,
    );
    // Dobras da sanefa.
    const dobras = 26;
    for (var i = 0; i < dobras; i++) {
      final cx = w * (i + 0.5) / dobras;
      final meia = w / dobras * 0.66;
      final luzDobra = Paint()
        ..shader = LinearGradient(
          colors: [
            _bordoEscuro.withValues(alpha: 0.9),
            _veludo.withValues(alpha: 0.95),
            _bordoEscuro.withValues(alpha: 0.9),
          ],
        ).createShader(Rect.fromLTRB(cx - meia, 0, cx + meia, altura * 2));
      canvas.drawRect(
        Rect.fromLTRB(cx - meia, 0, cx + meia, altura * 2),
        luzDobra,
      );
    }
    canvas.restore();

    // Franja dourada seguindo os festões.
    final franja = Paint()..color = _dourado;
    for (var i = 0; i < festoes; i++) {
      final xEsq = i * larguraFestao;
      for (var j = 0; j <= 10; j++) {
        final t = j / 10;
        final x = xEsq + larguraFestao * t;
        // Curva do festão (parábola entre as pontas).
        final y =
            altura * 0.55 +
            (altura * 1.9 - altura * 0.55) *
                (1 - math.pow(2 * t - 1, 2)) *
                0.62;
        canvas.drawLine(
          Offset(x, y),
          Offset(x, y + 7),
          Paint()
            ..color = _dourado
            ..strokeWidth = 1.7,
        );
        canvas.drawCircle(Offset(x, y + 8.5), 1.9, franja);
      }
    }
  }

  @override
  bool shouldRepaint(_PalcoPainter oldDelegate) =>
      oldDelegate.abertura != abertura || oldDelegate.holofote != holofote;
}

// ---------------------------------------------------------------------------
// Máscaras de comédia e tragédia (CustomPaint)
// ---------------------------------------------------------------------------

/// Máscara de teatro desenhada à mão: comédia (sorriso largo) ou
/// tragédia (boca caída), marfim com filete dourado.
class _Mascara extends StatelessWidget {
  const _Mascara({required this.tamanho, this.tragedia = false});

  final double tamanho;
  final bool tragedia;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(tamanho, tamanho * 1.08),
      painter: _MascaraPainter(
        tragedia: tragedia,
        cor: _marfim,
        filete: _dourado,
      ),
    );
  }
}

class _MascaraPainter extends CustomPainter {
  const _MascaraPainter({
    required this.tragedia,
    required this.cor,
    required this.filete,
  });

  final bool tragedia;
  final Color cor;
  final Color filete;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Rosto da máscara: testa larga, queixo afilado.
    final rosto = Path()
      ..moveTo(w * 0.5, h * 0.02)
      ..cubicTo(w * 0.86, h * 0.02, w * 0.98, h * 0.2, w * 0.95, h * 0.46)
      ..cubicTo(w * 0.92, h * 0.76, w * 0.72, h * 0.98, w * 0.5, h * 0.99)
      ..cubicTo(w * 0.28, h * 0.98, w * 0.08, h * 0.76, w * 0.05, h * 0.46)
      ..cubicTo(w * 0.02, h * 0.2, w * 0.14, h * 0.02, w * 0.5, h * 0.02)
      ..close();
    canvas.drawPath(
      rosto.shift(Offset(0, h * 0.025)),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    canvas.drawPath(
      rosto,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cor, Color.lerp(cor, _dourado, 0.28)!],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      rosto,
      Paint()
        ..color = filete
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, w * 0.035),
    );

    final buraco = Paint()..color = _roxoFundo;
    // Olhos vazados, inclinados conforme o humor.
    for (final lado in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(w * (0.5 + lado * 0.2), h * 0.4);
      canvas.rotate(lado * (tragedia ? -0.32 : 0.22));
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w * 0.21, height: h * 0.1),
        buraco,
      );
      canvas.restore();
      // Sobrancelha em arco.
      final sobrancelha = Path()
        ..moveTo(w * (0.5 + lado * 0.31), h * (tragedia ? 0.36 : 0.3))
        ..quadraticBezierTo(
          w * (0.5 + lado * 0.2),
          h * (tragedia ? 0.24 : 0.2),
          w * (0.5 + lado * 0.09),
          h * (tragedia ? 0.28 : 0.29),
        );
      canvas.drawPath(
        sobrancelha,
        Paint()
          ..color = filete
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.6, w * 0.04)
          ..strokeCap = StrokeCap.round,
      );
      // Bochecha corada da comédia.
      if (!tragedia) {
        canvas.drawCircle(
          Offset(w * (0.5 + lado * 0.3), h * 0.58),
          w * 0.075,
          Paint()..color = _veludo.withValues(alpha: 0.4),
        );
      }
    }

    // Boca: sorriso aberto ou arco caído.
    if (tragedia) {
      final boca = Path()
        ..moveTo(w * 0.32, h * 0.82)
        ..quadraticBezierTo(w * 0.5, h * 0.62, w * 0.68, h * 0.82)
        ..quadraticBezierTo(w * 0.5, h * 0.72, w * 0.32, h * 0.82)
        ..close();
      canvas.drawPath(boca, buraco);
    } else {
      final boca = Path()
        ..moveTo(w * 0.28, h * 0.62)
        ..quadraticBezierTo(w * 0.5, h * 0.95, w * 0.72, h * 0.62)
        ..quadraticBezierTo(w * 0.5, h * 0.74, w * 0.28, h * 0.62)
        ..close();
      canvas.drawPath(boca, buraco);
      canvas.drawPath(
        boca,
        Paint()
          ..color = filete
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, w * 0.03),
      );
    }
  }

  @override
  bool shouldRepaint(_MascaraPainter oldDelegate) =>
      oldDelegate.tragedia != tragedia ||
      oldDelegate.cor != cor ||
      oldDelegate.filete != filete;
}

/// As duas máscaras juntas, como no cartaz da peça.
class _MascarasDuplas extends StatelessWidget {
  const _MascarasDuplas({required this.tamanho});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tamanho * 1.72,
      height: tamanho * 1.14,
      child: Stack(
        children: [
          Positioned(
            right: 0,
            top: tamanho * 0.1,
            child: Transform.rotate(
              angle: 0.16,
              child: _Mascara(tamanho: tamanho, tragedia: true),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: Transform.rotate(
              angle: -0.14,
              child: _Mascara(tamanho: tamanho),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Silhueta do ator gesticulando (CustomPaint)
// ---------------------------------------------------------------------------

/// Silhueta preta de ator no holofote, com pose que muda conforme
/// [pose] (cada pista nova, um gesto novo).
class _SilhuetaAtor extends StatelessWidget {
  const _SilhuetaAtor({required this.tamanho, required this.pose});

  final double tamanho;
  final int pose;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(pose),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => CustomPaint(
        size: Size(tamanho, tamanho * 1.25),
        painter: _SilhuetaPainter(pose: pose, progresso: t),
      ),
    );
  }
}

class _SilhuetaPainter extends CustomPainter {
  const _SilhuetaPainter({required this.pose, required this.progresso});

  final int pose;
  final double progresso;

  /// Poses: (braço esq, braço dir, perna esq, perna dir, inclinação)
  /// em ângulos a partir do corpo.
  // Ângulo 0 = braço para cima; ±π = braço para baixo.
  static const _poses = <(double, double, double, double, double)>[
    (-2.6, 0.6, 0.35, -0.3, -0.1),
    (-0.6, 2.6, -0.45, 0.4, 0.12),
    (-0.45, 0.45, 0.15, -0.15, 0),
    (-1.57, 1.57, 0.7, -0.65, -0.18),
    (-2.2, 1.2, -0.2, 0.75, 0.16),
    (-1.2, 2.2, 0.55, 0.1, -0.06),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final tinta = Paint()
      ..color = const Color(0xFF1A0B26)
      ..strokeCap = StrokeCap.round;
    final (bracoE, bracoD, pernaE, pernaD, inclinacao) =
        _poses[pose.abs() % _poses.length];
    // Interpola da pose neutra para a pose do gesto.
    double mistura(double alvo, double neutro) =>
        neutro + (alvo - neutro) * progresso;

    canvas.save();
    canvas.translate(w / 2, h * 0.52);
    canvas.rotate(inclinacao * progresso);
    final unidade = h / 10;

    // Pernas.
    final quadril = Offset(0, unidade * 1.4);
    for (final (angulo, neutro) in [(pernaE, 0.18), (pernaD, -0.18)]) {
      final a = mistura(angulo, neutro);
      final joelho =
          quadril +
          Offset(math.sin(a) * unidade * 1.9, math.cos(a) * unidade * 1.9);
      final pe =
          joelho +
          Offset(
            math.sin(a * 0.55) * unidade * 1.9,
            math.cos(a * 0.55) * unidade * 1.9,
          );
      canvas.drawLine(quadril, joelho, tinta..strokeWidth = unidade * 0.85);
      canvas.drawLine(joelho, pe, tinta..strokeWidth = unidade * 0.7);
      canvas.drawCircle(pe, unidade * 0.42, tinta);
    }
    // Tronco.
    final ombro = Offset(0, -unidade * 1.7);
    canvas.drawLine(quadril, ombro, tinta..strokeWidth = unidade * 1.5);
    // Braços com mãos abertas.
    for (final (angulo, neutro) in [(bracoE, -2.85), (bracoD, 2.85)]) {
      final a = mistura(angulo, neutro);
      final cotovelo =
          ombro +
          Offset(math.sin(a) * unidade * 1.8, -math.cos(a) * unidade * 1.8);
      final mao =
          cotovelo +
          Offset(
            math.sin(a + (a > 0 ? 0.5 : -0.5)) * unidade * 1.6,
            -math.cos(a + (a > 0 ? 0.5 : -0.5)) * unidade * 1.6,
          );
      canvas.drawLine(ombro, cotovelo, tinta..strokeWidth = unidade * 0.72);
      canvas.drawLine(cotovelo, mao, tinta..strokeWidth = unidade * 0.58);
      canvas.drawCircle(mao, unidade * 0.5, tinta);
      for (var dedo = -1; dedo <= 1; dedo++) {
        final direcao = a + dedo * 0.55;
        canvas.drawLine(
          mao,
          mao +
              Offset(
                math.sin(direcao) * unidade * 0.75,
                -math.cos(direcao) * unidade * 0.75,
              ),
          tinta..strokeWidth = unidade * 0.22,
        );
      }
    }
    // Cabeça.
    canvas.drawCircle(Offset(0, -unidade * 2.75), unidade * 0.95, tinta);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SilhuetaPainter oldDelegate) =>
      oldDelegate.pose != pose || oldDelegate.progresso != progresso;
}

// ---------------------------------------------------------------------------
// Louros da vitória e mãos de aplauso (CustomPaint)
// ---------------------------------------------------------------------------

/// Coroa de louros dourada em volta do vencedor.
class _Louros extends StatelessWidget {
  const _Louros({required this.tamanho, required this.child});

  final double tamanho;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tamanho,
      height: tamanho,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: CustomPaint(painter: _LourosPainter())),
          child,
        ],
      ),
    );
  }
}

class _LourosPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final raio = size.width * 0.44;
    final folha = Paint()..color = _dourado;
    final folhaClara = Paint()..color = _douradoClaro;
    for (final lado in [-1.0, 1.0]) {
      for (var i = 0; i < 9; i++) {
        final t = i / 8;
        // Do pé da coroa até quase o topo, dos dois lados.
        final angulo = math.pi * (0.52 + 0.42 * t) * lado + math.pi / 2;
        final posicao =
            centro + Offset(math.cos(angulo) * raio, math.sin(angulo) * raio);
        canvas.save();
        canvas.translate(posicao.dx, posicao.dy);
        canvas.rotate(angulo + lado * 0.7);
        final comprimento = size.width * (0.17 - 0.05 * t);
        final folhaPath = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(
            comprimento * 0.5,
            -comprimento * 0.32,
            comprimento,
            0,
          )
          ..quadraticBezierTo(comprimento * 0.5, comprimento * 0.32, 0, 0)
          ..close();
        canvas.drawPath(folhaPath, i.isEven ? folha : folhaClara);
        canvas.restore();
      }
    }
    // Laço no pé da coroa.
    canvas.drawCircle(
      centro + Offset(0, raio * 0.98),
      size.width * 0.035,
      Paint()..color = _veludo,
    );
  }

  @override
  bool shouldRepaint(_LourosPainter oldDelegate) => false;
}

/// Mãos aplaudindo, batendo uma na outra (revelação).
class _Aplauso extends StatefulWidget {
  const _Aplauso({required this.tamanho});

  final double tamanho;

  @override
  State<_Aplauso> createState() => _AplausoState();
}

class _AplausoState extends State<_Aplauso>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => CustomPaint(
        size: Size(widget.tamanho, widget.tamanho),
        painter: _AplausoPainter(
          fecho: Curves.easeInOut.transform(_controller.value),
        ),
      ),
    );
  }
}

class _AplausoPainter extends CustomPainter {
  const _AplausoPainter({required this.fecho});

  /// 0 = mãos abertas, 1 = mãos batendo.
  final double fecho;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Raios de impacto quando as mãos se encontram.
    if (fecho > 0.72) {
      final raio = Paint()
        ..color = _dourado.withValues(alpha: (fecho - 0.72) / 0.28)
        ..strokeWidth = w * 0.045
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 5; i++) {
        final angulo = -math.pi / 2 + (i - 2) * 0.55;
        final inicio =
            Offset(w / 2, h * 0.34) +
            Offset(math.cos(angulo), math.sin(angulo)) * w * 0.16;
        final fim =
            Offset(w / 2, h * 0.34) +
            Offset(math.cos(angulo), math.sin(angulo)) * w * 0.27;
        canvas.drawLine(inicio, fim, raio);
      }
    }
    for (final lado in [-1.0, 1.0]) {
      canvas.save();
      final afastamento = w * (0.3 - 0.17 * fecho);
      canvas.translate(w / 2 + lado * afastamento, h * 0.62);
      canvas.rotate(lado * (0.5 - 0.28 * fecho));
      _mao(canvas, w * 0.42, lado);
      canvas.restore();
    }
  }

  void _mao(Canvas canvas, double tamanho, double lado) {
    final pele = Paint()..color = const Color(0xFFF2C894);
    final contorno = Paint()
      ..color = _tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = tamanho * 0.045;
    // Palma.
    final palma = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, tamanho * 0.16),
        width: tamanho * 0.62,
        height: tamanho * 0.72,
      ),
      Radius.circular(tamanho * 0.24),
    );
    canvas.drawRRect(palma, pele);
    canvas.drawRRect(palma, contorno);
    // Dedos.
    for (var i = 0; i < 4; i++) {
      final x = (i - 1.5) * tamanho * 0.155;
      final comprimento = tamanho * (0.42 - (i - 1.5).abs() * 0.07);
      final dedo = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, -tamanho * 0.18 - comprimento / 2 + tamanho * 0.1),
          width: tamanho * 0.13,
          height: comprimento,
        ),
        Radius.circular(tamanho * 0.065),
      );
      canvas.drawRRect(dedo, pele);
      canvas.drawRRect(dedo, contorno);
    }
    // Polegar para dentro.
    canvas.save();
    canvas.translate(-lado * tamanho * 0.3, tamanho * 0.22);
    canvas.rotate(lado * 0.8);
    final polegar = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, -tamanho * 0.14),
        width: tamanho * 0.14,
        height: tamanho * 0.4,
      ),
      Radius.circular(tamanho * 0.07),
    );
    canvas.drawRRect(polegar, pele);
    canvas.drawRRect(polegar, contorno);
    canvas.restore();
    // Punho da manga bordô com filete dourado.
    final punho = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, tamanho * 0.62),
        width: tamanho * 0.7,
        height: tamanho * 0.3,
      ),
      Radius.circular(tamanho * 0.08),
    );
    canvas.drawRRect(punho, Paint()..color = _bordo);
    canvas.drawLine(
      Offset(-tamanho * 0.35, tamanho * 0.5),
      Offset(tamanho * 0.35, tamanho * 0.5),
      Paint()
        ..color = _dourado
        ..strokeWidth = tamanho * 0.05,
    );
  }

  @override
  bool shouldRepaint(_AplausoPainter oldDelegate) => oldDelegate.fecho != fecho;
}

// ---------------------------------------------------------------------------
// Marquise de teatro com lâmpadas que piscam
// ---------------------------------------------------------------------------

/// Letreiro de teatro clássico: placa bordô de moldura dupla
/// dourada cercada de lâmpadas que acendem alternadas, como na
/// fachada dos teatros antigos.
class _Marquise extends StatefulWidget {
  const _Marquise({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(30, 18, 30, 18),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  State<_Marquise> createState() => _MarquiseState();
}

class _MarquiseState extends State<_Marquise>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _MarquisePainter(fase: _controller.value),
          child: Padding(padding: widget.padding, child: child),
        );
      },
      child: widget.child,
    );
  }
}

class _MarquisePainter extends CustomPainter {
  const _MarquisePainter({required this.fase});

  /// 0..1 do ciclo das lâmpadas.
  final double fase;

  @override
  void paint(Canvas canvas, Size size) {
    final placa = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(14),
    );
    canvas.drawRRect(
      placa.shift(const Offset(0, 5)),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.drawRRect(
      placa,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_veludo, _bordo, _bordoEscuro],
        ).createShader(Offset.zero & size),
    );
    canvas.drawRRect(
      placa,
      Paint()
        ..color = _dourado
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(7, 7, size.width - 7, size.height - 7),
        const Radius.circular(9),
      ),
      Paint()
        ..color = _dourado.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Lâmpadas em volta da placa, acendendo em xadrez.
    final pontos = <Offset>[];
    const passo = 26.0;
    final nx = math.max(2, (size.width / passo).floor());
    final ny = math.max(2, (size.height / passo).floor());
    for (var i = 0; i <= nx; i++) {
      final x = 13 + (size.width - 26) * i / nx;
      pontos.add(Offset(x, 13));
      pontos.add(Offset(x, size.height - 13));
    }
    for (var i = 1; i < ny; i++) {
      final y = 13 + (size.height - 26) * i / ny;
      pontos.add(Offset(13, y));
      pontos.add(Offset(size.width - 13, y));
    }
    for (var i = 0; i < pontos.length; i++) {
      final acesa = (i.isEven) == (fase < 0.5);
      if (acesa) {
        canvas.drawCircle(
          pontos[i],
          8.5,
          Paint()
            ..color = _dourado.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      canvas.drawCircle(
        pontos[i],
        4.1,
        Paint()..color = acesa ? _douradoClaro : const Color(0xFF8A6A2A),
      );
      canvas.drawCircle(
        pontos[i] + const Offset(-1.2, -1.2),
        1.4,
        Paint()..color = Colors.white.withValues(alpha: acesa ? 0.95 : 0.3),
      );
    }
  }

  @override
  bool shouldRepaint(_MarquisePainter oldDelegate) => oldDelegate.fase != fase;
}

// ---------------------------------------------------------------------------
// Programa da peça e ingresso picotado
// ---------------------------------------------------------------------------

/// Card como programa de peça antigo: papel marfim, moldura dupla
/// (filete grosso + fino) e losangos nos cantos.
class _Programa extends StatelessWidget {
  const _Programa({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(22, 18, 22, 18),
    this.onTap,
    this.destacado = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  /// Moldura bordô em vez de dourada (item ligado/escolhido).
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    final conteudo = CustomPaint(
      painter: _ProgramaPainter(destacado: destacado),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return conteudo;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: conteudo,
      ),
    );
  }
}

class _ProgramaPainter extends CustomPainter {
  const _ProgramaPainter({required this.destacado});

  final bool destacado;

  @override
  void paint(Canvas canvas, Size size) {
    final papel = Offset.zero & size;
    canvas.drawRect(
      papel.shift(const Offset(0, 4)),
      Paint()..color = Colors.black.withValues(alpha: 0.4),
    );
    canvas.drawRect(
      papel,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFBF2DC), _marfim, Color(0xFFEFDCB4)],
        ).createShader(papel),
    );
    final corMoldura = destacado ? _bordo : _dourado;
    canvas.drawRect(
      Rect.fromLTRB(5, 5, size.width - 5, size.height - 5),
      Paint()
        ..color = corMoldura
        ..style = PaintingStyle.stroke
        ..strokeWidth = destacado ? 3 : 2.2,
    );
    canvas.drawRect(
      Rect.fromLTRB(10, 10, size.width - 10, size.height - 10),
      Paint()
        ..color = corMoldura.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    // Losangos nos cantos da moldura.
    final losango = Paint()..color = corMoldura;
    for (final canto in [
      const Offset(5, 5),
      Offset(size.width - 5, 5),
      Offset(5, size.height - 5),
      Offset(size.width - 5, size.height - 5),
    ]) {
      final path = Path()
        ..moveTo(canto.dx, canto.dy - 5)
        ..lineTo(canto.dx + 5, canto.dy)
        ..lineTo(canto.dx, canto.dy + 5)
        ..lineTo(canto.dx - 5, canto.dy)
        ..close();
      canvas.drawPath(path, losango);
    }
  }

  @override
  bool shouldRepaint(_ProgramaPainter oldDelegate) =>
      oldDelegate.destacado != destacado;
}

/// Ingresso de teatro: papel marfim com canhoto picotado à
/// direita (linha tracejada e mordidas semicirculares).
class _Ingresso extends StatelessWidget {
  const _Ingresso({
    required this.child,
    required this.canhoto,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 14, 16),
    this.onTap,
  });

  final Widget child;

  /// Conteúdo do canhoto (fileira, assento, selo…).
  final Widget canhoto;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final conteudo = CustomPaint(
      painter: _IngressoPainter(),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            Expanded(child: child),
            const SizedBox(width: 16),
            SizedBox(width: 62, child: canhoto),
          ],
        ),
      ),
    );
    if (onTap == null) return conteudo;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, child: conteudo),
    );
  }
}

class _IngressoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final xPicote = size.width - 86;
    final papel = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      papel.shift(const Offset(0, 4)),
      Paint()..color = Colors.black.withValues(alpha: 0.4),
    );
    canvas.save();
    canvas.clipPath(papel);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFBF2DC), _marfim, Color(0xFFEFDCB4)],
        ).createShader(Offset.zero & size),
    );
    // Canhoto levemente tingido de bordô.
    canvas.drawRect(
      Rect.fromLTRB(xPicote, 0, size.width, size.height),
      Paint()..color = _bordo.withValues(alpha: 0.12),
    );
    canvas.restore();
    // Moldura dupla.
    canvas.drawRect(
      Rect.fromLTRB(4, 4, size.width - 4, size.height - 4),
      Paint()
        ..color = _bordo
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Picote tracejado.
    final picote = Paint()
      ..color = _bordo.withValues(alpha: 0.65)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var y = 8.0; y < size.height - 6; y += 9) {
      canvas.drawLine(Offset(xPicote, y), Offset(xPicote, y + 4.5), picote);
    }
    // Mordidas do picote nas bordas.
    final mordida = Paint()..color = _roxoFundo;
    canvas.drawCircle(Offset(xPicote, 0), 7, mordida);
    canvas.drawCircle(Offset(xPicote, size.height), 7, mordida);
  }

  @override
  bool shouldRepaint(_IngressoPainter oldDelegate) => false;
}

/// Filete ornamental do programa: linha — losango — linha.
class _Filete extends StatelessWidget {
  const _Filete({this.cor = _dourado, this.largura = 150});

  final Color cor;
  final double largura;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: largura,
      height: 12,
      child: CustomPaint(painter: _FiletePainter(cor: cor)),
    );
  }
}

class _FiletePainter extends CustomPainter {
  const _FiletePainter({required this.cor});

  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final linha = Paint()
      ..color = cor
      ..strokeWidth = 1.6;
    final meio = size.height / 2;
    canvas.drawLine(Offset(0, meio), Offset(size.width / 2 - 14, meio), linha);
    canvas.drawLine(
      Offset(size.width / 2 + 14, meio),
      Offset(size.width, meio),
      linha,
    );
    final losango = Path()
      ..moveTo(size.width / 2, meio - 5.5)
      ..lineTo(size.width / 2 + 5.5, meio)
      ..lineTo(size.width / 2, meio + 5.5)
      ..lineTo(size.width / 2 - 5.5, meio)
      ..close();
    canvas.drawPath(losango, Paint()..color = cor);
    canvas.drawCircle(Offset(2, meio), 2.2, Paint()..color = cor);
    canvas.drawCircle(Offset(size.width - 2, meio), 2.2, Paint()..color = cor);
  }

  @override
  bool shouldRepaint(_FiletePainter oldDelegate) => oldDelegate.cor != cor;
}

// ---------------------------------------------------------------------------
// Botões, escolhas e interruptores do teatro
// ---------------------------------------------------------------------------

enum _EstiloBotao { dourado, bordo, fantasma }

/// Botão do teatro: placa dourada (ação principal), veludo bordô
/// com filete dourado (secundária forte) ou fantasma de bastidor.
class _BotaoPalco extends StatefulWidget {
  const _BotaoPalco({
    required this.rotulo,
    required this.onPressed,
    this.icone,
    this.estilo = _EstiloBotao.dourado,
    this.compacto = false,
  });

  final String rotulo;
  final VoidCallback? onPressed;
  final IconData? icone;
  final _EstiloBotao estilo;
  final bool compacto;

  @override
  State<_BotaoPalco> createState() => _BotaoPalcoState();
}

class _BotaoPalcoState extends State<_BotaoPalco> {
  bool _pressionado = false;

  @override
  Widget build(BuildContext context) {
    final habilitado = widget.onPressed != null;
    final (fundo, texto, borda) = switch (widget.estilo) {
      _EstiloBotao.dourado => (
        const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_douradoClaro, _dourado, Color(0xFFB8862B)],
        ),
        _tinta,
        const Color(0xFF8A6420),
      ),
      _EstiloBotao.bordo => (
        const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_veludo, _bordo, _bordoEscuro],
        ),
        _marfim,
        _dourado,
      ),
      _EstiloBotao.fantasma => (
        LinearGradient(
          colors: [
            _roxoPalco.withValues(alpha: 0.85),
            _roxoPalco.withValues(alpha: 0.85),
          ],
        ),
        _marfim,
        _dourado.withValues(alpha: 0.55),
      ),
    };
    return Opacity(
      opacity: habilitado ? 1 : 0.45,
      child: AnimatedScale(
        scale: _pressionado ? 0.97 : 1,
        duration: const Duration(milliseconds: 110),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onPressed,
            onTapDown: (_) => setState(() => _pressionado = true),
            onTapUp: (_) => setState(() => _pressionado = false),
            onTapCancel: () => setState(() => _pressionado = false),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 18,
                vertical: widget.compacto ? 11 : 15,
              ),
              decoration: BoxDecoration(
                gradient: fundo,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borda, width: 1.8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    offset: const Offset(0, 4),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icone != null) ...[
                    Icon(
                      widget.icone,
                      size: widget.compacto ? 19 : 21,
                      color: texto,
                    ),
                    const SizedBox(width: 9),
                  ],
                  Flexible(
                    child: Text(
                      widget.rotulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: _cartaz(
                        tamanho: widget.compacto ? 14.5 : 16,
                        cor: texto,
                        respiro: 0.8,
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

/// Escolha em canhotos de ingresso: o escolhido vira marfim com
/// selo bordô; os outros ficam no roxo de bastidor.
class _EscolhaPalco extends StatelessWidget {
  const _EscolhaPalco({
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
      spacing: 9,
      runSpacing: 9,
      children: [
        for (final (id, rotulo) in opcoes)
          _canhoto(id, rotulo, id == selecionada),
      ],
    );
  }

  Widget _canhoto(String id, String rotulo, bool escolhido) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onEscolher(id),
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: escolhido ? _marfim : _roxoPalco.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: escolhido ? _bordo : _dourado.withValues(alpha: 0.45),
              width: escolhido ? 2.2 : 1.4,
            ),
            boxShadow: escolhido
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      offset: const Offset(0, 3),
                      blurRadius: 6,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (escolhido) ...[
                const Icon(Icons.star_rounded, size: 15, color: _bordo),
                const SizedBox(width: 6),
              ],
              Text(
                rotulo,
                style: _programa(
                  tamanho: 14.5,
                  cor: escolhido ? _tinta : _marfim,
                  peso: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interruptor como alavanca da mesa de luz do teatro.
class _InterruptorPalco extends StatelessWidget {
  const _InterruptorPalco({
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
    return _Programa(
      destacado: ligado,
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
      onTap: () => onMudar(!ligado),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: _programa(tamanho: 16, peso: FontWeight.w900),
                ),
                const SizedBox(height: 3),
                Text(
                  descricao,
                  style: _programa(
                    tamanho: 13,
                    cor: _tinta.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          // Alavanca: trilho bordô, manopla dourada que sobe/desce.
          Container(
            width: 34,
            height: 58,
            decoration: BoxDecoration(
              color: _roxoFundo,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: _dourado, width: 1.6),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              alignment: ligado ? Alignment.topCenter : Alignment.bottomCenter,
              child: Container(
                width: 26,
                height: 26,
                margin: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: ligado
                        ? const [_douradoClaro, _dourado]
                        : const [Color(0xFF9A8FA8), Color(0xFF5E5470)],
                  ),
                  boxShadow: [
                    if (ligado)
                      BoxShadow(
                        color: _dourado.withValues(alpha: 0.8),
                        blurRadius: 10,
                      ),
                  ],
                ),
                child: Icon(
                  ligado
                      ? Icons.lightbulb_rounded
                      : Icons.lightbulb_outline_rounded,
                  size: 15,
                  color: ligado ? _tinta : _marfim,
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
// Ribalta: o tempo como lâmpadas da beira do palco
// ---------------------------------------------------------------------------

/// Cronômetro da atuação: fileira de lâmpadas da ribalta que vão
/// apagando conforme o tempo passa; nos últimos 5 segundos elas
/// ficam vermelhas e o número pulsa.
class _Ribalta extends StatelessWidget {
  const _Ribalta({required this.segundos, required this.total});

  final int segundos;
  final int total;

  @override
  Widget build(BuildContext context) {
    final fracao = total <= 0 ? 0.0 : (segundos / total).clamp(0.0, 1.0);
    final urgencia = segundos <= 5 && segundos > 0;
    const lampadas = 18;
    final acesas = (fracao * lampadas).ceil();
    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < lampadas; i++)
                    _lampada(i < acesas, urgencia),
                ],
              );
            },
          ),
        ),
        const SizedBox(width: 14),
        TweenAnimationBuilder<double>(
          key: ValueKey(segundos),
          tween: Tween(begin: urgencia ? 1.35 : 1.08, end: 1),
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOut,
          builder: (context, escala, child) =>
              Transform.scale(scale: escala, child: child),
          child: Text(
            '${segundos}s',
            style: _cartaz(
              tamanho: 24,
              cor: urgencia ? const Color(0xFFFF7A6B) : _douradoClaro,
              respiro: 0.4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _lampada(bool acesa, bool urgencia) {
    final cor = !acesa
        ? const Color(0xFF4A3A5E)
        : urgencia
        ? const Color(0xFFFF5A47)
        : _douradoClaro;
    return Container(
      width: 11,
      height: 11,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cor,
        border: Border.all(color: _dourado.withValues(alpha: 0.6), width: 1),
        boxShadow: acesa
            ? [BoxShadow(color: cor.withValues(alpha: 0.85), blurRadius: 8)]
            : null,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Plateia: confirmação nas poltronas
// ---------------------------------------------------------------------------

/// Barra de confirmação como plateia: cada jogador sentado na sua
/// poltrona bordô; quem já aplaudiu ganha o selo dourado aceso.
/// Só avança quando todo mundo confirmar (regra da casa).
class _PlateiaConfirma extends StatelessWidget {
  const _PlateiaConfirma({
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
    final tamanho = compacto ? 34.0 : 44.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: compacto ? 5 : 8,
          runSpacing: 4,
          children: [
            for (final jogador in jogadores)
              _poltrona(
                jogador,
                tamanho,
                confirmado: confirmados.contains(pvStr(jogador['id'])),
                apagado: jogador['conectado'] == false,
              ),
          ],
        ),
        SizedBox(height: compacto ? 7 : 11),
        if (euConfirmei)
          Text(
            faltam == 0
                ? 'A plateia toda aplaudiu!'
                : 'Esperando ${faltam == 1 ? 'mais 1 pessoa' : 'mais $faltam pessoas'} aplaudir…',
            textAlign: TextAlign.center,
            style: _programa(
              tamanho: 13.5,
              cor: _marfim.withValues(alpha: 0.85),
              peso: FontWeight.w800,
            ),
          )
        else
          _BotaoPalco(
            rotulo: rotulo,
            icone: Icons.celebration_rounded,
            compacto: compacto,
            onPressed: onConfirmar,
          ),
      ],
    );
  }

  Widget _poltrona(
    Map<String, Object?> jogador,
    double tamanho, {
    required bool confirmado,
    required bool apagado,
  }) {
    return Opacity(
      opacity: apagado ? 0.35 : 1,
      child: SizedBox(
        width: tamanho + 10,
        height: tamanho + 12,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            // Encosto da poltrona de veludo.
            Positioned(
              bottom: 0,
              child: Container(
                width: tamanho + 8,
                height: tamanho * 0.72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [_veludo, _bordoEscuro],
                  ),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(tamanho * 0.42),
                  ),
                  border: Border.all(
                    color: confirmado ? _dourado : _bordoEscuro,
                    width: confirmado ? 2 : 1.2,
                  ),
                  boxShadow: confirmado
                      ? [
                          BoxShadow(
                            color: _dourado.withValues(alpha: 0.55),
                            blurRadius: 9,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
            Positioned(
              top: 0,
              child: PlayerAvatar(
                avatarId: pvAvatarId(jogador),
                corId: pvCorId(jogador),
                estilo: pvEstilo(jogador),
                size: tamanho,
              ),
            ),
            if (confirmado)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 17,
                  height: 17,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: _dourado,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 12,
                    color: _tinta,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Aviso de girar e topo de bastidor
// ---------------------------------------------------------------------------

/// Placa discreta pedindo para girar o celular; some quando já
/// girou e nunca cobre o conteúdo.
class _AvisoGirarPalco extends StatelessWidget {
  const _AvisoGirarPalco({required this.querDeitada});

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
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: _bordoEscuro.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _dourado, width: 1.8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    querDeitada
                        ? Icons.stay_current_landscape_rounded
                        : Icons.stay_current_portrait_rounded,
                    size: 18,
                    color: _douradoClaro,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    querDeitada
                        ? 'Vire o celular deitado'
                        : 'Vire o celular em pé',
                    style: _programa(
                      tamanho: 13.5,
                      cor: _marfim,
                      peso: FontWeight.w900,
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

/// Linha de topo: rótulo de bastidor à esquerda, som à direita.
class _TopoPalco extends StatelessWidget {
  const _TopoPalco({required this.rotulo, this.compacto = false});

  final String rotulo;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    // Abaixo da sanefa da cortina: o rótulo não pode ficar atrás dela
    // (print mimica-03: cabeçalho cortado + overflow de 12px).
    return Padding(
      padding: EdgeInsets.only(top: compacto ? 0 : 30),
      child: Row(
        children: [
          const _Mascara(tamanho: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              rotulo.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _rotuloBastidor(tamanho: compacto ? 11 : 12),
            ),
          ),
          BotaoDeSom(tamanho: compacto ? 28 : 32),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Explicação em atos (só avança no toque)
// ---------------------------------------------------------------------------

class _AtoExplicacao {
  const _AtoExplicacao({
    required this.titulo,
    required this.texto,
    required this.cena,
  });

  final String titulo;
  final String texto;

  /// Qual cena desenhada ilustra o ato: 0 máscaras, 1 silhueta,
  /// 2 ribalta, 3 louros.
  final int cena;
}

const List<_AtoExplicacao> _atosExplicacao = [
  _AtoExplicacao(
    titulo: 'Um atua, o resto adivinha',
    texto:
        'Na sua vez, você vê uma palavra secreta e atua sem falar '
        'nem fazer som. Vale gesto, careta e corpo todo!',
    cena: 0,
  ),
  _AtoExplicacao(
    titulo: 'Palpite da plateia',
    texto:
        'Quem não está atuando digita palpites no celular. '
        'Acertou, a vez acaba na hora e os pontos caem.',
    cena: 1,
  ),
  _AtoExplicacao(
    titulo: 'Tempo só atuando',
    texto:
        'As lâmpadas da ribalta só apagam durante a atuação. '
        'Preparar e ver o resultado esperam todo mundo '
        'confirmar, sem pressa.',
    cena: 2,
  ),
  _AtoExplicacao(
    titulo: 'Pontos para os dois',
    texto:
        'Quem acerta ganha 100 + bônus de velocidade; quem atuou '
        'ganha 80. Na última volta pode valer o dobro!',
    cena: 3,
  ),
];

const List<String> _romanos = ['I', 'II', 'III', 'IV', 'V', 'VI'];

/// Explicação como abertura de peça: um ato por tela, cortina
/// abrindo a cada toque, sem relógio nenhum.
class _ExplicacaoPalco extends StatefulWidget {
  const _ExplicacaoPalco({
    required this.titulo,
    required this.onDone,
    this.rotuloFinal = 'Abrir as cortinas!',
  });

  final String titulo;
  final VoidCallback onDone;
  final String rotuloFinal;

  @override
  State<_ExplicacaoPalco> createState() => _ExplicacaoPalcoState();
}

class _ExplicacaoPalcoState extends State<_ExplicacaoPalco>
    with SingleTickerProviderStateMixin {
  int _ato = 0;
  late final AnimationController _cortina = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void dispose() {
    _cortina.dispose();
    super.dispose();
  }

  void _avancar() {
    if (_ato >= _atosExplicacao.length - 1) {
      ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta, volumeRelativo: 0.8);
      widget.onDone();
      return;
    }
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque, volumeRelativo: 0.6);
    setState(() => _ato++);
    _cortina.forward(from: 0.25);
  }

  Widget _cena(int tipo) {
    return switch (tipo) {
      0 => const _MascarasDuplas(tamanho: 104),
      1 => const _SilhuetaAtor(tamanho: 104, pose: 2),
      2 => const SizedBox(width: 240, child: _Ribalta(segundos: 45, total: 90)),
      _ => const _Louros(tamanho: 128, child: _Mascara(tamanho: 62)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final ato = _atosExplicacao[_ato];
    final ultimo = _ato >= _atosExplicacao.length - 1;
    return Material(
      color: _roxoFundo,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _cortina,
              builder: (context, child) => _PalcoFundo(
                abertura:
                    0.15 + 0.85 * Curves.easeInOut.transform(_cortina.value),
                holofote: 0.75,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(42, 46, 42, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.titulo.toUpperCase(),
                          style: _rotuloBastidor(),
                        ),
                      ),
                      const BotaoDeSom(tamanho: 32),
                    ],
                  ),
                  const Spacer(),
                  Center(
                    child: Text(
                      'ATO ${_romanos[_ato]}',
                      style: _rotuloBastidor(tamanho: 13),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(child: _Filete(largura: 170)),
                  const SizedBox(height: 20),
                  Center(
                    child: SizedBox(
                      height: 148,
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 420),
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: ScaleTransition(
                                  scale: Tween(
                                    begin: 0.86,
                                    end: 1.0,
                                  ).animate(animation),
                                  child: child,
                                ),
                              ),
                          child: KeyedSubtree(
                            key: ValueKey(_ato),
                            child: _cena(ato.cena),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    ato.titulo,
                    textAlign: TextAlign.center,
                    style: _cartaz(tamanho: 27),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ato.texto,
                    textAlign: TextAlign.center,
                    style: _programa(
                      tamanho: 16,
                      cor: _marfim.withValues(alpha: 0.92),
                      altura: 1.45,
                    ),
                  ),
                  const Spacer(),
                  // Pontinhos como lâmpadas da marquise.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _atosExplicacao.length; i++)
                        Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _ato
                                ? _douradoClaro
                                : _dourado.withValues(alpha: 0.3),
                            boxShadow: i == _ato
                                ? [
                                    BoxShadow(
                                      color: _dourado.withValues(alpha: 0.8),
                                      blurRadius: 8,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _BotaoPalco(
                    rotulo: ultimo ? widget.rotuloFinal : 'Próximo ato',
                    icone: ultimo
                        ? Icons.theater_comedy_rounded
                        : Icons.arrow_forward_rounded,
                    onPressed: _avancar,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void _abrirGuiaMimica(BuildContext context) {
  final guide = gameGuideBySlug(mimicaGameId);
  if (guide == null) {
    // Guia ainda não cadastrado: a explicação em atos cobre.
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _ExplicacaoPalco(
          titulo: 'Corpo Fala',
          rotuloFinal: 'Entendi!',
          onDone: () => Navigator.of(context).pop(),
        ),
      ),
    );
    return;
  }
  showGameGuide(
    context,
    guide,
    colors: const [_roxoPalco, _roxoFundo],
    accent: _dourado,
  );
}

// ---------------------------------------------------------------------------
// Configuração do anfitrião: bastidores em cinco atos
// ---------------------------------------------------------------------------

class MimicaSetupScreen extends StatefulWidget {
  const MimicaSetupScreen({super.key, this.modoInicial});

  /// Modo já decidido na home (ex.: "Jogar sozinho"): cai direto na
  /// configuração dele. Sem ele, a primeira decisão é o modo.
  final ModoDeJogo? modoInicial;

  @override
  State<MimicaSetupScreen> createState() => _MimicaSetupScreenState();
}

class _MimicaSetupScreenState extends State<MimicaSetupScreen> {
  static const _chaveTurma = 'mimica_palavras_turma';
  static const _etapas = ['Partida', 'Categorias', 'Regras', 'Turma', 'Resumo'];

  MimicaConfig _config = const MimicaConfig();
  int _etapa = 0;

  /// Modo decidido antes de configurar (inversão de fluxo):
  /// `null` mostra a escolha de modo; a configuração fica
  /// preservada no estado ao trocar de modo.
  late ModoDeJogo? _modoDeJogo = widget.modoInicial;

  /// Último modo escolhido, para marcar o card ao voltar à
  /// escolha sem perder a configuração já feita.
  late ModoDeJogo? _modoAnterior = widget.modoInicial;
  final _palavraTurmaController = TextEditingController();
  String _categoriaTurma = 'acoes';

  @override
  void initState() {
    super.initState();
    _carregarTurma();
    ServicoDeSom.instancia.tocarMomento(
      MomentoSonoro.escrita,
      jogo: mimicaGameId,
    );
  }

  @override
  void dispose() {
    _palavraTurmaController.dispose();
    super.dispose();
  }

  Future<void> _carregarTurma() async {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveTurma);
    if (bruto == null || !mounted) return;
    try {
      final lista = jsonDecode(bruto);
      if (lista is! List) return;
      setState(() {
        _config = _config.copyWith(
          palavrasTurma: [
            for (final item in lista)
              if (item is Map)
                MimicaPalavraTurma.fromJson(
                  item.map((k, v) => MapEntry(k.toString(), v)),
                ),
          ],
        );
      });
    } catch (_) {
      // Banco guardado ilegível: começa vazio, sem travar a tela.
    }
  }

  Future<void> _salvarTurma() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chaveTurma,
      jsonEncode([for (final p in _config.palavrasTurma) p.toJson()]),
    );
  }

  void _abrir(Widget tela) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => tela));
  }

  bool get _ultima => _etapa >= _etapas.length - 1;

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
      final identidade = mimicaGuide.identidade;
      return EscolhaModoDeJogo(
        nomeJogo: mimicaGuide.title,
        subtituloJogo: mimicaGuide.subtitle,
        capa: 'assets/images/mimica/capa.webp',
        fundo: identidade.fundo,
        fundoClaro: identidade.fundoClaro,
        destaque: identidade.destaque,
        destaqueSecundario: identidade.destaqueSecundario,
        papel: identidade.papel,
        tinta: identidade.tinta,
        onEscolher: _escolherModo,
        onComoJogar: () => _abrirGuiaMimica(context),
        selecionado: _modoDeJogo ?? _modoAnterior,
      );
    }
    return Scaffold(
      backgroundColor: _roxoFundo,
      body: Stack(
        children: [
          const Positioned.fill(child: _PalcoFundo(holofote: 0.35)),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _cabecalho(),
                _atos(),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(42, 16, 42, 20),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween(
                            begin: const Offset(0.04, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(
                        key: ValueKey(_etapa),
                        child: switch (_etapa) {
                          0 => _etapaPartida(),
                          1 => _etapaCategorias(),
                          2 => _etapaRegras(),
                          3 => _etapaTurma(),
                          _ => _etapaResumo(),
                        },
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(42, 4, 42, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_ultima) ...[
                        _BotaoPalco(
                          rotulo: 'Continuar',
                          icone: Icons.arrow_forward_rounded,
                          onPressed: () => setState(() => _etapa++),
                        ),
                        if (_etapa == 0)
                          TrocarModoButton(
                            onPressed: _trocarModo,
                            cor: _douradoClaro,
                          ),
                      ] else ...[
                        // Só a ação do modo já escolhido no início.
                        if (_modoDeJogo == ModoDeJogo.sala)
                          _BotaoPalco(
                            rotulo: 'Criar sala e mostrar QR codes',
                            icone: Icons.qr_code_2_rounded,
                            onPressed: () {
                              ServicoDeSom.instancia.efeito(
                                EfeitoSonoro.vinheta,
                              );
                              _abrir(
                                HostRoomScreen(
                                  adapter: MimicaAdapter(config: _config),
                                ),
                              );
                            },
                          )
                        else
                          _BotaoPalco(
                            rotulo: 'Jogar sozinho (simulado)',
                            icone: Icons.smart_toy_rounded,
                            estilo: _EstiloBotao.bordo,
                            onPressed: () => _abrir(
                              _MimicaSoloSetup(
                                onComecar: (bots) => _abrir(
                                  MimicaSoloScreen(
                                    config: _config,
                                    quantidadeBots: bots,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        TrocarModoButton(
                          onPressed: _trocarModo,
                          cor: _douradoClaro,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Fachada do teatro: capa emoldurada pela marquise de lâmpadas,
  /// com o nome da peça em cartaz.
  Widget _cabecalho() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 12, 26, 4),
      child: _Marquise(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
        child: Column(
          children: [
            Row(
              children: [
                _botaoRedondo(
                  icone: Icons.arrow_back_rounded,
                  dica: 'Voltar',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const Spacer(),
                const BotaoDeSom(tamanho: 34),
                const SizedBox(width: 8),
                _botaoRedondo(
                  icone: Icons.menu_book_rounded,
                  dica: 'Como jogar',
                  onPressed: () => _abrirGuiaMimica(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const _MascarasDuplas(tamanho: 44),
            const SizedBox(height: 6),
            Text(
              'MÍMICA',
              textAlign: TextAlign.center,
              style: _cartaz(tamanho: 38, cor: _douradoClaro, respiro: 6),
            ),
            const SizedBox(height: 4),
            Text(
              'UMA PEÇA DE GESTOS',
              textAlign: TextAlign.center,
              style: _rotuloBastidor(tamanho: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _botaoRedondo({
    required IconData icone,
    required String dica,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: _bordoEscuro.withValues(alpha: 0.75),
      shape: CircleBorder(
        side: BorderSide(color: _dourado.withValues(alpha: 0.7), width: 1.4),
      ),
      child: IconButton(
        tooltip: dica,
        icon: Icon(icone, color: _marfim, size: 20),
        onPressed: onPressed,
      ),
    );
  }

  /// Etapas como atos da peça, com lâmpadas marcando o caminho.
  Widget _atos() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(42, 12, 42, 2),
      child: Stack(
        children: [
          // Fio dourado ligando os atos, atrás dos círculos.
          Positioned(
            left: 30,
            right: 30,
            top: 14,
            child: Container(
              height: 1.6,
              color: _dourado.withValues(alpha: 0.45),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < _etapas.length; i++)
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _etapa = i),
                    child: Column(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _etapa
                                ? _dourado
                                : i < _etapa
                                ? _bordo
                                : _roxoPalco,
                            border: Border.all(color: _dourado, width: 1.6),
                            boxShadow: i == _etapa
                                ? [
                                    BoxShadow(
                                      color: _dourado.withValues(alpha: 0.75),
                                      blurRadius: 10,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              _romanos[i],
                              style: _cartaz(
                                tamanho: 12,
                                cor: i == _etapa ? _tinta : _douradoClaro,
                                respiro: 0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _etapas[i],
                            maxLines: 1,
                            style: _programa(
                              tamanho: 11,
                              cor: i == _etapa
                                  ? _marfim
                                  : _marfim.withValues(alpha: 0.6),
                              peso: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tituloEtapa(String texto) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(texto, style: _cartaz(tamanho: 23, respiro: 0.4)),
        const SizedBox(height: 8),
        const _Filete(largura: 130),
      ],
    );
  }

  Widget _rotulo(String texto) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 11),
    child: Text(texto.toUpperCase(), style: _rotuloBastidor(tamanho: 11)),
  );

  Widget _textoApoio(String texto) {
    return Text(
      texto,
      style: _programa(
        tamanho: 14.5,
        cor: _marfim.withValues(alpha: 0.85),
        altura: 1.45,
      ),
    );
  }

  Widget _etapaPartida() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloEtapa('Como vai ser a peça?'),
        _rotulo('Voltas (cada um atua uma vez por volta)'),
        _EscolhaPalco(
          opcoes: const [
            ('1', '1 volta'),
            ('2', '2 voltas'),
            ('3', '3 voltas'),
          ],
          selecionada: '${_config.voltas}',
          onEscolher: (id) =>
              setState(() => _config = _config.copyWith(voltas: int.parse(id))),
        ),
        _rotulo('Tempo de cada atuação'),
        _EscolhaPalco(
          opcoes: const [('60', '60s'), ('90', '90s'), ('120', '120s')],
          selecionada: '${_config.segundosPorVez}',
          onEscolher: (id) => setState(
            () => _config = _config.copyWith(segundosPorVez: int.parse(id)),
          ),
        ),
        _rotulo('Dificuldade das palavras'),
        _EscolhaPalco(
          opcoes: const [
            ('facil', 'Fácil'),
            ('misto', 'Misto'),
            ('dificil', 'Difícil'),
          ],
          selecionada: _config.dificuldade,
          onEscolher: (id) =>
              setState(() => _config = _config.copyWith(dificuldade: id)),
        ),
        _rotulo('Passes por vez (trocar a palavra)'),
        _EscolhaPalco(
          opcoes: const [
            ('0', 'Nenhum'),
            ('1', '1 passe'),
            ('2', '2 passes'),
            ('3', '3 passes'),
          ],
          selecionada: '${_config.passesPorVez}',
          onEscolher: (id) => setState(
            () => _config = _config.copyWith(passesPorVez: int.parse(id)),
          ),
        ),
      ],
    );
  }

  Widget _etapaCategorias() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloEtapa('Quais categorias entram em cena?'),
        const SizedBox(height: 10),
        _textoApoio(
          'Toque para ligar e desligar. Pelo menos uma precisa ficar '
          'no programa.',
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < mimicaCategorias.length; i++) ...[
          _cardCategoria(
            mimicaCategorias[i],
            _coresCategorias[i % _coresCategorias.length],
          ),
          const SizedBox(height: 11),
        ],
      ],
    );
  }

  Widget _cardCategoria(MimicaCategoria categoria, Color cor) {
    final ligada = _config.categorias.contains(categoria.id);
    return Opacity(
      opacity: ligada ? 1 : 0.55,
      child: _Ingresso(
        onTap: () {
          final cats = [..._config.categorias];
          if (ligada) {
            if (cats.length <= 1) return;
            cats.remove(categoria.id);
          } else {
            cats.add(categoria.id);
          }
          setState(() => _config = _config.copyWith(categorias: cats));
        },
        canhoto: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              ligada ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: ligada ? _bordo : _tinta.withValues(alpha: 0.45),
              size: 24,
            ),
            const SizedBox(height: 3),
            Text(
              ligada ? 'EM CENA' : 'FORA',
              style: _rotuloBastidor(
                tamanho: 8.5,
                cor: ligada ? _bordo : _tinta.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cor,
                border: Border.all(color: _tinta, width: 1.6),
              ),
              child: Icon(
                _icone(categoria.icone),
                size: 24,
                color: cor == _dourado ? _tinta : _marfim,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    categoria.nome,
                    style: _programa(tamanho: 16.5, peso: FontWeight.w900),
                  ),
                  Text(
                    categoria.descricao,
                    style: _programa(
                      tamanho: 12.5,
                      cor: _tinta.withValues(alpha: 0.7),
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

  Widget _etapaRegras() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloEtapa('Dicas e pontos'),
        const SizedBox(height: 18),
        _InterruptorPalco(
          titulo: 'Dica de categoria',
          descricao: 'Quem palpita vê a categoria da palavra.',
          ligado: _config.dicaCategoria,
          onMudar: (v) =>
              setState(() => _config = _config.copyWith(dicaCategoria: v)),
        ),
        const SizedBox(height: 12),
        _InterruptorPalco(
          titulo: 'Dica na metade do tempo',
          descricao: 'Aparece a primeira letra e o número de letras.',
          ligado: _config.dicaMetade,
          onMudar: (v) =>
              setState(() => _config = _config.copyWith(dicaMetade: v)),
        ),
        const SizedBox(height: 12),
        _InterruptorPalco(
          titulo: 'Última volta em dobro',
          descricao: 'Pontos dobrados na volta final, pra virar o jogo.',
          ligado: _config.ultimaVoltaDobro,
          onMudar: (v) =>
              setState(() => _config = _config.copyWith(ultimaVoltaDobro: v)),
        ),
      ],
    );
  }

  Widget _etapaTurma() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloEtapa('Palavras da turma'),
        const SizedBox(height: 10),
        _textoApoio(
          'Crie palavras que só a sua turma entende. Ficam guardadas '
          'neste aparelho e entram misturadas ao banco do jogo.',
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _palavraTurmaController,
          maxLength: 40,
          style: _programa(tamanho: 16, cor: _marfim, peso: FontWeight.w800),
          decoration: InputDecoration(
            hintText: 'Ex.: dançar no chuveiro',
            hintStyle: _programa(
              tamanho: 15,
              cor: _marfim.withValues(alpha: 0.5),
            ),
            filled: true,
            fillColor: _roxoPalco.withValues(alpha: 0.85),
            counterStyle: TextStyle(color: _marfim.withValues(alpha: 0.6)),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: _dourado.withValues(alpha: 0.5)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: _dourado.withValues(alpha: 0.5)),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              borderSide: BorderSide(color: _dourado, width: 2),
            ),
          ),
        ),
        _rotulo('Categoria da palavra'),
        _EscolhaPalco(
          opcoes: [
            for (final categoria in mimicaCategorias)
              (categoria.id, categoria.nome),
          ],
          selecionada: _categoriaTurma,
          onEscolher: (id) => setState(() => _categoriaTurma = id),
        ),
        const SizedBox(height: 18),
        _BotaoPalco(
          rotulo: 'Adicionar palavra',
          icone: Icons.add_rounded,
          estilo: _EstiloBotao.bordo,
          onPressed: () {
            final palavra = _palavraTurmaController.text.trim();
            if (palavra.length < 2) return;
            setState(() {
              _config = _config.copyWith(
                palavrasTurma: [
                  ..._config.palavrasTurma,
                  MimicaPalavraTurma(
                    palavra: palavra,
                    categoria: _categoriaTurma,
                  ),
                ],
              );
              _palavraTurmaController.clear();
            });
            _salvarTurma();
          },
        ),
        if (_config.palavrasTurma.isNotEmpty) ...[
          _rotulo('Guardadas (${_config.palavrasTurma.length})'),
          for (var i = 0; i < _config.palavrasTurma.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _Ingresso(
                padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
                canhoto: IconButton(
                  tooltip: 'Apagar palavra',
                  icon: const Icon(Icons.delete_outline_rounded, color: _bordo),
                  onPressed: () {
                    setState(() {
                      final lista = [..._config.palavrasTurma]..removeAt(i);
                      _config = _config.copyWith(palavrasTurma: lista);
                    });
                    _salvarTurma();
                  },
                ),
                child: Text(
                  '${_config.palavrasTurma[i].palavra}  •  '
                  '${mimicaCategoriaNome(_config.palavrasTurma[i].categoria)}',
                  style: _programa(tamanho: 14.5, peso: FontWeight.w800),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _etapaResumo() {
    final c = _config.sanitized();
    String simNao(bool v) => v ? 'sim' : 'não';
    final linhas = <(String, String)>[
      ('Voltas', '${c.voltas} (cada um atua ${c.voltas}x)'),
      ('Tempo por atuação', '${c.segundosPorVez} segundos'),
      ('Dificuldade', c.dificuldade),
      ('Passes por vez', '${c.passesPorVez}'),
      ('Categorias', c.categorias.map(mimicaCategoriaNome).join(', ')),
      ('Dica de categoria', simNao(c.dicaCategoria)),
      ('Dica na metade', simNao(c.dicaMetade)),
      ('Última volta em dobro', simNao(c.ultimaVoltaDobro)),
      ('Palavras da turma', '${c.palavrasTurma.length}'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloEtapa('Tudo pronto para a estreia!'),
        const SizedBox(height: 10),
        _textoApoio(
          _modoDeJogo == ModoDeJogo.sala
              ? 'Crie a sala e mostre o QR code para a turma entrar, '
                    'cada um no seu celular.'
              : 'Você contra os bots: escolha quantos entram na '
                    'plateia e comece a peça.',
        ),
        const SizedBox(height: 18),
        _Programa(
          child: Column(
            children: [
              Text(
                'PROGRAMA DA NOITE',
                style: _rotuloBastidor(tamanho: 10.5, cor: _bordo),
              ),
              const SizedBox(height: 8),
              const _Filete(cor: _bordo, largura: 170),
              const SizedBox(height: 12),
              for (final (rotulo, valor) in linhas)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 150,
                        child: Text(
                          rotulo,
                          style: _programa(
                            tamanho: 13.5,
                            cor: _tinta.withValues(alpha: 0.65),
                            peso: FontWeight.w800,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          valor,
                          style: _programa(
                            tamanho: 14.5,
                            peso: FontWeight.w900,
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
    );
  }
}

/// Escolha de bots do solo como lotação da plateia.
class _MimicaSoloSetup extends StatefulWidget {
  const _MimicaSoloSetup({required this.onComecar});

  final void Function(int bots) onComecar;

  @override
  State<_MimicaSoloSetup> createState() => _MimicaSoloSetupState();
}

class _MimicaSoloSetupState extends State<_MimicaSoloSetup> {
  int _bots = 5;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _roxoFundo,
      body: Stack(
        children: [
          const Positioned.fill(child: _PalcoFundo(holofote: 0.5)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(42, 40, 42, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Material(
                        color: _bordoEscuro.withValues(alpha: 0.75),
                        shape: CircleBorder(
                          side: BorderSide(
                            color: _dourado.withValues(alpha: 0.7),
                            width: 1.4,
                          ),
                        ),
                        child: IconButton(
                          tooltip: 'Voltar',
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: _marfim,
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                      const Spacer(),
                      const BotaoDeSom(tamanho: 34),
                    ],
                  ),
                  const Spacer(),
                  const Center(child: _MascarasDuplas(tamanho: 72)),
                  const SizedBox(height: 18),
                  Text(
                    'Corpo Fala sozinho',
                    textAlign: TextAlign.center,
                    style: _cartaz(tamanho: 30),
                  ),
                  const SizedBox(height: 10),
                  const Center(child: _Filete(largura: 170)),
                  const SizedBox(height: 16),
                  Text(
                    'A turma simulada atua com pistas visuais em '
                    'sequência para você adivinhar — e palpita no '
                    'feed quando é você quem atua de verdade.',
                    textAlign: TextAlign.center,
                    style: _programa(
                      tamanho: 15,
                      cor: _marfim.withValues(alpha: 0.9),
                      altura: 1.45,
                    ),
                  ),
                  const SizedBox(height: 30),
                  Text(
                    'QUANTOS BOTS NA PLATEIA?',
                    textAlign: TextAlign.center,
                    style: _rotuloBastidor(),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: _EscolhaPalco(
                      opcoes: [for (var n = 2; n <= 11; n++) ('$n', '$n bots')],
                      selecionada: '$_bots',
                      onEscolher: (id) => setState(() => _bots = int.parse(id)),
                    ),
                  ),
                  const Spacer(),
                  _BotaoPalco(
                    rotulo: 'Começar a partida',
                    icone: Icons.play_arrow_rounded,
                    onPressed: () => widget.onComecar(_bots),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Modo solo
// ---------------------------------------------------------------------------

class MimicaSoloScreen extends StatefulWidget {
  const MimicaSoloScreen({
    super.key,
    required this.config,
    required this.quantidadeBots,
  });

  final MimicaConfig config;
  final int quantidadeBots;

  @override
  State<MimicaSoloScreen> createState() => MimicaSoloScreenState();
}

class MimicaSoloScreenState extends State<MimicaSoloScreen> {
  MimicaSoloSession? _session;
  Timer? _timer;
  bool _explicacaoVista = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _comecar() async {
    final profile = await carregarPerfilLocal();
    if (!mounted) return;
    setState(() {
      _explicacaoVista = true;
      _session = MimicaSoloSession(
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
    if (!_explicacaoVista) {
      return _ExplicacaoPalco(titulo: 'Corpo Fala sozinho', onDone: _comecar);
    }
    final session = _session;
    return Scaffold(
      backgroundColor: _roxoFundo,
      body: Stack(
        children: [
          Positioned.fill(
            child: session == null
                ? const Center(
                    child: CircularProgressIndicator(color: _dourado),
                  )
                : MimicaView(
                    view: session.view,
                    isHost: true,
                    topInset: 56,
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
                padding: const EdgeInsets.only(left: 26, top: 4),
                child: Material(
                  color: _bordoEscuro.withValues(alpha: 0.75),
                  shape: CircleBorder(
                    side: BorderSide(
                      color: _dourado.withValues(alpha: 0.7),
                      width: 1.4,
                    ),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: _marfim,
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
// Partida em tela inteira
// ---------------------------------------------------------------------------

/// A partida da Mímica a partir da visão do anfitrião (ou da sessão
/// solo). Ações emitidas com `kind` e `tipo` iguais: `comecar`,
/// `palpite` (`texto`), `passar`, `desistir`, `confirmar`,
/// `desistir_palpite` (solo) e `revanche`.
class MimicaView extends StatefulWidget {
  const MimicaView({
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
  State<MimicaView> createState() => _MimicaViewState();
}

class _MimicaViewState extends State<MimicaView>
    with SingleTickerProviderStateMixin {
  /// Ranking/missões/moedas do fim da partida: registra uma vez
  /// no pódio (solo e sala) e rearma na revanche (integração 4.4.0).
  final _registradorFim = RegistradorFimDePartida();

  final _palpiteController = TextEditingController();
  bool _explicacaoVista = false;
  String _faseSom = '';
  int _ultimoSegundoContagem = -1;

  /// Abertura da cortina: fecha no preparo e abre na revelação.
  late final AnimationController _cortina = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 1,
  );

  String get _fase => pvStr(widget.view['fase'], 'aguardando');
  bool get _deitada => _fase == 'revelacao' || _fase == 'fim';

  @override
  void initState() {
    super.initState();
    _aplicarFase();
  }

  @override
  void didUpdateWidget(MimicaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _aplicarFase();
    // Contagem regressiva sonora nos últimos 5 segundos.
    final segundos = pvInt(widget.view['segundosRestantes']);
    if (_fase == 'atuando' &&
        segundos > 0 &&
        segundos <= 5 &&
        segundos != _ultimoSegundoContagem) {
      _ultimoSegundoContagem = segundos;
      ServicoDeSom.instancia.efeito(
        EfeitoSonoro.contagem,
        volumeRelativo: 0.85,
      );
    }
  }

  void _aplicarFase() {
    partyAplicarOrientacao(_deitada);
    if (_fase == _faseSom) return;
    final anterior = _faseSom;
    _faseSom = _fase;
    final momento = switch (_fase) {
      'revelacao' => MomentoSonoro.revelacao,
      'fim' => MomentoSonoro.podio,
      _ => MomentoSonoro.escrita,
    };
    ServicoDeSom.instancia.tocarMomento(momento, jogo: mimicaGameId);
    // A cortina abre para a revelação e para o encerramento.
    if ((_fase == 'revelacao' || _fase == 'fim') && anterior.isNotEmpty) {
      _cortina.forward(from: 0.12);
    }
    if (_fase == 'revelacao' && anterior == 'atuando') {
      if (widget.view['acertadorId'] != null) {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.acerto, volumeRelativo: 0.9);
      } else {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.erro, volumeRelativo: 0.7);
      }
    }
  }

  @override
  void dispose() {
    _palpiteController.dispose();
    _cortina.dispose();
    partyAplicarOrientacao(false);
    super.dispose();
  }

  void _agir(String tipo, [Map<String, Object?> dados = const {}]) {
    widget.onAction({'kind': tipo, 'tipo': tipo, ...dados});
  }

  @override
  Widget build(BuildContext context) {
    _registradorFim.observar(
      context,
      jogo: JogoTurmora.corpoFala,
      view: widget.view,
    );
    final view = widget.view;
    // Explicação em atos antes da primeira vez: só avança no toque
    // (o ator também está lendo a dele, então o relógio não
    // começa sem todo mundo ter tido chance de ler).
    if (!_explicacaoVista &&
        _fase == 'preparo' &&
        pvInt(view['volta'], 1) == 1 &&
        view['solo'] != true) {
      return _ExplicacaoPalco(
        titulo: 'Corpo Fala',
        onDone: () => setState(() => _explicacaoVista = true),
      );
    }
    final holofote = switch (_fase) {
      'preparo' => 0.8,
      'atuando' => 0.65,
      'revelacao' => 0.95,
      'fim' => 1.0,
      _ => 0.5,
    };
    return Material(
      color: _roxoFundo,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _cortina,
              builder: (context, child) => _PalcoFundo(
                abertura:
                    0.12 + 0.88 * Curves.easeInOut.transform(_cortina.value),
                holofote: holofote,
              ),
            ),
          ),
          Positioned.fill(
            child: switch (_fase) {
              'preparo' => _preparo(view),
              'atuando' => _atuando(view),
              'revelacao' => _revelacao(view),
              'fim' => ConfeteTurmora(child: _fim(view)),
              _ => const Center(
                child: CircularProgressIndicator(color: _dourado),
              ),
            },
          ),
          _AvisoGirarPalco(querDeitada: _deitada),
        ],
      ),
    );
  }

  Map<String, Object?> _jogadorDaVisao(Map<String, Object?> view, String? id) {
    for (final jogador in pvMapList(view['jogadores'])) {
      if (pvStr(jogador['id']) == id) return jogador;
    }
    return const {};
  }

  String _rotuloVolta(Map<String, Object?> view) =>
      'Volta ${pvInt(view['volta'], 1)} de ${pvInt(view['totalVoltas'], 1)}'
      '${pvBool(view['ultimaVoltaDobroAtiva']) ? ' • pontos em dobro!' : ''}';

  /// Selo de dica como etiqueta pendurada no programa.
  Widget _etiqueta(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: _marfim,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _bordo, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            offset: const Offset(0, 3),
            blurRadius: 5,
          ),
        ],
      ),
      child: Text(
        texto,
        style: _programa(tamanho: 13.5, peso: FontWeight.w900),
      ),
    );
  }

  // ------------------------------------------------------------- Preparo
  Widget _preparo(Map<String, Object?> view) {
    final souAtor = pvBool(view['souAtor']);
    final ator = _jogadorDaVisao(view, pvStr(view['atorId']));
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(42, widget.topInset + 26, 42, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TopoPalco(rotulo: _rotuloVolta(view)),
            const Spacer(),
            if (souAtor) ...[
              Center(
                child: Text(
                  'SUA VEZ DE ATUAR!',
                  textAlign: TextAlign.center,
                  style: _cartaz(tamanho: 26, cor: _douradoClaro, respiro: 2),
                ),
              ),
              const SizedBox(height: 8),
              const Center(child: _Filete(largura: 170)),
              const SizedBox(height: 20),
              // A palavra secreta impressa no programa, só do ator.
              _Programa(
                destacado: true,
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
                child: Column(
                  children: [
                    Text(
                      'SEGREDO DE BASTIDOR',
                      style: _rotuloBastidor(tamanho: 10, cor: _bordo),
                    ),
                    const SizedBox(height: 12),
                    Icon(
                      _icone(pvStr(view['icone'], 'theater_comedy')),
                      size: 46,
                      color: _bordo,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      pvStr(view['palavra']),
                      textAlign: TextAlign.center,
                      style: _cartaz(
                        tamanho: 37,
                        cor: _tinta,
                        respiro: 0.2,
                        altura: 1.1,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const _Filete(cor: _bordo, largura: 150),
                    const SizedBox(height: 10),
                    Text(
                      '${pvStr(view['categoriaNome'])}  •  '
                      '${'★' * pvInt(view['dificuldade'], 1)}',
                      style: _programa(
                        tamanho: 14.5,
                        cor: _tinta.withValues(alpha: 0.75),
                        peso: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.visibility_off_rounded,
                    size: 17,
                    color: _marfim.withValues(alpha: 0.75),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'Só você vê esta palavra. Sem falar, hein?',
                      style: _programa(
                        tamanho: 13.5,
                        cor: _marfim.withValues(alpha: 0.85),
                        peso: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // O ator da vez sob o holofote, nome em cartaz.
              Center(
                child: Text('NO PALCO,', style: _rotuloBastidor(tamanho: 12)),
              ),
              const SizedBox(height: 16),
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 132,
                      height: 132,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            _douradoClaro.withValues(alpha: 0.55),
                            _douradoClaro.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                    PlayerAvatar(
                      avatarId: pvAvatarId(ator),
                      corId: pvCorId(ator),
                      estilo: pvEstilo(ator),
                      size: 96,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '${pvStr(view['atorNome'])} vai atuar!',
                textAlign: TextAlign.center,
                style: _cartaz(tamanho: 28, respiro: 0.4),
              ),
              const SizedBox(height: 8),
              const Center(child: _Filete(largura: 170)),
              const SizedBox(height: 14),
              Text(
                'Prepare os palpites: quando a atuação começar, '
                'digite o que você acha que é.',
                textAlign: TextAlign.center,
                style: _programa(
                  tamanho: 15,
                  cor: _marfim.withValues(alpha: 0.88),
                  altura: 1.45,
                ),
              ),
              if (pvStr(view['categoriaNome']).isNotEmpty) ...[
                const SizedBox(height: 16),
                Center(
                  child: _etiqueta(
                    'Categoria: ${pvStr(view['categoriaNome'])}',
                  ),
                ),
              ],
            ],
            const Spacer(),
            if (souAtor)
              _BotaoPalco(
                rotulo: 'Começar a atuar',
                icone: Icons.play_arrow_rounded,
                onPressed: () => _agir('comecar'),
              )
            else
              Text(
                'Esperando as cortinas abrirem… (sem relógio por enquanto)',
                textAlign: TextAlign.center,
                style: _programa(
                  tamanho: 13.5,
                  cor: _marfim.withValues(alpha: 0.8),
                  peso: FontWeight.w800,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------- Atuando
  Widget _atuando(Map<String, Object?> view) {
    final souAtor = pvBool(view['souAtor']);
    final palpites = pvMapList(view['palpites']);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(40, widget.topInset + 26, 40, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TopoPalco(
              rotulo: souAtor
                  ? 'Você está atuando'
                  : '${pvStr(view['atorNome'])} está atuando',
            ),
            const SizedBox(height: 12),
            _Ribalta(
              segundos: pvInt(view['segundosRestantes']),
              total: pvInt(view['tempoDaFase'], 90),
            ),
            const SizedBox(height: 16),
            if (souAtor) _programaDoAtor(view) else _palcoDoBot(view),
            const SizedBox(height: 14),
            Expanded(child: _bilhetesDaPlateia(palpites, view)),
            const SizedBox(height: 12),
            if (souAtor)
              Row(
                children: [
                  Expanded(
                    child: _BotaoPalco(
                      rotulo: 'Passar (${pvInt(view['passesRestantes'])})',
                      icone: Icons.swap_horiz_rounded,
                      estilo: _EstiloBotao.fantasma,
                      compacto: true,
                      onPressed: pvBool(view['possoPassar'])
                          ? () => _agir('passar')
                          : null,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: _BotaoPalco(
                      rotulo: 'Desistir da vez',
                      icone: Icons.flag_rounded,
                      estilo: _EstiloBotao.bordo,
                      compacto: true,
                      onPressed: () => _agir('desistir'),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _palpiteController,
                      maxLength: 60,
                      textInputAction: TextInputAction.send,
                      style: _programa(
                        tamanho: 16,
                        cor: _tinta,
                        peso: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Seu palpite…',
                        hintStyle: _programa(
                          tamanho: 15,
                          cor: _tinta.withValues(alpha: 0.45),
                        ),
                        counterText: '',
                        filled: true,
                        fillColor: _marfim,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: _bordo,
                            width: 1.6,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: _bordo,
                            width: 1.6,
                          ),
                        ),
                        focusedBorder: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(8)),
                          borderSide: BorderSide(color: _dourado, width: 2.4),
                        ),
                      ),
                      onSubmitted: (_) => _enviarPalpite(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 140,
                    child: _BotaoPalco(
                      rotulo: 'Palpitar',
                      icone: Icons.send_rounded,
                      compacto: true,
                      onPressed: _enviarPalpite,
                    ),
                  ),
                ],
              ),
            if (!souAtor && view['solo'] == true) ...[
              const SizedBox(height: 9),
              _BotaoPalco(
                rotulo: 'Desistir e revelar',
                icone: Icons.visibility_rounded,
                estilo: _EstiloBotao.fantasma,
                compacto: true,
                onPressed: () => _agir('desistir_palpite'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _enviarPalpite() {
    final texto = _palpiteController.text.trim();
    if (texto.isEmpty) return;
    ServicoDeSom.instancia.efeito(EfeitoSonoro.envio, volumeRelativo: 0.7);
    _agir('palpite', {'texto': texto});
    _palpiteController.clear();
  }

  /// A palavra do ator, impressa no programa que ele segura.
  Widget _programaDoAtor(Map<String, Object?> view) {
    return _Ingresso(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
      canhoto: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _Mascara(tamanho: 30),
          const SizedBox(height: 4),
          Text('ATUE!', style: _rotuloBastidor(tamanho: 9, cor: _bordo)),
        ],
      ),
      child: Row(
        children: [
          Icon(
            _icone(pvStr(view['icone'], 'theater_comedy')),
            size: 38,
            color: _bordo,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pvStr(view['palavra']),
                  style: _cartaz(tamanho: 27, cor: _tinta, respiro: 0.1),
                ),
                Text(
                  '${pvStr(view['categoriaNome'])} • atue sem falar!',
                  style: _programa(
                    tamanho: 13,
                    cor: _tinta.withValues(alpha: 0.72),
                    peso: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Palco de quem palpita: no solo, o bot "atua" como silhueta no
  /// holofote, mudando de gesto a cada pista; na sala, categoria
  /// e dica em etiquetas do programa.
  Widget _palcoDoBot(Map<String, Object?> view) {
    final pistas = pvStrList(view['pistasVisuais']);
    final totalPistas = pvInt(view['totalPistas']);
    final dicaExtra = pvStr(view['dicaExtra']);
    return Column(
      children: [
        if (totalPistas > 0) ...[
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 168,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _douradoClaro.withValues(alpha: 0.6),
                      _douradoClaro.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
              _SilhuetaAtor(tamanho: 92, pose: pistas.length),
              Positioned(
                right: 6,
                bottom: 2,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _marfim,
                    border: Border.all(color: _bordo, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        offset: const Offset(0, 3),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Icon(
                    _icone(pvStr(view['iconePalavra'], 'theater_comedy')),
                    size: 24,
                    color: _bordo,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < pistas.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                pistas[i],
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _programa(
                  tamanho: 15,
                  cor: i == pistas.length - 1
                      ? _marfim
                      : _marfim.withValues(alpha: 0.6),
                  peso: FontWeight.w800,
                ),
              ),
            ),
          if (pistas.length < totalPistas)
            Text(
              'O ator ainda tem gestos na manga…',
              style: _programa(
                tamanho: 12.5,
                cor: _marfim.withValues(alpha: 0.65),
              ),
            ),
        ] else
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const _Mascara(tamanho: 34),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  'Olhe a atuação e palpite!',
                  style: _cartaz(tamanho: 18, respiro: 0.3),
                ),
              ),
            ],
          ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (pvStr(view['categoriaNome']).isNotEmpty)
              _etiqueta('Categoria: ${pvStr(view['categoriaNome'])}'),
            if (dicaExtra.isNotEmpty) _etiqueta('Dica: $dicaExtra'),
          ],
        ),
      ],
    );
  }

  /// Feed de palpites como bilhetinhos de papel passados na plateia.
  Widget _bilhetesDaPlateia(
    List<Map<String, Object?>> palpites,
    Map<String, Object?> view,
  ) {
    if (palpites.isEmpty) {
      return Center(
        child: Text(
          'Os palpites da plateia aparecem aqui…',
          style: _programa(
            tamanho: 14,
            cor: _marfim.withValues(alpha: 0.7),
            peso: FontWeight.w700,
          ),
        ),
      );
    }
    return ListView.builder(
      reverse: true,
      itemCount: palpites.length,
      itemBuilder: (context, index) {
        final palpite = palpites[palpites.length - 1 - index];
        final autor = _jogadorDaVisao(view, pvStr(palpite['autorId']));
        final meu = pvStr(palpite['autorId']) == pvStr(view['meuId']);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlayerAvatar(
                avatarId: pvAvatarId(autor),
                corId: pvCorId(autor),
                estilo: pvEstilo(autor),
                size: 32,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Transform.rotate(
                  angle: meu ? 0.006 : -0.006,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: meu ? _douradoClaro : _marfim,
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(
                        color: meu ? _bordo : _dourado,
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          offset: const Offset(0, 3),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '${pvStr(palpite['autorNome'])}: ',
                            style: _programa(
                              tamanho: 13,
                              cor: _bordo,
                              peso: FontWeight.w900,
                            ),
                          ),
                          TextSpan(
                            text: pvStr(palpite['texto']),
                            style: _programa(
                              tamanho: 15,
                              peso: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ----------------------------------------------------------- Revelação
  Widget _revelacao(Map<String, Object?> view) {
    final acertadorNome = pvStr(view['acertadorNome']);
    final motivo = pvStr(view['motivoFimVez']);
    final acertou = motivo == 'acerto';
    final resultado = switch (motivo) {
      'acerto' => '$acertadorNome acertou em ${pvInt(view['tempoAcerto'])}s!',
      'desistiu' => '${pvStr(view['atorNome'])} desistiu da vez.',
      'ator_caiu' => '${pvStr(view['atorNome'])} caiu da partida.',
      _ => 'O tempo acabou e ninguém acertou.',
    };
    final pontosVez = pvMap(view['pontosVez']);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(78, 24, 78, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TopoPalco(
              rotulo:
                  'Revelação • volta ${pvInt(view['volta'], 1)} de '
                  '${pvInt(view['totalVoltas'], 1)}',
              compacto: true,
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: _Programa(
                      destacado: true,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (acertou) const _Aplauso(tamanho: 52),
                                if (acertou) const SizedBox(width: 10),
                                Icon(
                                  _icone(
                                    pvStr(view['icone'], 'theater_comedy'),
                                  ),
                                  size: 38,
                                  color: _bordo,
                                ),
                                if (!acertou) ...[
                                  const SizedBox(width: 10),
                                  const _Mascara(tamanho: 40, tragedia: true),
                                ],
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              pvStr(view['palavra']),
                              textAlign: TextAlign.center,
                              style: _cartaz(
                                tamanho: 34,
                                cor: _tinta,
                                respiro: 0.1,
                                altura: 1.1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const _Filete(cor: _bordo, largura: 160),
                            const SizedBox(height: 7),
                            Text(
                              resultado,
                              textAlign: TextAlign.center,
                              style: _programa(
                                tamanho: 15.5,
                                cor: _tinta.withValues(alpha: 0.82),
                                peso: FontWeight.w800,
                              ),
                            ),
                            if (pontosVez.isNotEmpty) ...[
                              const SizedBox(height: 9),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  for (final entrada in pontosVez.entries)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _bordo,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: _dourado,
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Text(
                                        '${pvStr(_jogadorDaVisao(view, entrada.key)['nome'])} '
                                        '+${pvInt(entrada.value)}',
                                        style: _programa(
                                          tamanho: 13,
                                          cor: _douradoClaro,
                                          peso: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(flex: 4, child: _elenco(view)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _PlateiaConfirma(
              jogadores: pvMapList(view['jogadores']),
              confirmados: pvStrList(view['confirmados']),
              euConfirmei: pvBool(view['euConfirmei']),
              compacto: true,
              rotulo: 'Aplaudir — próxima vez!',
              onConfirmar: () => _agir('confirmar'),
            ),
          ],
        ),
      ),
    );
  }

  /// Placar como elenco impresso no programa: duas colunas de
  /// nomes com pontinhos de pauta até os pontos. Cabe deitado sem
  /// rolagem (até 12 jogadores), encolhendo se precisar.
  Widget _elenco(Map<String, Object?> view) {
    final placar = pvMapList(view['placar']);
    final meuId = pvStr(view['meuId']);
    return _Programa(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ELENCO',
            textAlign: TextAlign.center,
            style: _rotuloBastidor(tamanho: 11, cor: _bordo),
          ),
          const SizedBox(height: 5),
          const Center(child: _Filete(cor: _bordo, largura: 120)),
          const SizedBox(height: 8),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 360,
                child: Wrap(
                  spacing: 14,
                  runSpacing: 7,
                  children: [
                    for (final jogador in placar)
                      SizedBox(
                        width: 173,
                        child: Row(
                          children: [
                            Text(
                              '${pvInt(jogador['posicao'])}º',
                              style: _programa(
                                tamanho: 12.5,
                                cor: _bordo,
                                peso: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 5),
                            PlayerAvatar(
                              avatarId: pvAvatarId(jogador),
                              corId: pvCorId(jogador),
                              estilo: pvEstilo(jogador),
                              size: 24,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                pvStr(jogador['nome']),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _programa(
                                  tamanho: 13,
                                  peso: pvStr(jogador['id']) == meuId
                                      ? FontWeight.w900
                                      : FontWeight.w700,
                                  cor: pvStr(jogador['id']) == meuId
                                      ? _bordo
                                      : _tinta,
                                ),
                              ),
                            ),
                            if (pvInt(jogador['pontosRodada']) != 0)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Text(
                                  '+${pvInt(jogador['pontosRodada'])}',
                                  style: _programa(
                                    tamanho: 11.5,
                                    cor: const Color(0xFF1F7A6D),
                                    peso: FontWeight.w900,
                                  ),
                                ),
                              ),
                            Text(
                              '${pvInt(jogador['pontos'])}',
                              style: _programa(
                                tamanho: 13.5,
                                peso: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- Fim
  Widget _fim(Map<String, Object?> view) {
    final placar = pvMapList(view['placar']);
    final vencedor = placar.isEmpty ? const <String, Object?>{} : placar.first;
    final euVenci = pvStr(vencedor['id']) == pvStr(view['meuId']);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(78, 24, 78, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TopoPalco(rotulo: 'Fim da peça', compacto: true),
            const SizedBox(height: 6),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: 380,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: _Louros(
                                tamanho: 104,
                                child: PlayerAvatar(
                                  avatarId: pvAvatarId(vencedor),
                                  corId: pvCorId(vencedor),
                                  estilo: pvEstilo(vencedor),
                                  size: 62,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              euVenci
                                  ? 'Você venceu!'
                                  : '${pvStr(vencedor['nome'])} venceu!',
                              textAlign: TextAlign.center,
                              style: _cartaz(
                                tamanho: 28,
                                cor: _douradoClaro,
                                respiro: 0.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Center(child: _Filete(largura: 170)),
                            const SizedBox(height: 8),
                            Text(
                              euVenci
                                  ? 'A plateia pede bis — a turma que se '
                                        'cuide na revanche.'
                                  : 'Com ${pvInt(vencedor['pontos'])} pontos '
                                        'de atuação e palpite. Bravo!',
                              textAlign: TextAlign.center,
                              style: _programa(
                                tamanho: 14.5,
                                cor: _marfim.withValues(alpha: 0.9),
                                altura: 1.4,
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (widget.isHost)
                              _BotaoPalco(
                                rotulo: 'Revanche!',
                                icone: Icons.replay_rounded,
                                estilo: _EstiloBotao.bordo,
                                compacto: true,
                                onPressed: () => _agir('revanche'),
                              )
                            else
                              Text(
                                'Esperando o anfitrião decidir a revanche…',
                                textAlign: TextAlign.center,
                                style: _programa(
                                  tamanho: 13.5,
                                  cor: _marfim.withValues(alpha: 0.8),
                                  peso: FontWeight.w800,
                                ),
                              ),
                            const SizedBox(height: 10),
                            _BotaoPalco(
                              rotulo: 'Voltar ao catálogo',
                              icone: Icons.home_rounded,
                              estilo: _EstiloBotao.fantasma,
                              compacto: true,
                              onPressed: () => Navigator.of(context).maybePop(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(flex: 4, child: _elenco(view)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
