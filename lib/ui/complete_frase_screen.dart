/// **REMATE** (complete a frase) — telas do jogo, com direção
/// artística própria refeita em 2026-12-19, no nível do Stop.
///
/// Arte do jogo: **mural de lambe-lambe brasileiro**. Parede clara de
/// reboco quente com retalhos de cartazes antigos nas bordas, meio-tom
/// de impressão e faixas de cola — tudo desenhado em código (vetor,
/// sem imagem de IA). Cada card é um **papel colado torto** no mural:
/// papel tingido na cor do cartaz, borda grossa de tinta, sombra dura
/// deslocada, fita adesiva no topo, aspas gigantes e carimbos
/// rotacionados ("SEU VOTO", "autor secreto", "ENVIADA · TRAVADA").
/// É a mesma família do Stop (papel claro em tela inteira, card
/// colorido com borda grossa e sombra dura, título com personalidade,
/// poucos elementos), mas sem o caderno pautado: aqui o material é
/// cartaz de rua colado na parede. A abertura (escolha de modo) é o
/// mural à noite, em tinta roxa profunda; a partida é o mural de dia.
///
/// **Sem apresentador** (decisão do Cainã, 2026-12-17): antes de cada
/// rodada, UMA tela de explicação (quadro, regra e pontos) que só
/// avança no toque, com o relógio pausado; a tela da partida fica
/// limpa, só o jogo, sem balão explicando de novo.
///
/// **Tela inteira e calma**: a partida ocupa a tela toda, sem
/// moldura/card externo, sem cardzinhos de etapas nem selos de fase;
/// sobra um numerinho discreto de confronto e um cronômetro simples.
/// Entre confrontos, uma tela inteira anuncia só "Confronto N" e
/// espera o toque (com o relógio pausado pela cena). Na revelação, o
/// avatar de cada votante aparece junto da resposta em que votou —
/// nada de lista "fulano votou em ciclano". Antes da rodada 1, a fase
/// `criacao` deixa cada jogador criar (ou pular) uma frase para a
/// turma. Tempo só na resposta; nas outras etapas, avança quando
/// todos confirmam.
///
/// Mecânica **um contra um**: cada jogador recebe **duas frases**
/// secretas e pode trocar entre elas antes de enviar; outra pessoa
/// (sem ninguém saber quem) recebeu a mesma frase. Enviou, travou:
/// sem editar depois e sem confirmação geral extra. Botão de resposta
/// pronta (escrita para aquela frase, metade dos pontos) para quem
/// travou. A votação é **confronto por confronto**: a frase entra com
/// suspense, depois as duas respostas **anônimas** (papel A × papel
/// B, sem nome/avatar/cor do autor — a cor e a inclinação são da
/// posição, nunca da pessoa), a turma vota, e só na revelação aparece
/// quem escreveu cada uma, junto com quem votou em quem e os pontos —
/// só então vem o próximo confronto. (Autoria só depois dos votos:
/// decisão do Cainã, 2026-12-17.)
library;

import 'dart:math' as math;

import 'package:flutter/services.dart'
    show DeviceOrientation, HapticFeedback, SystemChrome;
import 'package:material_ui/material_ui.dart';

import '../data/complete_frase_phrases.dart' show FrasePrompt;
import '../data/frases_criadas.dart';
import '../game/complete_frase_engine.dart';
import '../multiplayer/complete_frase_adapter.dart';
import '../services/sound_service.dart';
import 'capa_jogo.dart' show JogoTurmora;
import 'game_guide.dart';
import 'integracao_turmora.dart'
    show RegistradorFimDePartida;
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'motion.dart';
import 'party_common.dart'
    show
        EscolhaModoDeJogo,
        ModoDeJogo,
        PartyAvisoGirar,
        TrocarModoButton,
        partyAplicarOrientacao;
import 'player_avatar.dart';
import 'solo_frase_screen.dart';
import 'sound_control.dart';

/// Paleta própria do REMATE: tintas de cartaz impresso sobre a
/// parede clara do mural. [fundo]/[fundoClaro] são o mural à noite
/// (abertura e folha do guia); a partida usa [parede]/[paredeClara].
abstract final class FraseColors {
  /// Mural à noite (abertura/guia): tinta roxa profunda.
  static const fundo = Color(0xFF2A1450);
  static const fundoClaro = Color(0xFF40206E);

  /// Parede do mural de dia (partida e configuração).
  static const parede = Color(0xFFF1DFBA);
  static const paredeClara = Color(0xFFFAF0D7);

  /// Papel do cartaz colado e tinta do contorno/texto.
  static const papel = Color(0xFFFFFCF0);
  static const tinta = Color(0xFF21183D);

  /// Texto secundário sobre parede/papel (marrom quente de cola seca).
  static const suave = Color(0xFF6E5F52);

  static const amarelo = Color(0xFFFFB800);
  static const rosa = Color(0xFFF5277E);
  static const turquesa = Color(0xFF00A8B5);
  static const laranja = Color(0xFFFF6B1A);
  static const verde = Color(0xFF4CAF2E);
  static const azul = Color(0xFF2F6BFF);
  static const roxo = Color(0xFF7C3AED);

  /// Versões escuras para texto sobre parede clara (títulos, pontos).
  static const turquesaEscuro = Color(0xFF007E8A);
  static const verdeEscuro = Color(0xFF2E8B1F);

  static const acentos = [amarelo, rosa, turquesa, laranja, verde, azul];

  /// Cores das letras dos títulos: saturadas o bastante para lerem
  /// sobre a parede clara (amarelo puro some no creme).
  static const acentosTitulo = [
    rosa,
    turquesaEscuro,
    laranja,
    verdeEscuro,
    azul,
    roxo,
  ];

  static Color acento(int index) => acentos[index % acentos.length];

  static Color acentoTitulo(int index) =>
      acentosTitulo[index % acentosTitulo.length];
}

/// Cor do texto/ícone sobre uma tinta de cartaz: tinta nas cores
/// claras (amarelo, verde, turquesa, laranja), branco nas escuras.
Color _fgSobre(Color cor) =>
    cor == FraseColors.amarelo ||
        cor == FraseColors.verde ||
        cor == FraseColors.turquesa ||
        cor == FraseColors.laranja
    ? FraseColors.tinta
    : Colors.white;

/// A fase pede o celular deitado? Explicação e escrita são em pé
/// (digitar); confrontos (apresentação, votação e revelação),
/// placar da rodada e pódio são deitados, com a frase em cima e uma
/// resposta de cada lado (ideia do Cainã, 2026-12-17).
bool completeFraseFaseDeitada(String fase) =>
    fase == 'votacao' || fase == 'resultados' || fase == 'fim';

/// Orientações preferidas da fase, para
/// `SystemChrome.setPreferredOrientations`. Função pura, testável.
List<DeviceOrientation> orientacoesPreferidasCompleteFrase(String fase) =>
    completeFraseFaseDeitada(fase)
    ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
    : const [DeviceOrientation.portraitUp];

/// Frase criada pela turma e guardada neste aparelho, como a tela a
/// conhece (texto + quadro escolhido).
typedef FraseCriadaLocal = ({String texto, String quadroId});

/// Store local das frases criadas pela turma
/// (`lib/data/frases_criadas.dart`, SharedPreferences com dedupe).
const _frasesCriadasStore = FrasesCriadasStore();

/// Frases criadas guardadas neste aparelho, da mais nova para a mais
/// antiga (para a lista do setup).
Future<List<FraseCriadaLocal>> carregarFrasesCriadasDaTurma() async {
  final frases = await _frasesCriadasStore.carregar();
  return [
    for (final frase in frases.reversed)
      (texto: frase.texto, quadroId: frase.quadroId),
  ];
}

/// Prompts das frases guardadas, prontos para o `frasesGuardadas` do
/// adaptador da sala / da sessão solo (categoria "Criada pela turma").
Future<List<FrasePrompt>> carregarPromptsFrasesCriadas() =>
    _frasesCriadasStore.carregarPrompts();

/// Guarda uma frase recém-criada neste aparelho (dedupe no store:
/// enviar a mesma frase de novo não duplica).
Future<void> guardarFraseCriadaDaTurma(String texto, String quadroId) async {
  await _frasesCriadasStore.adicionar(texto, quadroId);
}

/// Apaga uma frase guardada deste aparelho.
Future<void> apagarFraseCriadaDaTurma(FraseCriadaLocal frase) async {
  await _frasesCriadasStore.remover(frase.texto, frase.quadroId);
}

/// Despacha a visão da sala para a tela do jogo. O Complete a frase é o
/// único jogo do Turmora nesta fase: qualquer outra visão cai numa tela
/// de espera no mesmo estilo, sem quebrar a sala.
Widget buildRoomGameView({
  required Map<String, Object?> view,
  required void Function(Map<String, Object?> action) onAction,
  required bool isHost,
}) {
  if (view['gameId'] == 'complete-a-frase') {
    return CompleteFraseView(view: view, onAction: onAction, isHost: isHost);
  }
  return const _WaitingPoster(
    title: 'Aguardando a sala…',
    body: 'O jogo já vai começar. Segura essa emoção!',
  );
}

// ---------------------------------------------------------------------------
// Fundo e componentes de cartaz
// ---------------------------------------------------------------------------

/// Luz do mural em cada momento: dia normal durante o jogo, fim de
/// tarde no suspense da revelação e parede acesa no pódio.
enum _StageLight { normal, suspense, celebracao }

/// O mural de lambe-lambe em tela inteira: parede clara de reboco
/// com retalhos de cartazes antigos, meio-tom de impressão e faixas
/// de cola, tudo em vetor. Calmo de propósito (poucos elementos):
/// nada se mexe atrás do conteúdo e nenhuma camada decorativa
/// captura toque ou arrasto.
class _FraseBackground extends StatelessWidget {
  const _FraseBackground({
    required this.child,
    this.accent = FraseColors.rosa,
    this.light = _StageLight.normal,
  });

  final Widget child;

  /// Cor do retalho principal do mural (a cor do quadro/fase).
  final Color accent;
  final _StageLight light;

  @override
  Widget build(BuildContext context) {
    final suspense = light == _StageLight.suspense;
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: suspense
                        ? const [Color(0xFFF0DDB2), Color(0xFFE4CC96)]
                        : const [FraseColors.paredeClara, FraseColors.parede],
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _MuralPainter(accent: accent, light: light),
                ),
              ),
            ],
          ),
        ),
        child,
      ],
    );
  }
}

/// Pintura do mural: retalhos de cartazes antigos colados nas bordas
/// (tortos, com meio-tom), faixa rasgada da cor da fase embaixo,
/// pontinhos de impressão e vinheta suave. Barata de propósito.
class _MuralPainter extends CustomPainter {
  const _MuralPainter({required this.accent, required this.light});

  final Color accent;
  final _StageLight light;

  @override
  void paint(Canvas canvas, Size size) {
    final suspense = light == _StageLight.suspense;
    final celebracao = light == _StageLight.celebracao;
    final w = size.width;
    final h = size.height;

    // Faixas de cola escorrida: véus verticais bem discretos.
    final cola = Paint()..color = Colors.white.withValues(alpha: 0.05);
    for (final (x, largura) in [(0.12, 46.0), (0.55, 30.0), (0.86, 58.0)]) {
      canvas.drawRect(Rect.fromLTWH(w * x, 0, largura, h), cola);
    }

    // Retalhos de cartazes antigos nas bordas: papel tingido torto,
    // contorno de tinta apagado e meio-tom dentro. Ficam atrás dos
    // cards do jogo, só espiando pelas bordas da parede.
    void retalho(Rect rect, double angulo, Color cor, double alpha) {
      canvas.save();
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(angulo);
      final local = Rect.fromCenter(
        center: Offset.zero,
        width: rect.width,
        height: rect.height,
      );
      canvas.drawRect(local, Paint()..color = cor.withValues(alpha: alpha));
      canvas.drawRect(
        local,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = FraseColors.tinta.withValues(alpha: 0.07),
      );
      // Meio-tom do retalho.
      final ponto = Paint()..color = cor.withValues(alpha: alpha * 0.9);
      const gap = 13.0;
      var linha = 0;
      for (var y = local.top + gap / 2; y < local.bottom; y += gap, linha++) {
        for (
          var x = local.left + gap / 2 + (linha.isOdd ? gap / 2 : 0);
          x < local.right;
          x += gap
        ) {
          canvas.drawCircle(Offset(x, y), 1.7, ponto);
        }
      }
      canvas.restore();
    }

    final forca = suspense ? 0.55 : 0.8;
    retalho(
      Rect.fromLTWH(-w * 0.16, -h * 0.05, w * 0.42, h * 0.20),
      -0.05,
      FraseColors.rosa,
      0.16 * forca,
    );
    retalho(
      Rect.fromLTWH(w * 0.78, -h * 0.04, w * 0.40, h * 0.18),
      0.04,
      FraseColors.turquesa,
      0.16 * forca,
    );
    retalho(
      Rect.fromLTWH(-w * 0.20, h * 0.72, w * 0.44, h * 0.24),
      0.03,
      FraseColors.amarelo,
      0.20 * forca,
    );
    retalho(
      Rect.fromLTWH(w * 0.82, h * 0.66, w * 0.38, h * 0.26),
      -0.04,
      accent,
      0.15 * forca,
    );
    retalho(
      Rect.fromLTWH(w * 0.40, -h * 0.09, w * 0.30, h * 0.13),
      0.02,
      FraseColors.laranja,
      0.13 * forca,
    );

    // Sol de cartaz espiando no canto superior direito.
    canvas.drawCircle(
      Offset(w * 1.02, h * 0.02),
      w * 0.16,
      Paint()..color = FraseColors.amarelo.withValues(alpha: 0.28 * forca),
    );
    canvas.drawCircle(
      Offset(w * 1.02, h * 0.02),
      w * 0.16,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = FraseColors.tinta.withValues(alpha: 0.12),
    );

    // Meio-tom de impressão na parede inteira, crescendo para os
    // cantos e sumindo no centro, sem competir com os papéis.
    final dotPaint = Paint()
      ..color = FraseColors.tinta.withValues(alpha: suspense ? 0.06 : 0.045);
    const gap = 26.0;
    for (var x = gap / 2; x < w; x += gap) {
      for (var y = gap / 2; y < h; y += gap) {
        final dx = (x - w / 2) / (w / 2);
        final dy = (y - h / 2) / (h / 2);
        final dist = math.sqrt(dx * dx + dy * dy);
        if (dist < 0.55) continue;
        canvas.drawCircle(Offset(x, y), 2.4 * (dist - 0.45), dotPaint);
      }
    }

    // Faixa rasgada da cor da fase colada no pé da parede.
    final faixa = Path()..moveTo(0, h);
    const passo = 46.0;
    var sobe = true;
    for (var x = 0.0; x <= w + passo; x += passo, sobe = !sobe) {
      faixa.lineTo(x, h - (sobe ? 30 : 20));
    }
    faixa
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      faixa,
      Paint()..color = accent.withValues(alpha: suspense ? 0.14 : 0.20),
    );

    // Confetes de papel picado no pódio.
    if (celebracao) {
      final random = math.Random(7);
      for (var i = 0; i < 40; i++) {
        final x = random.nextDouble() * w;
        final y = random.nextDouble() * h * 0.55;
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(random.nextDouble() * math.pi);
        canvas.drawRect(
          const Rect.fromLTWH(-5, -2, 10, 4),
          Paint()..color = FraseColors.acento(i).withValues(alpha: 0.45),
        );
        canvas.restore();
      }
    }

    // Vinheta suave: as bordas da parede escurecem um tico.
    final vignette = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 1.05,
        colors: [
          Colors.transparent,
          FraseColors.tinta.withValues(alpha: suspense ? 0.22 : 0.10),
        ],
        stops: const [0.6, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);
  }

  @override
  bool shouldRepaint(_MuralPainter old) =>
      old.accent != accent || old.light != light;
}

/// Fita adesiva translúcida segurando o papel no mural.
class _Fita extends StatelessWidget {
  const _Fita({this.width = 76, this.angle = -0.05});

  final double width;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: width,
          height: 20,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD66B).withValues(alpha: 0.62),
            border: Border.all(
              color: FraseColors.tinta.withValues(alpha: 0.22),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Personalização do jogador (avatar + cor)
// ---------------------------------------------------------------------------

/// Avatar do jogador com a cor escolhida, a partir do perfil que a
/// visão expõe (`avatarId`/`corId` em jogadores, placar e resultados,
/// enriquecidos pela sala; reserva graciosa: sem perfil na visão, o
/// [PlayerAvatar] cai no personagem/cor padrão e nada quebra).
///
/// É o ponto único de personalização da tela: respostas reveladas,
/// placar, pódio e chips de status desenham o jogador por aqui, com
/// anel dourado opcional para o destaque (campeão, vencedora do confronto).
class _PlayerBadge extends StatelessWidget {
  const _PlayerBadge({
    required this.nome,
    this.avatarId,
    this.corId,
    this.estilo,
    this.size = 36,
    this.robo = false,
    this.ring = false,
  });

  factory _PlayerBadge.fromMap(
    Map<String, Object?> entry, {
    double size = 36,
    bool ring = false,
  }) {
    return _PlayerBadge(
      nome: '${entry['nome'] ?? entry['autor'] ?? '?'}',
      avatarId: entry['avatarId'] as String?,
      corId: entry['corId'] as String?,
      estilo: (entry['estilo'] ?? entry['autorEstilo']) as String?,
      size: size,
      robo: entry['robo'] == true,
      ring: ring,
    );
  }

  final String nome;
  final String? avatarId;
  final String? corId;

  /// Estilo personalizado codificado (`estilo`/`autorEstilo` da
  /// visão); nulo/vazio cai no avatar padrão.
  final String? estilo;
  final double size;
  final bool robo;

  /// Anel dourado de destaque (campeão do pódio, resposta vencedora).
  final bool ring;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Avatar de $nome',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: ring ? FraseColors.amarelo : FraseColors.tinta,
            width: ring ? 3.5 : 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: ring
                  ? FraseColors.amarelo.withValues(alpha: 0.75)
                  : FraseColors.tinta,
              offset: ring ? Offset.zero : const Offset(2.5, 2.5),
              blurRadius: ring ? 16 : 0,
            ),
          ],
        ),
        child: ClipOval(
          child: PlayerAvatar(
            avatarId: robo ? 'robo' : avatarId ?? '',
            corId: robo ? 'roxo' : corId ?? '',
            estilo: robo ? null : AvatarStyle.decode(estilo),
            size: size,
          ),
        ),
      ),
    );
  }
}

/// Papel colado no mural: papel tingido na cor do cartaz (pastel,
/// como os cards do Stop), borda grossa de tinta, sombra dura
/// deslocada na mesma cor, meio-tom de impressão no canto, fita
/// adesiva no topo e uma inclinação leve de quem colou na pressa.
/// Cantos quase retos (papel, não card de app) — é o material que
/// separa o REMATE do caderno do Stop.
class _PosterCard extends StatelessWidget {
  const _PosterCard({
    required this.child,
    this.accent = FraseColors.amarelo,
    this.rotation = 0,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.selected = false,
    this.fita = true,
  });

  final Widget child;

  /// Cor do cartaz: tinge o papel, pinta a sombra dura e, quando
  /// selecionado, acende o papel. Cada fase/lado passa a sua cor.
  final Color accent;

  /// Inclinação do papel colado (radianos, bem leve).
  final double rotation;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final bool selected;

  /// Fita adesiva no topo do papel.
  final bool fita;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(7);
    final fundoTopo = Color.lerp(
      accent,
      FraseColors.papel,
      selected ? 0.58 : 0.78,
    )!;
    final fundoBase = Color.lerp(
      accent,
      FraseColors.papel,
      selected ? 0.74 : 0.88,
    )!;
    return Transform.rotate(
      angle: rotation,
      child: AnimatedScale(
        scale: selected ? 1.012 : 1,
        duration: TurmoraMotion.micro,
        curve: TurmoraMotion.curveSpring,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(color: accent, offset: const Offset(6, 6)),
                  const BoxShadow(
                    color: FraseColors.tinta,
                    offset: Offset(6, 6),
                    blurRadius: 0,
                    spreadRadius: -3.5,
                  ),
                  if (selected)
                    BoxShadow(
                      color: accent.withValues(alpha: 0.5),
                      blurRadius: 18,
                      spreadRadius: 1,
                    ),
                ],
              ),
              child: Material(
                color: fundoBase,
                borderRadius: radius,
                child: InkWell(
                  borderRadius: radius,
                  onTap: onTap,
                  child: AnimatedContainer(
                    duration: TurmoraMotion.micro,
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [fundoTopo, fundoBase],
                      ),
                      border: Border.all(
                        color: FraseColors.tinta,
                        width: selected ? 4 : 3,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: radius,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _HalftonePainter(accent),
                              ),
                            ),
                          ),
                          Padding(padding: padding, child: child),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (fita) const Positioned(top: -10, left: 26, child: _Fita()),
          ],
        ),
      ),
    );
  }
}

/// Meio-tom de cartaz impresso: pontinhos na cor do cartaz, maiores
/// no canto inferior direito e sumindo para o resto do papel.
class _HalftonePainter extends CustomPainter {
  const _HalftonePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.20);
    const gap = 15.0;
    var row = 0;
    for (var y = gap / 2; y < size.height; y += gap, row++) {
      for (
        var x = gap / 2 + (row.isOdd ? gap / 2 : 0);
        x < size.width;
        x += gap
      ) {
        final t = (x / size.width + y / size.height) / 2;
        if (t < 0.5) continue;
        canvas.drawCircle(Offset(x, y), 1 + 2.6 * (t - 0.5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_HalftonePainter old) => old.color != color;
}

/// Resposta como papel grande colado no mural — a peça central do
/// confronto. Faixa de cartaz listrada no topo (letra A/B ou, na
/// revelação, o autor), linha de rasgo, aspas gigantes em meio-tom,
/// fitas nos cantos e o texto grande em papel tingido com borda
/// grossa e sombra dura. Na apresentação e na votação o cabeçalho é
/// anônimo ("RESPOSTA A · autor secreto"): nada de nome, avatar ou
/// cor do autor — cor e inclinação são da posição no confronto,
/// nunca da pessoa.
class _RespostaCartaz extends StatelessWidget {
  const _RespostaCartaz({
    required this.accent,
    required this.letra,
    required this.titulo,
    required this.child,
    this.leading,
    this.trailing,
    this.selected = false,
    this.dimmed = false,
    this.compacto = false,
    this.onTap,
  });

  final Color accent;

  /// Letra da posição no confronto (A/B): identidade do papel,
  /// nunca do autor.
  final String letra;

  /// "RESPOSTA A" no anonimato; nome do autor na revelação.
  final String titulo;

  /// Avatar do autor — só na revelação; nulo no anonimato.
  final Widget? leading;

  /// Selo da direita: "autor secreto", carimbo do voto, troféu…
  final Widget? trailing;

  final bool selected;
  final bool dimmed;
  final bool compacto;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    final faixa = compacto ? 32.0 : 44.0;
    final fundoTopo = Color.lerp(
      accent,
      FraseColors.papel,
      selected ? 0.52 : 0.72,
    )!;
    final fundoBase = Color.lerp(
      accent,
      FraseColors.papel,
      selected ? 0.70 : 0.85,
    )!;
    final fgFaixa = _fgSobre(accent);
    return Transform.rotate(
      // Inclinação da posição (A para um lado, B para o outro):
      // papel colado na pressa, sem denunciar autor nenhum.
      angle: letra == 'A' ? -0.007 : 0.007,
      child: AnimatedScale(
        scale: selected ? 1.015 : 1,
        duration: TurmoraMotion.micro,
        curve: TurmoraMotion.curveSpring,
        child: Opacity(
          opacity: dimmed ? 0.55 : 1,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  boxShadow: [
                    BoxShadow(color: accent, offset: const Offset(6, 6)),
                    const BoxShadow(
                      color: FraseColors.tinta,
                      offset: Offset(6, 6),
                      blurRadius: 0,
                      spreadRadius: -3.5,
                    ),
                    if (selected)
                      BoxShadow(
                        color: accent.withValues(alpha: 0.55),
                        blurRadius: 20,
                        spreadRadius: 1,
                      ),
                  ],
                ),
                child: Material(
                  color: fundoBase,
                  borderRadius: radius,
                  child: InkWell(
                    borderRadius: radius,
                    onTap: onTap,
                    child: AnimatedContainer(
                      duration: TurmoraMotion.micro,
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [fundoTopo, fundoBase],
                        ),
                        border: Border.all(
                          color: FraseColors.tinta,
                          width: selected ? 4.5 : 3.5,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: radius,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _HalftonePainter(accent),
                                ),
                              ),
                            ),
                            // Aspas gigantes de cartaz, atrás do texto.
                            Positioned(
                              right: compacto ? 2 : 8,
                              top: faixa - (compacto ? 16 : 20),
                              child: IgnorePointer(
                                child: Text(
                                  '”',
                                  style: TextStyle(
                                    fontSize: compacto ? 80 : 112,
                                    height: 1,
                                    fontWeight: FontWeight.w900,
                                    color: accent.withValues(alpha: 0.30),
                                  ),
                                ),
                              ),
                            ),
                            Column(
                              mainAxisSize: compacto
                                  ? MainAxisSize.max
                                  : MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Faixa de cartaz listrada: letra + título.
                                Container(
                                  height: faixa,
                                  decoration: BoxDecoration(
                                    color: accent,
                                    border: const Border(
                                      bottom: BorderSide(
                                        color: FraseColors.tinta,
                                        width: 3,
                                      ),
                                    ),
                                  ),
                                  child: Stack(
                                    children: [
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: CustomPaint(
                                            painter: _FaixaPainter(),
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: compacto ? 9 : 13,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: compacto ? 24 : 30,
                                              height: compacto ? 24 : 30,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: FraseColors.tinta,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: FraseColors.papel,
                                                  width: 2,
                                                ),
                                              ),
                                              child: Text(
                                                letra,
                                                style: TextStyle(
                                                  fontSize: compacto ? 13 : 16,
                                                  fontWeight: FontWeight.w900,
                                                  color: FraseColors.papel,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            if (leading != null) ...[
                                              leading!,
                                              const SizedBox(width: 8),
                                            ],
                                            Expanded(
                                              child: Text(
                                                titulo,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: compacto
                                                      ? 14.5
                                                      : 17,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 0.6,
                                                  color: fgFaixa,
                                                  shadows:
                                                      fgFaixa == Colors.white
                                                      ? const [
                                                          Shadow(
                                                            color: FraseColors
                                                                .tinta,
                                                            offset: Offset(
                                                              1.5,
                                                              1.5,
                                                            ),
                                                          ),
                                                        ]
                                                      : null,
                                                ),
                                              ),
                                            ),
                                            ?trailing,
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Linha de rasgo entre faixa e texto.
                                SizedBox(
                                  height: compacto ? 6 : 10,
                                  child: CustomPaint(painter: _RasgoPainter()),
                                ),
                                // Deitado: o corpo ocupa a altura que
                                // sobra (texto encolhe, nunca corta nem
                                // rola). Em pé: altura natural.
                                if (compacto)
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        0,
                                        12,
                                        8,
                                      ),
                                      child: child,
                                    ),
                                  )
                                else
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      18,
                                      2,
                                      18,
                                      16,
                                    ),
                                    child: child,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -10,
                left: compacto ? 14 : 22,
                child: _Fita(width: compacto ? 56 : 72, angle: -0.08),
              ),
              Positioned(
                top: -10,
                right: compacto ? 14 : 22,
                child: _Fita(width: compacto ? 56 : 72, angle: 0.07),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Listras diagonais da faixa do cartaz, em véu branco de impressão.
class _FaixaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 7;
    for (var x = -size.height; x < size.width; x += 26) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_FaixaPainter old) => false;
}

/// Linha de rasgo do papel: tracinhos de tinta sobre o papel.
class _RasgoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = FraseColors.tinta.withValues(alpha: 0.40)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const dash = 7.0;
    const gap = 6.0;
    for (var x = 8.0; x < size.width - 8; x += dash + gap) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(math.min(x + dash, size.width - 8), size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RasgoPainter old) => false;
}

/// Etiqueta de papel colada: retângulo colorido tortinho, borda de
/// tinta, sombra dura curta e texto forte de cartaz.
class _Sticker extends StatelessWidget {
  const _Sticker(this.label, {this.color = FraseColors.rosa, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = _fgSobre(color);
    return Transform.rotate(
      angle: -0.02,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: FraseColors.tinta, width: 2),
          boxShadow: const [
            BoxShadow(color: FraseColors.tinta, offset: Offset(2.5, 2.5)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: fg),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botão grande de papel colado, com compressão de toque e efeito sonoro.
class _FraseButton extends StatelessWidget {
  const _FraseButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = FraseColors.rosa,
    this.sound = true,
    this.compacto = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final bool sound;

  /// Botão menor, para a barra de baixo das telas deitadas.
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(12);
    final fg = _fgSobre(color);
    return TurmoraPressable(
      enabled: enabled,
      scale: 0.965,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: const [
              BoxShadow(color: FraseColors.tinta, offset: Offset(4, 4)),
            ],
          ),
          child: Material(
            color: color,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: enabled
                  ? () {
                      if (sound) {
                        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                      }
                      onPressed!();
                    }
                  : null,
              child: Container(
                height: compacto ? 44 : 58,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: FraseColors.tinta, width: 3),
                ),
                // Rótulo nunca trunca: encolhe um tico se apertar.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 21, color: fg),
                        const SizedBox(width: 9),
                      ],
                      Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: compacto ? 14.5 : 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                          color: fg,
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
    );
  }
}

/// Chip de configuração estilo cartaz.
class _FraseChip extends StatelessWidget {
  const _FraseChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color = FraseColors.turquesa,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(10);
    return TurmoraPressable(
      scale: 0.94,
      child: Material(
        color: selected ? color : Color.lerp(color, FraseColors.papel, 0.72),
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
            onTap();
          },
          child: AnimatedContainer(
            duration: TurmoraMotion.micro,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: selected
                  ? color
                  : Color.lerp(color, FraseColors.papel, 0.72),
              borderRadius: radius,
              border: Border.all(color: FraseColors.tinta, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: selected ? FraseColors.tinta : color,
                  offset: const Offset(3, 3),
                ),
              ],
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: selected ? _fgSobre(color) : FraseColors.tinta,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Título de cartaz sobre a parede: caixa alta, peso máximo e
/// sombra dura amarela deslocada, como tinta sobre tinta no lambe.
TextStyle _posterTitle(double size, {Color color = FraseColors.tinta}) {
  return TextStyle(
    fontSize: size,
    height: 1.04,
    fontWeight: FontWeight.w900,
    letterSpacing: 0.5,
    color: color,
    shadows: const [Shadow(color: FraseColors.amarelo, offset: Offset(3, 3))],
  );
}

/// Título com personalidade: cada letra numa tinta de cartaz que lê
/// sobre a parede clara, peso máximo e sombra dura de tinta. É um
/// [Text.rich], então o texto continua legível para leitores de tela
/// e buscas.
class _TituloCartaz extends StatelessWidget {
  const _TituloCartaz(
    this.texto, {
    this.size = 24,
    this.textAlign = TextAlign.start,
    this.maxLines,
  });

  final String texto;
  final double size;
  final TextAlign textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    var cor = 0;
    return Text.rich(
      TextSpan(
        children: [
          for (final letra in texto.split(''))
            TextSpan(
              text: letra,
              style: TextStyle(
                color: letra.trim().isEmpty
                    ? FraseColors.rosa
                    : FraseColors.acentoTitulo(cor++),
              ),
            ),
        ],
      ),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: size,
        height: 1.08,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.4,
        shadows: [
          Shadow(
            color: FraseColors.tinta,
            offset: Offset(size * 0.07, size * 0.07),
          ),
        ],
      ),
    );
  }
}

/// Cronômetro simples: reloginho + segundos, sem pulsar nem competir
/// com a frase. A barra fina embaixo só mostra o tempo esvaziando.
class _SimpleCountdown extends StatelessWidget {
  const _SimpleCountdown({required this.seconds, required this.total});

  final int seconds;
  final int total;

  @override
  Widget build(BuildContext context) {
    final fraction = total <= 0 ? 0.0 : (seconds / total).clamp(0.0, 1.0);
    final color = seconds <= 10
        ? FraseColors.rosa
        : FraseColors.tinta.withValues(alpha: 0.75);
    return Semantics(
      label: 'Faltam $seconds segundos',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(Icons.schedule_rounded, size: 15, color: color),
              const SizedBox(width: 4),
              Text(
                '${seconds}s',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Container(
            height: 7,
            decoration: BoxDecoration(
              color: FraseColors.papel.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: FraseColors.tinta, width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: fraction),
                duration: const Duration(milliseconds: 950),
                curve: Curves.linear,
                builder: (context, value, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value.clamp(0.0, 1.0),
                  child: ColoredBox(
                    color: seconds <= 10
                        ? FraseColors.rosa
                        : FraseColors.turquesa,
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

/// Linha discreta de progresso da turma ("3 de 6 respostas"), no lugar
/// das barras e chips de status que poluíam a tela.
class _ProgressLine extends StatelessWidget {
  const _ProgressLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: FraseColors.tinta.withValues(alpha: 0.75),
      ),
    );
  }
}

/// Chuva de confetes coloridos (resultados e pódio).
class _ConfettiBurst extends StatefulWidget {
  const _ConfettiBurst({super.key});

  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (TurmoraMotion.reduced(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _ConfettiPainter(_controller.value),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    final paint = Paint();
    for (var i = 0; i < 34; i++) {
      final x0 = random.nextDouble();
      final speed = 0.75 + random.nextDouble() * 0.6;
      final drift = (random.nextDouble() - 0.5) * 0.16;
      final phase = random.nextDouble() * math.pi * 2;
      final w = 6 + random.nextDouble() * 7;
      final h = 4 + random.nextDouble() * 6;
      final y = -0.06 + t * 1.18 * speed;
      if (y > 1.05) continue;
      final x = x0 + drift * t + math.sin(phase + t * 9) * 0.012;
      paint.color = FraseColors.acento(i)
          .withValues(alpha: (1 - t * 0.55).clamp(0, 1));
      canvas.save();
      canvas.translate(x * size.width, y * size.height);
      canvas.rotate(phase + t * (4 + i % 5));
      if (i % 4 == 0) {
        canvas.drawCircle(Offset.zero, w * 0.4, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// Botão de som sobre a parede clara: círculo de papel com borda de
/// tinta atrás do ícone compartilhado (que é claro, pensado para
/// fundo escuro).
class _SomNoMural extends StatelessWidget {
  const _SomNoMural({required this.tamanho});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: FraseColors.papel.withValues(alpha: 0.85),
        shape: BoxShape.circle,
        border: Border.all(color: FraseColors.tinta, width: 2),
      ),
      child: BotaoDeSom(tamanho: tamanho),
    );
  }
}

/// Peças do mural reaproveitadas pela tela solo (mesmo material,
/// sem duplicar o desenho).
typedef RemateBackground = _FraseBackground;
typedef RematePosterCard = _PosterCard;
typedef RemateButton = _FraseButton;
typedef RemateChip = _FraseChip;
typedef RemateSticker = _Sticker;
typedef RemateTitle = _TituloCartaz;
typedef RemateSom = _SomNoMural;

/// Tela de espera calma, ocupando a tela inteira (sala ainda não
/// começou / visão inesperada): só título, uma linha e os pontinhos.
class _WaitingPoster extends StatelessWidget {
  const _WaitingPoster({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return _FraseBackground(
      accent: FraseColors.rosa,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 32, 28, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TituloCartaz(title, size: 26, textAlign: TextAlign.center),
                const SizedBox(height: 10),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                    color: FraseColors.tinta.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 22),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TurmoraPulseDot(color: FraseColors.amarelo, size: 9),
                    SizedBox(width: 10),
                    TurmoraPulseDot(color: FraseColors.rosa, size: 9),
                    SizedBox(width: 10),
                    TurmoraPulseDot(color: FraseColors.turquesa, size: 9),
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

// ---------------------------------------------------------------------------
// Tela de entrada / configuração do jogo
// ---------------------------------------------------------------------------

/// Modo de partida escolhido pelo anfitrião (contrato `FraseConfig.modo`).
///
/// Cada modo é um programa com clima e ritmo próprios: escolher o modo
/// já acerta clima, rodadas e tempos — o anfitrião só faz o ajuste fino
/// nas etapas seguintes, se quiser. O clima vai no campo `clima` da
/// configuração (não só no recorte de categorias): família barra as
/// polêmicas leves, polêmica as coloca em destaque e misto libera tudo.
enum _ModoPartida {
  classico(
    id: 'classico',
    label: 'Clássico',
    icon: Icons.campaign_rounded,
    color: FraseColors.turquesa,
    clima: FraseConfig.climaMisto,
    climaLabel: 'clima misto',
    descricao:
        'A partida completa: um pouco de tudo, quadros variados e '
        'final valendo o dobro. Para a maioria das noites.',
    rounds: 5,
    writeSeconds: 60,
    voteSeconds: 30,
    resultsSeconds: 15,
  ),
  polemica(
    id: 'polemica',
    label: 'Polêmica',
    icon: Icons.local_fire_department_rounded,
    color: FraseColors.rosa,
    clima: FraseConfig.climaPolemica,
    climaLabel: 'clima polêmico',
    descricao:
        'Opiniões leves do dia a dia em destaque, para debater e rir. '
        'Provocação boa, sem ofensa!',
    rounds: 5,
    writeSeconds: 60,
    voteSeconds: 30,
    resultsSeconds: 15,
  ),
  familia(
    id: 'familia',
    label: 'Família',
    icon: Icons.home_rounded,
    color: FraseColors.verde,
    clima: FraseConfig.climaFamilia,
    climaLabel: 'clima família',
    descricao:
        'Frases leves para todas as idades, sem nenhuma polêmica: '
        'para jogar com todo mundo.',
    rounds: 5,
    writeSeconds: 60,
    voteSeconds: 30,
    resultsSeconds: 15,
  ),
  relampago(
    id: 'relampago',
    label: 'Relâmpago',
    icon: Icons.bolt_rounded,
    color: FraseColors.laranja,
    clima: FraseConfig.climaMisto,
    climaLabel: 'clima misto',
    descricao:
        'Curto e frenético: poucas rodadas e relógio apertado. '
        'Quem pensar demais, perde!',
    rounds: 3,
    writeSeconds: 30,
    voteSeconds: 15,
    resultsSeconds: 8,
  ),
  maratona(
    id: 'maratona',
    label: 'Maratona',
    icon: Icons.emoji_events_rounded,
    color: FraseColors.azul,
    clima: FraseConfig.climaMisto,
    climaLabel: 'clima misto',
    descricao:
        'A noite inteira de mural: 12 rodadas passando por todos '
        'os quadros, para a turma que não quer parar de rir.',
    rounds: 12,
    writeSeconds: 60,
    voteSeconds: 30,
    resultsSeconds: 15,
  );

  const _ModoPartida({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.clima,
    required this.climaLabel,
    required this.descricao,
    required this.rounds,
    required this.writeSeconds,
    required this.voteSeconds,
    required this.resultsSeconds,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;

  /// Clima que o modo liga no campo `clima` da configuração.
  final String clima;
  final String climaLabel;
  final String descricao;

  /// Ritmo padrão do modo (o anfitrião pode ajustar depois).
  final int rounds;
  final int writeSeconds;
  final int voteSeconds;
  final int resultsSeconds;

  String get ritmo =>
      '$rounds rodadas · ${writeSeconds}s para escrever · '
      '${voteSeconds}s para votar';
}

/// Categorias temáticas do banco de frases (mesma lista de
/// `fraseCategorias` em `lib/data/complete_frase_phrases.dart`), na
/// ordem de exibição. Tudo ligado é o padrão.
const List<String> _todasCategorias = [
  'Cotidiano',
  'Escola e trabalho',
  'Família',
  'Animais',
  'Comida',
  'Tecnologia',
  'Viagem e natureza',
  'Esporte e brincadeiras',
  'Romance',
  'Polêmicas leves',
];

/// Capa do REMATE desenhada em código: um pedaço do mural com a
/// frase colada em papel torto, a continuação destacada de marca-
/// texto, aspas de cartaz, fita adesiva e o carimbo do nome.
/// Substitui a antiga capa em imagem: vetor sobre imagem de IA.
class _CapaRemate extends StatelessWidget {
  const _CapaRemate();

  @override
  Widget build(BuildContext context) {
    return _PosterCard(
      accent: FraseColors.rosa,
      rotation: -0.01,
      padding: EdgeInsets.zero,
      fita: false,
      child: SizedBox(
        height: 196,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned.fill(child: CustomPaint(painter: _CapaPainter())),
            Positioned(
              left: 18,
              right: 64,
              top: 30,
              child: Transform.rotate(
                angle: -0.025,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  decoration: BoxDecoration(
                    color: FraseColors.papel,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: FraseColors.tinta, width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: FraseColors.turquesa,
                        offset: Offset(5, 5),
                      ),
                    ],
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ninguém deveria confiar em quem…',
                        style: TextStyle(
                          fontSize: 20,
                          height: 1.18,
                          fontWeight: FontWeight.w900,
                          color: FraseColors.tinta,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'usa meia com sandália no churrasco',
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: FraseColors.tinta,
                          backgroundColor: FraseColors.amarelo,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Positioned(top: 16, left: 64, child: _Fita(width: 84)),
            Positioned(
              right: 12,
              bottom: 34,
              child: Transform.rotate(
                angle: 0.14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: FraseColors.papel.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: FraseColors.rosa, width: 3),
                  ),
                  child: const Text(
                    'REMATE!',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      color: FraseColors.rosa,
                    ),
                  ),
                ),
              ),
            ),
            const Positioned(
              right: 12,
              top: 12,
              child: _Sticker('3 A 12 JOGADORES', color: FraseColors.amarelo),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fundo da capa: retalhos e meio-tom do mural em miniatura.
class _CapaPainter extends CustomPainter {
  const _CapaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [FraseColors.paredeClara, FraseColors.parede],
        ).createShader(Offset.zero & size),
    );
    void retalho(Rect rect, double angulo, Color cor, double alpha) {
      canvas.save();
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(angulo);
      final local = Rect.fromCenter(
        center: Offset.zero,
        width: rect.width,
        height: rect.height,
      );
      canvas.drawRect(local, Paint()..color = cor.withValues(alpha: alpha));
      final ponto = Paint()..color = cor.withValues(alpha: alpha * 1.4);
      for (var y = local.top + 7; y < local.bottom; y += 13) {
        for (var x = local.left + 7; x < local.right; x += 13) {
          canvas.drawCircle(Offset(x, y), 1.8, ponto);
        }
      }
      canvas.restore();
    }

    retalho(Rect.fromLTWH(-30, -24, 190, 110), -0.06, FraseColors.rosa, 0.20);
    retalho(
      Rect.fromLTWH(size.width - 130, -30, 170, 120),
      0.05,
      FraseColors.turquesa,
      0.20,
    );
    retalho(
      Rect.fromLTWH(size.width - 190, size.height - 70, 220, 100),
      -0.03,
      FraseColors.amarelo,
      0.26,
    );
    retalho(
      Rect.fromLTWH(-40, size.height - 64, 170, 90),
      0.04,
      FraseColors.verde,
      0.18,
    );
    // Aspas gigantes de cartaz no canto.
    final aspas = TextPainter(
      text: TextSpan(
        text: '”',
        style: TextStyle(
          fontSize: 150,
          height: 1,
          fontWeight: FontWeight.w900,
          color: FraseColors.rosa.withValues(alpha: 0.30),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    aspas.paint(canvas, Offset(size.width - 92, size.height - 128));
  }

  @override
  bool shouldRepaint(_CapaPainter old) => false;
}

/// Entrada do REMATE: primeiro a pessoa decide como quer
/// jogar (sozinho simulado, criar sala ou entrar numa sala) e só
/// depois configura a partida **por etapas**
/// (1 modo → 2 ritmo → 3 regras → 4 resumo), já adaptada ao modo
/// escolhido. Entrar numa sala não configura nada: vai direto ao QR.
class CompleteFraseSetupScreen extends StatefulWidget {
  const CompleteFraseSetupScreen({super.key, this.modoInicial});

  /// Modo já decidido na home (ex.: "Jogar sozinho"): cai direto na
  /// configuração dele. Sem ele, a primeira decisão é o modo.
  final ModoDeJogo? modoInicial;

  @override
  State<CompleteFraseSetupScreen> createState() =>
      _CompleteFraseSetupScreenState();
}

class _CompleteFraseSetupScreenState extends State<CompleteFraseSetupScreen> {
  static const _etapas = ['Modo', 'Ritmo', 'Regras', 'Resumo'];

  /// Como a pessoa quer jogar, decidido antes de configurar.
  /// `null` mostra a tela de escolha; trocar de modo volta para ela
  /// sem perder a configuração já feita.
  late ModoDeJogo? _modoDeJogo = widget.modoInicial;

  /// Último modo escolhido, para o card dele aparecer marcado ao
  /// voltar para a tela de escolha.
  late ModoDeJogo? _ultimoModoDeJogo = widget.modoInicial;

  int _etapa = 0;
  _ModoPartida _modo = _ModoPartida.classico;
  int _rounds = _ModoPartida.classico.rounds;
  int _writeSeconds = _ModoPartida.classico.writeSeconds;
  int _voteSeconds = _ModoPartida.classico.voteSeconds;
  final Set<String> _categorias = {..._todasCategorias};
  bool _roboAtivo = true;
  bool _rodadaFinalDobro = true;
  int _pontosPorVoto = 100;
  int _bonusMaisVotada = 50;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Entrou no jogo: sai a trilha do app, entra a base do jogo
      // (escrita) até a partida começar e os momentos assumirem.
      ServicoDeSom.instancia.tocarMomento(MomentoSonoro.escrita);
    });
  }

  /// Estimativa honesta da duração: escrita + votação + revelação.
  int get _estimatedMinutes =>
      math.max(1, (_rounds * (_writeSeconds + _voteSeconds + 20) / 60).ceil());

  /// Configuração real da partida, com todos os campos do contrato:
  /// modo e clima do modo, ritmo ajustado, categorias, robô, dobro da
  /// final e pontuação. Campos explícitos vencem o preset do modo;
  /// o clima é sempre o do modo escolhido.
  FraseConfig get _config => FraseConfig(
    modo: _modo.id,
    clima: _modo.clima,
    rounds: _rounds,
    writeSeconds: _writeSeconds,
    voteSeconds: _voteSeconds,
    resultsSeconds: _modo.resultsSeconds,
    categorias: [
      for (final categoria in _todasCategorias)
        if (_categorias.contains(categoria)) categoria,
    ],
    roboAtivo: _roboAtivo,
    rodadaFinalDobro: _rodadaFinalDobro,
    pontosPorVoto: _pontosPorVoto,
    bonusMaisVotada: _bonusMaisVotada,
  );

  Future<void> _criarSala() async {
    // Frases criadas pela turma guardadas neste aparelho entram no
    // sorteio da partida (categoria "Criada pela turma").
    final frasesGuardadas = await carregarPromptsFrasesCriadas();
    if (!mounted) return;
    await _abrir(
      HostRoomScreen(adapter: _adapterDaSala(_config, frasesGuardadas)),
    );
  }

  /// Abre uma tela do jogo (sala, solo, entrar) e, ao voltar para a
  /// configuração, retoma a trilha base do jogo — sem ficar preso no
  /// momento em que a partida terminou (pódio, revelação...).
  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    if (mounted) {
      ServicoDeSom.instancia.tocarMomento(MomentoSonoro.escrita);
    }
  }

  /// Adaptador da sala com as frases guardadas deste aparelho e o
  /// callback que guarda cada frase criada na partida (de qualquer
  /// jogador) aqui no aparelho do anfitrião, com dedupe no store.
  CompleteFraseAdapter _adapterDaSala(
    FraseConfig config,
    List<FrasePrompt> frasesGuardadas,
  ) {
    return CompleteFraseAdapter(
      config: config,
      frasesGuardadas: frasesGuardadas,
      onFraseCriada: guardarFraseCriadaDaTurma,
    );
  }

  /// Lista simples das frases criadas guardadas, com apagar.
  void _abrirFrasesCriadas() {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: FraseColors.papel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const _FrasesCriadasSheet(),
    );
  }

  void _escolherModo(_ModoPartida modo) {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    setState(() {
      _modo = modo;
      _rounds = modo.rounds;
      _writeSeconds = modo.writeSeconds;
      _voteSeconds = modo.voteSeconds;
    });
  }

  void _irParaEtapa(int etapa) {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    setState(() => _etapa = etapa.clamp(0, _etapas.length - 1));
  }

  /// Primeira decisão, antes de configurar: entrar numa sala vai
  /// direto para a leitura do QR code; solo e sala seguem para a
  /// configuração por etapas, preservando o que já foi montado.
  void _escolherModoDeJogo(ModoDeJogo modo) {
    if (modo == ModoDeJogo.entrar) {
      _abrir(const JoinRoomScreen());
      return;
    }
    setState(() {
      _modoDeJogo = modo;
      _ultimoModoDeJogo = modo;
    });
  }

  /// Volta à escolha do modo sem perder a configuração já feita.
  void _trocarModoDeJogo() {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    setState(() => _modoDeJogo = null);
  }

  void _abrirGuia() {
    final guide = gameGuideBySlug('complete-a-frase');
    if (guide == null) return;
    showGameGuide(
      context,
      guide,
      colors: const [FraseColors.fundoClaro, FraseColors.fundo],
      accent: FraseColors.amarelo,
    );
  }

  // --- Peças da configuração ---

  Widget _configRow(
    String label,
    IconData icon,
    List<int> options,
    int value,
    ValueChanged<int> onChanged,
    String suffix,
    Color color, {
    String Function(int option)? optionLabel,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: FraseColors.tinta, width: 2.5),
              ),
              child: Icon(icon, size: 16, color: _fgSobre(color)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: FraseColors.tinta,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in options)
              _FraseChip(
                label: optionLabel?.call(option) ?? '$option$suffix',
                selected: value == option,
                color: color,
                onTap: () => setState(() => onChanged(option)),
              ),
          ],
        ),
      ],
    );
  }

  Widget _toggleRow({
    required String label,
    required String descricao,
    required IconData icon,
    required Color color,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: value ? color : FraseColors.tinta.withValues(alpha: 0.25),
            shape: BoxShape.circle,
            border: Border.all(color: FraseColors.tinta, width: 2.5),
          ),
          child: Icon(
            icon,
            size: 19,
            color: value ? _fgSobre(color) : Colors.white,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                  color: FraseColors.tinta,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                descricao,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                  color: FraseColors.suave,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Switch(
          value: value,
          activeThumbColor: Colors.white,
          activeTrackColor: color,
          onChanged: (v) {
            ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
            setState(() => onChanged(v));
          },
        ),
      ],
    );
  }

  Widget _howStep(int index, IconData icon, String title, String body) {
    final color = FraseColors.acento(index + 1);
    return Expanded(
      child: TurmoraEntrance(
        index: index,
        child: _PosterCard(
          accent: color,
          rotation: index.isEven ? -0.015 : 0.015,
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: FraseColors.tinta, width: 2.5),
                ),
                child: Icon(icon, size: 20, color: _fgSobre(color)),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: FraseColors.tinta,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: FraseColors.suave,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modoCard(_ModoPartida modo) {
    final selected = _modo == modo;
    return TurmoraPressable(
      scale: 0.98,
      child: _PosterCard(
        accent: modo.color,
        selected: selected,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        onTap: () => _escolherModo(modo),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: modo.color,
                shape: BoxShape.circle,
                border: Border.all(color: FraseColors.tinta, width: 2.5),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: modo.color.withValues(alpha: 0.6),
                          blurRadius: 14,
                        ),
                      ]
                    : null,
              ),
              child: Icon(modo.icon, size: 23, color: _fgSobre(modo.color)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          modo.label,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: FraseColors.tinta,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _Sticker(
                        modo.climaLabel.toUpperCase(),
                        color: modo.color,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    modo.descricao,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: FraseColors.suave,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    modo.ritmo,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: modo.color == FraseColors.amarelo
                          ? FraseColors.laranja
                          : modo.color,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 26,
              color: selected ? modo.color : FraseColors.suave,
            ),
          ],
        ),
      ),
    );
  }

  /// Indicador de etapas da configuração: onde estou, o que já foi e o
  /// que vem depois. Etapas anteriores são tocáveis para voltar.
  Widget _etapaIndicator() {
    return Row(
      children: [
        for (var i = 0; i < _etapas.length; i++) ...[
          Expanded(
            child: GestureDetector(
              onTap: i < _etapa ? () => _irParaEtapa(i) : null,
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: TurmoraMotion.micro,
                    width: i == _etapa ? 34 : 28,
                    height: i == _etapa ? 34 : 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i < _etapa
                          ? FraseColors.verde
                          : i == _etapa
                          ? _modo.color
                          : FraseColors.papel.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                      border: Border.all(color: FraseColors.tinta, width: 2.5),
                      boxShadow: i == _etapa
                          ? [
                              BoxShadow(
                                color: _modo.color.withValues(alpha: 0.65),
                                blurRadius: 14,
                              ),
                            ]
                          : null,
                    ),
                    child: i < _etapa
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: FraseColors.tinta,
                          )
                        : Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: i == _etapa
                                  ? _fgSobre(_modo.color)
                                  : FraseColors.tinta.withValues(alpha: 0.6),
                            ),
                          ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _etapas[i],
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: i == _etapa
                          ? FraseColors.tinta
                          : FraseColors.suave,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (i < _etapas.length - 1)
            Container(
              width: 22,
              height: 4,
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: i < _etapa
                    ? FraseColors.verde
                    : FraseColors.tinta.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
        ],
      ],
    );
  }

  Widget _resumoRow(IconData icon, String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: FraseColors.tinta, width: 2.5),
            ),
            child: Icon(icon, size: 16, color: _fgSobre(color)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: FraseColors.suave,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w900,
                color: FraseColors.tinta,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Conteúdo de cada etapa ---

  Widget _etapaModo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'QUAL É O MODO DA NOITE?',
          style: _posterTitle(19, color: FraseColors.tinta),
        ),
        const SizedBox(height: 6),
        const Text(
          'O modo já acerta o clima e o ritmo do programa. '
          'Depois você ajusta os detalhes, se quiser.',
          style: TextStyle(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: FraseColors.suave,
          ),
        ),
        const SizedBox(height: 14),
        for (final modo in _ModoPartida.values) ...[
          TurmoraEntrance(index: modo.index, child: _modoCard(modo)),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _etapaRitmo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'O RITMO DA PARTIDA',
          style: _posterTitle(19, color: FraseColors.tinta),
        ),
        const SizedBox(height: 6),
        Text(
          'Já veio pronto do modo ${_modo.label}. Mexa só se a turma '
          'pedir outro ritmo.',
          style: const TextStyle(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: FraseColors.suave,
          ),
        ),
        const SizedBox(height: 18),
        _configRow(
          'Rodadas',
          Icons.repeat_rounded,
          const [3, 5, 7, 10, 12],
          _rounds,
          (v) => _rounds = v,
          '',
          FraseColors.rosa,
        ),
        const SizedBox(height: 20),
        _configRow(
          'Tempo para escrever',
          Icons.edit_rounded,
          const [30, 45, 60, 75, 90],
          _writeSeconds,
          (v) => _writeSeconds = v,
          's',
          FraseColors.turquesa,
        ),
        const SizedBox(height: 20),
        _configRow(
          'Tempo para votar',
          Icons.how_to_vote_rounded,
          const [15, 20, 30, 40, 45],
          _voteSeconds,
          (v) => _voteSeconds = v,
          's',
          FraseColors.laranja,
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: FraseColors.amarelo.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: FraseColors.tinta, width: 2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 17,
                color: FraseColors.tinta,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  '$_rounds rodadas · cerca de $_estimatedMinutes min de partida',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: FraseColors.tinta,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _etapaRegras() {
    final todas = _categorias.length == _todasCategorias.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'TEMAS E REGRAS DA CASA',
          style: _posterTitle(19, color: FraseColors.tinta),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tudo ligado é o padrão divertido. Desligue só o que a sua '
          'turma não curte.',
          style: TextStyle(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: FraseColors.suave,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: FraseColors.azul,
                shape: BoxShape.circle,
                border: Border.fromBorderSide(
                  BorderSide(color: FraseColors.tinta, width: 2.5),
                ),
              ),
              child: const Icon(
                Icons.category_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Temas das frases',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: FraseColors.tinta,
                ),
              ),
            ),
            TextButton(
              onPressed: todas
                  ? null
                  : () => setState(
                      () => _categorias
                        ..clear()
                        ..addAll(_todasCategorias),
                    ),
              child: const Text(
                'Ligar tudo',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (var i = 0; i < _todasCategorias.length; i++)
              _FraseChip(
                label:
                    '${_categorias.contains(_todasCategorias[i]) ? '✓ ' : ''}'
                    '${_todasCategorias[i]}',
                selected: _categorias.contains(_todasCategorias[i]),
                color: FraseColors.acento(i),
                onTap: () {
                  final categoria = _todasCategorias[i];
                  setState(() {
                    if (_categorias.contains(categoria)) {
                      // Pelo menos um tema precisa ficar ligado.
                      if (_categorias.length > 1) {
                        _categorias.remove(categoria);
                      }
                    } else {
                      _categorias.add(categoria);
                    }
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          todas
              ? 'Todos os temas entram no sorteio.'
              : '${_categorias.length} de ${_todasCategorias.length} temas ligados.',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: FraseColors.suave,
          ),
        ),
        const SizedBox(height: 20),
        _toggleRow(
          label: 'Robô da Mansão',
          descricao:
              'Frase sem resposta a tempo entra com a resposta do '
              'robô — e ele pode até vencer a noite!',
          icon: Icons.smart_toy_rounded,
          color: FraseColors.tinta,
          value: _roboAtivo,
          onChanged: (v) => _roboAtivo = v,
        ),
        const SizedBox(height: 18),
        _toggleRow(
          label: 'Rodada final em dobro',
          descricao:
              'O último quadro vale o dobro dos pontos, para a virada '
              'ser possível até o fim.',
          icon: Icons.bolt_rounded,
          color: FraseColors.laranja,
          value: _rodadaFinalDobro,
          onChanged: (v) => _rodadaFinalDobro = v,
        ),
        const SizedBox(height: 22),
        _configRow(
          'Pontos por voto',
          Icons.how_to_vote_rounded,
          const [50, 100, 150],
          _pontosPorVoto,
          (v) => _pontosPorVoto = v,
          ' pts',
          FraseColors.rosa,
        ),
        const SizedBox(height: 20),
        _configRow(
          'Bônus de vitória no confronto',
          Icons.star_rounded,
          const [0, 25, 50, 100],
          _bonusMaisVotada,
          (v) => _bonusMaisVotada = v,
          '',
          FraseColors.turquesa,
          optionLabel: (v) => v == 0 ? 'Sem bônus' : '+$v pts',
        ),
      ],
    );
  }

  Widget _etapaResumo() {
    final todas = _categorias.length == _todasCategorias.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'PRONTO PARA JOGAR?',
          style: _posterTitle(19, color: FraseColors.tinta),
        ),
        const SizedBox(height: 6),
        Text(
          _modoDeJogo == ModoDeJogo.solo
              ? 'Confira a partida da noite. Depois é só chamar a '
                    'turma de bots e começar.'
              : 'Confira a partida da noite. Depois é só mostrar os QR '
                    'codes e a turma entra pelo próprio celular.',
          style: const TextStyle(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: FraseColors.suave,
          ),
        ),
        const SizedBox(height: 14),
        _resumoRow(
          _modo.icon,
          'Modo',
          '${_modo.label} · ${_modo.climaLabel}',
          _modo.color,
        ),
        _resumoRow(
          Icons.repeat_rounded,
          'Rodadas',
          '$_rounds · cerca de $_estimatedMinutes min',
          FraseColors.rosa,
        ),
        _resumoRow(
          Icons.edit_rounded,
          'Escrever / votar',
          '${_writeSeconds}s / ${_voteSeconds}s',
          FraseColors.turquesa,
        ),
        _resumoRow(
          Icons.category_rounded,
          'Temas',
          todas
              ? 'Todos (${_todasCategorias.length})'
              : '${_categorias.length} de ${_todasCategorias.length}',
          FraseColors.azul,
        ),
        _resumoRow(
          Icons.smart_toy_rounded,
          'Robô da Mansão',
          _roboAtivo ? 'Ligado' : 'Desligado',
          FraseColors.tinta,
        ),
        _resumoRow(
          Icons.bolt_rounded,
          'Rodada final',
          _rodadaFinalDobro ? 'Vale o dobro' : 'Pontos normais',
          FraseColors.laranja,
        ),
        _resumoRow(
          Icons.star_rounded,
          'Pontuação',
          '$_pontosPorVoto pts por voto'
              '${_bonusMaisVotada > 0 ? ' · bônus de vitória +$_bonusMaisVotada' : ' · sem bônus'}',
          FraseColors.verde,
        ),
        const SizedBox(height: 18),
        if (_modoDeJogo == ModoDeJogo.solo)
          _FraseButton(
            label: 'Jogar sozinho (simulado)',
            icon: Icons.smart_toy_rounded,
            color: FraseColors.azul,
            onPressed: () => _abrir(const SoloFraseSetupScreen()),
          )
        else
          _FraseButton(
            label: 'Criar sala e mostrar QR codes',
            icon: Icons.qr_code_2_rounded,
            onPressed: _criarSala,
          ),
        const SizedBox(height: 6),
        Center(
          child: TrocarModoButton(
            onPressed: _trocarModoDeJogo,
            cor: FraseColors.rosa,
          ),
        ),
      ],
    );
  }

  /// Dica curta da etapa atual da configuração.
  String get _dicaDaEtapa => switch (_etapa) {
    0 => 'Primeiro, o modo da noite: ele acerta o clima e o ritmo.',
    1 =>
      'Agora o ritmo: rodadas e relógios. Depois vêm os temas e '
          'as regras da casa.',
    2 =>
      _modoDeJogo == ModoDeJogo.solo
          ? 'Temas, robô, final em dobro e pontos — tudo com padrão '
                'bom. Depois é só conferir o resumo e chamar os bots.'
          : 'Temas, robô, final em dobro e pontos — tudo com padrão '
                'bom. Depois é só conferir o resumo e criar a sala.',
    _ =>
      _modoDeJogo == ModoDeJogo.solo
          ? 'Última conferida: chame a turma de bots e a partida '
                'começa!'
          : 'Última conferida: crie a sala, mostre os QR codes e a '
                'partida começa!',
  };

  @override
  Widget build(BuildContext context) {
    if (_modoDeJogo == null) {
      return EscolhaModoDeJogo(
        nomeJogo: 'REMATE',
        subtituloJogo: 'complete a frase',
        capa: completeFraseGuide.capa,
        fundo: FraseColors.fundo,
        fundoClaro: FraseColors.fundoClaro,
        destaque: FraseColors.amarelo,
        destaqueSecundario: FraseColors.rosa,
        papel: FraseColors.papel,
        tinta: FraseColors.tinta,
        onEscolher: _escolherModoDeJogo,
        onComoJogar: _abrirGuia,
        selecionado: _modoDeJogo ?? _ultimoModoDeJogo,
      );
    }
    return Scaffold(
      body: _FraseBackground(
        accent: _modo.color,
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 12, 6),
                child: Row(
                  children: [
                    const Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _Sticker(
                          'CADA UM NO SEU CELULAR',
                          color: FraseColors.turquesa,
                          icon: Icons.people_rounded,
                        ),
                      ),
                    ),
                    const _SomNoMural(tamanho: 36),
                    IconButton(
                      tooltip: 'Como jogar',
                      icon: const Icon(
                        Icons.menu_book_rounded,
                        color: FraseColors.tinta,
                      ),
                      onPressed: _abrirGuia,
                    ),
                    IconButton(
                      tooltip: 'Fechar',
                      icon: const Icon(
                        Icons.close_rounded,
                        color: FraseColors.tinta,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_etapa == 0) ...[
                      TurmoraEntrance(child: const _CapaRemate()),
                      const SizedBox(height: 22),
                      Transform.rotate(
                        angle: -0.015,
                        child: _TituloCartaz(
                          'REMATE',
                          size: 56,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Transform.rotate(
                          angle: -0.01,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: FraseColors.rosa,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: FraseColors.tinta,
                                width: 2.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: FraseColors.tinta,
                                  offset: Offset(3, 3),
                                ),
                              ],
                            ),
                            child: const Text(
                              'complete a frase',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.6,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Você recebe duas frases secretas. Outra pessoa '
                        'recebeu a mesma frase — e na votação é um contra um!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: FraseColors.tinta.withValues(alpha: 0.88),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _howStep(
                            0,
                            Icons.campaign_rounded,
                            '1 · Duas frases',
                            'Secretas: outra pessoa recebeu a mesma que você.',
                          ),
                          const SizedBox(width: 12),
                          _howStep(
                            1,
                            Icons.edit_rounded,
                            '2 · Escreva',
                            'Um final engraçado para cada frase, contra o relógio.',
                          ),
                          const SizedBox(width: 12),
                          _howStep(
                            2,
                            Icons.how_to_vote_rounded,
                            '3 · Um contra um',
                            'Duas respostas se enfrentam: pontos por voto e bônus de vitória!',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: _abrirFrasesCriadas,
                        icon: const Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 18,
                          color: FraseColors.rosa,
                        ),
                        label: const Text(
                          'Frases criadas pela turma',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: FraseColors.rosa,
                          ),
                        ),
                      ),
                      Text(
                        _modoDeJogo == ModoDeJogo.solo
                            ? 'Você escolheu jogar sozinho: configure a '
                                  'partida e a turma de bots entra com você.'
                            : 'Você é o anfitrião: configure a partida e '
                                  'depois mostre os QR codes para a turma.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: FraseColors.tinta.withValues(alpha: 0.75),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    Text(
                      _dicaDaEtapa,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                        color: FraseColors.tinta.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TurmoraEntrance(
                      child: _PosterCard(
                        accent: _modo.color,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'MONTE A PARTIDA',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2,
                                      color: FraseColors.tinta,
                                    ),
                                  ),
                                ),
                                _Sticker(
                                  'ETAPA ${_etapa + 1} DE ${_etapas.length}',
                                  color: _modo.color,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _etapaIndicator(),
                            const SizedBox(height: 20),
                            TurmoraAnimatedSwap(
                              child: KeyedSubtree(
                                key: ValueKey('setup-etapa-$_etapa'),
                                child: switch (_etapa) {
                                  0 => _etapaModo(),
                                  1 => _etapaRitmo(),
                                  2 => _etapaRegras(),
                                  _ => _etapaResumo(),
                                },
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: _FraseButton(
                                    label: 'Voltar',
                                    icon: Icons.arrow_back_rounded,
                                    color: FraseColors.azul,
                                    onPressed: _etapa == 0
                                        ? _trocarModoDeJogo
                                        : () => _irParaEtapa(_etapa - 1),
                                  ),
                                ),
                                if (_etapa < _etapas.length - 1)
                                  const SizedBox(width: 12),
                                if (_etapa < _etapas.length - 1)
                                  Expanded(
                                    flex: 3,
                                    child: _FraseButton(
                                      label:
                                          'Continuar: ${_etapas[_etapa + 1]}',
                                      icon: Icons.arrow_forward_rounded,
                                      onPressed: () => _irParaEtapa(_etapa + 1),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _modoDeJogo == ModoDeJogo.solo
                          ? 'Sem sala nem QR code: é você contra a turma '
                                'de bots, neste celular mesmo.'
                          : 'Todos na mesma rede Wi-Fi. O anfitrião mostra '
                                'os QR codes e a turma entra pelo próprio '
                                'celular.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: FraseColors.tinta.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Folha simples com as frases criadas pela turma guardadas neste
/// aparelho: listar e apagar, sem poluir a tela de configuração.
class _FrasesCriadasSheet extends StatefulWidget {
  const _FrasesCriadasSheet();

  @override
  State<_FrasesCriadasSheet> createState() => _FrasesCriadasSheetState();
}

class _FrasesCriadasSheetState extends State<_FrasesCriadasSheet> {
  List<FraseCriadaLocal>? _frases;

  @override
  void initState() {
    super.initState();
    carregarFrasesCriadasDaTurma().then((frases) {
      if (mounted) setState(() => _frases = frases);
    });
  }

  Future<void> _apagar(FraseCriadaLocal frase) async {
    await apagarFraseCriadaDaTurma(frase);
    if (!mounted) return;
    setState(() => _frases = [...?_frases]..remove(frase));
  }

  @override
  Widget build(BuildContext context) {
    final frases = _frases;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Frases criadas pela turma',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: FraseColors.tinta,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Guardadas neste aparelho: elas podem entrar no sorteio '
              'das próximas partidas.',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: FraseColors.suave,
              ),
            ),
            const SizedBox(height: 16),
            if (frases == null)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: CircularProgressIndicator(color: FraseColors.rosa),
                ),
              )
            else if (frases.isEmpty)
              Text(
                'Nenhuma frase guardada ainda. Crie uma no começo da '
                'partida e ela fica salva aqui.',
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: FraseColors.tinta.withValues(alpha: 0.85),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: frases.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final frase = frases[i];
                    return Container(
                      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          FraseColors.turquesa,
                          FraseColors.papel,
                          0.82,
                        ),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: FraseColors.tinta, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: FraseColors.turquesa,
                            offset: Offset(3, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              frase.texto,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.35,
                                fontWeight: FontWeight.w700,
                                color: FraseColors.tinta,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Apagar frase',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: FraseColors.rosa,
                            ),
                            onPressed: () => _apagar(frase),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Visão do jogo (anfitrião e convidados, a partir da visão recebida)
// ---------------------------------------------------------------------------

List<Map<String, Object?>> _mapList(Object? value) =>
    (value as List? ?? const [])
        .whereType<Map>()
        .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
        .toList();

/// Leitura defensiva da visão: o anfitrião pode mandar números como
/// `int` ou `num`, e a tela nunca quebra por causa disso.
int _intOf(Object? value, [int fallback = 0]) =>
    value is num ? value.round() : fallback;

String _strOf(Object? value, [String fallback = '']) =>
    value is String && value.trim().isNotEmpty ? value.trim() : fallback;

Map<String, Object?> _mapOf(Object? value) =>
    value is Map ? value.map((k, v) => MapEntry(k.toString(), v)) : const {};

/// Um quadro do programa: o desafio da rodada, já resolvido para a tela.
///
/// A frente de motor expõe o desafio na visão (mapa `desafio`/`quadro` ou
/// campos soltos); a leitura aqui é tolerante a nomes equivalentes para a
/// tela renderizar qualquer formato sem conhecer a lista de desafios:
/// nome, regra em uma frase, prompt, categoria/clima, ícone, cor, tempo
/// e limite de caracteres. Sem desafio na visão, vale o quadro padrão de
/// completar a frase — com nome e cor próprios por rodada, e quadro
/// final especial na última.
class _Quadro {
  const _Quadro({
    required this.nome,
    required this.regra,
    required this.prompt,
    required this.categoria,
    required this.icon,
    required this.color,
    required this.limiteCaracteres,
    required this.perguntaVoto,
    required this.isFinal,
    required this.multiplicador,
    required this.itens,
    required this.formato,
  });

  final String nome;
  final String regra;
  final String prompt;
  final String categoria;
  final IconData icon;
  final Color color;
  final int limiteCaracteres;
  final String perguntaVoto;
  final bool isFinal;
  final int multiplicador;

  /// Itens pedidos por frase nesta rodada: 1 (normal) ou 3 (tripla).
  final int itens;
  final String formato;

  bool get tripla => itens >= 3;

  static String? _str(Map<String, Object?> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static int? _int(Map<String, Object?> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is int && value > 0) return value;
      if (value is num && value > 0) return value.round();
    }
    return null;
  }

  static Color? _color(Object? value) {
    if (value is int) return Color(value);
    if (value is String) {
      final hex = value.replaceAll('#', '').trim();
      final parsed = int.tryParse(hex, radix: 16);
      if (parsed != null) {
        return Color(hex.length <= 6 ? 0xFF000000 | parsed : parsed);
      }
    }
    return null;
  }

  static IconData _icon(String? raw, int rodada) {
    final key = (raw ?? '').toLowerCase();
    bool has(List<String> parts) => parts.any(key.contains);
    if (has(['fogo', 'flame', 'polemic', 'polêmic', 'quente'])) {
      return Icons.local_fire_department_rounded;
    }
    if (has(['relampago', 'relâmpago', 'rapido', 'rápido', 'bolt', 'tempo'])) {
      return Icons.bolt_rounded;
    }
    if (has(['coracao', 'coração', 'heart', 'amor', 'romance'])) {
      return Icons.favorite_rounded;
    }
    if (has(['estrela', 'star', 'fama', 'celebridade'])) {
      return Icons.star_rounded;
    }
    if (has(['mascara', 'máscara', 'teatro', 'personagem', 'drama'])) {
      return Icons.theater_comedy_rounded;
    }
    if (has(['musica', 'música', 'music', 'canta'])) {
      return Icons.music_note_rounded;
    }
    if (has(['comida', 'food', 'chef', 'cozinha'])) {
      return Icons.restaurant_rounded;
    }
    if (has(['bicho', 'animal', 'pet'])) return Icons.pets_rounded;
    if (has(['familia', 'família', 'casa', 'home'])) {
      return Icons.home_rounded;
    }
    if (has(['trabalho', 'escola', 'work'])) return Icons.work_rounded;
    if (has(['futuro', 'robo', 'robô', 'tech', 'tecnologia'])) {
      return Icons.smart_toy_rounded;
    }
    if (has(['viagem', 'mundo', 'trip'])) return Icons.flight_rounded;
    if (has(['opiniao', 'opinião', 'debate', 'discuss'])) {
      return Icons.forum_rounded;
    }
    if (has(['troca', 'swap', 'inverte', 'contrario', 'contrário'])) {
      return Icons.swap_horiz_rounded;
    }
    if (has(['curta', 'curto', 'poucas', 'mini'])) {
      return Icons.short_text_rounded;
    }
    const rotation = [
      Icons.live_tv_rounded,
      Icons.auto_awesome_rounded,
      Icons.celebration_rounded,
      Icons.emoji_emotions_rounded,
      Icons.lightbulb_rounded,
      Icons.campaign_rounded,
    ];
    return rotation[(rodada - 1).clamp(0, 99) % rotation.length];
  }

  /// Resolve o quadro da rodada a partir da visão recebida.
  factory _Quadro.fromView(Map<String, Object?> view) {
    final rodada = _intOf(view['rodada'], 1);
    final total = _intOf(view['totalRodadas'], 5);
    final isFinal = view['rodadaFinal'] == true;
    final multiplicador = _intOf(view['multiplicadorPontos'], 1);
    Map<String, Object?> desafio = const {};
    for (final key in ['desafio', 'quadro', 'desafioAtual', 'quadroAtual']) {
      final value = view[key];
      if (value is Map) {
        desafio = value.map((k, v) => MapEntry(k.toString(), v));
        break;
      }
    }
    String? pick(List<String> keys) => _str(desafio, keys) ?? _str(view, keys);
    final regras = view['regras'] is Map
        ? (view['regras'] as Map).map((k, v) => MapEntry(k.toString(), v))
        : const <String, Object?>{};
    final nome =
        pick([
          'nome',
          'titulo',
          'name',
          'desafioNome',
          'nomeDoQuadro',
          'quadroNome',
          'tituloDoQuadro',
          'nomeDesafio',
        ]) ??
        (isFinal
            ? 'Quadro final'
            : rodada == 1
            ? 'Quadro de abertura'
            : 'Quadro $rodada');
    final regra =
        pick([
          'regraDesafio',
          'regra',
          'instrucao',
          'instrucoes',
          'descricao',
          'comoJogar',
          'regraDoDesafio',
          'regraDoQuadro',
        ]) ??
        (isFinal
            ? 'As últimas frases da noite: complete com tudo, porque vale o dobro!'
            : 'Você recebe duas frases secretas. Complete cada uma com '
                  'o final mais engraçado que conseguir.');
    final prompt =
        pick(['prompt', 'frase', 'texto', 'enunciado', 'fraseIncompleta']) ??
        '';
    final categoria =
        pick(['categoria', 'clima', 'tema', 'categoriaClima']) ?? '';
    final limite =
        _int(desafio, [
          'limiteCaracteres',
          'maxCaracteres',
          'maxCaracteresResposta',
          'limite',
          'caracteres',
        ]) ??
        _int(view, ['limiteCaracteres', 'maxCaracteresResposta']) ??
        _int(regras, ['maxCaracteresResposta']) ??
        CompleteFraseGame.maxAnswerLength;
    final cor = _color(
      desafio['cor'] ?? desafio['color'] ?? view['corDoQuadro'],
    );
    return _Quadro(
      nome: nome,
      regra: regra,
      prompt: prompt,
      categoria: categoria,
      icon: isFinal
          ? Icons.emoji_events_rounded
          : _icon(
              pick(['icone', 'icon', 'emoji', 'tipo', 'formato', 'id']),
              rodada,
            ),
      color: isFinal
          ? FraseColors.amarelo
          : cor ?? FraseColors.acento(rodada + total),
      limiteCaracteres: limite,
      perguntaVoto:
          pick(['perguntaVoto', 'perguntaVotacao', 'pergunta']) ??
          'Qual resposta vence este confronto?',
      isFinal: isFinal,
      multiplicador: multiplicador,
      itens: () {
        final direto = _int(desafio, ['itens']) ?? _int(view, ['itens']);
        if (direto != null) return direto >= 3 ? 3 : 1;
        final meus = _mapList(view['meusDesafios']);
        if (meus.isNotEmpty) {
          return _int(meus.first, ['itens']) != null &&
                  _int(meus.first, ['itens'])! >= 3
              ? 3
              : 1;
        }
        final formato = (pick(['formato', 'tipo']) ?? '').toLowerCase();
        return formato.contains('tripla') ? 3 : 1;
      }(),
      formato: pick(['formato', 'tipo']) ?? '',
    );
  }
}

/// A única tela de explicação da rodada: nome do quadro, regra em uma
/// frase e pontuação. NÃO sai sozinha: fica até o jogador tocar em
/// "Entendi, vamos lá", com o relógio pausado (feedback do Cainã).
class _QuadroAnnouncement extends StatelessWidget {
  const _QuadroAnnouncement({
    required this.quadro,
    required this.rodada,
    required this.totalRodadas,
    required this.pontosPorVoto,
    required this.bonusMaisVotada,
    required this.onDone,
  });

  final _Quadro quadro;
  final int rodada;
  final int totalRodadas;
  final int pontosPorVoto;
  final int bonusMaisVotada;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final quadro = this.quadro;
    return Semantics(
      label:
          'Quadro $rodada de $totalRodadas: '
          '${quadro.nome}. ${quadro.regra}',
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: _FraseBackground(
              accent: quadro.color,
              light: quadro.isFinal
                  ? _StageLight.celebracao
                  : _StageLight.suspense,
              child: const SizedBox.expand(),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(26, 36, 26, 36),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.sizeOf(context).height * 0.82,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      quadro.isFinal
                          ? 'Rodada final · vale ${quadro.multiplicador}x'
                          : 'Rodada $rodada de $totalRodadas',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: FraseColors.tinta.withValues(alpha: 0.68),
                      ),
                    ),
                    const SizedBox(height: 18),
                    TurmoraEntrance(
                      child: Container(
                        width: 72,
                        height: 72,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: quadro.color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: FraseColors.tinta,
                            width: 3,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: FraseColors.tinta,
                              offset: Offset(4, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          quadro.icon,
                          size: 36,
                          color: _fgSobre(quadro.color),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _TituloCartaz(
                      quadro.nome.toUpperCase(),
                      size: 34,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    _PosterCard(
                      accent: quadro.color,
                      rotation: -0.01,
                      child: Text(
                        quadro.regra,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                          color: FraseColors.tinta,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      quadro.tripla
                          ? 'Rodada tripla! Você recebe duas frases e '
                                'cada uma pede 3 itens. Outra pessoa '
                                'recebeu a mesma frase que você, mas '
                                'ninguém sabe quem. Depois, os trios se '
                                'enfrentam um contra um.'
                          : rodada == 1
                          ? 'Você recebe duas frases e pode trocar entre '
                                'elas quando quiser. Outra pessoa recebeu '
                                'a mesma frase que você, mas ninguém sabe '
                                'quem. Na votação, as duas respostas se '
                                'enfrentam um contra um: $pontosPorVoto '
                                'pontos por voto'
                                '${bonusMaisVotada > 0 ? ' e bônus de $bonusMaisVotada para quem vencer' : ''}. '
                                'Travou? Use a resposta pronta (vale metade).'
                          : 'Duas frases secretas para você, como '
                                'sempre. Depois: confrontos um contra um, '
                                'um de cada vez, com $pontosPorVoto pontos '
                                'por voto.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                        color: FraseColors.tinta.withValues(alpha: 0.85),
                      ),
                    ),
                    if (quadro.categoria.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Center(
                        child: _Sticker(
                          quadro.categoria.toUpperCase(),
                          color: quadro.color,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    _FraseButton(
                      label: 'Entendi, vamos lá',
                      icon: Icons.play_arrow_rounded,
                      color: quadro.color,
                      onPressed: onDone,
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
}

/// Transição de tela inteira entre confrontos: anuncia só
/// "Confronto N" e espera o toque de cada jogador no seu aparelho,
/// com o relógio pausado pela cena — assim ninguém perde que o
/// confronto mudou (feedback do Cainã na 3.3.0).
class _ConfrontoTransition extends StatelessWidget {
  const _ConfrontoTransition({
    required this.numero,
    required this.total,
    required this.onDone,
  });

  final int numero;
  final int total;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Confronto $numero. Toque para continuar.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
          onDone();
        },
        child: _FraseBackground(
          accent: FraseColors.turquesa,
          light: _StageLight.suspense,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TurmoraEntrance(
                      child: _TituloCartaz(
                        'Confronto $numero',
                        size: 48,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (total > 0) ...[
                      const SizedBox(height: 10),
                      Text(
                        '$numero de $total',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: FraseColors.tinta.withValues(alpha: 0.62),
                        ),
                      ),
                    ],
                    const SizedBox(height: 30),
                    Transform.rotate(
                      angle: -0.02,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: FraseColors.papel,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: FraseColors.tinta,
                            width: 2.5,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: FraseColors.rosa,
                              offset: Offset(4, 4),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Toque para continuar',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: FraseColors.tinta,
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
      ),
    );
  }
}

/// Tela do Complete a frase durante a partida. Renderiza só a visão que o
/// anfitrião enviou para este jogador e devolve ações pelo [onAction].
class CompleteFraseView extends StatefulWidget {
  const CompleteFraseView({
    super.key,
    required this.view,
    required this.onAction,
    required this.isHost,
    this.topInset = 16,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;
  final bool isHost;

  /// Respiro no topo do conteúdo. A partida ocupa a tela inteira; no
  /// solo, quem chama sobrepõe o botão de sair e pede um respiro maior
  /// para ele não cobrir o cronômetro.
  final double topInset;

  @override
  State<CompleteFraseView> createState() => _CompleteFraseViewState();
}

class _CompleteFraseViewState extends State<CompleteFraseView> {
  /// Ranking/missões/moedas do fim da partida: registra uma vez
  /// no pódio (solo e sala) e rearma na revanche (integração 4.4.0).
  final _registradorFim = RegistradorFimDePartida();

  /// Um campo por item de cada frase minha (1 na rodada normal, 3 na
  /// tripla), guardados por partida/rodada/desafio para a digitação
  /// sobreviver às atualizações da visão (o relógio redesenha a tela).
  final Map<String, List<TextEditingController>> _controllers = {};

  /// Campos que o jogador já mexeu: a visão não sobrescreve a
  /// digitação dele ao ecoar a resposta enviada.
  final Set<String> _touched = {};

  /// Frases que eu já enviei nesta rodada (otimista, até a visão
  /// confirmar com `respondido`), para o indicador não piscar.
  final Set<String> _sentLocally = {};

  /// Rodadas cuja tela de explicação já foi mostrada (uma por rodada).
  final Set<int> _shownQuadros = {};
  bool _quadroOverlay = false;
  int _lastRound = -1;
  int _lastPartida = -1;

  /// Confrontos cuja tela de transição ("Confronto N") já foi mostrada
  /// nesta partida/rodada: uma vez por confronto, só sai no toque e
  /// não reaparece para o mesmo confronto quando a visão atualiza.
  final Set<String> _shownConfrontos = {};
  bool _confrontoOverlay = false;
  int _confrontoOverlayNumero = 1;
  int _confrontoOverlayTotal = 0;

  /// Criação de frase (fase `criacao`, antes da rodada 1): campo,
  /// quadro escolhido e decisão otimista local até a visão confirmar.
  final TextEditingController _criacaoController = TextEditingController();
  String? _criacaoQuadroId;
  String? _criacaoErro;
  bool _criacaoEditando = false;

  /// Decisão local aguardando confirmação da visão (`jaDecidi`):
  /// `true` = enviei frase, `false` = pulei, `null` = nada pendente.
  bool? _criacaoPendente;
  String _criacaoFraseLocal = '';
  DateTime? _criacaoPendenteDesde;

  /// Frase em foco na escrita (0 ou 1); `null` = automático (primeira
  /// pendente, ou tela de espera quando as duas foram respondidas).
  int? _writingFocus;

  /// Cena explicativa já avisada ao jogo (`cena_aberta`), para o
  /// relógio da fase ficar pausado enquanto ela estiver na tela.
  /// Guardar a chave faz cada cena nova avisar de novo, mesmo se a
  /// anterior foi encerrada por um avanço forçado do anfitrião.
  String? _reportedSceneKey;
  bool _sceneSyncScheduled = false;

  /// Último momento sonoro pedido por esta tela: a visão chega a
  /// cada segundo (cronômetro) e a trilha só troca quando o momento
  /// muda de verdade, nunca a cada rebuild.
  MomentoSonoro? _ultimoMomento;

  /// Orientação já pedida ao sistema (`true` deitado, `false` em
  /// pé): só chama `setPreferredOrientations` quando o grupo muda.
  bool? _deitadaAplicada;

  /// Confirmação local otimista da etapa sem tempo atual (chave da
  /// etapa), até a visão confirmar em `confirmados`/`euConfirmei`.
  String? _confirmadoLocal;

  void _sincronizarOrientacao() {
    final deitada = completeFraseFaseDeitada(_fase);
    if (_deitadaAplicada == deitada) return;
    _deitadaAplicada = deitada;
    partyAplicarOrientacao(deitada);
  }

  Map<String, Object?> get view => widget.view;

  /// Regras/configuração que a visão expõe (tolerante a ausência: sem
  /// regras na visão valem os padrões clássicos do programa).
  Map<String, Object?> get _regras {
    for (final key in ['regras', 'config', 'configuracao']) {
      final value = view[key];
      if (value is Map) {
        return value.map((k, v) => MapEntry(k.toString(), v));
      }
    }
    return const {};
  }

  int get _pontosPorVoto =>
      (view['pontosPorVoto'] as num? ?? _regras['pontosPorVoto'] as num?)
          ?.round() ??
      100;

  int get _bonusMaisVotada =>
      (view['bonusMaisVotada'] as num? ?? _regras['bonusMaisVotada'] as num?)
          ?.round() ??
      50;

  bool get _roboAtivo => (view['roboAtivo'] ?? _regras['roboAtivo']) != false;

  bool get _rodadaFinalDobro =>
      (view['rodadaFinalDobro'] ?? _regras['rodadaFinalDobro']) != false;

  String get _fase => _strOf(view['fase'], 'aguardando');
  int get _rodada => _intOf(view['rodada'], 1);
  int get _totalRodadas => _intOf(view['totalRodadas'], 5);
  int get _partida => _intOf(view['partida']);
  _Quadro get _quadro => _Quadro.fromView(view);

  /// As minhas duas frases secretas desta rodada (contrato da frente B).
  List<Map<String, Object?>> get _meusDesafios =>
      _mapList(view['meusDesafios']);

  Map<String, Object?> get _confronto => _mapOf(view['confrontoAtual']);
  List<Map<String, Object?>> get _jogadores => _mapList(view['jogadores']);
  int get _totalJogadores => _intOf(view['totalJogadores'], _jogadores.length);

  String _desafioKey(Map<String, Object?> desafio) =>
      '$_partida-$_rodada-${desafio['id']}';

  /// Contrato da fase de criação: `view['criacao']` com `quadros`
  /// ([{id, nome, regra}]), `jaDecidi`, `minhaFrase` e `prontos`/`total`.
  Map<String, Object?> get _criacao => _mapOf(view['criacao']);

  bool get _criacaoJaDecidi =>
      _criacao['jaDecidi'] == true || _criacaoPendente != null;

  bool _respondido(Map<String, Object?> desafio) =>
      desafio['respondido'] == true ||
      _sentLocally.contains(_desafioKey(desafio));

  // --- Confirmação de todos (tempo só na hora de responder) ---
  //
  // Revelação e placar avançam só quando todo mundo conectado
  // confirmar (regra do Cainã, 2026-12-17; na votação, o próprio
  // voto é a confirmação e não há relógio). Contrato do motor:
  // `confirmados` (ids), `euConfirmei`, `jaConfirmou` por jogador e
  // o mapa `confirmacao`; o botão manda a ação `confirmar`. A
  // leitura continua tolerante a nomes alternativos.

  /// Chave da etapa que espera confirmação.
  String get _chaveConfirmacao {
    if (_fase != 'votacao') return '$_partida-$_fase-$_rodada';
    final confronto = _confronto;
    final total = _intOf(confronto['total'], _intOf(view['confrontosTotal']));
    return '$_partida-votacao-$_rodada-'
        '${_confrontoNumero(confronto, total)}-'
        '${_strOf(confronto['etapa'], 'votacao')}-'
        '${confronto['pontosRevelados'] == true}';
  }

  /// Ids de quem já confirmou nesta etapa.
  Set<String> get _confirmadosIds {
    final ids = <String>{};
    for (final fonte in [view, _confronto, _mapOf(view['confirmacao'])]) {
      for (final chave in [
        'confirmados',
        'confirmacoes',
        'quemConfirmou',
        'jaConfirmaram',
      ]) {
        final bruto = fonte[chave];
        if (bruto is List) {
          for (final item in bruto) {
            if (item is Map) {
              final id = _strOf(item['jogadorId'], _strOf(item['id']));
              if (id.isNotEmpty) ids.add(id);
            } else if (item != null) {
              ids.add(item.toString());
            }
          }
        }
      }
    }
    for (final jogador in _jogadores) {
      final id = _strOf(jogador['id']);
      if (id.isEmpty) continue;
      if (jogador['jaConfirmou'] == true ||
          jogador['confirmou'] == true ||
          jogador['jaAvancou'] == true) {
        ids.add(id);
      }
    }
    return ids;
  }

  bool get _euConfirmei =>
      view['euConfirmei'] == true ||
      view['jaConfirmei'] == true ||
      _confronto['euConfirmei'] == true ||
      _mapOf(view['confirmacao'])['euConfirmei'] == true ||
      _confirmadoLocal == _chaveConfirmacao ||
      _jogadores.any(
        (j) => j['souEu'] == true && _confirmadosIds.contains(_strOf(j['id'])),
      );

  void _confirmar() {
    HapticFeedback.selectionClick();
    setState(() => _confirmadoLocal = _chaveConfirmacao);
    widget.onAction({'kind': 'confirmar'});
  }

  /// Avatares pequenos de todo mundo embaixo: quem já confirmou
  /// acende com um check, quem falta fica apagado — sem ocupar a
  /// tela nem empurrar o conteúdo.
  Widget _avataresConfirmacao({
    bool compacto = false,
    Set<String>? ids,
    String feito = 'já confirmou',
    String falta = 'ainda não confirmou',
  }) {
    final confirmados = ids ?? _confirmadosIds;
    // Deitado com a turma cheia, avatar menor para caber numa
    // linha só embaixo, sem empurrar os cards.
    final tamanho = compacto ? (_jogadores.length > 8 ? 18.0 : 21.0) : 30.0;
    return Wrap(
      alignment: compacto ? WrapAlignment.start : WrapAlignment.center,
      spacing: compacto ? 3 : 6,
      runSpacing: compacto ? 3 : 6,
      children: [
        for (final jogador in _jogadores)
          Builder(
            builder: (context) {
              final confirmou =
                  confirmados.contains(_strOf(jogador['id'])) ||
                  (ids == null && jogador['souEu'] == true && _euConfirmei);
              return Semantics(
                label:
                    '${_strOf(jogador['nome'], '?')} '
                    '${confirmou ? feito : falta}',
                child: Opacity(
                  opacity: confirmou ? 1 : 0.35,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Semântica própria do badge fora: quem
                      // anuncia é o rótulo de confirmação acima.
                      ExcludeSemantics(
                        child: _PlayerBadge.fromMap(jogador, size: tamanho),
                      ),
                      if (confirmou)
                        Positioned(
                          right: -3,
                          bottom: -3,
                          child: Container(
                            width: compacto ? 12 : 15,
                            height: compacto ? 12 : 15,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: FraseColors.verde,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: FraseColors.tinta,
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: compacto ? 8 : 10,
                              color: FraseColors.tinta,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  /// Barra de confirmação da etapa sem tempo: avatares de quem já
  /// confirmou + botão claro de confirmar/passar. Deitado, tudo
  /// menor numa linha só embaixo, com o recado da cena por cima dos
  /// avatares quando houver.
  Widget _barraConfirmacao(
    String label, {
    bool compacto = false,
    String recado = '',
  }) {
    final jogadores = _jogadores.where((j) => j['conectado'] != false).toList();
    final total = jogadores.isNotEmpty ? jogadores.length : _totalJogadores;
    final confirmados = _confirmadosIds;
    var quantos = jogadores
        .where(
          (j) =>
              confirmados.contains(_strOf(j['id'])) ||
              (j['souEu'] == true && _euConfirmei),
        )
        .length;
    if (jogadores.isEmpty) {
      quantos = _intOf(
        view['quantosConfirmaram'],
        _euConfirmei ? 1 : 0,
      ).clamp(0, total);
    }
    final texto = total > 0
        ? (compacto
              ? '$quantos/$total confirmaram'
              : '$quantos de $total confirmaram')
        : 'Aguardando a turma confirmar';
    final botao = _FraseButton(
      label: _euConfirmei
          ? (compacto ? 'Confirmado' : 'Confirmado · aguardando')
          : label,
      icon: _euConfirmei ? Icons.check_circle_rounded : Icons.check_rounded,
      color: FraseColors.verde,
      compacto: compacto,
      onPressed: _euConfirmei ? null : _confirmar,
    );
    if (compacto) {
      return Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (recado.isNotEmpty)
                  Text(
                    recado,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: FraseColors.rosa,
                    ),
                  ),
                Row(
                  children: [
                    Flexible(child: _avataresConfirmacao(compacto: true)),
                    const SizedBox(width: 8),
                    Text(
                      texto,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: FraseColors.tinta.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          botao,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_jogadores.isNotEmpty) _avataresConfirmacao(),
        const SizedBox(height: 7),
        Text(
          '$texto · avança quando todos confirmarem, sem pressa',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: FraseColors.tinta.withValues(alpha: 0.82),
          ),
        ),
        const SizedBox(height: 12),
        botao,
      ],
    );
  }

  /// Votação aberta: sem relógio, avança quando todos votarem.
  /// Depois do meu voto (ou sendo autor), mostro quem já votou em
  /// avatares pequenos, sem botão extra de confirmar.
  Widget _progressoVotos({bool compacto = false, String recado = ''}) {
    final votaramIds = {
      for (final jogador in _jogadores)
        if (jogador['jaVotou'] == true) _strOf(jogador['id']),
    };
    final avatares = _avataresConfirmacao(
      compacto: compacto,
      ids: votaramIds,
      feito: 'já votou',
      falta: 'ainda não votou',
    );
    if (compacto) {
      return Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (recado.isNotEmpty)
                  Text(
                    recado,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: FraseColors.rosa,
                    ),
                  ),
                avatares,
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        if (_jogadores.isNotEmpty) avatares,
        const SizedBox(height: 7),
        Text(
          'A votação fecha quando todo mundo votar, sem pressa.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: FraseColors.tinta.withValues(alpha: 0.82),
          ),
        ),
      ],
    );
  }

  /// Saída de emergência discreta do anfitrião (forçar a cena),
  /// sem competir com o botão de confirmar de todo mundo.
  Widget _emergenciaAnfitriao(String label) {
    return TextButton(
      onPressed: () => widget.onAction({'kind': 'avancar_cena'}),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: FraseColors.tinta.withValues(alpha: 0.55),
        ),
      ),
    );
  }

  /// Campos da frase, criados sob demanda e pré-preenchidos com a
  /// resposta já enviada (para editar) enquanto o jogador não mexeu.
  List<TextEditingController> _fieldsFor(Map<String, Object?> desafio) {
    final key = _desafioKey(desafio);
    final itens = _intOf(desafio['itens'], _quadro.itens) >= 3 ? 3 : 1;
    final existing = _controllers[key];
    if (existing != null && existing.length == itens) {
      _prefill(key, existing, desafio);
      return existing;
    }
    if (existing != null) {
      for (final controller in existing) {
        controller.dispose();
      }
    }
    final controllers = [
      for (var i = 0; i < itens; i++) TextEditingController(),
    ];
    _controllers[key] = controllers;
    _prefill(key, controllers, desafio);
    return controllers;
  }

  void _prefill(
    String key,
    List<TextEditingController> controllers,
    Map<String, Object?> desafio,
  ) {
    if (_touched.contains(key)) return;
    final enviada = desafio['minhaResposta'];
    if (enviada is! String || enviada.isEmpty) return;
    final partes = enviada.split('\n');
    for (var i = 0; i < controllers.length; i++) {
      final texto = i < partes.length ? partes[i] : '';
      if (controllers[i].text != texto) controllers[i].text = texto;
    }
  }

  void _resetWriting() {
    for (final controllers in _controllers.values) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }
    _controllers.clear();
    _touched.clear();
    _sentLocally.clear();
    _writingFocus = null;
  }

  @override
  void initState() {
    super.initState();
    _lastRound = _rodada;
    _lastPartida = _partida;
    _sincronizarOrientacao();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sincronizarMomento();
      _maybeOverlays();
    });
  }

  @override
  void didUpdateWidget(CompleteFraseView old) {
    super.didUpdateWidget(old);
    final oldFase = _strOf(old.view['fase'], 'aguardando');
    // Jogar de novo: a nova partida merece abertura e transições outra vez.
    if ((oldFase == 'fim' && (_fase == 'escrita' || _fase == 'criacao')) ||
        _partida != _lastPartida) {
      _lastPartida = _partida;
      _shownQuadros.clear();
      _shownConfrontos.clear();
      _confrontoOverlay = false;
      _criacaoPendente = null;
      _criacaoPendenteDesde = null;
      _criacaoEditando = false;
      _criacaoErro = null;
      _criacaoController.clear();
      _resetWriting();
    }
    // A visão confirmou (ou não) a minha decisão na criação: se o
    // motor recusou, depois de uma folga para a ida e volta da rede a
    // tela volta ao formulário com um aviso curto, sem travar.
    if (_criacaoPendente != null && _fase == 'criacao') {
      if (_criacao['jaDecidi'] == true) {
        _criacaoPendente = null;
        _criacaoPendenteDesde = null;
      } else if (_criacaoPendenteDesde != null &&
          DateTime.now().difference(_criacaoPendenteDesde!) >
              const Duration(seconds: 5)) {
        _criacaoPendente = null;
        _criacaoPendenteDesde = null;
        _criacaoErro =
            'Não foi possível registrar. Confira a frase e tente de novo.';
      }
    }
    // A fase saiu da votação com a transição ainda aberta (anfitrião
    // forçou o avanço): a transição fecha junto, sem prender ninguém.
    if (_fase != 'votacao') _confrontoOverlay = false;
    if (_rodada != _lastRound) {
      _lastRound = _rodada;
      if (_fase == 'escrita') _resetWriting();
    }
    _reactToChanges(old);
    _sincronizarOrientacao();
    _sincronizarMomento();
    _maybeOverlays();
  }

  /// Momento sonoro da fase (e da etapa do confronto) atual.
  MomentoSonoro get _momentoAtual {
    switch (_fase) {
      case 'criacao':
        return MomentoSonoro.criacaoFrase;
      case 'votacao':
        // Apresentação e voto na trilha de votação; a revelação dos
        // votos/pontos de cada confronto tem a dela.
        return _strOf(_confronto['etapa'], 'votacao') == 'revelacao'
            ? MomentoSonoro.revelacao
            : MomentoSonoro.votacao;
      case 'resultados':
        // Placar da rodada: ainda é revelação de pontos, não pódio.
        return MomentoSonoro.revelacao;
      case 'fim':
        return MomentoSonoro.podio;
      default:
        // Escrita e espera da partida: trilha base do jogo.
        return MomentoSonoro.escrita;
    }
  }

  /// Pede a trilha do momento atual uma vez por mudança de fase.
  /// Voltar à home troca para a trilha do app (quem chama é a home).
  void _sincronizarMomento() {
    final momento = _momentoAtual;
    if (momento == _ultimoMomento) return;
    _ultimoMomento = momento;
    ServicoDeSom.instancia.tocarMomento(momento);
  }

  /// Telas inteiras que esperam o toque: a explicação do quadro (uma
  /// por rodada, ao abrir a escrita) e a transição "Confronto N"
  /// (uma por confronto, ao ele aparecer na votação). Enquanto
  /// qualquer uma estiver aberta, a cena pausa o relógio da fase.
  void _maybeOverlays() {
    if (!mounted) return;
    if (!_quadroOverlay &&
        _fase == 'escrita' &&
        !_shownQuadros.contains(_rodada)) {
      _shownQuadros.add(_rodada);
      ServicoDeSom.instancia.tocarCueFrase(
        _quadro.isFinal
            ? CueSonoroFrase.grandeFinal
            : CueSonoroFrase.quadroNovo,
      );
      HapticFeedback.lightImpact();
      setState(() => _quadroOverlay = true);
      return;
    }
    if (_quadroOverlay || _confrontoOverlay || _fase != 'votacao') return;
    final confronto = _confronto;
    if (confronto.isEmpty || _mapList(confronto['respostas']).isEmpty) {
      return;
    }
    final total = _intOf(confronto['total'], _intOf(view['confrontosTotal']));
    final numero = _confrontoNumero(confronto, total);
    final key = '$_partida-$_rodada-$numero';
    if (_shownConfrontos.contains(key)) return;
    _shownConfrontos.add(key);
    // Tela inteira "Confronto N": efeito próprio de transição.
    ServicoDeSom.instancia.tocarCueFrase(CueSonoroFrase.transicaoConfronto);
    HapticFeedback.lightImpact();
    setState(() {
      _confrontoOverlay = true;
      _confrontoOverlayNumero = numero;
      _confrontoOverlayTotal = total;
    });
  }

  /// Som e háptico nos momentos certos, só nas viradas (a visão chega a
  /// cada segundo por causa do cronômetro; nada aqui pode repetir).
  void _reactToChanges(CompleteFraseView old) {
    final som = ServicoDeSom.instancia;
    final oldFase = _strOf(old.view['fase'], 'aguardando');
    if (oldFase != _fase) {
      switch (_fase) {
        case 'votacao':
          // Sem cue aqui: a tela de transição "Confronto N" já toca
          // a vinheta ao abrir (senão seriam duas sobrepostas).
          HapticFeedback.lightImpact();
        case 'resultados':
          som.tocarCueFrase(CueSonoroFrase.suspense);
        case 'fim':
          final vencedores = (view['vencedores'] as List? ?? const [])
              .map((e) => '$e')
              .toList();
          som.tocarCueFrase(
            vencedores.length > 1
                ? CueSonoroFrase.empate
                : vencedores.length == 1 &&
                      vencedores.first == CompleteFraseGame.robotName
                ? CueSonoroFrase.derrota
                : CueSonoroFrase.podio,
          );
          HapticFeedback.heavyImpact();
      }
    }
    // Uma resposta minha foi aceita pelo anfitrião.
    if (_intOf(view['respostasEnviadas']) >
        _intOf(old.view['respostasEnviadas'])) {
      som.tocarCueFrase(CueSonoroFrase.envio);
      HapticFeedback.lightImpact();
    }
    // Meu voto no confronto atual foi registrado (ou trocado).
    final oldVote = _mapOf(old.view['confrontoAtual'])['meuVoto'];
    final vote = _confronto['meuVoto'];
    if (vote != null && vote != oldVote) {
      som.tocarCueFrase(CueSonoroFrase.voto);
      HapticFeedback.selectionClick();
    }
    // Dentro da votação, cada virada de etapa do confronto tem som:
    // apresentar resposta, abrir o voto e começar a revelação.
    if (_fase == 'votacao') {
      final oldConfronto = _mapOf(old.view['confrontoAtual']);
      final etapa = _strOf(_confronto['etapa'], 'votacao');
      final oldEtapa = _strOf(oldConfronto['etapa'], 'votacao');
      final mesmoConfronto =
          _intOf(_confronto['indice']) == _intOf(oldConfronto['indice']) &&
          _strOf(_confronto['frase']) == _strOf(oldConfronto['frase']);
      if (mesmoConfronto && etapa != oldEtapa) {
        switch (etapa) {
          case 'votacao':
            som.tocarCueFrase(CueSonoroFrase.votacao);
          case 'revelacao':
            som.tocarCueFrase(CueSonoroFrase.suspense);
            HapticFeedback.lightImpact();
        }
      }
      // Cada resposta apresentada entra com um toque de suspense leve.
      if (mesmoConfronto &&
          etapa == 'apresentacao' &&
          _intOf(_confronto['passo']) > _intOf(oldConfronto['passo'])) {
        som.tocarCueFrase(CueSonoroFrase.toque);
      }
      // Cada voto revelado, um a um, junto do avatar do votante.
      final votosRevelados = _mapList(_confronto['votosRevelados']).length;
      final oldVotosRevelados = _mapList(oldConfronto['votosRevelados']).length;
      if (mesmoConfronto && votosRevelados > oldVotosRevelados) {
        som.tocarCueFrase(CueSonoroFrase.revelacao);
        HapticFeedback.selectionClick();
      }
      // Pontos do confronto revelados: celebração, ou empate.
      if (mesmoConfronto &&
          _confronto['pontosRevelados'] == true &&
          oldConfronto['pontosRevelados'] != true) {
        som.tocarCueFrase(
          _confronto['empate'] == true
              ? CueSonoroFrase.empate
              : CueSonoroFrase.pontos,
        );
        HapticFeedback.mediumImpact();
      }
    }
    // Contagem final do relógio, faltando ~2 s.
    final oldSeconds = _intOf(old.view['segundosRestantes'], -1);
    final seconds = _intOf(view['segundosRestantes'], -1);
    if ((_fase == 'criacao' || _fase == 'escrita' || _fase == 'votacao') &&
        seconds != oldSeconds) {
      if (seconds == 2) som.tocarCueFrase(CueSonoroFrase.escritaQuaseFim);
      if (seconds >= 1 && seconds <= 3) HapticFeedback.lightImpact();
    }
  }

  @override
  void dispose() {
    for (final controllers in _controllers.values) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }
    _criacaoController.dispose();
    // Sair da partida restaura a orientação padrão do app (retrato).
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    super.dispose();
  }

  /// Avisa o jogo quando uma cena explicativa abre ou fecha, para o
  /// relógio da fase pausar durante a leitura e só retomar depois
  /// do toque para avançar. O aviso vai no pós-frame: chamar a ação
  /// durante a construção chamaria `setState` do pai no meio do
  /// build. Cena nova (chave diferente) avisa `cena_aberta` de novo,
  /// o que o motor trata como inofensivo se já estava pausado.
  String? get _sceneKey => _quadroOverlay
      ? 'quadro-$_rodada'
      : _confrontoOverlay
      ? 'confronto-$_rodada-$_confrontoOverlayNumero'
      : null;

  void _syncScenePause() {
    final sceneKey = _sceneKey;
    if (sceneKey == _reportedSceneKey || _sceneSyncScheduled) return;
    _sceneSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sceneSyncScheduled = false;
      if (!mounted) return;
      final currentKey = _sceneKey;
      if (currentKey == _reportedSceneKey) return;
      _reportedSceneKey = currentKey;
      widget.onAction({
        'kind': currentKey == null ? 'cena_fechada' : 'cena_aberta',
      });
    });
  }

  @override
  @override
  Widget build(BuildContext context) {
    _registradorFim.observar(context, jogo: JogoTurmora.remate, view: view);
    if (_fase == 'aguardando') {
      return const _WaitingPoster(
        title: 'A partida já vai começar!',
        body: 'Você recebe duas frases secretas aqui no seu celular.',
      );
    }
    // Cena explicativa/transição na tela = relógio da fase pausado.
    _syncScenePause();
    // Dentro da rolagem da sala a altura é livre: a tela inteira de
    // explicação/transição fica com a altura da tela (botão
    // alcançável), não a do conteúdo inteiro. No solo (altura
    // limitada), ela cobre tudo.
    final sceneHeight = MediaQuery.sizeOf(context).height * 0.92;
    return LayoutBuilder(
      builder: (context, constraints) {
        final overlayHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : sceneHeight;
        return Stack(
          children: [
            _panel(),
            if (_quadroOverlay)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: overlayHeight,
                child: _QuadroAnnouncement(
                  quadro: _quadro,
                  rodada: _rodada,
                  totalRodadas: _totalRodadas,
                  pontosPorVoto: _pontosPorVoto,
                  bonusMaisVotada: _bonusMaisVotada,
                  onDone: () {
                    if (mounted) setState(() => _quadroOverlay = false);
                  },
                ),
              ),
            if (_confrontoOverlay)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: overlayHeight,
                child: _ConfrontoTransition(
                  numero: _confrontoOverlayNumero,
                  total: _confrontoOverlayTotal,
                  onDone: () {
                    if (mounted) setState(() => _confrontoOverlay = false);
                  },
                ),
              ),
            // Por cima das cenas: se o aparelho ainda não girou, o
            // aviso discreto continua visível sem cobrir o toque.
            PartyAvisoGirar(querDeitada: completeFraseFaseDeitada(_fase)),
          ],
        );
      },
    );
  }

  /// A partida em tela inteira: sem moldura, sem card externo, fundo
  /// calmo e o conteúdo rolando dentro quando não cabe.
  Widget _panel() {
    return _FraseBackground(
      accent: _quadro.color,
      // Luz baixa no suspense da revelação, palco aceso no pódio.
      light: switch (_fase) {
        'resultados' => _StageLight.suspense,
        'fim' => _StageLight.celebracao,
        _ => _StageLight.normal,
      },
      child: Stack(
        children: [
          if (_fase == 'fim')
            Positioned.fill(
              child: _ConfettiBurst(key: ValueKey('confete-$_fase-$_rodada')),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              // Deitado (confrontos, placar e pódio): tudo cabe na
              // tela, SEM rolagem e sem corte — título bem pequeno
              // no topo, frase em cima, uma resposta de cada lado e
              // botões/avatares menores embaixo (padrão da correção
              // do Stop, 2026-12-17). Enquanto a tela ainda não
              // girou, o layout em pé continua valendo.
              final deitada =
                  completeFraseFaseDeitada(_fase) &&
                  constraints.maxWidth > constraints.maxHeight &&
                  constraints.maxHeight.isFinite;
              if (deitada) {
                return SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _headerDeitado(),
                        const SizedBox(height: 8),
                        Expanded(
                          // Sem AnimatedSwap aqui: o Stack dele afrouxa
                          // a altura e a tela deitada precisa de
                          // altura firme para caber sem rolagem.
                          child: KeyedSubtree(
                            key: ValueKey('fase-deitada-$_fase-$_rodada'),
                            child: switch (_fase) {
                              'votacao' => _voting(deitada: true),
                              'resultados' => _results(deitada: true),
                              'fim' => _podium(deitada: true),
                              _ => const SizedBox.shrink(),
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final content = SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, widget.topInset, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _header(),
                      const SizedBox(height: 18),
                      TurmoraAnimatedSwap(
                        child: KeyedSubtree(
                          key: ValueKey('fase-$_fase-$_rodada'),
                          child: switch (_fase) {
                            'criacao' => _criacaoScreen(),
                            'escrita' => _writing(),
                            'votacao' => _voting(),
                            'resultados' => _results(),
                            'fim' => _podium(),
                            _ => const SizedBox.shrink(),
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
              // Tela cheia (solo): o conteúdo rola dentro da tela,
              // nada fica fora do alcance. Na sala, quem rola é a
              // tela da sala (altura livre aqui).
              if (constraints.maxHeight.isFinite) {
                return SingleChildScrollView(child: content);
              }
              return content;
            },
          ),
        ],
      ),
    );
  }

  /// Topo mínimo: onde estamos (texto pequeno e apagado) e o
  /// cronômetro simples. Nada de selos, etapas ou nome do quadro —
  /// isso já foi explicado na tela da rodada.
  Widget _header() {
    final onde = switch (_fase) {
      'criacao' => 'Antes da rodada 1',
      'fim' => 'Fim da partida',
      _ => 'Rodada $_rodada de $_totalRodadas',
    };
    final mostrarRelogio =
        view['semRelogio'] != true &&
        (_fase == 'criacao' ||
            _fase == 'escrita' ||
            (_fase == 'votacao' &&
                _strOf(_confronto['etapa'], 'votacao') == 'apresentacao'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                onde,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: FraseColors.tinta.withValues(alpha: 0.68),
                ),
              ),
            ),
            if (view['rodadaFinal'] == true &&
                (_fase == 'escrita' || _fase == 'votacao'))
              Text(
                _rodadaFinalDobro
                    ? 'Rodada final · pontos em dobro'
                    : 'Rodada final',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: FraseColors.rosa,
                ),
              ),
            const SizedBox(width: 8),
            // Mudo acessível sem poluir a partida: um botãozinho
            // translúcido no canto do cabeçalho mínimo.
            const _SomNoMural(tamanho: 32),
          ],
        ),
        if (mostrarRelogio) ...[
          const SizedBox(height: 8),
          _SimpleCountdown(
            seconds: _intOf(view['segundosRestantes']),
            total: _intOf(view['tempoDaFase']),
          ),
          if (view['relogioPausado'] == true) ...[
            const SizedBox(height: 6),
            Text(
              'Relógio pausado: aguardando a turma ler.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: FraseColors.tinta.withValues(alpha: 0.72),
              ),
            ),
          ],
        ],
      ],
    );
  }

  /// Frase com o nome de participante citado em destaque: se a frase
  /// chama alguém da turma pelo nome, o nome acende em amarelo.
  TextSpan _fraseSpan(String frase, TextStyle style, {String? nomeCitado}) {
    final nomes = <String>{
      if (nomeCitado != null && nomeCitado.trim().length >= 2)
        nomeCitado.trim(),
      for (final jogador in _jogadores)
        if (_strOf(jogador['nome']).length >= 2) _strOf(jogador['nome']),
    }.toList()..sort((a, b) => b.length.compareTo(a.length));
    if (nomes.isEmpty || frase.isEmpty) {
      return TextSpan(text: frase, style: style);
    }
    final lower = frase.toLowerCase();
    final spans = <TextSpan>[];
    var cursor = 0;
    while (cursor < frase.length) {
      String? found;
      var foundAt = -1;
      for (final nome in nomes) {
        final at = lower.indexOf(nome.toLowerCase(), cursor);
        if (at >= 0 && (foundAt < 0 || at < foundAt)) {
          found = nome;
          foundAt = at;
        }
      }
      if (found == null) break;
      if (foundAt > cursor) {
        spans.add(TextSpan(text: frase.substring(cursor, foundAt)));
      }
      spans.add(
        TextSpan(
          text: frase.substring(foundAt, foundAt + found.length),
          style: const TextStyle(
            color: FraseColors.rosa,
            backgroundColor: FraseColors.amarelo,
          ),
        ),
      );
      cursor = foundAt + found.length;
    }
    if (cursor < frase.length) {
      spans.add(TextSpan(text: frase.substring(cursor)));
    }
    return TextSpan(style: style, children: spans);
  }

  /// Topo da tela deitada: uma linha bem pequenininha (onde
  /// estamos, relógio e mudo), sem roubar altura dos confrontos.
  Widget _headerDeitado() {
    final onde = switch (_fase) {
      'fim' => 'Fim da partida',
      _ => 'Rodada $_rodada de $_totalRodadas',
    };
    return Row(
      children: [
        // Espaço para o X de sair da sala, sobreposto no canto.
        const SizedBox(width: 40),
        Expanded(
          child: Text(
            onde,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: FraseColors.tinta.withValues(alpha: 0.68),
            ),
          ),
        ),
        if (_fase == 'votacao' &&
            view['semRelogio'] != true &&
            _strOf(_confronto['etapa'], 'votacao') == 'apresentacao')
          Text(
            '${_intOf(view['segundosRestantes'])}s',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: FraseColors.rosa,
            ),
          ),
        const SizedBox(width: 8),
        const _SomNoMural(tamanho: 28),
      ],
    );
  }

  /// A frase em cartaz grande: categoria em etiqueta e o enunciado,
  /// com nome citado em destaque quando a frase chama um participante.
  Widget _phrasePoster({
    String? frase,
    String? categoria,
    bool compact = false,
    String? sticker,
    String? nomeCitado,
    double? fontSize,
    double? padding,
  }) {
    final quadro = _quadro;
    final texto = frase ?? quadro.prompt;
    final tema = categoria ?? quadro.categoria;
    final rotulo = [?sticker, if (tema.isNotEmpty) tema].join(' · ');
    return _PosterCard(
      accent: quadro.color,
      rotation: -0.008,
      padding: EdgeInsets.all(padding ?? (compact ? 16 : 22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (rotulo.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: _Sticker(rotulo.toUpperCase(), color: quadro.color),
            ),
            const SizedBox(height: 9),
          ],
          RichText(
            text: _fraseSpan(
              texto,
              TextStyle(
                fontSize: fontSize ?? (compact ? 21 : 29),
                height: 1.18,
                fontWeight: FontWeight.w900,
                color: FraseColors.tinta,
              ),
              nomeCitado: nomeCitado,
            ),
          ),
        ],
      ),
    );
  }

  /// Texto de uma resposta: na tripla, os 3 itens numerados (o texto
  /// chega com os itens separados por quebra de linha).
  Widget _respostaTexto(String texto, {int itens = 1, double fontSize = 18.5}) {
    final style = TextStyle(
      fontSize: fontSize,
      height: 1.25,
      fontWeight: FontWeight.w800,
      color: FraseColors.tinta,
    );
    final partes = texto.split('\n').where((e) => e.trim().isNotEmpty).toList();
    if (itens < 3 || partes.length < 2) {
      return Text(texto.trim(), style: style);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < partes.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == partes.length - 1 ? 0 : 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 23,
                  height: 23,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: FraseColors.acento(i + 1),
                    shape: BoxShape.circle,
                    border: Border.all(color: FraseColors.tinta, width: 2),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: _fgSobre(FraseColors.acento(i + 1)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(partes[i].trim(), style: style)),
              ],
            ),
          ),
      ],
    );
  }

  // --- Fase de criação: inventar uma frase para a turma (opcional) ---

  /// Limite da frase criada: o da visão (`maxCaracteres`), com o
  /// padrão combinado com o motor.
  int get _criacaoLimite => _intOf(_criacao['maxCaracteres'], 140);

  void _enviarCriacao(List<Map<String, Object?>> quadros) {
    final texto = _criacaoController.text.trim();
    if (texto.isEmpty) {
      setState(() => _criacaoErro = 'Escreva uma frase ou toque em Pular.');
      return;
    }
    if (texto.length > _criacaoLimite) {
      setState(
        () => _criacaoErro = 'A frase pode ter até $_criacaoLimite caracteres.',
      );
      return;
    }
    final quadroId =
        _criacaoQuadroId ??
        (quadros.isNotEmpty ? _strOf(quadros.first['id']) : '');
    if (quadros.isNotEmpty && quadroId.isEmpty) {
      setState(() => _criacaoErro = 'Escolha em qual quadro ela entra.');
      return;
    }
    setState(() {
      _criacaoErro = null;
      _criacaoEditando = false;
      _criacaoPendente = true;
      _criacaoFraseLocal = texto;
      _criacaoPendenteDesde = DateTime.now();
    });
    // Mesmo formato das outras ações desta tela ('kind'), com 'tipo'
    // junto pelo contrato combinado com a frente do motor.
    ServicoDeSom.instancia.tocarCueFrase(CueSonoroFrase.envio);
    widget.onAction({
      'kind': 'criar_frase',
      'tipo': 'criar_frase',
      'texto': texto,
      'quadroId': quadroId,
    });
    _guardarFraseCriada(texto, quadroId);
  }

  void _pularCriacao() {
    ServicoDeSom.instancia.tocarCueFrase(CueSonoroFrase.toque);
    setState(() {
      _criacaoErro = null;
      _criacaoEditando = false;
      _criacaoPendente = false;
      _criacaoFraseLocal = '';
      _criacaoPendenteDesde = DateTime.now();
    });
    widget.onAction({'kind': 'pular_criacao', 'tipo': 'pular_criacao'});
  }

  /// Guarda a frase criada neste aparelho, para ela poder voltar em
  /// partidas futuras ("Frases criadas pela turma" no setup).
  ///
  /// A escrita passa por [guardarFraseCriadaDaTurma], o ponto único
  /// de integração com o store de `lib/data/frases_criadas.dart`.
  void _guardarFraseCriada(String texto, String quadroId) {
    guardarFraseCriadaDaTurma(texto, quadroId);
  }

  /// Tela calma de criação, antes da rodada 1: explicação curta,
  /// campo, escolha do quadro e Enviar/Pular. Depois de decidir,
  /// mostra o que foi enviado (ou que pulou), quantos faltam e deixa
  /// trocar enquanto nem todos decidiram.
  Widget _criacaoScreen() {
    final criacao = _criacao;
    final quadros = _mapList(criacao['quadros']);
    final prontos = _intOf(
      criacao['prontos'] ?? criacao['quantosProntos'] ?? view['quantosProntos'],
    );
    final total = _intOf(
      criacao['total'] ?? criacao['totalJogadores'],
      _totalJogadores,
    );
    final minhaFraseRaw = criacao['minhaFrase'];
    final minhaFrase = minhaFraseRaw is Map
        ? _strOf(_mapOf(minhaFraseRaw)['texto'])
        : _strOf(minhaFraseRaw);
    final fraseMostrada = minhaFrase.isNotEmpty
        ? minhaFrase
        : _criacaoFraseLocal;
    final decidiu = _criacaoJaDecidi;
    final mostrarFormulario = !decidiu || _criacaoEditando;
    // Quadro escolhido: o meu toque, senão o que a visão já traz,
    // senão o primeiro da lista.
    final quadroSelecionado =
        _criacaoQuadroId ??
        _strOf(
          criacao['meuQuadroId'] ??
              (minhaFraseRaw is Map ? _mapOf(minhaFraseRaw)['quadroId'] : null),
          quadros.isNotEmpty ? _strOf(quadros.first['id']) : '',
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TituloCartaz('Crie uma frase para a turma responder', size: 25),
        const SizedBox(height: 8),
        Text(
          'Opcional: se criar, ela pode entrar numa rodada desta '
          'partida — e outra pessoa responde, não você.',
          style: TextStyle(
            fontSize: 14.5,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: FraseColors.tinta.withValues(alpha: 0.82),
          ),
        ),
        const SizedBox(height: 20),
        if (mostrarFormulario) ...[
          _PosterCard(
            accent: FraseColors.turquesa,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _criacaoController,
                  maxLength: _criacaoLimite,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) {
                    if (_criacaoErro != null) {
                      setState(() => _criacaoErro = null);
                    }
                  },
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: FraseColors.tinta,
                  ),
                  decoration: InputDecoration(
                    hintText:
                        'Ex.: O pior conselho para um primeiro '
                        'encontro é…',
                    hintStyle: const TextStyle(color: FraseColors.suave),
                    counterStyle: const TextStyle(
                      color: FraseColors.suave,
                      fontWeight: FontWeight.w700,
                    ),
                    filled: true,
                    fillColor: FraseColors.papel,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: FraseColors.tinta,
                        width: 2,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: FraseColors.tinta,
                        width: 2,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: FraseColors.rosa,
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
                if (_criacaoErro != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _criacaoErro!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: FraseColors.rosa,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (quadros.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Em qual quadro ela entra?',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: FraseColors.tinta,
              ),
            ),
            const SizedBox(height: 10),
            for (final quadro in quadros) ...[
              _criacaoQuadroOption(
                quadro,
                selected: _strOf(quadro['id']) == quadroSelecionado,
              ),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 14),
          _FraseButton(
            label: 'Enviar frase',
            icon: Icons.send_rounded,
            onPressed: () => _enviarCriacao(quadros),
          ),
          const SizedBox(height: 10),
          _FraseButton(
            label: 'Pular',
            icon: Icons.skip_next_rounded,
            color: FraseColors.azul,
            onPressed: _pularCriacao,
          ),
        ] else ...[
          _PosterCard(
            accent: fraseMostrada.isNotEmpty
                ? FraseColors.verde
                : FraseColors.turquesa,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fraseMostrada.isNotEmpty
                      ? 'Sua frase foi enviada:'
                      : 'Você pulou a criação.',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: FraseColors.tinta,
                  ),
                ),
                if (fraseMostrada.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    fraseMostrada,
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                      color: FraseColors.tinta,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          _ProgressLine(
            total > 0
                ? (prontos >= total
                      ? 'Todo mundo decidiu! A rodada 1 já vai começar.'
                      : '$prontos de $total prontos · faltam '
                            '${total - prontos}')
                : 'Aguardando a turma decidir…',
          ),
          const SizedBox(height: 16),
          _FraseButton(
            label: fraseMostrada.isNotEmpty
                ? 'Trocar a frase'
                : 'Criar uma frase',
            icon: Icons.edit_rounded,
            color: FraseColors.turquesa,
            onPressed: () => setState(() {
              _criacaoEditando = true;
              _criacaoErro = null;
              if (_criacaoController.text.trim().isEmpty &&
                  fraseMostrada.isNotEmpty) {
                _criacaoController.text = fraseMostrada;
              }
            }),
          ),
          if (fraseMostrada.isNotEmpty) ...[
            const SizedBox(height: 10),
            _FraseButton(
              label: 'Pular',
              icon: Icons.skip_next_rounded,
              color: FraseColors.azul,
              onPressed: _pularCriacao,
            ),
          ],
        ],
      ],
    );
  }

  Widget _criacaoQuadroOption(
    Map<String, Object?> quadro, {
    required bool selected,
  }) {
    final nome = _strOf(quadro['nome'], 'Quadro');
    final regra = _strOf(quadro['regra']);
    return Material(
      color: selected ? FraseColors.amarelo : FraseColors.papel,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _criacaoQuadroId = _strOf(quadro['id'])),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? FraseColors.amarelo : FraseColors.papel,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: FraseColors.tinta,
              width: selected ? 3 : 2,
            ),
            boxShadow: const [
              BoxShadow(color: FraseColors.turquesa, offset: Offset(3, 3)),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 20,
                color: selected
                    ? FraseColors.rosa
                    : FraseColors.tinta.withValues(alpha: 0.45),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nome,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: FraseColors.tinta,
                      ),
                    ),
                    if (regra.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        regra,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: FraseColors.suave,
                        ),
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

  // --- Fase de escrita: duas frases secretas, uma por vez ---

  Widget _writing() {
    final desafios = _meusDesafios;
    final responderam = _intOf(view['quantosResponderam']);
    final total = _totalJogadores;
    final enviadas = _intOf(view['respostasEnviadas']);
    final totalRespostas = _intOf(view['totalRespostas'], total * 2);
    final faltam = view['faltamResponder'] is num
        ? _intOf(view['faltamResponder'])
        : (total - responderam).clamp(0, 99);
    // Frase em foco: a que o jogador escolheu, senão a primeira
    // pendente; sem pendente, tela de espera.
    int? current;
    if (_writingFocus != null &&
        _writingFocus! >= 0 &&
        _writingFocus! < desafios.length) {
      current = _writingFocus;
    } else {
      for (var i = 0; i < desafios.length; i++) {
        if (!_respondido(desafios[i])) {
          current = i;
          break;
        }
      }
    }
    final esperando = current == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (desafios.isNotEmpty) _frasesIndicator(desafios, current),
        const SizedBox(height: 16),
        TurmoraAnimatedSwap(
          child: esperando
              ? KeyedSubtree(
                  key: const ValueKey('esperando-escrita'),
                  child: _waitingWriting(desafios, faltam),
                )
              : KeyedSubtree(
                  key: ValueKey('desafio-${desafios[current]['id']}-$_rodada'),
                  child: _desafioEditor(desafios, current),
                ),
        ),
        const SizedBox(height: 16),
        _ProgressLine(
          totalRespostas > 0
              ? '$enviadas de $totalRespostas respostas enviadas'
              : '$responderam de $total já responderam',
        ),
        if (widget.isHost) ...[
          const SizedBox(height: 16),
          _FraseButton(
            label: 'Encerrar escrita e votar ($responderam/$total)',
            icon: Icons.how_to_vote_rounded,
            color: FraseColors.azul,
            onPressed: () => widget.onAction({'kind': 'avancar'}),
          ),
          if (responderam < total) ...[
            const SizedBox(height: 8),
            Text(
              _roboAtivo
                  ? 'Frase sem resposta entra com a resposta do Robô da Mansão.'
                  : 'Quem não responder fica sem resposta nos confrontos.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: FraseColors.tinta.withValues(alpha: 0.75),
              ),
            ),
          ],
        ],
      ],
    );
  }

  /// Indicador das minhas frases: o que já respondi e o que falta,
  /// tocável para voltar e editar a outra. Nunca mostra contra quem
  /// estou jogando — o rival de cada frase é secreto.
  Widget _frasesIndicator(List<Map<String, Object?>> desafios, int? current) {
    return Row(
      children: [
        for (var i = 0; i < desafios.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Material(
              color: _corIndicador(desafios, i, current),
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _writingFocus = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _corIndicador(desafios, i, current),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: FraseColors.tinta,
                      width: current == i ? 3 : 2.5,
                    ),
                    boxShadow: const [
                      BoxShadow(color: FraseColors.tinta, offset: Offset(3, 3)),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _respondido(desafios[i])
                            ? Icons.lock_rounded
                            : Icons.edit_rounded,
                        size: 16,
                        color: FraseColors.tinta,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Frase ${i + 1} · '
                          '${_respondido(desafios[i]) ? 'respondida' : 'pendente'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: FraseColors.tinta,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Cor do indicador de frase: amarelo na atual, verde na travada,
  /// papel tingido na pendente.
  Color _corIndicador(
    List<Map<String, Object?>> desafios,
    int i,
    int? current,
  ) => current == i
      ? FraseColors.amarelo
      : _respondido(desafios[i])
      ? FraseColors.verde
      : Color.lerp(FraseColors.acento(i + 2), FraseColors.papel, 0.55)!;

  /// Uma frase por vez: papel grande, campo(s) de resposta e enviar.
  /// Na tripla são 3 campos numerados, enviados juntos separados por
  /// quebra de linha.
  Widget _desafioEditor(List<Map<String, Object?>> desafios, int index) {
    final desafio = desafios[index];
    final fields = _fieldsFor(desafio);
    final itens = fields.length;
    final tripla = itens >= 3;
    final limite = _intOf(
      desafio['limiteCaracteres'],
      _quadro.limiteCaracteres,
    );
    final umaPalavra =
        view['umaPalavra'] == true ||
        _strOf(desafio['formato']).toLowerCase().contains('palavra');
    final jaRespondido = _respondido(desafio);
    final outra = desafios.length > 1 ? 1 - index : null;
    // Enviou, travou (regra do Cainã): a frase enviada vira só
    // leitura com selo, sem editar nem trocar por pronta. Trocar
    // entre as duas antes de enviar continua pelo indicador/botão.
    if (jaRespondido) return _desafioTravado(desafios, index);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TurmoraEntrance(
          child: _phrasePoster(
            frase: _strOf(desafio['frase']),
            categoria: _strOf(desafio['categoria']),
            nomeCitado: _strOf(desafio['nomeCitado']),
            sticker:
                'FRASE ${index + 1} DE ${desafios.length}'
                '${tripla ? ' · TRIPLA' : ''}',
          ),
        ),
        if (tripla) ...[
          const SizedBox(height: 12),
          Text(
            'Esta frase pede 3 itens: preencha os três campos. '
            'Na votação, seu trio enfrenta o trio rival.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: FraseColors.tinta.withValues(alpha: 0.88),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _PosterCard(
          accent: FraseColors.rosa,
          rotation: 0.008,
          child: AnimatedBuilder(
            animation: Listenable.merge(fields),
            builder: (context, _) {
              final textos = [for (final f in fields) f.text.trim()];
              final completo = textos.every((t) => t.isNotEmpty);
              final fraseLimpa = _strOf(desafio['frase'])
                  .replaceAll('…', '')
                  .trim();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < fields.length; i++) ...[
                    if (tripla)
                      Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: FraseColors.acento(i + 1),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: FraseColors.tinta,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: _fgSobre(FraseColors.acento(i + 1)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Item ${i + 1}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: FraseColors.tinta,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${fields[i].text.length}/$limite',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: FraseColors.suave,
                            ),
                          ),
                        ],
                      ),
                    TextField(
                      controller: fields[i],
                      maxLength: limite,
                      maxLines: tripla ? 1 : 2,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: i < fields.length - 1
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onChanged: (_) => _touched.add(_desafioKey(desafio)),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: FraseColors.tinta,
                      ),
                      decoration: InputDecoration(
                        hintText: tripla
                            ? 'Item ${i + 1} do trio…'
                            : umaPalavra
                            ? 'Uma palavra só…'
                            : 'Sua continuação engraçada…',
                        hintStyle: const TextStyle(color: FraseColors.suave),
                        filled: true,
                        fillColor: FraseColors.papel,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: FraseColors.tinta,
                            width: 2,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: FraseColors.tinta,
                            width: 2,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: FraseColors.rosa,
                            width: 2.5,
                          ),
                        ),
                        counterText: '',
                      ),
                    ),
                    if (i < fields.length - 1) const SizedBox(height: 12),
                  ],
                  if (!tripla) ...[
                    Row(
                      children: [
                        const Spacer(),
                        Text(
                          '${fields.first.text.length}/$limite',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: FraseColors.suave,
                          ),
                        ),
                      ],
                    ),
                    if (textos.first.isNotEmpty && fraseLimpa.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: FraseColors.amarelo.withValues(alpha: 0.38),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: FraseColors.tinta,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          '$fraseLimpa ${textos.first}',
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.3,
                            fontWeight: FontWeight.w800,
                            color: FraseColors.tinta,
                          ),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),
                  _FraseButton(
                    label: 'Enviar resposta',
                    icon: Icons.send_rounded,
                    sound: false,
                    onPressed: !completo
                        ? null
                        : () {
                            _sentLocally.add(_desafioKey(desafio));
                            widget.onAction({
                              'kind': 'responder',
                              'desafioId': desafio['id'],
                              'texto': textos.join('\n'),
                            });
                            // Direto para a outra frase pendente, ou
                            // para a espera se as duas já foram.
                            int? proxima;
                            for (var i = 0; i < desafios.length; i++) {
                              if (i != index && !_respondido(desafios[i])) {
                                proxima = i;
                                break;
                              }
                            }
                            if (mounted) {
                              setState(() => _writingFocus = proxima);
                            }
                          },
                  ),
                  if (outra != null) ...[
                    const SizedBox(height: 10),
                    _FraseButton(
                      label: _respondido(desafios[outra])
                          ? 'Ver a outra frase (travada)'
                          : 'Ir para a outra frase',
                      icon: Icons.swap_horiz_rounded,
                      color: FraseColors.azul,
                      onPressed: () => setState(() => _writingFocus = outra),
                    ),
                  ],
                  if (desafio['prontaDisponivel'] == false) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Sem resposta pronta nesta frase.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: FraseColors.suave,
                      ),
                    ),
                  ] else if (desafio['prontaDisponivel'] == true ||
                      desafio['temRespostaPronta'] == true) ...[
                    const SizedBox(height: 10),
                    _FraseButton(
                      label: 'Travou? Resposta pronta',
                      icon: Icons.auto_awesome_rounded,
                      color: FraseColors.laranja,
                      onPressed: () {
                        _sentLocally.add(_desafioKey(desafio));
                        // A resposta pronta chega pela visão e
                        // aparece na tela travada (enviou, travou).
                        _touched.remove(_desafioKey(desafio));
                        widget.onAction({
                          'kind': 'resposta_pronta',
                          'desafioId': desafio['id'],
                        });
                        int? proxima;
                        for (var i = 0; i < desafios.length; i++) {
                          if (i != index && !_respondido(desafios[i])) {
                            proxima = i;
                            break;
                          }
                        }
                        if (mounted) {
                          setState(() => _writingFocus = proxima);
                        }
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Resposta pronta é escrita para esta frase '
                      'e vale metade dos pontos.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: FraseColors.suave,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Frase já enviada: só leitura, com selo de travada. Dá para ir
  /// para a outra frase (se ainda pendente), nunca editar esta.
  Widget _desafioTravado(List<Map<String, Object?>> desafios, int index) {
    final desafio = desafios[index];
    final outra = desafios.length > 1 ? 1 - index : null;
    final enviada = _fieldsFor(desafio).map((f) => f.text.trim()).join('\n');
    final texto = enviada.trim().isNotEmpty
        ? enviada
        : _strOf(desafio['minhaResposta']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _phrasePoster(
          frase: _strOf(desafio['frase']),
          categoria: _strOf(desafio['categoria']),
          nomeCitado: _strOf(desafio['nomeCitado']),
          sticker: 'FRASE ${index + 1} DE ${desafios.length}',
        ),
        const SizedBox(height: 16),
        _PosterCard(
          accent: FraseColors.verde,
          selected: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Sticker(
                'ENVIADA · TRAVADA',
                color: FraseColors.verde,
                icon: Icons.lock_rounded,
              ),
              const SizedBox(height: 12),
              if (texto.trim().isNotEmpty)
                _respostaTexto(
                  texto,
                  itens: _intOf(desafio['itens'], _quadro.itens),
                )
              else
                const Text(
                  'Sua resposta foi enviada.',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: FraseColors.tinta,
                  ),
                ),
              const SizedBox(height: 10),
              const Text(
                'Enviou, travou: esta resposta não dá mais para editar.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: FraseColors.suave,
                ),
              ),
            ],
          ),
        ),
        if (outra != null) ...[
          const SizedBox(height: 14),
          _FraseButton(
            label: _respondido(desafios[outra])
                ? 'Ver a outra frase (travada)'
                : 'Ir para a outra frase',
            icon: Icons.swap_horiz_rounded,
            color: FraseColors.azul,
            onPressed: () => setState(() => _writingFocus = outra),
          ),
        ],
      ],
    );
  }

  /// As duas frases respondidas: espera simples, mostrando quantos
  /// faltam e as respostas travadas (enviou, travou).
  Widget _waitingWriting(List<Map<String, Object?>> desafios, int faltam) {
    if (desafios.isEmpty) {
      return const _PosterCard(
        accent: FraseColors.turquesa,
        child: Text(
          'Suas frases já vão aparecer aqui…',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: FraseColors.tinta,
          ),
        ),
      );
    }
    return _PosterCard(
      accent: FraseColors.verde,
      rotation: 0.008,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: FraseColors.verde,
                  shape: BoxShape.circle,
                  border: Border.all(color: FraseColors.tinta, width: 2.5),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 22,
                  color: FraseColors.tinta,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'Tudo respondido!',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: FraseColors.tinta,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            faltam > 0
                ? 'Faltam $faltam ${faltam == 1 ? 'jogador' : 'jogadores'} '
                      'responder. Depois começam os confrontos um contra um.'
                : 'Todo mundo respondeu! Os confrontos já vão começar.',
            style: const TextStyle(
              fontSize: 14,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: FraseColors.suave,
            ),
          ),
          for (var i = 0; i < desafios.length; i++) ...[
            const SizedBox(height: 14),
            Text(
              'Frase ${i + 1}: ${_strOf(desafios[i]['frase'])}',
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: FraseColors.suave,
              ),
            ),
            const SizedBox(height: 4),
            _respostaTexto(
              _fieldsFor(desafios[i]).map((f) => f.text.trim()).join('\n'),
              itens: _intOf(desafios[i]['itens'], _quadro.itens),
              fontSize: 16,
            ),
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
              child: _Sticker(
                'ENVIADA · TRAVADA',
                color: FraseColors.verde,
                icon: Icons.lock_rounded,
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Enviou, travou: as respostas ficam assim até os confrontos.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: FraseColors.suave,
            ),
          ),
        ],
      ),
    );
  }

  // --- Fase de votação: um confronto por vez, um contra um ---

  /// Número do confronto para mostrar ("Confronto 2 de 6"): o índice
  /// da visão já vem em base um (1 = primeiro confronto).
  int _confrontoNumero(Map<String, Object?> confronto, int total) {
    final indice = confronto['indice'] is num
        ? _intOf(confronto['indice'])
        : _intOf(view['confrontoIndice']);
    if (indice < 1) return 1;
    if (total > 0 && indice > total) return total;
    return indice;
  }

  /// Votação cinematográfica, confronto por confronto: a frase entra
  /// com suspense, depois a resposta de cada jogador com o nome dele,
  /// aí a turma vota, e a revelação mostra quem votou em quem (um a
  /// um) e os pontos — só então vem o próximo confronto.
  Widget _voting({bool deitada = false}) {
    if (deitada) return _votingDeitado();
    final confronto = _confronto;
    final respostas = _mapList(confronto['respostas']);
    final total = _intOf(confronto['total'], _intOf(view['confrontosTotal']));
    final numero = _confrontoNumero(confronto, total);
    final souAutor = confronto['souAutor'] == true;
    final possoVotar = confronto['possoVotar'] == true;
    final meuVoto = confronto['meuVoto'];
    final etapa = _strOf(confronto['etapa'], 'votacao');
    final passo = _intOf(confronto['passo']);
    final pontosRevelados = confronto['pontosRevelados'] == true;
    final votosRevelados = _mapList(confronto['votosRevelados']);
    final podeTocar =
        etapa == 'votacao' && !souAutor && (possoVotar || meuVoto != null);
    final itens = _intOf(confronto['itens'], _quadro.itens);
    final votaram = _intOf(view['quantosVotaram']);
    final faltamVotar = view['faltamVotar'] is num
        ? _intOf(view['faltamVotar'])
        : null;
    final totalVotos = faltamVotar == null
        ? _totalJogadores
        : votaram + faltamVotar;
    final categoria = _strOf(confronto['categoria']);

    Widget cenaButton(String label) => _FraseButton(
      label: label,
      icon: Icons.skip_next_rounded,
      color: FraseColors.azul,
      onPressed: () => widget.onAction({'kind': 'avancar_cena'}),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (confronto.isEmpty || respostas.isEmpty)
          const _PosterCard(
            accent: FraseColors.turquesa,
            child: Text(
              'Aguardando o próximo confronto…',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: FraseColors.tinta,
              ),
            ),
          )
        else ...[
          // Só um numerinho discreto de onde estamos nos confrontos.
          Row(
            children: [
              if (itens >= 3)
                Text(
                  'rodada tripla',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: FraseColors.tinta.withValues(alpha: 0.62),
                  ),
                ),
              const Spacer(),
              if (total > 0)
                Text(
                  '$numero/$total',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: FraseColors.tinta.withValues(alpha: 0.58),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TurmoraEntrance(
            key: ValueKey('frase-$numero'),
            child: _phrasePoster(
              frase: _strOf(confronto['frase']),
              categoria: categoria,
              compact: etapa != 'apresentacao' || passo > 0,
              nomeCitado: _strOf(confronto['nomeCitado']),
            ),
          ),
          const SizedBox(height: 16),
          if (etapa == 'apresentacao') ...[
            if (passo == 0)
              const _TituloCartaz(
                'Dois jogadores responderam a esta frase…',
                size: 19,
                textAlign: TextAlign.center,
              )
            else
              for (var i = 0; i < respostas.length && i < passo; i++) ...[
                if (i > 0) ...[
                  const SizedBox(height: 8),
                  Center(child: _vsBadge()),
                  const SizedBox(height: 8),
                ],
                TurmoraEntrance(
                  key: ValueKey('apresenta-$numero-$i'),
                  index: i,
                  child: _apresentacaoCard(respostas[i], i, itens),
                ),
              ],
            const SizedBox(height: 16),
            if (widget.isHost)
              cenaButton(
                passo == 0
                    ? 'Mostrar a primeira resposta'
                    : passo < respostas.length
                    ? 'Mostrar a outra resposta'
                    : 'Abrir a votação',
              )
            else
              Text(
                'A cena avança sozinha em instantes…',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: FraseColors.tinta.withValues(alpha: 0.85),
                ),
              ),
          ] else if (etapa == 'votacao') ...[
            _TituloCartaz(
              souAutor
                  ? 'Você está neste confronto — aguardando os votos'
                  : _quadro.perguntaVoto,
              size: 20,
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < respostas.length; i++) ...[
              if (i > 0) ...[
                const SizedBox(height: 8),
                Center(child: _vsBadge()),
                const SizedBox(height: 8),
              ],
              TurmoraEntrance(
                index: i,
                child: _voteCard(respostas[i], i, meuVoto, podeTocar, itens),
              ),
            ],
            if (meuVoto != null) ...[
              const SizedBox(height: 12),
              Text(
                'Voto registrado — pode trocar enquanto a votação '
                'estiver aberta.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: FraseColors.tinta.withValues(alpha: 0.85),
                ),
              ),
            ],
            const SizedBox(height: 16),
            _ProgressLine('$votaram de $totalVotos votos neste confronto'),
            if (meuVoto != null || souAutor) ...[
              const SizedBox(height: 16),
              _progressoVotos(),
            ],
            if (widget.isHost)
              _emergenciaAnfitriao(
                'Encerrar votação mesmo assim ($votaram/$totalVotos)',
              ),
          ] else ...[
            // Revelação: o avatar de cada votante aparece junto da
            // resposta em que votou, um a um conforme a cena avança —
            // sem lista embaixo dizendo quem votou em quem.
            for (var i = 0; i < respostas.length; i++) ...[
              if (i > 0) ...[
                const SizedBox(height: 8),
                Center(child: _vsBadge()),
                const SizedBox(height: 8),
              ],
              _revelacaoCard(
                respostas[i],
                i,
                itens,
                pontosRevelados: pontosRevelados,
                empate: confronto['empate'] == true,
                votantes: [
                  for (final voto in votosRevelados)
                    if (voto['respostaId'] != null
                        ? voto['respostaId'] == respostas[i]['id']
                        : voto['autor'] == respostas[i]['autor'])
                      voto,
                ],
              ),
            ],
            const SizedBox(height: 16),
            if (votosRevelados.isEmpty && !pontosRevelados)
              const _TituloCartaz(
                'E os votos foram…',
                size: 19,
                textAlign: TextAlign.center,
              )
            else if (votosRevelados.isEmpty)
              const Text(
                'Ninguém votou neste confronto.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: FraseColors.tinta,
                ),
              ),
            if (pontosRevelados) ...[
              const SizedBox(height: 6),
              _TituloCartaz(
                confronto['empate'] == true
                    ? 'Empate! O bônus foi dividido.'
                    : 'Quem venceu o confronto leva o bônus!',
                size: 18,
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            _barraConfirmacao(
              pontosRevelados
                  ? (numero >= total && total > 0
                        ? 'Confirmar · ver o placar'
                        : 'Confirmar e passar')
                  : 'Confirmar',
            ),
            if (widget.isHost)
              _emergenciaAnfitriao(
                pontosRevelados
                    ? 'Passar mesmo assim (anfitrião)'
                    : 'Revelar o próximo voto (anfitrião)',
              ),
          ],
        ],
      ],
    );
  }

  /// Confronto com o celular deitado: frase em cima (cartaz
  /// baixinho), uma resposta de cada lado ocupando a altura que
  /// sobra e controles menores embaixo. Tudo cabe sem rolagem nem
  /// corte, mesmo com respostas longas e muitos votantes.
  Widget _votingDeitado() {
    final confronto = _confronto;
    final respostas = _mapList(confronto['respostas']);
    final total = _intOf(confronto['total'], _intOf(view['confrontosTotal']));
    final numero = _confrontoNumero(confronto, total);
    final souAutor = confronto['souAutor'] == true;
    final possoVotar = confronto['possoVotar'] == true;
    final meuVoto = confronto['meuVoto'];
    final etapa = _strOf(confronto['etapa'], 'votacao');
    final passo = _intOf(confronto['passo']);
    final pontosRevelados = confronto['pontosRevelados'] == true;
    final votosRevelados = _mapList(confronto['votosRevelados']);
    final podeTocar =
        etapa == 'votacao' && !souAutor && (possoVotar || meuVoto != null);
    final itens = _intOf(confronto['itens'], _quadro.itens);
    final votaram = _intOf(view['quantosVotaram']);
    final faltamVotar = view['faltamVotar'] is num
        ? _intOf(view['faltamVotar'])
        : null;
    final totalVotos = faltamVotar == null
        ? _totalJogadores
        : votaram + faltamVotar;

    if (confronto.isEmpty || respostas.isEmpty) {
      return const Center(
        child: Text(
          'Aguardando o próximo confronto…',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: FraseColors.tinta,
          ),
        ),
      );
    }

    Widget cardDe(int i) => switch (etapa) {
      'apresentacao' => _apresentacaoCard(
        respostas[i],
        i,
        itens,
        compacto: true,
      ),
      'votacao' => _voteCard(
        respostas[i],
        i,
        meuVoto,
        podeTocar,
        itens,
        compacto: true,
      ),
      _ => _revelacaoCard(
        respostas[i],
        i,
        itens,
        pontosRevelados: pontosRevelados,
        empate: confronto['empate'] == true,
        compacto: true,
        votantes: [
          for (final voto in votosRevelados)
            if (voto['respostaId'] != null
                ? voto['respostaId'] == respostas[i]['id']
                : voto['autor'] == respostas[i]['autor'])
              voto,
        ],
      ),
    };

    final visiveis = etapa == 'apresentacao'
        ? passo.clamp(0, respostas.length)
        : respostas.length;

    final String recado;
    if (etapa == 'apresentacao') {
      recado = passo == 0 ? 'Dois jogadores responderam a esta frase…' : '';
    } else if (etapa == 'votacao') {
      recado = souAutor
          ? 'Você está neste confronto — aguardando os votos'
          : meuVoto != null
          ? 'Voto registrado — pode trocar enquanto estiver aberta.'
          : _quadro.perguntaVoto;
    } else if (pontosRevelados) {
      recado = confronto['empate'] == true
          ? 'Empate! O bônus foi dividido.'
          : 'Bônus para a resposta vencedora!';
    } else {
      recado = votosRevelados.isEmpty ? 'E os votos foram…' : '';
    }

    // Apresentação: o anfitrião conduz a cena. Votação concluída
    // (já votei ou sou autor) e revelação: confirmação de todos,
    // sem relógio empurrando.
    final mostrarConfirmacao = etapa == 'revelacao';
    final mostrarProgressoVotos =
        etapa == 'votacao' && (meuVoto != null || souAutor);
    Widget? botaoCena;
    if (widget.isHost && etapa == 'apresentacao') {
      botaoCena = _FraseButton(
        label: passo == 0
            ? 'Mostrar a primeira resposta'
            : passo < respostas.length
            ? 'Mostrar a outra resposta'
            : 'Abrir a votação',
        icon: Icons.skip_next_rounded,
        color: FraseColors.azul,
        compacto: true,
        onPressed: () => widget.onAction({'kind': 'avancar_cena'}),
      );
    }

    // Tela deitada baixinha (800x360): frase menor para sobrar
    // altura para as respostas, sem corte nem rolagem.
    final apertado = MediaQuery.sizeOf(context).height < 380;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _phrasePoster(
                frase: _strOf(confronto['frase']),
                categoria: '',
                compact: true,
                fontSize: apertado ? 14 : 15.5,
                padding: apertado ? 6 : 8,
                nomeCitado: _strOf(confronto['nomeCitado']),
              ),
            ),
            if (total > 0) ...[
              const SizedBox(width: 10),
              Text(
                '$numero/$total',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: FraseColors.tinta.withValues(alpha: 0.58),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: visiveis == 0
              ? const Center(
                  child: Icon(
                    Icons.visibility_rounded,
                    size: 44,
                    color: FraseColors.amarelo,
                  ),
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cardDe(0)),
                    if (visiveis > 1) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Center(child: _vsBadge()),
                      ),
                      Expanded(child: cardDe(1)),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 8),
        if (mostrarConfirmacao)
          _barraConfirmacao(
            pontosRevelados
                ? (numero >= total && total > 0
                      ? 'Confirmar · ver o placar'
                      : 'Confirmar e passar')
                : 'Confirmar',
            compacto: true,
            recado: recado,
          )
        else if (mostrarProgressoVotos)
          _progressoVotos(compacto: true, recado: recado)
        else
          Row(
            children: [
              Expanded(
                child: Text(
                  recado,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: FraseColors.tinta,
                  ),
                ),
              ),
              if (etapa == 'votacao') ...[
                const SizedBox(width: 10),
                Text(
                  '$votaram de $totalVotos votos',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: FraseColors.tinta.withValues(alpha: 0.72),
                  ),
                ),
              ],
              if (botaoCena != null) ...[const SizedBox(width: 12), botaoCena],
            ],
          ),
      ],
    );
  }

  /// Resposta sendo apresentada na cena: cartaz anônimo (letra da
  /// posição + "autor secreto"), entrando um de cada vez. Quem
  /// escreveu só aparece na revelação, depois dos votos.
  Widget _apresentacaoCard(
    Map<String, Object?> resposta,
    int i,
    int itens, {
    bool compacto = false,
  }) {
    final letra = String.fromCharCode(65 + i);
    return _RespostaCartaz(
      accent: FraseColors.acento(i + 1),
      letra: letra,
      titulo: 'RESPOSTA $letra',
      compacto: compacto,
      trailing: _seloAutorSecreto(compacto: compacto),
      child: compacto
          ? _textoQueCabe(_strOf(resposta['texto']), itens)
          : _respostaTexto(_strOf(resposta['texto']), itens: itens),
    );
  }

  /// Selo do anonimato: olho fechado + "autor secreto".
  Widget _seloAutorSecreto({bool compacto = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compacto ? 7 : 9,
        vertical: compacto ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: FraseColors.tinta,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: FraseColors.papel, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.visibility_off_rounded,
            size: compacto ? 12 : 14,
            color: FraseColors.amarelo,
          ),
          const SizedBox(width: 4),
          Text(
            'autor secreto',
            style: TextStyle(
              fontSize: compacto ? 10.5 : 12,
              fontWeight: FontWeight.w900,
              color: FraseColors.papel,
            ),
          ),
        ],
      ),
    );
  }

  /// Texto da resposta cabendo na altura disponível: encolhe a
  /// fonte em vez de cortar ou rolar (tela deitada).
  Widget _textoQueCabe(String texto, int itens) {
    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: constraints.maxWidth.isFinite ? constraints.maxWidth : 320,
          child: _respostaTexto(texto, itens: itens, fontSize: 19),
        ),
      ),
    );
  }

  /// Resposta na revelação: **agora sim** o autor aparece (avatar +
  /// nome na faixa do cartaz), junto com os avatares de quem votou
  /// nela (um a um) e os pontos do confronto.
  Widget _revelacaoCard(
    Map<String, Object?> resposta,
    int i,
    int itens, {
    required bool pontosRevelados,
    required bool empate,
    List<Map<String, Object?>> votantes = const [],
    bool compacto = false,
  }) {
    final vencedora = pontosRevelados && resposta['vencedora'] == true;
    final votos = _intOf(resposta['votosRevelados']);
    final letra = String.fromCharCode(65 + i);
    final autor = _strOf(resposta['autor'], '?');
    return _RespostaCartaz(
      accent: vencedora ? FraseColors.amarelo : FraseColors.acento(i + 1),
      letra: letra,
      titulo:
          '${autor.toUpperCase()}'
          '${resposta['minha'] == true ? ' (VOCÊ)' : ''}',
      leading: _autorBadge(resposta, ring: vencedora, size: compacto ? 24 : 30),
      trailing: vencedora
          ? Icon(
              Icons.emoji_events_rounded,
              size: compacto ? 22 : 27,
              color: FraseColors.tinta,
            )
          : null,
      selected: vencedora,
      compacto: compacto,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (compacto)
            Expanded(child: _textoQueCabe(_strOf(resposta['texto']), itens))
          else
            _respostaTexto(_strOf(resposta['texto']), itens: itens),
          if (votantes.isNotEmpty) ...[
            SizedBox(height: compacto ? 4 : 12),
            Wrap(
              spacing: compacto ? 5 : 8,
              runSpacing: compacto ? 5 : 8,
              children: [
                for (var v = 0; v < votantes.length; v++)
                  TurmoraEntrance(
                    key: ValueKey(
                      'votante-${resposta['id']}-${votantes[v]['votanteId'] ?? v}',
                    ),
                    index: v,
                    child: _votanteChip(votantes[v], compacto: compacto),
                  ),
              ],
            ),
          ],
          SizedBox(height: compacto ? 4 : 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _miniChip(
                Icons.how_to_vote_rounded,
                votos == 1 ? '1 voto' : '$votos votos',
                FraseColors.turquesa,
                FraseColors.tinta,
                compacto: compacto,
              ),
              if (pontosRevelados)
                _miniChip(
                  Icons.add_circle_rounded,
                  '+${_intOf(resposta['pontos'])} pts',
                  FraseColors.rosa,
                  Colors.white,
                  compacto: compacto,
                ),
              if (vencedora)
                _miniChip(
                  Icons.emoji_events_rounded,
                  'venceu o confronto',
                  FraseColors.amarelo,
                  FraseColors.tinta,
                  compacto: compacto,
                ),
              if (pontosRevelados && empate)
                _miniChip(
                  Icons.handshake_rounded,
                  'empate',
                  FraseColors.turquesa,
                  FraseColors.tinta,
                  compacto: compacto,
                ),
              if (resposta['pronta'] == true)
                _miniChip(
                  Icons.auto_awesome_rounded,
                  'resposta pronta · metade',
                  FraseColors.laranja,
                  FraseColors.tinta,
                  compacto: compacto,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Quem votou nesta resposta: avatar + nome, junto dela. O avatar e
  /// a cor vêm do voto (enriquecido) ou da lista de jogadores; sem
  /// personagem, cai na inicial do nome.
  Widget _votanteChip(Map<String, Object?> voto, {bool compacto = false}) {
    Map<String, Object?> jogador = const {};
    for (final j in _jogadores) {
      if (j['id'] == voto['votanteId']) {
        jogador = j;
        break;
      }
    }
    final nome = _strOf(voto['votante'], _strOf(jogador['nome'], '?'));
    final avatarId = _strOf(voto['avatarId'], _strOf(jogador['avatarId']));
    final corId = _strOf(voto['corId'], _strOf(jogador['corId']));
    final estilo = _strOf(voto['estilo'], _strOf(jogador['estilo']));
    return Semantics(
      label: 'Voto de $nome',
      child: Container(
        padding: EdgeInsets.fromLTRB(3, 3, compacto ? 7 : 11, 3),
        decoration: BoxDecoration(
          color: Color.lerp(FraseColors.turquesa, FraseColors.papel, 0.62),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: FraseColors.tinta, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (avatarId.isNotEmpty)
              _PlayerBadge(
                nome: nome,
                avatarId: avatarId,
                corId: corId.isEmpty ? null : corId,
                estilo: estilo.isEmpty ? null : estilo,
                size: compacto ? 16 : 26,
                robo: jogador['robo'] == true,
              )
            else
              Container(
                width: compacto ? 16 : 26,
                height: compacto ? 16 : 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: FraseColors.acento(nome.hashCode),
                  shape: BoxShape.circle,
                  border: Border.all(color: FraseColors.tinta, width: 1.5),
                ),
                child: Text(
                  nome.isEmpty ? '?' : nome[0].toUpperCase(),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: _fgSobre(FraseColors.acento(nome.hashCode)),
                  ),
                ),
              ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: compacto ? 52 : 140),
              child: Text(
                nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compacto ? 10.5 : 13.5,
                  fontWeight: FontWeight.w800,
                  color: FraseColors.tinta,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Selo VS em losango de cartaz, com sombra dura.
  Widget _vsBadge() {
    return Transform.rotate(
      angle: -0.12,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: FraseColors.rosa,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: FraseColors.tinta, width: 3),
          boxShadow: const [
            BoxShadow(color: FraseColors.tinta, offset: Offset(3, 3)),
          ],
        ),
        child: const Text(
          'VS',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  /// Cartaz de votação: anônimo de propósito — letra da posição e
  /// "autor secreto", sem nome/avatar/cor de quem escreveu e sem
  /// destacar a própria resposta. O voto escolhido ganha o carimbo
  /// "SEU VOTO" tortinho, como carimbo de programa de TV.
  Widget _voteCard(
    Map<String, Object?> resposta,
    int i,
    Object? meuVoto,
    bool podeTocar,
    int itens, {
    bool compacto = false,
  }) {
    final mine = resposta['minha'] == true;
    final selected = meuVoto != null && meuVoto == resposta['id'];
    final texto = _strOf(resposta['texto']);
    final letra = String.fromCharCode(65 + i);
    return Semantics(
      button: podeTocar && !mine,
      selected: selected,
      label: 'Votar na resposta $letra: $texto',
      child: _RespostaCartaz(
        accent: FraseColors.acento(i + 1),
        letra: letra,
        titulo: 'RESPOSTA $letra',
        selected: selected,
        dimmed: !podeTocar && meuVoto == null && !mine,
        compacto: compacto,
        trailing: selected
            ? Transform.rotate(
                angle: -0.09,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compacto ? 7 : 9,
                    vertical: compacto ? 3 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: FraseColors.papel,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: FraseColors.rosa, width: 2.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: compacto ? 12 : 14,
                        color: FraseColors.rosa,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'SEU VOTO',
                        style: TextStyle(
                          fontSize: compacto ? 10.5 : 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: FraseColors.rosa,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : _seloAutorSecreto(compacto: compacto),
        onTap: !podeTocar || mine
            ? null
            : () => widget.onAction({
                'kind': 'votar',
                'answerId': resposta['id'],
                // Alias do nome antigo, por segurança na integração.
                'respostaId': resposta['id'],
              }),
        child: compacto
            ? _textoQueCabe(texto, itens)
            : _respostaTexto(texto, itens: itens),
      ),
    );
  }

  /// Avatar do autor revelado, buscando avatar/cor na lista de
  /// jogadores quando a resposta só traz autor e autorId.
  Widget _autorBadge(
    Map<String, Object?> resposta, {
    bool ring = false,
    double size = 30,
  }) {
    final merged = {
      ...resposta,
      // Solo enriquece como autorAvatarId/autorCorId (só na revelação).
      'avatarId': resposta['avatarId'] ?? resposta['autorAvatarId'],
      'corId': resposta['corId'] ?? resposta['autorCorId'],
      'estilo': resposta['estilo'] ?? resposta['autorEstilo'],
    };
    for (final jogador in _jogadores) {
      if (jogador['id'] == resposta['autorId']) {
        merged['avatarId'] ??= jogador['avatarId'];
        merged['corId'] ??= jogador['corId'];
        merged['estilo'] ??= jogador['estilo'];
        break;
      }
    }
    return _PlayerBadge.fromMap(merged, size: size, ring: ring);
  }

  // --- Resultados da rodada: todos os confrontos revelados ---

  /// Fim da rodada: os confrontos já foram mostrados um a um na
  /// cena de votação, então aqui fica só o placar atualizado.
  Widget _results({bool deitada = false}) {
    if (deitada) return _resultsDeitado();
    final ultima = view['ultimaRodada'] == true || _rodada >= _totalRodadas;
    final deltas = <String, int>{
      for (final jogador in _jogadores)
        if (jogador['id'] is String)
          jogador['id'] as String: _intOf(jogador['pontosRodada']),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TituloCartaz(
          ultima ? 'PLACAR FINAL DA RODADA' : 'PLACAR DA RODADA $_rodada',
          size: 20,
        ),
        const SizedBox(height: 12),
        _scoreboard(deltas: deltas),
        const SizedBox(height: 16),
        _barraConfirmacao(
          ultima ? 'Confirmar · ver o pódio' : 'Confirmar · próxima rodada',
        ),
      ],
    );
  }

  /// Placar compacto em duas colunas, para caber deitado com até
  /// 12 jogadores sem rolagem: linhas baixinhas, avatar pequeno.
  Widget _scoreboardCompacto({Map<String, int> deltas = const {}}) {
    final placar = _mapList(view['placar']);
    Widget linha(int i) {
      final entry = placar[i];
      final delta = deltas[entry['id']] ?? 0;
      return Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: entry['souEu'] == true
              ? FraseColors.amarelo
              : Color.lerp(FraseColors.acento(i), FraseColors.papel, 0.72),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: FraseColors.tinta, width: 2),
          boxShadow: const [
            BoxShadow(color: FraseColors.tinta, offset: Offset(2.5, 2.5)),
          ],
        ),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              child: Text(
                '${i + 1}º',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: FraseColors.tinta,
                ),
              ),
            ),
            _PlayerBadge.fromMap(entry, size: 21, ring: i == 0),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                '${entry['nome']}${entry['souEu'] == true ? ' (você)' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: FraseColors.tinta,
                ),
              ),
            ),
            if (delta > 0)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  '+$delta',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: FraseColors.verdeEscuro,
                  ),
                ),
              ),
            Text(
              '${_intOf(entry['pontos'])} pts',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: FraseColors.tinta,
              ),
            ),
          ],
        ),
      );
    }

    final metade = (placar.length + 1) ~/ 2;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              for (var i = 0; i < metade; i++) ...[
                if (i > 0) const SizedBox(height: 5),
                linha(i),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            children: [
              for (var i = metade; i < placar.length; i++) ...[
                if (i > metade) const SizedBox(height: 5),
                linha(i),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Placar da rodada deitado: título pequeno, placar em duas
  /// colunas e botão menor embaixo. Sem rolagem.
  Widget _resultsDeitado() {
    final ultima = view['ultimaRodada'] == true || _rodada >= _totalRodadas;
    final deltas = <String, int>{
      for (final jogador in _jogadores)
        if (jogador['id'] is String)
          jogador['id'] as String: _intOf(jogador['pontosRodada']),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TituloCartaz(
          ultima ? 'PLACAR FINAL DA RODADA' : 'PLACAR DA RODADA $_rodada',
          size: 19,
        ),
        const SizedBox(height: 10),
        // Sem rolagem: se apertar, o placar encolhe inteiro.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: SizedBox(
              width: 760,
              child: _scoreboardCompacto(deltas: deltas),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _barraConfirmacao(
          ultima ? 'Confirmar · ver o pódio' : 'Confirmar · próxima rodada',
          compacto: true,
        ),
      ],
    );
  }

  /// Pódio deitado: degraus à esquerda (baixinhos), placar compacto
  /// à direita e botão menor embaixo. Sem rolagem nem corte.
  Widget _podiumDeitado() {
    final placar = _mapList(view['placar']);
    final vencedores = (view['vencedores'] as List? ?? const [])
        .map((e) => '$e')
        .toList();
    final top = placar.take(3).toList();
    int posicaoDe(Map<String, Object?> entry) =>
        1 +
        placar
            .where((e) => _intOf(e['pontos']) > _intOf(entry['pontos']))
            .length;
    final visual = [
      if (top.length > 1) top[1],
      if (top.isNotEmpty) top[0],
      if (top.length > 2) top[2],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              size: 26,
              color: FraseColors.amarelo,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _TituloCartaz(
                vencedores.length > 1
                    ? 'EMPATE NO TOPO! ${vencedores.join(' e ')}'
                    : vencedores.isEmpty
                    ? 'NINGUÉM PONTUOU!'
                    : '${vencedores.first} VENCEU!',
                size: 20,
                maxLines: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 5,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (final entry in visual)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: _podiumColumn(
                            entry,
                            posicaoDe(entry),
                            posicaoDe(entry) == 1
                                ? 62.0
                                : posicaoDe(entry) == 2
                                ? 45.0
                                : 33.0,
                            posicaoDe(entry) == 1
                                ? FraseColors.amarelo
                                : posicaoDe(entry) == 2
                                ? FraseColors.turquesa
                                : FraseColors.laranja,
                            compacto: true,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 6,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                  child: SizedBox(width: 460, child: _scoreboardCompacto()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (widget.isHost)
              _FraseButton(
                label: 'Jogar de novo na mesma sala',
                icon: Icons.replay_rounded,
                compacto: true,
                onPressed: () => widget.onAction({'kind': 'jogar_de_novo'}),
              )
            else
              Text(
                'Esperando o anfitrião decidir se joga de novo…',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: FraseColors.tinta.withValues(alpha: 0.85),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _miniChip(
    IconData icon,
    String label,
    Color bg,
    Color fg, {
    bool compacto = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compacto ? 8 : 10,
        vertical: compacto ? 2 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: FraseColors.tinta, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compacto ? 12 : 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: compacto ? 10.5 : 12.5,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreboard({Map<String, int> deltas = const {}}) {
    final placar = _mapList(view['placar']);
    return _PosterCard(
      accent: FraseColors.azul,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.leaderboard_rounded,
                size: 19,
                color: FraseColors.tinta,
              ),
              const SizedBox(width: 8),
              const Text(
                'PLACAR',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: FraseColors.tinta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < placar.length; i++)
            TurmoraEntrance(
              index: i,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 3),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: BoxDecoration(
                  color: Color.lerp(
                    FraseColors.acento(i),
                    FraseColors.papel,
                    placar[i]['souEu'] == true ? 0.35 : 0.68,
                  ),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: FraseColors.tinta,
                    width: placar[i]['souEu'] == true ? 2.5 : 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: FraseColors.acento(i),
                        shape: BoxShape.circle,
                        border: Border.all(color: FraseColors.tinta, width: 2),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: _fgSobre(FraseColors.acento(i)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _PlayerBadge.fromMap(placar[i], size: 30, ring: i == 0),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${placar[i]['nome']}'
                        '${placar[i]['souEu'] == true ? ' (você)' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: placar[i]['souEu'] == true
                              ? FontWeight.w900
                              : FontWeight.w800,
                          color: FraseColors.tinta,
                        ),
                      ),
                    ),
                    if ((deltas[placar[i]['id']] ?? 0) > 0) ...[
                      _miniChip(
                        Icons.trending_up_rounded,
                        '+${deltas[placar[i]['id']]}',
                        FraseColors.verde,
                        FraseColors.tinta,
                      ),
                      const SizedBox(width: 8),
                    ],
                    TurmoraAnimatedNumber(
                      value: _intOf(placar[i]['pontos']),
                      suffix: ' pts',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: FraseColors.tinta,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --- Pódio final ---

  Widget _podium({bool deitada = false}) {
    if (deitada) return _podiumDeitado();
    final placar = _mapList(view['placar']);
    final vencedores = (view['vencedores'] as List? ?? const [])
        .map((e) => '$e')
        .toList();
    final top = placar.take(3).toList();
    // Posição de verdade: empatados dividem o degrau (dois 1º lugares
    // sobem na mesma altura), em vez de fingir 1º/2º/3º.
    int posicaoDe(Map<String, Object?> entry) =>
        1 +
        placar
            .where((e) => _intOf(e['pontos']) > _intOf(entry['pontos']))
            .length;
    double alturaDe(int posicao) => posicao == 1
        ? 118.0
        : posicao == 2
        ? 80.0
        : 58.0;
    Color corDe(int posicao) => posicao == 1
        ? FraseColors.amarelo
        : posicao == 2
        ? FraseColors.turquesa
        : FraseColors.laranja;
    // Ordem visual do pódio: segundo card, primeiro, terceiro.
    final visual = [
      if (top.length > 1) top[1],
      if (top.isNotEmpty) top[0],
      if (top.length > 2) top[2],
    ];
    final robotWon =
        vencedores.length == 1 &&
        vencedores.first == CompleteFraseGame.robotName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TurmoraEntrance(
          child: Column(
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                size: 66,
                color: FraseColors.amarelo,
                shadows: [
                  Shadow(color: FraseColors.tinta, offset: Offset(3, 3)),
                ],
              ),
              const SizedBox(height: 8),
              _TituloCartaz(
                vencedores.length > 1
                    ? 'EMPATE NO TOPO!'
                    : vencedores.isEmpty
                    ? 'NINGUÉM PONTUOU!'
                    : robotWon
                    ? 'O ROBÔ VENCEU!'
                    : '${vencedores.first} VENCEU!',
                size: 31,
                textAlign: TextAlign.center,
              ),
              if (vencedores.length > 1) ...[
                const SizedBox(height: 6),
                Text(
                  vencedores.join(' e '),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: FraseColors.tinta,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final entry in visual)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  // O 3º sobe primeiro, o campeão por último: suspense.
                  child: TurmoraEntrance(
                    index: 3 - posicaoDe(entry),
                    child: _podiumColumn(
                      entry,
                      posicaoDe(entry),
                      alturaDe(posicaoDe(entry)),
                      corDe(posicaoDe(entry)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        _scoreboard(),
        const SizedBox(height: 18),
        if (widget.isHost)
          _FraseButton(
            label: 'Jogar de novo na mesma sala',
            icon: Icons.replay_rounded,
            onPressed: () => widget.onAction({'kind': 'jogar_de_novo'}),
          )
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const TurmoraPulseDot(color: FraseColors.amarelo, size: 8),
              SizedBox(width: 9),
              Flexible(
                child: Text(
                  'Esperando o anfitrião decidir se joga de novo…',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: FraseColors.tinta.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _podiumColumn(
    Map<String, Object?> entry,
    int posicao,
    double altura,
    Color cor, {
    bool compacto = false,
  }) {
    final champion = posicao == 1;
    return Column(
      children: [
        if (champion)
          Icon(
            Icons.workspace_premium_rounded,
            size: compacto ? 20 : 30,
            color: FraseColors.amarelo,
            shadows: [Shadow(color: FraseColors.tinta, offset: Offset(2, 2))],
          )
        else
          SizedBox(height: compacto ? 20 : 30),
        const SizedBox(height: 6),
        // Avatar do jogador sob o holofote do pódio: campeão maior,
        // com anel dourado e poça de luz atrás.
        Container(
          padding: EdgeInsets.all(compacto ? 5 : 10),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                (champion ? FraseColors.amarelo : cor).withValues(
                  alpha: champion ? 0.55 : 0.3,
                ),
                Colors.transparent,
              ],
            ),
          ),
          child: TurmoraEntrance(
            index: 3 - posicao,
            child: _PlayerBadge.fromMap(
              entry,
              size: compacto ? (champion ? 42 : 34) : (champion ? 72 : 56),
              ring: champion,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${entry['nome']}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: compacto ? 13 : (champion ? 17 : 15),
            fontWeight: FontWeight.w900,
            color: FraseColors.tinta,
          ),
        ),
        TurmoraAnimatedNumber(
          value: _intOf(entry['pontos']),
          suffix: ' pts',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
            color: FraseColors.rosa,
          ),
        ),
        const SizedBox(height: 8),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: altura),
          duration: Duration(milliseconds: 650 + posicao * 200),
          curve: Curves.easeOutBack,
          builder: (context, value, _) => Container(
            height: value.clamp(0, altura),
            alignment: Alignment.topCenter,
            padding: EdgeInsets.only(top: compacto ? 3 : 10),
            decoration: BoxDecoration(
              color: cor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
              border: Border.all(color: FraseColors.tinta, width: 3),
              boxShadow: const [
                BoxShadow(color: FraseColors.tinta, offset: Offset(4, 4)),
              ],
            ),
            child: Text(
              '$posicaoº',
              style: TextStyle(
                fontSize: compacto
                    ? (champion ? 24 : 20)
                    : (champion ? 27 : 23),
                fontWeight: FontWeight.w900,
                color: FraseColors.tinta,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
