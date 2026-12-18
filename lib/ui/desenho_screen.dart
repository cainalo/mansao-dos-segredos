/// **Desenho** — telas do telefone desenhado (estilo Gartic Phone).
///
/// Arte do jogo: **papel e canetinha** — folha creme com borda
/// grossa e sombra dura, cards coloridos por passo (tema amarelo,
/// palpite turquesa, desenho no papel), títulos pesados e o rosa
/// como cor do jogo. Tela inteira, uma decisão por vez, sem
/// cardzinhos de etapa.
///
/// Fluxo: explicação em tela inteira só avançando no toque (pausa
/// o relógio com `cena_aberta`/`cena_fechada`) → escolher/escrever
/// o tema → desenhar no canvas (cores, espessuras, borracha,
/// desfazer, limpar; enviar trava) → palpitar vendo só o desenho
/// → revelação deitada corrente por corrente, passo a passo,
/// todo mundo confirmando para o próximo → votação deitada no
/// finalista mais engraçado → placar → pódio com revanche.
///
/// Orientação: em pé para explicar, tema, desenhar e palpitar;
/// deitado para revelação e votação, cabendo inteiro **sem
/// rolagem nem corte** (título pequenininho no topo, grade
/// calculada pelo espaço, avatares e botão menores embaixo).
/// Tempo só na hora de responder; o resto espera todo mundo
/// confirmar. Som por momento com `tocarMomento(..., jogo:
/// 'desenho')` e efeitos existentes.
library;

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/desenho_content.dart';
import '../game/desenho_engine.dart';
import '../game/desenho_solo.dart';
import '../multiplayer/desenho_adapter.dart';
import '../services/sound_service.dart';
import 'brand.dart';
import 'game_guide.dart';
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'motion.dart';
import 'party_common.dart';
import 'player_avatar.dart';
import 'sound_control.dart';

/// Paleta própria do Desenho: papel, canetinha rosa e tinta.
abstract final class DesenhoColors {
  static const papel = Color(0xFFFFF8EB);
  static const tinta = Color(0xFF21183E);
  static const rosa = Color(0xFFFF5D8F);
  static const amarelo = Color(0xFFFFC83D);
  static const turquesa = Color(0xFF2ED3C6);
  static const azul = Color(0xFF3196FF);
  static const verde = Color(0xFF53D6B0);
  static const roxo = Color(0xFF9B6BFF);
}

/// Cores da canetinha (ARGB iguais aos dos bots).
const List<Color> desenhoCoresCanvas = [
  Color(0xFF21183E),
  Color(0xFFE63B4E),
  Color(0xFFFF8A3D),
  Color(0xFFFFC83D),
  Color(0xFF2EA471),
  Color(0xFF2ED3C6),
  Color(0xFF3196FF),
  Color(0xFF9B6BFF),
  Color(0xFFFF7AC6),
  Color(0xFF8A5A33),
];

// ---------------------------------------------------------------------------
// Configuração do anfitrião por etapas
// ---------------------------------------------------------------------------

class DesenhoSetupScreen extends StatefulWidget {
  const DesenhoSetupScreen({super.key});

  @override
  State<DesenhoSetupScreen> createState() => _DesenhoSetupScreenState();
}

class _DesenhoSetupScreenState extends State<DesenhoSetupScreen> {
  static const _chaveTemasTurma = 'desenho_temas_turma';

  int _etapa = 0;
  String _comprimento = 'media';
  int _tempoDesenho = 90;
  int _tempoPalpite = 45;
  final Set<String> _categorias = {...desenhoCategoriasIds};
  bool _temaProprio = true;
  bool _votacao = true;
  List<String> _temasTurma = [];
  PlayerProfile _perfil = const PlayerProfile();
  final _novoTemaController = TextEditingController();

  DesenhoConfig get _config => DesenhoConfig(
    comprimento: _comprimento,
    tempoDesenho: _tempoDesenho,
    tempoPalpite: _tempoPalpite,
    categorias: _categorias.toList(),
    temaProprio: _temaProprio,
    votacao: _votacao,
    temasTurma: _temasTurma,
  ).sanitized();

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final prefs = await SharedPreferences.getInstance();
    final perfil = await PlayerProfile.load();
    if (!mounted) return;
    final salvos = prefs.getString(_chaveTemasTurma);
    setState(() {
      _perfil = perfil;
      if (salvos != null) {
        try {
          final lista = jsonDecode(salvos);
          if (lista is List) {
            _temasTurma = [
              for (final t in lista)
                if (t is String) t,
            ];
          }
        } catch (_) {
          // Tema guardado ilegível: começa sem, sem travar a tela.
        }
      }
    });
  }

  Future<void> _guardarTemasTurma() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chaveTemasTurma, jsonEncode(_temasTurma));
  }

  @override
  void dispose() {
    _novoTemaController.dispose();
    super.dispose();
  }

  void _abrirGuia() {
    final guide = gameGuideBySlug('desenho');
    if (guide == null) return;
    showGameGuide(
      context,
      guide,
      colors: const [TurmoraColors.backgroundLight, TurmoraColors.background],
      accent: DesenhoColors.rosa,
    );
  }

  void _abrirSolo() {
    final config = _config;
    final perfil = _perfil;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (soloContext) => PartySoloSetup(
          artStyle: PartyArtStyle.sketchbook,
          nomeJogo: 'Desenho',
          cor: DesenhoColors.rosa,
          minBots: 2,
          maxBots: 11,
          botsInicial: 5,
          texto:
              'A turma simulada desenha, palpita e vota com você: '
              'bots com personalidade, ritmo e habilidade próprios. '
              'Dá para testar o jogo inteiro sozinho.',
          onComecar: (bots) {
            Navigator.of(soloContext).push(
              MaterialPageRoute<void>(
                builder: (_) => DesenhoSoloScreen(
                  config: config,
                  quantidadeBots: bots,
                  nomeHumano: perfil.nome,
                  personagemHumano: _indiceAvatar(perfil.avatarId),
                  corHumano: _indiceCor(perfil.corId),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  int _indiceAvatar(String id) {
    final i = playerAvatarOptions.indexWhere((o) => o.id == id);
    return i < 0 ? 0 : i;
  }

  int _indiceCor(String id) {
    final i = playerColorOptions.indexWhere((o) => o.id == id);
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context) {
    return PartySetupShell(
      artStyle: PartyArtStyle.sketchbook,
      nome: 'Desenho',
      capa: 'assets/images/desenho/capa.webp',
      cor: DesenhoColors.rosa,
      etapas: const ['Corrente', 'Tempos', 'Temas', 'Resumo'],
      etapaAtual: _etapa,
      onEtapa: (etapa) => setState(() => _etapa = etapa),
      onCriarSala: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              HostRoomScreen(adapter: DesenhoAdapter(config: _config)),
        ),
      ),
      onSolo: _abrirSolo,
      onEntrar: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const JoinRoomScreen())),
      onComoJogar: _abrirGuia,
      child: switch (_etapa) {
        0 => _etapaCorrente(),
        1 => _etapaTempos(),
        2 => _etapaTemas(),
        _ => _etapaResumo(),
      },
    );
  }

  Widget _etapaCorrente() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Como gira a corrente?', tamanho: 24),
        const SizedBox(height: 8),
        const Text(
          'Cada um começa uma corrente com um tema. Ela gira: o '
          'próximo desenha, o seguinte palpita vendo só o desenho, '
          'e assim vai até o fim. Depois a turma revela tudo e vota '
          'no passo mais engraçado.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14.5,
            height: 1.45,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 20),
        const PartyTitulo('Comprimento da corrente', tamanho: 18),
        const SizedBox(height: 12),
        PartyEscolha(
          opcoes: const [
            ('curta', 'Curta · até 5 passos'),
            ('media', 'Média · até 7 passos'),
            ('completa', 'Completa · todo mundo'),
          ],
          selecionada: _comprimento,
          cor: DesenhoColors.rosa,
          onEscolher: (id) => setState(() => _comprimento = id),
        ),
        const SizedBox(height: 8),
        const Text(
          'Sem ninguém repetir na mesma corrente: com pouca gente, '
          'a corrente encurta sozinha.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 20),
        PartyInterruptor(
          titulo: 'Votação no mais engraçado',
          descricao:
              'Depois da revelação, um finalista de cada corrente '
              'disputa o voto da turma. Cada voto vale 100 pontos.',
          ligado: _votacao,
          cor: DesenhoColors.rosa,
          onMudar: (valor) => setState(() => _votacao = valor),
        ),
        const SizedBox(height: 12),
        PartyInterruptor(
          titulo: 'Tema próprio',
          descricao:
              'Além de escolher 1 dos 3 temas sorteados, cada '
              'jogador pode escrever o tema da própria corrente.',
          ligado: _temaProprio,
          cor: DesenhoColors.amarelo,
          onMudar: (valor) => setState(() => _temaProprio = valor),
        ),
      ],
    );
  }

  Widget _etapaTempos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Tempo de desenhar', tamanho: 24),
        const SizedBox(height: 8),
        const Text(
          'Tempo só na hora de responder: revelação, votação e '
          'placar esperam todo mundo confirmar, sem relógio.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14.5,
            height: 1.45,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        PartyEscolha(
          opcoes: const [
            ('60', '60s · rabisco'),
            ('90', '90s'),
            ('120', '120s · capricho'),
          ],
          selecionada: '$_tempoDesenho',
          cor: DesenhoColors.rosa,
          onEscolher: (id) => setState(() => _tempoDesenho = int.parse(id)),
        ),
        const SizedBox(height: 26),
        const PartyTitulo('Tempo de palpitar', tamanho: 20),
        const SizedBox(height: 12),
        PartyEscolha(
          opcoes: const [('30', '30s'), ('45', '45s'), ('60', '60s')],
          selecionada: '$_tempoPalpite',
          cor: DesenhoColors.turquesa,
          onEscolher: (id) => setState(() => _tempoPalpite = int.parse(id)),
        ),
        const SizedBox(height: 16),
        const Text(
          'Escolher o tema inicial tem 45 segundos.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _etapaTemas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Categorias de temas', tamanho: 24),
        const SizedBox(height: 8),
        const Text(
          'Os três temas sorteados de cada jogador saem das '
          'categorias ligadas (são mais de 250 temas no banco).',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14.5,
            height: 1.45,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final categoria in desenhoCategorias)
              _chipCategoria(categoria),
          ],
        ),
        const SizedBox(height: 26),
        const PartyTitulo('Temas da turma', tamanho: 20),
        const SizedBox(height: 8),
        const Text(
          'Crie temas com a cara da turma: ficam guardados neste '
          'aparelho e entram no sorteio das próximas partidas.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 13.5,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _novoTemaController,
                maxLength: 60,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontWeight: FontWeight.w700,
                ),
                decoration: const InputDecoration(
                  hintText: 'Ex.: o professor de química de patins',
                  counterText: '',
                ),
                onSubmitted: (_) => _adicionarTemaTurma(),
              ),
            ),
            const SizedBox(width: 10),
            PartyButton(
              label: 'Adicionar',
              icone: Icons.add_rounded,
              cor: DesenhoColors.amarelo,
              compacto: true,
              onPressed: _adicionarTemaTurma,
            ),
          ],
        ),
        if (_temasTurma.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tema in _temasTurma)
                GestureDetector(
                  onTap: () {
                    setState(() => _temasTurma.remove(tema));
                    _guardarTemasTurma();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: DesenhoColors.amarelo,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: TurmoraColors.ink, width: 2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tema,
                          style: const TextStyle(
                            color: TurmoraColors.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.close_rounded,
                          size: 15,
                          color: TurmoraColors.ink,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _chipCategoria(DesenhoCategoria categoria) {
    final ligada = _categorias.contains(categoria.id);
    return TurmoraPressable(
      scale: 0.95,
      child: GestureDetector(
        onTap: () {
          ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
          setState(() {
            if (ligada && _categorias.length > 1) {
              _categorias.remove(categoria.id);
            } else {
              _categorias.add(categoria.id);
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: ligada ? DesenhoColors.rosa : TurmoraColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: ligada ? TurmoraColors.ink : TurmoraColors.border,
              width: 2.5,
            ),
            boxShadow: ligada
                ? [partySombraDura(TurmoraColors.ink, 3)]
                : const [],
          ),
          child: Text(
            categoria.nome,
            style: TextStyle(
              color: ligada ? TurmoraColors.paper : TurmoraColors.muted,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  void _adicionarTemaTurma() {
    final tema = _novoTemaController.text.trim();
    if (tema.length < 2 || _temasTurma.contains(tema)) return;
    setState(() {
      _temasTurma = [..._temasTurma, tema];
      _novoTemaController.clear();
    });
    _guardarTemasTurma();
  }

  Widget _etapaResumo() {
    final comprimento = switch (_comprimento) {
      'curta' => 'Curta (até 5 passos)',
      'completa' => 'Completa (todo mundo na corrente)',
      _ => 'Média (até 7 passos)',
    };
    final categorias = desenhoCategorias
        .where((c) => _categorias.contains(c.id))
        .map((c) => c.nome)
        .join(', ');
    Widget linha(String rotulo, String valor) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
            child: Text(
              rotulo,
              style: const TextStyle(
                color: TurmoraColors.muted,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(
                color: TurmoraColors.paper,
                fontSize: 14.5,
                height: 1.35,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Pronto para rabiscar?', tamanho: 24),
        const SizedBox(height: 16),
        PartyCard(
          cor: TurmoraColors.surface,
          borda: DesenhoColors.rosa,
          child: Column(
            children: [
              linha('Corrente', comprimento),
              linha('Desenhar', '${_tempoDesenho}s por desenho'),
              linha('Palpitar', '${_tempoPalpite}s por palpite'),
              linha('Categorias', categorias),
              linha(
                'Tema próprio',
                _temaProprio
                    ? 'Cada um pode escrever o seu'
                    : 'Só os sorteados',
              ),
              linha(
                'Votação',
                _votacao
                    ? 'No passo mais engraçado (+100 por voto)'
                    : 'Sem votação',
              ),
              if (_temasTurma.isNotEmpty)
                linha('Temas da turma', '${_temasTurma.length} no sorteio'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Acerte o tema original no palpite e ganhe +50 (quem '
          'desenhou ganha +50 também). Enviar trava: sem edição '
          'depois de mandar.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 13.5,
            height: 1.45,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Solo
// ---------------------------------------------------------------------------

class DesenhoSoloScreen extends StatefulWidget {
  const DesenhoSoloScreen({
    super.key,
    required this.config,
    required this.quantidadeBots,
    this.nomeHumano = 'Você',
    this.personagemHumano = 0,
    this.corHumano = 0,
  });

  final DesenhoConfig config;
  final int quantidadeBots;
  final String nomeHumano;
  final int personagemHumano;
  final int corHumano;

  @override
  State<DesenhoSoloScreen> createState() => _DesenhoSoloScreenState();
}

class _DesenhoSoloScreenState extends State<DesenhoSoloScreen> {
  late final DesenhoSoloSession _sessao;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sessao = DesenhoSoloSession(
      config: widget.config,
      nomeHumano: widget.nomeHumano,
      personagemHumano: widget.personagemHumano,
      corHumano: widget.corHumano,
      quantidadeBots: widget.quantidadeBots,
    );
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _sessao.tick();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    partyAplicarOrientacao(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: Stack(
        children: [
          DesenhoView(
            view: _sessao.view,
            isHost: true,
            onAction: (acao) {
              final tipo = acao['tipo'] as String? ?? '';
              final dados = Map<String, Object?>.of(acao)
                ..remove('kind')
                ..remove('tipo');
              _sessao.action(tipo, dados);
              if (mounted) setState(() {});
            },
            onSair: () => Navigator.of(context).maybePop(),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            left: 12,
            child: Material(
              color: Colors.black.withValues(alpha: 0.35),
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Sair da partida',
                icon: const Icon(
                  Icons.close_rounded,
                  color: TurmoraColors.paper,
                  size: 20,
                ),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Visão do jogo (sala e solo usam a mesma)
// ---------------------------------------------------------------------------

class DesenhoView extends StatefulWidget {
  const DesenhoView({
    super.key,
    required this.view,
    required this.isHost,
    this.topInset = 0,
    required this.onAction,
    this.onSair,
  });

  final Map<String, Object?> view;
  final bool isHost;
  final double topInset;
  final void Function(Map<String, Object?> action) onAction;
  final VoidCallback? onSair;

  @override
  State<DesenhoView> createState() => _DesenhoViewState();
}

class _DesenhoViewState extends State<DesenhoView> {
  late bool _mostrandoExplicacao;
  final _temaController = TextEditingController();
  final _palpiteController = TextEditingController();
  String? _temaSelecionado;
  bool _escrevendoTema = false;
  String? _votoSelecionado;

  Map<String, Object?> get view => widget.view;
  String get _fase => pvStr(view['fase'], 'aguardando');
  bool get _deitada => _fase == 'revelacao' || _fase == 'votacao';

  void _acao(String tipo, [Map<String, Object?> dados = const {}]) {
    widget.onAction({'kind': tipo, 'tipo': tipo, ...dados});
  }

  @override
  void initState() {
    super.initState();
    _mostrandoExplicacao = _fase == 'tema';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      partyAplicarOrientacao(_deitada);
      _tocarMomento(_fase);
      if (_mostrandoExplicacao) _acao('cena_aberta');
    });
  }

  @override
  void didUpdateWidget(DesenhoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final faseAntiga = pvStr(oldWidget.view['fase'], 'aguardando');
    final passoAntigo = pvInt(oldWidget.view['passoAtual']);
    if (_fase != faseAntiga || pvInt(view['passoAtual']) != passoAntigo) {
      _temaSelecionado = null;
      _escrevendoTema = false;
      _votoSelecionado = null;
      _temaController.clear();
      _palpiteController.clear();
    }
    if (_fase != faseAntiga) {
      partyAplicarOrientacao(_deitada);
      _tocarMomento(_fase);
      if (_fase == 'fim') {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.vitoria);
      }
      if (_fase == 'tema' && faseAntiga == 'fim' && !_mostrandoExplicacao) {
        // Revanche: explica de novo rapidinho, relógio pausado.
        _mostrandoExplicacao = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _acao('cena_aberta');
        });
      }
    } else if (_fase == 'revelacao' &&
        (pvInt(view['passoRevelado']) !=
                pvInt(oldWidget.view['passoRevelado']) ||
            pvInt(view['correnteAtual']) !=
                pvInt(oldWidget.view['correnteAtual']))) {
      ServicoDeSom.instancia.efeito(EfeitoSonoro.revelacao);
    }
  }

  void _tocarMomento(String fase) {
    final momento = switch (fase) {
      'votacao' => MomentoSonoro.votacao,
      'revelacao' || 'placar' => MomentoSonoro.revelacao,
      'fim' => MomentoSonoro.podio,
      _ => MomentoSonoro.escrita,
    };
    ServicoDeSom.instancia.tocarMomento(momento, jogo: 'desenho');
  }

  @override
  void dispose() {
    partyAplicarOrientacao(false);
    _temaController.dispose();
    _palpiteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_mostrandoExplicacao) {
      return PartyExplicacao(
        artStyle: PartyArtStyle.sketchbook,
        titulo: 'Desenho',
        cor: DesenhoColors.rosa,
        passos: const [
          PartyPasso(
            icone: Icons.lightbulb_rounded,
            titulo: 'Comece sua corrente',
            texto:
                'Escolha 1 dos 3 temas sorteados — ou escreva o seu. '
                'Esse é o segredo que vai girar pela turma.',
          ),
          PartyPasso(
            icone: Icons.brush_rounded,
            titulo: 'Desenhe o que chegou',
            texto:
                'Você recebe um tema ou um palpite e desenha do seu '
                'jeito. Capricha: o próximo só vê o desenho!',
          ),
          PartyPasso(
            icone: Icons.psychology_rounded,
            titulo: 'Palpite sem espiar',
            texto:
                'Você vê só o desenho e escreve o que acha que é. '
                'Acertar o tema original vale pontos extras.',
          ),
          PartyPasso(
            icone: Icons.emoji_events_rounded,
            titulo: 'Revele e vote',
            texto:
                'No fim, cada corrente é revelada passo a passo e a '
                'turma vota no desenho ou palpite mais engraçado.',
          ),
        ],
        onDone: () {
          setState(() => _mostrandoExplicacao = false);
          _acao('cena_fechada');
        },
      );
    }
    return Material(
      color: TurmoraColors.background,
      child: PartyIdentityBackground(
        style: PartyArtStyle.sketchbook,
        child: Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(18, widget.topInset + 10, 18, 14),
                child: switch (_fase) {
                  'tema' => _faseTema(),
                  'desenho' => _faseDesenho(),
                  'palpite' => _fasePalpite(),
                  'revelacao' => _faseRevelacao(),
                  'votacao' => _faseVotacao(),
                  'placar' => _fasePlacar(),
                  'fim' => _faseFim(),
                  _ => const Center(
                    child: Text(
                      'Esperando a partida começar…',
                      style: TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                },
              ),
            ),
            PartyAvisoGirar(querDeitada: _deitada),
          ],
        ),
      ),
    );
  }

  // --- peças comuns ---------------------------------------------------------

  List<Map<String, Object?>> get _jogadores => pvMapList(view['jogadores']);

  Widget _cabecalho(String titulo, {bool cronometro = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: PartyTitulo(titulo, tamanho: 25)),
            const BotaoDeSom(tamanho: 34),
          ],
        ),
        if (cronometro) ...[
          const SizedBox(height: 10),
          PartyCronometro(
            segundos: pvInt(view['segundosRestantes']),
            total: pvInt(view['tempoDaFase']),
            cor: DesenhoColors.rosa,
          ),
        ],
      ],
    );
  }

  Widget _aguardando(String titulo, String texto) {
    final enviados = pvStrList(view['enviados']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(titulo, cronometro: true),
        const Spacer(),
        PartyCard(
          cor: DesenhoColors.papel,
          borda: DesenhoColors.rosa,
          child: Column(
            children: [
              const Icon(
                Icons.hourglass_top_rounded,
                size: 44,
                color: DesenhoColors.rosa,
              ),
              const SizedBox(height: 12),
              Text(
                texto,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: DesenhoColors.tinta,
                  fontSize: 16,
                  height: 1.4,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final jogador in _jogadores)
              PartyJogadorChip(
                jogador: jogador,
                tamanho: 42,
                confirmado: enviados.contains(pvStr(jogador['id'])),
                apagado: jogador['conectado'] == false,
              ),
          ],
        ),
        const Spacer(),
      ],
    );
  }

  /// Barra de confirmação deitada: avatares menores + botão ao
  /// lado, sem empurrar o conteúdo para fora da tela.
  Widget _barraConfirmarDeitada({
    required String rotulo,
    required VoidCallback? onConfirmar,
  }) {
    final confirmados = pvStrList(view['confirmados']);
    final euConfirmei = pvBool(view['euConfirmei']);
    final faltam = _jogadores
        .where(
          (j) =>
              j['conectado'] != false && !confirmados.contains(pvStr(j['id'])),
        )
        .length;
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              for (final jogador in _jogadores)
                PartyJogadorChip(
                  jogador: jogador,
                  tamanho: 26,
                  mostrarNome: false,
                  confirmado: confirmados.contains(pvStr(jogador['id'])),
                  apagado: jogador['conectado'] == false,
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (euConfirmei)
          Text(
            faltam == 0 ? 'Todo mundo confirmou!' : 'Esperando mais $faltam…',
            style: const TextStyle(
              color: TurmoraColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          )
        else
          PartyButton(
            label: rotulo,
            icone: Icons.arrow_forward_rounded,
            cor: DesenhoColors.verde,
            compacto: true,
            onPressed: onConfirmar,
          ),
      ],
    );
  }

  // --- tema -----------------------------------------------------------------

  Widget _faseTema() {
    if (pvBool(view['jaEnviei'])) {
      final meuTema = pvStr(view['meuTema']);
      return _aguardando(
        'Tema enviado!',
        meuTema.isEmpty
            ? 'Esperando a turma escolher os temas…'
            : 'Sua corrente começa com “$meuTema”. '
                  'Esperando a turma escolher os temas…',
      );
    }
    final opcoes = pvStrList(view['opcoesTema']);
    final podeProprio = pvBool(view['temaProprioPermitido']);
    final textoProprio = _temaController.text.trim();
    final podeEnviar = _escrevendoTema
        ? textoProprio.length >= 2
        : _temaSelecionado != null;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cabecalho('Qual é o tema da sua corrente?', cronometro: true),
          const SizedBox(height: 8),
          const Text(
            'Escolha um tema para desenhar a imaginação da turma. '
            'Enviar trava, sem edição.',
            style: TextStyle(
              color: TurmoraColors.muted,
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          if (!_escrevendoTema)
            for (final opcao in opcoes)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PartyCard(
                  cor: _temaSelecionado == opcao
                      ? DesenhoColors.amarelo
                      : DesenhoColors.papel,
                  borda: _temaSelecionado == opcao
                      ? DesenhoColors.rosa
                      : DesenhoColors.tinta,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  onTap: () => setState(() => _temaSelecionado = opcao),
                  child: Row(
                    children: [
                      Icon(
                        _temaSelecionado == opcao
                            ? Icons.check_circle_rounded
                            : Icons.lightbulb_outline_rounded,
                        color: DesenhoColors.tinta,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          opcao,
                          style: const TextStyle(
                            color: DesenhoColors.tinta,
                            fontSize: 17,
                            height: 1.3,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
          else ...[
            TextField(
              controller: _temaController,
              maxLength: 60,
              autofocus: true,
              style: const TextStyle(
                color: TurmoraColors.paper,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
              decoration: const InputDecoration(
                hintText: 'Ex.: um gato de óculos de sol',
                counterText: '',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tema bom é desenhável e um pouquinho absurdo.',
              style: TextStyle(
                color: TurmoraColors.muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (podeProprio) ...[
            const SizedBox(height: 6),
            PartyButton(
              label: _escrevendoTema
                  ? 'Voltar aos temas sorteados'
                  : 'Escrever o meu tema',
              icone: _escrevendoTema
                  ? Icons.casino_rounded
                  : Icons.edit_rounded,
              cor: TurmoraColors.surface,
              corTexto: TurmoraColors.paper,
              compacto: true,
              onPressed: () =>
                  setState(() => _escrevendoTema = !_escrevendoTema),
            ),
          ],
          const SizedBox(height: 16),
          PartyButton(
            label: 'Enviar tema',
            icone: Icons.send_rounded,
            cor: DesenhoColors.rosa,
            corTexto: TurmoraColors.paper,
            onPressed: podeEnviar
                ? () {
                    ServicoDeSom.instancia.efeito(EfeitoSonoro.envio);
                    _acao('escolher_tema', {
                      'texto': _escrevendoTema
                          ? textoProprio
                          : _temaSelecionado,
                    });
                  }
                : null,
          ),
        ],
      ),
    );
  }

  // --- desenho --------------------------------------------------------------

  Widget _faseDesenho() {
    if (pvBool(view['jaEnviei'])) {
      return _aguardando(
        'Desenho enviado!',
        'Esperando a turma terminar de desenhar…',
      );
    }
    final tema = pvStr(view['temaParaDesenhar']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: PartyCard(
                cor: DesenhoColors.amarelo,
                borda: DesenhoColors.tinta,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                child: Text(
                  'Desenhe: $tema',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: DesenhoColors.tinta,
                    fontSize: 17,
                    height: 1.25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const BotaoDeSom(tamanho: 34),
          ],
        ),
        const SizedBox(height: 10),
        PartyCronometro(
          segundos: pvInt(view['segundosRestantes']),
          total: pvInt(view['tempoDaFase']),
          cor: DesenhoColors.rosa,
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _CanvasDesenho(
            key: ValueKey(
              'canvas-${pvInt(view['partida'])}-${pvInt(view['passoAtual'])}',
            ),
            onEnviar: (desenho) {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.envio);
              _acao('enviar_desenho', {'desenho': desenho});
            },
          ),
        ),
      ],
    );
  }

  // --- palpite --------------------------------------------------------------

  Widget _fasePalpite() {
    if (pvBool(view['jaEnviei'])) {
      final meuPalpite = pvStr(view['meuPalpite']);
      return _aguardando(
        'Palpite enviado!',
        meuPalpite.isEmpty
            ? 'Esperando a turma palpitar…'
            : 'Você palpitou “$meuPalpite”. Esperando a turma…',
      );
    }
    final texto = _palpiteController.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho('O que é isso?', cronometro: true),
        const SizedBox(height: 6),
        const Text(
          'Você só vê o desenho. Escreva o que acha que é — o '
          'próximo vai desenhar o seu palpite!',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: DesenhoExibicao(
                desenho: pvMap(view['desenhoParaPalpitar']),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _palpiteController,
          maxLength: 80,
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
          decoration: const InputDecoration(
            hintText: 'Meu palpite é…',
            counterText: '',
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (texto.isNotEmpty) _enviarPalpite(texto);
          },
        ),
        const SizedBox(height: 12),
        PartyButton(
          label: 'Enviar palpite',
          icone: Icons.send_rounded,
          cor: DesenhoColors.turquesa,
          onPressed: texto.isEmpty ? null : () => _enviarPalpite(texto),
        ),
      ],
    );
  }

  void _enviarPalpite(String texto) {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.envio);
    _acao('enviar_palpite', {'texto': texto});
  }

  // --- revelação (deitada) --------------------------------------------------

  Widget _faseRevelacao() {
    final corrente = pvMap(view['corrente']);
    final passos = pvMapList(corrente['passos']);
    final atual = pvInt(view['correnteAtual']) + 1;
    final total = pvInt(view['totalCorrentes']);
    final dono = _jogadores.firstWhere(
      (j) => pvStr(j['id']) == pvStr(corrente['donoId']),
      orElse: () => const {},
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'CORRENTE $atual DE $total',
              style: const TextStyle(
                color: DesenhoColors.rosa,
                fontSize: 12,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(width: 12),
            if (dono.isNotEmpty) ...[
              PlayerAvatar(
                avatarId: pvAvatarId(dono),
                corId: pvCorId(dono),
                size: 24,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  'começou com ${pvStr(dono['nome'])}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
            const Spacer(),
            Text(
              'passo ${pvInt(view['passoRevelado']) + 1} de '
              '${pvInt(view['totalPassos'])}',
              style: const TextStyle(
                color: TurmoraColors.muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 10),
            const BotaoDeSom(tamanho: 28),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(child: _gradePassos(passos)),
        const SizedBox(height: 10),
        _barraConfirmarDeitada(
          rotulo: 'Próximo passo',
          onConfirmar: () => _acao('confirmar'),
        ),
      ],
    );
  }

  /// Grade que cabe inteira no espaço (sem rolagem): colunas e
  /// linhas calculadas pela quantidade de passos.
  Widget _gradePassos(List<Map<String, Object?>> passos) {
    if (passos.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final n = passos.length;
        final cols = n <= 3 ? n : (n <= 8 ? 4 : 6);
        final rows = (n / cols).ceil();
        const gap = 8.0;
        final largura = (constraints.maxWidth - gap * (cols - 1)) / cols;
        final altura = (constraints.maxHeight - gap * (rows - 1)) / rows;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final passo in passos)
              SizedBox(
                width: largura,
                height: altura,
                child: _cardPasso(passo, destaque: pvBool(passo['novo'])),
              ),
          ],
        );
      },
    );
  }

  Widget _cardPasso(Map<String, Object?> passo, {bool destaque = false}) {
    final tipo = pvStr(passo['tipo']);
    final autor = _jogadores.firstWhere(
      (j) => pvStr(j['id']) == pvStr(passo['autorId']),
      orElse: () => const {},
    );
    final corFundo = switch (tipo) {
      'tema' => DesenhoColors.amarelo,
      'palpite' => DesenhoColors.turquesa,
      _ => DesenhoColors.papel,
    };
    final texto = pvStr(passo['texto']);
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
      decoration: BoxDecoration(
        color: corFundo,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: destaque ? DesenhoColors.rosa : DesenhoColors.tinta,
          width: destaque ? 3.5 : 2.5,
        ),
        boxShadow: [partySombraDura(DesenhoColors.tinta, 3)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (autor.isNotEmpty)
                PlayerAvatar(
                  avatarId: pvAvatarId(autor),
                  corId: pvCorId(autor),
                  size: 22,
                ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  pvStr(passo['autorNome']),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: DesenhoColors.tinta,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                switch (tipo) {
                  'tema' => 'TEMA',
                  'palpite' => 'PALPITE',
                  _ => 'DESENHO',
                },
                style: TextStyle(
                  color: DesenhoColors.tinta.withValues(alpha: 0.55),
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Expanded(
            child: tipo == 'desenho'
                ? DesenhoExibicao(
                    desenho: pvMap(passo['desenho']),
                    semBorda: true,
                  )
                : Center(
                    child: Text(
                      texto.isEmpty ? 'não palpitou…' : texto,
                      textAlign: TextAlign.center,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: texto.isEmpty
                            ? DesenhoColors.tinta.withValues(alpha: 0.5)
                            : DesenhoColors.tinta,
                        fontSize: 15,
                        height: 1.25,
                        fontWeight: FontWeight.w900,
                        fontStyle: texto.isEmpty
                            ? FontStyle.italic
                            : FontStyle.normal,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // --- votação (deitada) ----------------------------------------------------

  Widget _faseVotacao() {
    final candidatos = pvMapList(view['candidatos']);
    final meuVoto = view['meuVoto'] as String?;
    final euConfirmei = pvBool(view['euConfirmei']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Flexible(
              child: Text(
                'VOTE NO PASSO MAIS ENGRAÇADO',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: DesenhoColors.rosa,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Flexible(
              child: Text(
                'um finalista de cada corrente · não vale o seu',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Spacer(),
            const BotaoDeSom(tamanho: 28),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final n = candidatos.length;
              if (n == 0) return const SizedBox.shrink();
              final cols = n <= 3 ? n : (n <= 6 ? 3 : (n <= 8 ? 4 : 6));
              final rows = (n / cols).ceil();
              const gap = 8.0;
              final largura = (constraints.maxWidth - gap * (cols - 1)) / cols;
              final altura = (constraints.maxHeight - gap * (rows - 1)) / rows;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final candidato in candidatos)
                    SizedBox(
                      width: largura,
                      height: altura,
                      child: _cardCandidato(candidato, meuVoto),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        _barraConfirmarDeitada(
          rotulo: meuVoto == null ? 'Votar nesse' : 'Confirmar voto',
          onConfirmar: euConfirmei
              ? null
              : () {
                  if (meuVoto == null) {
                    if (_votoSelecionado == null) return;
                    ServicoDeSom.instancia.efeito(EfeitoSonoro.voto);
                    _acao('votar', {'passoId': _votoSelecionado});
                  }
                  _acao('confirmar');
                },
        ),
      ],
    );
  }

  Widget _cardCandidato(Map<String, Object?> candidato, String? meuVoto) {
    final passoId = pvStr(candidato['passoId']);
    final meu = pvBool(candidato['meu']);
    final selecionado = _votoSelecionado == passoId || meuVoto == passoId;
    return Opacity(
      opacity: meu ? 0.55 : 1,
      child: TurmoraPressable(
        scale: 0.97,
        child: GestureDetector(
          onTap: meu || meuVoto != null
              ? null
              : () {
                  ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                  setState(() => _votoSelecionado = passoId);
                },
          child: Stack(
            children: [
              Positioned.fill(
                child: _cardPasso(candidato, destaque: selecionado),
              ),
              if (meu)
                const Positioned(
                  right: 8,
                  bottom: 8,
                  child: Text(
                    'seu passo',
                    style: TextStyle(
                      color: DesenhoColors.tinta,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              if (selecionado)
                const Positioned(
                  right: 6,
                  top: 6,
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: DesenhoColors.rosa,
                    size: 24,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // --- placar e fim ---------------------------------------------------------

  Widget _fasePlacar() {
    final destaques = pvMapList(view['destaques']);
    final acertos = pvMapList(view['acertos']);
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cabecalho('Placar'),
          if (destaques.isNotEmpty) ...[
            const SizedBox(height: 16),
            const PartyTitulo('Os mais engraçados', tamanho: 19),
            const SizedBox(height: 12),
            for (final destaque in destaques)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PartyCard(
                  cor: DesenhoColors.papel,
                  borda: DesenhoColors.rosa,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      if (pvStr(destaque['tipo']) == 'desenho')
                        SizedBox(
                          width: 84,
                          height: 84,
                          child: DesenhoExibicao(
                            desenho: pvMap(destaque['desenho']),
                            semBorda: true,
                          ),
                        )
                      else
                        const Icon(
                          Icons.format_quote_rounded,
                          size: 44,
                          color: DesenhoColors.rosa,
                        ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (pvStr(destaque['tipo']) != 'desenho')
                              Text(
                                '“${pvStr(destaque['texto'])}”',
                                style: const TextStyle(
                                  color: DesenhoColors.tinta,
                                  fontSize: 16,
                                  height: 1.3,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            Text(
                              '${pvStr(destaque['autorNome'])} · '
                              '${pvInt(destaque['votos'])} '
                              '${pvInt(destaque['votos']) == 1 ? 'voto' : 'votos'} '
                              '(+${pvInt(destaque['votos']) * 100} pts)',
                              style: const TextStyle(
                                color: DesenhoColors.tinta,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          if (acertos.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final acerto in acertos)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.gps_fixed_rounded,
                      size: 18,
                      color: DesenhoColors.verde,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${pvStr(acerto['autorNome'])} acertou o tema '
                        '“${pvStr(acerto['tema'])}” (+50, e quem desenhou +50)',
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 13.5,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 16),
          PartyPlacar(
            placar: pvMapList(view['placar']),
            meuId: pvStr(view['meuId']),
          ),
          const SizedBox(height: 14),
          PartyConfirmBar(
            jogadores: _jogadores,
            confirmados: pvStrList(view['confirmados']),
            euConfirmei: pvBool(view['euConfirmei']),
            cor: DesenhoColors.verde,
            rotulo: 'Ver o pódio',
            onConfirmar: () => _acao('confirmar'),
          ),
        ],
      ),
    );
  }

  Widget _faseFim() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: PartyPodio(
        placar: pvMapList(view['placar']),
        meuId: pvStr(view['meuId']),
        isHost: widget.isHost,
        titulo: 'Fim do Desenho!',
        onRevanche: () => _acao('revanche'),
        onSair: () {
          if (widget.onSair != null) {
            widget.onSair!();
          } else {
            Navigator.of(context).maybePop();
          }
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Exibição de desenho (reutilizável) e canvas
// ---------------------------------------------------------------------------

/// Mostra um desenho no formato da rede sobre o papel do jogo.
class DesenhoExibicao extends StatelessWidget {
  const DesenhoExibicao({
    super.key,
    required this.desenho,
    this.semBorda = false,
  });

  final Map<String, Object?> desenho;
  final bool semBorda;

  @override
  Widget build(BuildContext context) {
    final tracos = desenho['tracos'];
    final vazio = tracos is! List || tracos.isEmpty;
    return Container(
      decoration: BoxDecoration(
        color: DesenhoColors.papel,
        borderRadius: BorderRadius.circular(semBorda ? 10 : 18),
        border: semBorda
            ? null
            : Border.all(color: DesenhoColors.tinta, width: 2.5),
        boxShadow: semBorda ? null : [partySombraDura(DesenhoColors.tinta)],
      ),
      clipBehavior: Clip.antiAlias,
      child: vazio
          ? const Center(
              child: Text(
                'folha em branco…',
                style: TextStyle(
                  color: Color(0xFF9A8FB5),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                ),
              ),
            )
          : CustomPaint(painter: DesenhoPainter(desenho), size: Size.infinite),
    );
  }
}

/// Pinta os traços normalizados (0..1000) no tamanho disponível.
class DesenhoPainter extends CustomPainter {
  const DesenhoPainter(this.desenho);

  final Map<String, Object?> desenho;

  @override
  void paint(Canvas canvas, Size size) {
    final tracos = desenho['tracos'];
    if (tracos is! List) return;
    final escala = size.shortestSide / 1000;
    final deslocX = (size.width - size.shortestSide) / 2;
    final deslocY = (size.height - size.shortestSide) / 2;
    for (final traco in tracos) {
      if (traco is! Map) continue;
      final cor = traco['cor'];
      final espessura = traco['espessura'];
      final pontos = traco['pontos'];
      if (pontos is! List || pontos.isEmpty) continue;
      final paint = Paint()
        ..color = Color(cor is num ? cor.round() : 0xFF21183E)
        ..strokeWidth = (espessura is num ? espessura.toDouble() : 10) * escala
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      Offset converter(Object? ponto) {
        if (ponto is List && ponto.length >= 2) {
          final x = ponto[0], y = ponto[1];
          return Offset(
            deslocX + (x is num ? x.toDouble() : 0) * escala,
            deslocY + (y is num ? y.toDouble() : 0) * escala,
          );
        }
        return Offset(deslocX, deslocY);
      }

      if (pontos.length == 1) {
        canvas.drawCircle(
          converter(pontos.first),
          paint.strokeWidth / 2,
          Paint()..color = paint.color,
        );
        continue;
      }
      final caminho = Path();
      final primeiro = converter(pontos.first);
      caminho.moveTo(primeiro.dx, primeiro.dy);
      for (final ponto in pontos.skip(1)) {
        final convertido = converter(ponto);
        caminho.lineTo(convertido.dx, convertido.dy);
      }
      canvas.drawPath(caminho, paint);
    }
  }

  @override
  bool shouldRepaint(DesenhoPainter oldDelegate) =>
      oldDelegate.desenho != desenho;
}

class _TracoCanvas {
  _TracoCanvas({required this.cor, required this.espessura});

  final Color cor;
  final double espessura;
  final List<Offset> pontos = []; // normalizados 0..1000

  Map<String, Object?> toJson() => {
    'cor': cor.toARGB32(),
    'espessura': espessura,
    'pontos': [
      for (final ponto in pontos) [ponto.dx.round(), ponto.dy.round()],
    ],
  };
}

/// Canvas de desenho: canetinha com cores e espessuras, borracha,
/// desfazer e limpar. Pontos reduzidos por distância mínima para
/// o desenho viajar leve na rede.
class _CanvasDesenho extends StatefulWidget {
  const _CanvasDesenho({super.key, required this.onEnviar});

  final void Function(Map<String, Object?> desenho) onEnviar;

  @override
  State<_CanvasDesenho> createState() => _CanvasDesenhoState();
}

class _CanvasDesenhoState extends State<_CanvasDesenho> {
  final List<_TracoCanvas> _tracos = [];
  Color _cor = desenhoCoresCanvas.first;
  double _espessura = 12;
  bool _borracha = false;
  _TracoCanvas? _atual;

  Map<String, Object?> get _desenho => {
    'tracos': [for (final traco in _tracos) traco.toJson()],
  };

  void _comecar(Offset local, Size tamanho) {
    final traco = _TracoCanvas(
      cor: _borracha ? DesenhoColors.papel : _cor,
      espessura: _borracha ? 38 : _espessura,
    );
    traco.pontos.add(_normalizar(local, tamanho));
    setState(() {
      _tracos.add(traco);
      _atual = traco;
    });
  }

  void _continuar(Offset local, Size tamanho) {
    final traco = _atual;
    if (traco == null) return;
    final ponto = _normalizar(local, tamanho);
    if (traco.pontos.isNotEmpty && (ponto - traco.pontos.last).distance < 9) {
      return;
    }
    setState(() => traco.pontos.add(ponto));
  }

  Offset _normalizar(Offset local, Size tamanho) => Offset(
    (local.dx / tamanho.width * 1000).clamp(0, 1000),
    (local.dy / tamanho.height * 1000).clamp(0, 1000),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final tamanho = Size(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  return GestureDetector(
                    onPanStart: (detalhes) =>
                        _comecar(detalhes.localPosition, tamanho),
                    onPanUpdate: (detalhes) =>
                        _continuar(detalhes.localPosition, tamanho),
                    onPanEnd: (_) => _atual = null,
                    child: Container(
                      decoration: BoxDecoration(
                        color: DesenhoColors.papel,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: DesenhoColors.tinta,
                          width: 2.5,
                        ),
                        boxShadow: [partySombraDura(DesenhoColors.tinta)],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: CustomPaint(
                        painter: DesenhoPainter(_desenho),
                        size: Size.infinite,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final cor in desenhoCoresCanvas)
              GestureDetector(
                onTap: () => setState(() {
                  _cor = cor;
                  _borracha = false;
                }),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: cor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: !_borracha && _cor == cor
                          ? TurmoraColors.paper
                          : TurmoraColors.ink,
                      width: !_borracha && _cor == cor ? 3.5 : 2,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final espessura in [6.0, 12.0, 22.0])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: GestureDetector(
                  onTap: () => setState(() {
                    _espessura = espessura;
                    _borracha = false;
                  }),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: !_borracha && _espessura == espessura
                          ? DesenhoColors.amarelo
                          : TurmoraColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: TurmoraColors.ink, width: 2),
                    ),
                    child: Center(
                      child: Container(
                        width: espessura * 0.9,
                        height: espessura * 0.9,
                        decoration: const BoxDecoration(
                          color: DesenhoColors.tinta,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(width: 8),
            _botaoFerramenta(
              icone: Icons.cleaning_services_rounded,
              rotulo: 'Borracha',
              ativo: _borracha,
              onTap: () => setState(() => _borracha = !_borracha),
            ),
            _botaoFerramenta(
              icone: Icons.undo_rounded,
              rotulo: 'Desfazer',
              ativo: false,
              onTap: _tracos.isEmpty
                  ? null
                  : () => setState(() => _tracos.removeLast()),
            ),
            _botaoFerramenta(
              icone: Icons.delete_outline_rounded,
              rotulo: 'Limpar',
              ativo: false,
              onTap: _tracos.isEmpty
                  ? null
                  : () => setState(() => _tracos.clear()),
            ),
          ],
        ),
        const SizedBox(height: 12),
        PartyButton(
          label: _tracos.isEmpty ? 'Desenhe alguma coisa' : 'Enviar desenho',
          icone: Icons.send_rounded,
          cor: DesenhoColors.rosa,
          corTexto: TurmoraColors.paper,
          onPressed: _tracos.isEmpty ? null : () => widget.onEnviar(_desenho),
        ),
      ],
    );
  }

  Widget _botaoFerramenta({
    required IconData icone,
    required String rotulo,
    required bool ativo,
    required VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: onTap == null
            ? null
            : () {
                ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                onTap();
              },
        child: Opacity(
          opacity: onTap == null ? 0.4 : 1,
          child: Container(
            width: 52,
            height: 42,
            decoration: BoxDecoration(
              color: ativo ? DesenhoColors.amarelo : TurmoraColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: TurmoraColors.ink, width: 2),
            ),
            child: Icon(
              icone,
              size: 21,
              color: ativo ? DesenhoColors.tinta : TurmoraColors.paper,
              semanticLabel: rotulo,
            ),
          ),
        ),
      ),
    );
  }
}
