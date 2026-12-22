/// **GOLPE** — Coup com os nomes da edição brasileira e as
/// expansões configuráveis: configuração do anfitrião por etapas
/// (expansões, A Reforma, mesa, resumo), partida em tela inteira
/// e modo solo simulado.
///
/// Direção visual própria sobre a casca geral: fundo caverna fixo
/// com véu esmeralda/dourado, cards de vidro com borda fina na
/// cor do papel e retratos gerados dos 10 personagens
/// (`assets/images/golpe/papeis/<papel>.webp`, sem texto na
/// imagem; nome e poder vão na placa da carta).
///
/// Regras que o visual respeita: SEM TEMPO — explicação espera
/// todo mundo confirmar, turno espera a ação, contestação
/// espera todos contestarem ou passarem e bloqueio espera quem
/// pode bloquear; declarou, travou; nenhuma rolagem vertical
/// na mesa — rivais, cartas e ações cabem inteiros, em pé para
/// decidir e deitado no pódio. Religiões e Asilo aparecem na
/// mesa quando A Reforma está ligada.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/golpe_content.dart';
import '../game/golpe_engine.dart';
import '../game/golpe_solo.dart';
import '../game/stop_solo.dart' show stopCorIndice, stopPersonagemIndice;
import '../multiplayer/golpe_adapter.dart';
import '../services/sound_service.dart';
import 'capa_jogo.dart' show JogoTurmora;
import 'celebracao.dart';
import 'host_room_screen.dart';
import 'integracao_turmora.dart'
    show RegistradorFimDePartida, carregarPerfilLocal;
import 'join_room_screen.dart';
import 'motion.dart';
import 'party_common.dart';
import 'player_avatar.dart';
import 'brand.dart';
import 'sound_control.dart';
import 'turmora_shell.dart';

const String golpeGameId = 'golpe';
const String golpeCapa = 'assets/images/golpe/capa.webp';

// ---------------------------------------------------------------------------
// Paleta do cofre de vidro
// ---------------------------------------------------------------------------

const Color _noite = Color(0xFF04120D);
const Color _esmeralda = Color(0xFF0B3D2A);
const Color _esmeraldaClara = Color(0xFF14634A);
const Color _jade = Color(0xFF2FA37C);
const Color _ouro = Color(0xFFD9A441);
const Color _ouroClaro = Color(0xFFF2CE84);
const Color _marfim = Color(0xFFF7EED6);
const Color _tinta = Color(0xFF0A1F16);
const Color _vinho = Color(0xFF8E2434);
const Color _vinhoClaro = Color(0xFFC44557);

TextStyle _tituloCofre({
  double tamanho = 26,
  Color cor = _marfim,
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

TextStyle _textoCofre({
  double tamanho = 14.5,
  Color cor = _marfim,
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

TextStyle _rotuloCofre({double tamanho = 11, Color cor = _ouroClaro}) {
  return TextStyle(
    color: cor,
    fontSize: tamanho,
    fontWeight: FontWeight.w900,
    letterSpacing: 2.4,
  );
}

// ---------------------------------------------------------------------------
// Papéis e ações (ids do contrato; nomes e poderes são da tela)
// ---------------------------------------------------------------------------

/// Cores de cada papel na tela (selo, cédula vetorial e placa).
/// Nome, resumo e regras vêm de `golpe_content.dart` (frente A);
/// aqui só mora a identidade visual de cada papel.
const Map<String, (Color, Color)> _coresPapel = {
  'duque': (Color(0xFF0E7A5F), Color(0xFF7BD3AE)),
  'especulador': (Color(0xFF8E2434), Color(0xFFF0A3B0)),
  'burocrata': (Color(0xFF14665A), Color(0xFF9ADBC8)),
  'assassino': (Color(0xFF241B3D), Color(0xFFB8A9E8)),
  'capitao': (Color(0xFF24507E), Color(0xFF93C4EE)),
  'embaixador': (Color(0xFF1D5C4D), Color(0xFF8FD8C0)),
  'inquisidor': (Color(0xFF4A2438), Color(0xFFE3A8C4)),
  'bobo': (Color(0xFF6B3FA0), Color(0xFFCDB2F2)),
  'socialista': (Color(0xFFA02C2C), Color(0xFFF2B8B8)),
  'condessa': (Color(0xFF8A6D1F), Color(0xFFF2CE84)),
};

Color _corPapel(String id) => _coresPapel[id]?.$1 ?? _esmeralda;
Color _corClaraPapel(String id) => _coresPapel[id]?.$2 ?? _ouroClaro;

/// Poder em frase curtíssima, impresso na placa da cédula.
const Map<String, String> _poderCurto = {
  'duque': 'Taxar +3 · bloqueia Ajuda Externa',
  'especulador': 'Apostar até +5 · bloqueia Ajuda Externa',
  'burocrata': 'Cooperar 3 e dá 1 · bloqueia Ajuda Externa',
  'assassino': 'Assassinar paga 3',
  'capitao': 'Extorquir 2 · bloqueia Extorsão',
  'embaixador': 'Trocar 2/2 · bloqueia Extorsão',
  'inquisidor': 'Trocar 1/1 ou Examinar · bloqueia Extorsão',
  'bobo': 'Desordem · bloqueia Desordem e Extorsão',
  'socialista': 'Compartilhar · bloqueia Extorsão',
  'condessa': 'Bloqueia Assassinato',
};

String _imagemPapel(String id) => 'assets/images/golpe/papeis/$id.webp';

/// Ícone de cada ação nos botões do turno (nome, custo, papel
/// alegado e alvo vêm de [golpeAcoes], do conteúdo).
IconData _iconeAcao(String id) => switch (id) {
  'renda' => Icons.savings_rounded,
  'ajuda' => Icons.handshake_rounded,
  'taxar' => Icons.account_balance_rounded,
  'apostar' => Icons.casino_rounded,
  'cooperar' => Icons.volunteer_activism_rounded,
  'assassinar' => Icons.nightlight_round,
  'extorquir' => Icons.swap_horiz_rounded,
  'trocar' || 'trocar_inquisidor' => Icons.autorenew_rounded,
  'examinar' => Icons.search_rounded,
  'desordem' => Icons.shuffle_rounded,
  'compartilhar' => Icons.diversity_3_rounded,
  'conversao' => Icons.swap_calls_rounded,
  'corrupcao' => Icons.lock_open_rounded,
  'golpe' => Icons.gavel_rounded,
  _ => Icons.campaign_rounded,
};

/// Frase da ação atual para o banner da mesa ("Fulano alega ser
/// Duque e taxa", "Fulano deu um Golpe de Estado"…).
String _fraseAcao(
  String atorNome,
  Map<String, Object?> acaoAtual,
  String Function(String id) nomeDe,
) {
  final tipo = pvStr(acaoAtual['tipo']);
  final alvoId = pvStr(acaoAtual['alvoId']);
  final alvo = alvoId.isEmpty ? '' : nomeDe(alvoId);
  final papel = pvStr(acaoAtual['papelAlegado']);
  final alega = papel.isEmpty ? '' : ' alega ser ${golpeNomePapel(papel)} e';
  return switch (tipo) {
    'renda' => '$atorNome pega a Renda (+1).',
    'ajuda' => '$atorNome pede Ajuda Externa (+2).',
    'taxar' => '$atorNome$alega taxa (+3).',
    'apostar' => '$atorNome$alega aposta.',
    'cooperar' => '$atorNome$alega coopera e dá 1 a $alvo.',
    'assassinar' => '$atorNome$alega assassina uma influência de $alvo!',
    'extorquir' => '$atorNome$alega extorque $alvo.',
    'trocar' || 'trocar_inquisidor' => '$atorNome$alega troca com a Corte.',
    'examinar' => '$atorNome$alega examina uma carta de $alvo.',
    'desordem' => '$atorNome$alega faz Desordem com $alvo.',
    'compartilhar' => '$atorNome$alega chama todo mundo a Compartilhar.',
    'conversao' => '$atorNome converte ${alvo.isEmpty ? 'a si' : alvo}.',
    'corrupcao' => '$atorNome alega não ter o Duque/substituto e quer o Asilo!',
    'golpe' => '$atorNome deu um Golpe de Estado em $alvo!',
    _ => '$atorNome fez a jogada.',
  };
}

// ---------------------------------------------------------------------------
// Fundo: palácio de vidro à noite, porta do cofre e poeira dourada
// ---------------------------------------------------------------------------

class _FundoCofre extends StatelessWidget {
  const _FundoCofre({this.intensidade = 1});
  final double intensidade;

  @override
  Widget build(BuildContext context) {
    // Fundo caverna fixo da casca com véu esmeralda do GOLPE por
    // cima: a identidade do jogo sem apagar a estrutura geral.
    return Stack(
      fit: StackFit.expand,
      children: [
        const TurmoraFundoCaverna(),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _esmeralda.withValues(alpha: 0.38 * intensidade),
                _noite.withValues(alpha: 0.55 * intensidade),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Símbolos dos papéis, desenhados em código
// ---------------------------------------------------------------------------

/// Desenha o símbolo grande do papel dentro de [area] (selo e
/// cédula vetorial de reserva; a carta usa o retrato gerado).
void _desenharSimbolo(Canvas canvas, String papelId, Rect area, Color cor) {
  final traco = Paint()
    ..color = cor
    ..style = PaintingStyle.stroke
    ..strokeWidth = area.width * 0.055
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final cheio = Paint()..color = cor;
  final c = area.center;
  final r = area.width / 2;

  switch (papelId) {
    case 'duque':
    case 'especulador':
      // Barras subindo com seta de alta.
      final base = c.dy + r * 0.62;
      for (var i = 0; i < 3; i++) {
        final x = c.dx - r * 0.62 + i * r * 0.52;
        final altura = r * (0.5 + i * 0.34);
        canvas.drawRect(
          Rect.fromLTWH(x, base - altura, r * 0.34, altura),
          cheio,
        );
      }
      final seta = Path()
        ..moveTo(c.dx - r * 0.72, c.dy + r * 0.1)
        ..lineTo(c.dx - r * 0.1, c.dy - r * 0.34)
        ..lineTo(c.dx + r * 0.55, c.dy - r * 0.72);
      canvas.drawPath(seta, traco);
      final ponta = Path()
        ..moveTo(c.dx + r * 0.22, c.dy - r * 0.74)
        ..lineTo(c.dx + r * 0.58, c.dy - r * 0.74)
        ..lineTo(c.dx + r * 0.56, c.dy - r * 0.38);
      canvas.drawPath(ponta, traco);
    case 'capitao':
    case 'burocrata':
      // Balança do acordo: pratos em equilíbrio.
      canvas.drawLine(
        Offset(c.dx, c.dy - r * 0.72),
        Offset(c.dx, c.dy + r * 0.55),
        traco,
      );
      canvas.drawLine(
        Offset(c.dx - r * 0.7, c.dy - r * 0.5),
        Offset(c.dx + r * 0.7, c.dy - r * 0.5),
        traco,
      );
      canvas.drawCircle(Offset(c.dx, c.dy - r * 0.72), r * 0.11, cheio);
      for (final lado in [-1.0, 1.0]) {
        final topo = Offset(c.dx + lado * r * 0.7, c.dy - r * 0.5);
        final prato = Offset(c.dx + lado * r * 0.7, c.dy + r * 0.18);
        canvas.drawLine(topo, prato + Offset(-r * 0.3, 0), traco);
        canvas.drawLine(topo, prato + Offset(r * 0.3, 0), traco);
        canvas.drawArc(
          Rect.fromCenter(center: prato, width: r * 0.66, height: r * 0.5),
          0,
          math.pi,
          false,
          traco,
        );
      }
      canvas.drawLine(
        Offset(c.dx - r * 0.34, c.dy + r * 0.72),
        Offset(c.dx + r * 0.34, c.dy + r * 0.72),
        traco,
      );
    case 'assassino':
      // Lua crescente com punhal de luz. Recorte via caminho
      // even-odd, porque o fundo da cédula/selo varia.
      final crescente = Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(Rect.fromCircle(center: c, radius: r * 0.66))
        ..addOval(
          Rect.fromCircle(
            center: c + Offset(r * 0.36, -r * 0.24),
            radius: r * 0.56,
          ),
        );
      canvas.drawPath(crescente, cheio);
      final punhal = Path()
        ..moveTo(c.dx + r * 0.62, c.dy - r * 0.78)
        ..lineTo(c.dx + r * 0.3, c.dy - r * 0.08)
        ..lineTo(c.dx + r * 0.52, c.dy - r * 0.02)
        ..close();
      canvas.drawPath(punhal, cheio);
      canvas.drawCircle(c + Offset(r * 0.72, r * 0.42), r * 0.09, cheio);
    case 'condessa':
      // Escudo com estrela de guarda.
      final escudo = Path()
        ..moveTo(c.dx, c.dy - r * 0.78)
        ..quadraticBezierTo(
          c.dx + r * 0.66,
          c.dy - r * 0.62,
          c.dx + r * 0.62,
          c.dy - r * 0.1,
        )
        ..quadraticBezierTo(
          c.dx + r * 0.58,
          c.dy + r * 0.45,
          c.dx,
          c.dy + r * 0.8,
        )
        ..quadraticBezierTo(
          c.dx - r * 0.58,
          c.dy + r * 0.45,
          c.dx - r * 0.62,
          c.dy - r * 0.1,
        )
        ..quadraticBezierTo(
          c.dx - r * 0.66,
          c.dy - r * 0.62,
          c.dx,
          c.dy - r * 0.78,
        )
        ..close();
      canvas.drawPath(escudo, traco);
      final estrela = Path();
      for (var i = 0; i < 10; i++) {
        final angulo = -math.pi / 2 + i * math.pi / 5;
        final raio = i.isEven ? r * 0.34 : r * 0.15;
        final ponto = c + Offset(math.cos(angulo), math.sin(angulo)) * raio;
        if (i == 0) {
          estrela.moveTo(ponto.dx, ponto.dy);
        } else {
          estrela.lineTo(ponto.dx, ponto.dy);
        }
      }
      estrela.close();
      canvas.drawPath(estrela, cheio);
    case 'embaixador':
    case 'inquisidor':
      // Olho que tudo vê, com raios.
      final olho = Path()
        ..moveTo(c.dx - r * 0.8, c.dy)
        ..quadraticBezierTo(c.dx, c.dy - r * 0.85, c.dx + r * 0.8, c.dy)
        ..quadraticBezierTo(c.dx, c.dy + r * 0.85, c.dx - r * 0.8, c.dy)
        ..close();
      canvas.drawPath(olho, traco);
      canvas.drawCircle(c, r * 0.3, traco);
      canvas.drawCircle(c, r * 0.14, cheio);
      for (final angulo in [-2.5, -1.57, -0.64, 0.64, 1.57, 2.5]) {
        final inicio =
            c + Offset(math.cos(angulo), math.sin(angulo)) * r * 0.92;
        final fim = c + Offset(math.cos(angulo), math.sin(angulo)) * r * 1.08;
        canvas.drawLine(inicio, fim, traco);
      }
    case 'bobo':
    case 'socialista':
      // Fechadura antiga: o segredo dos outros.
      canvas.drawCircle(Offset(c.dx, c.dy - r * 0.18), r * 0.34, cheio);
      final corpo = Path()
        ..moveTo(c.dx - r * 0.2, c.dy + r * 0.02)
        ..lineTo(c.dx + r * 0.2, c.dy + r * 0.02)
        ..lineTo(c.dx + r * 0.34, c.dy + r * 0.72)
        ..lineTo(c.dx - r * 0.34, c.dy + r * 0.72)
        ..close();
      canvas.drawPath(corpo, cheio);
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(c.dx, c.dy - r * 0.18),
          width: r * 1.5,
          height: r * 1.5,
        ),
        math.pi * 0.15,
        math.pi * 0.7,
        false,
        traco,
      );
    default:
      canvas.drawCircle(c, r * 0.5, traco);
      canvas.drawCircle(c, r * 0.16, cheio);
  }
}

/// Selo redondo com o símbolo do papel (usado em miniaturas,
/// botões de bloqueio e cabeçalhos).
class GolpeSeloPapel extends StatelessWidget {
  const GolpeSeloPapel({super.key, required this.papelId, this.tamanho = 34});

  final String papelId;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        color: _corPapel(papelId),
        shape: BoxShape.circle,
        border: Border.all(color: _ouro, width: 1.8),
      ),
      child: CustomPaint(painter: _SimboloPainter(papelId, _marfim)),
    );
  }
}

class _SimboloPainter extends CustomPainter {
  const _SimboloPainter(this.papelId, this.cor);
  final String papelId;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final margem = size.width * 0.16;
    _desenharSimbolo(
      canvas,
      papelId,
      Rect.fromLTWH(
        margem,
        margem,
        size.width - margem * 2,
        size.height - margem * 2,
      ),
      cor,
    );
  }

  @override
  bool shouldRepaint(_SimboloPainter oldDelegate) =>
      oldDelegate.papelId != papelId || oldDelegate.cor != cor;
}

// ---------------------------------------------------------------------------
// A cédula do papel: papel-moeda desenhado em código (+ arte gerada)
// ---------------------------------------------------------------------------

/// Carta de influência de um papel. Com arte gerada em
/// `assets/images/golpe/papeis/<papel>.webp`, mostra a imagem
/// dentro da moldura de cédula; sem ela, desenha o papel-moeda
/// inteiro em código (guilhochê, selo, nome e poder).
class GolpeCartaPapel extends StatelessWidget {
  const GolpeCartaPapel({
    super.key,
    required this.papelId,
    this.selecionada = false,
    this.apagada = false,
    this.selo,
    this.mostrarPoder = true,
  });

  final String papelId;
  final bool selecionada;
  final bool apagada;

  /// Selo no canto (ex.: “SUA”, “REVELADA”).
  final Widget? selo;
  final bool mostrarPoder;

  @override
  Widget build(BuildContext context) {
    final nome = golpeNomePapel(papelId);
    return Opacity(
      opacity: apagada ? 0.5 : 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selecionada ? _ouroClaro : _tinta,
            width: selecionada ? 3.5 : 2.2,
          ),
          boxShadow: [
            BoxShadow(
              color: selecionada
                  ? _ouro.withValues(alpha: 0.75)
                  : Colors.black.withValues(alpha: 0.55),
              offset: const Offset(3, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                _imagemPapel(papelId),
                fit: BoxFit.cover,
                // Os retratos são bem altos (512×1280) e o rosto fica
                // no topo: alinhar por cima, senão o recorte central
                // do cover corta a cabeça do personagem.
                alignment: Alignment.topCenter,
                filterQuality: FilterQuality.medium,
                semanticLabel: 'Carta do papel $nome',
                errorBuilder: (context, erro, pilha) => CustomPaint(
                  painter: _CedulaPainter(papelId),
                  size: Size.infinite,
                ),
              ),
              // Placa do nome: legível com ou sem arte gerada.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(6, 10, 6, 5),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        _noite.withValues(alpha: 0.88),
                      ],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          nome.toUpperCase(),
                          maxLines: 1,
                          style: _tituloCofre(tamanho: 15, respiro: 1.6),
                        ),
                      ),
                      if (mostrarPoder)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _poderCurto[papelId] ?? '',
                            maxLines: 1,
                            style: _textoCofre(
                              tamanho: 9.5,
                              cor: _corClaraPapel(papelId),
                              peso: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (selo != null) Positioned(right: 5, top: 5, child: selo!),
            ],
          ),
        ),
      ),
    );
  }
}

/// O papel-moeda vetorial: fundo na cor do papel, guilhochê de
/// arcos entrelaçados, moldura dupla dourada, selo central com o
/// símbolo e cantos de denominação.
class _CedulaPainter extends CustomPainter {
  const _CedulaPainter(this.papelId);
  final String papelId;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _corPapel(papelId),
            Color.lerp(_corPapel(papelId), _noite, 0.55)!,
          ],
        ).createShader(rect),
    );

    // Guilhochê: elipses giradas em leque, como nas cédulas.
    final fio = Paint()
      ..color = _marfim.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final centro = Offset(size.width / 2, size.height * 0.42);
    for (var i = 0; i < 18; i++) {
      canvas.save();
      canvas.translate(centro.dx, centro.dy);
      canvas.rotate(i * math.pi / 18);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width * 1.25,
          height: size.height * 0.42,
        ),
        fio,
      );
      canvas.restore();
    }

    // Moldura dupla de cédula.
    final moldura = Paint()
      ..color = _ouro.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(size.width * 0.045),
        Radius.circular(size.width * 0.06),
      ),
      moldura,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(size.width * 0.09),
        Radius.circular(size.width * 0.045),
      ),
      moldura..strokeWidth = 1,
    );

    // Selo central com o símbolo grande.
    final raioSelo = size.width * 0.3;
    canvas.drawCircle(
      centro,
      raioSelo,
      Paint()..color = _marfim.withValues(alpha: 0.94),
    );
    canvas.drawCircle(
      centro,
      raioSelo,
      Paint()
        ..color = _ouro
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawCircle(
      centro,
      raioSelo * 0.86,
      Paint()
        ..color = _corPapel(papelId).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    _desenharSimbolo(
      canvas,
      papelId,
      Rect.fromCircle(center: centro, radius: raioSelo * 0.72),
      _corPapel(papelId),
    );

    // Denominações nos cantos, como valor de cédula.
    final letra = golpeNomePapel(papelId)[0];
    for (final canto in [
      Offset(size.width * 0.14, size.height * 0.09),
      Offset(size.width * 0.86, size.height * 0.09),
    ]) {
      final texto = TextPainter(
        text: TextSpan(
          text: letra,
          style: TextStyle(
            fontFamily: 'serif',
            color: _ouroClaro,
            fontSize: size.width * 0.13,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      texto.paint(canvas, canto - Offset(texto.width / 2, texto.height / 2));
    }
  }

  @override
  bool shouldRepaint(_CedulaPainter oldDelegate) =>
      oldDelegate.papelId != papelId;
}

/// Verso da influência: cédula virada, verde-cofre com a porta
/// redonda em miniatura. É o que a mesa vê das cartas escondidas.
class GolpeCartaVerso extends StatelessWidget {
  const GolpeCartaVerso({super.key, this.apagada = false});
  final bool apagada;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: apagada ? 0.45 : 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _tinta, width: 1.8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              offset: const Offset(2, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: CustomPaint(
            painter: const _VersoPainter(),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _VersoPainter extends CustomPainter {
  const _VersoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_esmeraldaClara, _esmeralda],
        ).createShader(rect),
    );
    final fio = Paint()
      ..color = _ouro.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final centro = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < 10; i++) {
      canvas.save();
      canvas.translate(centro.dx, centro.dy);
      canvas.rotate(i * math.pi / 10);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width * 1.3,
          height: size.height * 0.4,
        ),
        fio,
      );
      canvas.restore();
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(size.width * 0.06),
        Radius.circular(size.width * 0.08),
      ),
      Paint()
        ..color = _ouro
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    final raio = size.width * 0.26;
    canvas.drawCircle(
      centro,
      raio,
      Paint()
        ..color = _ouroClaro
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var i = 0; i < 6; i++) {
      final angulo = i * math.pi / 3;
      canvas.drawLine(
        centro,
        centro + Offset(math.cos(angulo), math.sin(angulo)) * raio,
        Paint()
          ..color = _ouroClaro
          ..strokeWidth = 1.6,
      );
    }
    canvas.drawCircle(centro, raio * 0.22, Paint()..color = _ouroClaro);
  }

  @override
  bool shouldRepaint(_VersoPainter oldDelegate) => false;
}

/// Moeda de ouro com o valor dentro (saldo de um jogador).
class _Moedas extends StatelessWidget {
  const _Moedas({required this.quantidade, this.tamanho = 26});
  final int quantidade;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.35, -0.35),
          colors: [_ouroClaro, _ouro, Color(0xFF9A6B1F)],
        ),
        border: Border.all(color: _tinta, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            offset: const Offset(1.5, 2),
          ),
        ],
      ),
      child: Text(
        '$quantidade',
        style: TextStyle(
          color: _tinta,
          fontSize: tamanho * 0.46,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Peças da tela
// ---------------------------------------------------------------------------

class _BotaoCofre extends StatelessWidget {
  const _BotaoCofre({
    required this.rotulo,
    required this.onPressed,
    this.icone,
    this.cor = _ouro,
    this.corTexto = _tinta,
    this.compacto = false,
    this.efeito = EfeitoSonoro.toque,
  });

  final String rotulo;
  final VoidCallback? onPressed;
  final IconData? icone;
  final Color cor;
  final Color corTexto;
  final bool compacto;
  final EfeitoSonoro efeito;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPressed != null;
    return TurmoraPressable(
      scale: 0.97,
      child: GestureDetector(
        onTap: habilitado
            ? () {
                ServicoDeSom.instancia.efeito(efeito);
                onPressed!();
              }
            : null,
        child: Opacity(
          opacity: habilitado ? 1 : 0.45,
          child: Container(
            height: compacto ? 46 : 56,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: cor,
              borderRadius: BorderRadius.circular(14),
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

class _CardCofre extends StatelessWidget {
  const _CardCofre({required this.child, this.cor = _marfim});
  final Widget child;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cor.withValues(alpha: 0.85), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: cor.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

Widget _seloTexto(String texto, Color cor) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: cor,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: _tinta, width: 2),
    ),
    child: Text(
      texto,
      style: const TextStyle(
        color: _tinta,
        fontSize: 10,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.8,
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Como jogar (folha própria, nas cores do cofre)
// ---------------------------------------------------------------------------

void _mostrarComoJogar(BuildContext context) {
  ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
  mostrarFolhaTurmora<void>(
    context,
    titulo: 'Como jogar o GOLPE',
    icone: Icons.style_rounded,
    cor: _ouro,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (icone, titulo, texto) in const [
          (
            Icons.style_rounded,
            'Duas influências escondidas',
            'Cada um recebe 2 influências secretas e 2 moedas. '
                'Perdeu as duas influências, caiu da Corte.',
          ),
          (
            Icons.campaign_rounded,
            'Declare — mesmo sem ter o papel',
            'Renda +1, Ajuda Externa +2, Golpe de Estado por 7 — '
                'ou alegue Duque, Assassino, Capitão, Embaixador '
                'ou Condessa, tendo a carta ou blefando.',
          ),
          (
            Icons.gavel_rounded,
            'Conteste ou bloqueie',
            'Quem duvidar contesta: blefe perde influência; '
                'verdade faz quem contestou perder e a carta '
                'revelada troca com a Corte. Ajuda Externa, '
                'Assassinato e Extorsão podem ser bloqueados.',
          ),
          (
            Icons.emoji_events_rounded,
            'Último com influência vence',
            'Com 10 moedas, o Golpe de Estado é obrigatório. '
                'Expansões e A Reforma entram na configuração.',
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _ouro,
                    shape: BoxShape.circle,
                    border: Border.all(color: _tinta, width: 2),
                  ),
                  child: Icon(icone, color: _tinta, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: _textoCofre(tamanho: 15, peso: FontWeight.w900),
                      ),
                      Text(
                        texto,
                        style: _textoCofre(
                          tamanho: 12.5,
                          cor: _marfim.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        _BotaoCofre(
          rotulo: 'Entendi, vamos à Corte',
          icone: Icons.lock_open_rounded,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Configuração por etapas
// ---------------------------------------------------------------------------

class GolpeSetupScreen extends StatefulWidget {
  const GolpeSetupScreen({super.key, this.modoInicial, this.configInicial});
  final ModoDeJogo? modoInicial;
  final GolpeConfig? configInicial;

  @override
  State<GolpeSetupScreen> createState() => _GolpeSetupScreenState();
}

class _GolpeSetupScreenState extends State<GolpeSetupScreen> {
  static const _etapas = ['Expansões', 'A Reforma', 'Mesa', 'Resumo'];
  late GolpeConfig _config = widget.configInicial ?? const GolpeConfig();
  int _etapa = 0;
  int _bots = 3;
  late ModoDeJogo? _modo = widget.modoInicial;
  late ModoDeJogo? _modoAnterior = widget.modoInicial;

  @override
  void initState() {
    super.initState();
    ServicoDeSom.instancia.tocarMomento(
      MomentoSonoro.escrita,
      jogo: golpeGameId,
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
      return EscolhaModoDeJogo(
        nomeJogo: 'GOLPE',
        subtituloJogo: 'blefe, moedas e influência',
        capa: golpeCapa,
        fundo: _noite,
        fundoClaro: _esmeralda,
        destaque: _ouro,
        destaqueSecundario: _jade,
        papel: _marfim,
        tinta: _tinta,
        onEscolher: _escolherModo,
        onComoJogar: () => _mostrarComoJogar(context),
        selecionado: _modoAnterior,
      );
    }
    return Scaffold(
      backgroundColor: _noite,
      body: Stack(
        children: [
          const Positioned.fill(child: _FundoCofre(intensidade: 0.7)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Material(
                        color: _marfim.withValues(alpha: 0.14),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Voltar',
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: _marfim,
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
                              'GOLPE',
                              style: _tituloCofre(tamanho: 24, respiro: 3),
                            ),
                            Text(
                              'blefe, moedas e influência',
                              style: _textoCofre(
                                tamanho: 12.5,
                                cor: _ouroClaro,
                              ),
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
                                        ? _ouro
                                        : _marfim.withValues(alpha: 0.2),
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
                                    color: i == _etapa
                                        ? _marfim
                                        : _marfim.withValues(alpha: 0.55),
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
                        0 => _etapaExpansoes(),
                        1 => _etapaReforma(),
                        2 => _etapaRitmo(),
                        _ => _etapaResumo(),
                      },
                    ),
                  ),
                  if (!_ultima) ...[
                    _BotaoCofre(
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
                        cor: _ouroClaro,
                      ),
                  ] else ...[
                    if (_modo == ModoDeJogo.sala)
                      _BotaoCofre(
                        rotulo: 'Criar sala e mostrar QR codes',
                        icone: Icons.qr_code_2_rounded,
                        efeito: EfeitoSonoro.vinheta,
                        onPressed: () => _abrir(
                          HostRoomScreen(
                            adapter: GolpeAdapter(config: _config),
                          ),
                        ),
                      )
                    else
                      _BotaoCofre(
                        rotulo: 'Começar com $_bots bots',
                        icone: Icons.smart_toy_rounded,
                        cor: _jade,
                        corTexto: _marfim,
                        onPressed: () => _abrir(
                          GolpeSoloScreen(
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
                      cor: _ouroClaro,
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
        Text(titulo, style: _tituloCofre(tamanho: 23, respiro: 0.3)),
        const SizedBox(height: 6),
        Text(
          detalhe,
          style: _textoCofre(cor: _marfim.withValues(alpha: 0.75), tamanho: 14),
        ),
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
      cor: _ouro,
      onEscolher: onEscolher,
    );
  }

  List<GolpePapel> get _papeisPartida => golpePapeisDaPartida(
    slotDuque: _config.slotDuque,
    slotEmbaixador: _config.slotEmbaixador,
  );

  Widget _etapaExpansoes() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _pergunta(
            'Quem senta à Corte?',
            'Base clássica: Duque, Assassino, Capitão, Embaixador '
                'e Condessa. Troque o Duque e/ou o Embaixador pelas '
                'expansões, se quiser.',
          ),
          Text('No lugar do Duque', style: _textoCofre(peso: FontWeight.w900)),
          const SizedBox(height: 8),
          for (final id in golpeOpcoesSlotDuque) ...[
            _cartaoPapelOpcao(
              id: id,
              selecionado: _config.slotDuque == id,
              onTap: () =>
                  setState(() => _config = _config.copyWith(slotDuque: id)),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 6),
          Text(
            'No lugar do Embaixador',
            style: _textoCofre(peso: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          for (final id in golpeOpcoesSlotEmbaixador) ...[
            _cartaoPapelOpcao(
              id: id,
              selecionado: _config.slotEmbaixador == id,
              onTap: () => setState(
                () => _config = _config.copyWith(slotEmbaixador: id),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          _fileiraPapeis(_papeisPartida),
        ],
      ),
    );
  }

  Widget _cartaoPapelOpcao({
    required String id,
    required bool selecionado,
    required VoidCallback onTap,
  }) {
    final papel = golpePapelPorId(id)!;
    return GestureDetector(
      onTap: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selecionado
              ? _ouro.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.055),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selecionado
                ? _ouro
                : _corClaraPapel(id).withValues(alpha: 0.75),
            width: selecionado ? 2 : 1.3,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 42,
              height: 58,
              child: GolpeCartaPapel(papelId: id, mostrarPoder: false),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    papel.nome,
                    style: _textoCofre(tamanho: 15, peso: FontWeight.w900),
                  ),
                  Text(
                    papel.resumo,
                    style: _textoCofre(
                      tamanho: 12,
                      cor: _marfim.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
            ),
            if (selecionado)
              const Icon(Icons.check_circle_rounded, color: _ouro),
          ],
        ),
      ),
    );
  }

  /// Fileira das cartas em jogo, cabendo inteira sem rolagem.
  Widget _fileiraPapeis(List<GolpePapel> papeis) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const espaco = 8.0;
        final largura =
            (constraints.maxWidth - espaco * (papeis.length - 1)) /
            papeis.length;
        final altura = math.min(largura / 0.72, 118.0);
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < papeis.length; i++) ...[
              if (i > 0) const SizedBox(width: espaco),
              SizedBox(
                width: altura * 0.72,
                height: altura,
                child: GolpeCartaPapel(
                  papelId: papeis[i].id,
                  mostrarPoder: false,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _etapaReforma() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pergunta(
          'A Reforma entra?',
          'Católicos e Protestantes alternados e o Asilo no meio. '
              'Mesma religião não ataca nem bloqueia a Ajuda '
              'Externa do outro; Conversão paga ao Asilo e a '
              'Corrupção pode levar tudo.',
        ),
        PartyInterruptor(
          titulo: 'A Reforma',
          descricao: 'Religiões, Asilo, Conversão e Corrupção',
          ligado: _config.reforma,
          cor: _ouro,
          onMudar: (valor) =>
              setState(() => _config = _config.copyWith(reforma: valor)),
        ),
        if (_config.reforma) ...[
          const SizedBox(height: 18),
          Text(
            'Religião de quem começa',
            style: _textoCofre(peso: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          _opcoes(
            const [('catolico', 'Católico'), ('protestante', 'Protestante')],
            _config.religiaoInicial,
            (id) =>
                setState(() => _config = _config.copyWith(religiaoInicial: id)),
          ),
          const SizedBox(height: 10),
          Text(
            'Os demais alternam a partir do jogador inicial.',
            textAlign: TextAlign.center,
            style: _textoCofre(
              tamanho: 12.5,
              cor: _marfim.withValues(alpha: 0.7),
            ),
          ),
        ],
        const Spacer(),
        _CardCofre(
          cor: _jade,
          child: Row(
            children: [
              const Icon(Icons.account_balance_rounded, color: _jade, size: 34),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Cada um começa com 2 influências e 2 moedas. '
                  'Com 10 moedas, o Golpe de Estado é obrigatório.',
                  style: _textoCofre(tamanho: 13.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _etapaRitmo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pergunta(
          'Mesa sem tempo',
          'Nenhuma fase tem relógio: o turno espera a ação, a '
              'contestação espera todos contestarem ou passarem '
              'e o bloqueio espera quem pode bloquear.',
        ),
        _CardCofre(
          cor: _jade,
          child: Row(
            children: [
              const Icon(
                Icons.hourglass_disabled_rounded,
                color: _jade,
                size: 34,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Ação, depois contestação, depois bloqueio e '
                  'contestação do bloqueio. Só avança quando '
                  'todos responderem.',
                  style: _textoCofre(tamanho: 13.5),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        if (_modo == ModoDeJogo.solo) ...[
          Text('Quantos bots?', style: _textoCofre(peso: FontWeight.w900)),
          const SizedBox(height: 10),
          _opcoes(
            [for (var n = 2; n <= 5; n++) ('$n', '$n bots')],
            '$_bots',
            (id) => setState(() => _bots = int.parse(id)),
          ),
          const SizedBox(height: 8),
          Text(
            'Você mais $_bots bots: mesa de ${_bots + 1} no cofre.',
            style: _textoCofre(
              tamanho: 12.5,
              cor: _marfim.withValues(alpha: 0.65),
            ),
          ),
        ],
      ],
    );
  }

  Widget _etapaResumo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pergunta(
          'A Corte está montada',
          _modo == ModoDeJogo.sala
              ? 'Crie a sala e mostre os QR codes: a turma entra '
                    'cada um no seu celular, no mesmo Wi-Fi.'
              : 'Você e a turma de bots, para testar o blefe.',
        ),
        _CardCofre(
          cor: _ouro,
          child: Column(
            children: [
              _linhaResumo(
                'Personagens',
                _papeisPartida.map((p) => p.nome).join(', '),
              ),
              _linhaResumo(
                'A Reforma',
                _config.reforma
                    ? 'ligada · começa '
                          '${golpeNomeReligiao(_config.religiaoInicial)}'
                    : 'desligada',
              ),
              _linhaResumo('Começo', '2 influências e 2 moedas'),
              _linhaResumo('Tempo', 'sem tempo — fases esperam todos'),
              _linhaResumo(
                'Mesa',
                _modo == ModoDeJogo.sala
                    ? 'sala por QR, cada um no seu celular'
                    : 'você + $_bots bots',
                ultima: true,
              ),
            ],
          ),
        ),
        const Spacer(),
        _fileiraPapeis(_papeisPartida),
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
            width: 112,
            child: Text(
              rotulo.toUpperCase(),
              style: _rotuloCofre(tamanho: 10, cor: _jade),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: _textoCofre(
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

class GolpeSoloScreen extends StatefulWidget {
  const GolpeSoloScreen({
    super.key,
    required this.config,
    required this.quantidadeBots,
  });

  final GolpeConfig config;
  final int quantidadeBots;

  @override
  State<GolpeSoloScreen> createState() => _GolpeSoloScreenState();
}

class _GolpeSoloScreenState extends State<GolpeSoloScreen> {
  GolpeSoloSession? _session;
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
      _session = GolpeSoloSession(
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
                ? const Center(child: CircularProgressIndicator(color: _ouro))
                : GolpeView(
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
                    side: BorderSide(color: _ouro.withValues(alpha: 0.7)),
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
// Partida
// ---------------------------------------------------------------------------

class GolpeView extends StatefulWidget {
  const GolpeView({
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
  State<GolpeView> createState() => _GolpeViewState();
}

class _GolpeViewState extends State<GolpeView> {
  final _registradorFim = RegistradorFimDePartida();

  /// Seleção local do turno (ação e alvo) — só vira declaração no
  /// botão final; declarou, travou.
  String? _acaoSelecionada;
  String? _alvoSelecionado;

  /// Passo local da decisão do turno: `acoes` (só as normais,
  /// sem carta), `cartas` (todas as cartas em jogo para alegar,
  /// inclusive blefando) ou `carta` (ações da carta escolhida).
  String _etapaTurno = 'acoes';
  String? _papelEscolhido;

  /// Seleção local das pendências (carta a revelar / cartas a manter).
  int? _cartaParaPerder;
  int? _devolverAlvoSelecionado;
  final Set<int> _manterSelecionadas = {};

  String _faseSom = '';
  String _chaveSelecao = '';
  bool _fimCelebrado = false;

  Map<String, Object?> get _view => widget.view;
  String get _fase => pvStr(_view['fase'], 'aguardando');
  String get _meuId => pvStr(_view['meuId']);
  bool get _deitada => _fase == 'fim';

  List<Map<String, Object?>> get _jogadores => pvMapList(_view['jogadores']);

  Map<String, Object?> _jogador(String? id) {
    for (final jogador in _jogadores) {
      if (pvStr(jogador['id']) == id) return jogador;
    }
    return const {};
  }

  String _nomeDe(String id) {
    if (id == _meuId) return 'Você';
    final nome = pvStr(_jogador(id)['nome']);
    return nome.isEmpty ? 'Alguém' : nome;
  }

  bool get _euEliminado => pvBool(_jogador(_meuId)['eliminado']);

  int get _confirmados {
    final confirmados = _view['confirmados'];
    if (confirmados is List) return confirmados.length;
    return pvInt(confirmados);
  }

  @override
  void initState() {
    super.initState();
    _aplicarFase();
  }

  @override
  void didUpdateWidget(GolpeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _aplicarFase();
    // Nova etapa (fase, rodada, ator ou pendência): limpa a seleção
    // local para nunca declarar com resíduo da etapa anterior.
    final pendencia = pvMap(_view['pendencia']);
    final chave =
        '$_fase-${pvInt(_view['rodada'])}-${pvStr(_view['atorId'])}-'
        '${pvStr(pendencia['tipo'])}-${pvStr(pendencia['jogadorId'])}';
    if (chave != _chaveSelecao) {
      _chaveSelecao = chave;
      _acaoSelecionada = null;
      _alvoSelecionado = null;
      _etapaTurno = 'acoes';
      _papelEscolhido = null;
      _cartaParaPerder = null;
      _devolverAlvoSelecionado = null;
      _manterSelecionadas.clear();
    }
  }

  void _aplicarFase() {
    partyAplicarOrientacao(_deitada);
    if (_fase == _faseSom) return;
    final anterior = _faseSom;
    _faseSom = _fase;
    final momento = switch (_fase) {
      'janela' || 'janela_bloqueio' => MomentoSonoro.votacao,
      'resultado' => MomentoSonoro.revelacao,
      'fim' => MomentoSonoro.podio,
      _ => MomentoSonoro.escrita,
    };
    ServicoDeSom.instancia.tocarMomento(momento, jogo: golpeGameId);
    if ((_fase == 'janela' || _fase == 'janela_bloqueio') &&
        anterior == 'turno') {
      ServicoDeSom.instancia.efeito(EfeitoSonoro.tensao, volumeRelativo: 0.7);
    }
    if (_fase == 'resultado' && anterior != 'resultado') {
      ServicoDeSom.instancia.efeito(
        EfeitoSonoro.revelacao,
        volumeRelativo: 0.85,
      );
    }
    if (_fase == 'fim' && !_fimCelebrado) {
      _fimCelebrado = true;
      final euVenci = pvStr(_view['vencedorId']) == _meuId;
      ServicoDeSom.instancia.efeito(
        euVenci ? EfeitoSonoro.vitoria : EfeitoSonoro.derrota,
        volumeRelativo: 0.9,
      );
    }
    if (_fase != 'fim') _fimCelebrado = false;
  }

  @override
  void dispose() {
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
      jogo: JogoTurmora.golpe,
      view: widget.view,
    );
    return Material(
      color: _noite,
      child: Stack(
        children: [
          const Positioned.fill(child: _FundoCofre()),
          Positioned.fill(
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, widget.topInset, 16, 14),
                child: switch (_fase) {
                  'explicacao' => _explicacao(),
                  'turno' ||
                  'janela' ||
                  'janela_bloqueio' ||
                  'pendencia' => _mesa(),
                  'resultado' => _resultado(),
                  'fim' => ConfeteTurmora(child: _fim()),
                  _ => _aguardando(),
                },
              ),
            ),
          ),
          PartyAvisoGirar(querDeitada: _deitada),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ Topo
  Widget _topo(String rotulo) {
    final eu = _jogador(_meuId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'GOLPE · RODADA ${pvInt(_view['rodada'], 1)}',
                style: _rotuloCofre(tamanho: 10.5),
              ),
            ),
            if (pvBool(_view['reforma'])) ...[
              _seloTexto('ASILO ${pvInt(_view['asilo'])}', _ouroClaro),
              const SizedBox(width: 8),
            ],
            if (eu.isNotEmpty) ...[
              _Moedas(quantidade: pvInt(eu['moedas']), tamanho: 24),
              const SizedBox(width: 8),
            ],
            if (widget.isHost &&
                _fase != 'fim' &&
                _fase != 'explicacao' &&
                _fase != 'aguardando')
              IconButton(
                tooltip: 'Avançar etapa (anfitrião)',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.fast_forward_rounded,
                  color: _ouroClaro,
                  size: 20,
                ),
                onPressed: () => _agir('avancar'),
              ),
            const BotaoDeSom(tamanho: 30),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          rotulo,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: _tituloCofre(tamanho: 22, respiro: 0.3),
        ),
      ],
    );
  }

  Widget _confirmarBar(String rotulo, {bool compacto = false}) {
    return PartyConfirmBar(
      jogadores: _jogadores,
      confirmados: pvStrList(_view['confirmados']),
      euConfirmei: pvBool(_view['euConfirmei']),
      rotulo: rotulo,
      cor: _jade,
      compacto: compacto,
      onConfirmar: () => _agir('confirmar'),
    );
  }

  // ------------------------------------------------------- Aguardando
  Widget _aguardando() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _topo('Abrindo a Corte…'),
        const Spacer(),
        const Center(child: CircularProgressIndicator(color: _ouro)),
        const SizedBox(height: 16),
        Text(
          'Embaralhando as influências e contando as moedas.',
          textAlign: TextAlign.center,
          style: _textoCofre(cor: _marfim.withValues(alpha: 0.75)),
        ),
        const Spacer(),
      ],
    );
  }

  // ------------------------------------------------------- Explicação
  Widget _explicacao() {
    final elenco = [
      for (final id in pvStrList(_view['papeisEmJogo']))
        if (golpePapelPorId(id) != null) golpePapelPorId(id)!,
    ];
    final minhas = pvStrList(_view['minhasCartas']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _topo('A Corte abriu. Quem manda aqui?'),
        const SizedBox(height: 12),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final deitada = constraints.maxWidth > constraints.maxHeight;
              final passos = _CardCofre(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: 330,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _passo(
                          Icons.campaign_rounded,
                          'Declare, mesmo blefando',
                          'Na sua vez, use uma ação normal ou toque '
                              'em Usar uma carta, escolha a carta e a '
                              'ação dela — tendo a carta ou blefando. '
                              'Declarou, travou.',
                        ),
                        _passo(
                          Icons.gavel_rounded,
                          'Conteste quem mentir',
                          'Duvidou? Conteste. Blefe descoberto perde '
                              'influência; contestação errada também, e '
                              'a carta revelada troca com a Corte.',
                        ),
                        _passo(
                          Icons.shield_rounded,
                          'Bloqueie com o papel certo',
                          'Duque/substituto barra a Ajuda Externa, '
                              'Condessa barra o Assassinato e Capitão ou '
                              'Embaixador/substituto barra a Extorsão.',
                        ),
                        _passo(
                          Icons.emoji_events_rounded,
                          'Último com influência vence',
                          'Perdeu as duas cartas, caiu. Com 10 moedas, '
                              'o Golpe de Estado de 7 é obrigatório.',
                          ultimo: true,
                        ),
                      ],
                    ),
                  ),
                ),
              );
              final lado = Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('PERSONAGENS DA MESA', style: _rotuloCofre(tamanho: 10)),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      for (final papel in elenco)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GolpeSeloPapel(papelId: papel.id, tamanho: 40),
                            const SizedBox(height: 3),
                            Text(
                              papel.nome,
                              style: _textoCofre(
                                tamanho: 11,
                                peso: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  if (minhas.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'SUAS INFLUÊNCIAS (SÓ VOCÊ VÊ)',
                      style: _rotuloCofre(tamanho: 10, cor: _jade),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < minhas.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          SizedBox(
                            width: 76,
                            height: 106,
                            child: GolpeCartaPapel(papelId: minhas[i]),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              );
              final ladoAjustado = FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(width: 340, child: lado),
              );
              return deitada
                  ? Row(
                      children: [
                        Expanded(child: Center(child: ladoAjustado)),
                        const SizedBox(width: 16),
                        Expanded(flex: 2, child: Center(child: passos)),
                      ],
                    )
                  : Column(
                      children: [
                        Expanded(child: Center(child: ladoAjustado)),
                        const SizedBox(height: 12),
                        Expanded(flex: 2, child: Center(child: passos)),
                      ],
                    );
            },
          ),
        ),
        const SizedBox(height: 12),
        _confirmarBar('Entendi, pode começar!'),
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
      padding: EdgeInsets.only(bottom: ultimo ? 0 : 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _ouro,
              shape: BoxShape.circle,
              border: Border.all(color: _tinta, width: 2),
            ),
            child: Icon(icone, color: _tinta, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: _textoCofre(tamanho: 15, peso: FontWeight.w900),
                ),
                Text(
                  texto,
                  textAlign: TextAlign.justify,
                  style: _textoCofre(
                    cor: _marfim.withValues(alpha: 0.78),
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

  // ------------------------------------------------------------ Mesa
  /// Tela da mesa: turno, janela de contestação/bloqueio e
  /// pendências compartilham o mesmo palco — rivais em volta,
  /// ação atual em destaque, minhas influências embaixo e a
  /// decisão da etapa no meio. Em pé para decidir; deitado, a
  /// mesa vai para a esquerda e a decisão para a direita.
  Widget _mesa() {
    final titulo = switch (_fase) {
      'turno' => _tituloTurno(),
      'janela' =>
        pvStr(_view['etapaJanela']) == 'bloqueio'
            ? 'Fase de bloqueio'
            : 'Fase de contestação',
      'janela_bloqueio' => 'Contestação do bloqueio',
      'pendencia' => _tituloPendencia(),
      _ => 'GOLPE',
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final deitada = constraints.maxWidth > constraints.maxHeight;
        if (deitada) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _topo(titulo),
                    const SizedBox(height: 8),
                    Expanded(child: _rivais()),
                    const SizedBox(height: 8),
                    _minhasCartas(altura: 84),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _bannerAcao(),
                    const SizedBox(height: 8),
                    Expanded(child: _decisao()),
                    const SizedBox(height: 8),
                    _historico(),
                  ],
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _topo(titulo),
            const SizedBox(height: 8),
            _rivais(),
            const SizedBox(height: 8),
            _bannerAcao(),
            const SizedBox(height: 8),
            Expanded(child: _decisao()),
            const SizedBox(height: 8),
            _historico(),
            const SizedBox(height: 8),
            _minhasCartas(altura: 88),
          ],
        );
      },
    );
  }

  String _tituloTurno() {
    if (_euEliminado) return 'Você caiu da Corte…';
    if (pvBool(_view['possoAgir'])) return 'Sua vez de declarar!';
    final atorId = pvStr(_view['atorId']);
    return atorId.isEmpty ? 'A mesa decide…' : 'Vez de ${_nomeDe(atorId)}…';
  }

  String _tituloPendencia() {
    final pendencia = pvMap(_view['pendencia']);
    final jogadorId = pvStr(pendencia['jogadorId']);
    final souEu = jogadorId == _meuId;
    return switch (pvStr(pendencia['tipo'])) {
      'perder_influencia' =>
        souEu
            ? 'Revele uma influência!'
            : '${_nomeDe(jogadorId)} perde influência…',
      'trocar_cartas' =>
        souEu ? 'Escolha com quais ficar' : '${_nomeDe(jogadorId)} troca…',
      'examinar_escolher' =>
        souEu
            ? 'Mostre uma carta para Examinar'
            : '${_nomeDe(jogadorId)} mostra uma carta…',
      'examinar_decidir' => souEu ? 'Carta examinada!' : 'Examinando a carta…',
      'desordem_alvo' =>
        souEu
            ? 'Entregue uma carta na Desordem'
            : '${_nomeDe(jogadorId)} entrega uma carta…',
      'desordem_trocar' =>
        souEu ? 'Arrumando a Desordem' : 'Desordem acontecendo…',
      'compartilhar_escolher' =>
        souEu
            ? 'Compartilhar: moeda ou carta?'
            : '${_nomeDe(jogadorId)} está compartilhando…',
      'compartilhar_juntar' =>
        souEu ? 'Junte uma carta da sua mão' : 'Juntando as cartas…',
      'compartilhar_ficar' =>
        souEu ? 'Escolha a carta para ficar' : 'Escolhendo do bolo…',
      _ => 'Resolvendo a jogada…',
    };
  }

  /// Rivais em volta da mesa, numa faixa única que encolhe para
  /// caber inteira (sala cheia tem até 9 rivais): avatar, nome,
  /// moedas e as influências (versos escondidos + cédulas
  /// reveladas). Alvo se escolhe na grade grande da decisão.
  Widget _rivais() {
    final rivais = [
      for (final jogador in _jogadores)
        if (pvStr(jogador['id']) != _meuId) jogador,
    ];
    if (rivais.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        const espaco = 7.0;
        final largura = math.min(
          108.0,
          (constraints.maxWidth - espaco * (rivais.length - 1)) / rivais.length,
        );
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < rivais.length; i++) ...[
              if (i > 0) const SizedBox(width: espaco),
              SizedBox(
                width: largura,
                height: 84,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: _tileRival(rivais[i]),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _tileRival(Map<String, Object?> jogador) {
    final id = pvStr(jogador['id']);
    final eliminado = pvBool(jogador['eliminado']);
    final ehVez = pvBool(jogador['ehVez']) || pvStr(_view['atorId']) == id;
    final ehAlvo = _alvoSelecionado == id;
    final reveladas = pvStrList(jogador['cartasReveladas']);
    final escondidas = math.max(
      0,
      math.min(pvInt(jogador['influencias']), 2 - reveladas.length),
    );
    return Container(
      width: 108,
      padding: const EdgeInsets.fromLTRB(7, 7, 7, 6),
      decoration: BoxDecoration(
        color: ehAlvo
            ? _ouro.withValues(alpha: 0.3)
            : Colors.white.withValues(alpha: eliminado ? 0.03 : 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ehAlvo || (ehVez && !eliminado)
              ? _ouroClaro
              : _jade.withValues(alpha: 0.55),
          width: ehAlvo || ehVez ? 2.6 : 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            offset: const Offset(2, 3),
          ),
        ],
      ),
      child: Opacity(
        opacity: eliminado || jogador['conectado'] == false ? 0.55 : 1,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                PlayerAvatar(
                  avatarId: pvAvatarId(jogador),
                  corId: pvCorId(jogador),
                  estilo: pvEstilo(jogador),
                  size: 30,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    pvStr(jogador['nome']),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _textoCofre(
                      tamanho: 12.5,
                      cor: _marfim,
                      peso: FontWeight.w900,
                    ),
                  ),
                ),
                _Moedas(quantidade: pvInt(jogador['moedas']), tamanho: 22),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < escondidas; i++) ...[
                    if (i > 0) const SizedBox(width: 5),
                    const SizedBox(
                      width: 30,
                      height: 42,
                      child: GolpeCartaVerso(),
                    ),
                  ],
                  for (var i = 0; i < reveladas.length; i++) ...[
                    if (i > 0 || escondidas > 0) const SizedBox(width: 5),
                    SizedBox(
                      width: 30,
                      height: 42,
                      child: GolpeCartaPapel(
                        papelId: reveladas[i],
                        mostrarPoder: false,
                        apagada: true,
                      ),
                    ),
                  ],
                  if (pvStr(jogador['religiao']).isNotEmpty) ...[
                    const SizedBox(width: 5),
                    _seloTexto(
                      pvStr(jogador['religiao']) == 'catolico' ? 'CAT' : 'PROT',
                      pvStr(jogador['religiao']) == 'catolico'
                          ? _ouroClaro
                          : _jade,
                    ),
                  ],
                  if (eliminado) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.heart_broken_rounded,
                      size: 18,
                      color: _vinhoClaro,
                    ),
                  ] else if (ehVez) ...[
                    const SizedBox(width: 6),
                    _seloTexto('VEZ', _ouroClaro),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Banner da ação atual (ou do bloqueio) em destaque no centro.
  Widget _bannerAcao() {
    final bloqueio = pvMap(_view['bloqueio']);
    final acaoAtual = pvMap(_view['acaoAtual']);
    String? frase;
    String? papelDestaque;
    var cor = _ouro;
    if (bloqueio.isNotEmpty && _fase == 'janela_bloqueio') {
      final papel = pvStr(bloqueio['papel']);
      papelDestaque = papel;
      cor = _jade;
      frase =
          '${_nomeDe(pvStr(bloqueio['jogadorId']))} bloqueia alegando '
          'ser ${golpeNomePapel(papel)}!';
    } else if (acaoAtual.isNotEmpty &&
        (_fase == 'janela' || _fase == 'pendencia')) {
      papelDestaque = pvStr(acaoAtual['papelAlegado']);
      if (pvStr(acaoAtual['tipo']) == 'golpe') cor = _vinhoClaro;
      frase = _fraseAcao(
        _nomeDe(pvStr(acaoAtual['atorId'], pvStr(_view['atorId']))),
        acaoAtual,
        _nomeDe,
      );
    }
    if (frase == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cor.withValues(alpha: 0.9), width: 1.4),
      ),
      child: Row(
        children: [
          if (papelDestaque != null && papelDestaque.isNotEmpty) ...[
            GolpeSeloPapel(papelId: papelDestaque, tamanho: 36),
            const SizedBox(width: 10),
          ] else ...[
            Icon(Icons.campaign_rounded, color: _ouroClaro, size: 26),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              frase,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _textoCofre(
                tamanho: 14.5,
                peso: FontWeight.w900,
                altura: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Últimos lances da mesa, curtinhos.
  Widget _historico() {
    final historico = pvStrList(_view['historico']);
    if (historico.isEmpty) return const SizedBox.shrink();
    final ultimos = [historico.last];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final linha in ultimos)
          Text(
            '· $linha',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _textoCofre(
              tamanho: 11.5,
              cor: _marfim.withValues(alpha: 0.6),
              peso: FontWeight.w600,
            ),
          ),
      ],
    );
  }

  /// Minhas influências grandes embaixo, com meu saldo ao lado.
  Widget _minhasCartas({required double altura}) {
    final minhas = pvStrList(_view['minhasCartas']);
    final eu = _jogador(_meuId);
    final reveladas = pvStrList(eu['cartasReveladas']);
    if (minhas.isEmpty && reveladas.isEmpty) {
      return SizedBox(
        height: altura,
        child: Center(
          child: Text(
            _euEliminado
                ? 'Suas influências caíram. Assista ao desfecho!'
                : 'Suas influências chegam já já…',
            textAlign: TextAlign.center,
            style: _textoCofre(cor: _marfim.withValues(alpha: 0.75)),
          ),
        ),
      );
    }
    final largura = altura * 0.72;
    return SizedBox(
      height: altura,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Moedas(quantidade: pvInt(eu['moedas']), tamanho: 40),
              const SizedBox(height: 4),
              Text(
                pvStr(eu['religiao']).isEmpty
                    ? 'suas moedas'
                    : golpeNomeReligiao(pvStr(eu['religiao'])),
                style: _textoCofre(
                  tamanho: 10.5,
                  cor: _ouroClaro,
                  peso: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          for (var i = 0; i < minhas.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            SizedBox(
              width: largura,
              height: altura,
              child: GolpeCartaPapel(papelId: minhas[i]),
            ),
          ],
          for (var i = 0; i < reveladas.length; i++) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: largura,
              height: altura,
              child: GolpeCartaPapel(
                papelId: reveladas[i],
                apagada: true,
                selo: _seloTexto('CAIU', _vinhoClaro),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --------------------------------------------------------- Decisão
  Widget _decisao() {
    return switch (_fase) {
      'turno' => _decisaoTurno(),
      'janela' => _decisaoJanela(bloqueio: false),
      'janela_bloqueio' => _decisaoJanela(bloqueio: true),
      'pendencia' => _decisaoPendencia(),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _esperando(String frase, {IconData icone = Icons.hourglass_top}) {
    final total = _jogadores.where((j) => !pvBool(j['eliminado'])).length;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, color: _ouro, size: 44),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              frase,
              textAlign: TextAlign.center,
              style: _textoCofre(
                tamanho: 14.5,
                cor: _marfim.withValues(alpha: 0.85),
              ),
            ),
          ),
          if (_confirmados > 0 && total > 0) ...[
            const SizedBox(height: 8),
            Text(
              '$_confirmados de $total já se posicionaram',
              style: _textoCofre(
                tamanho: 12,
                cor: _ouroClaro,
                peso: FontWeight.w900,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ----------------------------------------------------------- Turno
  Widget _decisaoTurno() {
    if (_euEliminado) {
      return _esperando(
        'Você está fora, mas a Corte continua: veja quem blefa melhor.',
        icone: Icons.visibility_rounded,
      );
    }
    if (!pvBool(_view['possoAgir'])) {
      final atorId = pvStr(_view['atorId']);
      return _esperando(
        atorId.isEmpty
            ? 'A mesa está decidindo a próxima jogada…'
            : '${_nomeDe(atorId)} está pensando a jogada. '
                  'Prepare sua contestação!',
        icone: Icons.psychology_rounded,
      );
    }
    final possiveis = pvStrList(_view['acoesPossiveis']);
    final acoes = [
      for (final acao in golpeAcoes)
        if (possiveis.contains(acao.id)) acao,
    ];
    if (acoes.isEmpty) {
      return _esperando('Nenhuma ação liberada agora…');
    }
    // Ações normais não alegam carta nenhuma. As de carta só
    // aparecem depois de tocar em “Usar uma carta” e escolher
    // qual carta vai alegar — tendo ela na mão ou blefando.
    final normais = [
      for (final acao in acoes)
        if (acao.papelAlegado.isEmpty) acao,
    ];
    final selecionada =
        _acaoSelecionada != null && possiveis.contains(_acaoSelecionada)
        ? golpeAcaoPorId(_acaoSelecionada!)
        : null;
    final escolhendoAlvo =
        selecionada != null &&
        (selecionada.precisaAlvo || selecionada.id == 'conversao');
    final declarar = _BotaoCofre(
      rotulo: selecionada == null
          ? 'Escolha uma ação'
          : escolhendoAlvo && _alvoSelecionado == null
          ? 'Escolha o alvo'
          : 'Declarar: ${selecionada.nome}'
                '${_alvoSelecionado == null ? '' : ' em ${_nomeDe(_alvoSelecionado!)}'}',
      icone: Icons.campaign_rounded,
      cor: selecionada?.id == 'golpe' ? _vinho : _ouro,
      corTexto: selecionada?.id == 'golpe' ? _marfim : _tinta,
      efeito: EfeitoSonoro.envio,
      onPressed:
          selecionada == null || (escolhendoAlvo && _alvoSelecionado == null)
          ? null
          : () => _agir('agir', {
              'acao': selecionada.id,
              if (_alvoSelecionado != null) 'alvoId': _alvoSelecionado,
            }),
    );

    if (escolhendoAlvo) {
      final veioDeCarta = selecionada.papelAlegado.isNotEmpty;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            veioDeCarta
                ? '${golpeNomePapel(selecionada.papelAlegado)} · '
                      '${selecionada.nome}: quem é o alvo?'
                : '${selecionada.nome}: quem é o alvo?',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: _textoCofre(
              tamanho: 12.5,
              cor: _marfim.withValues(alpha: 0.8),
              peso: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _gradeAlvos()),
          const SizedBox(height: 8),
          Row(
            children: [
              _BotaoCofre(
                rotulo: veioDeCarta ? 'Voltar à carta' : 'Ações normais',
                icone: Icons.arrow_back_rounded,
                cor: _marfim.withValues(alpha: 0.16),
                corTexto: _marfim,
                compacto: true,
                onPressed: () => setState(() {
                  _acaoSelecionada = null;
                  _alvoSelecionado = null;
                  _etapaTurno = veioDeCarta ? 'carta' : 'acoes';
                }),
              ),
              const SizedBox(width: 10),
              Expanded(child: declarar),
            ],
          ),
        ],
      );
    }

    if (_etapaTurno == 'cartas') {
      return _escolhaCartaParaUsar();
    }
    if (_etapaTurno == 'carta' && _papelEscolhido != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _acoesDaCarta(_papelEscolhido!, possiveis)),
          const SizedBox(height: 8),
          Row(
            children: [
              _BotaoCofre(
                rotulo: 'Cartas',
                icone: Icons.arrow_back_rounded,
                cor: _marfim.withValues(alpha: 0.16),
                corTexto: _marfim,
                compacto: true,
                onPressed: () => setState(() {
                  _acaoSelecionada = null;
                  _alvoSelecionado = null;
                  _etapaTurno = 'cartas';
                }),
              ),
              const SizedBox(width: 10),
              Expanded(child: declarar),
            ],
          ),
        ],
      );
    }

    final golpeObrigatorio =
        possiveis.length == 1 && possiveis.first == 'golpe';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          golpeObrigatorio
              ? 'Com 10 ou mais moedas, o Golpe de Estado é obrigatório.'
              : 'Ações normais — sem usar carta nenhuma.',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: _textoCofre(
            tamanho: 12.5,
            cor: _marfim.withValues(alpha: 0.8),
            peso: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(child: _gradeAcoes(normais)),
        if (!golpeObrigatorio) ...[
          const SizedBox(height: 8),
          _BotaoCofre(
            rotulo: 'Usar uma carta',
            icone: Icons.style_rounded,
            cor: _jade,
            corTexto: _marfim,
            onPressed: () => setState(() {
              _acaoSelecionada = null;
              _alvoSelecionado = null;
              _papelEscolhido = null;
              _etapaTurno = 'cartas';
            }),
          ),
        ],
        const SizedBox(height: 8),
        declarar,
      ],
    );
  }

  /// Todas as cartas em jogo para alegar, não só as da mão:
  /// escolher uma que você não tem é blefe, e faz parte.
  Widget _escolhaCartaParaUsar() {
    var papeis = pvStrList(_view['papeisEmJogo']);
    if (papeis.isEmpty) {
      final config = pvMap(_view['configuracao']);
      papeis = [
        pvStr(config['slotDuque'], 'duque'),
        'assassino',
        'capitao',
        pvStr(config['slotEmbaixador'], 'embaixador'),
        'condessa',
      ];
    }
    final minhas = pvStrList(_view['minhasCartas']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Qual carta você vai alegar?',
          textAlign: TextAlign.center,
          style: _tituloCofre(tamanho: 19, respiro: 0.2),
        ),
        Text(
          'Pode escolher qualquer uma — mesmo blefando.',
          textAlign: TextAlign.center,
          style: _textoCofre(
            tamanho: 12,
            cor: _ouroClaro,
            peso: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final deitada = constraints.maxWidth > 520;
              final linhas = deitada
                  ? [papeis]
                  : [papeis.take(3).toList(), papeis.skip(3).toList()];
              const espaco = 9.0;
              final maiorLinha = linhas.fold<int>(
                1,
                (maior, linha) => math.max(maior, linha.length),
              );
              final larguraPorEspaco =
                  (constraints.maxWidth - espaco * (maiorLinha - 1)) /
                  maiorLinha;
              final alturaPorEspaco =
                  (constraints.maxHeight - espaco * (linhas.length - 1)) /
                  linhas.length;
              final altura = math.min(alturaPorEspaco, larguraPorEspaco / 0.72);
              final largura = altura * 0.72;
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var l = 0; l < linhas.length; l++) ...[
                    if (l > 0) const SizedBox(height: espaco),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < linhas[l].length; i++) ...[
                          if (i > 0) const SizedBox(width: espaco),
                          SizedBox(
                            width: largura,
                            height: altura,
                            child: _cartaParaAlegar(
                              linhas[l][i],
                              tenho: minhas.contains(linhas[l][i]),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        _BotaoCofre(
          rotulo: 'Voltar às ações normais',
          icone: Icons.arrow_back_rounded,
          cor: _marfim.withValues(alpha: 0.16),
          corTexto: _marfim,
          compacto: true,
          onPressed: () => setState(() {
            _acaoSelecionada = null;
            _alvoSelecionado = null;
            _papelEscolhido = null;
            _etapaTurno = 'acoes';
          }),
        ),
      ],
    );
  }

  Widget _cartaParaAlegar(String papelId, {required bool tenho}) {
    return Semantics(
      button: true,
      label: 'Usar carta ${golpeNomePapel(papelId)}',
      child: TurmoraPressable(
        scale: 0.96,
        child: GestureDetector(
          key: ValueKey('golpe-carta-$papelId'),
          onTap: () {
            ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
            setState(() {
              _papelEscolhido = papelId;
              _acaoSelecionada = null;
              _alvoSelecionado = null;
              _etapaTurno = 'carta';
            });
          },
          child: GolpeCartaPapel(
            papelId: papelId,
            selo: _seloTexto(tenho ? 'SUA' : 'BLEFE', tenho ? _jade : _ouro),
          ),
        ),
      ),
    );
  }

  /// A carta escolhida bem grande, com as ações dela ao lado
  /// para clicar. Condessa não tem ação de turno: só bloqueia.
  Widget _acoesDaCarta(String papelId, List<String> possiveis) {
    final papel = golpePapelPorId(papelId);
    final minhas = pvStrList(_view['minhasCartas']);
    final tenho = minhas.contains(papelId);
    final acoes = [
      for (final acao in golpeAcoes)
        if (acao.papelAlegado == papelId) acao,
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final larguraCarta = math.min(
          constraints.maxWidth * 0.34,
          constraints.maxHeight * 0.72,
        );
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: SizedBox(
                width: larguraCarta,
                height: larguraCarta / 0.72,
                child: GolpeCartaPapel(
                  papelId: papelId,
                  selecionada: true,
                  selo: _seloTexto(
                    tenho ? 'SUA' : 'BLEFE',
                    tenho ? _jade : _ouro,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tenho
                        ? 'Você alega ser ${golpeNomePapel(papelId)}'
                        : 'Blefe: você alega ser ${golpeNomePapel(papelId)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _tituloCofre(tamanho: 18, respiro: 0.2),
                  ),
                  if (papel != null && papel.bloqueia.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.shield_rounded,
                          color: _ouroClaro,
                          size: 17,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Bloqueia ${papel.bloqueia}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _textoCofre(
                              tamanho: 12,
                              cor: _ouroClaro,
                              peso: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  if (acoes.isEmpty)
                    Expanded(
                      child: Center(
                        child: SizedBox(
                          height: 150,
                          child: _CardCofre(
                            cor: _ouro,
                            child: Center(
                              child: Text(
                                'Sem ação no seu turno.\n'
                                'A ${golpeNomePapel(papelId)} só entra '
                                'bloqueando ${papel?.bloqueia ?? ''}.',
                                textAlign: TextAlign.center,
                                style: _textoCofre(
                                  tamanho: 13.5,
                                  peso: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < acoes.length; i++) ...[
                            if (i > 0) const SizedBox(height: 8),
                            SizedBox(
                              height: acoes.length > 1 ? 72 : 84,
                              child: _botaoAcao(
                                acoes[i],
                                habilitada: possiveis.contains(acoes[i].id),
                                motivoIndisponivel:
                                    possiveis.contains(acoes[i].id)
                                    ? null
                                    : _motivoAcaoIndisponivel(acoes[i]),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  String _resumoCurtoAcao(GolpeAcao acao) => switch (acao.id) {
    'renda' => '+1 moeda · ninguém bloqueia',
    'ajuda' => '+2 moedas · pode ser bloqueada',
    'golpe' => 'O alvo perde uma influência',
    'conversao' => 'Paga ao Asilo e converte',
    'corrupcao' => 'Leva as moedas do Asilo',
    'taxar' => '+3 moedas',
    'apostar' => 'Pega moedas iguais às suas, até 5',
    'cooperar' => 'Pega 3 e dá 1 a outro jogador',
    'assassinar' => 'O alvo perde uma influência',
    'extorquir' => 'Tira 2 moedas do alvo',
    'trocar' => 'Compra 2 da Corte e devolve 2',
    'trocar_inquisidor' => 'Compra 1 da Corte e devolve 1',
    'examinar' => 'Veja uma carta do alvo',
    'desordem' => 'Mistura cartas suas, do alvo e da Corte',
    'compartilhar' => 'Todos dão 1 moeda ou 1 carta',
    _ => acao.resumo,
  };

  String _motivoAcaoIndisponivel(GolpeAcao acao) {
    final moedas = pvInt(_jogador(_meuId)['moedas']);
    if (acao.custo > moedas) return 'faltam moedas';
    if (acao.precisaAlvo) return 'sem alvo válido agora';
    return 'indisponível agora';
  }

  /// Grade das ações normais (2 colunas em pé, 4 deitado),
  /// cabendo inteira no espaço da decisão. Se sobrar uma ação
  /// sozinha na última linha, ela ocupa a largura toda.
  Widget _gradeAcoes(List<GolpeAcao> acoes) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const espaco = 8.0;
        final colunas = constraints.maxWidth > 520 ? 4 : 2;
        final linhas = (acoes.length / colunas).ceil();
        final largura =
            (constraints.maxWidth - espaco * (colunas - 1)) / colunas;
        final altura = math.min(
          (constraints.maxHeight - espaco * (linhas - 1)) / linhas,
          linhas <= 2 ? 92.0 : 72.0,
        );
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var linha = 0; linha < linhas; linha++) ...[
              if (linha > 0) const SizedBox(height: espaco),
              Builder(
                builder: (context) {
                  final daLinha = acoes
                      .skip(linha * colunas)
                      .take(colunas)
                      .toList();
                  final sozinha = daLinha.length == 1 && acoes.length > 1;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < daLinha.length; i++) ...[
                        if (i > 0) const SizedBox(width: espaco),
                        SizedBox(
                          width: sozinha ? constraints.maxWidth : largura,
                          height: altura,
                          child: _botaoAcao(daLinha[i]),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }

  /// Grade grande de alvos: uma decisão por tela, toque grande —
  /// nada de mirar no tilezinho da faixa de rivais.
  Widget _gradeAlvos() {
    final porAcao = pvMap(_view['alvosPorAcao']);
    final alvos = _acaoSelecionada == null
        ? pvStrList(_view['alvosPossiveis'])
        : pvStrList(porAcao[_acaoSelecionada]);
    if (alvos.isEmpty) {
      return _esperando('Nenhum alvo possível agora…');
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        const espaco = 10.0;
        final colunas = constraints.maxWidth > 520
            ? math.min(alvos.length, 4)
            : (alvos.length <= 2 ? alvos.length : 2);
        final linhas = (alvos.length / colunas).ceil();
        final largura =
            (constraints.maxWidth - espaco * (colunas - 1)) / colunas;
        final altura = math.min(
          (constraints.maxHeight - espaco * (linhas - 1)) / linhas,
          92.0,
        );
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var linha = 0; linha < linhas; linha++) ...[
              if (linha > 0) const SizedBox(height: espaco),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (
                    var i = linha * colunas;
                    i < alvos.length && i < (linha + 1) * colunas;
                    i++
                  ) ...[
                    if (i > linha * colunas) const SizedBox(width: espaco),
                    SizedBox(
                      width: largura,
                      height: altura,
                      child: _botaoAlvo(_jogador(alvos[i])),
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _botaoAlvo(Map<String, Object?> jogador) {
    final id = pvStr(jogador['id']);
    final selecionado = _alvoSelecionado == id;
    final reveladas = pvStrList(jogador['cartasReveladas']);
    final escondidas = math.max(
      0,
      math.min(pvInt(jogador['influencias']), 2 - reveladas.length),
    );
    return TurmoraPressable(
      scale: 0.96,
      child: GestureDetector(
        onTap: () {
          ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
          setState(() => _alvoSelecionado = id);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selecionado
                ? _ouro.withValues(alpha: 0.28)
                : Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selecionado ? _ouro : _jade.withValues(alpha: 0.75),
              width: selecionado ? 2 : 1.3,
            ),
          ),
          child: Row(
            children: [
              PlayerAvatar(
                avatarId: pvAvatarId(jogador),
                corId: pvCorId(jogador),
                estilo: pvEstilo(jogador),
                size: 40,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pvStr(jogador['nome']),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _textoCofre(
                        tamanho: 15,
                        peso: FontWeight.w900,
                        altura: 1.1,
                      ),
                    ),
                    Text(
                      '${id == _meuId ? 'Você mesmo · ' : ''}'
                      '${pvStr(jogador['religiao']).isEmpty ? '' : '${golpeNomeReligiao(pvStr(jogador['religiao']))} · '}'
                      '$escondidas ${escondidas == 1 ? 'influência escondida' : 'influências escondidas'}'
                      '${reveladas.isEmpty ? '' : ' · ${reveladas.map(golpeNomePapel).join(', ')} caiu'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _textoCofre(
                        tamanho: 11.5,
                        cor: _marfim.withValues(alpha: 0.68),
                        peso: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              _Moedas(quantidade: pvInt(jogador['moedas']), tamanho: 30),
              if (selecionado) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check_circle_rounded, color: _ouro, size: 22),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _botaoAcao(
    GolpeAcao acao, {
    bool habilitada = true,
    String? motivoIndisponivel,
  }) {
    final selecionada = _acaoSelecionada == acao.id;
    final papelId = acao.papelAlegado.isEmpty ? null : acao.papelAlegado;
    final ehGolpe = acao.id == 'golpe';
    return TurmoraPressable(
      scale: 0.96,
      child: GestureDetector(
        key: ValueKey('golpe-acao-${acao.id}'),
        onTap: habilitada
            ? () {
                ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                setState(() {
                  _acaoSelecionada = acao.id;
                  if (!acao.precisaAlvo && acao.id != 'conversao') {
                    _alvoSelecionado = null;
                  }
                });
              }
            : null,
        child: Opacity(
          opacity: habilitada ? 1 : 0.48,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: selecionada
                  ? (ehGolpe ? _vinho : _ouro).withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selecionada
                    ? (ehGolpe ? _vinhoClaro : _ouro)
                    : _jade.withValues(alpha: 0.75),
                width: selecionada ? 2 : 1.3,
              ),
            ),
            child: Row(
              children: [
                if (papelId != null)
                  GolpeSeloPapel(papelId: papelId, tamanho: 30)
                else
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: ehGolpe ? _vinho : _esmeralda,
                      shape: BoxShape.circle,
                      border: Border.all(color: _ouro, width: 1.8),
                    ),
                    child: Icon(_iconeAcao(acao.id), color: _marfim, size: 19),
                  ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              acao.nome,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _textoCofre(
                                tamanho: 14.5,
                                cor: _marfim,
                                peso: FontWeight.w900,
                                altura: 1.1,
                              ),
                            ),
                          ),
                          if (acao.custo > 0) ...[
                            const SizedBox(width: 6),
                            _Moedas(quantidade: acao.custo, tamanho: 20),
                          ],
                        ],
                      ),
                      Text(
                        motivoIndisponivel == null
                            ? _resumoCurtoAcao(acao)
                            : '${_resumoCurtoAcao(acao)} · $motivoIndisponivel',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _textoCofre(
                          tamanho: 11,
                          cor: _marfim.withValues(alpha: 0.72),
                          peso: FontWeight.w700,
                          altura: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selecionada)
                  Icon(Icons.check_circle_rounded, color: _ouroClaro, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------- Janela
  /// Fases em sequência, sem tempo: contestação (todos
  /// contestam ou passam), depois bloqueio (só quem pode
  /// bloquear decide) e contestação do bloqueio. Quem já
  /// passou, quem declarou ou quem caiu só assiste.
  Widget _decisaoJanela({required bool bloqueio}) {
    if (_euEliminado) {
      return _esperando(
        'A mesa decide se acredita na jogada…',
        icone: Icons.visibility_rounded,
      );
    }
    final acaoAtual = pvMap(_view['acaoAtual']);
    final souAtor =
        pvStr(acaoAtual['atorId'], pvStr(_view['atorId'])) == _meuId;
    final bloqueioMapa = pvMap(_view['bloqueio']);
    final souBloqueador = pvStr(bloqueioMapa['jogadorId']) == _meuId;
    if (bloqueio ? souBloqueador : souAtor) {
      return _esperando(
        bloqueio
            ? 'Seu bloqueio está na mesa. Todos contestam ou passam…'
            : pvStr(_view['etapaJanela']) == 'bloqueio'
            ? 'Contestação fechada. Quem pode bloquear decide…'
            : 'Sua jogada está na mesa. Todos contestam ou passam…',
        icone: Icons.hourglass_top_rounded,
      );
    }
    if (pvBool(_view['jaPassei'])) {
      return _esperando(
        'Você passou. Aguardando o resto da mesa se posicionar…',
        icone: Icons.check_circle_rounded,
      );
    }
    final possoContestar = pvBool(_view['possoContestar']);
    final bloquearCom = bloqueio
        ? const <String>[]
        : pvStrList(_view['possoBloquearCom']);
    if (!possoContestar && bloquearCom.isEmpty) {
      if (!pvBool(_view['possoPassar'])) {
        return _esperando(
          'Nesta fase quem decide é quem pode bloquear…',
          icone: Icons.shield_rounded,
        );
      }
      // Sem contestação nem bloqueio possíveis: só resta passar —
      // mas o botão continua explícito (passar também é decisão).
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Essa jogada não pode ser contestada nem bloqueada por você.',
            textAlign: TextAlign.center,
            style: _textoCofre(cor: _marfim.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: 14),
          _BotaoCofre(
            rotulo: 'Passar',
            icone: Icons.fast_forward_rounded,
            cor: _jade,
            corTexto: _marfim,
            compacto: true,
            onPressed: () => _agir('passar'),
          ),
        ],
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (possoContestar) ...[
          _BotaoCofre(
            rotulo: bloqueio ? 'Contestar o bloqueio!' : 'Contestar!',
            icone: Icons.gavel_rounded,
            cor: _vinho,
            corTexto: _marfim,
            efeito: EfeitoSonoro.confronto,
            compacto: true,
            onPressed: () => _agir('contestar'),
          ),
          const SizedBox(height: 6),
          Text(
            bloqueio
                ? 'Se o bloqueio era blefe, quem bloqueou perde '
                      'influência. Se era verdade, quem perde é você.'
                : 'Se era blefe, quem declarou perde influência. '
                      'Se era verdade, quem perde é você.',
            textAlign: TextAlign.center,
            style: _textoCofre(
              tamanho: 11.5,
              cor: _marfim.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 12),
        ],
        for (final papelId in bloquearCom) ...[
          _BotaoCofre(
            rotulo: 'Bloquear como ${golpeNomePapel(papelId)}',
            icone: Icons.shield_rounded,
            cor: _jade,
            corTexto: _marfim,
            efeito: EfeitoSonoro.voto,
            compacto: true,
            onPressed: () => _agir('bloquear', {'papel': papelId}),
          ),
          const SizedBox(height: 10),
        ],
        _BotaoCofre(
          rotulo: bloquearCom.isNotEmpty
              ? 'Passar (não bloquear)'
              : 'Passar (não contestar)',
          icone: Icons.thumb_up_alt_rounded,
          cor: _marfim.withValues(alpha: 0.16),
          corTexto: _marfim,
          compacto: true,
          onPressed: () => _agir('passar'),
        ),
      ],
    );
  }

  // ------------------------------------------------------- Pendência
  Widget _decisaoPendencia() {
    final pendencia = pvMap(_view['pendencia']);
    final tipo = pvStr(pendencia['tipo']);
    final jogadorId = pvStr(pendencia['jogadorId']);
    if (jogadorId != _meuId) {
      return _esperando(switch (tipo) {
        'perder_influencia' =>
          '${_nomeDe(jogadorId)} está escolhendo qual influência revelar…',
        'trocar_cartas' =>
          '${_nomeDe(jogadorId)} está trocando as cartas com a Corte…',
        'examinar_escolher' =>
          '${_nomeDe(jogadorId)} escolhe a carta para Examinar…',
        'examinar_decidir' => 'Examinando a carta mostrada…',
        'desordem_alvo' =>
          '${_nomeDe(jogadorId)} entrega uma carta na Desordem…',
        'desordem_trocar' => 'Arrumando a Desordem…',
        'compartilhar_escolher' =>
          '${_nomeDe(jogadorId)} escolhe moeda ou carta…',
        'compartilhar_juntar' => 'Juntando uma carta da mão ao bolo…',
        'compartilhar_ficar' => 'Escolhendo a carta do bolo…',
        _ => 'Resolvendo a jogada…',
      });
    }
    return switch (tipo) {
      'perder_influencia' => _pendenciaPerder(),
      'trocar_cartas' => _pendenciaTrocar(),
      'examinar_escolher' => _pendenciaEscolherCarta(
        titulo: 'Mostre uma carta para o Inquisidor Examinar.',
        acao: 'examinar_escolher',
      ),
      'examinar_decidir' => _pendenciaExaminarDecidir(),
      'desordem_alvo' => _pendenciaEscolherCarta(
        titulo: 'Entregue uma carta para a Desordem.',
        acao: 'desordem_alvo',
      ),
      'desordem_trocar' => _pendenciaDesordem(),
      'compartilhar_escolher' => _pendenciaCompartilharEscolher(),
      'compartilhar_juntar' => _pendenciaEscolherCarta(
        titulo: 'Junte uma carta da sua mão ao bolo.',
        acao: 'compartilhar_juntar',
      ),
      'compartilhar_ficar' => _pendenciaCompartilharFicar(),
      _ => _esperando('Resolvendo a jogada…'),
    };
  }

  Widget _pendenciaPerder() {
    final minhas = pvStrList(_view['minhasCartas']);
    if (minhas.isEmpty) {
      return _esperando('Revelando sua última influência…');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Toque na carta que vai cair. A outra continua escondida.',
          textAlign: TextAlign.center,
          style: _textoCofre(
            tamanho: 12.5,
            cor: _marfim.withValues(alpha: 0.8),
            peso: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < minhas.length; i++) ...[
                if (i > 0) const SizedBox(width: 14),
                AspectRatio(
                  aspectRatio: 0.72,
                  child: GestureDetector(
                    onTap: () {
                      ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                      setState(() => _cartaParaPerder = i);
                    },
                    child: AnimatedScale(
                      scale: _cartaParaPerder == i ? 1.05 : 1,
                      duration: const Duration(milliseconds: 180),
                      child: GolpeCartaPapel(
                        papelId: minhas[i],
                        selecionada: _cartaParaPerder == i,
                        apagada:
                            _cartaParaPerder != null && _cartaParaPerder != i,
                        selo: _cartaParaPerder == i
                            ? _seloTexto('VAI CAIR', _vinhoClaro)
                            : null,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        _BotaoCofre(
          rotulo: _cartaParaPerder == null
              ? 'Escolha a carta que cai'
              : 'Revelar ${golpeNomePapel(minhas[_cartaParaPerder!])}',
          icone: Icons.heart_broken_rounded,
          cor: _vinho,
          corTexto: _marfim,
          efeito: EfeitoSonoro.erro,
          onPressed: _cartaParaPerder == null
              ? null
              : () => _agir('perder_influencia', {'indice': _cartaParaPerder}),
        ),
      ],
    );
  }

  /// Troca com a Corte: `opcoesTroca` já é o conjunto completo
  /// (minhas cartas primeiro, depois as compradas) e `manter`
  /// leva os índices desse monte que ficam comigo.
  Widget _pendenciaTrocar() {
    final minhas = pvStrList(_view['minhasCartas']);
    final monte = pvStrList(_view['opcoesTroca']);
    final manterTotal = minhas.length;
    if (monte.isEmpty || manterTotal == 0) {
      return _esperando('Embaralhando a Corte…');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Fique com $manterTotal '
          '${manterTotal == 1 ? 'carta' : 'cartas'}: '
          '${_manterSelecionadas.length} de $manterTotal escolhidas.',
          textAlign: TextAlign.center,
          style: _textoCofre(
            tamanho: 12.5,
            cor: _marfim.withValues(alpha: 0.8),
            peso: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              const espaco = 10.0;
              final colunas = monte.length <= 2 ? monte.length : 2;
              final linhas = (monte.length / colunas).ceil();
              var largura =
                  (constraints.maxWidth - espaco * (colunas - 1)) / colunas;
              var altura = largura / 0.72;
              final alturaMaxima =
                  (constraints.maxHeight - espaco * (linhas - 1)) / linhas;
              if (altura > alturaMaxima) {
                altura = alturaMaxima;
                largura = altura * 0.72;
              }
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var linha = 0; linha < linhas; linha++) ...[
                    if (linha > 0) const SizedBox(height: espaco),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (
                          var i = linha * colunas;
                          i < monte.length && i < (linha + 1) * colunas;
                          i++
                        ) ...[
                          if (i > linha * colunas)
                            const SizedBox(width: espaco),
                          SizedBox(
                            width: largura,
                            height: altura,
                            child: GestureDetector(
                              onTap: () {
                                ServicoDeSom.instancia.efeito(
                                  EfeitoSonoro.toque,
                                );
                                setState(() {
                                  if (_manterSelecionadas.contains(i)) {
                                    _manterSelecionadas.remove(i);
                                  } else if (_manterSelecionadas.length <
                                      manterTotal) {
                                    _manterSelecionadas.add(i);
                                  }
                                });
                              },
                              child: GolpeCartaPapel(
                                papelId: monte[i],
                                selecionada: _manterSelecionadas.contains(i),
                                apagada:
                                    _manterSelecionadas.length >= manterTotal &&
                                    !_manterSelecionadas.contains(i),
                                selo: _seloTexto(
                                  i < minhas.length ? 'SUA' : 'NOVA',
                                  i < minhas.length ? _jade : _ouroClaro,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        _BotaoCofre(
          rotulo: _manterSelecionadas.length == manterTotal
              ? 'Ficar com essas'
              : 'Escolha $manterTotal para ficar',
          icone: Icons.autorenew_rounded,
          efeito: EfeitoSonoro.envio,
          onPressed: _manterSelecionadas.length == manterTotal
              ? () => _agir('trocar', {
                  'manter': _manterSelecionadas.toList()..sort(),
                })
              : null,
        ),
      ],
    );
  }

  /// Escolher uma das minhas cartas (Examinar, Desordem do alvo,
  /// juntar no Compartilhar): toque seleciona, botão confirma —
  /// enviou, travou.
  Widget _pendenciaEscolherCarta({
    required String titulo,
    required String acao,
  }) {
    final minhas = pvStrList(_view['minhasCartas']);
    if (minhas.isEmpty) return _esperando('Resolvendo a jogada…');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          titulo,
          textAlign: TextAlign.center,
          style: _textoCofre(
            tamanho: 13,
            cor: _marfim.withValues(alpha: 0.85),
            peso: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < minhas.length; i++) ...[
                if (i > 0) const SizedBox(width: 14),
                AspectRatio(
                  aspectRatio: 0.72,
                  child: GestureDetector(
                    onTap: () {
                      ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                      setState(() => _cartaParaPerder = i);
                    },
                    child: GolpeCartaPapel(
                      papelId: minhas[i],
                      selecionada: _cartaParaPerder == i,
                      apagada:
                          _cartaParaPerder != null && _cartaParaPerder != i,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        _BotaoCofre(
          rotulo: _cartaParaPerder == null
              ? 'Escolha uma carta'
              : 'Confirmar ${golpeNomePapel(minhas[_cartaParaPerder!])}',
          icone: Icons.check_rounded,
          cor: _jade,
          corTexto: _marfim,
          efeito: EfeitoSonoro.envio,
          onPressed: _cartaParaPerder == null
              ? null
              : () => _agir(acao, {'indice': _cartaParaPerder}),
        ),
      ],
    );
  }

  Widget _pendenciaExaminarDecidir() {
    final examinada = pvMap(_view['cartaExaminada']);
    final papelId = pvStr(examinada['papel']);
    final alvoId = pvStr(examinada['alvoId']);
    if (papelId.isEmpty) return _esperando('Examinando…');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Você examinou uma influência de ${_nomeDe(alvoId)}:',
          textAlign: TextAlign.center,
          style: _textoCofre(
            tamanho: 13,
            cor: _marfim.withValues(alpha: 0.85),
            peso: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 0.72,
              child: GolpeCartaPapel(
                papelId: papelId,
                selecionada: true,
                selo: _seloTexto('EXAMINADA', _ouroClaro),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _BotaoCofre(
                rotulo: 'Deixar como está',
                icone: Icons.visibility_off_rounded,
                cor: _marfim.withValues(alpha: 0.16),
                corTexto: _marfim,
                compacto: true,
                onPressed: () => _agir('examinar_decidir', {'forcar': false}),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BotaoCofre(
                rotulo: 'Forçar troca com a Corte',
                icone: Icons.autorenew_rounded,
                cor: _vinho,
                corTexto: _marfim,
                compacto: true,
                efeito: EfeitoSonoro.envio,
                onPressed: () => _agir('examinar_decidir', {'forcar': true}),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Desordem: opções = minhas cartas + 1 da Corte + 1 do alvo.
  /// Escolho as minhas e, das restantes, a que volta ao alvo (a
  /// outra volta à Corte).
  Widget _pendenciaDesordem() {
    final minhas = pvStrList(_view['minhasCartas']);
    final opcoes = pvStrList(_view['opcoesTroca']);
    final manterTotal = minhas.length;
    if (opcoes.isEmpty || manterTotal == 0) {
      return _esperando('Misturando as cartas…');
    }
    final restantes = [
      for (var i = 0; i < opcoes.length; i++)
        if (!_manterSelecionadas.contains(i)) i,
    ];
    final pronto =
        _manterSelecionadas.length == manterTotal &&
        _devolverAlvoSelecionado != null &&
        restantes.contains(_devolverAlvoSelecionado);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _manterSelecionadas.length < manterTotal
              ? 'Fique com $manterTotal '
                    '${manterTotal == 1 ? 'carta' : 'cartas'} da Desordem.'
              : 'Agora toque na carta que volta para o alvo '
                    '(a outra volta à Corte).',
          textAlign: TextAlign.center,
          style: _textoCofre(
            tamanho: 12.5,
            cor: _marfim.withValues(alpha: 0.85),
            peso: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < opcoes.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                AspectRatio(
                  aspectRatio: 0.72,
                  child: GestureDetector(
                    onTap: () {
                      ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                      setState(() {
                        if (_manterSelecionadas.contains(i)) {
                          _manterSelecionadas.remove(i);
                          _devolverAlvoSelecionado = null;
                        } else if (_manterSelecionadas.length < manterTotal) {
                          _manterSelecionadas.add(i);
                        } else {
                          _devolverAlvoSelecionado = i;
                        }
                      });
                    },
                    child: GolpeCartaPapel(
                      papelId: opcoes[i],
                      selecionada:
                          _manterSelecionadas.contains(i) ||
                          _devolverAlvoSelecionado == i,
                      selo: _seloTexto(
                        _manterSelecionadas.contains(i)
                            ? 'FICA'
                            : _devolverAlvoSelecionado == i
                            ? 'AO ALVO'
                            : i < manterTotal
                            ? 'SUA'
                            : i == opcoes.length - 1
                            ? 'DO ALVO'
                            : 'DA CORTE',
                        _manterSelecionadas.contains(i) ? _jade : _ouroClaro,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        _BotaoCofre(
          rotulo: pronto ? 'Terminar a Desordem' : 'Arrumando a Desordem…',
          icone: Icons.shuffle_rounded,
          efeito: EfeitoSonoro.envio,
          onPressed: pronto
              ? () => _agir('desordem', {
                  'manter': _manterSelecionadas.toList()..sort(),
                  'devolverAlvo': _devolverAlvoSelecionado,
                })
              : null,
        ),
      ],
    );
  }

  Widget _pendenciaCompartilharEscolher() {
    final minhas = pvStrList(_view['minhasCartas']);
    final moedas = pvInt(_jogador(_meuId)['moedas']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Compartilhar: dê 1 moeda ou 1 carta.',
          textAlign: TextAlign.center,
          style: _textoCofre(
            tamanho: 13,
            cor: _marfim.withValues(alpha: 0.85),
            peso: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < minhas.length; i++) ...[
                if (i > 0) const SizedBox(width: 14),
                AspectRatio(
                  aspectRatio: 0.72,
                  child: GestureDetector(
                    onTap: () {
                      ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                      setState(() => _cartaParaPerder = i);
                    },
                    child: GolpeCartaPapel(
                      papelId: minhas[i],
                      selecionada: _cartaParaPerder == i,
                      apagada:
                          _cartaParaPerder != null && _cartaParaPerder != i,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _BotaoCofre(
                rotulo: moedas >= 1 ? 'Dar 1 moeda' : 'Sem moedas',
                icone: Icons.monetization_on_rounded,
                cor: _ouro,
                corTexto: _tinta,
                compacto: true,
                efeito: EfeitoSonoro.envio,
                onPressed: moedas >= 1
                    ? () => _agir('compartilhar_escolher', {'moeda': true})
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BotaoCofre(
                rotulo: _cartaParaPerder == null
                    ? 'Dar a carta tocada'
                    : 'Dar ${golpeNomePapel(minhas[_cartaParaPerder!])}',
                icone: Icons.style_rounded,
                cor: _jade,
                corTexto: _marfim,
                compacto: true,
                efeito: EfeitoSonoro.envio,
                onPressed: _cartaParaPerder == null
                    ? null
                    : () => _agir('compartilhar_escolher', {
                        'indice': _cartaParaPerder,
                      }),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _pendenciaCompartilharFicar() {
    final bolo = pvStrList(_view['boloCompartilhar']);
    if (bolo.isEmpty) return _esperando('Embaralhando o bolo…');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Você viu as cartas compartilhadas. Escolha 1 para ficar; '
          'o bolo embaralha com a Corte e devolve 1 a quem deu carta.',
          textAlign: TextAlign.center,
          style: _textoCofre(
            tamanho: 12.5,
            cor: _marfim.withValues(alpha: 0.85),
            peso: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < bolo.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  AspectRatio(
                    aspectRatio: 0.72,
                    child: GestureDetector(
                      onTap: () {
                        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                        setState(() => _cartaParaPerder = i);
                      },
                      child: GolpeCartaPapel(
                        papelId: bolo[i],
                        selecionada: _cartaParaPerder == i,
                        apagada:
                            _cartaParaPerder != null && _cartaParaPerder != i,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        _BotaoCofre(
          rotulo: _cartaParaPerder == null
              ? 'Escolha a carta para ficar'
              : 'Ficar com ${golpeNomePapel(bolo[_cartaParaPerder!])}',
          icone: Icons.diversity_3_rounded,
          cor: _jade,
          corTexto: _marfim,
          efeito: EfeitoSonoro.envio,
          onPressed: _cartaParaPerder == null
              ? null
              : () => _agir('compartilhar_ficar', {'indice': _cartaParaPerder}),
        ),
      ],
    );
  }

  // ------------------------------------------------------- Resultado
  Widget _resultado() {
    final resultado = pvStr(_view['ultimoResultado']);
    final historico = pvStrList(_view['historico']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _topo('E a Corte decidiu…'),
        const SizedBox(height: 12),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final deitada = constraints.maxWidth > constraints.maxHeight;
              final destaque = _CardCofre(
                cor: _ouroClaro,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.account_balance_rounded,
                      color: _ouro,
                      size: 40,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      resultado.isEmpty ? 'A jogada foi resolvida.' : resultado,
                      textAlign: TextAlign.center,
                      style: _tituloCofre(tamanho: 19, respiro: 0.2),
                    ),
                  ],
                ),
              );
              final lado = Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _rivais(),
                  if (historico.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    for (final linha
                        in historico.length <= 3
                            ? historico
                            : historico.sublist(historico.length - 3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '· $linha',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: _textoCofre(
                            tamanho: 12,
                            cor: _marfim.withValues(alpha: 0.65),
                            peso: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ],
              );
              return deitada
                  ? Row(
                      children: [
                        Expanded(child: Center(child: destaque)),
                        const SizedBox(width: 16),
                        Expanded(child: lado),
                      ],
                    )
                  : Column(
                      children: [
                        Expanded(child: Center(child: destaque)),
                        const SizedBox(height: 12),
                        Expanded(child: lado),
                      ],
                    );
            },
          ),
        ),
        const SizedBox(height: 12),
        _minhasCartas(altura: 84),
        const SizedBox(height: 12),
        _confirmarBar('Próxima jogada', compacto: true),
      ],
    );
  }

  // ------------------------------------------------------------- Fim
  Widget _fim() {
    var placar = pvMapList(_view['placar']);
    if (placar.isEmpty) {
      placar = [..._jogadores]
        ..sort((a, b) => pvInt(b['pontos']).compareTo(pvInt(a['pontos'])));
    }
    final vencedorId = pvStr(_view['vencedorId']);
    final vencedor = vencedorId.isEmpty
        ? (placar.isEmpty ? const <String, Object?>{} : placar.first)
        : _jogador(vencedorId);
    final euVenci = pvStr(vencedor['id'], vencedorId) == _meuId;
    final minhas = pvStrList(_view['minhasCartas']);
    return LayoutBuilder(
      builder: (context, constraints) {
        final deitada = constraints.maxWidth > constraints.maxHeight;
        final celebracao = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_open_rounded, color: _ouro, size: 58),
            const SizedBox(height: 10),
            Text(
              euVenci ? 'A Corte é sua!' : 'Fim do GOLPE!',
              textAlign: TextAlign.center,
              style: _tituloCofre(tamanho: 30, respiro: 0.6),
            ),
            const SizedBox(height: 8),
            Text(
              euVenci
                  ? 'Você blefou, contestou e sobrou sozinho na Corte.'
                  : '${pvStr(vencedor['nome'], 'Alguém')} ficou com a '
                        'Corte — último com influência na mesa.',
              textAlign: TextAlign.center,
              style: _textoCofre(
                cor: _marfim.withValues(alpha: 0.8),
                tamanho: 14.5,
              ),
            ),
            if (minhas.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < minhas.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    SizedBox(
                      width: 64,
                      height: 89,
                      child: GolpeCartaPapel(
                        papelId: minhas[i],
                        mostrarPoder: false,
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 20),
            if (widget.isHost)
              SizedBox(
                width: 280,
                child: _BotaoCofre(
                  rotulo: 'Revanche!',
                  icone: Icons.replay_rounded,
                  cor: _vinho,
                  corTexto: _marfim,
                  onPressed: () => _agir('revanche'),
                ),
              )
            else
              Text(
                'Esperando o anfitrião decidir a revanche…',
                style: _textoCofre(
                  cor: _marfim.withValues(alpha: 0.75),
                  tamanho: 13.5,
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: 280,
              child: _BotaoCofre(
                rotulo: 'Voltar',
                icone: Icons.home_rounded,
                cor: _marfim.withValues(alpha: 0.16),
                corTexto: _marfim,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        );
        final tabela = Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 300,
              child: PartyPlacar(
                placar: placar,
                meuId: _meuId,
                mostrarRodada: false,
                compacto: true,
              ),
            ),
          ),
        );
        final celebracaoAjustada = FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(width: 340, child: celebracao),
        );
        if (deitada) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: Center(child: celebracaoAjustada)),
              const SizedBox(width: 18),
              SizedBox(width: 300, child: tabela),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 3, child: Center(child: celebracaoAjustada)),
            const SizedBox(height: 12),
            Expanded(flex: 2, child: tabela),
          ],
        );
      },
    );
  }
}
