/// Integração final da Turmora 4.5.0: liga as frentes prontas ao
/// fluxo real do app, sem mudar mecânica, anonimato nem protocolo.
///
/// O que mora aqui (e só aqui, para as telas de jogo não repetirem
/// regra):
///
/// * **Abrir um jogo** — [abrirJogoTurmora]: capa do jogo
///   (`capa_jogo.dart`), toque entra, guia de primeira vez curto só
///   na primeira vez (`feedback_turmora.dart`, com Pular visível) e
///   a tela de escolha de modo/configuração do jogo, já no modo
///   pedido quando a home sabe o que a pessoa quer (solo/sala).
/// * **Fim de partida** — [RegistradorFimDePartida]: no pódio de
///   cada jogo (solo e sala), registra **uma vez por partida** no
///   ranking/loja (`ranking_loja.dart`) e nas missões/progressão
///   (`missoes_progressao.dart`), só creditando moedas/missões ao
///   jogador deste aparelho, e mostra a celebração proporcional
///   com o que foi ganho, sem travar: confirmar fecha e a revanche
///   continua ali no pódio, em um toque.
/// * **Perfil local com equipados** — [carregarPerfilLocal]: o
///   perfil salvo continua puro (o editor edita a base), mas quem
///   entra em sala/solo e quem aparece na home carrega os itens
///   equipados da loja aplicados por cima
///   (`RankingLojaStore.estiloComEquipados`).
/// * **Moedas de missão** — [creditarMoedasDeMissao]: o resgate da
///   progressão devolve quantas moedas creditar; o crédito cai no
///   saldo do ranking/loja, no mesmo nome do perfil.
///
/// ## Ambiente / noite de jogos (mudança central do Cainã, 2026-12-19)
///
/// O fluxo "selecionar um jogo → criar a partida" **não é o final**:
/// a experiência em grupo é criar um ambiente, a turma entra pelo
/// QR, monta o personagem, navega pelos jogos (capa, explicação,
/// regras), vota nos jogos da noite e o app monta a fila pelos mais
/// votados; o anfitrião inicia cada jogo e a configuração é
/// compartilhada com votação (ex.: 8 categorias — cada um escolhe
/// 8, valem as 8 mais votadas).
///
/// Os pontos de ligação já estão prontos para o núcleo do ambiente
/// (frente própria, arquivos novos) plugar sem retrabalho:
///
/// * a home tem "Criar noite de jogos" em destaque, "Jogar sozinho"
///   e "Entrar com QR" — trocar o destino do botão da noite pela
///   tela do ambiente é uma linha em `home_screen.dart`
///   (`_criarNoiteDeJogos`);
/// * capa + guia de primeira vez + guia completo por jogo já são a
///   navegação "ver do que se trata" que o ambiente reusa
///   ([abrirJogoTurmora] e `showGameGuide`);
/// * [JogoTurmora] é o catálogo estável dos nove jogos para a
///   votação/fila da noite (slug, nome, subtítulo, identidade);
/// * o registro de fim de partida e a celebração já funcionam por
///   jogo, então cada jogo da fila credita ranking/missões igual;
/// * o perfil com equipados é o personagem que cada um monta ao
///   entrar no ambiente.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game/ambiente_noite.dart';
import '../game/missoes_progressao.dart';
import '../game/ranking_loja.dart';
import '../game/solo_session.dart';
import '../multiplayer/ambiente_adapter.dart';
import '../services/sound_service.dart';
import 'ambiente_noite_screen.dart';
import 'brand.dart';
import 'capa_jogo.dart';
import 'complete_frase_screen.dart';
import 'devaneio_screen.dart';
import 'golpe_screen.dart';
import '../game/perfil_engine.dart' show PerfilConfig;
import 'perfil_screen.dart';
import 'desenho_screen.dart';
import 'feedback_turmora.dart';
import 'host_room_screen.dart';
import 'impostor_screen.dart';
import 'join_room_screen.dart';
import 'mimica_screen.dart';
import 'motion.dart';
import 'party_common.dart';
import 'player_avatar.dart';
import 'quem_sou_eu_screen.dart';
import 'solo_frase_screen.dart';
import 'stop_screen.dart';

/// Id estável de cada jogo no ranking/progressão (o mesmo dos
/// adaptadores da sala; não muda com os nomes criativos).
String jogoIdDe(JogoTurmora jogo) => switch (jogo) {
  JogoTurmora.remate => 'complete-frase',
  JogoTurmora.stop => 'stop',
  JogoTurmora.rabisco => 'desenho',
  JogoTurmora.farsante => 'impostor',
  JogoTurmora.corpoFala => 'mimica',
  JogoTurmora.codinome => 'quem-sou-eu',
  JogoTurmora.devaneio => 'devaneio',
  JogoTurmora.golpe => 'golpe',
  JogoTurmora.perfil => 'perfil',
};

/// Jogo do guia de primeira vez correspondente à capa.
JogoGuiaTurmora jogoGuiaDe(JogoTurmora jogo) => switch (jogo) {
  JogoTurmora.remate => JogoGuiaTurmora.remate,
  JogoTurmora.stop => JogoGuiaTurmora.stop,
  JogoTurmora.rabisco => JogoGuiaTurmora.rabisco,
  JogoTurmora.farsante => JogoGuiaTurmora.farsante,
  JogoTurmora.corpoFala => JogoGuiaTurmora.corpoFala,
  JogoTurmora.codinome => JogoGuiaTurmora.codinome,
  JogoTurmora.devaneio => JogoGuiaTurmora.devaneio,
  JogoTurmora.golpe => JogoGuiaTurmora.golpe,
  JogoTurmora.perfil => JogoGuiaTurmora.perfil,
};

/// Próximo jogo sugerido depois de [jogo] (ordem do catálogo da
/// home, dando a volta) — a sugestão do pódio e, amanhã, a fila da
/// noite de jogos monta a ordem de verdade pela votação.
JogoTurmora proximoJogoSugerido(JogoTurmora jogo) =>
    JogoTurmora.values[(jogo.index + 1) % JogoTurmora.values.length];

/// Tela de escolha de modo/configuração de cada jogo. Com
/// [modoInicial], a pessoa já cai na configuração daquele modo
/// (a home sabe se ela tocou em "Jogar sozinho"); sem ele, a
/// primeira decisão é o modo, como na 4.3.0.
Widget telaDoJogo(JogoTurmora jogo, {ModoDeJogo? modoInicial}) =>
    switch (jogo) {
      JogoTurmora.remate => CompleteFraseSetupScreen(modoInicial: modoInicial),
      JogoTurmora.stop => StopSetupScreen(modoInicial: modoInicial),
      JogoTurmora.rabisco => DesenhoSetupScreen(modoInicial: modoInicial),
      JogoTurmora.farsante => ImpostorSetupScreen(modoInicial: modoInicial),
      JogoTurmora.corpoFala => MimicaSetupScreen(modoInicial: modoInicial),
      JogoTurmora.codinome => QuemSouEuSetupScreen(modoInicial: modoInicial),
      JogoTurmora.devaneio => DevaneioSetupScreen(modoInicial: modoInicial),
      JogoTurmora.golpe => GolpeSetupScreen(modoInicial: modoInicial),
      JogoTurmora.perfil => PerfilSetupScreen(modoInicial: modoInicial),
    };

/// Abre um jogo do jeito da 4.4.0: **capa primeiro**, toque entra
/// na escolha de modo/configuração e, só na primeira vez daquele
/// jogo, o guia curto de 3 cartões aparece por cima (Pular sempre
/// visível). Voltar da tela do jogo retorna direto para onde a
/// capa foi aberta, sem passar pela capa de novo.
Future<void> abrirJogoTurmora(
  BuildContext context,
  JogoTurmora jogo, {
  ModoDeJogo? modoInicial,
}) {
  ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
  return abrirJogoComCapa(
    context,
    jogo: jogo,
    primeiraPagina: (_) => _PaginaDoJogoComGuia(
      jogo: jogo,
      child: telaDoJogo(jogo, modoInicial: modoInicial),
    ),
  );
}

/// Entrar numa sala pelo QR, direto da home (sem escolher jogo
/// antes: quem decide o jogo é a sala do anfitrião — e, no
/// ambiente, a votação da noite).
Future<void> entrarComQrTurmora(BuildContext context) {
  ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
  var noiteRegistrada = false;
  return Navigator.of(context).push(
    turmoraRoute<void>(
      JoinRoomScreen(
        aoTocarSom: () => ServicoDeSom.instancia.efeito(EfeitoSonoro.toque),
        onNoiteAtualizada: (ambiente, meuId) {
          if (ambiente.fase == FaseAmbiente.fim && !noiteRegistrada) {
            noiteRegistrada = true;
            unawaited(_creditarMoedasDaNoite(ambiente, meuId));
          }
          if (ambiente.fase == FaseAmbiente.lobby) noiteRegistrada = false;
        },
      ),
    ),
  );
}

/// Credita as moedas da noite ao jogador deste aparelho, uma vez
/// por noite encerrada (o ranking por jogo já foi registrado no
/// pódio de cada partida).
Future<void> _creditarMoedasDaNoite(
  AmbienteNoite ambiente,
  String meuId,
) async {
  final eu = ambiente.jogadorPorId(meuId);
  if (eu == null || eu.moedasNoite <= 0 || eu.nome.trim().isEmpty) return;
  try {
    final store = await RankingLojaStore.carregar();
    store.garantirPerfil(eu.nome).moedas += eu.moedasNoite;
    await store.salvar();
  } catch (_) {
    // Crédito é bônus: falhar aqui não quebra a noite de ninguém.
  }
}

/// Primeira página do jogo com o guia de primeira vez por cima,
/// só quando aquele jogo ainda não foi visto neste aparelho.
class _PaginaDoJogoComGuia extends StatefulWidget {
  const _PaginaDoJogoComGuia({required this.jogo, required this.child});

  final JogoTurmora jogo;
  final Widget child;

  @override
  State<_PaginaDoJogoComGuia> createState() => _PaginaDoJogoComGuiaState();
}

class _PaginaDoJogoComGuiaState extends State<_PaginaDoJogoComGuia> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        mostrarGuiaPrimeiraVezTurmora(
          context,
          jogoGuiaDe(widget.jogo),
          aoTocarSom: () => ServicoDeSom.instancia.efeito(EfeitoSonoro.toque),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Perfil do jogador deste aparelho **com os itens equipados da
/// loja aplicados** ao estilo — é este perfil que viaja para a
/// sala, entra no solo e aparece na home. O perfil salvo continua
/// puro: desequipar na loja volta ao visual base sem o editor ter
/// "assado" o item na personalização.
Future<PlayerProfile> carregarPerfilLocal() async {
  final perfil = await PlayerProfile.load();
  return aplicarEquipados(perfil);
}

/// Aplica os equipados da loja sobre [perfil] (sem salvar nada).
Future<PlayerProfile> aplicarEquipados(PlayerProfile perfil) async {
  if (perfil.nome.trim().isEmpty) return perfil;
  final store = await RankingLojaStore.carregar();
  final encode = store.estiloComEquipados(perfil.nome, perfil.estilo.encode());
  if (encode == perfil.estilo.encode()) return perfil;
  return perfil.copyWith(estilo: AvatarStyle.decode(encode));
}

/// Credita no saldo da loja as moedas que um resgate de missão
/// devolveu. Nome vazio ou valor zerado: nada acontece (resgatar
/// duas vezes devolve 0 na segunda, então não duplica).
Future<void> creditarMoedasDeMissao(String nome, int moedas) async {
  if (nome.trim().isEmpty || moedas <= 0) return;
  final store = await RankingLojaStore.carregar();
  store.garantirPerfil(nome).moedas += moedas;
  await store.salvar();
}

/// Participantes do placar final de uma partida, a partir da visão
/// do jogo (`placar` + `meuId`/`souEu`). Bots marcados pelos três
/// nomes que os motores usam (`ehBot`, `isBot`, `robo`); o jogador
/// deste aparelho é o único `ehLocal` — é ele quem recebe moedas.
List<ParticipanteResultado> participantesDoPlacar(Map<String, Object?> view) {
  final meuId = pvStr(view['meuId']);
  return [
    for (final entrada in pvMapList(view['placar']))
      if (pvStr(entrada['nome']).trim().isNotEmpty)
        ParticipanteResultado(
          nome: pvStr(entrada['nome']),
          avatarId: pvAvatarId(entrada),
          corId: pvCorId(entrada),
          pontos: pvInt(entrada['pontos']),
          colocacao: entrada['posicao'] is num
              ? pvInt(entrada['posicao'])
              : null,
          ehBot:
              pvBool(entrada['ehBot']) ||
              pvBool(entrada['isBot']) ||
              pvBool(entrada['robo']),
          ehLocal:
              pvBool(entrada['souEu']) ||
              (meuId.isNotEmpty &&
                  (pvStr(entrada['id']) == meuId ||
                      pvStr(entrada['jogadorId']) == meuId)),
        ),
  ];
}

/// O que o fim de uma partida rendeu ao jogador local, para a
/// celebração mostrar sem reler os stores.
class GanhosFimDePartida {
  const GanhosFimDePartida({
    required this.jogo,
    required this.colocacao,
    required this.venceu,
    required this.solo,
    required this.ranking,
    required this.progressao,
  });

  final JogoTurmora jogo;

  /// Colocação do jogador local (1 = vencedor).
  final int colocacao;
  final bool venceu;
  final bool solo;
  final RegistroPartida ranking;
  final RegistroProgressao progressao;

  bool get foiAoPodio => colocacao >= 1 && colocacao <= 3;
}

/// Registra o fim de cada partida **uma vez só**, no pódio de cada
/// jogo. Cada tela de jogo guarda um destes no estado e chama
/// [observar] a cada visão nova (init/didUpdate): rebuild não
/// duplica, e quando a fase sai do `fim` (revanche/jogar de novo)
/// o registrador rearma para a próxima partida.
///
/// Só o jogador local credita moedas e anda missões/títulos; os
/// outros participantes (turma da sala e bots do solo) somam
/// pontos no ranking deste aparelho, marcados como são.
class RegistradorFimDePartida {
  bool _registrado = false;

  /// Ouvinte de um resultado só, para a noite de jogos: quem abre
  /// um jogo da fila espera aqui os pontos finais da partida.
  static Completer<List<ParticipanteResultado>>? _ouvinteResultado;

  /// Espera o próximo fim de partida registrado (pódio de qualquer
  /// jogo) e devolve os participantes com os pontos finais.
  static Future<List<ParticipanteResultado>> aguardarProximoResultado() {
    _ouvinteResultado = Completer<List<ParticipanteResultado>>();
    return _ouvinteResultado!.future;
  }

  /// Cancela a espera (a pessoa voltou sem terminar a partida).
  static void cancelarEsperaResultado() => _ouvinteResultado = null;

  /// Já registrou a partida atual (para testes e diagnóstico).
  bool get registrado => _registrado;

  void observar(
    BuildContext context, {
    required JogoTurmora jogo,
    required Map<String, Object?> view,
  }) {
    if (pvStr(view['fase']) != 'fim') {
      // Saiu do pódio (revanche, nova partida, voltou): rearma.
      _registrado = false;
      return;
    }
    if (_registrado) return;
    final participantes = participantesDoPlacar(view);
    if (participantes.isEmpty) return; // placar ainda não chegou
    _registrado = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      unawaited(_registrar(context, jogo: jogo, view: view));
    });
  }

  Future<void> _registrar(
    BuildContext context, {
    required JogoTurmora jogo,
    required Map<String, Object?> view,
  }) async {
    try {
      await _registrarSemTravar(context, jogo: jogo, view: view);
    } catch (_) {
      // Registrar é bônus do pódio: se a persistência falhar, a
      // partida e a revanche seguem sem travar nem quebrar a tela.
    }
  }

  Future<void> _registrarSemTravar(
    BuildContext context, {
    required JogoTurmora jogo,
    required Map<String, Object?> view,
  }) async {
    final participantes = participantesDoPlacar(view);
    final local = participantes.where((p) => p.ehLocal).firstOrNull;
    final solo = pvBool(view['solo']);
    final jogoId = jogoIdDe(jogo);

    final rankingStore = await RankingLojaStore.carregar();
    final registroRanking = await rankingStore.registrarResultado(
      jogoId: jogoId,
      participantes: participantes,
    );
    final ouvinte = _ouvinteResultado;
    _ouvinteResultado = null;
    if (ouvinte != null && !ouvinte.isCompleted) {
      ouvinte.complete(participantes);
    }

    // Missões/títulos/sequência são do dono deste aparelho.
    if (local == null || local.nome.trim().isEmpty) return;
    final colocacao =
        local.colocacao ??
        1 + participantes.where((p) => p.pontos > local.pontos).length;
    final venceu = colocacao == 1 && local.pontos > 0;
    final estatistica = pvMap(view['minhaEstatistica']);
    final progressaoStore = await ProgressaoStore.carregar();
    final registroProgressao = await progressaoStore.registrarPartida(
      jogoId: jogoId,
      venceu: venceu,
      colocacao: colocacao,
      pontos: local.pontos,
      // Só o REMATE sabe disto; nos outros jogos fica null/0 e as
      // missões "sem pronta" simplesmente não andam.
      usouRespostaPronta: estatistica.isEmpty
          ? null
          : pvBool(estatistica['usouPronta']),
      respostasSemPronta: pvInt(estatistica['respostasProprias']),
      solo: solo,
      emSala: !solo,
    );
    if (!context.mounted) return;
    await mostrarGanhosFimDePartida(
      context,
      GanhosFimDePartida(
        jogo: jogo,
        colocacao: colocacao,
        venceu: venceu,
        solo: solo,
        ranking: registroRanking,
        progressao: registroProgressao,
      ),
      nomeJogador: local.nome,
    );
  }
}

/// Celebração proporcional do fim da partida: confete no nível do
/// feito (venceu = grande, pódio = média, resto = pequena) e um
/// cartão curto com moedas, pontos de ranking, missões concluídas
/// (com resgate ali mesmo), títulos/marcos novos e a sugestão do
/// próximo jogo. Não trava nada: "Continuar" fecha e a revanche
/// do pódio continua em um toque.
Future<void> mostrarGanhosFimDePartida(
  BuildContext context,
  GanhosFimDePartida ganhos, {
  required String nomeJogador,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) =>
        _FolhaDeGanhos(ganhos: ganhos, nomeJogador: nomeJogador),
  );
}

class _FolhaDeGanhos extends StatefulWidget {
  const _FolhaDeGanhos({required this.ganhos, required this.nomeJogador});

  final GanhosFimDePartida ganhos;
  final String nomeJogador;

  @override
  State<_FolhaDeGanhos> createState() => _FolhaDeGanhosState();
}

class _FolhaDeGanhosState extends State<_FolhaDeGanhos> {
  bool _resgatando = false;
  int _moedasResgatadas = 0;

  GanhosFimDePartida get ganhos => widget.ganhos;

  int get _resgataveis =>
      ganhos.progressao.moedasResgataveis - _moedasResgatadas;

  Future<void> _resgatarMissoes() async {
    if (_resgatando || _resgataveis <= 0) return;
    setState(() => _resgatando = true);
    final progressao = await ProgressaoStore.carregar();
    final moedas = await progressao.resgatarTodas();
    await creditarMoedasDeMissao(widget.nomeJogador, moedas);
    if (!mounted) return;
    ServicoDeSom.instancia.efeito(EfeitoSonoro.pontos);
    setState(() {
      _resgatando = false;
      _moedasResgatadas += moedas;
    });
  }

  void _proximoJogo() {
    final proximo = proximoJogoSugerido(ganhos.jogo);
    final navigator = Navigator.of(context);
    navigator.pop(); // fecha a folha de ganhos
    // Volta ao catálogo e abre a capa do próximo, já no solo (é o
    // modo em que a pessoa está): um toque e está jogando outro.
    navigator.popUntil((route) => route.isFirst);
    unawaited(
      abrirJogoTurmora(
        navigator.context,
        proximo,
        modoInicial: ModoDeJogo.solo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final identidade = ganhos.jogo.guia.identidade;
    final nivel = comemoracaoParaResultado(
      venceuPartida: ganhos.venceu,
      podio: ganhos.foiAoPodio,
    );
    final titulo = ganhos.venceu
        ? 'Você venceu!'
        : ganhos.foiAoPodio
        ? 'Você foi ao pódio!'
        : 'Partida registrada!';
    final proximo = proximoJogoSugerido(ganhos.jogo);
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final tamanho = MediaQuery.sizeOf(context);
    // Pódio deitado: a folha inteira encolhe para caber na altura,
    // sem rolagem e com o Continuar sempre visível/tocável.
    final deitada = tamanho.width > tamanho.height;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      decoration: BoxDecoration(
        color: TurmoraColors.backgroundLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: Border(top: BorderSide(color: identidade.destaque, width: 3)),
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 18 + bottom),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: deitada ? 560 : tamanho.width - 40,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 46,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      titulo,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${ganhos.colocacao}º lugar no ${ganhos.jogo.nome} · '
                      'sequência de ${ganhos.progressao.sequenciaAtual} '
                      '${ganhos.progressao.sequenciaAtual == 1 ? 'dia' : 'dias'}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _GanhoChip(
                            icone: Icons.monetization_on_rounded,
                            cor: TurmoraColors.yellow,
                            valor: '+${ganhos.ranking.moedasGanhas}',
                            rotulo: 'moedas',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _GanhoChip(
                            icone: Icons.emoji_events_rounded,
                            cor: TurmoraColors.mint,
                            valor: '+${ganhos.ranking.pontosRankingGanhos}',
                            rotulo: 'pts no ranking',
                          ),
                        ),
                      ],
                    ),
                    for (final missao
                        in ganhos.progressao.missoesConcluidasAgora) ...[
                      const SizedBox(height: 10),
                      _LinhaDeGanho(
                        icone: Icons.flag_rounded,
                        cor: TurmoraColors.coral,
                        texto:
                            'Missão do dia concluída: ${missao.missao.titulo} '
                            '(+${missao.missao.recompensaMoedas} moedas)',
                      ),
                    ],
                    if (ganhos.progressao.titulosNovos.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _LinhaDeGanho(
                        icone: Icons.workspace_premium_rounded,
                        cor: TurmoraColors.yellow,
                        texto:
                            '${ganhos.progressao.titulosNovos.length == 1 ? 'Título novo' : 'Títulos novos'}: '
                            '${ganhos.progressao.titulosNovos.map((t) => t.nome).join(', ')}'
                            ' — equipe em Missões do dia',
                      ),
                    ],
                    if (ganhos.ranking.marcosNovos.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _LinhaDeGanho(
                        icone: Icons.celebration_rounded,
                        cor: TurmoraColors.mint,
                        texto:
                            'Marco alcançado: '
                            '${ganhos.ranking.marcosNovos.map((m) => m.nome).join(', ')}',
                      ),
                    ],
                    if (ganhos.ranking.itensNovos.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _LinhaDeGanho(
                        icone: Icons.checkroom_rounded,
                        cor: identidade.destaqueSecundario,
                        texto:
                            'Item novo na coleção: '
                            '${ganhos.ranking.itensNovos.map((i) => i.nome).join(', ')}',
                      ),
                    ],
                    if (_resgataveis > 0) ...[
                      const SizedBox(height: 14),
                      BotaoPrincipalTurmora(
                        rotulo: _resgatando
                            ? 'Resgatando…'
                            : 'Resgatar $_resgataveis moedas das missões',
                        icone: Icons.redeem_rounded,
                        corFundo: TurmoraColors.coral,
                        corTexto: TurmoraColors.paper,
                        aoTocarSom: () =>
                            ServicoDeSom.instancia.efeito(EfeitoSonoro.toque),
                        onPressed: _resgatando ? null : _resgatarMissoes,
                      ),
                    ] else if (_moedasResgatadas > 0) ...[
                      const SizedBox(height: 12),
                      _LinhaDeGanho(
                        icone: Icons.check_circle_rounded,
                        cor: TurmoraColors.mint,
                        texto:
                            '$_moedasResgatadas moedas de missão no seu saldo',
                      ),
                    ],
                    const SizedBox(height: 14),
                    BotaoPrincipalTurmora(
                      rotulo: 'Continuar',
                      icone: Icons.arrow_forward_rounded,
                      corFundo: identidade.destaque,
                      corTexto: identidade.tinta,
                      aoTocarSom: () =>
                          ServicoDeSom.instancia.efeito(EfeitoSonoro.toque),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(height: 10),
                    if (ganhos.solo)
                      TextButton.icon(
                        onPressed: _proximoJogo,
                        icon: const Icon(Icons.skip_next_rounded, size: 20),
                        label: Text(
                          'Próximo jogo: ${proximo.nome} '
                          '(${proximo.subtitulo})',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: TurmoraColors.paper,
                        ),
                      )
                    else
                      Text(
                        'Sugestão para a próxima da noite: ${proximo.nome} '
                        '(${proximo.subtitulo}). A revanche fica no pódio, '
                        'em um toque.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          // Confete proporcional por cima, sem capturar toque.
          Positioned.fill(
            child: ComemoracaoTurmora(
              nivel: nivel,
              aoTocarSom: ganhos.venceu
                  ? () => ServicoDeSom.instancia.efeito(EfeitoSonoro.vitoria)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _GanhoChip extends StatelessWidget {
  const _GanhoChip({
    required this.icone,
    required this.cor,
    required this.valor,
    required this.rotulo,
  });

  final IconData icone;
  final Color cor;
  final String valor;
  final String rotulo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cor.withValues(alpha: 0.65), width: 1.6),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icone, color: cor, size: 24),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  valor,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                Text(
                  rotulo,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LinhaDeGanho extends StatelessWidget {
  const _LinhaDeGanho({
    required this.icone,
    required this.cor,
    required this.texto,
  });

  final IconData icone;
  final Color cor;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cor.withValues(alpha: 0.55)),
      ),
      child: Row(
        children: [
          Icon(icone, color: cor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                color: TurmoraColors.paper,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Abre a **noite de jogos** (ambiente): uma decisão só — com a
/// turma pelo QR ou sozinho com bots — e depois o ambiente inteiro:
/// lobby com personagem, catálogo com capa/explicação/regras,
/// votação dos jogos, fila pelos mais votados, configuração
/// compartilhada com votação de itens, jogos da fila acontecendo de
/// verdade e, entre eles, placar da noite e voto do próximo passo
/// (revanche incluída). Com a turma, o anfitrião é a autoridade e
/// distribui `ambiente_estado`; convidados mandam `ambiente_acao`.
Future<void> abrirNoiteDeJogos(BuildContext context) async {
  ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
  final comTurma = await Navigator.of(context)
      .push<bool>(turmoraRoute<bool>(const _EscolhaDaNoiteScreen()));
  if (comTurma == null || !context.mounted) return;
  if (comTurma) {
    await _abrirNoiteComTurma(context);
  } else {
    await _abrirNoiteSolo(context);
  }
}

/// Noite com a turma: cria o ambiente na sala/QR que dura a noite
/// inteira. O anfitrião entra no modelo ao criar a sala; cada
/// convidado entra pelo QR, monta o personagem e vota no próprio
/// celular.
Future<void> _abrirNoiteComTurma(BuildContext context) async {
  final perfil = await carregarPerfilLocal();
  final frasesGuardadas = await carregarPromptsFrasesCriadas();
  if (!context.mounted) return;
  final nome = perfil.nome.trim().isEmpty ? 'Você' : perfil.nome.trim();
  final ambiente = AmbienteNoite(
    anfitriao: JogadorAmbiente(
      id: 'anfitriao',
      nome: nome,
      avatarId: perfil.avatarId,
      corId: perfil.corId,
      estilo: perfil.estilo.encode(),
    ),
    semente: math.Random().nextInt(1 << 30),
  );
  var noiteRegistrada = false;
  await Navigator.of(context).push(
    turmoraRoute<void>(
      HostRoomScreen(
        adapter: AmbienteNoiteAdapter(
          ambiente: ambiente,
          frasesGuardadas: frasesGuardadas,
          onFraseCriada: (texto, quadroId) =>
              unawaited(guardarFraseCriadaDaTurma(texto, quadroId)),
        ),
        ambienteNoite: true,
        aoTocarSom: () => ServicoDeSom.instancia.efeito(EfeitoSonoro.toque),
        onNoiteAtualizada: (atual) {
          final anfitriao = atual.anfitriao;
          if (atual.fase == FaseAmbiente.fim &&
              !noiteRegistrada &&
              anfitriao != null) {
            noiteRegistrada = true;
            unawaited(_creditarMoedasDaNoite(atual, anfitriao.id));
          }
          if (atual.fase == FaseAmbiente.lobby) noiteRegistrada = false;
        },
      ),
    ),
  );
}

/// Noite solo com bots marcados: dá para viver a noite inteira
/// sozinho, e cada jogo da fila abre de verdade no modo solo, com
/// o resultado real voltando para o placar da noite.
Future<void> _abrirNoiteSolo(BuildContext context) async {
  final perfil = await carregarPerfilLocal();
  if (!context.mounted) return;
  final nome = perfil.nome.trim().isEmpty ? 'Você' : perfil.nome.trim();
  final jogadorLocal = JogadorAmbiente(
    id: 'local',
    nome: nome,
    avatarId: perfil.avatarId,
    corId: perfil.corId,
    estilo: perfil.estilo.encode(),
    ehAnfitriao: true,
  );
  final ambiente = ambienteSolo(jogadorLocal: jogadorLocal);
  ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
  await Navigator.of(context).push(
    turmoraRoute<void>(
      AmbienteNoiteScreen(
        ambiente: ambiente,
        jogadorLocalId: jogadorLocal.id,
        onVoltar: () => Navigator.of(context).pop(),
        aoTocarSom: () => ServicoDeSom.instancia.efeito(EfeitoSonoro.toque),
        onMontarPersonagem: () async {
          final puro = await PlayerProfile.load();
          if (!context.mounted) return;
          final editado = await showPlayerProfileSheet(context, initial: puro);
          final base = editado ?? await PlayerProfile.load();
          final comEquipados = await aplicarEquipados(base);
          ambiente.atualizarPersonagem(
            jogadorLocal.id,
            nome: comEquipados.nome.trim().isEmpty
                ? 'Você'
                : comEquipados.nome.trim(),
            avatarId: comEquipados.avatarId,
            corId: comEquipados.corId,
            estilo: comEquipados.estilo.encode(),
          );
        },
        onIniciarJogo: (jogoId, geral, itens) =>
            _iniciarJogoDaNoite(context, ambiente, jogoId, geral, itens),
      ),
    ),
  );
}

/// Uma decisão só, sem rolagem: noite com a turma pelo QR ou
/// sozinho com bots para testar.
class _EscolhaDaNoiteScreen extends StatelessWidget {
  const _EscolhaDaNoiteScreen();

  @override
  Widget build(BuildContext context) {
    Widget opcao({
      required IconData icone,
      required String titulo,
      required String detalhe,
      required Color cor,
      required bool comTurma,
    }) {
      return Expanded(
        child: Semantics(
          button: true,
          label: titulo,
          child: GestureDetector(
            onTap: () {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
              Navigator.of(context).pop(comTurma);
            },
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: TurmoraColors.ink, width: 3),
                boxShadow: const [
                  BoxShadow(color: TurmoraColors.ink, offset: Offset(0, 5)),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icone, size: 52, color: TurmoraColors.ink),
                  const SizedBox(height: 14),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      titulo,
                      maxLines: 1,
                      style: const TextStyle(
                        color: TurmoraColors.ink,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    detalhe,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TurmoraColors.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Voltar',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: TurmoraColors.paper,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'NOITE DE JOGOS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Um ambiente só: a turma monta o personagem, vota nos jogos e nas configurações, e a fila da noite se monta sozinha.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                opcao(
                  icone: Icons.qr_code_2_rounded,
                  titulo: 'Com a turma pelo QR',
                  detalhe: 'Você cria o ambiente e todo mundo entra pelo QR, cada um no seu celular, no mesmo Wi-Fi.',
                  cor: TurmoraColors.yellow,
                  comTurma: true,
                ),
                const SizedBox(height: 16),
                opcao(
                  icone: Icons.smart_toy_rounded,
                  titulo: 'Sozinho com bots',
                  detalhe: 'A noite inteira simulada, para testar e conhecer o fluxo sem precisar da turma.',
                  cor: TurmoraColors.mint,
                  comTurma: false,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tela de PARTIDA solo de cada jogo já com a configuração
/// votada da noite — sem capa, sem escolha de modo e sem setup.
/// É o destino do "Começar" dentro do ambiente: a configuração
/// já foi feita e votada ali, então a partida começa direto.
Widget telaPartidaSoloDaNoite({
  required JogoTurmora jogo,
  required ConfiguracaoGeralAmbiente geral,
  required List<String> itens,
  required PlayerProfile perfil,
  required int quantidadeBots,
  List<String> promptsRecentes = const [],
}) {
  final bots = quantidadeBots.clamp(2, 11);
  final nome = perfil.nome.trim().isEmpty ? 'Você' : perfil.nome.trim();
  final personagem = playerAvatarOptions.indexWhere(
    (o) => o.id == perfil.avatarId,
  );
  final cor = playerColorOptions.indexWhere((o) => o.id == perfil.corId);
  return switch (jogo) {
    JogoTurmora.remate => SoloFraseGameScreen(
      profile: perfil,
      config: SoloConfig(
        fraseConfig: configRemateNoite(geral, itens),
        botCount: bots,
        fastPace: false,
      ),
      recentPromptTexts: promptsRecentes,
    ),
    JogoTurmora.stop => StopSoloGameScreen(
      profile: perfil,
      config: configStopNoite(geral, itens),
      quantidadeBots: bots,
      ritmoRapido: false,
    ),
    JogoTurmora.rabisco => DesenhoSoloScreen(
      config: configRabiscoNoite(geral, itens),
      quantidadeBots: bots,
      nomeHumano: nome,
      personagemHumano: personagem < 0 ? 0 : personagem,
      corHumano: cor < 0 ? 0 : cor,
      estiloHumano: perfil.estilo.encode(),
    ),
    JogoTurmora.farsante => ImpostorSoloScreen(
      config: configFarsanteNoite(geral, itens),
      quantidadeBots: bots.clamp(3, 11),
      nomeHumano: nome,
      personagemHumano: personagem < 0 ? 0 : personagem,
      corHumano: cor < 0 ? 0 : cor,
      estiloHumano: perfil.estilo.encode(),
    ),
    JogoTurmora.corpoFala => MimicaSoloScreen(
      config: configCorpoFalaNoite(geral, itens),
      quantidadeBots: bots,
    ),
    JogoTurmora.codinome => QuemSouEuSoloScreen(
      config: configCodinomeNoite(geral, itens),
      quantidadeBots: bots,
      perfil: perfil,
    ),
    JogoTurmora.devaneio => DevaneioSoloScreen(
      config: configDevaneioNoite(geral, itens),
      quantidadeBots: bots,
    ),
    JogoTurmora.golpe => GolpeSoloScreen(
      config: configGolpeNoite(geral, itens),
      quantidadeBots: bots.clamp(2, 9),
    ),
    // PERFIL é baralho de um celular só: na noite solo abre as
    // cartas direto, sem bots nem pontuação no app.
    JogoTurmora.perfil => const PerfilCartasScreen(config: PerfilConfig()),
  };
}

/// Começa o jogo da fila DIRETO na partida solo, com a
/// configuração geral do anfitrião e os itens votados — nada de
/// capa nem tela de configuração do jogo, que era o caminho
/// estranho relatado pelo Cainã. Devolve os pontos finais para
/// o placar da noite; voltou sem terminar: `null`, a fila espera.
Future<Map<String, int>?> _iniciarJogoDaNoite(
  BuildContext context,
  AmbienteNoite ambiente,
  String jogoId,
  ConfiguracaoGeralAmbiente geral,
  List<String> itens,
) async {
  final jogo = JogoTurmora.porSlug(jogoId);
  if (jogo == null) return null;
  final perfil = await carregarPerfilLocal();
  final recentes = jogo == JogoTurmora.remate
      ? await carregarPromptsRecentesSolo()
      : const <String>[];
  if (!context.mounted) return null;
  final bots = ambiente.jogadores.where((j) => j.ehBot).length;
  final resultado = RegistradorFimDePartida.aguardarProximoResultado();
  ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
  final abertura = Navigator.of(context).push(
    turmoraRoute<void>(
      telaPartidaSoloDaNoite(
        jogo: jogo,
        geral: geral,
        itens: itens,
        perfil: perfil,
        quantidadeBots: bots == 0 ? 5 : bots,
        promptsRecentes: recentes,
      ),
    ),
  );
  final participantes = await Future.any<List<ParticipanteResultado>?>([
    resultado,
    abertura.then((_) => null),
  ]);
  RegistradorFimDePartida.cancelarEsperaResultado();
  if (participantes == null || participantes.isEmpty) return null;
  final pontosOrdenados = [for (final p in participantes) p.pontos]..sort();
  final mediana = pontosOrdenados[pontosOrdenados.length ~/ 2];
  final porNome = {for (final p in participantes) p.nome: p.pontos};
  final local = participantes.where((p) => p.ehLocal).firstOrNull;
  return {
    for (final jogador in ambiente.jogadores)
      jogador.id: jogador.ehBot
          ? (porNome[jogador.nome] ?? mediana)
          : (local?.pontos ?? mediana),
  };
}
