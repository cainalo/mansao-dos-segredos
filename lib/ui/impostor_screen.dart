/// **Impostor** — telas do jogo, com direção artística própria.
///
/// Arte: **dossiê de detetive neon** — roxo profundo da Turmora com
/// coral de alerta, mint de pista boa e amarelo de destaque; cards
/// coloridos com borda grossa e sombra dura, tela inteira, poucos
/// elementos por vez. A palavra secreta mora num card grande; o
/// impostor vê um card coral de alerta no lugar dela.
///
/// Fluxo: explicação da rodada em tela inteira só avançando no
/// toque (relógio pausado via `cena_aberta`/`cena_fechada`), pistas
/// uma por vez em pé, discussão com falas da turma, votação em pé,
/// revelação e placar **deitados cabendo inteiros sem rolagem**
/// (título pequeno, avatares/botões menores embaixo), chute do
/// impostor pego em pé e pódio com revanche.
///
/// Tempo só na hora de responder (pista e chute); discussão,
/// revelação e placar esperam todo mundo confirmar. Som por momento
/// com `tocarMomento(..., jogo: 'impostor')`.
library;

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/impostor_content.dart';
import '../game/impostor_engine.dart';
import '../game/impostor_solo.dart';
import '../multiplayer/impostor_adapter.dart';
import '../services/sound_service.dart';
import 'brand.dart';
import 'game_guide.dart';
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'party_common.dart';
import 'player_avatar.dart';

const String impostorGameId = 'impostor';
const String _capa = 'assets/images/impostor/capa.webp';
const Color _cor = TurmoraColors.coral;
const String _chavePalavrasTurma = 'impostor_palavras_turma_v1';

void _abrirGuiaImpostor(BuildContext context) {
  final guide = gameGuideBySlug(impostorGameId);
  if (guide == null) return;
  showGameGuide(
    context,
    guide,
    colors: const [TurmoraColors.backgroundLight, TurmoraColors.background],
    accent: _cor,
  );
}

// ---------------------------------------------------------------------------
// Configuração do anfitrião por etapas
// ---------------------------------------------------------------------------

class ImpostorSetupScreen extends StatefulWidget {
  const ImpostorSetupScreen({super.key});

  @override
  State<ImpostorSetupScreen> createState() => _ImpostorSetupScreenState();
}

class _ImpostorSetupScreenState extends State<ImpostorSetupScreen> {
  static const _etapas = ['Partida', 'Categorias', 'Palavras', 'Resumo'];

  int _etapa = 0;
  int _rodadas = 5;
  int _tempoPista = 45;
  bool _dicaCategoria = true;
  bool _duasVoltas = false;
  bool _doisImpostores = false;
  bool _ultimaDobro = true;
  final Set<String> _categorias = {for (final c in impostorCategorias) c.id};
  List<ImpostorPalavraTurma> _palavrasTurma = const [];
  PlayerProfile _perfil = const PlayerProfile();
  final _palavraController = TextEditingController();
  final _categoriaController = TextEditingController();
  String? _avisoPalavra;

  ImpostorConfig get _config => ImpostorConfig(
    rodadas: _rodadas,
    categoriasIds: [
      for (final c in impostorCategorias)
        if (_categorias.contains(c.id)) c.id,
    ],
    dicaCategoria: _dicaCategoria,
    tempoPista: _tempoPista,
    duasVoltas: _duasVoltas,
    doisImpostores: _doisImpostores,
    ultimaDobro: _ultimaDobro,
    palavrasTurma: _palavrasTurma,
  );

  @override
  void initState() {
    super.initState();
    _carregar();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ServicoDeSom.instancia.tocarMomento(
        MomentoSonoro.escrita,
        jogo: impostorGameId,
      );
    });
  }

  Future<void> _carregar() async {
    final perfil = await PlayerProfile.load();
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chavePalavrasTurma);
    var palavras = const <ImpostorPalavraTurma>[];
    if (bruto != null) {
      try {
        final lista = jsonDecode(bruto);
        if (lista is List) {
          palavras = [
            for (final item in lista) ?ImpostorPalavraTurma.fromJson(item),
          ];
        }
      } catch (_) {
        palavras = const [];
      }
    }
    if (!mounted) return;
    setState(() {
      _perfil = perfil;
      _palavrasTurma = palavras;
    });
  }

  Future<void> _guardarPalavras() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chavePalavrasTurma,
      jsonEncode([for (final p in _palavrasTurma) p.toJson()]),
    );
  }

  @override
  void dispose() {
    _palavraController.dispose();
    _categoriaController.dispose();
    super.dispose();
  }

  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    if (mounted) {
      ServicoDeSom.instancia.tocarMomento(
        MomentoSonoro.escrita,
        jogo: impostorGameId,
      );
    }
  }

  void _adicionarPalavra() {
    final palavra = _palavraController.text.trim();
    final categoria = _categoriaController.text.trim();
    if (palavra.isEmpty) {
      setState(() => _avisoPalavra = 'Escreva a palavra secreta da turma.');
      return;
    }
    if (palavra.length > 30) {
      setState(() => _avisoPalavra = 'Palavra muito longa (máx. 30 letras).');
      return;
    }
    ServicoDeSom.instancia.efeito(EfeitoSonoro.acerto, volumeRelativo: 0.7);
    setState(() {
      _avisoPalavra = null;
      _palavrasTurma = [
        ..._palavrasTurma,
        ImpostorPalavraTurma(
          palavra: palavra,
          categoria: categoria.isEmpty ? 'Da turma' : categoria,
        ),
      ];
      _palavraController.clear();
      _categoriaController.clear();
    });
    _guardarPalavras();
  }

  @override
  Widget build(BuildContext context) {
    return PartySetupShell(
      artStyle: PartyArtStyle.caseFile,
      nome: 'Impostor',
      capa: _capa,
      cor: _cor,
      etapas: _etapas,
      etapaAtual: _etapa,
      onEtapa: (etapa) => setState(() => _etapa = etapa),
      criarSalaHabilitado: _categorias.isNotEmpty,
      aviso: _categorias.isEmpty
          ? 'Ligue pelo menos uma categoria para jogar.'
          : null,
      onCriarSala: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
        _abrir(HostRoomScreen(adapter: ImpostorAdapter(config: _config)));
      },
      onSolo: () {
        _abrir(
          PartySoloSetup(
          artStyle: PartyArtStyle.caseFile,
            nomeJogo: 'Impostor',
            cor: _cor,
            minBots: 3,
            maxBots: 11,
            botsInicial: 5,
            texto:
                'A turma simulada entra com você: bots dão pistas, '
                'acusam, votam e até disfarçam como impostor. '
                'Você também pode cair como impostor!',
            onComecar: (bots) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ImpostorSoloScreen(
                    config: _config,
                    quantidadeBots: bots,
                    nomeHumano: _perfil.nome,
                    personagemHumano: playerAvatarOptions.indexWhere(
                      (o) => o.id == _perfil.avatarId,
                    ),
                    corHumano: playerColorOptions.indexWhere(
                      (o) => o.id == _perfil.corId,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
      onEntrar: () => _abrir(const JoinRoomScreen()),
      onComoJogar: () => _abrirGuiaImpostor(context),
      child: switch (_etapa) {
        0 => _etapaPartida(),
        1 => _etapaCategorias(),
        2 => _etapaPalavras(),
        _ => _etapaResumo(),
      },
    );
  }

  Widget _etapaPartida() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Como vai ser a caçada?', tamanho: 24),
        const SizedBox(height: 8),
        const Text(
          'Todo mundo vê a palavra secreta, menos o impostor. '
          'Pistas de uma palavra, discussão e votação para desmascarar.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14.5,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 22),
        const PartyTitulo('Rodadas', tamanho: 18),
        const SizedBox(height: 10),
        PartyEscolha(
          opcoes: const [
            ('3', '3 rodadas'),
            ('5', '5 rodadas'),
            ('7', '7 rodadas'),
          ],
          selecionada: '$_rodadas',
          cor: _cor,
          onEscolher: (id) => setState(() => _rodadas = int.parse(id)),
        ),
        const SizedBox(height: 22),
        const PartyTitulo('Tempo para dar a pista', tamanho: 18),
        const SizedBox(height: 10),
        PartyEscolha(
          opcoes: const [('30', '30s'), ('45', '45s'), ('60', '60s')],
          selecionada: '$_tempoPista',
          cor: TurmoraColors.yellow,
          onEscolher: (id) => setState(() => _tempoPista = int.parse(id)),
        ),
        const SizedBox(height: 22),
        PartyInterruptor(
          titulo: 'Dica de categoria',
          descricao:
              'O impostor vê a categoria (mas não a palavra). '
              'Desligado, ele joga totalmente no escuro.',
          ligado: _dicaCategoria,
          cor: TurmoraColors.mint,
          onMudar: (v) => setState(() => _dicaCategoria = v),
        ),
        const SizedBox(height: 12),
        PartyInterruptor(
          titulo: 'Duas voltas de pistas',
          descricao:
              'Cada um dá duas pistas por rodada. '
              'Recomendado com 4 ou 5 jogadores.',
          ligado: _duasVoltas,
          cor: TurmoraColors.blue,
          onMudar: (v) => setState(() => _duasVoltas = v),
        ),
        const SizedBox(height: 12),
        PartyInterruptor(
          titulo: 'Dois impostores',
          descricao: 'Só vale com 7 ou mais jogadores na sala.',
          ligado: _doisImpostores,
          cor: _cor,
          onMudar: (v) => setState(() => _doisImpostores = v),
        ),
        const SizedBox(height: 12),
        PartyInterruptor(
          titulo: 'Última rodada em dobro',
          descricao: 'Pontos dobrados na rodada final: virada garantida.',
          ligado: _ultimaDobro,
          cor: TurmoraColors.yellow,
          onMudar: (v) => setState(() => _ultimaDobro = v),
        ),
      ],
    );
  }

  Widget _etapaCategorias() {
    const cores = [
      TurmoraColors.coral,
      TurmoraColors.mint,
      TurmoraColors.blue,
      TurmoraColors.yellow,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Categorias da palavra', tamanho: 24),
        const SizedBox(height: 8),
        Text(
          '${_categorias.length} de ${impostorCategorias.length} ligadas. '
          'A palavra secreta sai das categorias ligadas.',
          style: const TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14.5,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < impostorCategorias.length; i++)
              _chipCategoria(
                impostorCategorias[i].nome,
                cores[i % cores.length],
                _categorias.contains(impostorCategorias[i].id),
                () => setState(() {
                  final id = impostorCategorias[i].id;
                  if (!_categorias.remove(id)) _categorias.add(id);
                }),
              ),
          ],
        ),
      ],
    );
  }

  Widget _chipCategoria(
    String nome,
    Color cor,
    bool ligada,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        decoration: BoxDecoration(
          color: ligada ? cor : TurmoraColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: ligada ? TurmoraColors.ink : TurmoraColors.border,
            width: 2.5,
          ),
          boxShadow: ligada
              ? [partySombraDura(TurmoraColors.ink, 3)]
              : const [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ligada) ...[
              const Icon(
                Icons.check_rounded,
                size: 16,
                color: TurmoraColors.ink,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              nome,
              style: TextStyle(
                color: ligada ? TurmoraColors.ink : TurmoraColors.muted,
                fontSize: 14.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _etapaPalavras() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Palavras da turma', tamanho: 24),
        const SizedBox(height: 8),
        const Text(
          'Adicione palavras secretas de vocês (a piada interna, o '
          'apelido, o lugar do rolê). Elas ficam guardadas neste '
          'aparelho e entram no sorteio junto com o banco.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14.5,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        _campoTexto(_palavraController, 'Palavra secreta', Icons.key_rounded),
        const SizedBox(height: 10),
        _campoTexto(
          _categoriaController,
          'Categoria (ex.: Da turma)',
          Icons.sell_rounded,
        ),
        if (_avisoPalavra != null) ...[
          const SizedBox(height: 10),
          Text(
            _avisoPalavra!,
            style: const TextStyle(
              color: TurmoraColors.coral,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
        const SizedBox(height: 14),
        PartyButton(
          label: 'Adicionar palavra',
          icone: Icons.add_rounded,
          cor: TurmoraColors.mint,
          onPressed: _adicionarPalavra,
        ),
        const SizedBox(height: 20),
        if (_palavrasTurma.isEmpty)
          const Text(
            'Nenhuma palavra da turma ainda — o banco do jogo já tem '
            '252 palavras em 14 categorias.',
            style: TextStyle(
              color: TurmoraColors.muted,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          )
        else
          for (var i = 0; i < _palavrasTurma.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: PartyCard(
                cor: TurmoraColors.surface,
                borda: TurmoraColors.mint,
                padding: const EdgeInsets.fromLTRB(16, 11, 8, 11),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_palavrasTurma[i].palavra}  ·  ${_palavrasTurma[i].categoria}',
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Apagar',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: TurmoraColors.coral,
                      ),
                      onPressed: () {
                        setState(() {
                          _palavrasTurma = [..._palavrasTurma]..removeAt(i);
                        });
                        _guardarPalavras();
                      },
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _etapaResumo() {
    final linhas = <(String, String)>[
      ('Rodadas', '$_rodadas${_ultimaDobro ? ' (última em dobro)' : ''}'),
      ('Categorias', '${_categorias.length} ligadas'),
      ('Palavras da turma', '${_palavrasTurma.length} no sorteio'),
      ('Tempo de pista', '${_tempoPista}s por pessoa'),
      ('Voltas de pistas', _duasVoltas ? '2' : '1'),
      ('Impostores', _doisImpostores ? '2 (com 7+ jogadores)' : '1'),
      ('Dica de categoria', _dicaCategoria ? 'ligada' : 'desligada'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Tudo pronto para desmascarar?', tamanho: 24),
        const SizedBox(height: 16),
        PartyCard(
          cor: TurmoraColors.surface,
          borda: _cor,
          child: Column(
            children: [
              for (final (rotulo, valor) in linhas)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          rotulo,
                          style: const TextStyle(
                            color: TurmoraColors.muted,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        valor,
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Na sala, cada um joga no seu celular pelo QR code '
          '(4 a 12 jogadores). Sozinho, a turma simulada joga com você.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

Widget _campoTexto(
  TextEditingController controller,
  String rotulo,
  IconData icone,
) {
  return TextField(
    controller: controller,
    style: const TextStyle(
      color: TurmoraColors.paper,
      fontSize: 16,
      fontWeight: FontWeight.w800,
    ),
    decoration: InputDecoration(
      labelText: rotulo,
      labelStyle: const TextStyle(color: TurmoraColors.muted),
      prefixIcon: Icon(icone, color: TurmoraColors.muted),
      filled: true,
      fillColor: TurmoraColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: TurmoraColors.border, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: TurmoraColors.border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _cor, width: 2.5),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Tela da partida (sala e solo usam a mesma visão)
// ---------------------------------------------------------------------------

class ImpostorView extends StatefulWidget {
  const ImpostorView({
    super.key,
    required this.view,
    required this.isHost,
    this.topInset = 16,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final bool isHost;
  final double topInset;
  final void Function(Map<String, Object?> action) onAction;

  @override
  State<ImpostorView> createState() => _ImpostorViewState();
}

class _ImpostorViewState extends State<ImpostorView> {
  final _pistaController = TextEditingController();
  final _chuteController = TextEditingController();
  String? _votoSelecionado;
  int _explicacaoVistaRodada = 0;
  bool _cenaAberta = false;
  String _faseAnterior = '';

  Map<String, Object?> get view => widget.view;
  String get _fase => pvStr(view['fase']);
  int get _rodada => pvInt(view['rodada']);
  bool get _deitada =>
      _fase == ImpostorFase.revelacao || _fase == ImpostorFase.placar;
  bool get _explicacaoAberta =>
      _fase == ImpostorFase.pistas && _explicacaoVistaRodada != _rodada;

  void _acao(String tipo, [Map<String, Object?> dados = const {}]) {
    widget.onAction({'kind': tipo, 'tipo': tipo, ...dados});
  }

  MomentoSonoro _momentoDaFase(String fase) => switch (fase) {
    ImpostorFase.votacao => MomentoSonoro.votacao,
    ImpostorFase.revelacao || ImpostorFase.chute => MomentoSonoro.revelacao,
    ImpostorFase.placar || ImpostorFase.fim => MomentoSonoro.podio,
    _ => MomentoSonoro.escrita,
  };

  void _sincronizar() {
    if (_fase != _faseAnterior) {
      _faseAnterior = _fase;
      partyAplicarOrientacao(_deitada);
      ServicoDeSom.instancia.tocarMomento(
        _momentoDaFase(_fase),
        jogo: impostorGameId,
      );
      if (_fase == ImpostorFase.votacao) _votoSelecionado = null;
      if (_fase == ImpostorFase.chute) _chuteController.clear();
    }
    // Explicação aberta pausa o relógio da rodada para todo mundo.
    if (_explicacaoAberta && !_cenaAberta) {
      _cenaAberta = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _acao('cena_aberta');
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _sincronizar();
  }

  @override
  void didUpdateWidget(ImpostorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sincronizar();
  }

  @override
  void dispose() {
    partyAplicarOrientacao(false);
    _pistaController.dispose();
    _chuteController.dispose();
    super.dispose();
  }

  List<Map<String, Object?>> get _jogadores => pvMapList(view['jogadores']);
  Map<String, Object?> _jogadorPorId(String id) {
    for (final j in _jogadores) {
      if (pvStr(j['id']) == id) return j;
    }
    return const {};
  }

  @override
  Widget build(BuildContext context) {
    if (_explicacaoAberta) {
      final souImpostor = pvBool(view['souImpostor']);
      final categoria = pvStr(view['categoria']);
      return PartyExplicacao(
        artStyle: PartyArtStyle.caseFile,
        titulo: 'Impostor · Rodada $_rodada de ${pvInt(view['totalRodadas'])}',
        cor: _cor,
        rotuloFinal: souImpostor ? 'Disfarçar!' : 'Dar minha pista!',
        onDone: () {
          setState(() => _explicacaoVistaRodada = _rodada);
          _cenaAberta = false;
          _acao('cena_fechada');
        },
        passos: souImpostor
            ? [
                const PartyPasso(
                  icone: Icons.visibility_off_rounded,
                  titulo: 'Você é o impostor!',
                  texto:
                      'Todo mundo viu a palavra secreta, menos você. '
                      'Ninguém sabe que é você — ainda.',
                ),
                PartyPasso(
                  icone: Icons.sell_rounded,
                  titulo: categoria.isEmpty
                      ? 'Sem dica nenhuma'
                      : 'A categoria é $categoria',
                  texto: categoria.isEmpty
                      ? 'Nem a categoria você sabe. Ouça as pistas dos '
                            'outros e improvise uma que combine.'
                      : 'É só isso que você sabe. Ouça as pistas dos '
                            'outros e improvise uma que combine.',
                ),
                const PartyPasso(
                  icone: Icons.theater_comedy_rounded,
                  titulo: 'Disfarce e sobreviva',
                  texto:
                      'Dê uma pista vaga mas convincente. Se escaparem '
                      'de você na votação, +200 pontos. Se for pego, '
                      'ainda pode chutar a palavra e levar +150.',
                ),
              ]
            : [
                PartyPasso(
                  icone: Icons.key_rounded,
                  titulo: 'A palavra é "${pvStr(view['palavraSecreta'])}"',
                  texto:
                      'Categoria: $categoria. Todo mundo viu essa '
                      'palavra — menos o impostor, que está entre vocês.',
                ),
                const PartyPasso(
                  icone: Icons.chat_bubble_rounded,
                  titulo: 'Uma pista por vez',
                  texto:
                      'Na sua vez, escreva UMA palavra de pista: '
                      'específica o bastante para provar que sabe, '
                      'vaga o bastante para o impostor não descobrir.',
                ),
                const PartyPasso(
                  icone: Icons.how_to_vote_rounded,
                  titulo: 'Discuta e vote',
                  texto:
                      'Pista estranha, genérica ou vazia cheira a '
                      'impostor. Votar nele rende +100 pontos.',
                ),
              ],
      );
    }

    return Material(
      color: TurmoraColors.background,
      child: PartyIdentityBackground(
        style: PartyArtStyle.caseFile,
        child: Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  _deitada ? 18 : 20,
                  widget.topInset,
                  _deitada ? 18 : 20,
                  _deitada ? 10 : 20,
                ),
                child: switch (_fase) {
                  ImpostorFase.discussao => _telaDiscussao(),
                  ImpostorFase.votacao => _telaVotacao(),
                  ImpostorFase.revelacao => _telaRevelacao(),
                  ImpostorFase.chute => _telaChute(),
                  ImpostorFase.placar => _telaPlacar(),
                  ImpostorFase.fim => _telaFim(),
                  _ => _telaPistas(),
                },
              ),
            ),
            PartyAvisoGirar(querDeitada: _deitada),
          ],
        ),
      ),
    );
  }

  Widget _cabecalho(String titulo, {bool pequeno = false}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'RODADA $_rodada/${pvInt(view['totalRodadas'])}'
            '${pvBool(view['ultimaRodadaDobro']) ? ' · VALE O DOBRO' : ''}',
            style: TextStyle(
              color: _cor,
              fontSize: pequeno ? 10.5 : 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.6,
            ),
          ),
        ),
        Text(
          titulo,
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: pequeno ? 11 : 12.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  /// Card da palavra secreta — ou do alerta de impostor.
  Widget _cardPalavra({bool compacto = false}) {
    final souImpostor = pvBool(view['souImpostor']);
    final categoria = pvStr(view['categoria']);
    if (souImpostor) {
      return PartyCard(
        cor: _cor,
        padding: EdgeInsets.all(compacto ? 12 : 18),
        child: Row(
          children: [
            Icon(
              Icons.visibility_off_rounded,
              size: compacto ? 26 : 34,
              color: TurmoraColors.paper,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'VOCÊ É O IMPOSTOR',
                    style: TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: compacto ? 16 : 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                  Text(
                    categoria.isEmpty
                        ? 'Sem dica de categoria. Disfarce!'
                        : 'Categoria: $categoria · disfarce!',
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return PartyCard(
      cor: TurmoraColors.mint,
      padding: EdgeInsets.all(compacto ? 12 : 18),
      child: Row(
        children: [
          Icon(
            Icons.key_rounded,
            size: compacto ? 26 : 34,
            color: TurmoraColors.ink,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pvStr(view['palavraSecreta']),
                  style: TextStyle(
                    color: TurmoraColors.ink,
                    fontSize: compacto ? 19 : 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Categoria: $categoria · não entregue!',
                  style: const TextStyle(
                    color: TurmoraColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _linhaPista(Map<String, Object?> pista) {
    final vazia = pvStr(pista['texto']) == '—';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
        decoration: BoxDecoration(
          color: TurmoraColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: TurmoraColors.border, width: 1.5),
        ),
        child: Row(
          children: [
            PlayerAvatar(
              avatarId: pvAvatarId(pista),
              corId: pvCorId(pista),
              size: 34,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                pvStr(pista['nome']),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              vazia ? 'sem pista' : pvStr(pista['texto']),
              style: TextStyle(
                color: vazia ? TurmoraColors.coral : TurmoraColors.paper,
                fontSize: 16.5,
                fontWeight: FontWeight.w900,
                fontStyle: vazia ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listaPistas() {
    final pistas = pvMapList(view['pistas']);
    if (pistas.isEmpty) {
      return const Center(
        child: Text(
          'As pistas vão aparecer aqui, uma por vez…',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [for (final pista in pistas) _linhaPista(pista)],
    );
  }

  Widget _telaPistas() {
    final minhaVez = pvBool(view['minhaVez']);
    final vezDe = _jogadorPorId(pvStr(view['vezDe']));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(
          pvInt(view['totalVoltas']) > 1
              ? 'Pistas · volta ${pvInt(view['volta'])}/2'
              : 'Pistas',
        ),
        const SizedBox(height: 12),
        _cardPalavra(),
        const SizedBox(height: 14),
        PartyCronometro(
          segundos: pvInt(view['segundosRestantes']),
          total: pvInt(view['tempoDaFase']),
          cor: _cor,
        ),
        const SizedBox(height: 14),
        Expanded(child: _listaPistas()),
        const SizedBox(height: 10),
        if (minhaVez) ...[
          _campoTexto(
            _pistaController,
            'Sua pista (uma palavra)',
            Icons.chat_bubble_rounded,
          ),
          const SizedBox(height: 10),
          PartyButton(
            label: 'Enviar pista',
            icone: Icons.send_rounded,
            cor: _cor,
            corTexto: TurmoraColors.paper,
            onPressed: () {
              final texto = _pistaController.text.trim();
              if (texto.isEmpty) return;
              ServicoDeSom.instancia.efeito(EfeitoSonoro.envio);
              _acao('pista', {'texto': texto});
              _pistaController.clear();
            },
          ),
        ] else
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (vezDe.isNotEmpty)
                PlayerAvatar(
                  avatarId: pvAvatarId(vezDe),
                  corId: pvCorId(vezDe),
                  size: 34,
                ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Vez de ${pvStr(vezDe['nome'])} dar a pista…',
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _telaDiscussao() {
    final falas = pvMapList(view['falas']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho('Discussão'),
        const SizedBox(height: 10),
        const PartyTitulo('Quem está fingindo?', tamanho: 26),
        const SizedBox(height: 6),
        const Text(
          'Conversem ao vivo: pista vaga, estranha ou vazia é suspeita. '
          'Quando a turma decidir, todo mundo confirma e abre a votação.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14,
            height: 1.35,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            children: [
              for (final pista in pvMapList(view['pistas'])) _linhaPista(pista),
              if (falas.isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final fala in falas)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PlayerAvatar(
                          avatarId: pvAvatarId(fala),
                          corId: pvCorId(fala),
                          size: 30,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                            decoration: BoxDecoration(
                              color: TurmoraColors.surfaceRaised,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: TurmoraColors.border,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              '${pvStr(fala['nome'])}: ${pvStr(fala['texto'])}',
                              style: const TextStyle(
                                color: TurmoraColors.paper,
                                fontSize: 13.5,
                                height: 1.3,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        PartyConfirmBar(
          jogadores: _jogadores,
          confirmados: pvStrList(view['confirmados']),
          euConfirmei: pvBool(view['euConfirmei']),
          rotulo: 'Pronto, abrir votação',
          cor: _cor,
          onConfirmar: () => _acao('confirmar'),
        ),
      ],
    );
  }

  Widget _telaVotacao() {
    final meuId = pvStr(view['meuId']);
    final jaVotei = pvBool(view['jaVotei']);
    final candidatos = [
      for (final j in _jogadores)
        if (pvStr(j['id']) != meuId) j,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho('Votação'),
        const SizedBox(height: 10),
        const PartyTitulo('Quem é o impostor?', tamanho: 26),
        const SizedBox(height: 6),
        Text(
          jaVotei
              ? 'Voto registrado! Esperando a turma '
                    '(${pvInt(view['votosRegistrados'])}/${_jogadores.length}).'
              : 'Toque em quem você desconfia. Voto enviado não muda!',
          style: const TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.92,
            physics: const BouncingScrollPhysics(),
            children: [
              for (final candidato in candidatos) _cardVoto(candidato, jaVotei),
            ],
          ),
        ),
        const SizedBox(height: 10),
        PartyButton(
          label: jaVotei
              ? 'Voto enviado'
              : (_votoSelecionado == null
                    ? 'Escolha alguém'
                    : 'Votar em ${pvStr(_jogadorPorId(_votoSelecionado!)['nome'])}'),
          icone: Icons.how_to_vote_rounded,
          cor: _cor,
          corTexto: TurmoraColors.paper,
          onPressed: jaVotei || _votoSelecionado == null
              ? null
              : () {
                  ServicoDeSom.instancia.efeito(EfeitoSonoro.voto);
                  _acao('votar', {'alvoId': _votoSelecionado});
                },
        ),
      ],
    );
  }

  Widget _cardVoto(Map<String, Object?> candidato, bool jaVotei) {
    final id = pvStr(candidato['id']);
    final selecionado = _votoSelecionado == id || pvStr(view['meuVoto']) == id;
    final pista = pvMapList(view['pistas'])
        .where((p) => pvStr(p['autorId']) == id)
        .map((p) => pvStr(p['texto']))
        .join(' · ');
    return GestureDetector(
      onTap: jaVotei
          ? null
          : () {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
              setState(() => _votoSelecionado = id);
            },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selecionado ? _cor : TurmoraColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selecionado ? TurmoraColors.ink : TurmoraColors.border,
            width: 2.5,
          ),
          boxShadow: selecionado
              ? [partySombraDura(TurmoraColors.ink, 3)]
              : const [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PlayerAvatar(
              avatarId: pvAvatarId(candidato),
              corId: pvCorId(candidato),
              size: 44,
            ),
            const SizedBox(height: 5),
            Text(
              pvStr(candidato['nome']),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selecionado ? TurmoraColors.paper : TurmoraColors.paper,
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              pista.isEmpty ? 'sem pista' : '"$pista"',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selecionado ? TurmoraColors.paper : TurmoraColors.muted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Revelação deitada: cabe inteira sem rolagem (até 12 jogadores).
  Widget _telaRevelacao() {
    final impostores = pvMapList(view['impostores']);
    final votos = pvMapList(view['votos']);
    final escapou = pvBool(view['escapou']);
    final palavra = pvStr(view['palavraSecreta']);
    // Votos agrupados por alvo, mais votado primeiro.
    final porAlvo = <String, List<String>>{};
    for (final voto in votos) {
      porAlvo
          .putIfAbsent(pvStr(voto['paraId']), () => [])
          .add(pvStr(voto['deId']));
    }
    final alvos = porAlvo.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho('Revelação', pequeno: true),
        const SizedBox(height: 2),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 250,
                child: PartyCard(
                  cor: escapou ? TurmoraColors.yellow : _cor,
                  padding: const EdgeInsets.all(13),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        escapou
                            ? 'O impostor escapou!'
                            : 'Impostor desmascarado!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: escapou
                              ? TurmoraColors.ink
                              : TurmoraColors.paper,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final impostor in impostores)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                              ),
                              child: PartyJogadorChip(
                                jogador: impostor,
                                tamanho: 40,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Text(
                        palavra.isEmpty
                            ? 'Ele ainda vai chutar a palavra…'
                            : 'A palavra era "$palavra"',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: escapou
                              ? TurmoraColors.ink
                              : TurmoraColors.paper,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    for (final alvo in alvos)
                      _cardVotosRecebidos(alvo.key, alvo.value),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        PartyConfirmBar(
          jogadores: _jogadores,
          confirmados: pvStrList(view['confirmados']),
          euConfirmei: pvBool(view['euConfirmei']),
          rotulo: escapou ? 'Ver o placar' : 'Hora do chute!',
          cor: TurmoraColors.mint,
          compacto: true,
          onConfirmar: () => _acao('confirmar'),
        ),
      ],
    );
  }

  Widget _cardVotosRecebidos(String alvoId, List<String> votantes) {
    final alvo = _jogadorPorId(alvoId);
    final ehImpostor = pvMapList(view['impostores'])
        .any((i) => pvStr(i['id']) == alvoId);
    return Container(
      width: 158,
      padding: const EdgeInsets.fromLTRB(9, 7, 9, 7),
      decoration: BoxDecoration(
        color: ehImpostor ? _cor : TurmoraColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ehImpostor ? TurmoraColors.ink : TurmoraColors.border,
          width: 2.2,
        ),
        boxShadow: ehImpostor
            ? [partySombraDura(TurmoraColors.ink, 3)]
            : const [],
      ),
      child: Row(
        children: [
          PlayerAvatar(
            avatarId: pvAvatarId(alvo),
            corId: pvCorId(alvo),
            size: 34,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${pvStr(alvo['nome'])} · ${votantes.length}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 2,
                  children: [
                    for (final votanteId in votantes)
                      PlayerAvatar(
                        avatarId: pvAvatarId(_jogadorPorId(votanteId)),
                        corId: pvCorId(_jogadorPorId(votanteId)),
                        size: 17,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _telaChute() {
    final souPego = pvBool(view['souPego']);
    final jaChutei = pvBool(view['jaChutei']);
    final pegos = pvStrList(view['pegos']);
    final nomePego = pegos.isEmpty
        ? ''
        : pvStr(_jogadorPorId(pegos.first)['nome']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho('Chute final'),
        const SizedBox(height: 12),
        PartyCard(
          cor: _cor,
          child: Column(
            children: [
              const Icon(
                Icons.gps_fixed_rounded,
                size: 40,
                color: TurmoraColors.paper,
              ),
              const SizedBox(height: 10),
              Text(
                souPego
                    ? 'Você foi pego! Qual era a palavra?'
                    : '$nomePego foi pego e vai chutar a palavra…',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                souPego
                    ? 'Acertar rende +150 pontos. Pense nas pistas da turma!'
                    : 'Se ele acertar, leva +150. Torça (ou não)…',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PartyCronometro(
          segundos: pvInt(view['segundosRestantes']),
          total: pvInt(view['tempoDaFase']),
          cor: _cor,
        ),
        const SizedBox(height: 14),
        Expanded(child: _listaPistas()),
        const SizedBox(height: 10),
        if (souPego && !jaChutei) ...[
          _campoTexto(
            _chuteController,
            'Seu chute (a palavra secreta)',
            Icons.gps_fixed_rounded,
          ),
          const SizedBox(height: 10),
          PartyButton(
            label: 'Chutar!',
            icone: Icons.send_rounded,
            cor: TurmoraColors.yellow,
            onPressed: () {
              final texto = _chuteController.text.trim();
              if (texto.isEmpty) return;
              ServicoDeSom.instancia.efeito(EfeitoSonoro.envio);
              _acao('chute', {'texto': texto});
            },
          ),
        ] else
          Text(
            jaChutei ? 'Chute enviado! Segura a emoção…' : 'Esperando o chute…',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TurmoraColors.paper,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
      ],
    );
  }

  /// Placar deitado em duas colunas: cabe inteiro sem rolagem.
  Widget _telaPlacar() {
    final placar = pvMapList(view['placar']);
    final metade = (placar.length / 2).ceil();
    final chutes = pvMapList(view['chutes']);
    final palavra = pvStr(view['palavraSecreta']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho('Placar da rodada', pequeno: true),
        const SizedBox(height: 4),
        Text(
          [
            if (palavra.isNotEmpty) 'A palavra era "$palavra".',
            for (final chute in chutes)
              pvBool(chute['acertou'])
                  ? 'O impostor chutou "${pvStr(chute['texto'])}" e acertou!'
                  : 'O impostor chutou "${pvStr(chute['texto'])}" e errou!',
          ].join(' '),
          style: const TextStyle(
            color: TurmoraColors.muted,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: PartyPlacar(
                  placar: placar.take(metade).toList(),
                  meuId: pvStr(view['meuId']),
                  compacto: true,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: PartyPlacar(
                  placar: placar.skip(metade).toList(),
                  meuId: pvStr(view['meuId']),
                  compacto: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        PartyConfirmBar(
          jogadores: _jogadores,
          confirmados: pvStrList(view['confirmados']),
          euConfirmei: pvBool(view['euConfirmei']),
          rotulo: _rodada >= pvInt(view['totalRodadas'])
              ? 'Ver o pódio'
              : 'Próxima rodada',
          cor: TurmoraColors.mint,
          compacto: true,
          onConfirmar: () => _acao('confirmar'),
        ),
      ],
    );
  }

  Widget _telaFim() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: PartyPodio(
        placar: pvMapList(view['placar']),
        meuId: pvStr(view['meuId']),
        isHost: widget.isHost,
        titulo: 'Fim da caçada!',
        onRevanche: () => _acao('revanche'),
        onSair: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Solo simulado
// ---------------------------------------------------------------------------

class ImpostorSoloScreen extends StatefulWidget {
  const ImpostorSoloScreen({
    super.key,
    required this.config,
    required this.quantidadeBots,
    this.nomeHumano = 'Você',
    this.personagemHumano = 0,
    this.corHumano = 0,
  });

  final ImpostorConfig config;
  final int quantidadeBots;
  final String nomeHumano;
  final int personagemHumano;
  final int corHumano;

  @override
  State<ImpostorSoloScreen> createState() => _ImpostorSoloScreenState();
}

class _ImpostorSoloScreenState extends State<ImpostorSoloScreen> {
  late final ImpostorSoloSession _sessao;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sessao = ImpostorSoloSession(
      config: widget.config,
      nomeHumano: widget.nomeHumano,
      personagemHumano: widget.personagemHumano < 0
          ? 0
          : widget.personagemHumano,
      corHumano: widget.corHumano < 0 ? 0 : widget.corHumano,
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

  void _aoAgir(Map<String, Object?> action) {
    final tipo = action['kind'] as String? ?? '';
    final erro = _sessao.action(tipo, action);
    if (erro != null && mounted) {
      ServicoDeSom.instancia.efeito(EfeitoSonoro.erro);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro), duration: const Duration(seconds: 2)),
      );
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: Stack(
        children: [
          ImpostorView(
            view: _sessao.view,
            isHost: true,
            topInset: 62,
            onAction: _aoAgir,
          ),
          Positioned(
            top: 12,
            left: 14,
            child: SafeArea(
              child: Material(
                color: TurmoraColors.surface,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Sair da partida',
                  icon: const Icon(
                    Icons.close_rounded,
                    color: TurmoraColors.paper,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
