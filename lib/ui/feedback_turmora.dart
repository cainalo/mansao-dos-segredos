/// Sistema de feedback + ensinar jogando da Turmora (frente E,
/// aprovado pelo Cainã em 2026-12-19).
///
/// A ideia, em uma frase: **todo toque responde** (escala/sombra, som
/// curto e vibração leve), **toda espera mostra quem falta** (avatar
/// aceso de quem confirmou, apagado de quem falta), **toda vitória
/// comemora na proporção** (pequena/média/grande) e **a primeira vez
/// de cada jogo ensina no fluxo** (3 cartões curtos, um por vez, sem
/// parede de regras, com "Pular" sempre visível).
///
/// Este arquivo é só de componentes reutilizáveis: ele não importa
/// nenhuma tela de jogo, a home, o `party_common` nem o
/// `sound_service`. O som entra por callback ([SomCurtoTurmora]), para
/// cada jogo ligar o seu som curto/de vitória sem acoplar este arquivo
/// ao serviço de áudio:
///
/// ```dart
/// RodapeTurmora(
///   rotuloPrincipal: 'Confirmar',
///   onPrincipal: _confirmar,
///   onVoltar: _voltar,          // sempre à esquerda, mesmo lugar
///   onPlacar: _abrirPlacar,     // sempre à direita, mesmo lugar
///   aoTocarSom: () => som.tocarCurto(),
/// )
/// ```
///
/// Consistência combinada para todas as telas:
/// * o botão principal mora **sempre embaixo, no mesmo lugar**
///   ([RodapeTurmora] reserva o espaço de voltar/placar mesmo quando
///   eles não existem, então o principal nunca pula de posição);
/// * voltar é o botão redondo da esquerda, placar o da direita,
///   confirmar/enviar é o principal do meio;
/// * som curto no toque confirmado, vibração leve ao encostar o dedo;
/// * comemoração pequena para acerto de rodada, média para pódio e
///   grande (com som de vitória) para vencer a partida —
///   ver [comemoracaoParaResultado];
/// * tudo respeita a redução de movimento do sistema
///   (`MediaQuery.disableAnimations`): sem escala, sem confete caindo,
///   trocas viram corte/fade mínimo, mas o feedback de cor/sombra e o
///   som/vibração continuam;
/// * nada aqui rola na vertical: os componentes cabem em pé e deitado
///   (a espera quebra em linhas com `Wrap`, o guia encolhe o cartão).
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'player_avatar.dart';

/// Som curto de toque (ou de vitória, na comemoração), ligado por
/// quem integra. Este arquivo nunca toca áudio por conta própria.
typedef SomCurtoTurmora = void Function();

/// Medidas e tempos únicos do feedback, para todas as telas falarem
/// a mesma língua. Não invente valores locais: use estes tokens.
abstract final class FeedbackTurmoraTokens {
  /// Altura do botão principal (alvo de toque confortável).
  static const double alturaBotaoPrincipal = 60;

  /// Diâmetro dos botões redondos de voltar/placar do rodapé.
  static const double diametroBotaoRedondo = 52;

  /// Margem lateral do rodapé e respiro entre os botões.
  static const double margemRodape = 16;
  static const double respiroRodape = 12;

  /// Raio padrão dos cartões/botões (neo-brutalista da Turmora).
  static const double raio = 18;

  /// Compressão do botão enquanto o dedo está sobre ele.
  static const double escalaPressionado = 0.97;

  /// Tempo da compressão/sombra ao tocar.
  static const Duration duracaoToque = Duration(milliseconds: 110);

  /// Troca de cartão do guia / de estado da espera.
  static const Duration duracaoTroca = Duration(milliseconds: 260);

  /// Tinta padrão de borda/sombra dura.
  static const Color tinta = Color(0xFF1D1440);

  /// Cor padrão do botão principal (dourado Turmora).
  static const Color corPrincipal = Color(0xFFFFC400);
}

bool _movimentoReduzido(BuildContext context) =>
    MediaQuery.maybeOf(context)?.disableAnimations ?? false;

/// Núcleo do "botão responde": comprime com escala, vibra leve ao
/// encostar o dedo e só chama som + ação no toque confirmado (soltar
/// dentro do botão). Desabilitado não vibra, não toca e não chama.
class _PressionavelTurmora extends StatefulWidget {
  const _PressionavelTurmora({
    required this.builder,
    required this.onTap,
    this.aoTocarSom,
    this.vibrar = true,
  });

  final Widget Function(bool pressionado) builder;
  final VoidCallback? onTap;
  final SomCurtoTurmora? aoTocarSom;
  final bool vibrar;

  @override
  State<_PressionavelTurmora> createState() => _PressionavelTurmoraState();
}

class _PressionavelTurmoraState extends State<_PressionavelTurmora> {
  bool _pressionado = false;

  bool get _habilitado => widget.onTap != null;

  void _definir(bool valor) {
    if (!_habilitado || _pressionado == valor || !mounted) return;
    setState(() => _pressionado = valor);
    if (valor && widget.vibrar) HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    final reduzido = _movimentoReduzido(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _definir(true),
      onTapUp: (_) => _definir(false),
      onTapCancel: () => _definir(false),
      onTap: _habilitado
          ? () {
              widget.aoTocarSom?.call();
              widget.onTap!.call();
            }
          : null,
      child: AnimatedScale(
        scale: _pressionado && !reduzido
            ? FeedbackTurmoraTokens.escalaPressionado
            : 1,
        duration: reduzido ? Duration.zero : FeedbackTurmoraTokens.duracaoToque,
        curve: Curves.easeOut,
        child: widget.builder(_pressionado && _habilitado),
      ),
    );
  }
}

/// Botão principal padrão da Turmora: grande, colorido, borda e
/// sombra dura que encolhe ao tocar, som curto via [aoTocarSom] e
/// vibração leve. Use dentro de [RodapeTurmora] para ele morar sempre
/// embaixo, no mesmo lugar, em todas as telas.
///
/// [onPressed] nulo = desabilitado (apagado, sem som/vibração); o
/// rótulo continua visível para a pessoa saber o que falta liberar.
class BotaoPrincipalTurmora extends StatelessWidget {
  const BotaoPrincipalTurmora({
    super.key,
    required this.rotulo,
    required this.onPressed,
    this.icone,
    this.corFundo = FeedbackTurmoraTokens.corPrincipal,
    this.corTexto = FeedbackTurmoraTokens.tinta,
    this.corBorda = FeedbackTurmoraTokens.tinta,
    this.aoTocarSom,
    this.vibrar = true,
  });

  final String rotulo;
  final VoidCallback? onPressed;
  final IconData? icone;
  final Color corFundo;
  final Color corTexto;
  final Color corBorda;

  /// Som curto do toque confirmado (ex.: clique do jogo).
  final SomCurtoTurmora? aoTocarSom;

  /// Vibração leve ao encostar o dedo. Desligue só em toques
  /// repetidos em sequência rápida.
  final bool vibrar;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPressed != null;
    return Semantics(
      button: true,
      enabled: habilitado,
      label: rotulo,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: _PressionavelTurmora(
          onTap: onPressed,
          aoTocarSom: aoTocarSom,
          vibrar: vibrar,
          builder: (pressionado) => AnimatedContainer(
            duration: _movimentoReduzido(context)
                ? Duration.zero
                : FeedbackTurmoraTokens.duracaoToque,
            curve: Curves.easeOut,
            height: FeedbackTurmoraTokens.alturaBotaoPrincipal,
            transform: Matrix4.translationValues(0, pressionado ? 3 : 0, 0),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: habilitado ? corFundo : corFundo.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(FeedbackTurmoraTokens.raio),
              border: Border.all(
                color: habilitado ? corBorda : corBorda.withValues(alpha: 0.4),
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: habilitado
                      ? corBorda
                      : corBorda.withValues(alpha: 0.35),
                  offset: Offset(0, pressionado ? 2 : 5),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icone != null) ...[
                  Icon(
                    icone,
                    size: 24,
                    color: habilitado
                        ? corTexto
                        : corTexto.withValues(alpha: 0.55),
                  ),
                  const SizedBox(width: 10),
                ],
                // Rótulo nunca corta com reticências: se o botão
                // ficar estreito (voltar/placar ao lado), a letra
                // encolhe um pouco em vez de sumir.
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      rotulo,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                        color: habilitado
                            ? corTexto
                            : corTexto.withValues(alpha: 0.55),
                      ),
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

/// Botão redondo de voltar/placar do rodapé (mesmo feedback de toque
/// do principal, em miniatura).
class _BotaoRedondoTurmora extends StatelessWidget {
  const _BotaoRedondoTurmora({
    required this.icone,
    required this.rotuloSemantico,
    required this.onPressed,
    required this.corFundo,
    required this.corIcone,
    this.aoTocarSom,
  });

  final IconData icone;
  final String rotuloSemantico;
  final VoidCallback onPressed;
  final Color corFundo;
  final Color corIcone;
  final SomCurtoTurmora? aoTocarSom;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: rotuloSemantico,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: _PressionavelTurmora(
          onTap: onPressed,
          aoTocarSom: aoTocarSom,
          builder: (pressionado) => AnimatedContainer(
            duration: _movimentoReduzido(context)
                ? Duration.zero
                : FeedbackTurmoraTokens.duracaoToque,
            width: FeedbackTurmoraTokens.diametroBotaoRedondo,
            height: FeedbackTurmoraTokens.diametroBotaoRedondo,
            transform: Matrix4.translationValues(0, pressionado ? 2 : 0, 0),
            decoration: BoxDecoration(
              color: corFundo,
              shape: BoxShape.circle,
              border: Border.all(
                color: FeedbackTurmoraTokens.tinta,
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: FeedbackTurmoraTokens.tinta,
                  offset: Offset(0, pressionado ? 1 : 4),
                ),
              ],
            ),
            child: Icon(icone, size: 26, color: corIcone),
          ),
        ),
      ),
    );
  }
}

/// Rodapé de ação padrão: **voltar à esquerda, confirmar no meio,
/// placar à direita — sempre embaixo e sempre no mesmo lugar**.
///
/// Quando [onVoltar] ou [onPlacar] são nulos, o espaço deles continua
/// reservado (invisível), então o botão principal não muda de posição
/// nem de largura entre uma etapa e outra. Coloque como
/// `bottomNavigationBar` do `Scaffold` ou no fim da coluna da tela.
class RodapeTurmora extends StatelessWidget {
  const RodapeTurmora({
    super.key,
    required this.rotuloPrincipal,
    required this.onPrincipal,
    this.iconePrincipal,
    this.onVoltar,
    this.onPlacar,
    this.corPrincipal = FeedbackTurmoraTokens.corPrincipal,
    this.corTextoPrincipal = FeedbackTurmoraTokens.tinta,
    this.corRedondos = const Color(0xFFFFF6E5),
    this.corIconesRedondos = FeedbackTurmoraTokens.tinta,
    this.aoTocarSom,
    this.vibrar = true,
  });

  final String rotuloPrincipal;
  final VoidCallback? onPrincipal;
  final IconData? iconePrincipal;

  /// Voltar (esquerda). Nulo reserva o espaço sem mostrar o botão.
  final VoidCallback? onVoltar;

  /// Placar (direita). Nulo reserva o espaço sem mostrar o botão.
  final VoidCallback? onPlacar;

  final Color corPrincipal;
  final Color corTextoPrincipal;
  final Color corRedondos;
  final Color corIconesRedondos;

  /// Som curto de qualquer toque do rodapé.
  final SomCurtoTurmora? aoTocarSom;
  final bool vibrar;

  @override
  Widget build(BuildContext context) {
    const reserva = SizedBox(
      width: FeedbackTurmoraTokens.diametroBotaoRedondo,
      height: FeedbackTurmoraTokens.diametroBotaoRedondo,
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          FeedbackTurmoraTokens.margemRodape,
          8,
          FeedbackTurmoraTokens.margemRodape,
          12,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (onVoltar != null)
              _BotaoRedondoTurmora(
                icone: Icons.arrow_back_rounded,
                rotuloSemantico: 'Voltar',
                onPressed: onVoltar!,
                corFundo: corRedondos,
                corIcone: corIconesRedondos,
                aoTocarSom: aoTocarSom,
              )
            else
              reserva,
            const SizedBox(width: FeedbackTurmoraTokens.respiroRodape),
            Expanded(
              child: BotaoPrincipalTurmora(
                rotulo: rotuloPrincipal,
                onPressed: onPrincipal,
                icone: iconePrincipal,
                corFundo: corPrincipal,
                corTexto: corTextoPrincipal,
                aoTocarSom: aoTocarSom,
                vibrar: vibrar,
              ),
            ),
            const SizedBox(width: FeedbackTurmoraTokens.respiroRodape),
            if (onPlacar != null)
              _BotaoRedondoTurmora(
                icone: Icons.emoji_events_rounded,
                rotuloSemantico: 'Placar',
                onPressed: onPlacar!,
                corFundo: corRedondos,
                corIcone: corIconesRedondos,
                aoTocarSom: aoTocarSom,
              )
            else
              reserva,
          ],
        ),
      ),
    );
  }
}

/// Barra discreta de etapas: segmentinhos que acendem conforme a
/// pessoa avança (ex.: Escreva → Vote → Revele → Pódio, ou os 3
/// cartões do guia). [etapaAtual] é 0-based e é grampeada ao intervalo.
class BarraEtapasTurmora extends StatelessWidget {
  const BarraEtapasTurmora({
    super.key,
    required this.etapaAtual,
    required this.totalEtapas,
    this.rotulos,
    this.corAtiva = FeedbackTurmoraTokens.corPrincipal,
    this.corInativa = const Color(0x33FFFFFF),
    this.corTexto = const Color(0xFFFFF6E5),
    this.mostrarRotulo = true,
  }) : assert(totalEtapas > 0, 'totalEtapas precisa ser positivo');

  final int etapaAtual;
  final int totalEtapas;

  /// Nomes das etapas (opcional); o da etapa atual aparece à direita.
  final List<String>? rotulos;
  final Color corAtiva;
  final Color corInativa;
  final Color corTexto;
  final bool mostrarRotulo;

  int get _atual => etapaAtual.clamp(0, totalEtapas - 1);

  String? get _rotuloAtual {
    final lista = rotulos;
    if (lista == null || _atual >= lista.length) return null;
    return lista[_atual];
  }

  @override
  Widget build(BuildContext context) {
    final reduzido = _movimentoReduzido(context);
    final rotulo = _rotuloAtual;
    return Semantics(
      label:
          'Etapa ${_atual + 1} de $totalEtapas'
          '${rotulo == null ? '' : ': $rotulo'}',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mostrarRotulo) ...[
              Row(
                children: [
                  Text(
                    'Etapa ${_atual + 1} de $totalEtapas',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: corTexto.withValues(alpha: 0.75),
                    ),
                  ),
                  const Spacer(),
                  if (rotulo != null)
                    Text(
                      rotulo,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: corTexto,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            Row(
              children: [
                for (var i = 0; i < totalEtapas; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: AnimatedContainer(
                      duration: reduzido
                          ? Duration.zero
                          : FeedbackTurmoraTokens.duracaoTroca,
                      curve: Curves.easeOut,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i <= _atual ? corAtiva : corInativa,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Um jogador na tela de espera: quem já confirmou e quem falta.
class JogadorEsperaTurmora {
  const JogadorEsperaTurmora({
    required this.nome,
    required this.avatarId,
    required this.corId,
    required this.confirmado,
    this.voce = false,
  });

  final String nome;
  final String avatarId;
  final String corId;

  /// Verdadeiro = já confirmou/enviou (avatar aceso, com selo ✓).
  final bool confirmado;

  /// Marca o próprio jogador (rótulo "Você" sob o nome).
  final bool voce;
}

/// Frase-resumo da espera: "Faltam Ana e Bia", "Falta Ana",
/// "Faltam 4 pessoas" ou "Todo mundo confirmou!".
String resumoQuemFaltaTurmora(List<JogadorEsperaTurmora> jogadores) {
  final faltantes = [
    for (final jogador in jogadores)
      if (!jogador.confirmado) jogador.nome,
  ];
  if (faltantes.isEmpty) return 'Todo mundo confirmou!';
  if (faltantes.length == 1) return 'Falta ${faltantes.single}';
  if (faltantes.length == 2) {
    return 'Faltam ${faltantes[0]} e ${faltantes[1]}';
  }
  if (faltantes.length == 3) {
    return 'Faltam ${faltantes[0]}, ${faltantes[1]} e ${faltantes[2]}';
  }
  return 'Faltam ${faltantes.length} pessoas';
}

const ColorFilter _filtroApagado = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0,
]);

/// Espera "quem falta": avatares de todo mundo, **acesos com selo ✓
/// para quem confirmou e apagados (cinza, translúcidos) para quem
/// falta**, com a frase-resumo embaixo. Sem rolagem: quebra em linhas
/// com `Wrap` e cabe em pé e deitado.
class EsperaQuemFaltaTurmora extends StatelessWidget {
  const EsperaQuemFaltaTurmora({
    super.key,
    required this.jogadores,
    this.titulo = 'Esperando a turma…',
    this.corTitulo = const Color(0xFFFFF6E5),
    this.corDestaque = const Color(0xFF2ED3C6),
    this.tamanhoAvatar = 52,
    this.avatarBuilder,
  });

  final List<JogadorEsperaTurmora> jogadores;
  final String titulo;
  final Color corTitulo;

  /// Cor do selo ✓ e do resumo quando todo mundo confirmou.
  final Color corDestaque;
  final double tamanhoAvatar;

  /// Avatar customizado (ex.: com estilo completo). Sem ele, usa o
  /// [PlayerAvatar] padrão a partir de `avatarId`/`corId`.
  final Widget Function(JogadorEsperaTurmora jogador, double tamanho)?
  avatarBuilder;

  Widget _avatar(JogadorEsperaTurmora jogador) {
    final base =
        avatarBuilder?.call(jogador, tamanhoAvatar) ??
        PlayerAvatar(
          avatarId: jogador.avatarId,
          corId: jogador.corId,
          size: tamanhoAvatar,
          animado: false,
        );
    return AnimatedOpacity(
      duration: FeedbackTurmoraTokens.duracaoTroca,
      opacity: jogador.confirmado ? 1 : 0.38,
      child: jogador.confirmado
          ? base
          : ColorFiltered(colorFilter: _filtroApagado, child: base),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todosConfirmaram =
        jogadores.isNotEmpty && jogadores.every((j) => j.confirmado);
    return Semantics(
      label: '$titulo ${resumoQuemFaltaTurmora(jogadores)}',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: corTitulo,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final jogador in jogadores)
                  SizedBox(
                    width: tamanhoAvatar + 20,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            _avatar(jogador),
                            if (jogador.confirmado)
                              Positioned(
                                right: -4,
                                bottom: -4,
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: corDestaque,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: FeedbackTurmoraTokens.tinta,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: FeedbackTurmoraTokens.tinta,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          jogador.voce
                              ? '${jogador.nome} (você)'
                              : jogador.nome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: jogador.confirmado
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: corTitulo.withValues(
                              alpha: jogador.confirmado ? 1 : 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              resumoQuemFaltaTurmora(jogadores),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: todosConfirmaram
                    ? corDestaque
                    : corTitulo.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tamanho da comemoração, proporcional ao feito.
enum NivelComemoracaoTurmora {
  /// Acerto de rodada/confronto: confete leve e curto.
  pequena,

  /// Pódio, virada, rodada final ganha: confete cheio.
  media,

  /// Venceu a partida: chuva de confete + som de vitória.
  grande,
}

/// Quantidade de peças de confete de cada nível (vetorial, leve).
int quantidadeConfeteTurmora(NivelComemoracaoTurmora nivel) => switch (nivel) {
  NivelComemoracaoTurmora.pequena => 16,
  NivelComemoracaoTurmora.media => 40,
  NivelComemoracaoTurmora.grande => 84,
};

/// Regra proporcional combinada: venceu a partida = [grande] (com som
/// de vitória); pódio = [media]; qualquer outro acerto = [pequena].
NivelComemoracaoTurmora comemoracaoParaResultado({
  required bool venceuPartida,
  bool podio = false,
}) {
  if (venceuPartida) return NivelComemoracaoTurmora.grande;
  if (podio) return NivelComemoracaoTurmora.media;
  return NivelComemoracaoTurmora.pequena;
}

class _PecaConfete {
  const _PecaConfete({
    required this.x,
    required this.atraso,
    required this.deriva,
    required this.rotacao,
    required this.tamanho,
    required this.cor,
    required this.redonda,
  });

  /// Posição horizontal inicial (0..1 da largura).
  final double x;

  /// Atraso de entrada (0..0.35 do tempo total).
  final double atraso;
  final double deriva;
  final double rotacao;
  final double tamanho;
  final Color cor;
  final bool redonda;
}

class _ConfetePainter extends CustomPainter {
  const _ConfetePainter({required this.pecas, required this.progresso});

  final List<_PecaConfete> pecas;

  /// 0..1 do tempo da comemoração.
  final double progresso;

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()..style = PaintingStyle.fill;
    for (final peca in pecas) {
      final t = ((progresso - peca.atraso) / (1 - peca.atraso)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final y = -0.04 + t * 1.12;
      final x =
          peca.x +
          math.sin((t * 4 + peca.rotacao) * math.pi) * 0.02 +
          peca.deriva * t;
      final opacidade = t > 0.82 ? (1 - t) / 0.18 : 1.0;
      tinta.color = peca.cor.withValues(alpha: opacidade.clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x * size.width, y * size.height);
      canvas.rotate(peca.rotacao + t * 5);
      if (peca.redonda) {
        canvas.drawCircle(Offset.zero, peca.tamanho / 2, tinta);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: peca.tamanho,
            height: peca.tamanho * 0.55,
          ),
          tinta,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfetePainter oldDelegate) =>
      oldDelegate.progresso != progresso || oldDelegate.pecas != pecas;
}

/// Comemoração proporcional: confete vetorial desenhado em código
/// (sem imagem, sem pacote), título opcional entrando com escala e
/// som via [aoTocarSom] chamado **uma vez** ao aparecer — passe o som
/// curto na [NivelComemoracaoTurmora.pequena] e o som de vitória na
/// [NivelComemoracaoTurmora.grande].
///
/// Não captura toque (`IgnorePointer`): coloque por cima da tela de
/// resultado, com o conteúdo em [child] ou empilhado atrás. Com
/// redução de movimento, o confete fica parado (foto, sem queda) e o
/// título aparece sem escala.
class ComemoracaoTurmora extends StatefulWidget {
  const ComemoracaoTurmora({
    super.key,
    required this.nivel,
    this.titulo,
    this.subtitulo,
    this.child,
    this.cores = const [
      Color(0xFFFFC400),
      Color(0xFFFF2E88),
      Color(0xFF00C2C7),
      Color(0xFF7ED957),
      Color(0xFFFF7A1A),
      Color(0xFF3E7BFA),
    ],
    this.corTitulo = const Color(0xFFFFF6E5),
    this.aoTocarSom,
  });

  final NivelComemoracaoTurmora nivel;
  final String? titulo;
  final String? subtitulo;

  /// Conteúdo atrás da comemoração (ex.: a tela de resultado).
  final Widget? child;
  final List<Color> cores;
  final Color corTitulo;

  /// Som da comemoração, chamado uma vez ao aparecer.
  final SomCurtoTurmora? aoTocarSom;

  Duration get _duracao => switch (nivel) {
    NivelComemoracaoTurmora.pequena => const Duration(milliseconds: 1100),
    NivelComemoracaoTurmora.media => const Duration(milliseconds: 1900),
    NivelComemoracaoTurmora.grande => const Duration(milliseconds: 2800),
  };

  @override
  State<ComemoracaoTurmora> createState() => _ComemoracaoTurmoraState();
}

class _ComemoracaoTurmoraState extends State<ComemoracaoTurmora>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget._duracao,
  );
  late final List<_PecaConfete> _pecas = _gerarPecas();
  bool _somTocou = false;

  List<_PecaConfete> _gerarPecas() {
    // Semente fixa: a mesma chuva em todo aparelho e nos testes.
    final aleatorio = math.Random(42);
    final total = quantidadeConfeteTurmora(widget.nivel);
    final estreita = widget.nivel == NivelComemoracaoTurmora.pequena;
    return [
      for (var i = 0; i < total; i++)
        _PecaConfete(
          x: estreita
              ? 0.28 + aleatorio.nextDouble() * 0.44
              : aleatorio.nextDouble(),
          atraso: aleatorio.nextDouble() * 0.35,
          deriva: (aleatorio.nextDouble() - 0.5) * 0.08,
          rotacao: aleatorio.nextDouble() * math.pi,
          tamanho: 7 + aleatorio.nextDouble() * 7,
          cor: widget.cores[i % widget.cores.length],
          redonda: aleatorio.nextBool(),
        ),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_somTocou) return;
    _somTocou = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.aoTocarSom?.call();
      if (!_movimentoReduzido(context)) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduzido = _movimentoReduzido(context);
    final tamanhoTitulo = switch (widget.nivel) {
      NivelComemoracaoTurmora.pequena => 30.0,
      NivelComemoracaoTurmora.media => 40.0,
      NivelComemoracaoTurmora.grande => 52.0,
    };
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.child != null) widget.child!,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              // Redução de movimento: foto do confete no ar, sem queda.
              final progresso = reduzido ? 0.38 : _controller.value;
              final entradaTitulo = reduzido
                  ? 1.0
                  : Curves.easeOutBack.transform(
                      (_controller.value / 0.3).clamp(0.0, 1.0),
                    );
              return Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: _ConfetePainter(
                      pecas: _pecas,
                      progresso: progresso,
                    ),
                  ),
                  if (widget.titulo != null)
                    Center(
                      child: Transform.scale(
                        scale: 0.7 + 0.3 * entradaTitulo,
                        child: Opacity(
                          opacity: entradaTitulo.clamp(0.0, 1.0),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.titulo!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: tamanhoTitulo,
                                    fontWeight: FontWeight.w900,
                                    color: widget.corTitulo,
                                    shadows: const [
                                      Shadow(
                                        color: FeedbackTurmoraTokens.tinta,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                ),
                                if (widget.subtitulo != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    widget.subtitulo!,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: widget.corTitulo.withValues(
                                        alpha: 0.9,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Os nove jogos da Turmora, com nome criativo, subtítulo descritivo
/// e as cores-assinatura espelhadas da identidade de cada jogo.
///
/// Nome próprio (`JogoGuiaTurmora`) para não colidir com o
/// `JogoTurmora` das capas (`capa_jogo.dart`) quando uma tela importa
/// os dois arquivos; os valores são os mesmos nove jogos.
enum JogoGuiaTurmora {
  remate(
    id: 'remate',
    nome: 'REMATE',
    subtitulo: 'complete a frase',
    corDestaque: Color(0xFFFFC400),
    corPapel: Color(0xFFFFF6E5),
    corTinta: Color(0xFF1D1440),
  ),
  stop(
    id: 'stop',
    nome: 'STOP',
    subtitulo: 'categorias com a letra',
    corDestaque: Color(0xFFFFC83D),
    corPapel: Color(0xFFFFF8EB),
    corTinta: Color(0xFF1B2A5C),
  ),
  rabisco(
    id: 'rabisco',
    nome: 'RABISCO',
    subtitulo: 'desenho em cadeia',
    corDestaque: Color(0xFFE9B44C),
    corPapel: Color(0xFFF7ECD2),
    corTinta: Color(0xFF2B2620),
  ),
  farsante(
    id: 'farsante',
    nome: 'FARSANTE',
    subtitulo: 'quem está blefando?',
    corDestaque: Color(0xFFD9A441),
    corPapel: Color(0xFFEADFC2),
    corTinta: Color(0xFF241A10),
  ),
  corpoFala(
    id: 'corpo-fala',
    nome: 'CORPO FALA',
    subtitulo: 'mímica e palpite',
    corDestaque: Color(0xFFE3B341),
    corPapel: Color(0xFFF7EBD2),
    corTinta: Color(0xFF33200F),
  ),
  codinome(
    id: 'codinome',
    nome: 'CODINOME',
    subtitulo: 'descubra quem você é',
    corDestaque: Color(0xFFE9B44C),
    corPapel: Color(0xFFF6E7C8),
    corTinta: Color(0xFF20304A),
  ),
  devaneio(
    id: 'devaneio',
    nome: 'DEVANEIO',
    subtitulo: 'dica, carta e sonho',
    corDestaque: Color(0xFFF6C453),
    corPapel: Color(0xFFFFF3DC),
    corTinta: Color(0xFF221243),
  ),
  golpe(
    id: 'golpe',
    nome: 'GOLPE',
    subtitulo: 'blefe, moedas e poder',
    corDestaque: Color(0xFFF2C14E),
    corPapel: Color(0xFFFFF6E0),
    corTinta: Color(0xFF12241C),
  ),
  perfil(
    id: 'perfil',
    nome: 'PERFIL',
    subtitulo: 'só as cartas, um celular só',
    corDestaque: Color(0xFFD9A441),
    corPapel: Color(0xFFF7ECD2),
    corTinta: Color(0xFF22303F),
  );

  const JogoGuiaTurmora({
    required this.id,
    required this.nome,
    required this.subtitulo,
    required this.corDestaque,
    required this.corPapel,
    required this.corTinta,
  });

  /// Identificador estável (chave da marca de primeira vez).
  final String id;
  final String nome;
  final String subtitulo;
  final Color corDestaque;
  final Color corPapel;
  final Color corTinta;

  /// Aceita o [id] novo e os slugs antigos do app
  /// (`ultima-palavra`/`complete-a-frase`, `desenho`, `impostor`,
  /// `mimica`, `quem-sou-eu`), para integrar sem traduzir slug.
  static JogoGuiaTurmora? porSlug(String slug) => switch (slug) {
    'remate' ||
    'ultima-palavra' ||
    'complete-a-frase' => JogoGuiaTurmora.remate,
    'stop' => JogoGuiaTurmora.stop,
    'rabisco' || 'desenho' => JogoGuiaTurmora.rabisco,
    'farsante' || 'impostor' => JogoGuiaTurmora.farsante,
    'corpo-fala' || 'mimica' => JogoGuiaTurmora.corpoFala,
    'codinome' || 'quem-sou-eu' => JogoGuiaTurmora.codinome,
    'devaneio' => JogoGuiaTurmora.devaneio,
    'golpe' => JogoGuiaTurmora.golpe,
    'perfil' => JogoGuiaTurmora.perfil,
    _ => null,
  };
}

/// Um cartão do guia de primeira vez: ícone vetorial, título curto e
/// uma ou duas frases. Nada de parede de regras.
class CartaoGuiaTurmora {
  const CartaoGuiaTurmora({
    required this.icone,
    required this.titulo,
    required this.texto,
  });

  final IconData icone;
  final String titulo;
  final String texto;
}

/// Conteúdo curto do guia de primeira vez: **3 cartões por jogo**,
/// coerentes com as regras atuais de cada motor. O guia completo
/// continua sendo o "Como jogar" (`game_guide.dart`); aqui é só o
/// empurrão para a primeira partida.
const Map<JogoGuiaTurmora, List<CartaoGuiaTurmora>> guiaPrimeiraVezTurmora = {
  JogoGuiaTurmora.remate: [
    CartaoGuiaTurmora(
      icone: Icons.edit_note_rounded,
      titulo: 'Escreva o remate',
      texto:
          'Você recebe duas frases secretas e escreve o final mais '
          'engraçado. Outra pessoa tem a mesma frase — sem você saber quem.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.how_to_vote_rounded,
      titulo: 'Vote no confronto',
      texto:
          'Dois finais anônimos entram em cena e a turma vota no mais '
          'engraçado. Só depois os autores são revelados.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.emoji_events_rounded,
      titulo: 'Cada voto conta',
      texto:
          'Voto recebido vira ponto e vencer o confronto dá bônus. '
          'Perdeu, mas recebeu votos? Pontua também.',
    ),
  ],
  JogoGuiaTurmora.stop: [
    CartaoGuiaTurmora(
      icone: Icons.abc_rounded,
      titulo: 'Letra e categorias',
      texto:
          'A roleta sorteia a letra e mostra as categorias da rodada. '
          'Leia com calma: o relógio só corre depois do seu toque.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.edit_rounded,
      titulo: 'Preencha e aperte STOP',
      texto:
          'Uma resposta com a letra para cada categoria. Preencheu '
          'tudo? Aperte STOP — a turma tem uma graça curta e as suas '
          'respostas travam.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.fact_check_rounded,
      titulo: 'A turma valida',
      texto:
          'Resposta que só você deu vale mais; repetida vale menos. '
          'Quem deu o STOP ganha bônus.',
    ),
  ],
  JogoGuiaTurmora.rabisco: [
    CartaoGuiaTurmora(
      icone: Icons.lightbulb_rounded,
      titulo: 'Escolha um tema',
      texto:
          'Cada jogador começa uma corrente: escolha um dos temas '
          'sorteados ou escreva o seu. Enviou, travou.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.palette_rounded,
      titulo: 'Desenhe e palpite',
      texto:
          'As correntes giram: você desenha o tema que recebeu e '
          'palpita o desenho de outra pessoa, sem ver o original.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.visibility_rounded,
      titulo: 'A corrente se revela',
      texto:
          'Tema, desenho, palpite, desenho… passo a passo. No fim, '
          'vote no desenho ou palpite mais engraçado.',
    ),
  ],
  JogoGuiaTurmora.farsante: [
    CartaoGuiaTurmora(
      icone: Icons.theater_comedy_rounded,
      titulo: 'Um de vocês blefa',
      texto:
          'Todo mundo vê a palavra secreta, menos o farsante — que só '
          'vê a categoria, se a dica estiver ligada. Pode ser você!',
    ),
    CartaoGuiaTurmora(
      icone: Icons.record_voice_over_rounded,
      titulo: 'Uma pista por vez',
      texto:
          'Escreva uma palavra de pista: específica para quem sabe, '
          'vaga para quem não sabe. Nada de entregar a palavra.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.search_rounded,
      titulo: 'Discuta e vote',
      texto:
          'Quem parecia não saber de nada? Vote no suspeito. Pego, o '
          'farsante ainda pode chutar a palavra e roubar os pontos.',
    ),
  ],
  JogoGuiaTurmora.corpoFala: [
    CartaoGuiaTurmora(
      icone: Icons.directions_run_rounded,
      titulo: 'Atue sem falar',
      texto:
          'Na sua vez, só você vê a palavra. Toque em começar quando '
          'estiver pronto e atue — sem falar nem escrever no ar.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.keyboard_rounded,
      titulo: 'A turma digita',
      texto:
          'Os palpites chegam ao vivo e o primeiro acerto encerra a '
          'vez na hora. Travou? Dá para passar, com limite.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.emoji_events_rounded,
      titulo: 'Pontos para os dois',
      texto:
          'Quem acerta leva pontos com bônus de velocidade, e o ator '
          'também pontua. A última volta vale o dobro.',
    ),
  ],
  JogoGuiaTurmora.codinome: [
    CartaoGuiaTurmora(
      icone: Icons.badge_rounded,
      titulo: 'Todos veem, menos você',
      texto:
          'Sua identidade secreta aparece na tela de todo mundo — na '
          'sua, só um ???. As dos outros você vê.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.question_answer_rounded,
      titulo: 'Pergunte sim ou não',
      texto:
          'Na sua vez, uma pergunta de sim ou não — ou arrisque o '
          'palpite de quem você é. Errou, perde a vez.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.military_tech_rounded,
      titulo: 'Poucas perguntas, mais pontos',
      texto:
          'Comece dividindo o mundo no meio: ser vivo? humano? de '
          'verdade? Depois afunile.',
    ),
  ],
  JogoGuiaTurmora.devaneio: [
    CartaoGuiaTurmora(
      icone: Icons.auto_awesome_rounded,
      titulo: 'O narrador dá a dica',
      texto:
          'Ele escolhe uma carta ilustrada da mão e inventa uma '
          'dica para ela: palavra, frase ou verso.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.style_rounded,
      titulo: 'Cada um põe uma isca',
      texto:
          'Escolha da sua mão a carta que melhor combina com a '
          'dica. As cartas vão para a mesa embaralhadas, sem dono.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.nightlight_round,
      titulo: 'Nem óbvia, nem impossível',
      texto:
          'Se alguns acharem, narrador e acertadores ganham +3. '
          'Todo mundo ou ninguém: o narrador fica sem ponto.',
    ),
  ],
  JogoGuiaTurmora.golpe: [
    CartaoGuiaTurmora(
      icone: Icons.style_rounded,
      titulo: 'Dois papéis secretos',
      texto:
          'Você recebe duas influências escondidas e moedas. '
          'Perdeu as duas, saiu da mesa.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.theater_comedy_rounded,
      titulo: 'Alegue — ou blefe',
      texto:
          'Especule, roube, derrube: você pode alegar qualquer '
          'papel, tenha ele ou não. A turma pode contestar.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.account_balance_rounded,
      titulo: 'Sete moedas, um golpe',
      texto:
          'Junte 7 moedas e derrube uma influência sem contestação. '
          'Com 10, o golpe é obrigatório.',
    ),
  ],
  JogoGuiaTurmora.perfil: [
    CartaoGuiaTurmora(
      icone: Icons.phone_android_rounded,
      titulo: 'Um celular só',
      texto:
          'Passe o celular para quem vai ler. O app é só o '
          'baralho; os pontos ficam no tabuleiro de vocês.',
    ),
    CartaoGuiaTurmora(
      icone: Icons.lightbulb_rounded,
      titulo: 'Dica por dica',
      texto:
          'Você vê tudo: categoria, resposta e as 20 dicas. '
          'Quem souber, grita: pessoa, lugar, coisa ou ano?',
    ),
    CartaoGuiaTurmora(
      icone: Icons.emoji_events_rounded,
      titulo: 'Menos dicas, mais pontos',
      texto:
          'Acertar na dica 1 vale 10; na dica 20, vale 1. '
          'Revele a resposta e passe para o próximo leitor.',
    ),
  ],
};

/// Marca de "já viu o guia" por jogo, no `SharedPreferences`.
///
/// A chave carrega a versão do guia (`v1`): se um dia o conteúdo mudar
/// de verdade, subir a versão faz o guia reaparecer uma vez.
abstract final class PrimeiraVezTurmora {
  static const String _prefixo = 'turmora.guiaPrimeiraVez.v1.';

  /// Chave persistida do [jogo].
  static String chave(JogoGuiaTurmora jogo) => '$_prefixo${jogo.id}';

  static Future<bool> jaViu(
    JogoGuiaTurmora jogo, {
    SharedPreferences? prefs,
  }) async {
    final preferencias = prefs ?? await SharedPreferences.getInstance();
    return preferencias.getBool(chave(jogo)) ?? false;
  }

  static Future<bool> deveMostrar(
    JogoGuiaTurmora jogo, {
    SharedPreferences? prefs,
  }) async => !await jaViu(jogo, prefs: prefs);

  static Future<void> marcarVisto(
    JogoGuiaTurmora jogo, {
    SharedPreferences? prefs,
  }) async {
    final preferencias = prefs ?? await SharedPreferences.getInstance();
    await preferencias.setBool(chave(jogo), true);
  }

  /// Apaga a marca de um jogo (ex.: "rever o guia" nas configurações).
  static Future<void> limpar(
    JogoGuiaTurmora jogo, {
    SharedPreferences? prefs,
  }) async {
    final preferencias = prefs ?? await SharedPreferences.getInstance();
    await preferencias.remove(chave(jogo));
  }

  /// Apaga as marcas dos nove jogos.
  static Future<void> limparTodos({SharedPreferences? prefs}) async {
    final preferencias = prefs ?? await SharedPreferences.getInstance();
    for (final jogo in JogoGuiaTurmora.values) {
      await preferencias.remove(chave(jogo));
    }
  }
}

/// Guia de primeira vez no fluxo: 3 cartões curtos, **um por vez**,
/// "Pular" sempre visível no topo, barra de etapas discreta e o botão
/// principal sempre embaixo ("Entendi, próximo" → "Bora jogar!").
///
/// Concluir **ou pular** marca o jogo como visto
/// ([PrimeiraVezTurmora.marcarVisto]) — pular não pode fazer o guia
/// voltar a cada partida. Para rever, use [PrimeiraVezTurmora.limpar]
/// ou force com [mostrarGuiaPrimeiraVezTurmora].
class GuiaPrimeiraVezTurmora extends StatefulWidget {
  const GuiaPrimeiraVezTurmora({
    super.key,
    required this.jogo,
    required this.onConcluir,
    this.onPular,
    this.aoTocarSom,
    this.corFundo = const Color(0xFF2B1055),
    this.corTexto = const Color(0xFFFFF6E5),
  });

  final JogoGuiaTurmora jogo;

  /// Chamado ao terminar o último cartão (já marcado como visto).
  final VoidCallback onConcluir;

  /// Chamado ao pular (já marcado como visto). Sem ele, usa
  /// [onConcluir].
  final VoidCallback? onPular;

  /// Som curto dos toques do guia.
  final SomCurtoTurmora? aoTocarSom;

  final Color corFundo;
  final Color corTexto;

  @override
  State<GuiaPrimeiraVezTurmora> createState() => _GuiaPrimeiraVezTurmoraState();
}

class _GuiaPrimeiraVezTurmoraState extends State<GuiaPrimeiraVezTurmora> {
  int _cartao = 0;
  bool _terminando = false;

  List<CartaoGuiaTurmora> get _cartoes => guiaPrimeiraVezTurmora[widget.jogo]!;

  bool get _ultimo => _cartao >= _cartoes.length - 1;

  Future<void> _terminar({required bool pulou}) async {
    if (_terminando) return;
    _terminando = true;
    await PrimeiraVezTurmora.marcarVisto(widget.jogo);
    if (!mounted) return;
    if (pulou && widget.onPular != null) {
      widget.onPular!.call();
    } else {
      widget.onConcluir();
    }
  }

  void _avancar() {
    if (_ultimo) {
      unawaited(_terminar(pulou: false));
    } else {
      setState(() => _cartao++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final jogo = widget.jogo;
    final cartao = _cartoes[_cartao];
    final reduzido = _movimentoReduzido(context);
    return Container(
      decoration: BoxDecoration(
        color: widget.corFundo,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: jogo.corDestaque, width: 2.5),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Chip flexível: em tela estreita ele encolhe com
              // reticências e o "Pular" nunca sai da tela.
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: jogo.corDestaque,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${jogo.nome} · primeira vez',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: jogo.corTinta,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Pular sempre visível, em todos os cartões.
              TextButton.icon(
                onPressed: () => unawaited(_terminar(pulou: true)),
                icon: const Icon(Icons.skip_next_rounded, size: 20),
                label: const Text(
                  'Pular',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: widget.corTexto,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          BarraEtapasTurmora(
            etapaAtual: _cartao,
            totalEtapas: _cartoes.length,
            corAtiva: jogo.corDestaque,
            corTexto: widget.corTexto,
          ),
          const SizedBox(height: 14),
          // Loose: o cartão usa só a altura dele (sem esticar o
          // guia até o teto), mas encolhe se a tela deitada apertar.
          Flexible(
            fit: FlexFit.loose,
            child: LayoutBuilder(
              builder: (context, constraints) => FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: math.min(440, constraints.maxWidth),
                  child: AnimatedSwitcher(
                    duration: reduzido
                        ? Duration.zero
                        : FeedbackTurmoraTokens.duracaoTroca,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: reduzido
                          ? child
                          : SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0.06, 0),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                    ),
                    child: Container(
                      key: ValueKey<int>(_cartao),
                      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                      decoration: BoxDecoration(
                        color: jogo.corPapel,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: FeedbackTurmoraTokens.tinta,
                          width: 2.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: FeedbackTurmoraTokens.tinta,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: jogo.corDestaque,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: FeedbackTurmoraTokens.tinta,
                                width: 2.5,
                              ),
                            ),
                            child: Icon(
                              cartao.icone,
                              size: 34,
                              color: jogo.corTinta,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            cartao.titulo,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: jogo.corTinta,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            cartao.texto,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                              color: jogo.corTinta.withValues(alpha: 0.85),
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
          const SizedBox(height: 16),
          Row(
            children: [
              if (_cartao > 0)
                _BotaoRedondoTurmora(
                  icone: Icons.arrow_back_rounded,
                  rotuloSemantico: 'Voltar',
                  onPressed: () => setState(() => _cartao--),
                  corFundo: jogo.corPapel,
                  corIcone: jogo.corTinta,
                  aoTocarSom: widget.aoTocarSom,
                )
              else
                const SizedBox(
                  width: FeedbackTurmoraTokens.diametroBotaoRedondo,
                  height: FeedbackTurmoraTokens.diametroBotaoRedondo,
                ),
              const SizedBox(width: FeedbackTurmoraTokens.respiroRodape),
              Expanded(
                child: BotaoPrincipalTurmora(
                  rotulo: _ultimo ? 'Bora jogar!' : 'Entendi, próximo',
                  icone: _ultimo
                      ? Icons.play_arrow_rounded
                      : Icons.arrow_forward_rounded,
                  corFundo: jogo.corDestaque,
                  corTexto: jogo.corTinta,
                  aoTocarSom: widget.aoTocarSom,
                  onPressed: _avancar,
                ),
              ),
              // Reserva simétrica: o principal fica no mesmo lugar
              // com ou sem o voltar, como no RodapeTurmora.
              const SizedBox(
                width:
                    FeedbackTurmoraTokens.respiroRodape +
                    FeedbackTurmoraTokens.diametroBotaoRedondo,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mostra o guia de primeira vez do [jogo] **só se ainda não foi
/// visto** (ou sempre, com [forcar] — ex.: botão "como jogar" rápido).
///
/// Retorna `true` se o guia foi mostrado. Uso típico ao abrir o jogo,
/// antes de criar/entrar na sala:
///
/// ```dart
/// await mostrarGuiaPrimeiraVezTurmora(context, JogoGuiaTurmora.remate,
///     aoTocarSom: () => som.tocarCurto());
/// ```
Future<bool> mostrarGuiaPrimeiraVezTurmora(
  BuildContext context,
  JogoGuiaTurmora jogo, {
  bool forcar = false,
  SomCurtoTurmora? aoTocarSom,
}) async {
  if (!forcar && await PrimeiraVezTurmora.jaViu(jogo)) return false;
  if (!context.mounted) return false;
  await showDialog<void>(
    context: context,
    // A saída é o "Pular" (sempre visível) ou concluir: tocar fora
    // não fecha sem marcar como visto.
    barrierDismissible: false,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.94,
        ),
        child: GuiaPrimeiraVezTurmora(
          jogo: jogo,
          aoTocarSom: aoTocarSom,
          onConcluir: () => Navigator.of(dialogContext).pop(),
          onPular: () => Navigator.of(dialogContext).pop(),
        ),
      ),
    ),
  );
  return true;
}
