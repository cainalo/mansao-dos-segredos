/// Missões do dia, sequência e títulos da Turmora (integração
/// 4.4.0, sobre `lib/game/missoes_progressao.dart`).
///
/// Uma tela só, sem rolagem vertical: as 3 missões de hoje com
/// progresso e resgate (a moeda cai no saldo da loja), a sequência
/// de dias jogando e os títulos engraçados paginados — tocar num
/// título desbloqueado equipa ele junto do nome na home/perfil.
/// Missão é convite, nunca obrigação: não fazer não tira nada.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game/missoes_progressao.dart';
import '../services/sound_service.dart';
import 'brand.dart';
import 'feedback_turmora.dart';
import 'integracao_turmora.dart';
import 'player_avatar.dart';
import 'turmora_shell.dart';

class MissoesScreen extends StatefulWidget {
  const MissoesScreen({
    super.key,
    required this.perfil,

    /// Stores já carregados (testes/prints); sem eles, a tela
    /// carrega do aparelho sozinha.
    this.progressao,
    this.embutido = false,
  });

  /// Perfil local (já com equipados, para o avatar do topo).
  final PlayerProfile perfil;
  final ProgressaoStore? progressao;

  /// Dentro da casca principal: sem fundo próprio nem voltar.
  final bool embutido;

  @override
  State<MissoesScreen> createState() => _MissoesScreenState();
}

class _MissoesScreenState extends State<MissoesScreen> {
  ProgressaoStore? _store;
  int _paginaTitulos = 0;
  bool _resgatando = false;

  @override
  void initState() {
    super.initState();
    final pronta = widget.progressao;
    if (pronta != null) {
      _store = pronta;
    } else {
      ProgressaoStore.carregar().then((store) {
        if (mounted) setState(() => _store = store);
      });
    }
  }

  Future<void> _resgatar(MissaoProgresso item) async {
    final store = _store;
    if (store == null || _resgatando || !item.resgatavel) return;
    setState(() => _resgatando = true);
    final moedas = await store.resgatar(item.missao.id);
    await creditarMoedasDeMissao(widget.perfil.nome, moedas);
    if (!mounted) return;
    ServicoDeSom.instancia.efeito(EfeitoSonoro.pontos);
    setState(() => _resgatando = false);
  }

  Future<void> _resgatarTodas() async {
    final store = _store;
    if (store == null || _resgatando) return;
    setState(() => _resgatando = true);
    final moedas = await store.resgatarTodas();
    await creditarMoedasDeMissao(widget.perfil.nome, moedas);
    if (!mounted) return;
    ServicoDeSom.instancia.efeito(EfeitoSonoro.pontos);
    setState(() => _resgatando = false);
  }

  Future<void> _equiparTitulo(TituloProgressao titulo) async {
    final store = _store;
    if (store == null) return;
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    if (store.tituloEquipado?.id == titulo.id) {
      await store.desequiparTitulo();
    } else {
      await store.equiparTitulo(titulo.id);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    final conteudo = Padding(
      // Embutido na casca: respiro interno para o conteúdo passar
      // por baixo do topo/barra sem corte; sozinho, respiro curto.
      padding: EdgeInsets.fromLTRB(
        16,
        widget.embutido ? respiroTopoCasca(context) : 4,
        16,
        widget.embutido ? respiroBaseCasca(context) : 8,
      ),
      child: store == null
          ? const Center(
              child: CircularProgressIndicator(color: TurmoraColors.yellow),
            )
          : _conteudo(store),
    );
    if (widget.embutido) return conteudo;
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(child: SafeArea(child: conteudo)),
    );
  }

  Widget _conteudo(ProgressaoStore store) {
    final missoes = store.missoesDeHoje();
    final resgataveis = store.moedasResgataveis();
    final sequencia = store.sequenciaAtual();
    final tituloEquipado = store.tituloEquipado;
    final nome = widget.perfil.nome.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (!widget.embutido) ...[
              _BotaoRedondo(
                icone: Icons.arrow_back_rounded,
                rotulo: 'Voltar',
                onTap: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: 12),
            ],
            PlayerAvatar(
              avatarId: widget.perfil.avatarId,
              corId: widget.perfil.corId,
              estilo: widget.perfil.estilo,
              size: 46,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Missões do dia',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  Text(
                    [
                      if (nome.isNotEmpty) nome,
                      if (tituloEquipado != null) tituloEquipado.nome,
                      sequencia > 0
                          ? 'sequência de $sequencia '
                                '${sequencia == 1 ? 'dia' : 'dias'}'
                          : 'jogue hoje para começar a sequência',
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (sequencia > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: TurmoraColors.coral.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: TurmoraColors.coral.withValues(alpha: 0.65),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: TurmoraColors.coral,
                      size: 17,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '$sequencia',
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < missoes.length; i++) ...[
          _CartaoMissao(
            item: missoes[i],
            cor: const [
              TurmoraColors.mint,
              TurmoraColors.yellow,
              TurmoraColors.coral,
            ][i % 3],
            resgatando: _resgatando,
            onResgatar: () => unawaited(_resgatar(missoes[i])),
          ),
          const SizedBox(height: 10),
        ],
        if (resgataveis > 0)
          BotaoPrincipalTurmora(
            rotulo: _resgatando
                ? 'Resgatando…'
                : 'Resgatar $resgataveis moedas das missões',
            icone: Icons.redeem_rounded,
            corFundo: TurmoraColors.coral,
            corTexto: TurmoraColors.paper,
            aoTocarSom: () => ServicoDeSom.instancia.efeito(EfeitoSonoro.toque),
            onPressed: _resgatando ? null : () => unawaited(_resgatarTodas()),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Icon(
              Icons.workspace_premium_rounded,
              color: TurmoraColors.yellow,
              size: 19,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Seus títulos',
                style: TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Text(
              '${store.titulosDesbloqueados.length} de '
              '${catalogoTitulos.length} · toque para equipar',
              style: const TextStyle(
                color: TurmoraColors.muted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(child: _titulosPaginados(store)),
      ],
    );
  }

  /// Títulos em grade paginada que cabe na altura disponível —
  /// nada rola na vertical; as setas trocam a página.
  Widget _titulosPaginados(ProgressaoStore store) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const alturaCartao = 84.0;
        const respiro = 10.0;
        final colunas = constraints.maxWidth > 560 ? 3 : 2;
        final linhas = math.max(
          1,
          ((constraints.maxHeight - 52) / (alturaCartao + respiro)).floor(),
        );
        final porPagina = colunas * linhas;
        final paginas = math.max(
          1,
          (catalogoTitulos.length / porPagina).ceil(),
        );
        final pagina = _paginaTitulos.clamp(0, paginas - 1);
        final titulos = catalogoTitulos
            .skip(pagina * porPagina)
            .take(porPagina)
            .toList();
        return Column(
          children: [
            Expanded(
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: colunas,
                  mainAxisExtent: alturaCartao,
                  crossAxisSpacing: respiro,
                  mainAxisSpacing: respiro,
                ),
                itemCount: titulos.length,
                itemBuilder: (context, i) {
                  final titulo = titulos[i];
                  final desbloqueado = store.temTitulo(titulo.id);
                  final equipado = store.tituloEquipado?.id == titulo.id;
                  return _CartaoTitulo(
                    titulo: titulo,
                    desbloqueado: desbloqueado,
                    equipado: equipado,
                    onTap: desbloqueado
                        ? () => unawaited(_equiparTitulo(titulo))
                        : null,
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _BotaoRedondo(
                  icone: Icons.chevron_left_rounded,
                  rotulo: 'Títulos anteriores',
                  onTap: pagina > 0
                      ? () => setState(() => _paginaTitulos = pagina - 1)
                      : null,
                ),
                const SizedBox(width: 14),
                Text(
                  '${pagina + 1} de $paginas',
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 14),
                _BotaoRedondo(
                  icone: Icons.chevron_right_rounded,
                  rotulo: 'Próximos títulos',
                  onTap: pagina < paginas - 1
                      ? () => setState(() => _paginaTitulos = pagina + 1)
                      : null,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _CartaoMissao extends StatelessWidget {
  const _CartaoMissao({
    required this.item,
    required this.cor,
    required this.resgatando,
    required this.onResgatar,
  });

  final MissaoProgresso item;
  final Color cor;
  final bool resgatando;
  final VoidCallback onResgatar;

  @override
  Widget build(BuildContext context) {
    final missao = item.missao;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: item.concluida ? cor : Colors.white.withValues(alpha: 0.14),
          width: item.concluida ? 2 : 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: cor.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(color: cor.withValues(alpha: 0.7)),
            ),
            child: Icon(
              item.resgatada
                  ? Icons.check_rounded
                  : item.concluida
                  ? Icons.redeem_rounded
                  : Icons.flag_rounded,
              color: cor,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        missao.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      missao.dificuldade.nome,
                      style: TextStyle(
                        color: cor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  missao.descricao,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: item.fracao,
                          minHeight: 7,
                          color: cor,
                          backgroundColor: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${item.progresso}/${missao.meta}',
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '+${missao.recompensaMoedas} moedas',
                          style: const TextStyle(
                            color: TurmoraColors.yellow,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (item.resgatavel) ...[
            const SizedBox(width: 12),
            Material(
              color: TurmoraColors.coral,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: resgatando ? null : onResgatar,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: TurmoraColors.ink, width: 2),
                  ),
                  child: const Text(
                    'Resgatar',
                    style: TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ] else if (item.resgatada) ...[
            const SizedBox(width: 12),
            const Text(
              'Resgatada',
              style: TextStyle(
                color: TurmoraColors.mint,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CartaoTitulo extends StatelessWidget {
  const _CartaoTitulo({
    required this.titulo,
    required this.desbloqueado,
    required this.equipado,
    required this.onTap,
  });

  final TituloProgressao titulo;
  final bool desbloqueado;
  final bool equipado;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cor = equipado
        ? TurmoraColors.yellow
        : desbloqueado
        ? TurmoraColors.mint
        : Colors.white.withValues(alpha: 0.16);
    return Semantics(
      button: desbloqueado,
      label: desbloqueado
          ? 'Título ${titulo.nome}${equipado ? ', equipado' : ''}'
          : 'Título trancado: ${titulo.descricao}',
      child: Material(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cor, width: equipado ? 2.2 : 1.3),
            ),
            child: Row(
              children: [
                Icon(
                  equipado
                      ? Icons.workspace_premium_rounded
                      : desbloqueado
                      ? Icons.emoji_events_outlined
                      : Icons.lock_rounded,
                  color: desbloqueado ? cor : TurmoraColors.muted,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        desbloqueado ? titulo.nome : '???',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: desbloqueado
                              ? TurmoraColors.paper
                              : TurmoraColors.muted,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        equipado
                            ? 'Equipado — aparece junto do seu nome'
                            : titulo.descricao,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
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
    );
  }
}

class _BotaoRedondo extends StatelessWidget {
  const _BotaoRedondo({
    required this.icone,
    required this.rotulo,
    required this.onTap,
  });

  final IconData icone;
  final String rotulo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: rotulo,
      child: Material(
        color: Colors.white.withValues(alpha: onTap == null ? 0.03 : 0.07),
        shape: CircleBorder(
          side: BorderSide(
            color: Colors.white.withValues(alpha: onTap == null ? 0.08 : 0.18),
          ),
        ),
        child: IconButton(
          tooltip: rotulo,
          visualDensity: VisualDensity.compact,
          icon: Icon(
            icone,
            color: onTap == null
                ? TurmoraColors.muted.withValues(alpha: 0.4)
                : TurmoraColors.paper,
          ),
          onPressed: onTap,
        ),
      ),
    );
  }
}
