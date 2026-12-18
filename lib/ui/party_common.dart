/// Componentes visuais compartilhados dos jogos de festa da
/// Turmora (Desenho, Impostor, Mímica, Quem sou eu?).
///
/// Padrão do Cainã (2026-12-17): tela inteira, cards coloridos com
/// borda e sombra dura, títulos com personalidade, uma decisão por
/// vez, explicação por etapas avançando só no toque, tempo só na
/// hora de responder e o resto esperando todo mundo confirmar.
/// Telas deitadas cabem inteiras sem rolagem nem corte.
library;

import 'package:flutter/services.dart'
    show DeviceOrientation, SystemChrome;
import 'package:material_ui/material_ui.dart';

import '../services/sound_service.dart';
import 'brand.dart';
import 'motion.dart';
import 'player_avatar.dart';
import 'sound_control.dart';
import 'party_identity.dart';

export 'party_identity.dart';

// ---------------------------------------------------------------------------
// Leitura tolerante da visão (a rede pode entregar num/String/Map)
// ---------------------------------------------------------------------------

String pvStr(Object? value, [String fallback = '']) =>
    value is String && value.isNotEmpty ? value : fallback;

int pvInt(Object? value, [int fallback = 0]) =>
    value is num ? value.round() : fallback;

bool pvBool(Object? value) => value == true;

Map<String, Object?> pvMap(Object? value) =>
    value is Map ? value.map((k, v) => MapEntry(k.toString(), v)) : const {};

List<Map<String, Object?>> pvMapList(Object? value) => value is List
    ? [
        for (final item in value)
          if (item is Map) pvMap(item),
      ]
    : const [];

List<String> pvStrList(Object? value) => value is List
    ? [for (final item in value) if (item is String) item]
    : const [];

/// Avatar id a partir do índice de personagem da visão (ou do id).
String pvAvatarId(Map<String, Object?> jogador) {
  final personagem = jogador['personagem'];
  if (personagem is num) {
    final i = personagem.round();
    if (i >= 0 && i < playerAvatarOptions.length) {
      return playerAvatarOptions[i].id;
    }
  }
  return pvStr(jogador['avatarId'], playerAvatarOptions.first.id);
}

String pvCorId(Map<String, Object?> jogador) {
  final cor = jogador['cor'];
  if (cor is num) {
    final i = cor.round();
    if (i >= 0 && i < playerColorOptions.length) {
      return playerColorOptions[i].id;
    }
  }
  return pvStr(jogador['corId'], playerColorOptions.first.id);
}

// ---------------------------------------------------------------------------
// Orientação
// ---------------------------------------------------------------------------

/// Pede a orientação da fase ao sistema (em pé para explicar e
/// responder/digitar; deitado para apresentar e votar).
void partyAplicarOrientacao(bool deitada) {
  SystemChrome.setPreferredOrientations(
    deitada
        ? const [
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ]
        : const [DeviceOrientation.portraitUp],
  );
}

/// Pílula discreta pedindo para girar; some quando já girou e nunca
/// cobre o conteúdo (fica embaixo, sem bloquear toque).
class PartyAvisoGirar extends StatelessWidget {
  const PartyAvisoGirar({super.key, required this.querDeitada});

  final bool querDeitada;

  @override
  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    final deitada = tamanho.width > tamanho.height;
    final visivel = querDeitada != deitada;
    final skin = partyArtTokens(
      PartyIdentityScope.maybeOf(context) ?? PartyArtStyle.standard,
    );
    return Positioned(
      left: 0,
      right: 0,
      bottom: 14,
      child: IgnorePointer(
        child: AnimatedOpacity(
          duration: TurmoraMotion.swap,
          opacity: visivel ? 1 : 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: skin.surface,
                borderRadius: BorderRadius.circular(skin.buttonRadius),
                border: Border.all(color: skin.accent, width: 2.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    querDeitada
                        ? Icons.stay_current_landscape_rounded
                        : Icons.stay_current_portrait_rounded,
                    size: 18,
                    color: skin.accent,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    querDeitada ? 'Vire o celular deitado' : 'Vire o celular em pé',
                    style: const TextStyle(
                      color: TurmoraColors.paper,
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
    );
  }
}

// ---------------------------------------------------------------------------
// Peças básicas
// ---------------------------------------------------------------------------

BoxShadow partySombraDura(Color cor, [double deslocamento = 4]) =>
    BoxShadow(color: cor, offset: Offset(deslocamento, deslocamento));

/// Card colorido com borda grossa e sombra dura (identidade da casa).
class PartyCard extends StatelessWidget {
  const PartyCard({
    super.key,
    required this.child,
    this.cor = TurmoraColors.paper,
    this.borda = TurmoraColors.ink,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
  });

  final Widget child;
  final Color cor;
  final Color borda;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final skin = partyArtTokens(
      PartyIdentityScope.maybeOf(context) ?? PartyArtStyle.standard,
    );
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: cor == TurmoraColors.paper ? skin.card : cor,
        borderRadius: BorderRadius.circular(skin.cardRadius),
        border: Border.all(
          color: borda == TurmoraColors.ink ? skin.outline : borda,
          width: 2.5,
        ),
        boxShadow: [partySombraDura(skin.shadow)],
      ),
      child: child,
    );
    if (onTap == null) return card;
    return TurmoraPressable(
      scale: 0.98,
      child: GestureDetector(onTap: onTap, child: card),
    );
  }
}

/// Botão grande do jogo (cor cheia, borda e sombra dura).
class PartyButton extends StatelessWidget {
  const PartyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.cor = TurmoraColors.yellow,
    this.corTexto = TurmoraColors.ink,
    this.icone,
    this.compacto = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color cor;
  final Color corTexto;
  final IconData? icone;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final skin = partyArtTokens(
      PartyIdentityScope.maybeOf(context) ?? PartyArtStyle.standard,
    );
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
              borderRadius: BorderRadius.circular(skin.buttonRadius),
              border: Border.all(color: skin.outline, width: 2.5),
              boxShadow: [partySombraDura(skin.shadow, 3)],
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
                    label,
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

/// Título de etapa com personalidade (letra grande, cor do jogo).
class PartyTitulo extends StatelessWidget {
  const PartyTitulo(this.texto, {super.key, this.cor = TurmoraColors.paper, this.tamanho = 27});

  final String texto;
  final Color cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final skin = partyArtTokens(
      PartyIdentityScope.maybeOf(context) ?? PartyArtStyle.standard,
    );
    return Text(
      texto,
      style: TextStyle(
        color: cor,
        fontSize: tamanho,
        height: 1.12,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.5,
        shadows: [Shadow(color: skin.headingGlow, offset: const Offset(2, 2))],
      ),
    );
  }
}

/// Escolha única em fileira de chips grandes.
class PartyEscolha extends StatelessWidget {
  const PartyEscolha({
    super.key,
    required this.opcoes,
    required this.selecionada,
    required this.onEscolher,
    this.cor = TurmoraColors.yellow,
  });

  /// (id, rótulo) de cada opção.
  final List<(String, String)> opcoes;
  final String selecionada;
  final void Function(String id) onEscolher;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final skin = partyArtTokens(
      PartyIdentityScope.maybeOf(context) ?? PartyArtStyle.standard,
    );
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (id, rotulo) in opcoes)
          TurmoraPressable(
            scale: 0.95,
            child: GestureDetector(
              onTap: () {
                ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                onEscolher(id);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: id == selecionada ? cor : TurmoraColors.surface,
                  borderRadius: BorderRadius.circular(skin.buttonRadius),
                  border: Border.all(
                    color: id == selecionada ? skin.outline : TurmoraColors.border,
                    width: 2.5,
                  ),
                  boxShadow: id == selecionada
                      ? [partySombraDura(skin.shadow, 3)]
                      : const [],
                ),
                child: Text(
                  rotulo,
                  style: TextStyle(
                    color: id == selecionada ? TurmoraColors.ink : TurmoraColors.paper,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Liga/desliga com rótulo e explicação curta.
class PartyInterruptor extends StatelessWidget {
  const PartyInterruptor({
    super.key,
    required this.titulo,
    required this.descricao,
    required this.ligado,
    required this.onMudar,
    this.cor = TurmoraColors.mint,
  });

  final String titulo;
  final String descricao;
  final bool ligado;
  final void Function(bool valor) onMudar;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final skin = partyArtTokens(
      PartyIdentityScope.maybeOf(context) ?? PartyArtStyle.standard,
    );
    return GestureDetector(
      onTap: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
        onMudar(!ligado);
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
        decoration: BoxDecoration(
          color: skin.surface,
          borderRadius: BorderRadius.circular(skin.cardRadius),
          border: Border.all(color: skin.outline.withValues(alpha: 0.55), width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    descricao,
                    style: const TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 12.5,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AnimatedContainer(
              duration: TurmoraMotion.swap,
              width: 54,
              height: 31,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: ligado ? cor : TurmoraColors.backgroundLight,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: TurmoraColors.ink, width: 2),
              ),
              alignment: ligado ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 23,
                height: 23,
                decoration: const BoxDecoration(
                  color: TurmoraColors.paper,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Avatar + nome (com selo opcional de confirmado/pronto).
class PartyJogadorChip extends StatelessWidget {
  const PartyJogadorChip({
    super.key,
    required this.jogador,
    this.tamanho = 40,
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
      opacity: apagado ? 0.45 : 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              PlayerAvatar(
                avatarId: pvAvatarId(jogador),
                corId: pvCorId(jogador),
                size: tamanho,
              ),
              if (confirmado)
                Positioned(
                  right: -3,
                  bottom: -3,
                  child: Container(
                    width: tamanho * 0.42,
                    height: tamanho * 0.42,
                    decoration: BoxDecoration(
                      color: TurmoraColors.mint,
                      shape: BoxShape.circle,
                      border: Border.all(color: TurmoraColors.ink, width: 1.8),
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: tamanho * 0.3,
                      color: TurmoraColors.ink,
                    ),
                  ),
                ),
            ],
          ),
          if (mostrarNome) ...[
            const SizedBox(height: 3),
            SizedBox(
              width: tamanho + 22,
              child: Text(
                pvStr(jogador['nome']),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: TurmoraColors.paper,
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

/// Barra de confirmação: quem já confirmou + botão para confirmar.
/// A etapa só passa quando todo mundo confirmar (regra da casa).
class PartyConfirmBar extends StatelessWidget {
  const PartyConfirmBar({
    super.key,
    required this.jogadores,
    required this.confirmados,
    required this.euConfirmei,
    required this.onConfirmar,
    this.rotulo = 'Pronto, pode passar',
    this.cor = TurmoraColors.mint,
    this.compacto = false,
  });

  final List<Map<String, Object?>> jogadores;
  final List<String> confirmados;
  final bool euConfirmei;
  final VoidCallback onConfirmar;
  final String rotulo;
  final Color cor;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final faltam = jogadores
        .where((j) => j['conectado'] != false && !confirmados.contains(pvStr(j['id'])))
        .length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final jogador in jogadores)
              PartyJogadorChip(
                jogador: jogador,
                tamanho: compacto ? 30 : 38,
                confirmado: confirmados.contains(pvStr(jogador['id'])),
                apagado: jogador['conectado'] == false,
              ),
          ],
        ),
        SizedBox(height: compacto ? 8 : 12),
        if (euConfirmei)
          Text(
            faltam == 0
                ? 'Todo mundo confirmou!'
                : 'Esperando ${faltam == 1 ? 'mais 1 pessoa' : 'mais $faltam pessoas'} confirmar…',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TurmoraColors.muted,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          )
        else
          PartyButton(
            label: rotulo,
            icone: Icons.arrow_forward_rounded,
            cor: cor,
            compacto: compacto,
            onPressed: onConfirmar,
          ),
      ],
    );
  }
}

/// Cronômetro simples (só nas etapas de responder).
class PartyCronometro extends StatelessWidget {
  const PartyCronometro({
    super.key,
    required this.segundos,
    required this.total,
    this.cor = TurmoraColors.yellow,
  });

  final int segundos;
  final int total;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final skin = partyArtTokens(
      PartyIdentityScope.maybeOf(context) ?? PartyArtStyle.standard,
    );
    final fracao = total <= 0 ? 0.0 : (segundos / total).clamp(0.0, 1.0);
    final urgente = segundos <= 10;
    final corAtiva = cor == TurmoraColors.yellow ? skin.accent : cor;
    return Row(
      children: [
        Icon(
          Icons.timer_rounded,
          size: 18,
          color: urgente ? TurmoraColors.coral : corAtiva,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: fracao,
              minHeight: 8,
              color: urgente ? TurmoraColors.coral : corAtiva,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
            ),
          ),
        ),
        const SizedBox(width: 9),
        Text(
          '${segundos}s',
          style: TextStyle(
            color: urgente ? TurmoraColors.coral : TurmoraColors.paper,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

/// Placar da rodada/partida (lista ordenada da visão).
class PartyPlacar extends StatelessWidget {
  const PartyPlacar({
    super.key,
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
    final skin = partyArtTokens(
      PartyIdentityScope.maybeOf(context) ?? PartyArtStyle.standard,
    );
    return Column(
      children: [
        for (var i = 0; i < placar.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: compacto ? 6 : 9),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: compacto ? 7 : 10,
              ),
              decoration: BoxDecoration(
                color: pvStr(placar[i]['id']) == meuId
                    ? skin.accent
                    : skin.surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: pvStr(placar[i]['id']) == meuId
                      ? skin.outline
                      : TurmoraColors.border,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 30,
                    child: Text(
                      '${pvInt(placar[i]['posicao'], i + 1)}º',
                      style: TextStyle(
                        color: pvStr(placar[i]['id']) == meuId
                            ? skin.outline
                            : TurmoraColors.muted,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  PlayerAvatar(
                    avatarId: pvAvatarId(placar[i]),
                    corId: pvCorId(placar[i]),
                    size: compacto ? 32 : 38,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      pvStr(placar[i]['nome']),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: pvStr(placar[i]['id']) == meuId
                            ? skin.outline
                            : TurmoraColors.paper,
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
                          color: TurmoraColors.mint,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  Text(
                    '${pvInt(placar[i]['pontos'])} pts',
                    style: TextStyle(
                      color: pvStr(placar[i]['id']) == meuId
                          ? skin.outline
                          : TurmoraColors.paper,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Pódio final com revanche (anfitrião) e voltar.
class PartyPodio extends StatelessWidget {
  const PartyPodio({
    super.key,
    required this.placar,
    required this.meuId,
    required this.isHost,
    required this.onRevanche,
    required this.onSair,
    this.titulo = 'Fim da partida!',
  });

  final List<Map<String, Object?>> placar;
  final String meuId;
  final bool isHost;
  final VoidCallback onRevanche;
  final VoidCallback onSair;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    final skin = partyArtTokens(
      PartyIdentityScope.maybeOf(context) ?? PartyArtStyle.standard,
    );
    final vencedor = placar.isEmpty ? const <String, Object?>{} : placar.first;
    final euVenci = pvStr(vencedor['id']) == meuId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.emoji_events_rounded, size: 54, color: skin.accent),
        const SizedBox(height: 10),
        PartyTitulo(titulo, tamanho: 30),
        const SizedBox(height: 6),
        Text(
          euVenci
              ? 'Você venceu! A turma que se cuide na revanche.'
              : '${pvStr(vencedor['nome'])} venceu com ${pvInt(vencedor['pontos'])} pontos.',
          style: const TextStyle(
            color: TurmoraColors.muted,
            fontSize: 15,
            height: 1.35,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 20),
        PartyPlacar(placar: placar, meuId: meuId, mostrarRodada: false),
        const SizedBox(height: 14),
        if (isHost)
          PartyButton(
            label: 'Revanche!',
            icone: Icons.replay_rounded,
            cor: TurmoraColors.coral,
            corTexto: TurmoraColors.paper,
            onPressed: onRevanche,
          )
        else
          const Text(
            'Esperando o anfitrião decidir a revanche…',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: TurmoraColors.muted,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        const SizedBox(height: 12),
        PartyButton(
          label: 'Voltar ao catálogo',
          icone: Icons.home_rounded,
          cor: TurmoraColors.surface,
          corTexto: TurmoraColors.paper,
          onPressed: onSair,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Explicação por etapas (só avança no toque)
// ---------------------------------------------------------------------------

/// Uma etapa da explicação da rodada.
class PartyPasso {
  const PartyPasso({required this.icone, required this.titulo, required this.texto});

  final IconData icone;
  final String titulo;
  final String texto;
}

/// Tela inteira de explicação: um passo por vez, toque para seguir.
/// Sem relógio — a rodada só começa quando a pessoa terminar de ler.
class PartyExplicacao extends StatefulWidget {
  const PartyExplicacao({
    super.key,
    required this.titulo,
    required this.passos,
    required this.cor,
    required this.onDone,
    this.rotuloFinal = 'Entendi, vamos jogar!',
    this.artStyle,
  });

  final String titulo;
  final List<PartyPasso> passos;
  final Color cor;
  final VoidCallback onDone;
  final String rotuloFinal;
  final PartyArtStyle? artStyle;

  @override
  State<PartyExplicacao> createState() => _PartyExplicacaoState();
}

class _PartyExplicacaoState extends State<PartyExplicacao> {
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
    final style = widget.artStyle ??
        PartyIdentityScope.maybeOf(context) ??
        PartyArtStyle.standard;
    final skin = partyArtTokens(style);
    return PartyIdentityBackground(
      style: style,
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.titulo.toUpperCase(),
                      style: TextStyle(
                        color: widget.cor,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ),
                  const BotaoDeSom(tamanho: 32),
                ],
              ),
              const Spacer(),
              TurmoraAnimatedSwap(
                child: KeyedSubtree(
                  key: ValueKey(_passo),
                  child: Column(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: widget.cor,
                          shape: BoxShape.circle,
                          border: Border.all(color: skin.outline, width: 3),
                          boxShadow: [partySombraDura(skin.shadow, 5)],
                        ),
                        child: Icon(passo.icone, size: 48, color: skin.outline),
                      ),
                      const SizedBox(height: 26),
                      PartyTitulo(passo.titulo, tamanho: 29),
                      const SizedBox(height: 12),
                      Text(
                        passo.texto,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 16.5,
                          height: 1.45,
                          fontWeight: FontWeight.w700,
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
                      width: i == _passo ? 22 : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i == _passo ? widget.cor : skin.track,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              PartyButton(
                label: ultimo ? widget.rotuloFinal : 'Continuar',
                icone: Icons.arrow_forward_rounded,
                cor: widget.cor,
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
// Configuração do anfitrião por etapas
// ---------------------------------------------------------------------------

/// Casca da tela de configuração de um jogo: capa no topo, etapas
/// uma de cada vez (uma decisão por tela) e, no resumo, os botões
/// criar sala / jogar sozinho / entrar na sala.
class PartySetupShell extends StatelessWidget {
  const PartySetupShell({
    super.key,
    required this.nome,
    required this.capa,
    required this.cor,
    required this.etapas,
    required this.etapaAtual,
    required this.onEtapa,
    required this.child,
    required this.onCriarSala,
    required this.onSolo,
    required this.onEntrar,
    required this.onComoJogar,
    this.criarSalaHabilitado = true,
    this.aviso,
    this.artStyle = PartyArtStyle.standard,
  });

  final String nome;
  final String capa;
  final Color cor;
  final List<String> etapas;
  final int etapaAtual;
  final void Function(int etapa) onEtapa;
  final Widget child;
  final VoidCallback onCriarSala;
  final VoidCallback onSolo;
  final VoidCallback onEntrar;
  final VoidCallback onComoJogar;
  final bool criarSalaHabilitado;
  final String? aviso;
  final PartyArtStyle artStyle;

  bool get _ultima => etapaAtual >= etapas.length - 1;

  @override
  Widget build(BuildContext context) {
    final skin = partyArtTokens(artStyle);
    return Scaffold(
      backgroundColor: skin.backgroundBottom,
      body: PartyIdentityBackground(
        style: artStyle,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Capa de cartaz com símbolo e acabamento próprios do jogo.
              Container(
                height: 176,
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(skin.heroRadius),
                  border: Border.all(color: skin.accent, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: skin.shadow.withValues(alpha: 0.48),
                      offset: const Offset(4, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(skin.heroRadius - 2),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(capa, fit: BoxFit.cover),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [skin.heroTop, skin.heroBottom],
                            stops: const [0.2, 1],
                          ),
                        ),
                      ),
                      PartyIdentityHeroDecoration(style: artStyle),
                      Positioned(
                        top: 8,
                        left: 10,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.42),
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Voltar',
                            icon: const Icon(Icons.arrow_back_rounded, color: TurmoraColors.paper),
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 10,
                        child: Row(
                          children: [
                            const BotaoDeSom(tamanho: 36),
                            const SizedBox(width: 8),
                            Material(
                              color: Colors.black.withValues(alpha: 0.42),
                              shape: const CircleBorder(),
                              child: IconButton(
                                tooltip: 'Como jogar',
                                icon: const Icon(Icons.menu_book_rounded, color: TurmoraColors.paper),
                                onPressed: onComoJogar,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 18,
                        right: 82,
                        bottom: 13,
                        child: Text(
                          nome,
                          style: TextStyle(
                            color: TurmoraColors.paper,
                            fontSize: artStyle == PartyArtStyle.caseFile ? 29 : 31,
                            fontWeight: FontWeight.w900,
                            letterSpacing: artStyle == PartyArtStyle.caseFile ? 1.1 : -0.5,
                            shadows: [
                              Shadow(color: skin.headingGlow, offset: const Offset(2.5, 2.5)),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        right: 17,
                        bottom: 12,
                        child: Icon(
                          partyIdentityIcon(artStyle),
                          size: 62,
                          color: skin.accent.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Etapas da configuração.
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: Row(
                  children: [
                    for (var i = 0; i < etapas.length; i++) ...[
                      if (i > 0) const SizedBox(width: 7),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => onEtapa(i),
                          child: Column(
                            children: [
                              Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: i <= etapaAtual ? skin.accent : skin.track,
                                  borderRadius: BorderRadius.circular(
                                    artStyle == PartyArtStyle.caseFile
                                        ? 2
                                        : artStyle == PartyArtStyle.sketchbook ? 4 : 99,
                                  ),
                                  boxShadow: i == etapaAtual
                                      ? [BoxShadow(color: skin.accent.withValues(alpha: 0.38), blurRadius: 8)]
                                      : const [],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                etapas[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: i == etapaAtual ? skin.accent : TurmoraColors.muted,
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
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: TurmoraAnimatedSwap(
                    child: KeyedSubtree(key: ValueKey(etapaAtual), child: child),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (aviso != null) ...[
                      Text(
                        aviso!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: skin.accent,
                          fontSize: 13,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (!_ultima)
                      PartyButton(
                        label: 'Continuar',
                        icone: Icons.arrow_forward_rounded,
                        cor: cor,
                        onPressed: () => onEtapa(etapaAtual + 1),
                      )
                    else ...[
                      PartyButton(
                        label: 'Criar sala e mostrar QR codes',
                        icone: Icons.qr_code_2_rounded,
                        cor: cor,
                        onPressed: criarSalaHabilitado ? onCriarSala : null,
                      ),
                      const SizedBox(height: 11),
                      PartyButton(
                        label: 'Jogar sozinho (simulado)',
                        icone: Icons.smart_toy_rounded,
                        cor: skin.surfaceRaised,
                        corTexto: TurmoraColors.paper,
                        onPressed: onSolo,
                      ),
                      const SizedBox(height: 11),
                      PartyButton(
                        label: 'Entrar na sala pelo QR code',
                        icone: Icons.login_rounded,
                        cor: skin.surfaceRaised,
                        corTexto: TurmoraColors.paper,
                        onPressed: onEntrar,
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
}

/// Tela de escolher quantos bots no solo (e nome do humano já salvo).
class PartySoloSetup extends StatefulWidget {
  const PartySoloSetup({
    super.key,
    required this.nomeJogo,
    required this.cor,
    required this.minBots,
    required this.maxBots,
    required this.botsInicial,
    required this.onComecar,
    this.texto,
    this.artStyle = PartyArtStyle.standard,
  });

  final String nomeJogo;
  final Color cor;
  final int minBots;
  final int maxBots;
  final int botsInicial;
  final void Function(int bots) onComecar;
  final String? texto;
  final PartyArtStyle artStyle;

  @override
  State<PartySoloSetup> createState() => _PartySoloSetupState();
}

class _PartySoloSetupState extends State<PartySoloSetup> {
  late int _bots = widget.botsInicial;

  @override
  Widget build(BuildContext context) {
    final skin = partyArtTokens(widget.artStyle);
    return Scaffold(
      backgroundColor: skin.backgroundBottom,
      body: PartyIdentityBackground(
        style: widget.artStyle,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Material(
                      color: TurmoraColors.surface,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Voltar',
                        icon: const Icon(Icons.arrow_back_rounded, color: TurmoraColors.paper),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: PartyTitulo('${widget.nomeJogo} sozinho', tamanho: 23)),
                    const BotaoDeSom(tamanho: 34),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  widget.texto ??
                      'A turma simulada entra com você: bots com personalidade, ritmo e habilidade próprios. Dá para testar o jogo inteiro sozinho.',
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 15,
                    height: 1.45,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 26),
                const PartyTitulo('Quantos bots?', tamanho: 20),
                const SizedBox(height: 14),
                PartyEscolha(
                  opcoes: [
                    for (var n = widget.minBots; n <= widget.maxBots; n++)
                      ('$n', '$n bots'),
                  ],
                  selecionada: '$_bots',
                  cor: widget.cor,
                  onEscolher: (id) => setState(() => _bots = int.parse(id)),
                ),
                const Spacer(),
                PartyButton(
                  label: 'Começar a partida',
                  icone: Icons.play_arrow_rounded,
                  cor: widget.cor,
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
