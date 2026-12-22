/// Telas do Ambiente da Noite da Turmora (frente F, 2026-12-19).
///
/// Uma tela só, que troca de página conforme a fase do modelo
/// ([AmbienteNoite], em `lib/game/ambiente_noite.dart`):
///
/// 1. **Lobby vivo** — quem entrou pelo QR, avatares animados,
///    anfitrião/bots marcados, código da sala e o ranking da noite
///    com moedas assim que o primeiro jogo termina;
/// 2. **Catálogo** — uma página por jogo (capa resumida na cor do
///    jogo, explicação e regras simples do guia), setas para
///    navegar, "Ver capa" abre a capa cheia ([CapaJogoScreen]) e o
///    voto marca os jogos que a pessoa quer na noite, com contagem
///    ao vivo;
/// 3. **Resultado + fila da noite** — votos de todos os jogos,
///    quais entraram e a ordem de jogar;
/// 4. **Configuração compartilhada** — página da parte geral do
///    anfitrião (rodadas, tempo, modo, quantos itens entram) e
///    página da votação de itens da turma (ex.: 8 categorias do
///    STOP), com resultado transparente antes de começar;
/// 5. **Entre jogos** — de volta ao ambiente: placar da noite,
///    moedas e voto do próximo passo (próximo da fila, revanche,
///    outro jogo ou encerrar);
/// 6. **Fim** — pódio da noite.
///
/// Regras da casa: páginas simples, **sem rolagem vertical** (nem
/// horizontal escondida: catálogo e itens paginam com setas/dots),
/// uma decisão por página, vetor em código, pt-BR. Reusa
/// [PlayerAvatar] animado, [RodapeTurmora]/[BotaoPrincipalTurmora]
/// e [EsperaQuemFaltaTurmora] do feedback, as cores/guia de cada
/// jogo e a capa cheia existente — sem editar nenhum deles.
///
/// ## Integração
///
/// ```dart
/// AmbienteNoiteScreen(
///   ambiente: ambiente,            // estado do anfitrião ou do solo
///   jogadorLocalId: meuId,
///   onMontarPersonagem: abrirEditorDeAvatar,
///   onIniciarJogo: (jogoId, geral, itens) async {
///     // Abre a sala daquele jogo já configurada e devolve os
///     // pontos finais por jogador; a tela registra no ambiente e
///     // volta para o entre-jogos sozinha.
///     return pontosFinais;
///   },
///   onMudou: (ambiente) => broadcastAmbiente(ambiente.toJson()),
/// )
/// ```
///
/// Sem [onIniciarJogo] (solo de teste), a fase "jogando" mostra um
/// botão de simular o resultado, para atravessar a noite inteira
/// sozinho. Bots votam sozinhos, com um respiro, em cada votação.
///
/// **Multiplayer (4.5.0):** com [onAcao], nenhuma ação muta o
/// modelo local — tudo vira `ambiente_acao` para o anfitrião
/// aplicar e redistribuir `ambiente_estado`; a tela só desenha o
/// estado recebido (etapa da configuração e resultado da votação
/// vêm sincronizados no modelo). Vale para convidado e anfitrião
/// (o anfitrião aplica na hora, no mesmo objeto). Bots não votam
/// no multiplayer e a fase "jogando" nunca simula resultado.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game/ambiente_noite.dart';
import 'brand.dart';
import 'capa_jogo.dart';
import 'feedback_turmora.dart';
import 'game_guide.dart';
import 'player_avatar.dart';

/// Abre o jogo escolhido já configurado e devolve os pontos finais
/// por id de jogador (`null` = partida cancelada, volta à fila).
typedef IniciarJogoAmbiente = Future<Map<String, int>?> Function(
  String jogoId,
  ConfiguracaoGeralAmbiente geral,
  List<String> itensSelecionados,
);

class AmbienteNoiteScreen extends StatefulWidget {
  const AmbienteNoiteScreen({
    super.key,
    required this.ambiente,
    required this.jogadorLocalId,
    this.onVoltar,
    this.onMontarPersonagem,
    this.onIniciarJogo,
    this.onMudou,
    this.onAcao,
    this.onMostrarQr,
    this.avisoConexao,
    this.onReconectar,
    this.aoTocarSom,
    this.sementeBots,
  });

  final AmbienteNoite ambiente;
  final String jogadorLocalId;
  final VoidCallback? onVoltar;
  final VoidCallback? onMontarPersonagem;
  final IniciarJogoAmbiente? onIniciarJogo;

  /// Chamado a cada mudança de estado (o anfitrião distribui o
  /// JSON para a sala; ver protocolo no modelo).
  final void Function(AmbienteNoite ambiente)? onMudou;

  /// Multiplayer: envia a ação do ambiente ao anfitrião (ou aplica
  /// no servidor local, se eu sou o anfitrião). Com isto ligado, a
  /// tela não muta o modelo — espera o `ambiente_estado` voltar.
  final void Function(Map<String, Object?> acao)? onAcao;

  /// Anfitrião: mostra o QR de entrada/instalação para a turma.
  final VoidCallback? onMostrarQr;

  /// Aviso de conexão caída (convidado), com reconexão em um toque.
  final String? avisoConexao;
  final VoidCallback? onReconectar;

  final SomCurtoTurmora? aoTocarSom;

  /// Semente dos votos/placares simulados dos bots (testes/prints).
  final int? sementeBots;

  @override
  State<AmbienteNoiteScreen> createState() => _AmbienteNoiteScreenState();
}

class _AmbienteNoiteScreenState extends State<AmbienteNoiteScreen> {
  AmbienteNoite get _a => widget.ambiente;
  String get _eu => widget.jogadorLocalId;
  bool get _souAnfitriao => _a.ehAnfitriao(_eu);
  bool get _multiplayer => widget.onAcao != null;
  late final math.Random _aleatorio = math.Random(widget.sementeBots);

  int _paginaCatalogo = 0;
  int _paginaItens = 0;
  bool _escolhendoOutroJogo = false;
  Timer? _timerBots;
  bool _jogandoAgora = false;

  @override
  void dispose() {
    _timerBots?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(AmbienteNoiteScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Estado novo vindo do anfitrião: reconcilia o estado local
    // para nenhuma página apontar para fora do conteúdo novo.
    if (oldWidget.ambiente.fase != widget.ambiente.fase ||
        oldWidget.ambiente.jogoAtualId != widget.ambiente.jogoAtualId) {
      _escolhendoOutroJogo = false;
      _jogandoAgora = false;
      _paginaCatalogo = 0;
      _paginaItens = 0;
      if (_multiplayer) _timerBots?.cancel();
    }
    _paginaCatalogo = _paginaCatalogo.clamp(0, catalogoAmbiente.length - 1);
    final paginasItens = (_a.itensConfig.length / 8).ceil();
    _paginaItens = paginasItens == 0
        ? 0
        : _paginaItens.clamp(0, paginasItens - 1);
  }

  /// Funil de toda ação do ambiente. Solo: aplica no modelo e
  /// avisa. Multiplayer: manda `ambiente_acao` e espera o estado
  /// autoritativo voltar — nada muda localmente antes da hora.
  void _executar(
    Map<String, Object?> acao,
    ResultadoAmbiente Function() local, {
    VoidCallback? aoOk,
  }) {
    final enviar = widget.onAcao;
    if (enviar != null) {
      enviar(acao);
      if (mounted) setState(() {});
      return;
    }
    final resultado = local();
    if (resultado.ok) aoOk?.call();
    _avisar(resultado);
  }

  void _mudou() {
    widget.onMudou?.call(_a);
    if (mounted) setState(() {});
  }

  void _avisar(ResultadoAmbiente resultado) {
    if (resultado.ok) {
      _mudou();
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(resultado.motivo)));
    setState(() {});
  }

  /// Bots votam com um respiro depois que a votação abre, para a
  /// pessoa ver a contagem se mexer (e não tudo já pronto).
  void _agendarBots(void Function() votar) {
    if (_multiplayer) return; // na sala, quem vota é a turma
    _timerBots?.cancel();
    _timerBots = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      votar();
      _mudou();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(
        child: SafeArea(
          child: Column(
            children: [
              if (widget.avisoConexao != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: _cartao(TurmoraColors.coral),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.wifi_off_rounded,
                          color: TurmoraColors.ink,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.avisoConexao!,
                            style: const TextStyle(
                              color: TurmoraColors.ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (widget.onReconectar != null)
                          TextButton(
                            onPressed: widget.onReconectar,
                            child: const Text(
                              'Reconectar',
                              style: TextStyle(
                                color: TurmoraColors.ink,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: switch (_a.fase) {
                  FaseAmbiente.lobby => _lobby(context),
                  FaseAmbiente.catalogo => _catalogo(context),
                  FaseAmbiente.fila =>
                    _a.mostrarResultadoJogos
                        ? _resultadoJogos(context)
                        : _fila(context),
                  FaseAmbiente.configuracao => _configuracao(context),
                  FaseAmbiente.jogando => _jogando(context),
                  FaseAmbiente.entreJogos => _entreJogos(context),
                  FaseAmbiente.fim => _fim(context),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Peças comuns -------------------------------------------------

  Widget _cabecalho(String titulo, String subtitulo) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              titulo,
              maxLines: 1,
              style: const TextStyle(
                color: TurmoraColors.paper,
                fontSize: 27,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitulo,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              color: TurmoraColors.muted,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cartao(Color cor, {Color borda = TurmoraColors.ink}) {
    return BoxDecoration(
      color: cor,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: borda, width: 2.5),
      boxShadow: [BoxShadow(color: borda, offset: const Offset(0, 4))],
    );
  }

  Widget _avatar(JogadorAmbiente jogador, double tamanho) {
    return PlayerAvatar(
      avatarId: jogador.avatarId,
      corId: jogador.corId,
      size: tamanho,
      estilo: AvatarStyle.decode(jogador.estilo),
      animado: true,
    );
  }

  Widget _selo(String texto, Color cor, {IconData? icone}) {
    // FittedBox: em célula estreita ou fonte grande do sistema, o
    // selo encolhe em vez de estourar a linha.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: cor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: TurmoraColors.ink, width: 1.6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icone != null) ...[
              Icon(icone, size: 11, color: TurmoraColors.ink),
              const SizedBox(width: 3),
            ],
            Text(
              texto,
              style: const TextStyle(
                color: TurmoraColors.ink,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Espera de quem falta confirmar a urna atual (feedback padrão).
  Widget _espera(UrnaAmbiente urna, {double tamanho = 44}) {
    return EsperaQuemFaltaTurmora(
      titulo: 'Quem já confirmou',
      tamanhoAvatar: tamanho,
      jogadores: [
        for (final jogador in _a.votantes)
          JogadorEsperaTurmora(
            nome: jogador.nome,
            avatarId: jogador.avatarId,
            corId: jogador.corId,
            confirmado: urna.confirmou(jogador.id),
            voce: jogador.id == _eu,
          ),
      ],
      avatarBuilder: (jogador, tamanhoAvatar) {
        final completo = _a.jogadores.firstWhere(
          (j) => j.nome == jogador.nome && j.avatarId == jogador.avatarId,
          orElse: () => _a.jogadores.first,
        );
        return _avatar(completo, tamanhoAvatar);
      },
    );
  }

  Widget _dots(int total, int atual) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < total; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == atual ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == atual
                  ? TurmoraColors.yellow
                  : TurmoraColors.paper.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
      ],
    );
  }

  Widget _seta(IconData icone, VoidCallback? onTap, String rotulo) {
    return Semantics(
      button: true,
      label: rotulo,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: _cartao(
            onTap == null ? TurmoraColors.surface : TurmoraColors.paper,
          ),
          child: Icon(
            icone,
            color: onTap == null ? TurmoraColors.muted : TurmoraColors.ink,
            size: 26,
          ),
        ),
      ),
    );
  }

  // --- Lobby --------------------------------------------------------

  Widget _lobby(BuildContext context) {
    final placar = _a.placarNoite;
    final temPlacar = _a.historico.isNotEmpty;
    return Column(
      children: [
        _cabecalho(
          'AMBIENTE DA NOITE',
          _a.codigoSala.isEmpty
              ? 'A turma entra pelo QR, monta o personagem e vota nos jogos.'
              : 'Sala ${_a.codigoSala} · a turma entra pelo QR e monta o personagem.',
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                Expanded(child: _gradeJogadores()),
                _comoFuncionaNoite(),
                const SizedBox(height: 12),
                if (temPlacar) ...[
                  const SizedBox(height: 10),
                  _faixaRanking(placar),
                ],
                if (widget.onMostrarQr != null) ...[
                  const SizedBox(height: 12),
                  _botaoSecundario(
                    icone: Icons.qr_code_2_rounded,
                    rotulo: 'Mostrar QR para a turma entrar',
                    onTap: widget.onMostrarQr!,
                  ),
                ],
                if (widget.onMontarPersonagem != null) ...[
                  const SizedBox(height: 12),
                  _botaoSecundario(
                    icone: Icons.face_retouching_natural_rounded,
                    rotulo: 'Montar meu personagem',
                    onTap: widget.onMontarPersonagem!,
                  ),
                ],
              ],
            ),
          ),
        ),
        RodapeTurmora(
          rotuloPrincipal: _souAnfitriao
              ? 'Abrir o catálogo de jogos'
              : (_a.jogadorPorId(_eu)?.pronto ?? false)
              ? 'Pronto! Esperando o anfitrião'
              : 'Estou pronto',
          iconePrincipal: _souAnfitriao
              ? Icons.how_to_vote_rounded
              : Icons.check_rounded,
          onPrincipal: _souAnfitriao
              ? () => _executar(
                  {'acao': 'abrir_catalogo'},
                  () => _a.abrirCatalogo(_eu),
                  aoOk: () {
                    _paginaCatalogo = 0;
                    _agendarBots(() => _a.botsVotamJogos(_aleatorio));
                  },
                )
              : () => _executar({
                  'acao': 'pronto',
                  'pronto': true,
                }, () => _a.marcarPronto(_eu, true)),
          onVoltar: widget.onVoltar,
          aoTocarSom: widget.aoTocarSom,
        ),
      ],
    );
  }

  /// Resumo da noite em 3 passos, para quem acabou de entrar.
  Widget _comoFuncionaNoite() {
    const passos = [
      (Icons.how_to_vote_rounded, 'Votem nos jogos'),
      (Icons.queue_music_rounded, 'Fila da noite'),
      (Icons.tune_rounded, 'Configurem juntos'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: _cartao(
        TurmoraColors.surfaceRaised,
        borda: TurmoraColors.paper,
      ),
      child: Row(
        children: [
          for (var i = 0; i < passos.length; i++) ...[
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(passos[i].$1, color: TurmoraColors.yellow, size: 26),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      passos[i].$2,
                      maxLines: 1,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < passos.length - 1)
              const Icon(
                Icons.arrow_forward_rounded,
                color: TurmoraColors.muted,
                size: 18,
              ),
          ],
        ],
      ),
    );
  }

  Widget _gradeJogadores() {
    final jogadores = _a.jogadores;
    return LayoutBuilder(
      builder: (context, constraints) {
        final colunas = constraints.maxWidth > constraints.maxHeight ? 6 : 3;
        final linhas = (jogadores.length / colunas).ceil().clamp(1, 4);
        final larguraCelula = constraints.maxWidth / colunas;
        final alturaCelula = math.min(constraints.maxHeight / linhas, 215.0);
        final tamanhoAvatar = math
            .min(larguraCelula * 0.62, alturaCelula * 0.52)
            .clamp(38.0, 92.0);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var linha = 0; linha < linhas; linha++)
              SizedBox(
                height: alturaCelula,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (
                      var coluna = 0;
                      coluna < colunas &&
                          linha * colunas + coluna < jogadores.length;
                      coluna++
                    )
                      SizedBox(
                        width: larguraCelula,
                        child: _celulaJogador(
                          jogadores[linha * colunas + coluna],
                          tamanhoAvatar,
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

  Widget _celulaJogador(JogadorAmbiente jogador, double tamanhoAvatar) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _avatar(jogador, tamanhoAvatar),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            jogador.id == _eu ? '${jogador.nome} (você)' : jogador.nome,
            maxLines: 1,
            style: const TextStyle(
              color: TurmoraColors.paper,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          runSpacing: 3,
          children: [
            if (jogador.ehAnfitriao)
              _selo(
                'anfitrião',
                TurmoraColors.yellow,
                icone: Icons.star_rounded,
              ),
            if (jogador.ehBot) _selo('bot', TurmoraColors.mint),
            if (jogador.pronto && !jogador.ehBot)
              _selo('pronto', TurmoraColors.mint, icone: Icons.check_rounded),
            if (jogador.moedasNoite > 0)
              _selo(
                '${jogador.moedasNoite}',
                const Color(0xFFFFD54F),
                icone: Icons.monetization_on_rounded,
              ),
          ],
        ),
      ],
    );
  }

  Widget _faixaRanking(List<JogadorAmbiente> placar) {
    final pontos = _a.pontosNoite;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: _cartao(TurmoraColors.paper),
      child: Row(
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            color: TurmoraColors.ink,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                [
                  for (var i = 0; i < math.min(3, placar.length); i++)
                    '${i + 1}º ${placar[i].nome} · ${pontos[placar[i].id] ?? 0} pts · ${placar[i].moedasNoite} moedas',
                ].join('   '),
                maxLines: 1,
                style: const TextStyle(
                  color: TurmoraColors.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _botaoSecundario({
    required IconData icone,
    required String rotulo,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: rotulo,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: _cartao(
            TurmoraColors.surfaceRaised,
            borda: TurmoraColors.paper,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, color: TurmoraColors.paper, size: 22),
              const SizedBox(width: 9),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    rotulo,
                    maxLines: 1,
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Catálogo e votação de jogos ----------------------------------

  Widget _catalogo(BuildContext context) {
    final urna = _a.urnaJogos!;
    final jogo = catalogoAmbiente[_paginaCatalogo];
    final meus = urna.votosDe(_eu);
    final jaConfirmei = urna.confirmou(_eu);
    final todosConfirmaram = _a.votacaoJogosCompleta;
    final deitada =
        MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;

    return Column(
      children: [
        _cabecalho(
          'QUAIS JOGOS HOJE?',
          jaConfirmei
              ? 'Seu voto travou. A contagem continua ao vivo.'
              : 'Navegue, veja as regras e escolha ${_a.votosJogosPorPessoa} jogos (${meus.length}/${_a.votosJogosPorPessoa}).',
        ),
        SizedBox(height: deitada ? 4 : 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _cartaoCatalogo(
                jogo,
                escolhido: meus.contains(jogo.id),
                jaConfirmei: jaConfirmei,
                votosAoVivo: urna.contagem()[jogo.id] ?? 0,
                deitada: deitada,
              ),
            ),
          ),
        ),
        SizedBox(height: deitada ? 6 : 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            children: [
              _seta(
                Icons.arrow_back_rounded,
                _paginaCatalogo > 0
                    ? () => setState(() => _paginaCatalogo--)
                    : null,
                'Jogo anterior',
              ),
              Expanded(child: _dots(catalogoAmbiente.length, _paginaCatalogo)),
              _seta(
                Icons.arrow_forward_rounded,
                _paginaCatalogo < catalogoAmbiente.length - 1
                    ? () => setState(() => _paginaCatalogo++)
                    : null,
                'Próximo jogo',
              ),
            ],
          ),
        ),
        if (jaConfirmei && !deitada) ...[
          const SizedBox(height: 10),
          _espera(urna, tamanho: 34),
        ],
        RodapeTurmora(
          rotuloPrincipal: !jaConfirmei
              ? 'Confirmar meus ${_a.votosJogosPorPessoa} jogos'
              : todosConfirmaram && _souAnfitriao
              ? 'Fechar e montar a fila'
              : 'Esperando a turma confirmar',
          iconePrincipal: Icons.how_to_vote_rounded,
          onPrincipal: !jaConfirmei
              ? (meus.length == _a.votosJogosPorPessoa
                    ? () => _executar({
                        'acao': 'confirmar_jogos',
                      }, () => _a.confirmarVotosJogos(_eu))
                    : null)
              : todosConfirmaram && _souAnfitriao
              ? () => _executar({
                  'acao': 'fechar_jogos',
                }, () => _a.fecharVotacaoJogos(_eu))
              : null,
          aoTocarSom: widget.aoTocarSom,
        ),
      ],
    );
  }

  /// Cartão de um jogo no catálogo: capa resumida na cor do jogo,
  /// explicação e regras simples. Deitado vira duas colunas.
  Widget _cartaoCatalogo(
    JogoCatalogoAmbiente jogo, {
    required bool escolhido,
    required bool jaConfirmei,
    required int votosAoVivo,
    required bool deitada,
  }) {
    final guia = gameGuideBySlug(jogo.id)!;
    final identidade = guia.identidade;

    final selos = Row(
      children: [
        _selo(jogo.jogadores, identidade.destaque),
        const Spacer(),
        _selo(
          '$votosAoVivo ${votosAoVivo == 1 ? 'voto' : 'votos'}',
          identidade.papel,
          icone: Icons.how_to_vote_rounded,
        ),
      ],
    );
    final nome = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!deitada) ...[
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: identidade.destaque,
              shape: BoxShape.circle,
              border: Border.all(color: TurmoraColors.ink, width: 3),
              boxShadow: const [
                BoxShadow(color: TurmoraColors.ink, offset: Offset(0, 4)),
              ],
            ),
            child: Icon(
              _iconeDoJogo(jogo.id),
              color: TurmoraColors.ink,
              size: 36,
            ),
          ),
          const SizedBox(height: 12),
        ],
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            jogo.nome,
            maxLines: 1,
            style: TextStyle(
              color: identidade.papel,
              fontSize: deitada ? 40 : 44,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
              height: 1,
            ),
          ),
        ),
        Text(
          jogo.subtitulo,
          style: TextStyle(
            color: identidade.destaque,
            fontSize: deitada ? 15 : 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: deitada ? 4 : 8),
        Text(
          jogo.chamada,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: TextStyle(
            color: identidade.papel.withValues(alpha: 0.92),
            fontSize: deitada ? 13.5 : 15.5,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
        ),
      ],
    );
    final regras = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: identidade.papel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TurmoraColors.ink, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Como é: ${guia.objective}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: TurmoraColors.ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Para vencer: ${guia.win}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: TurmoraColors.ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
    final botoes = Row(
      children: [
        Expanded(
          child: _botaoSecundario(
            icone: Icons.auto_stories_rounded,
            rotulo: 'Ver capa e regras',
            onTap: () => _abrirCapa(jogo),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            button: true,
            label: escolhido
                ? 'Tirar ${jogo.nome} da minha lista'
                : 'Quero jogar ${jogo.nome}',
            child: GestureDetector(
              onTap: jaConfirmei
                  ? null
                  : () => _executar({
                      'acao': 'votar_jogo',
                      'jogoId': jogo.id,
                    }, () => _a.votarJogo(_eu, jogo.id)),
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: _cartao(
                  escolhido ? TurmoraColors.mint : identidade.destaque,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      escolhido
                          ? Icons.check_circle_rounded
                          : Icons.favorite_rounded,
                      color: TurmoraColors.ink,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          escolhido ? 'Na minha lista' : 'Quero jogar',
                          maxLines: 1,
                          style: const TextStyle(
                            color: TurmoraColors.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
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
      ],
    );

    return Container(
      key: ValueKey(jogo.id),
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        deitada ? 12 : 16,
        20,
        deitada ? 10 : 14,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [identidade.fundoClaro, identidade.fundo],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: identidade.destaque, width: 3),
        boxShadow: [
          BoxShadow(color: identidade.destaque, offset: const Offset(0, 5)),
        ],
      ),
      child: deitada
          ? Row(
              children: [
                Expanded(
                  child: Column(
                    children: [selos, const Spacer(), nome, const Spacer()],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [regras, const SizedBox(height: 10), botoes],
                  ),
                ),
              ],
            )
          : Column(
              children: [
                selos,
                const Spacer(),
                nome,
                const Spacer(),
                regras,
                const SizedBox(height: 10),
                botoes,
              ],
            ),
    );
  }

  IconData _iconeDoJogo(String jogoId) => switch (jogoId) {
    'ultima-palavra' => Icons.chat_bubble_rounded,
    'stop' => Icons.timer_rounded,
    'desenho' => Icons.brush_rounded,
    'impostor' => Icons.theater_comedy_rounded,
    'mimica' => Icons.accessibility_new_rounded,
    'quem-sou-eu' => Icons.badge_rounded,
    'devaneio' => Icons.nightlight_round,
    'golpe' => Icons.account_balance_rounded,
    _ => Icons.sports_esports_rounded,
  };

  void _abrirCapa(JogoCatalogoAmbiente jogo) {
    final jogoTurmora = JogoTurmora.porSlug(jogo.id);
    if (jogoTurmora == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (capaContext) => CapaJogoScreen(
          jogo: jogoTurmora,
          onEntrar: () => Navigator.of(capaContext).pop(),
          onVoltar: () => Navigator.of(capaContext).pop(),
        ),
      ),
    );
  }

  /// Resultado transparente da votação de jogos: todos os votos,
  /// quem entrou na fila destacado.
  Widget _resultadoJogos(BuildContext context) {
    final ordenados = [...catalogoAmbiente]
      ..sort((x, y) {
        final porVotos = (_a.contagemJogos[y.id] ?? 0).compareTo(
          _a.contagemJogos[x.id] ?? 0,
        );
        if (porVotos != 0) return porVotos;
        final posX = _a.fila.indexOf(x.id);
        final posY = _a.fila.indexOf(y.id);
        return (posX < 0 ? 99 : posX).compareTo(posY < 0 ? 99 : posY);
      });
    final maior = ordenados
        .map((j) => _a.contagemJogos[j.id] ?? 0)
        .fold(1, math.max);
    return Column(
      children: [
        _cabecalho(
          'RESULTADO DA VOTAÇÃO',
          'Os ${_a.jogosNaFila} mais votados entram na fila da noite, nesta ordem.',
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                for (final jogo in ordenados) ...[
                  Expanded(
                    child: _linhaResultado(
                      rotulo: jogo.nome,
                      detalhe: jogo.subtitulo,
                      votos: _a.contagemJogos[jogo.id] ?? 0,
                      maior: maior,
                      entrou: _a.fila.contains(jogo.id),
                      posicao: _a.fila.indexOf(jogo.id),
                      cor: gameGuideBySlug(jogo.id)!.identidade.destaque,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
        RodapeTurmora(
          rotuloPrincipal: _souAnfitriao
              ? 'Ver a fila da noite'
              : 'Esperando o anfitrião',
          iconePrincipal: Icons.queue_music_rounded,
          onPrincipal: _souAnfitriao
              ? () => _executar({'acao': 'ver_fila'}, () => _a.verFila(_eu))
              : null,
          aoTocarSom: widget.aoTocarSom,
        ),
      ],
    );
  }

  Widget _linhaResultado({
    required String rotulo,
    required String detalhe,
    required int votos,
    required int maior,
    required bool entrou,
    required int posicao,
    required Color cor,
  }) {
    return Opacity(
      opacity: entrou ? 1 : 0.55,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: _cartao(
          entrou ? TurmoraColors.paper : TurmoraColors.surface,
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: entrou ? cor : TurmoraColors.muted,
                shape: BoxShape.circle,
                border: Border.all(color: TurmoraColors.ink, width: 2),
              ),
              child: Text(
                entrou ? '${posicao + 1}' : '—',
                style: const TextStyle(
                  color: TurmoraColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      detalhe.isEmpty ? rotulo : '$rotulo · $detalhe',
                      maxLines: 1,
                      style: TextStyle(
                        color: entrou ? TurmoraColors.ink : TurmoraColors.paper,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: votos / maior,
                      minHeight: 6,
                      backgroundColor: TurmoraColors.ink.withValues(
                        alpha: 0.15,
                      ),
                      color: cor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '$votos ${votos == 1 ? 'voto' : 'votos'}',
              style: TextStyle(
                color: entrou ? TurmoraColors.ink : TurmoraColors.paper,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (entrou) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF1E9E6A),
                size: 22,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // --- Fila da noite --------------------------------------------------

  Widget _fila(BuildContext context) {
    final proximo = _a.proximoDaFila;
    final jogoProximo = proximo == null ? null : jogoCatalogoPorId(proximo);
    return Column(
      children: [
        _cabecalho(
          'FILA DA NOITE',
          _a.historico.isEmpty
              ? 'O anfitrião inicia um por um. Entre jogos, todo mundo volta para cá.'
              : 'Próximo passo votado pela turma. O anfitrião inicia quando quiser.',
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                if (_a.historico.isNotEmpty) ...[
                  _faixaRanking(_a.placarNoite),
                  const SizedBox(height: 12),
                ],
                for (var i = 0; i < _a.fila.length; i++) ...[
                  Expanded(child: _cartaoFila(i)),
                  const SizedBox(height: 10),
                ],
                if (_a.fila.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Text(
                        'A fila acabou.',
                        style: TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        RodapeTurmora(
          rotuloPrincipal: jogoProximo == null
              ? 'Encerrar a noite'
              : _souAnfitriao
              ? 'Configurar o ${jogoProximo.nome}'
              : 'Esperando o anfitrião iniciar',
          iconePrincipal: Icons.play_arrow_rounded,
          onPrincipal: jogoProximo == null
              ? (_souAnfitriao
                    ? () => _executar({
                        'acao': 'encerrar',
                      }, () => _a.encerrarNoite(_eu))
                    : null)
              : _souAnfitriao
              ? () => _executar(
                  {'acao': 'iniciar_configuracao'},
                  () => _a.iniciarConfiguracao(_eu),
                  aoOk: () => _paginaItens = 0,
                )
              : null,
          aoTocarSom: widget.aoTocarSom,
        ),
      ],
    );
  }

  Widget _cartaoFila(int indice) {
    final jogo = jogoCatalogoPorId(_a.fila[indice])!;
    final identidade = gameGuideBySlug(jogo.id)!.identidade;
    final votos = _a.contagemJogos[jogo.id];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [identidade.fundoClaro, identidade.fundo],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: indice == 0 ? identidade.destaque : TurmoraColors.border,
          width: indice == 0 ? 3 : 1.5,
        ),
        boxShadow: indice == 0
            ? [
                BoxShadow(
                  color: identidade.destaque,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: identidade.destaque,
              shape: BoxShape.circle,
              border: Border.all(color: TurmoraColors.ink, width: 2.5),
            ),
            child: Text(
              '${indice + 1}',
              style: const TextStyle(
                color: TurmoraColors.ink,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    jogo.nome,
                    maxLines: 1,
                    style: TextStyle(
                      color: identidade.papel,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    jogo.subtitulo,
                    maxLines: 1,
                    style: TextStyle(
                      color: identidade.destaque,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  jogo.chamada,
                  maxLines: 2,
                  style: TextStyle(
                    color: identidade.papel.withValues(alpha: 0.9),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  jogo.jogadores,
                  maxLines: 1,
                  style: TextStyle(
                    color: identidade.papel.withValues(alpha: 0.65),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (votos != null) _selo('$votos votos', identidade.papel),
          if (indice == 0) ...[
            const SizedBox(width: 8),
            _selo('a seguir', TurmoraColors.mint),
          ],
        ],
      ),
    );
  }

  // --- Configuração compartilhada -----------------------------------

  /// Concordância do rótulo de itens ("categorias" é feminino,
  /// "temas" é masculino).
  bool _feminino(String rotulo) => rotulo == 'categorias';
  String _nos(String rotulo) => _feminino(rotulo) ? 'nas' : 'nos';
  String _quantos(String rotulo) => _feminino(rotulo) ? 'Quantas' : 'Quantos';
  String _meus(String rotulo) => _feminino(rotulo) ? 'minhas' : 'meus';

  void _definirGeral(ConfiguracaoGeralAmbiente geral) {
    _executar({
      'acao': 'definir_geral',
      'rodadas': geral.rodadas,
      'tempoSegundos': geral.tempoSegundos,
      'modo': geral.modo,
    }, () => _a.definirConfiguracaoGeral(_eu, geral));
  }

  Widget _configuracao(BuildContext context) {
    return switch (_a.etapaConfiguracao) {
      0 => _configGeral(context),
      1 => _configItens(context),
      _ => _configResultado(context),
    };
  }

  Widget _configGeral(BuildContext context) {
    final jogo = jogoCatalogoPorId(_a.jogoAtualId!)!;
    final geral = _a.configuracaoAtual;
    final rotuloItens = rotuloItensConfig(jogo.id);
    return Column(
      children: [
        _cabecalho(
          'CONFIGURAR O ${jogo.nome}',
          _souAnfitriao
              ? 'Você monta a parte geral. Depois a turma vota ${_nos(rotuloItens)} $rotuloItens.'
              : 'O anfitrião monta a parte geral. Depois você vota ${_nos(rotuloItens)} $rotuloItens.',
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: _cartao(
                    gameGuideBySlug(jogo.id)!.identidade.fundoClaro,
                    borda: gameGuideBySlug(jogo.id)!.identidade.destaque,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _iconeDoJogo(jogo.id),
                        color: gameGuideBySlug(jogo.id)!.identidade.destaque,
                        size: 34,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${jogo.nome} · ${jogo.subtitulo}',
                                maxLines: 1,
                                style: const TextStyle(
                                  color: TurmoraColors.paper,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            Text(
                              jogo.chamada,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: TurmoraColors.muted,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _linhaStepper(
                  icone: Icons.repeat_rounded,
                  rotulo: 'Rodadas',
                  valor: '${geral.rodadas}',
                  onMenos: _souAnfitriao
                      ? () => _definirGeral(
                          geral.copyWith(rodadas: geral.rodadas - 1),
                        )
                      : null,
                  onMais: _souAnfitriao
                      ? () => _definirGeral(
                          geral.copyWith(rodadas: geral.rodadas + 1),
                        )
                      : null,
                ),
                const SizedBox(height: 10),
                _linhaStepper(
                  icone: Icons.timer_rounded,
                  rotulo: 'Tempo por rodada',
                  valor: '${geral.tempoSegundos}s',
                  onMenos: _souAnfitriao
                      ? () => _definirGeral(
                          geral.copyWith(
                            tempoSegundos: geral.tempoSegundos - 15,
                          ),
                        )
                      : null,
                  onMais: _souAnfitriao
                      ? () => _definirGeral(
                          geral.copyWith(
                            tempoSegundos: geral.tempoSegundos + 15,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 10),
                _linhaStepper(
                  icone: Icons.how_to_vote_rounded,
                  rotulo: '${_quantos(rotuloItens)} $rotuloItens entram',
                  valor: '${_a.quantidadeItens}',
                  onMenos: _souAnfitriao
                      ? () => _executar(
                          {
                            'acao': 'definir_quantidade',
                            'quantidade': _a.quantidadeItens - 1,
                          },
                          () => _a.definirQuantidadeItens(
                            _eu,
                            _a.quantidadeItens - 1,
                          ),
                        )
                      : null,
                  onMais: _souAnfitriao
                      ? () => _executar(
                          {
                            'acao': 'definir_quantidade',
                            'quantidade': _a.quantidadeItens + 1,
                          },
                          () => _a.definirQuantidadeItens(
                            _eu,
                            _a.quantidadeItens + 1,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 14),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Modo da partida',
                    style: TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final modo in const [
                      ('classico', 'Clássico'),
                      ('familia', 'Família'),
                      ('relampago', 'Relâmpago'),
                      ('maratona', 'Maratona'),
                    ]) ...[
                      Expanded(
                        child: _chipModo(
                          rotulo: modo.$2,
                          selecionado: geral.modo == modo.$1,
                          onTap: _souAnfitriao
                              ? () => _definirGeral(
                                  // No REMATE o modo é um preset de
                                  // rodadas/tempo: trocar o chip ajusta
                                  // os steppers (dá para mexer depois).
                                  jogo.id == 'ultima-palavra'
                                      ? switch (modo.$1) {
                                          'relampago' => geral.copyWith(
                                            modo: modo.$1,
                                            rodadas: 3,
                                            tempoSegundos: 30,
                                          ),
                                          'maratona' => geral.copyWith(
                                            modo: modo.$1,
                                            rodadas: 12,
                                            tempoSegundos: 60,
                                          ),
                                          _ => geral.copyWith(
                                            modo: modo.$1,
                                            rodadas: 5,
                                            tempoSegundos: 60,
                                          ),
                                        }
                                      : geral.copyWith(modo: modo.$1),
                                )
                              : null,
                        ),
                      ),
                      if (modo.$1 != 'maratona') const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: _cartao(
                    TurmoraColors.surfaceRaised,
                    borda: TurmoraColors.paper,
                  ),
                  child: Text(
                    'A seguir: cada pessoa escolhe ${_a.quantidadeItens} $rotuloItens '
                    'e entram os ${_a.quantidadeItens} mais votados pela turma.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.zero,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: _cartao(
                        TurmoraColors.surfaceRaised,
                        borda: TurmoraColors.paper,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _a.jogadores.length == 1
                                ? 'Quem está na noite'
                                : 'Quem está na noite (${_a.jogadores.length})',
                            style: const TextStyle(
                              color: TurmoraColors.paper,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 8),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final jogador in _a.jogadores.take(
                                  12,
                                )) ...[
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _avatar(jogador, 34),
                                      const SizedBox(height: 4),
                                      Text(
                                        jogador.id == _eu
                                            ? '${jogador.nome} (você)'
                                            : jogador.nome,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: jogador.conectado
                                              ? TurmoraColors.paper
                                              : TurmoraColors.muted,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 10),
                                ],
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
          ),
        ),
        RodapeTurmora(
          rotuloPrincipal: _souAnfitriao
              ? 'Votar ${_nos(rotuloItens)} $rotuloItens'
              : 'Esperando o anfitrião liberar a votação',
          iconePrincipal: Icons.arrow_forward_rounded,
          onPrincipal: _souAnfitriao
              ? () => _executar(
                  {'acao': 'avancar_etapa', 'etapa': 1},
                  () => _a.avancarEtapaConfiguracao(_eu, 1),
                  aoOk: () {
                    _paginaItens = 0;
                    _agendarBots(() => _a.botsVotamItens(_aleatorio));
                  },
                )
              : null,
          aoTocarSom: widget.aoTocarSom,
        ),
      ],
    );
  }

  Widget _linhaStepper({
    required IconData icone,
    required String rotulo,
    required String valor,
    required VoidCallback? onMenos,
    required VoidCallback? onMais,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: _cartao(TurmoraColors.paper),
      child: Row(
        children: [
          Icon(icone, color: TurmoraColors.ink, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                rotulo,
                maxLines: 1,
                style: const TextStyle(
                  color: TurmoraColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          _botaoStepper(Icons.remove_rounded, onMenos, 'Diminuir $rotulo'),
          SizedBox(
            width: 58,
            child: Text(
              valor,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: TurmoraColors.ink,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          _botaoStepper(Icons.add_rounded, onMais, 'Aumentar $rotulo'),
        ],
      ),
    );
  }

  Widget _botaoStepper(IconData icone, VoidCallback? onTap, String rotulo) {
    return Semantics(
      button: true,
      label: rotulo,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: onTap == null
                ? TurmoraColors.muted.withValues(alpha: 0.4)
                : TurmoraColors.yellow,
            shape: BoxShape.circle,
            border: Border.all(color: TurmoraColors.ink, width: 2),
          ),
          child: Icon(icone, color: TurmoraColors.ink, size: 24),
        ),
      ),
    );
  }

  Widget _chipModo({
    required String rotulo,
    required bool selecionado,
    required VoidCallback? onTap,
  }) {
    return Semantics(
      button: true,
      label: 'Modo $rotulo',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: _cartao(
            selecionado ? TurmoraColors.yellow : TurmoraColors.paper,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              rotulo,
              maxLines: 1,
              style: const TextStyle(
                color: TurmoraColors.ink,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _configItens(BuildContext context) {
    final jogo = jogoCatalogoPorId(_a.jogoAtualId!)!;
    final urna = _a.urnaItens;
    final rotuloItens = rotuloItensConfig(jogo.id);
    if (urna == null) {
      return Column(
        children: [
          _cabecalho(
            'CONFIGURAR O ${jogo.nome}',
            'Este jogo não tem itens para votar.',
          ),
          const Spacer(),
          RodapeTurmora(
            rotuloPrincipal: _souAnfitriao
                ? 'Ver o resumo'
                : 'Esperando o anfitrião',
            onPrincipal: _souAnfitriao
                ? () => _executar({
                    'acao': 'fechar_itens',
                  }, () => _a.fecharVotacaoItens(_eu))
                : null,
            aoTocarSom: widget.aoTocarSom,
          ),
        ],
      );
    }
    const porPagina = 8;
    final paginas = (_a.itensConfig.length / porPagina).ceil();
    final inicio = _paginaItens * porPagina;
    final daPagina = _a.itensConfig.skip(inicio).take(porPagina).toList();
    final meus = urna.votosDe(_eu);
    final jaConfirmei = urna.confirmou(_eu);
    final todosConfirmaram = _a.votacaoItensCompleta;
    final aoVivo = urna.contagem();

    return Column(
      children: [
        _cabecalho(
          'VOTE ${_nos(rotuloItens).toUpperCase()} ${rotuloItens.toUpperCase()}',
          jaConfirmei
              ? 'Seu voto travou. Entram os ${_a.quantidadeItens} mais votados.'
              : 'Escolha ${_a.quantidadeItens} $rotuloItens (${meus.length}/${_a.quantidadeItens}). Entram os mais votados.',
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                for (var linha = 0; linha < 4; linha++) ...[
                  Expanded(
                    child: Row(
                      children: [
                        for (var coluna = 0; coluna < 2; coluna++) ...[
                          Expanded(
                            child: linha * 2 + coluna < daPagina.length
                                ? _cartaoItem(
                                    daPagina[linha * 2 + coluna],
                                    selecionado: meus.contains(
                                      daPagina[linha * 2 + coluna].id,
                                    ),
                                    votos:
                                        aoVivo[daPagina[linha * 2 + coluna]
                                            .id] ??
                                        0,
                                    travado: jaConfirmei,
                                  )
                                : const SizedBox.shrink(),
                          ),
                          if (coluna == 0) const SizedBox(width: 10),
                        ],
                      ],
                    ),
                  ),
                  if (linha < 3) const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        if (paginas > 1) ...[
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                _seta(
                  Icons.arrow_back_rounded,
                  _paginaItens > 0
                      ? () => setState(() => _paginaItens--)
                      : null,
                  'Página anterior',
                ),
                Expanded(child: _dots(paginas, _paginaItens)),
                _seta(
                  Icons.arrow_forward_rounded,
                  _paginaItens < paginas - 1
                      ? () => setState(() => _paginaItens++)
                      : null,
                  'Próxima página',
                ),
              ],
            ),
          ),
        ],
        if (jaConfirmei) ...[
          const SizedBox(height: 10),
          _espera(urna, tamanho: 34),
        ],
        RodapeTurmora(
          rotuloPrincipal: !jaConfirmei
              ? 'Confirmar ${_meus(rotuloItens)} ${_a.quantidadeItens} $rotuloItens'
              : todosConfirmaram && _souAnfitriao
              ? 'Fechar e ver o resultado'
              : 'Esperando a turma confirmar',
          iconePrincipal: Icons.how_to_vote_rounded,
          onPrincipal: !jaConfirmei
              ? (meus.length == _a.quantidadeItens
                    ? () => _executar({
                        'acao': 'confirmar_itens',
                      }, () => _a.confirmarVotosItens(_eu))
                    : null)
              : todosConfirmaram && _souAnfitriao
              ? () => _executar({
                  'acao': 'fechar_itens',
                }, () => _a.fecharVotacaoItens(_eu))
              : null,
          onVoltar: _souAnfitriao
              ? () => _executar({
                  'acao': 'avancar_etapa',
                  'etapa': 0,
                }, () => _a.avancarEtapaConfiguracao(_eu, 0))
              : null,
          aoTocarSom: widget.aoTocarSom,
        ),
      ],
    );
  }

  Widget _cartaoItem(
    ItemConfigAmbiente item, {
    required bool selecionado,
    required int votos,
    required bool travado,
  }) {
    return Semantics(
      button: true,
      label: '${item.rotulo}${selecionado ? ', escolhido' : ''}, $votos votos',
      child: GestureDetector(
        onTap: travado
            ? null
            : () => _executar({
                'acao': 'votar_item',
                'itemId': item.id,
              }, () => _a.votarItem(_eu, item.id)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: _cartao(
            selecionado ? TurmoraColors.mint : TurmoraColors.paper,
          ),
          child: Row(
            children: [
              Icon(
                selecionado
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                color: TurmoraColors.ink,
                size: 18,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item.rotulo,
                        maxLines: 1,
                        style: const TextStyle(
                          color: TurmoraColors.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (item.detalhe.isNotEmpty)
                      Text(
                        item.detalhe,
                        maxLines: 1,
                        style: TextStyle(
                          color: TurmoraColors.ink.withValues(alpha: 0.65),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              _selo('$votos', TurmoraColors.yellow),
            ],
          ),
        ),
      ),
    );
  }

  Widget _configResultado(BuildContext context) {
    final jogo = jogoCatalogoPorId(_a.jogoAtualId!)!;
    final rotuloItens = rotuloItensConfig(jogo.id);
    final ordenados = [..._a.itensConfig]
      ..sort((x, y) {
        final porVotos = (_a.contagemItens[y.id] ?? 0).compareTo(
          _a.contagemItens[x.id] ?? 0,
        );
        if (porVotos != 0) return porVotos;
        final posX = _a.itensSelecionados.indexOf(x.id);
        final posY = _a.itensSelecionados.indexOf(y.id);
        return (posX < 0 ? 99 : posX).compareTo(posY < 0 ? 99 : posY);
      });
    final maior = ordenados
        .map((i) => _a.contagemItens[i.id] ?? 0)
        .fold(1, math.max);
    // Sem rolagem: no máximo 10 linhas (selecionados + primeiros
    // de fora); o restante é resumido numa linha.
    final visiveis = ordenados.take(10).toList();
    final escondidos = ordenados.length - visiveis.length;
    return Column(
      children: [
        _cabecalho(
          '${rotuloItens.toUpperCase()} DA PARTIDA',
          '${_feminino(rotuloItens) ? 'As' : 'Os'} ${_a.quantidadeItens} mais ${_feminino(rotuloItens) ? 'votadas' : 'votados'} entram no ${jogo.nome}. Contagem de todo mundo, sem segredo.',
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                for (final item in visiveis) ...[
                  Expanded(
                    child: _linhaResultado(
                      rotulo: item.rotulo,
                      detalhe: '',
                      votos: _a.contagemItens[item.id] ?? 0,
                      maior: maior,
                      entrou: _a.itensSelecionados.contains(item.id),
                      posicao: _a.itensSelecionados.indexOf(item.id),
                      cor: TurmoraColors.mint,
                    ),
                  ),
                  const SizedBox(height: 7),
                ],
                if (escondidos > 0)
                  Text(
                    'e mais $escondidos $rotuloItens fora desta vez',
                    style: const TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ),
        RodapeTurmora(
          rotuloPrincipal: _souAnfitriao
              ? 'Começar o ${jogo.nome}'
              : 'Esperando o anfitrião começar',
          iconePrincipal: Icons.play_arrow_rounded,
          onPrincipal: _souAnfitriao && !_jogandoAgora
              ? () => _comecarJogo()
              : null,
          aoTocarSom: widget.aoTocarSom,
        ),
      ],
    );
  }

  Future<void> _comecarJogo() async {
    if (_multiplayer) {
      // A sala começa o jogo configurado e distribui a partida;
      // a tela do jogo toma a frente quando o estado chegar.
      _executar({'acao': 'comecar_jogo'}, () => _a.comecarJogo(_eu));
      return;
    }
    final jogoId = _a.jogoAtualId!;
    final r = _a.comecarJogo(_eu);
    if (!r.ok) {
      _avisar(r);
      return;
    }
    _mudou();
    final iniciar = widget.onIniciarJogo;
    if (iniciar == null) return; // página "jogando" simula o fim.
    setState(() => _jogandoAgora = true);
    Map<String, int>? pontos;
    try {
      pontos = await iniciar(
        jogoId,
        _a.configuracaoAtual,
        List.of(_a.itensSelecionados),
      );
    } finally {
      if (mounted) setState(() => _jogandoAgora = false);
    }
    if (!mounted) return;
    if (pontos == null) {
      // Partida cancelada: volta para a fila com o jogo na frente.
      _avisar(_a.cancelarJogoAtual(_eu));
      return;
    }
    final registro = _a.registrarResultadoJogo(pontos);
    if (registro.ok) {
      _escolhendoOutroJogo = false;
      _agendarBots(() => _a.botsVotamProximo(_aleatorio));
    }
    _avisar(registro);
  }

  // --- Jogando (solo sem integração) ---------------------------------

  Widget _jogando(BuildContext context) {
    final jogo = jogoCatalogoPorId(_a.jogoAtualId!)!;
    return Column(
      children: [
        _cabecalho(
          '${jogo.nome} ACONTECENDO',
          'A partida roda na sala do jogo. No fim, todo mundo volta ao ambiente.',
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: SizedBox(height: 300, child: _gradeJogadores()),
        ),
        const Spacer(),
        RodapeTurmora(
          rotuloPrincipal: !_multiplayer && widget.onIniciarJogo == null
              ? 'Simular o fim da partida'
              : 'Partida em andamento…',
          iconePrincipal: Icons.flag_rounded,
          onPrincipal: !_multiplayer && widget.onIniciarJogo == null
              ? () {
                  final pontos = {
                    for (final jogador in _a.jogadores)
                      jogador.id: 120 + _aleatorio.nextInt(380),
                  };
                  final r = _a.registrarResultadoJogo(pontos);
                  if (r.ok) {
                    _escolhendoOutroJogo = false;
                    _agendarBots(() => _a.botsVotamProximo(_aleatorio));
                  }
                  _avisar(r);
                }
              : null,
          aoTocarSom: widget.aoTocarSom,
        ),
      ],
    );
  }

  // --- Entre jogos ----------------------------------------------------

  Widget _entreJogos(BuildContext context) {
    if (_escolhendoOutroJogo) return _outroJogo(context);
    final urna = _a.urnaProximo!;
    final ultimo = jogoCatalogoPorId(_a.ultimoJogoId ?? '');
    final proximo = _a.proximoDaFila == null
        ? null
        : jogoCatalogoPorId(_a.proximoDaFila!);
    final meus = urna.votosDe(_eu);
    final jaConfirmei = urna.confirmou(_eu);
    final todosConfirmaram = _a.votacaoProximoCompleta;
    final aoVivo = urna.contagem();

    Widget opcao(
      String passo,
      IconData icone,
      String rotulo,
      String detalhe,
      Color cor,
    ) {
      final selecionado = meus.contains(passo);
      return Expanded(
        child: Semantics(
          button: true,
          label: rotulo,
          child: GestureDetector(
            onTap: jaConfirmei
                ? null
                : () => _executar({
                    'acao': 'votar_proximo',
                    'passo': passo,
                  }, () => _a.votarProximo(_eu, passo)),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: _cartao(
                selecionado ? TurmoraColors.mint : TurmoraColors.paper,
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cor,
                      shape: BoxShape.circle,
                      border: Border.all(color: TurmoraColors.ink, width: 2),
                    ),
                    child: Icon(icone, color: TurmoraColors.ink, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rotulo,
                            maxLines: 1,
                            style: const TextStyle(
                              color: TurmoraColors.ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            detalhe,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: TurmoraColors.ink.withValues(alpha: 0.65),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _selo('${aoVivo[passo] ?? 0} votos', TurmoraColors.yellow),
                  if (selecionado) ...[
                    const SizedBox(width: 7),
                    const Icon(
                      Icons.check_circle_rounded,
                      color: TurmoraColors.ink,
                      size: 24,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        _cabecalho(
          'DE VOLTA AO AMBIENTE',
          ultimo == null
              ? 'Placar da noite e o próximo passo, votado pela turma.'
              : '${ultimo.nome} acabou. Placar da noite e o próximo passo:',
        ),
        const SizedBox(height: 10),
        Expanded(
          flex: 5,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: _placar(),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          flex: 6,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                if (proximo != null) ...[
                  opcao(
                    ProximoPassoAmbiente.proximoDaFila,
                    Icons.skip_next_rounded,
                    'Próximo da fila: ${proximo.nome}',
                    proximo.subtitulo,
                    TurmoraColors.yellow,
                  ),
                  const SizedBox(height: 9),
                ],
                if (ultimo != null) ...[
                  opcao(
                    ProximoPassoAmbiente.revanche,
                    Icons.replay_rounded,
                    'Revanche de ${ultimo.nome}',
                    'o mesmo jogo, de novo',
                    TurmoraColors.coral,
                  ),
                  const SizedBox(height: 9),
                ],
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'Escolher outro jogo',
                    child: GestureDetector(
                      onTap: jaConfirmei
                          ? null
                          : () => setState(() => _escolhendoOutroJogo = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: _cartao(
                          meus.any(
                                (p) =>
                                    ProximoPassoAmbiente.jogoDoPasso(p) != null,
                              )
                              ? TurmoraColors.mint
                              : TurmoraColors.paper,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: TurmoraColors.blue,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: TurmoraColors.ink,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.grid_view_rounded,
                                color: TurmoraColors.ink,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                meus.any(
                                      (p) =>
                                          ProximoPassoAmbiente.jogoDoPasso(p) !=
                                          null,
                                    )
                                    ? 'Outro jogo: ${jogoCatalogoPorId(ProximoPassoAmbiente.jogoDoPasso(meus.first) ?? '')?.nome ?? ''}'
                                    : 'Outro jogo do catálogo',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: TurmoraColors.ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: TurmoraColors.ink,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                opcao(
                  ProximoPassoAmbiente.encerrar,
                  Icons.nightlight_round,
                  'Encerrar a noite',
                  'pódio e moedas da noite',
                  TurmoraColors.muted,
                ),
              ],
            ),
          ),
        ),
        if (jaConfirmei) ...[
          const SizedBox(height: 10),
          _espera(urna, tamanho: 34),
        ],
        RodapeTurmora(
          rotuloPrincipal: !jaConfirmei
              ? 'Confirmar meu voto'
              : todosConfirmaram && _souAnfitriao
              ? 'Fechar e seguir a turma'
              : 'Esperando a turma confirmar',
          iconePrincipal: Icons.how_to_vote_rounded,
          onPrincipal: !jaConfirmei
              ? (meus.isNotEmpty
                    ? () => _executar({
                        'acao': 'confirmar_proximo',
                      }, () => _a.confirmarVotoProximo(_eu))
                    : null)
              : todosConfirmaram && _souAnfitriao
              ? () => _executar({
                  'acao': 'fechar_proximo',
                }, () => _a.fecharVotacaoProximo(_eu))
              : null,
          aoTocarSom: widget.aoTocarSom,
        ),
      ],
    );
  }

  Widget _outroJogo(BuildContext context) {
    final urna = _a.urnaProximo!;
    final opcoes = [
      for (final passo in urna.opcoes)
        if (ProximoPassoAmbiente.jogoDoPasso(passo) != null) passo,
    ];
    final meus = urna.votosDe(_eu);
    return Column(
      children: [
        _cabecalho('OUTRO JOGO', 'Qual jogo entra na frente da fila?'),
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                for (var linha = 0; linha < 3; linha++) ...[
                  Expanded(
                    child: Row(
                      children: [
                        for (var coluna = 0; coluna < 2; coluna++) ...[
                          Expanded(
                            child: linha * 2 + coluna < opcoes.length
                                ? _cartaoOutroJogo(
                                    opcoes[linha * 2 + coluna],
                                    selecionado: meus.contains(
                                      opcoes[linha * 2 + coluna],
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          if (coluna == 0) const SizedBox(width: 10),
                        ],
                      ],
                    ),
                  ),
                  if (linha < 2) const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        RodapeTurmora(
          rotuloPrincipal: 'Voltar ao placar',
          iconePrincipal: Icons.arrow_back_rounded,
          onPrincipal: () => setState(() => _escolhendoOutroJogo = false),
          onVoltar: () => setState(() => _escolhendoOutroJogo = false),
          aoTocarSom: widget.aoTocarSom,
        ),
      ],
    );
  }

  Widget _cartaoOutroJogo(String passo, {required bool selecionado}) {
    final jogo = jogoCatalogoPorId(ProximoPassoAmbiente.jogoDoPasso(passo)!)!;
    final identidade = gameGuideBySlug(jogo.id)!.identidade;
    return Semantics(
      button: true,
      label: 'Pedir ${jogo.nome}',
      child: GestureDetector(
        onTap: () {
          _executar({
            'acao': 'votar_proximo',
            'passo': passo,
          }, () => _a.votarProximo(_eu, passo));
          setState(() => _escolhendoOutroJogo = false);
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [identidade.fundoClaro, identidade.fundo],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selecionado ? TurmoraColors.mint : identidade.destaque,
              width: 3,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  jogo.nome,
                  maxLines: 1,
                  style: TextStyle(
                    color: identidade.papel,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                jogo.subtitulo,
                maxLines: 1,
                style: TextStyle(
                  color: identidade.destaque,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (selecionado) ...[
                const SizedBox(height: 6),
                _selo(
                  'seu voto',
                  TurmoraColors.mint,
                  icone: Icons.check_rounded,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Placar da noite: posição, avatar, nome, vitórias, moedas, pontos.
  Widget _placar() {
    final placar = _a.placarNoite;
    final pontos = _a.pontosNoite;
    final vitorias = _a.vitoriasNoite;
    return Column(
      children: [
        for (var i = 0; i < placar.length; i++) ...[
          Expanded(child: _linhaPlacar(i, placar[i], pontos, vitorias)),
          if (i < placar.length - 1) const SizedBox(height: 7),
        ],
      ],
    );
  }

  Widget _linhaPlacar(
    int indice,
    JogadorAmbiente jogador,
    Map<String, int> pontos,
    Map<String, int> vitorias,
  ) {
    final cores = [
      const Color(0xFFFFD54F),
      const Color(0xFFCFD8DC),
      const Color(0xFFFFAB91),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: _cartao(
        jogador.id == _eu ? TurmoraColors.yellow : TurmoraColors.paper,
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: indice < 3 ? cores[indice] : TurmoraColors.muted,
              shape: BoxShape.circle,
              border: Border.all(color: TurmoraColors.ink, width: 2),
            ),
            child: Text(
              '${indice + 1}',
              style: const TextStyle(
                color: TurmoraColors.ink,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 9),
          _avatar(jogador, 34),
          const SizedBox(width: 9),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                jogador.id == _eu
                    ? '${jogador.nome} (você)'
                    : jogador.ehBot
                    ? '${jogador.nome} · bot'
                    : jogador.nome,
                maxLines: 1,
                style: const TextStyle(
                  color: TurmoraColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _selo(
            '★${vitorias[jogador.id] ?? 0} · ${jogador.moedasNoite}',
            const Color(0xFFFFD54F),
            icone: Icons.monetization_on_rounded,
          ),
          const SizedBox(width: 10),
          Text(
            '${pontos[jogador.id] ?? 0}',
            style: const TextStyle(
              color: TurmoraColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  // --- Fim da noite ---------------------------------------------------

  Widget _fim(BuildContext context) {
    final placar = _a.placarNoite;
    final pontos = _a.pontosNoite;
    final podio = placar.take(3).toList();
    // Ordem visual do pódio: 2º, 1º, 3º.
    final ordem = [
      if (podio.length > 1) (1, podio[1]),
      if (podio.isNotEmpty) (0, podio[0]),
      if (podio.length > 2) (2, podio[2]),
    ];
    return Column(
      children: [
        _cabecalho(
          'FIM DA NOITE',
          _a.historico.isEmpty
              ? 'A noite terminou antes do primeiro jogo.'
              : '${_a.historico.length} ${_a.historico.length == 1 ? 'jogo jogado' : 'jogos jogados'} · placar final da turma',
        ),
        if (placar.isNotEmpty && _a.historico.isNotEmpty) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: _cartao(TurmoraColors.yellow),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    color: TurmoraColors.ink,
                    size: 24,
                  ),
                  const SizedBox(width: 9),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${placar.first.nome} venceu a noite!',
                        maxLines: 1,
                        style: const TextStyle(
                          color: TurmoraColors.ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Expanded(
          flex: 5,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (posicao, jogador) in ordem)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (posicao == 0)
                          const Icon(
                            Icons.emoji_events_rounded,
                            color: TurmoraColors.yellow,
                            size: 34,
                          ),
                        _avatar(jogador, posicao == 0 ? 96 : 72),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            jogador.nome,
                            maxLines: 1,
                            style: const TextStyle(
                              color: TurmoraColors.paper,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Text(
                          '${pontos[jogador.id] ?? 0} pts · ${jogador.moedasNoite} moedas',
                          style: const TextStyle(
                            color: TurmoraColors.muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: posicao == 0 ? 92 : (posicao == 1 ? 64 : 44),
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: [
                              const Color(0xFFFFD54F),
                              const Color(0xFFCFD8DC),
                              const Color(0xFFFFAB91),
                            ][posicao],
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(14),
                            ),
                            border: Border.all(
                              color: TurmoraColors.ink,
                              width: 2.5,
                            ),
                          ),
                          child: Text(
                            '${posicao + 1}º',
                            style: const TextStyle(
                              color: TurmoraColors.ink,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (placar.length > 3) ...[
          const SizedBox(height: 12),
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                children: [
                  for (var i = 3; i < placar.length; i++) ...[
                    Expanded(
                      child: _linhaPlacar(
                        i,
                        placar[i],
                        pontos,
                        _a.vitoriasNoite,
                      ),
                    ),
                    if (i < placar.length - 1) const SizedBox(height: 7),
                  ],
                ],
              ),
            ),
          ),
        ],
        RodapeTurmora(
          rotuloPrincipal: _souAnfitriao
              ? 'Outra noite com a turma'
              : 'Voltar ao início',
          iconePrincipal: Icons.nightlight_round,
          onPrincipal: _souAnfitriao
              ? () => _executar({'acao': 'nova_noite'}, () => _a.novaNoite(_eu))
              : widget.onVoltar,
          onVoltar: widget.onVoltar,
          aoTocarSom: widget.aoTocarSom,
        ),
      ],
    );
  }
}
