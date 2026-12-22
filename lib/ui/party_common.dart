/// Componentes visuais compartilhados dos jogos de festa da
/// Turmora (Desenho, Impostor, Mímica, Quem sou eu?).
///
/// Padrão do Cainã: tela inteira sobre o fundo caverna fixo,
/// cards transparentes de vidro com borda fina chamativa na cor
/// do jogo (identidade colorida preservada), títulos centrados
/// com personalidade, uma decisão por vez, explicação por etapas
/// avançando só no toque, tempo só na hora de responder e o
/// resto esperando todo mundo confirmar. Telas deitadas cabem
/// inteiras sem rolagem nem corte.
library;

import 'package:flutter/services.dart' show DeviceOrientation, SystemChrome;
import 'package:material_ui/material_ui.dart';

import '../services/sound_service.dart';
import 'brand.dart';
import 'game_guide.dart';
import 'motion.dart';
import 'player_avatar.dart';
import 'sound_control.dart';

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
    ? [
        for (final item in value)
          if (item is String) item,
      ]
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

/// Estilo personalizado do avatar a partir do mapa do jogador
/// (`estilo`, ou `autorEstilo` nas respostas/sugestões reveladas).
/// Cliente antigo ou mapa sem o campo: cai no padrão do avatar,
/// sem quebrar layout nenhum.
AvatarStyle? pvEstilo(Map<String, Object?> jogador) {
  final estilo = jogador['estilo'] ?? jogador['autorEstilo'];
  return AvatarStyle.decode(estilo is String ? estilo : null);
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
                color: TurmoraColors.ink,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: TurmoraColors.yellow, width: 2.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    querDeitada
                        ? Icons.stay_current_landscape_rounded
                        : Icons.stay_current_portrait_rounded,
                    size: 18,
                    color: TurmoraColors.yellow,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    querDeitada
                        ? 'Vire o celular deitado'
                        : 'Vire o celular em pé',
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

/// Card de vidro transparente com borda fina chamativa na cor do jogo.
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
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cor.withValues(alpha: 0.85), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: cor.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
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
              border: Border.all(color: TurmoraColors.ink, width: 2.5),
              boxShadow: [partySombraDura(TurmoraColors.ink, 3)],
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
  const PartyTitulo(
    this.texto, {
    super.key,
    this.cor = TurmoraColors.paper,
    this.tamanho = 27,
  });

  final String texto;
  final Color cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: cor,
        fontSize: tamanho,
        height: 1.12,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.5,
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: id == selecionada
                      ? cor
                      : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: id == selecionada
                        ? TurmoraColors.ink
                        : cor.withValues(alpha: 0.7),
                    width: id == selecionada ? 2.5 : 1.3,
                  ),
                  boxShadow: id == selecionada
                      ? [partySombraDura(TurmoraColors.ink, 3)]
                      : const [],
                ),
                child: Text(
                  rotulo,
                  style: TextStyle(
                    color: id == selecionada
                        ? TurmoraColors.ink
                        : TurmoraColors.paper,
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
    return GestureDetector(
      onTap: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
        onMudar(!ligado);
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.055),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cor.withValues(alpha: 0.7), width: 1.3),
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
                estilo: pvEstilo(jogador),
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
    final fracao = total <= 0 ? 0.0 : (segundos / total).clamp(0.0, 1.0);
    final urgente = segundos <= 10;
    return Row(
      children: [
        Icon(
          Icons.timer_rounded,
          size: 18,
          color: urgente ? TurmoraColors.coral : cor,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: fracao,
              minHeight: 8,
              color: urgente ? TurmoraColors.coral : cor,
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
                    ? TurmoraColors.yellow
                    : TurmoraColors.surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: pvStr(placar[i]['id']) == meuId
                      ? TurmoraColors.ink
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
                            ? TurmoraColors.ink
                            : TurmoraColors.muted,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  PlayerAvatar(
                    avatarId: pvAvatarId(placar[i]),
                    corId: pvCorId(placar[i]),
                    estilo: pvEstilo(placar[i]),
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
                            ? TurmoraColors.ink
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
                          ? TurmoraColors.ink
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
    final vencedor = placar.isEmpty ? const <String, Object?>{} : placar.first;
    final euVenci = pvStr(vencedor['id']) == meuId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.emoji_events_rounded,
          size: 54,
          color: TurmoraColors.yellow,
        ),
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
  const PartyPasso({
    required this.icone,
    required this.titulo,
    required this.texto,
  });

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
  });

  final String titulo;
  final List<PartyPasso> passos;
  final Color cor;
  final VoidCallback onDone;
  final String rotuloFinal;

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
    return Material(
      color: TurmoraColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const TurmoraFundoCaverna(),
          SafeArea(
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
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: 342,
                          child: TurmoraAnimatedSwap(
                            child: KeyedSubtree(
                              key: ValueKey(_passo),
                              child: Column(
                                children: [
                                  Container(
                                    width: 96,
                                    height: 96,
                                    decoration: BoxDecoration(
                                      color: widget.cor.withValues(alpha: 0.18),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: widget.cor.withValues(
                                          alpha: 0.95,
                                        ),
                                        width: 1.8,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: widget.cor.withValues(
                                            alpha: 0.35,
                                          ),
                                          blurRadius: 24,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      passo.icone,
                                      size: 48,
                                      color: widget.cor,
                                    ),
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
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < widget.passos.length; i++)
                        Container(
                          width: i == _passo ? 22 : 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i == _passo
                                ? widget.cor
                                : TurmoraColors.surface,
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
        ],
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

  bool get _ultima => etapaAtual >= etapas.length - 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Capa do jogo com nome e voltar.
              SizedBox(
                height: 168,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(capa, fit: BoxFit.cover),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x660B0E14), Color(0xE60B0E14)],
                          stops: [0.3, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 14,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.4),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Voltar',
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: TurmoraColors.paper,
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 14,
                      child: Row(
                        children: [
                          const BotaoDeSom(tamanho: 36),
                          const SizedBox(width: 8),
                          Material(
                            color: Colors.black.withValues(alpha: 0.4),
                            shape: const CircleBorder(),
                            child: IconButton(
                              tooltip: 'Como jogar',
                              icon: const Icon(
                                Icons.menu_book_rounded,
                                color: TurmoraColors.paper,
                              ),
                              onPressed: onComoJogar,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 14,
                      child: Text(
                        nome,
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 31,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ),
                  ],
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
                                  color: i <= etapaAtual
                                      ? cor
                                      : TurmoraColors.surface,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                etapas[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: i == etapaAtual
                                      ? TurmoraColors.paper
                                      : TurmoraColors.muted,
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
                    child: KeyedSubtree(
                      key: ValueKey(etapaAtual),
                      child: child,
                    ),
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
                        style: const TextStyle(
                          color: TurmoraColors.coral,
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
                        cor: TurmoraColors.surface,
                        corTexto: TurmoraColors.paper,
                        onPressed: onSolo,
                      ),
                      const SizedBox(height: 11),
                      PartyButton(
                        label: 'Entrar na sala pelo QR code',
                        icone: Icons.login_rounded,
                        cor: TurmoraColors.surface,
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
  });

  final String nomeJogo;
  final Color cor;
  final int minBots;
  final int maxBots;
  final int botsInicial;
  final void Function(int bots) onComecar;
  final String? texto;

  @override
  State<PartySoloSetup> createState() => _PartySoloSetupState();
}

class _PartySoloSetupState extends State<PartySoloSetup> {
  late int _bots = widget.botsInicial;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(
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
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: TurmoraColors.paper,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PartyTitulo(
                        '${widget.nomeJogo} sozinho',
                        tamanho: 23,
                      ),
                    ),
                    const BotaoDeSom(tamanho: 34),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  widget.texto ?? 'A turma simulada entra com você: bots com personalidade, ritmo e habilidade próprios. Dá para testar o jogo inteiro sozinho.',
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

// ---------------------------------------------------------------------------
// Escolha do modo de jogo (primeira decisão, antes de configurar)
// ---------------------------------------------------------------------------

/// Como a pessoa quer jogar, decidido ANTES de configurar a
/// partida (pedido do Cainã, 2026-12-19): primeiro decide, depois
/// configura. Entrar numa sala não configura nada: vai direto para
/// a leitura do QR code.
enum ModoDeJogo { solo, sala, entrar }

/// Tela de abertura de cada jogo: capa, nome criativo com o
/// subtítulo descritivo pequeno junto (2026-12-19) e três cards grandes
/// (jogar sozinho, criar sala, entrar numa sala) nas cores da
/// identidade do jogo. Só depois da escolha a configuração da
/// partida aparece, já adaptada ao modo.
class EscolhaModoDeJogo extends StatelessWidget {
  const EscolhaModoDeJogo({
    super.key,
    required this.nomeJogo,
    this.subtituloJogo,
    required this.capa,
    required this.fundo,
    required this.fundoClaro,
    required this.destaque,
    required this.destaqueSecundario,
    required this.papel,
    required this.tinta,
    required this.onEscolher,
    this.onComoJogar,
    this.selecionado,
  });

  final String nomeJogo;

  /// Subtítulo descritivo pequeno junto do nome (ex.: "complete a
  /// frase"). Sem ele, é buscado pelo nome nos guias dos jogos —
  /// assim toda tela de abertura mostra nome + subtítulo.
  final String? subtituloJogo;
  final String capa;
  final Color fundo;
  final Color fundoClaro;
  final Color destaque;
  final Color destaqueSecundario;
  final Color papel;
  final Color tinta;
  final ValueChanged<ModoDeJogo> onEscolher;
  final VoidCallback? onComoJogar;

  /// Modo já escolhido antes (ao voltar para trocar): o card dele
  /// aparece marcado, sem perder a configuração já feita.
  final ModoDeJogo? selecionado;

  String get _subtitulo {
    final informado = subtituloJogo?.trim() ?? '';
    if (informado.isNotEmpty) return informado;
    for (final guide in turmoraGameGuides) {
      if (guide.title == nomeJogo) return guide.subtitle;
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [fundoClaro, fundo],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Material(
                      color: papel.withValues(alpha: 0.16),
                      shape: CircleBorder(
                        side: BorderSide(
                          color: destaque.withValues(alpha: 0.8),
                          width: 1.4,
                        ),
                      ),
                      child: IconButton(
                        tooltip: 'Voltar',
                        icon: Icon(Icons.arrow_back_rounded, color: papel),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    const Spacer(),
                    const BotaoDeSom(tamanho: 38),
                    if (onComoJogar != null) ...[
                      const SizedBox(width: 8),
                      Material(
                        color: papel.withValues(alpha: 0.16),
                        shape: CircleBorder(
                          side: BorderSide(
                            color: destaque.withValues(alpha: 0.8),
                            width: 1.4,
                          ),
                        ),
                        child: IconButton(
                          tooltip: 'Como jogar',
                          icon: Icon(
                            Icons.menu_book_rounded,
                            color: destaqueSecundario,
                          ),
                          onPressed: onComoJogar,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),
                TurmoraEntrance(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: tinta, width: 3),
                      boxShadow: [
                        BoxShadow(color: destaque, offset: const Offset(6, 6)),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        capa,
                        height: 118,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        cacheWidth: 1000,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  nomeJogo,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: papel,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                    height: 1.05,
                  ),
                ),
                if (_subtitulo.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    _subtitulo,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: papel.withValues(alpha: 0.88),
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'Como você quer jogar?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: destaqueSecundario,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Primeiro você decide. Depois configura a partida '
                  'do seu jeito.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: papel.withValues(alpha: 0.85),
                    fontSize: 13.5,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 22),
                _cardModo(
                  modo: ModoDeJogo.solo,
                  icone: Icons.smart_toy_rounded,
                  titulo: 'Jogar sozinho (simulado)',
                  descricao:
                      'Você e a turma de bots, para testar e treinar '
                      'sem precisar de ninguém.',
                  cor: destaque,
                ),
                const SizedBox(height: 14),
                _cardModo(
                  modo: ModoDeJogo.sala,
                  icone: Icons.qr_code_2_rounded,
                  titulo: 'Criar sala',
                  descricao:
                      'Você é o anfitrião: mostra os QR codes e a '
                      'turma entra, cada um no seu celular.',
                  cor: destaqueSecundario,
                ),
                const SizedBox(height: 14),
                _cardModo(
                  modo: ModoDeJogo.entrar,
                  icone: Icons.qr_code_scanner_rounded,
                  titulo: 'Entrar numa sala',
                  descricao:
                      'Alguém já criou a sala? Aponte a câmera para '
                      'o QR code e entre direto.',
                  cor: papel,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cardModo({
    required ModoDeJogo modo,
    required IconData icone,
    required String titulo,
    required String descricao,
    required Color cor,
  }) {
    final marcado = selecionado == modo;
    return TurmoraPressable(
      child: Semantics(
        button: true,
        selected: marcado,
        label: titulo,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
              onEscolher(modo);
            },
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
              decoration: BoxDecoration(
                color: papel,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: tinta, width: marcado ? 3.5 : 2.5),
                boxShadow: [BoxShadow(color: cor, offset: const Offset(5, 5))],
              ),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: cor,
                      shape: BoxShape.circle,
                      border: Border.all(color: tinta, width: 2.5),
                    ),
                    child: Icon(icone, color: tinta, size: 30),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          style: TextStyle(
                            color: tinta,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          descricao,
                          style: TextStyle(
                            color: tinta.withValues(alpha: 0.72),
                            fontSize: 13,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    marcado
                        ? Icons.check_circle_rounded
                        : Icons.arrow_forward_rounded,
                    color: tinta,
                    size: 26,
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

/// Botão discreto para voltar à escolha do modo sem perder a
/// configuração já feita.
class TrocarModoButton extends StatelessWidget {
  const TrocarModoButton({super.key, required this.onPressed, this.cor});

  final VoidCallback onPressed;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(Icons.swap_horiz_rounded, size: 18, color: cor),
      label: Text(
        'Trocar modo de jogo',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: cor),
      ),
    );
  }
}
