/// Telas de Ranking geral, Loja e Coleção da Turmora (frente B,
/// 2026-12-19), sobre o modelo de `lib/game/ranking_loja.dart`.
///
/// Uma tela só, três abas, tudo cabendo sem rolagem vertical: listas
/// e grades paginam conforme a altura disponível (filtros em linha
/// horizontal). Cards com borda/sombra no padrão Turmora, prévia do
/// item desenhada no próprio avatar (vetor em código) e moeda
/// desenhada em [CustomPaint]. Sem dinheiro real: moeda só vem de
/// jogar, item é só visual.
///
/// Integração: a home (ou o perfil) empurra esta tela passando o
/// jogador atual; ver o cabeçalho de `ranking_loja.dart` para o
/// registro de partidas e a aplicação dos itens equipados.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game/ranking_loja.dart';
import 'brand.dart';
import 'player_avatar.dart';
import 'turmora_shell.dart';

/// Aba inicial das telas de ranking/loja/coleção.
enum RankingLojaAba { ranking, loja, colecao }

class RankingLojaScreen extends StatefulWidget {
  const RankingLojaScreen({
    super.key,
    required this.nomeJogador,
    this.avatarId = '',
    this.corId = '',
    this.estiloEncode = '',
    this.abaInicial = RankingLojaAba.ranking,

    /// Store já carregado (testes/prints); sem ele, a tela carrega do
    /// aparelho sozinha.
    this.store,

    /// Dentro da casca principal (página arrastável): sem fundo
    /// próprio nem botão voltar — a casca já mostra os dois.
    this.embutido = false,
  });

  final String nomeJogador;
  final String avatarId;
  final String corId;

  /// Estilo atual do avatar (`AvatarStyle.encode()`), base da prévia
  /// dos itens e do avatar do cabeçalho.
  final String estiloEncode;
  final RankingLojaAba abaInicial;
  final RankingLojaStore? store;
  final bool embutido;

  @override
  State<RankingLojaScreen> createState() => _RankingLojaScreenState();
}

class _RankingLojaScreenState extends State<RankingLojaScreen> {
  RankingLojaStore? _store;
  late RankingLojaAba _aba = widget.abaInicial;
  String? _jogoFiltro; // null = ranking geral
  ItemCategoria? _categoriaFiltro; // null = todas
  int _pagina = 0;
  bool _filtrosAbertos = false;

  @override
  void initState() {
    super.initState();
    final pronto = widget.store;
    if (pronto != null) {
      _store = pronto;
      _garantirJogador(pronto);
    } else {
      RankingLojaStore.carregar().then((store) {
        _garantirJogador(store);
        if (mounted) setState(() => _store = store);
      });
    }
  }

  void _garantirJogador(RankingLojaStore store) {
    if (widget.nomeJogador.trim().isEmpty) return;
    final existia = store.perfil(widget.nomeJogador) != null;
    store.garantirPerfil(
      widget.nomeJogador,
      avatarId: widget.avatarId,
      corId: widget.corId,
    );
    if (!existia) store.salvar();
  }

  RankingPerfil? get _eu => _store?.perfil(widget.nomeJogador);

  AvatarStyle get _estiloAtual {
    final store = _store;
    final encode = store == null
        ? widget.estiloEncode
        : store.estiloComEquipados(widget.nomeJogador, widget.estiloEncode);
    return AvatarStyle.decode(encode);
  }

  void _trocarAba(RankingLojaAba aba) => setState(() {
    _aba = aba;
    _pagina = 0;
  });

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
      child: Column(
        children: [
          _cabecalho(),
          const SizedBox(height: 12),
          _abas(),
          const SizedBox(height: 12),
          Expanded(
            child: store == null
                ? const Center(
                    child: CircularProgressIndicator(
                      color: TurmoraColors.yellow,
                    ),
                  )
                : switch (_aba) {
                    RankingLojaAba.ranking => _abaRanking(store),
                    RankingLojaAba.loja => _abaLoja(store),
                    RankingLojaAba.colecao => _abaColecao(store),
                  },
          ),
        ],
      ),
    );
    if (widget.embutido) return conteudo;
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(child: SafeArea(child: conteudo)),
    );
  }

  Widget _cabecalho() {
    final eu = _eu;
    return Row(
      children: [
        if (!widget.embutido) ...[
          _BotaoRedondo(
            icone: Icons.arrow_back_rounded,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 12),
        ],
        PlayerAvatar(
          avatarId: widget.avatarId,
          corId: widget.corId,
          size: 48,
          estilo: _estiloAtual,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.nomeJogador.trim().isEmpty
                    ? 'Jogador'
                    : widget.nomeJogador.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                ),
              ),
              Text(
                '${eu?.pontosTotais ?? 0} pts no ranking geral',
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        _SaldoMoedas(moedas: eu?.moedas ?? 0),
      ],
    );
  }

  Widget _abas() {
    Widget aba(RankingLojaAba valor, String rotulo, IconData icone) {
      final ativa = _aba == valor;
      return Expanded(
        child: GestureDetector(
          onTap: () => _trocarAba(valor),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: ativa
                  ? TurmoraColors.yellow
                  : TurmoraColors.surface.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: ativa ? TurmoraColors.yellow : TurmoraColors.border,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icone,
                  size: 16,
                  color: ativa ? TurmoraColors.ink : TurmoraColors.muted,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    rotulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ativa ? TurmoraColors.ink : TurmoraColors.paper,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        aba(RankingLojaAba.ranking, 'Ranking', Icons.emoji_events_rounded),
        const SizedBox(width: 8),
        aba(RankingLojaAba.loja, 'Loja', Icons.storefront_rounded),
        const SizedBox(width: 8),
        aba(RankingLojaAba.colecao, 'Coleção', Icons.collections_rounded),
      ],
    );
  }

  // ---------- Ranking ----------

  Widget _abaRanking(RankingLojaStore store) {
    final lista = store.ranking(jogoId: _jogoFiltro);
    return Column(
      children: [
        _linhaFiltros([
          _FiltroChip(
            rotulo: 'Geral',
            ativo: _jogoFiltro == null,
            onTap: () => setState(() {
              _jogoFiltro = null;
              _pagina = 0;
            }),
          ),
          for (final jogo in jogosRanking.entries)
            _FiltroChip(
              rotulo: jogo.value,
              ativo: _jogoFiltro == jogo.key,
              onTap: () => setState(() {
                _jogoFiltro = jogo.key;
                _pagina = 0;
              }),
            ),
        ]),
        const SizedBox(height: 10),
        Expanded(
          child: lista.isEmpty
              ? _vazio(
                  'Ninguém pontuou em ${nomeDoJogo(_jogoFiltro ?? '')} '
                  'ainda. Jogue uma partida para abrir o ranking!',
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    const alturaLinha = 66.0;
                    const espaco = 8.0;
                    final porPagina =
                        ((constraints.maxHeight - 46 + espaco) /
                                (alturaLinha + espaco))
                            .floor()
                            .clamp(1, 30);
                    final paginas = (lista.length / porPagina).ceil();
                    final pagina = _pagina.clamp(0, paginas - 1);
                    final fatia = lista
                        .skip(pagina * porPagina)
                        .take(porPagina)
                        .toList();
                    return Column(
                      children: [
                        for (var i = 0; i < fatia.length; i++) ...[
                          if (i > 0) const SizedBox(height: espaco),
                          SizedBox(
                            height: alturaLinha,
                            child: _linhaRanking(
                              fatia[i],
                              posicao: pagina * porPagina + i + 1,
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (paginas > 1)
                          _Paginador(
                            pagina: pagina,
                            paginas: paginas,
                            onMudar: (nova) => setState(() => _pagina = nova),
                          ),
                      ],
                    );
                  },
                ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Pontos de todos os jogos somam aqui. Bots jogam marcados.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _linhaRanking(RankingPerfil perfil, {required int posicao}) {
    final souEu =
        chaveDoNome(perfil.nome) == chaveDoNome(widget.nomeJogador) &&
        !perfil.ehBot;
    final pontos = _jogoFiltro == null
        ? perfil.pontosTotais
        : perfil.pontosNoJogo(_jogoFiltro!);
    final corPosicao = switch (posicao) {
      1 => const Color(0xFFFFC83D),
      2 => const Color(0xFFC9CED6),
      3 => const Color(0xFFE08A4E),
      _ => TurmoraColors.surfaceRaised,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: souEu ? TurmoraColors.yellow : TurmoraColors.border,
          width: souEu ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            offset: const Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: corPosicao,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.black.withValues(alpha: 0.25),
                width: 1.4,
              ),
            ),
            child: Text(
              '$posicao',
              style: TextStyle(
                color: posicao <= 3 ? TurmoraColors.ink : TurmoraColors.paper,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 10),
          PlayerAvatar(
            avatarId: perfil.avatarId,
            corId: perfil.corId,
            size: 44,
            animado: false,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        perfil.nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ),
                    if (perfil.ehBot) ...[
                      const SizedBox(width: 6),
                      const _Selo(rotulo: 'BOT', cor: TurmoraColors.blue),
                    ],
                    if (souEu) ...[
                      const SizedBox(width: 6),
                      const _Selo(rotulo: 'VOCÊ', cor: TurmoraColors.yellow),
                    ],
                  ],
                ),
                Text(
                  _jogoFiltro == null
                      ? '${perfil.partidas} ${_plural(perfil.partidas, 'partida', 'partidas')} • '
                            '${perfil.vitorias} ${_plural(perfil.vitorias, 'vitória', 'vitórias')}'
                      : '${perfil.partidas} ${_plural(perfil.partidas, 'partida', 'partidas')} • '
                            '${perfil.pontosTotais} pts no geral',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$pontos',
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const Text(
                'pts',
                style: TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- Loja e coleção ----------

  Widget _abaLoja(RankingLojaStore store) {
    final itens = [
      for (final item in catalogoLoja)
        if (_categoriaFiltro == null || item.categoria == _categoriaFiltro)
          item,
    ];
    return Column(
      children: [
        _filtrosCategoria(),
        const SizedBox(height: 10),
        Expanded(child: _gradeItens(store, itens)),
        const SizedBox(height: 8),
        const Text(
          'Moedas só vêm de jogar — sem dinheiro real, sem vantagem.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _abaColecao(RankingLojaStore store) {
    final colecao = store.colecao(widget.nomeJogador);
    final itens = [
      for (final item in colecao)
        if (_categoriaFiltro == null || item.categoria == _categoriaFiltro)
          item,
    ];
    return Column(
      children: [
        _progressoColecao(colecao.length),
        const SizedBox(height: 10),
        _filtrosCategoria(),
        const SizedBox(height: 10),
        Expanded(
          child: colecao.isEmpty
              ? _vazio(
                  'Sua coleção está vazia. Vença partidas, junte moedas '
                  'e desbloqueie itens na loja!',
                  rotuloBotao: 'Ir à loja',
                  onBotao: () => _trocarAba(RankingLojaAba.loja),
                )
              : itens.isEmpty
              ? _vazio('Nenhum item desta categoria na sua coleção ainda.')
              : _gradeItens(store, itens),
        ),
        // Com a coleção ainda pequena, mostra os próximos marcos
        // para a premiação ficar visível; depois a grade domina.
        if (colecao.length < 6) ...[
          const SizedBox(height: 12),
          _proximosMarcos(),
        ],
      ],
    );
  }

  /// Próximos marcos de premiação ainda não conquistados.
  Widget _proximosMarcos() {
    final conquistados = _eu?.marcos ?? const <String>{};
    final proximos = [
      for (final marco in marcosPremiacao)
        if (!conquistados.contains(marco.id)) marco,
    ].take(3).toList();
    if (proximos.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TurmoraColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Próximos marcos',
            style: TextStyle(
              color: TurmoraColors.paper,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          for (final marco in proximos)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.flag_rounded,
                    size: 18,
                    color: TurmoraColors.coral,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${marco.nome} — ${marco.descricao}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const MoedaIcon(tamanho: 16),
                  const SizedBox(width: 4),
                  Text(
                    '+${marco.moedas}',
                    style: const TextStyle(
                      color: TurmoraColors.yellow,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (marco.itemId != null)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: _Selo(rotulo: 'ITEM', cor: TurmoraColors.mint),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _progressoColecao(int quantidade) {
    final total = catalogoLoja.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TurmoraColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Sua coleção',
                  style: TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$quantidade de $total itens',
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : quantidade / total,
              minHeight: 9,
              backgroundColor: TurmoraColors.background,
              color: TurmoraColors.yellow,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filtrosCategoria() {
    return _linhaFiltros([
      _FiltroChip(
        rotulo: 'Todos',
        ativo: _categoriaFiltro == null,
        onTap: () => setState(() {
          _categoriaFiltro = null;
          _pagina = 0;
        }),
      ),
      for (final categoria in ItemCategoria.values)
        _FiltroChip(
          rotulo: categoria.nome,
          ativo: _categoriaFiltro == categoria,
          onTap: () => setState(() {
            _categoriaFiltro = categoria;
            _pagina = 0;
          }),
        ),
    ]);
  }

  /// Grade 2 colunas paginada pela altura: nada rola na vertical.
  Widget _gradeItens(RankingLojaStore store, List<ItemLoja> itens) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const colunas = 2;
        const espaco = 10.0;
        const alturaCard = 172.0;
        final linhas =
            ((constraints.maxHeight - 44 + espaco) / (alturaCard + espaco))
                .floor()
                .clamp(1, 10);
        final porPagina = colunas * linhas;
        final paginas = (itens.length / porPagina).ceil().clamp(1, 999);
        final pagina = _pagina.clamp(0, paginas - 1);
        final fatia = itens.skip(pagina * porPagina).take(porPagina).toList();
        return Column(
          children: [
            for (var linha = 0; linha < linhas; linha++) ...[
              if (linha > 0) const SizedBox(height: espaco),
              SizedBox(
                height: alturaCard,
                child: Row(
                  children: [
                    for (var coluna = 0; coluna < colunas; coluna++) ...[
                      if (coluna > 0) const SizedBox(width: espaco),
                      Expanded(
                        child: linha * colunas + coluna < fatia.length
                            ? _cardItem(store, fatia[linha * colunas + coluna])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const Spacer(),
            if (paginas > 1)
              _Paginador(
                pagina: pagina,
                paginas: paginas,
                onMudar: (nova) => setState(() => _pagina = nova),
              ),
          ],
        );
      },
    );
  }

  Widget _cardItem(RankingLojaStore store, ItemLoja item) {
    final eu = _eu;
    final tem = eu?.temItem(item.id) ?? false;
    final equipado = eu?.estaEquipado(item.id) ?? false;
    final corRaridade = _corRaridade(item.raridade);
    return GestureDetector(
      onTap: () => _detalheItem(store, item),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.055),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: equipado
                ? TurmoraColors.yellow
                : corRaridade.withValues(alpha: 0.65),
            width: equipado ? 2.2 : 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              offset: const Offset(0, 5),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          children: [
            _previaItem(item, tamanho: 66),
            const SizedBox(height: 6),
            Text(
              item.nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: TurmoraColors.paper,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 4),
            _Selo(rotulo: item.raridade.nome.toUpperCase(), cor: corRaridade),
            const Spacer(),
            _botaoItem(store, item, tem: tem, equipado: equipado),
          ],
        ),
      ),
    );
  }

  /// Prévia do item: no avatar do jogador quando equipável; troféu
  /// desenhado quando é especial de coleção.
  Widget _previaItem(ItemLoja item, {required double tamanho}) {
    if (!item.equipavel) {
      return SizedBox(
        width: tamanho,
        height: tamanho,
        child: CustomPaint(
          painter: _TrofeuPainter(cor: _corRaridade(item.raridade)),
        ),
      );
    }
    final base = AvatarStyle.decode(widget.estiloEncode);
    final estilo = switch (item.campoEstilo) {
      'ac' => base.copyWith(acessorioId: item.valorEstilo),
      'mo' => base.copyWith(molduraId: item.valorEstilo),
      'fu' => base.copyWith(fundoId: item.valorEstilo),
      'an' => base.copyWith(animacaoId: item.valorEstilo),
      _ => base,
    };
    return PlayerAvatar(
      avatarId: widget.avatarId,
      corId: widget.corId,
      size: tamanho,
      estilo: estilo,
      animado: item.categoria == ItemCategoria.animacao,
    );
  }

  Widget _botaoItem(
    RankingLojaStore store,
    ItemLoja item, {
    required bool tem,
    required bool equipado,
  }) {
    final (rotulo, cor, acao) = switch ((tem, equipado, item.vendavel)) {
      (true, true, _) => (
        'Equipado',
        TurmoraColors.yellow,
        () => _alternarEquipar(store, item),
      ),
      (true, false, _) when item.equipavel => (
        'Equipar',
        TurmoraColors.mint,
        () => _alternarEquipar(store, item),
      ),
      (true, false, _) => ('Na coleção', TurmoraColors.muted, null),
      (false, _, true) => (
        '${item.preco}',
        TurmoraColors.yellow,
        () => _confirmarCompra(store, item),
      ),
      _ => ('Só por marco', TurmoraColors.muted, null),
    };
    final comprando = !tem && item.vendavel;
    return GestureDetector(
      onTap: acao,
      child: Container(
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: acao == null
              ? TurmoraColors.background.withValues(alpha: 0.55)
              : cor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (comprando) ...[
              const MoedaIcon(tamanho: 17),
              const SizedBox(width: 5),
            ],
            if (equipado) ...[
              const Icon(
                Icons.check_rounded,
                size: 16,
                color: TurmoraColors.ink,
              ),
              const SizedBox(width: 3),
            ],
            Text(
              rotulo,
              style: TextStyle(
                color: acao == null ? TurmoraColors.muted : TurmoraColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _alternarEquipar(RankingLojaStore store, ItemLoja item) async {
    final equipado = _eu?.estaEquipado(item.id) ?? false;
    if (equipado) {
      await store.desequipar(widget.nomeJogador, item.id);
    } else {
      await store.equipar(widget.nomeJogador, item.id);
    }
    if (mounted) setState(() {});
  }

  Future<void> _confirmarCompra(RankingLojaStore store, ItemLoja item) async {
    final saldo = _eu?.moedas ?? 0;
    final preco = item.preco ?? 0;
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: TurmoraColors.surfaceRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          item.nome,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _previaItem(item, tamanho: 84),
            const SizedBox(height: 10),
            Text(
              item.descricao,
              textAlign: TextAlign.center,
              style: const TextStyle(color: TurmoraColors.muted),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const MoedaIcon(tamanho: 20),
                const SizedBox(width: 6),
                Text(
                  '$preco moedas',
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              saldo >= preco
                  ? 'Seu saldo depois: ${saldo - preco} moedas'
                  : 'Você tem $saldo — faltam ${preco - saldo}. '
                        'Jogue mais um pouco!',
              textAlign: TextAlign.center,
              style: const TextStyle(color: TurmoraColors.muted, fontSize: 13),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(
              'Voltar',
              style: TextStyle(color: TurmoraColors.muted),
            ),
          ),
          if (saldo >= preco)
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: TurmoraColors.yellow,
                foregroundColor: TurmoraColors.ink,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(
                'Comprar e equipar',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;
    final resultado = await store.comprar(widget.nomeJogador, item.id);
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${item.nome}: ${resultado.mensagem}')),
    );
  }

  Future<void> _detalheItem(RankingLojaStore store, ItemLoja item) async {
    final tem = _eu?.temItem(item.id) ?? false;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: TurmoraColors.surfaceRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          item.nome,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _previaItem(item, tamanho: 84),
            const SizedBox(height: 10),
            _Selo(
              rotulo: '${item.categoria.nome} • ${item.raridade.nome}'
                  .toUpperCase(),
              cor: _corRaridade(item.raridade),
            ),
            const SizedBox(height: 10),
            Text(
              item.descricao,
              textAlign: TextAlign.center,
              style: const TextStyle(color: TurmoraColors.muted),
            ),
            const SizedBox(height: 8),
            Text(
              tem
                  ? 'Já está na sua coleção.'
                  : item.vendavel
                  ? 'Custa ${item.preco} moedas na loja.'
                  : 'Premiação de marco — não vende na loja.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: TurmoraColors.paper,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: TurmoraColors.yellow,
              foregroundColor: TurmoraColors.ink,
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Entendi',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Peças comuns ----------

  /// Filtros escondidos atrás do botão redondo à esquerda,
  /// simétrico à ação redonda à direita (limpar), perto da base
  /// do conteúdo — linguagem da casca.
  Widget _linhaFiltros(List<Widget> chips) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            TurmoraBotaoRedondo(
              icone: Icons.tune_rounded,
              cor: TurmoraColors.yellow,
              tamanho: 46,
              tooltip: 'Filtros',
              onTap: () => setState(() => _filtrosAbertos = !_filtrosAbertos),
            ),
            const Spacer(),
            TurmoraBotaoRedondo(
              icone: Icons.filter_alt_off_rounded,
              cor: TurmoraColors.coral,
              tamanho: 46,
              tooltip: 'Limpar filtros',
              onTap: () => setState(() {
                _jogoFiltro = null;
                _categoriaFiltro = null;
                _pagina = 0;
              }),
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _filtrosAbertos
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < chips.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          chips[i],
                        ],
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _vazio(String mensagem, {String? rotuloBotao, VoidCallback? onBotao}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.emoji_events_outlined,
              size: 52,
              color: TurmoraColors.muted,
            ),
            const SizedBox(height: 14),
            Text(
              mensagem,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: TurmoraColors.paper,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
            if (rotuloBotao != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: TurmoraColors.yellow,
                  foregroundColor: TurmoraColors.ink,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 26,
                    vertical: 13,
                  ),
                ),
                onPressed: onBotao,
                child: Text(
                  rotuloBotao,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _plural(int quantidade, String singular, String plural) =>
      quantidade == 1 ? singular : plural;

  Color _corRaridade(ItemRaridade raridade) => switch (raridade) {
    ItemRaridade.comum => const Color(0xFF9FB4C7),
    ItemRaridade.raro => TurmoraColors.blue,
    ItemRaridade.epico => const Color(0xFFB388FF),
    ItemRaridade.lendario => TurmoraColors.yellow,
  };
}

/// Moeda da Turmora desenhada em código: disco dourado com estrela.
class MoedaIcon extends StatelessWidget {
  const MoedaIcon({super.key, this.tamanho = 20});
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tamanho,
      height: tamanho,
      child: CustomPaint(painter: _MoedaPainter()),
    );
  }
}

class _MoedaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final raio = size.shortestSide / 2;
    canvas.drawCircle(centro, raio, Paint()..color = const Color(0xFFE8A317));
    canvas.drawCircle(
      centro,
      raio * 0.82,
      Paint()..color = const Color(0xFFFFC83D),
    );
    canvas.drawCircle(
      centro,
      raio * 0.82,
      Paint()
        ..color = const Color(0xFFB97A0A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = raio * 0.09,
    );
    // Estrela central de 5 pontas.
    final caminho = Path();
    for (var i = 0; i < 10; i++) {
      final angulo = -1.5708 + i * 0.6283;
      final r = i.isEven ? raio * 0.52 : raio * 0.24;
      final ponto = Offset(
        centro.dx + r * math.cos(angulo),
        centro.dy + r * math.sin(angulo),
      );
      if (i == 0) {
        caminho.moveTo(ponto.dx, ponto.dy);
      } else {
        caminho.lineTo(ponto.dx, ponto.dy);
      }
    }
    caminho.close();
    canvas.drawPath(caminho, Paint()..color = const Color(0xFFB97A0A));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Troféu dos itens especiais, desenhado em código.
class _TrofeuPainter extends CustomPainter {
  const _TrofeuPainter({required this.cor});
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final pintura = Paint()..color = cor;
    final escura = Paint()..color = Color.lerp(cor, Colors.black, 0.35)!;
    // Taça.
    final taca = Path()
      ..moveTo(w * 0.26, h * 0.12)
      ..lineTo(w * 0.74, h * 0.12)
      ..quadraticBezierTo(w * 0.74, h * 0.52, w * 0.5, h * 0.58)
      ..quadraticBezierTo(w * 0.26, h * 0.52, w * 0.26, h * 0.12)
      ..close();
    canvas.drawPath(taca, pintura);
    // Alças.
    final alca = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.07;
    canvas.drawArc(
      Rect.fromLTWH(w * 0.08, h * 0.16, w * 0.24, h * 0.3),
      1.2,
      3.6,
      false,
      alca,
    );
    canvas.drawArc(
      Rect.fromLTWH(w * 0.68, h * 0.16, w * 0.24, h * 0.3),
      -1.9,
      3.6,
      false,
      alca,
    );
    // Haste e base.
    canvas.drawRect(
      Rect.fromLTWH(w * 0.44, h * 0.58, w * 0.12, h * 0.16),
      escura,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.3, h * 0.74, w * 0.4, h * 0.1),
        Radius.circular(w * 0.03),
      ),
      escura,
    );
    // Brilho.
    canvas.drawCircle(
      Offset(w * 0.4, h * 0.28),
      w * 0.05,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _TrofeuPainter oldDelegate) =>
      oldDelegate.cor != cor;
}

class _SaldoMoedas extends StatelessWidget {
  const _SaldoMoedas({required this.moedas});
  final int moedas;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: TurmoraColors.yellow.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            offset: const Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MoedaIcon(tamanho: 20),
          const SizedBox(width: 6),
          Text(
            '$moedas',
            style: const TextStyle(
              color: TurmoraColors.paper,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _BotaoRedondo extends StatelessWidget {
  const _BotaoRedondo({required this.icone, required this.onTap});
  final IconData icone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          shape: BoxShape.circle,
          border: Border.all(color: TurmoraColors.border),
        ),
        child: Icon(icone, color: TurmoraColors.paper, size: 20),
      ),
    );
  }
}

class _FiltroChip extends StatelessWidget {
  const _FiltroChip({
    required this.rotulo,
    required this.ativo,
    required this.onTap,
  });
  final String rotulo;
  final bool ativo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ativo
              ? TurmoraColors.coral
              : TurmoraColors.surface.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: ativo ? TurmoraColors.coral : TurmoraColors.border,
          ),
        ),
        child: Text(
          rotulo,
          style: TextStyle(
            color: ativo ? Colors.white : TurmoraColors.paper,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _Selo extends StatelessWidget {
  const _Selo({required this.rotulo, required this.cor});
  final String rotulo;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cor.withValues(alpha: 0.8)),
      ),
      child: Text(
        rotulo,
        style: TextStyle(
          color: cor,
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
          height: 1.1,
        ),
      ),
    );
  }
}

class _Paginador extends StatelessWidget {
  const _Paginador({
    required this.pagina,
    required this.paginas,
    required this.onMudar,
  });
  final int pagina;
  final int paginas;
  final ValueChanged<int> onMudar;

  @override
  Widget build(BuildContext context) {
    Widget seta(IconData icone, bool ativa, VoidCallback? onTap) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: TurmoraColors.surface.withValues(alpha: ativa ? 0.95 : 0.45),
            shape: BoxShape.circle,
            border: Border.all(color: TurmoraColors.border),
          ),
          child: Icon(
            icone,
            size: 20,
            color: ativa ? TurmoraColors.paper : TurmoraColors.muted,
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        seta(
          Icons.chevron_left_rounded,
          pagina > 0,
          pagina > 0 ? () => onMudar(pagina - 1) : null,
        ),
        const SizedBox(width: 14),
        Text(
          '${pagina + 1} de $paginas',
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 14),
        seta(
          Icons.chevron_right_rounded,
          pagina < paginas - 1,
          pagina < paginas - 1 ? () => onMudar(pagina + 1) : null,
        ),
      ],
    );
  }
}
