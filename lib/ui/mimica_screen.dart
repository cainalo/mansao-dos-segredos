/// **Mímica** — telas do jogo: configuração do anfitrião por
/// etapas, partida em tela inteira e modo solo simulado.
///
/// Direção visual: palco de teatro de bolso — fundo escuro da
/// Turmora, cards coloridos com borda grossa e sombra dura, palavra
/// gigante no card do ator e feed de palpites ao vivo. Celular em
/// pé para preparar/atuar/palpitar; deitado na revelação e no
/// pódio, cabendo inteiro sem rolagem nem corte (título pequeno no
/// topo, botões menores embaixo, avatares de confirmação pequenos).
///
/// Tempo só atuando: preparo espera o ator tocar "começar",
/// revelação espera todo mundo confirmar. Explicação em tela
/// inteira só avança no toque ([PartyExplicacao]), antes da
/// primeira vez. Som por momento com
/// `tocarMomento(..., jogo: 'mimica')` (atuação, revelação, pódio)
/// e efeitos de acerto/contagem.
library;

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mimica_content.dart';
import '../game/mimica_engine.dart';
import '../game/mimica_solo.dart';
import '../game/stop_solo.dart' show stopCorIndice, stopPersonagemIndice;
import '../multiplayer/mimica_adapter.dart';
import '../services/sound_service.dart';
import 'brand.dart';
import 'game_guide.dart';
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'party_common.dart';
import 'player_avatar.dart';
import 'sound_control.dart';

const String mimicaGameId = 'mimica';
const Color _corJogo = TurmoraColors.mint;
const List<Color> _cores = [
  TurmoraColors.yellow,
  TurmoraColors.coral,
  TurmoraColors.mint,
  TurmoraColors.blue,
];

/// Mapa da lista fechada de ícones do banco de palavras.
const Map<String, IconData> _icones = {
  'pets': Icons.pets_rounded,
  'work': Icons.work_rounded,
  'sports_soccer': Icons.sports_soccer_rounded,
  'sports_basketball': Icons.sports_basketball_rounded,
  'sports_volleyball': Icons.sports_volleyball_rounded,
  'sports_tennis': Icons.sports_tennis_rounded,
  'sports_handball': Icons.sports_handball_rounded,
  'sports_rugby': Icons.sports_rugby_rounded,
  'sports_baseball': Icons.sports_baseball_rounded,
  'sports_hockey': Icons.sports_hockey_rounded,
  'restaurant': Icons.restaurant_rounded,
  'home': Icons.home_rounded,
  'flight': Icons.flight_rounded,
  'music_note': Icons.music_note_rounded,
  'directions_car': Icons.directions_car_rounded,
  'directions_bike': Icons.directions_bike_rounded,
  'directions_run': Icons.directions_run_rounded,
  'school': Icons.school_rounded,
  'beach_access': Icons.beach_access_rounded,
  'movie': Icons.movie_rounded,
  'fitness_center': Icons.fitness_center_rounded,
  'local_hospital': Icons.local_hospital_rounded,
  'local_cafe': Icons.local_cafe_rounded,
  'brush': Icons.brush_rounded,
  'camera_alt': Icons.camera_alt_rounded,
  'phone': Icons.phone_rounded,
  'computer': Icons.computer_rounded,
  'chair': Icons.chair_rounded,
  'bed': Icons.bed_rounded,
  'shower': Icons.shower_rounded,
  'pool': Icons.pool_rounded,
  'kitchen': Icons.kitchen_rounded,
  'tv': Icons.tv_rounded,
  'sailing': Icons.sailing_rounded,
  'surfing': Icons.surfing_rounded,
  'skateboarding': Icons.skateboarding_rounded,
  'rowing': Icons.rowing_rounded,
  'self_improvement': Icons.self_improvement_rounded,
  'icecream': Icons.icecream_rounded,
  'cake': Icons.cake_rounded,
  'content_cut': Icons.content_cut_rounded,
  'science': Icons.science_rounded,
  'child_care': Icons.child_care_rounded,
  'elderly': Icons.elderly_rounded,
  'emoji_people': Icons.emoji_people_rounded,
  'theater_comedy': Icons.theater_comedy_rounded,
};

IconData _icone(String nome) => _icones[nome] ?? Icons.theater_comedy_rounded;

const List<PartyPasso> _passosExplicacao = [
  PartyPasso(
    icone: Icons.theater_comedy_rounded,
    titulo: 'Um atua, o resto adivinha',
    texto:
        'Na sua vez, você vê uma palavra secreta e atua sem falar '
        'nem fazer som. Vale gesto, careta e corpo todo!',
  ),
  PartyPasso(
    icone: Icons.chat_bubble_rounded,
    titulo: 'Palpite no feed',
    texto:
        'Quem não está atuando digita palpites no celular. '
        'Acertou, a vez acaba na hora e os pontos caem.',
  ),
  PartyPasso(
    icone: Icons.timer_rounded,
    titulo: 'Tempo só atuando',
    texto:
        'O relógio só corre durante a atuação. Preparar e ver o '
        'resultado esperam todo mundo confirmar, sem pressa.',
  ),
  PartyPasso(
    icone: Icons.emoji_events_rounded,
    titulo: 'Pontos para os dois',
    texto:
        'Quem acerta ganha 100 + bônus de velocidade; quem atuou '
        'ganha 80. Na última volta pode valer o dobro!',
  ),
];

void _abrirGuiaMimica(BuildContext context) {
  final guide = gameGuideBySlug(mimicaGameId);
  if (guide == null) {
    // Guia ainda não cadastrado: a explicação por etapas cobre.
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PartyExplicacao(
        artStyle: PartyArtStyle.theater,
          titulo: 'Mímica',
          passos: _passosExplicacao,
          cor: _corJogo,
          rotuloFinal: 'Entendi!',
          onDone: () => Navigator.of(context).pop(),
        ),
      ),
    );
    return;
  }
  showGameGuide(
    context,
    guide,
    colors: const [TurmoraColors.backgroundLight, TurmoraColors.background],
    accent: _corJogo,
  );
}

// ---------------------------------------------------------------------------
// Configuração do anfitrião por etapas
// ---------------------------------------------------------------------------

class MimicaSetupScreen extends StatefulWidget {
  const MimicaSetupScreen({super.key});

  @override
  State<MimicaSetupScreen> createState() => _MimicaSetupScreenState();
}

class _MimicaSetupScreenState extends State<MimicaSetupScreen> {
  static const _chaveTurma = 'mimica_palavras_turma';

  MimicaConfig _config = const MimicaConfig();
  int _etapa = 0;
  final _palavraTurmaController = TextEditingController();
  String _categoriaTurma = 'acoes';

  @override
  void initState() {
    super.initState();
    _carregarTurma();
    ServicoDeSom.instancia.tocarMomento(
      MomentoSonoro.escrita,
      jogo: mimicaGameId,
    );
  }

  @override
  void dispose() {
    _palavraTurmaController.dispose();
    super.dispose();
  }

  Future<void> _carregarTurma() async {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveTurma);
    if (bruto == null || !mounted) return;
    try {
      final lista = jsonDecode(bruto);
      if (lista is! List) return;
      setState(() {
        _config = _config.copyWith(
          palavrasTurma: [
            for (final item in lista)
              if (item is Map)
                MimicaPalavraTurma.fromJson(
                  item.map((k, v) => MapEntry(k.toString(), v)),
                ),
          ],
        );
      });
    } catch (_) {
      // Banco guardado ilegível: começa vazio, sem travar a tela.
    }
  }

  Future<void> _salvarTurma() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chaveTurma,
      jsonEncode([for (final p in _config.palavrasTurma) p.toJson()]),
    );
  }

  void _abrir(Widget tela) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => tela));
  }

  @override
  Widget build(BuildContext context) {
    return PartySetupShell(
      artStyle: PartyArtStyle.theater,
      nome: 'Mímica',
      capa: 'assets/images/mimica/capa.webp',
      cor: _corJogo,
      etapas: const ['Partida', 'Categorias', 'Regras', 'Turma', 'Resumo'],
      etapaAtual: _etapa,
      onEtapa: (etapa) => setState(() => _etapa = etapa),
      onCriarSala: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
        _abrir(HostRoomScreen(adapter: MimicaAdapter(config: _config)));
      },
      onSolo: () => _abrir(
        PartySoloSetup(
          artStyle: PartyArtStyle.theater,
          nomeJogo: 'Mímica',
          cor: _corJogo,
          minBots: 2,
          maxBots: 11,
          botsInicial: 5,
          texto:
              'A turma simulada atua com pistas visuais em sequência '
              'para você adivinhar — e palpita no feed quando é você '
              'quem atua de verdade.',
          onComecar: (bots) =>
              _abrir(_MimicaSoloScreen(config: _config, quantidadeBots: bots)),
        ),
      ),
      onEntrar: () => _abrir(const JoinRoomScreen()),
      onComoJogar: () => _abrirGuiaMimica(context),
      child: switch (_etapa) {
        0 => _etapaPartida(),
        1 => _etapaCategorias(),
        2 => _etapaRegras(),
        3 => _etapaTurma(),
        _ => _etapaResumo(),
      },
    );
  }

  Widget _rotulo(String texto) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 11),
    child: PartyTitulo(texto, tamanho: 19),
  );

  Widget _etapaPartida() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Como vai ser a partida?', tamanho: 23),
        _rotulo('Voltas (cada um atua uma vez por volta)'),
        PartyEscolha(
          opcoes: const [
            ('1', '1 volta'),
            ('2', '2 voltas'),
            ('3', '3 voltas'),
          ],
          selecionada: '${_config.voltas}',
          cor: _corJogo,
          onEscolher: (id) =>
              setState(() => _config = _config.copyWith(voltas: int.parse(id))),
        ),
        _rotulo('Tempo de cada atuação'),
        PartyEscolha(
          opcoes: const [('60', '60s'), ('90', '90s'), ('120', '120s')],
          selecionada: '${_config.segundosPorVez}',
          cor: TurmoraColors.yellow,
          onEscolher: (id) => setState(
            () => _config = _config.copyWith(segundosPorVez: int.parse(id)),
          ),
        ),
        _rotulo('Dificuldade das palavras'),
        PartyEscolha(
          opcoes: const [
            ('facil', 'Fácil'),
            ('misto', 'Misto'),
            ('dificil', 'Difícil'),
          ],
          selecionada: _config.dificuldade,
          cor: TurmoraColors.coral,
          onEscolher: (id) =>
              setState(() => _config = _config.copyWith(dificuldade: id)),
        ),
        _rotulo('Passes por vez (trocar a palavra)'),
        PartyEscolha(
          opcoes: const [
            ('0', 'Nenhum'),
            ('1', '1 passe'),
            ('2', '2 passes'),
            ('3', '3 passes'),
          ],
          selecionada: '${_config.passesPorVez}',
          cor: TurmoraColors.blue,
          onEscolher: (id) => setState(
            () => _config = _config.copyWith(passesPorVez: int.parse(id)),
          ),
        ),
      ],
    );
  }

  Widget _etapaCategorias() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Quais categorias entram?', tamanho: 23),
        const SizedBox(height: 8),
        const Text(
          'Toque para ligar e desligar. Pelo menos uma precisa ficar.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < mimicaCategorias.length; i++) ...[
          _cardCategoria(mimicaCategorias[i], _cores[i % _cores.length]),
          const SizedBox(height: 11),
        ],
      ],
    );
  }

  Widget _cardCategoria(MimicaCategoria categoria, Color cor) {
    final ligada = _config.categorias.contains(categoria.id);
    return PartyCard(
      cor: ligada ? cor : TurmoraColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      onTap: () {
        final cats = [..._config.categorias];
        if (ligada) {
          if (cats.length <= 1) return;
          cats.remove(categoria.id);
        } else {
          cats.add(categoria.id);
        }
        setState(() => _config = _config.copyWith(categorias: cats));
      },
      child: Row(
        children: [
          Icon(
            _icone(categoria.icone),
            size: 26,
            color: ligada ? TurmoraColors.ink : TurmoraColors.muted,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  categoria.nome,
                  style: TextStyle(
                    color: ligada ? TurmoraColors.ink : TurmoraColors.paper,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  categoria.descricao,
                  style: TextStyle(
                    color: ligada
                        ? TurmoraColors.ink.withValues(alpha: 0.72)
                        : TurmoraColors.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            ligada ? Icons.check_circle_rounded : Icons.circle_outlined,
            color: ligada ? TurmoraColors.ink : TurmoraColors.muted,
          ),
        ],
      ),
    );
  }

  Widget _etapaRegras() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Dicas e pontos', tamanho: 23),
        const SizedBox(height: 18),
        PartyInterruptor(
          titulo: 'Dica de categoria',
          descricao: 'Quem palpita vê a categoria da palavra.',
          ligado: _config.dicaCategoria,
          cor: _corJogo,
          onMudar: (v) =>
              setState(() => _config = _config.copyWith(dicaCategoria: v)),
        ),
        const SizedBox(height: 12),
        PartyInterruptor(
          titulo: 'Dica na metade do tempo',
          descricao: 'Aparece a primeira letra e o número de letras.',
          ligado: _config.dicaMetade,
          cor: TurmoraColors.yellow,
          onMudar: (v) =>
              setState(() => _config = _config.copyWith(dicaMetade: v)),
        ),
        const SizedBox(height: 12),
        PartyInterruptor(
          titulo: 'Última volta em dobro',
          descricao: 'Pontos dobrados na volta final, pra virar o jogo.',
          ligado: _config.ultimaVoltaDobro,
          cor: TurmoraColors.coral,
          onMudar: (v) =>
              setState(() => _config = _config.copyWith(ultimaVoltaDobro: v)),
        ),
      ],
    );
  }

  Widget _etapaTurma() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Palavras da turma', tamanho: 23),
        const SizedBox(height: 8),
        const Text(
          'Crie palavras que só a sua turma entende. Ficam guardadas '
          'neste aparelho e entram misturadas ao banco do jogo.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _palavraTurmaController,
          maxLength: 40,
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
          decoration: InputDecoration(
            hintText: 'Ex.: dançar no chuveiro',
            hintStyle: const TextStyle(color: TurmoraColors.muted),
            filled: true,
            fillColor: TurmoraColors.surface,
            counterStyle: const TextStyle(color: TurmoraColors.muted),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: TurmoraColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: TurmoraColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _corJogo, width: 2),
            ),
          ),
        ),
        _rotulo('Categoria da palavra'),
        PartyEscolha(
          opcoes: [
            for (final categoria in mimicaCategorias)
              (categoria.id, categoria.nome),
          ],
          selecionada: _categoriaTurma,
          cor: _corJogo,
          onEscolher: (id) => setState(() => _categoriaTurma = id),
        ),
        const SizedBox(height: 18),
        PartyButton(
          label: 'Adicionar palavra',
          icone: Icons.add_rounded,
          cor: _corJogo,
          onPressed: () {
            final palavra = _palavraTurmaController.text.trim();
            if (palavra.length < 2) return;
            setState(() {
              _config = _config.copyWith(
                palavrasTurma: [
                  ..._config.palavrasTurma,
                  MimicaPalavraTurma(
                    palavra: palavra,
                    categoria: _categoriaTurma,
                  ),
                ],
              );
              _palavraTurmaController.clear();
            });
            _salvarTurma();
          },
        ),
        if (_config.palavrasTurma.isNotEmpty) ...[
          _rotulo('Guardadas (${_config.palavrasTurma.length})'),
          for (var i = 0; i < _config.palavrasTurma.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: PartyCard(
                cor: TurmoraColors.surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_config.palavrasTurma[i].palavra}  •  '
                        '${mimicaCategoriaNome(_config.palavrasTurma[i].categoria)}',
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Apagar palavra',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: TurmoraColors.coral,
                      ),
                      onPressed: () {
                        setState(() {
                          final lista = [..._config.palavrasTurma]..removeAt(i);
                          _config = _config.copyWith(palavrasTurma: lista);
                        });
                        _salvarTurma();
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _etapaResumo() {
    final c = _config.sanitized();
    String simNao(bool v) => v ? 'sim' : 'não';
    final linhas = <(String, String)>[
      ('Voltas', '${c.voltas} (cada um atua ${c.voltas}x)'),
      ('Tempo por atuação', '${c.segundosPorVez} segundos'),
      ('Dificuldade', c.dificuldade),
      ('Passes por vez', '${c.passesPorVez}'),
      ('Categorias', c.categorias.map(mimicaCategoriaNome).join(', ')),
      ('Dica de categoria', simNao(c.dicaCategoria)),
      ('Dica na metade', simNao(c.dicaMetade)),
      ('Última volta em dobro', simNao(c.ultimaVoltaDobro)),
      ('Palavras da turma', '${c.palavrasTurma.length}'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Tudo pronto!', tamanho: 23),
        const SizedBox(height: 8),
        const Text(
          'Crie a sala e mostre o QR code para a turma entrar, cada '
          'um no seu celular — ou teste sozinho contra os bots.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        PartyCard(
          cor: TurmoraColors.paper,
          child: Column(
            children: [
              for (final (rotulo, valor) in linhas)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 150,
                        child: Text(
                          rotulo,
                          style: TextStyle(
                            color: TurmoraColors.ink.withValues(alpha: 0.65),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          valor,
                          style: const TextStyle(
                            color: TurmoraColors.ink,
                            fontSize: 14.5,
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
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Modo solo
// ---------------------------------------------------------------------------

class _MimicaSoloScreen extends StatefulWidget {
  const _MimicaSoloScreen({required this.config, required this.quantidadeBots});

  final MimicaConfig config;
  final int quantidadeBots;

  @override
  State<_MimicaSoloScreen> createState() => _MimicaSoloScreenState();
}

class _MimicaSoloScreenState extends State<_MimicaSoloScreen> {
  MimicaSoloSession? _session;
  Timer? _timer;
  bool _explicacaoVista = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _comecar() async {
    final profile = await PlayerProfile.load();
    if (!mounted) return;
    setState(() {
      _explicacaoVista = true;
      _session = MimicaSoloSession(
        config: widget.config,
        nomeHumano: profile.nome.trim().isEmpty ? 'Você' : profile.nome,
        personagemHumano: stopPersonagemIndice(profile.avatarId),
        corHumano: stopCorIndice(profile.corId),
        quantidadeBots: widget.quantidadeBots,
      );
    });
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _session?.tick();
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_explicacaoVista) {
      return PartyExplicacao(
        artStyle: PartyArtStyle.theater,
        titulo: 'Mímica sozinho',
        passos: _passosExplicacao,
        cor: _corJogo,
        onDone: _comecar,
      );
    }
    final session = _session;
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: session == null
                ? const Center(
                    child: CircularProgressIndicator(color: _corJogo),
                  )
                : MimicaView(
                    view: session.view,
                    isHost: true,
                    topInset: 56,
                    onAction: (action) {
                      final tipo = pvStr(action['tipo'], pvStr(action['kind']));
                      if (tipo.isEmpty) return;
                      session.action(tipo, action);
                      if (mounted) setState(() {});
                    },
                  ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 8, top: 4),
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 22),
                  color: TurmoraColors.paper.withValues(alpha: 0.8),
                  tooltip: 'Sair da partida solo',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Partida em tela inteira
// ---------------------------------------------------------------------------

/// A partida da Mímica a partir da visão do anfitrião (ou da sessão
/// solo). Ações emitidas com `kind` e `tipo` iguais: `comecar`,
/// `palpite` (`texto`), `passar`, `desistir`, `confirmar`,
/// `desistir_palpite` (solo) e `revanche`.
class MimicaView extends StatefulWidget {
  const MimicaView({
    super.key,
    required this.view,
    required this.onAction,
    required this.isHost,
    this.topInset = 16,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;
  final bool isHost;
  final double topInset;

  @override
  State<MimicaView> createState() => _MimicaViewState();
}

class _MimicaViewState extends State<MimicaView> {
  final _palpiteController = TextEditingController();
  bool _explicacaoVista = false;
  String _faseSom = '';
  int _ultimoSegundoContagem = -1;

  String get _fase => pvStr(widget.view['fase'], 'aguardando');
  bool get _deitada => _fase == 'revelacao' || _fase == 'fim';

  @override
  void initState() {
    super.initState();
    _aplicarFase();
  }

  @override
  void didUpdateWidget(MimicaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _aplicarFase();
    // Contagem regressiva sonora nos últimos 5 segundos.
    final segundos = pvInt(widget.view['segundosRestantes']);
    if (_fase == 'atuando' &&
        segundos > 0 &&
        segundos <= 5 &&
        segundos != _ultimoSegundoContagem) {
      _ultimoSegundoContagem = segundos;
      ServicoDeSom.instancia.efeito(
        EfeitoSonoro.contagem,
        volumeRelativo: 0.85,
      );
    }
  }

  void _aplicarFase() {
    partyAplicarOrientacao(_deitada);
    if (_fase == _faseSom) return;
    final anterior = _faseSom;
    _faseSom = _fase;
    final momento = switch (_fase) {
      'revelacao' => MomentoSonoro.revelacao,
      'fim' => MomentoSonoro.podio,
      _ => MomentoSonoro.escrita,
    };
    ServicoDeSom.instancia.tocarMomento(momento, jogo: mimicaGameId);
    if (_fase == 'revelacao' && anterior == 'atuando') {
      if (widget.view['acertadorId'] != null) {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.acerto, volumeRelativo: 0.9);
      } else {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.erro, volumeRelativo: 0.7);
      }
    }
  }

  @override
  void dispose() {
    _palpiteController.dispose();
    partyAplicarOrientacao(false);
    super.dispose();
  }

  void _agir(String tipo, [Map<String, Object?> dados = const {}]) {
    widget.onAction({'kind': tipo, 'tipo': tipo, ...dados});
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    // Explicação em tela inteira antes da primeira vez: só avança
    // no toque (o ator também está lendo a dele, então o relógio
    // não começa sem todo mundo ter tido chance de ler).
    if (!_explicacaoVista &&
        _fase == 'preparo' &&
        pvInt(view['volta'], 1) == 1 &&
        view['solo'] != true) {
      return PartyExplicacao(
        artStyle: PartyArtStyle.theater,
        titulo: 'Mímica',
        passos: _passosExplicacao,
        cor: _corJogo,
        onDone: () => setState(() => _explicacaoVista = true),
      );
    }
    return Material(
      color: TurmoraColors.background,
      child: PartyIdentityBackground(
        style: PartyArtStyle.theater,
        child: Stack(
          children: [
            Positioned.fill(
              child: switch (_fase) {
                'preparo' => _preparo(view),
                'atuando' => _atuando(view),
                'revelacao' => _revelacao(view),
                'fim' => _fim(view),
                _ => const Center(
                  child: CircularProgressIndicator(color: _corJogo),
                ),
              },
            ),
            PartyAvisoGirar(querDeitada: _deitada),
          ],
        ),
      ),
    );
  }

  Widget _topo(String rotulo) {
    return Row(
      children: [
        Expanded(
          child: Text(
            rotulo.toUpperCase(),
            style: const TextStyle(
              color: _corJogo,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.6,
            ),
          ),
        ),
        const BotaoDeSom(tamanho: 32),
      ],
    );
  }

  Map<String, Object?> _jogadorDaVisao(Map<String, Object?> view, String? id) {
    for (final jogador in pvMapList(view['jogadores'])) {
      if (pvStr(jogador['id']) == id) return jogador;
    }
    return const {};
  }

  // ------------------------------------------------------------- Preparo
  Widget _preparo(Map<String, Object?> view) {
    final souAtor = pvBool(view['souAtor']);
    final ator = _jogadorDaVisao(view, pvStr(view['atorId']));
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, widget.topInset, 24, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _topo(
              'Volta ${pvInt(view['volta'], 1)} de ${pvInt(view['totalVoltas'], 1)}'
              '${pvBool(view['ultimaVoltaDobroAtiva']) ? ' • pontos em dobro!' : ''}',
            ),
            const Spacer(),
            if (souAtor) ...[
              const Center(
                child: PartyTitulo('Sua vez de atuar!', tamanho: 27),
              ),
              const SizedBox(height: 20),
              PartyCard(
                cor: TurmoraColors.yellow,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                child: Column(
                  children: [
                    Icon(
                      _icone(pvStr(view['icone'], 'theater_comedy')),
                      size: 44,
                      color: TurmoraColors.ink,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      pvStr(view['palavra']),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: TurmoraColors.ink,
                        fontSize: 36,
                        height: 1.12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${pvStr(view['categoriaNome'])}  •  '
                      '${'★' * pvInt(view['dificuldade'], 1)}',
                      style: TextStyle(
                        color: TurmoraColors.ink.withValues(alpha: 0.7),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.visibility_off_rounded,
                    size: 17,
                    color: TurmoraColors.muted,
                  ),
                  SizedBox(width: 7),
                  Text(
                    'Só você vê esta palavra. Sem falar, hein?',
                    style: TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ] else ...[
              Center(child: PartyJogadorChip(jogador: ator, tamanho: 84)),
              const SizedBox(height: 20),
              Center(
                child: PartyTitulo(
                  '${pvStr(view['atorNome'])} vai atuar!',
                  tamanho: 27,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Prepare os palpites: quando a atuação começar, '
                'digite o que você acha que é.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 15,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (pvStr(view['categoriaNome']).isNotEmpty) ...[
                const SizedBox(height: 16),
                Center(
                  child: _chipDica(
                    'Categoria: ${pvStr(view['categoriaNome'])}',
                  ),
                ),
              ],
            ],
            const Spacer(),
            if (souAtor)
              PartyButton(
                label: 'Começar a atuar',
                icone: Icons.play_arrow_rounded,
                cor: _corJogo,
                onPressed: () => _agir('comecar'),
              )
            else
              const Text(
                'Esperando começar… (sem relógio por enquanto)',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chipDica(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: TurmoraColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _corJogo, width: 2),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          color: TurmoraColors.paper,
          fontSize: 13.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  // ------------------------------------------------------------- Atuando
  Widget _atuando(Map<String, Object?> view) {
    final souAtor = pvBool(view['souAtor']);
    final palpites = pvMapList(view['palpites']);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, widget.topInset, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _topo(
              souAtor
                  ? 'Você está atuando'
                  : '${pvStr(view['atorNome'])} está atuando',
            ),
            const SizedBox(height: 10),
            PartyCronometro(
              segundos: pvInt(view['segundosRestantes']),
              total: pvInt(view['tempoDaFase'], 90),
              cor: _corJogo,
            ),
            const SizedBox(height: 14),
            if (souAtor) _cardPalavraAtor(view) else _palcoBot(view),
            const SizedBox(height: 14),
            Expanded(child: _feed(palpites, view)),
            const SizedBox(height: 12),
            if (souAtor)
              Row(
                children: [
                  Expanded(
                    child: PartyButton(
                      label: 'Passar (${pvInt(view['passesRestantes'])})',
                      icone: Icons.swap_horiz_rounded,
                      cor: TurmoraColors.surface,
                      corTexto: TurmoraColors.paper,
                      compacto: true,
                      onPressed: pvBool(view['possoPassar'])
                          ? () => _agir('passar')
                          : null,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: PartyButton(
                      label: 'Desistir da vez',
                      icone: Icons.flag_rounded,
                      cor: TurmoraColors.coral,
                      corTexto: TurmoraColors.paper,
                      compacto: true,
                      onPressed: () => _agir('desistir'),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _palpiteController,
                      maxLength: 60,
                      textInputAction: TextInputAction.send,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Seu palpite…',
                        hintStyle: const TextStyle(color: TurmoraColors.muted),
                        counterText: '',
                        filled: true,
                        fillColor: TurmoraColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: TurmoraColors.border,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: TurmoraColors.border,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: _corJogo,
                            width: 2,
                          ),
                        ),
                      ),
                      onSubmitted: (_) => _enviarPalpite(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 118,
                    child: PartyButton(
                      label: 'Palpitar',
                      icone: Icons.send_rounded,
                      cor: _corJogo,
                      compacto: true,
                      onPressed: _enviarPalpite,
                    ),
                  ),
                ],
              ),
            if (!souAtor && view['solo'] == true) ...[
              const SizedBox(height: 9),
              PartyButton(
                label: 'Desistir e revelar',
                icone: Icons.visibility_rounded,
                cor: TurmoraColors.surface,
                corTexto: TurmoraColors.muted,
                compacto: true,
                onPressed: () => _agir('desistir_palpite'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _enviarPalpite() {
    final texto = _palpiteController.text.trim();
    if (texto.isEmpty) return;
    ServicoDeSom.instancia.efeito(EfeitoSonoro.envio, volumeRelativo: 0.7);
    _agir('palpite', {'texto': texto});
    _palpiteController.clear();
  }

  Widget _cardPalavraAtor(Map<String, Object?> view) {
    return PartyCard(
      cor: TurmoraColors.yellow,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Icon(
            _icone(pvStr(view['icone'], 'theater_comedy')),
            size: 38,
            color: TurmoraColors.ink,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pvStr(view['palavra']),
                  style: const TextStyle(
                    color: TurmoraColors.ink,
                    fontSize: 27,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  '${pvStr(view['categoriaNome'])} • atue sem falar!',
                  style: TextStyle(
                    color: TurmoraColors.ink.withValues(alpha: 0.7),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Palco de quem palpita: no solo, o bot "atua" com ícone grande
  /// animado e pistas em sequência; na sala, categoria e dica.
  Widget _palcoBot(Map<String, Object?> view) {
    final pistas = pvStrList(view['pistasVisuais']);
    final totalPistas = pvInt(view['totalPistas']);
    final dicaExtra = pvStr(view['dicaExtra']);
    return PartyCard(
      cor: TurmoraColors.surface,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        children: [
          if (totalPistas > 0) ...[
            TweenAnimationBuilder<double>(
              key: ValueKey(pistas.length),
              tween: Tween(begin: 0.82, end: 1),
              duration: const Duration(milliseconds: 450),
              curve: Curves.elasticOut,
              builder: (context, escala, child) =>
                  Transform.scale(scale: escala, child: child),
              child: Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  color: _corJogo,
                  shape: BoxShape.circle,
                  border: Border.all(color: TurmoraColors.ink, width: 3),
                  boxShadow: [partySombraDura(TurmoraColors.ink, 4)],
                ),
                child: Icon(
                  _icone(pvStr(view['iconePalavra'], 'theater_comedy')),
                  size: 46,
                  color: TurmoraColors.ink,
                ),
              ),
            ),
            const SizedBox(height: 13),
            for (var i = 0; i < pistas.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  '🎭 ${pistas[i]}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: i == pistas.length - 1
                        ? TurmoraColors.paper
                        : TurmoraColors.muted,
                    fontSize: 15,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            if (pistas.length < totalPistas)
              const Text(
                'Mais pistas vêm aí…',
                style: TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ] else
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.visibility_rounded, size: 30, color: _corJogo),
                SizedBox(width: 11),
                Flexible(
                  child: Text(
                    'Olhe a atuação e palpite!',
                    style: TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 11),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (pvStr(view['categoriaNome']).isNotEmpty)
                _chipDica('Categoria: ${pvStr(view['categoriaNome'])}'),
              if (dicaExtra.isNotEmpty) _chipDica('Dica: $dicaExtra'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _feed(List<Map<String, Object?>> palpites, Map<String, Object?> view) {
    if (palpites.isEmpty) {
      return const Center(
        child: Text(
          'Os palpites aparecem aqui…',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    return ListView.builder(
      reverse: true,
      itemCount: palpites.length,
      itemBuilder: (context, index) {
        final palpite = palpites[palpites.length - 1 - index];
        final autor = _jogadorDaVisao(view, pvStr(palpite['autorId']));
        final meu = pvStr(palpite['autorId']) == pvStr(view['meuId']);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlayerAvatar(
                avatarId: pvAvatarId(autor),
                corId: pvCorId(autor),
                size: 32,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: meu ? _corJogo : TurmoraColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: meu ? TurmoraColors.ink : TurmoraColors.border,
                      width: 2,
                    ),
                  ),
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '${pvStr(palpite['autorNome'])}: ',
                          style: TextStyle(
                            color: meu
                                ? TurmoraColors.ink.withValues(alpha: 0.65)
                                : TurmoraColors.muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        TextSpan(
                          text: pvStr(palpite['texto']),
                          style: TextStyle(
                            color: meu
                                ? TurmoraColors.ink
                                : TurmoraColors.paper,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ----------------------------------------------------------- Revelação
  Widget _revelacao(Map<String, Object?> view) {
    final acertadorNome = pvStr(view['acertadorNome']);
    final motivo = pvStr(view['motivoFimVez']);
    final resultado = switch (motivo) {
      'acerto' =>
        '$acertadorNome acertou em ${pvInt(view['tempoAcerto'])}s! 🎉',
      'desistiu' => '${pvStr(view['atorNome'])} desistiu da vez.',
      'ator_caiu' => '${pvStr(view['atorNome'])} caiu da partida.',
      _ => 'O tempo acabou e ninguém acertou.',
    };
    final pontosVez = pvMap(view['pontosVez']);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'REVELAÇÃO • VOLTA ${pvInt(view['volta'], 1)} DE '
                    '${pvInt(view['totalVoltas'], 1)}',
                    style: const TextStyle(
                      color: _corJogo,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                const BotaoDeSom(tamanho: 28),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: PartyCard(
                      cor: TurmoraColors.yellow,
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _icone(pvStr(view['icone'], 'theater_comedy')),
                              size: 40,
                              color: TurmoraColors.ink,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              pvStr(view['palavra']),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: TurmoraColors.ink,
                                fontSize: 34,
                                height: 1.1,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              resultado,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: TurmoraColors.ink.withValues(
                                  alpha: 0.78,
                                ),
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (pontosVez.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 8,
                                children: [
                                  for (final entrada in pontosVez.entries)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: TurmoraColors.ink,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        '${pvStr(_jogadorDaVisao(view, entrada.key)['nome'])} '
                                        '+${pvInt(entrada.value)}',
                                        style: const TextStyle(
                                          color: TurmoraColors.yellow,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(flex: 4, child: _placarMini(view)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PartyConfirmBar(
              jogadores: pvMapList(view['jogadores']),
              confirmados: pvStrList(view['confirmados']),
              euConfirmei: pvBool(view['euConfirmei']),
              cor: _corJogo,
              compacto: true,
              rotulo: 'Vi! Próxima vez',
              onConfirmar: () => _agir('confirmar'),
            ),
          ],
        ),
      ),
    );
  }

  /// Placar compacto que cabe deitado sem rolagem (até 12
  /// jogadores): chips em duas colunas, encolhendo se precisar.
  Widget _placarMini(Map<String, Object?> view) {
    final placar = pvMapList(view['placar']);
    final meuId = pvStr(view['meuId']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'PLACAR',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 7),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 352,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final jogador in placar)
                    Container(
                      width: 172,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: pvStr(jogador['id']) == meuId
                            ? _corJogo
                            : TurmoraColors.surface,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: pvStr(jogador['id']) == meuId
                              ? TurmoraColors.ink
                              : TurmoraColors.border,
                          width: 2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            '${pvInt(jogador['posicao'])}º',
                            style: TextStyle(
                              color: pvStr(jogador['id']) == meuId
                                  ? TurmoraColors.ink
                                  : TurmoraColors.muted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(width: 5),
                          PlayerAvatar(
                            avatarId: pvAvatarId(jogador),
                            corId: pvCorId(jogador),
                            size: 24,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                pvStr(jogador['nome']),
                                maxLines: 1,
                                style: TextStyle(
                                  color: pvStr(jogador['id']) == meuId
                                      ? TurmoraColors.ink
                                      : TurmoraColors.paper,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          if (pvInt(jogador['pontosRodada']) != 0)
                            Padding(
                              padding: const EdgeInsets.only(right: 3),
                              child: Text(
                                '+${pvInt(jogador['pontosRodada'])}',
                                style: const TextStyle(
                                  color: TurmoraColors.mint,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          Text(
                            '${pvInt(jogador['pontos'])}',
                            style: TextStyle(
                              color: pvStr(jogador['id']) == meuId
                                  ? TurmoraColors.ink
                                  : TurmoraColors.paper,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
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
      ],
    );
  }

  // ----------------------------------------------------------------- Fim
  Widget _fim(Map<String, Object?> view) {
    final placar = pvMapList(view['placar']);
    final vencedor = placar.isEmpty ? const <String, Object?>{} : placar.first;
    final euVenci = pvStr(vencedor['id']) == pvStr(view['meuId']);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'FIM DA PARTIDA',
              style: TextStyle(
                color: _corJogo,
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.emoji_events_rounded,
                          size: 52,
                          color: TurmoraColors.yellow,
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: PartyTitulo(
                            euVenci
                                ? 'Você venceu! 🏆'
                                : '${pvStr(vencedor['nome'])} venceu!',
                            tamanho: 28,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          euVenci
                              ? 'A turma que se cuide na revanche.'
                              : 'Com ${pvInt(vencedor['pontos'])} pontos de atuação e palpite.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: TurmoraColors.muted,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (widget.isHost)
                          PartyButton(
                            label: 'Revanche!',
                            icone: Icons.replay_rounded,
                            cor: TurmoraColors.coral,
                            corTexto: TurmoraColors.paper,
                            compacto: true,
                            onPressed: () => _agir('revanche'),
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
                        const SizedBox(height: 10),
                        PartyButton(
                          label: 'Voltar ao catálogo',
                          icone: Icons.home_rounded,
                          cor: TurmoraColors.surface,
                          corTexto: TurmoraColors.paper,
                          compacto: true,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(flex: 4, child: _placarMini(view)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
