/// Telas do **Quem sou eu?**: configuração do anfitrião por etapas,
/// partida em tela inteira (sala ou solo) e solo simulado.
///
/// Visual próprio do jogo: roxo de palco de perguntas, cards
/// coloridos com borda e sombra dura, uma decisão por vez. Em pé
/// para explicar, perguntar e palpitar; deitado na revelação, que
/// cabe inteira sem rolagem nem corte. Tempo só na vez; resposta
/// da turma e revelação avançam por voto/confirmação de todos.
library;

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quem_sou_eu_content.dart';
import '../game/quem_sou_eu_engine.dart';
import '../game/quem_sou_eu_solo.dart';
import '../multiplayer/quem_sou_eu_adapter.dart';
import '../services/sound_service.dart';
import 'brand.dart';
import 'game_guide.dart';
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'party_common.dart';
import 'player_avatar.dart';
import 'sound_control.dart';

const String quemSouEuGameId = 'quem-sou-eu';
const String quemSouEuCapa = 'assets/images/quem-sou-eu/capa.webp';

/// Roxo do palco de perguntas do Quem sou eu?.
const Color quemSouEuCor = Color(0xFF9B6BFF);

const List<Color> _coresCards = [
  Color(0xFFFFC83D),
  Color(0xFF53D6B0),
  Color(0xFFFF7AC6),
  Color(0xFF3196FF),
  Color(0xFFFF8A3D),
  Color(0xFF2ED3C6),
];

Color _corCard(int indice) => _coresCards[indice % _coresCards.length];

// ---------------------------------------------------------------------------
// Identidades da turma guardadas no aparelho
// ---------------------------------------------------------------------------

const String _chaveIdentidadesTurma =
    'turmora_quem_sou_eu_identidades_turma_v1';

Future<List<QuemSouEuIdentidadeTurma>> _carregarIdentidadesTurma() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveIdentidadesTurma);
    if (bruto == null || bruto.isEmpty) return const [];
    final decoded = jsonDecode(bruto);
    if (decoded is! List) return const [];
    return [
      for (final item in decoded) ?QuemSouEuIdentidadeTurma.fromJson(item),
    ];
  } catch (_) {
    return const [];
  }
}

Future<void> _guardarIdentidadesTurma(
  List<QuemSouEuIdentidadeTurma> identidades,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chaveIdentidadesTurma,
      jsonEncode([for (final i in identidades) i.toJson()]),
    );
  } catch (_) {
    // Sem guardar, a identidade vale só para esta partida.
  }
}

// ---------------------------------------------------------------------------
// Configuração do anfitrião
// ---------------------------------------------------------------------------

/// Tela do jogo no catálogo: configurar por etapas e, no resumo,
/// criar sala (QR), jogar sozinho simulado ou entrar numa sala.
class QuemSouEuSetupScreen extends StatefulWidget {
  const QuemSouEuSetupScreen({super.key});

  @override
  State<QuemSouEuSetupScreen> createState() => _QuemSouEuSetupScreenState();
}

class _QuemSouEuSetupScreenState extends State<QuemSouEuSetupScreen> {
  static const _etapas = [
    'Rodadas',
    'Categorias',
    'Ritmo',
    'Da turma',
    'Resumo',
  ];

  int _etapa = 0;
  int _rodadas = 2;
  final Set<String> _categoriasLigadas = {
    for (final categoria in quemSouEuCategorias) categoria.id,
  };
  int _tetoPerguntas = 15;
  int _segundosVez = 90;
  bool _perguntaLivre = true;

  List<QuemSouEuIdentidadeTurma> _turmaGuardadas = const [];
  final Set<String> _turmaSelecionadas = {};
  final TextEditingController _novaIdentidade = TextEditingController();
  String _categoriaNova = quemSouEuCategoriaTurma;
  String? _avisoTurma;

  PlayerProfile _perfil = const PlayerProfile();

  bool get _temIdentidades =>
      _categoriasLigadas.isNotEmpty || _turmaSelecionadas.isNotEmpty;

  int get _totalIdentidades {
    final doBanco = quemSouEuIdentidades
        .where((i) => _categoriasLigadas.contains(i.categoria))
        .length;
    return doBanco + _turmaSelecionadas.length;
  }

  QuemSouEuConfig get _config => QuemSouEuConfig(
    rodadas: _rodadas,
    categorias: [
      for (final categoria in quemSouEuCategorias)
        if (_categoriasLigadas.contains(categoria.id)) categoria.id,
    ],
    tetoPerguntas: _tetoPerguntas,
    segundosVez: _segundosVez,
    perguntaLivre: _perguntaLivre,
    identidadesTurma: [
      for (final identidade in _turmaGuardadas)
        if (_turmaSelecionadas.contains(identidade.nome)) identidade,
    ],
  );

  @override
  void initState() {
    super.initState();
    _carregarIdentidadesTurma().then((guardadas) {
      if (mounted) setState(() => _turmaGuardadas = guardadas);
    });
    PlayerProfile.load().then((perfil) {
      if (mounted) setState(() => _perfil = perfil);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ServicoDeSom.instancia.tocarMomento(
        MomentoSonoro.escrita,
        jogo: quemSouEuGameId,
      );
    });
  }

  @override
  void dispose() {
    _novaIdentidade.dispose();
    super.dispose();
  }

  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    if (mounted) {
      ServicoDeSom.instancia.tocarMomento(
        MomentoSonoro.escrita,
        jogo: quemSouEuGameId,
      );
    }
  }

  void _comoJogar() {
    final guide = gameGuideBySlug(quemSouEuGameId);
    if (guide == null) return;
    showGameGuide(
      context,
      guide,
      colors: const [TurmoraColors.backgroundLight, TurmoraColors.background],
      accent: quemSouEuCor,
    );
  }

  void _adicionarIdentidadeTurma() {
    final nome = _novaIdentidade.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (nome.length < 2) {
      setState(() => _avisoTurma = 'Escreva um nome com pelo menos 2 letras.');
      return;
    }
    if (nome.length > 40) {
      setState(() => _avisoTurma = 'Nome muito longo (máx. 40 letras).');
      return;
    }
    final jaExiste = _turmaGuardadas.any(
      (i) => i.nome.toLowerCase() == nome.toLowerCase(),
    );
    ServicoDeSom.instancia.efeito(EfeitoSonoro.acerto, volumeRelativo: 0.7);
    setState(() {
      _avisoTurma = null;
      if (!jaExiste) {
        _turmaGuardadas = [
          ..._turmaGuardadas,
          QuemSouEuIdentidadeTurma(nome: nome, categoria: _categoriaNova),
        ];
        _guardarIdentidadesTurma(_turmaGuardadas);
      }
      _turmaSelecionadas.add(
        _turmaGuardadas
            .firstWhere((i) => i.nome.toLowerCase() == nome.toLowerCase())
            .nome,
      );
      _novaIdentidade.clear();
    });
  }

  void _apagarIdentidadeTurma(QuemSouEuIdentidadeTurma identidade) {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    setState(() {
      _turmaGuardadas = [
        for (final i in _turmaGuardadas)
          if (i.nome != identidade.nome) i,
      ];
      _turmaSelecionadas.remove(identidade.nome);
    });
    _guardarIdentidadesTurma(_turmaGuardadas);
  }

  @override
  Widget build(BuildContext context) {
    return PartySetupShell(
      artStyle: PartyArtStyle.quizShow,
      nome: 'Quem sou eu?',
      capa: quemSouEuCapa,
      cor: quemSouEuCor,
      etapas: _etapas,
      etapaAtual: _etapa,
      onEtapa: (etapa) => setState(() => _etapa = etapa),
      criarSalaHabilitado: _temIdentidades,
      aviso: _temIdentidades
          ? null
          : 'Ligue pelo menos uma categoria ou escolha uma identidade '
                'da turma para começar.',
      onCriarSala: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
        _abrir(HostRoomScreen(adapter: QuemSouEuAdapter(config: _config)));
      },
      onSolo: () {
        if (!_temIdentidades) {
          setState(() => _etapa = 1);
          return;
        }
        _abrir(
          PartySoloSetup(
          artStyle: PartyArtStyle.quizShow,
            nomeJogo: 'Quem sou eu?',
            cor: quemSouEuCor,
            minBots: 2,
            maxBots: 11,
            botsInicial: 5,
            texto:
                'Os bots deduzem a própria identidade eliminando '
                'candidatos a cada resposta — e votam nas suas '
                'perguntas livres. Você vê a testa de todo mundo, '
                'menos a sua.',
            onComecar: (bots) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => QuemSouEuSoloScreen(
                    config: _config,
                    quantidadeBots: bots,
                    perfil: _perfil,
                  ),
                ),
              );
            },
          ),
        );
      },
      onEntrar: () => _abrir(const JoinRoomScreen()),
      onComoJogar: _comoJogar,
      child: switch (_etapa) {
        0 => _etapaRodadas(),
        1 => _etapaCategorias(),
        2 => _etapaRitmo(),
        3 => _etapaTurma(),
        _ => _etapaResumo(),
      },
    );
  }

  Widget _etapaRodadas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Quem é você… sem você saber?', tamanho: 24),
        const SizedBox(height: 10),
        const Text(
          'Cada um recebe uma identidade secreta na testa: todo mundo '
          'vê a sua, menos você. Na sua vez, faça uma pergunta de '
          'sim ou não — ou arrisque o palpite. Quanto menos '
          'perguntas usar, mais pontos.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 15,
            height: 1.45,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 26),
        const PartyTitulo('Quantas rodadas?', tamanho: 20),
        const SizedBox(height: 14),
        PartyEscolha(
          opcoes: const [
            ('1', '1 rodada'),
            ('2', '2 rodadas'),
            ('3', '3 rodadas'),
          ],
          selecionada: '$_rodadas',
          cor: quemSouEuCor,
          onEscolher: (id) => setState(() => _rodadas = int.parse(id)),
        ),
        const SizedBox(height: 16),
        const Text(
          'Identidades novas a cada rodada; quem começa gira, para '
          'ninguém ter vantagem fixa.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 13.5,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _etapaCategorias() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Quem pode estar na sua testa?', tamanho: 24),
        const SizedBox(height: 10),
        Text(
          '$_totalIdentidades identidades no sorteio. Toque para '
          'ligar ou desligar cada categoria.',
          style: const TextStyle(
            color: TurmoraColors.muted,
            fontSize: 15,
            height: 1.45,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < quemSouEuCategorias.length; i++) ...[
          _categoriaCard(quemSouEuCategorias[i], i),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _categoriaCard(QuemSouEuCategoria categoria, int indice) {
    final ligada = _categoriasLigadas.contains(categoria.id);
    final total = quemSouEuIdentidades
        .where((i) => i.categoria == categoria.id)
        .length;
    return PartyCard(
      cor: ligada ? _corCard(indice) : TurmoraColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
      onTap: () => setState(() {
        if (ligada) {
          _categoriasLigadas.remove(categoria.id);
        } else {
          _categoriasLigadas.add(categoria.id);
        }
      }),
      child: Row(
        children: [
          Icon(
            ligada ? Icons.check_circle_rounded : Icons.circle_outlined,
            color: ligada ? TurmoraColors.ink : TurmoraColors.muted,
            size: 26,
          ),
          const SizedBox(width: 12),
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
          Text(
            '$total',
            style: TextStyle(
              color: ligada ? TurmoraColors.ink : TurmoraColors.muted,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _etapaRitmo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Ritmo da dedução', tamanho: 24),
        const SizedBox(height: 22),
        const PartyTitulo('Perguntas por jogador em cada rodada', tamanho: 18),
        const SizedBox(height: 12),
        PartyEscolha(
          opcoes: const [
            ('10', '10 perguntas'),
            ('15', '15 perguntas'),
            ('20', '20 perguntas'),
          ],
          selecionada: '$_tetoPerguntas',
          cor: quemSouEuCor,
          onEscolher: (id) => setState(() => _tetoPerguntas = int.parse(id)),
        ),
        const SizedBox(height: 8),
        const Text(
          'Atingiu o teto, tem uma última vez só para palpitar ou passar.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 13.5,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 26),
        const PartyTitulo('Tempo da sua vez', tamanho: 18),
        const SizedBox(height: 12),
        PartyEscolha(
          opcoes: const [
            ('60', '60 segundos'),
            ('90', '90 segundos'),
            ('0', 'Sem tempo'),
          ],
          selecionada: '$_segundosVez',
          cor: quemSouEuCor,
          onEscolher: (id) => setState(() => _segundosVez = int.parse(id)),
        ),
        const SizedBox(height: 8),
        const Text(
          'O relógio só anda na vez de perguntar ou palpitar. '
          'Estourou, a vez passa.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 13.5,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 26),
        PartyInterruptor(
          titulo: 'Pergunta livre',
          descricao:
              'Além das perguntas prontas, cada um pode escrever a '
              'própria pergunta de sim ou não — a turma vota a resposta.',
          ligado: _perguntaLivre,
          cor: quemSouEuCor,
          onMudar: (valor) => setState(() => _perguntaLivre = valor),
        ),
      ],
    );
  }

  Widget _etapaTurma() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Identidades da turma', tamanho: 24),
        const SizedBox(height: 10),
        const Text(
          'Inventem quem pode aparecer na testa: o apelido do grupo, '
          'o cachorro da casa, um personagem de vocês. Ficam '
          'guardadas neste aparelho para as próximas partidas.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 15,
            height: 1.45,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        PartyCard(
          cor: TurmoraColors.yellow,
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_rounded, color: TurmoraColors.ink, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Identidade da turma não tem atributos: para ela, '
                  'pergunta pronta responde "não sei". Quem responde '
                  'de verdade é a turma, nas perguntas livres.',
                  style: TextStyle(
                    color: TurmoraColors.ink,
                    fontSize: 13.5,
                    height: 1.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _novaIdentidade,
          maxLength: 40,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _adicionarIdentidadeTurma(),
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
          decoration: _decoracaoCampo('Nome da identidade (ex.: Tio Zé)'),
        ),
        const SizedBox(height: 12),
        PartyEscolha(
          opcoes: [
            (quemSouEuCategoriaTurma, 'Da turma'),
            for (final categoria in quemSouEuCategorias)
              (categoria.id, categoria.nome),
          ],
          selecionada: _categoriaNova,
          cor: quemSouEuCor,
          onEscolher: (id) => setState(() => _categoriaNova = id),
        ),
        const SizedBox(height: 14),
        PartyButton(
          label: 'Adicionar identidade',
          icone: Icons.add_rounded,
          cor: quemSouEuCor,
          corTexto: TurmoraColors.paper,
          onPressed: _adicionarIdentidadeTurma,
        ),
        if (_avisoTurma != null) ...[
          const SizedBox(height: 10),
          Text(
            _avisoTurma!,
            style: const TextStyle(
              color: TurmoraColors.coral,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
        if (_turmaGuardadas.isNotEmpty) ...[
          const SizedBox(height: 24),
          const PartyTitulo('Guardadas neste aparelho', tamanho: 18),
          const SizedBox(height: 6),
          const Text(
            'Toque para marcar as que entram nesta partida.',
            style: TextStyle(
              color: TurmoraColors.muted,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _turmaGuardadas.length; i++)
                _chipTurma(_turmaGuardadas[i], i),
            ],
          ),
        ],
      ],
    );
  }

  Widget _chipTurma(QuemSouEuIdentidadeTurma identidade, int indice) {
    final selecionada = _turmaSelecionadas.contains(identidade.nome);
    return GestureDetector(
      onTap: () {
        ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
        setState(() {
          if (selecionada) {
            _turmaSelecionadas.remove(identidade.nome);
          } else {
            _turmaSelecionadas.add(identidade.nome);
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 9, 6, 9),
        decoration: BoxDecoration(
          color: selecionada ? _corCard(indice) : TurmoraColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selecionada ? TurmoraColors.ink : TurmoraColors.border,
            width: 2.5,
          ),
          boxShadow: selecionada
              ? [partySombraDura(TurmoraColors.ink, 3)]
              : const [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selecionada) ...[
              const Icon(
                Icons.check_rounded,
                size: 16,
                color: TurmoraColors.ink,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              '${identidade.nome} · '
              '${quemSouEuNomeCategoria(identidade.categoria)}',
              style: TextStyle(
                color: selecionada ? TurmoraColors.ink : TurmoraColors.paper,
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () => _apagarIdentidadeTurma(identidade),
              child: Icon(
                Icons.close_rounded,
                size: 18,
                color: selecionada ? TurmoraColors.ink : TurmoraColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _etapaResumo() {
    final categoriasNomes = [
      for (final categoria in quemSouEuCategorias)
        if (_categoriasLigadas.contains(categoria.id)) categoria.nome,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Pronto para deduzir?', tamanho: 24),
        const SizedBox(height: 18),
        PartyCard(
          cor: TurmoraColors.paper,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _linhaResumo(
                Icons.replay_rounded,
                '$_rodadas ${_rodadas == 1 ? 'rodada' : 'rodadas'}',
              ),
              _linhaResumo(
                Icons.style_rounded,
                categoriasNomes.isEmpty
                    ? 'Só identidades da turma'
                    : categoriasNomes.join(', '),
              ),
              _linhaResumo(
                Icons.people_rounded,
                '$_totalIdentidades identidades no sorteio'
                '${_turmaSelecionadas.isEmpty ? '' : ' (${_turmaSelecionadas.length} da turma)'}',
              ),
              _linhaResumo(
                Icons.help_rounded,
                'Até $_tetoPerguntas perguntas por jogador em cada rodada',
              ),
              _linhaResumo(
                Icons.timer_rounded,
                _segundosVez == 0
                    ? 'Sem tempo na vez'
                    : '$_segundosVez segundos por vez',
              ),
              _linhaResumo(
                Icons.edit_note_rounded,
                _perguntaLivre
                    ? 'Pergunta livre ligada (a turma vota)'
                    : 'Só perguntas prontas',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Pontos: acertou, ganha 200 menos 10 por pergunta feita '
          '(mínimo 50); o primeiro a acertar na rodada leva +50 de '
          'bônus. Na sala, cada um joga no próprio celular pelo QR code.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14,
            height: 1.45,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _linhaResumo(IconData icone, String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 20, color: quemSouEuCor),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                color: TurmoraColors.ink,
                fontSize: 15,
                height: 1.35,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

InputDecoration _decoracaoCampo(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(
      color: TurmoraColors.muted,
      fontWeight: FontWeight.w700,
    ),
    filled: true,
    fillColor: TurmoraColors.surface,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: TurmoraColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: TurmoraColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: quemSouEuCor, width: 2.5),
    ),
  );
}

// ---------------------------------------------------------------------------
// Solo simulado
// ---------------------------------------------------------------------------

/// Partida solo contra os bots (mesma tela da sala).
class QuemSouEuSoloScreen extends StatefulWidget {
  const QuemSouEuSoloScreen({
    super.key,
    required this.config,
    required this.quantidadeBots,
    required this.perfil,
    this.seed,
  });

  final QuemSouEuConfig config;
  final int quantidadeBots;
  final PlayerProfile perfil;
  final int? seed;

  @override
  State<QuemSouEuSoloScreen> createState() => _QuemSouEuSoloScreenState();
}

class _QuemSouEuSoloScreenState extends State<QuemSouEuSoloScreen> {
  late final QuemSouEuSoloSession _session;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final personagem = playerAvatarOptions.indexWhere(
      (o) => o.id == widget.perfil.avatarId,
    );
    final cor = playerColorOptions.indexWhere(
      (o) => o.id == widget.perfil.corId,
    );
    _session = QuemSouEuSoloSession(
      config: widget.config,
      nomeHumano: widget.perfil.nome.trim().isEmpty
          ? 'Você'
          : widget.perfil.nome.trim(),
      personagemHumano: personagem < 0 ? 0 : personagem,
      corHumano: cor < 0 ? 0 : cor,
      quantidadeBots: widget.quantidadeBots,
      seed: widget.seed,
    );
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _session.tick();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: QuemSouEuView(
              view: _session.view,
              isHost: true,
              topInset: 56,
              onAction: (action) {
                final tipo = pvStr(action['tipo'], pvStr(action['kind']));
                if (tipo.isEmpty) return;
                _session.action(tipo, action);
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

/// A partida a partir da visão enviada para este jogador (sala ou
/// solo). Devolve ações por [onAction] com `kind` e `tipo` iguais.
class QuemSouEuView extends StatefulWidget {
  const QuemSouEuView({
    super.key,
    required this.view,
    required this.isHost,
    required this.onAction,
    this.topInset = 16,
  });

  final Map<String, Object?> view;
  final bool isHost;
  final void Function(Map<String, Object?> action) onAction;
  final double topInset;

  @override
  State<QuemSouEuView> createState() => _QuemSouEuViewState();
}

class _QuemSouEuViewState extends State<QuemSouEuView> {
  final TextEditingController _palpite = TextEditingController();
  final TextEditingController _perguntaLivre = TextEditingController();

  /// Aba da minha vez: perguntar ou palpitar.
  bool _abaPalpite = false;

  final Set<int> _explicacoesMostradas = {};
  bool _explicacaoAberta = false;
  bool? _deitadaAplicada;
  MomentoSonoro? _ultimoMomento;
  String _ultimaAssinaturaSom = '';

  Map<String, Object?> get view => widget.view;
  String get _fase => pvStr(view['fase'], 'aguardando');
  int get _rodada => pvInt(view['rodada'], 1);
  int get _totalRodadas => pvInt(view['totalRodadas'], 2);
  String get _meuId => pvStr(view['meuId']);
  List<Map<String, Object?>> get _jogadores => pvMapList(view['jogadores']);
  List<Map<String, Object?>> get _placar => pvMapList(view['placar']);
  bool get _minhaVez => pvBool(view['minhaVez']);
  bool get _deitada => _fase == 'revelacao';

  Map<String, Object?>? _jogadorPorId(String id) {
    for (final jogador in _jogadores) {
      if (pvStr(jogador['id']) == id) return jogador;
    }
    return null;
  }

  void _acao(String tipo, [Map<String, Object?> dados = const {}]) {
    widget.onAction({'kind': tipo, 'tipo': tipo, ...dados});
  }

  @override
  void initState() {
    super.initState();
    _sincronizarOrientacao();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sincronizarMomento();
      _talvezExplicacao();
    });
  }

  @override
  void didUpdateWidget(QuemSouEuView old) {
    super.didUpdateWidget(old);
    final faseAntiga = pvStr(old.view['fase'], 'aguardando');
    if (faseAntiga == 'fim' && _fase == 'vez') {
      // Revanche: explicação de novo e campos limpos.
      _explicacoesMostradas.clear();
      _palpite.clear();
      _perguntaLivre.clear();
      _abaPalpite = false;
    }
    if (_minhaVez && !pvBool(old.view['minhaVez'])) {
      _abaPalpite = pvBool(view['chanceFinal']);
    }
    _sincronizarOrientacao();
    _reagirMudancas(old);
    _sincronizarMomento();
    _talvezExplicacao();
  }

  @override
  void dispose() {
    partyAplicarOrientacao(false);
    _palpite.dispose();
    _perguntaLivre.dispose();
    super.dispose();
  }

  void _sincronizarOrientacao() {
    if (_deitadaAplicada == _deitada) return;
    _deitadaAplicada = _deitada;
    partyAplicarOrientacao(_deitada);
  }

  MomentoSonoro get _momentoAtual => switch (_fase) {
    'revelacao' => MomentoSonoro.revelacao,
    'fim' => MomentoSonoro.podio,
    _ => MomentoSonoro.escrita,
  };

  void _sincronizarMomento() {
    final momento = _momentoAtual;
    if (momento == _ultimoMomento) return;
    _ultimoMomento = momento;
    ServicoDeSom.instancia.tocarMomento(momento, jogo: quemSouEuGameId);
  }

  /// Explicação da rodada em tela inteira, uma por rodada, só
  /// avançando no toque; enquanto aberta, o relógio pausa.
  void _talvezExplicacao() {
    if (!mounted || _explicacaoAberta) return;
    if (_fase != 'vez' && _fase != 'resposta') return;
    if (_explicacoesMostradas.contains(_rodada)) return;
    _explicacoesMostradas.add(_rodada);
    ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta, volumeRelativo: 0.8);
    setState(() => _explicacaoAberta = true);
    _acao('cena_aberta');
  }

  void _fecharExplicacao() {
    setState(() => _explicacaoAberta = false);
    _acao('cena_fechada');
  }

  /// Sons nas viradas (a visão chega a cada segundo pelo
  /// cronômetro; nada aqui pode repetir).
  void _reagirMudancas(QuemSouEuView old) {
    final som = ServicoDeSom.instancia;
    final faseAntiga = pvStr(old.view['fase'], 'aguardando');
    if (faseAntiga != _fase) {
      switch (_fase) {
        case 'revelacao':
          som.efeito(EfeitoSonoro.revelacao, volumeRelativo: 0.9);
        case 'fim':
          som.efeito(EfeitoSonoro.vitoria, volumeRelativo: 0.9);
        case 'resposta':
          som.efeito(EfeitoSonoro.tensao, volumeRelativo: 0.6);
      }
    }
    if (_minhaVez && !pvBool(old.view['minhaVez']) && _fase == 'vez') {
      som.efeito(EfeitoSonoro.confronto, volumeRelativo: 0.7);
    }
    // Meu último palpite: acerto ou erro, uma vez só.
    final meuHistorico = pvMapList(_jogadorPorId(_meuId)?['historico']);
    if (meuHistorico.isNotEmpty) {
      final ultimo = meuHistorico.last;
      final assinatura =
          '$_rodada-${meuHistorico.length}-${ultimo['tipo']}-'
          '${ultimo['palpite']}-${ultimo['resposta']}';
      if (assinatura != _ultimaAssinaturaSom) {
        final primeira = _ultimaAssinaturaSom.isEmpty;
        _ultimaAssinaturaSom = assinatura;
        if (!primeira && ultimo['tipo'] == 'palpite') {
          som.efeito(
            ultimo['acertou'] == true ? EfeitoSonoro.acerto : EfeitoSonoro.erro,
            volumeRelativo: 0.9,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TurmoraColors.background,
      child: PartyIdentityBackground(
        style: PartyArtStyle.quizShow,
        child: Stack(
          children: [
            Positioned.fill(
              child: switch (_fase) {
                'revelacao' => _telaRevelacao(),
                'fim' => _telaFim(),
                _ => _telaMesa(),
              },
            ),
            PartyAvisoGirar(querDeitada: _deitada),
            if (_explicacaoAberta)
              Positioned.fill(
                child: PartyExplicacao(
        artStyle: PartyArtStyle.quizShow,
                  titulo: 'Quem sou eu? · Rodada $_rodada de $_totalRodadas',
                  cor: quemSouEuCor,
                  onDone: _fecharExplicacao,
                  passos: const [
                    PartyPasso(
                      icone: Icons.face_retouching_natural_rounded,
                      titulo: 'Uma identidade na sua testa',
                      texto:
                          'Todo mundo vê quem você é, menos você. '
                          'Nos cartões da mesa estão as identidades '
                          'dos outros — a sua é o "???".',
                    ),
                    PartyPasso(
                      icone: Icons.help_rounded,
                      titulo: 'Pergunte sim ou não',
                      texto:
                          'Na sua vez, faça uma pergunta: pronta (o '
                          'app responde na hora) ou escrita por você '
                          '(a turma vota a resposta).',
                    ),
                    PartyPasso(
                      icone: Icons.lightbulb_rounded,
                      titulo: 'Palpite quando souber',
                      texto:
                          'Acertou, pontua: 200 menos 10 por pergunta '
                          'feita, e +50 para o primeiro da rodada. '
                          'Errou, perde a vez.',
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------
  // Mesa (vez, resposta, aguardando) — em pé
  // -----------------------------------------------------------------

  Widget _telaMesa() {
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20, widget.topInset, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cabecalho(),
            const SizedBox(height: 16),
            _mesaIdentidades(),
            const SizedBox(height: 20),
            switch (_fase) {
              'vez' => _painelVez(),
              'resposta' => _painelResposta(),
              _ => _painelAguardando(),
            },
            const SizedBox(height: 24),
            _historicoDaMesa(),
          ],
        ),
      ),
    );
  }

  Widget _cabecalho() {
    final tempoDaFase = pvInt(view['tempoDaFase']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(
                color: quemSouEuCor,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: TurmoraColors.ink, width: 2.5),
                boxShadow: [partySombraDura(TurmoraColors.ink, 3)],
              ),
              child: Text(
                'Rodada $_rodada de $_totalRodadas',
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const Spacer(),
            const BotaoDeSom(tamanho: 34),
          ],
        ),
        if (_fase == 'vez' && tempoDaFase > 0) ...[
          const SizedBox(height: 14),
          PartyCronometro(
            segundos: pvInt(view['segundosRestantes']),
            total: tempoDaFase,
            cor: quemSouEuCor,
          ),
          if (pvBool(view['relogioPausado']))
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Relógio pausado: alguém está lendo a explicação.',
                style: TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ],
    );
  }

  /// Cartões da mesa: avatar, nome e identidade de cada um (a minha
  /// é "???" até eu acertar).
  Widget _mesaIdentidades() {
    final vezDe = pvStr(view['vezDe']);
    return SizedBox(
      height: 148,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _jogadores.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, indice) {
          final jogador = _jogadores[indice];
          final souEu = pvStr(jogador['id']) == _meuId;
          final naVez = pvStr(jogador['id']) == vezDe && _fase == 'vez';
          final acertou = pvBool(jogador['acertou']);
          final identidade = jogador['identidade'];
          return Container(
            width: 118,
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
            decoration: BoxDecoration(
              color: souEu ? quemSouEuCor : _corCard(indice),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: naVez ? TurmoraColors.paper : TurmoraColors.ink,
                width: naVez ? 3.5 : 2.5,
              ),
              boxShadow: [partySombraDura(TurmoraColors.ink, 4)],
            ),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PlayerAvatar(
                      avatarId: pvAvatarId(jogador),
                      corId: pvCorId(jogador),
                      size: 42,
                    ),
                    if (acertou)
                      Positioned(
                        right: -5,
                        bottom: -5,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: TurmoraColors.mint,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: TurmoraColors.ink,
                              width: 1.8,
                            ),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: TurmoraColors.ink,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  souEu ? 'Você' : pvStr(jogador['nome']),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: souEu ? TurmoraColors.paper : TurmoraColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Expanded(
                  child: Center(
                    child: Text(
                      identidade is String ? identidade : '???',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: souEu ? TurmoraColors.paper : TurmoraColors.ink,
                        fontSize: identidade is String ? 14.5 : 22,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                Text(
                  acertou
                      ? 'Acertou! +${pvInt(jogador['pontosRodada'])} pts'
                      : pvBool(jogador['encerrado'])
                      ? 'Fora da rodada'
                      : '${pvInt(jogador['perguntasFeitas'])} perguntas',
                  style: TextStyle(
                    color: (souEu ? TurmoraColors.paper : TurmoraColors.ink)
                        .withValues(alpha: 0.75),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _painelAguardando() {
    return const PartyCard(
      cor: TurmoraColors.surface,
      child: Text(
        'Esperando a partida começar…',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: TurmoraColors.paper,
          fontSize: 16,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _painelVez() {
    final vezDe = pvStr(view['vezDe']);
    final jogadorDaVez = _jogadorPorId(vezDe);
    if (!_minhaVez) {
      final nome = pvStr(jogadorDaVez?['nome'], 'Alguém');
      final euAcertei = pvBool(_jogadorPorId(_meuId)?['acertou']);
      return PartyCard(
        cor: TurmoraColors.surface,
        child: Column(
          children: [
            PartyTitulo('Vez de $nome', tamanho: 23),
            const SizedBox(height: 8),
            Text(
              euAcertei
                  ? 'Você já acertou a sua! Continue respondendo as '
                        'perguntas livres da turma.'
                  : '$nome está pensando na próxima pergunta. '
                        'Acompanhe o histórico e prepare a sua dedução.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: TurmoraColors.muted,
                fontSize: 14.5,
                height: 1.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    final chanceFinal = pvBool(view['chanceFinal']);
    final restantes = pvInt(_jogadorPorId(_meuId)?['perguntasRestantes']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PartyTitulo(
          chanceFinal ? 'Última chance!' : 'Sua vez! Quem é você?',
          tamanho: 25,
        ),
        const SizedBox(height: 8),
        Text(
          chanceFinal
              ? 'Suas perguntas acabaram: palpite a sua identidade '
                    'ou passe a vez e encerre a rodada.'
              : 'Restam $restantes ${restantes == 1 ? 'pergunta' : 'perguntas'}. '
                    'Pergunte, palpite ou passe.',
          style: const TextStyle(
            color: TurmoraColors.muted,
            fontSize: 14.5,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        if (!chanceFinal) ...[
          PartyEscolha(
            opcoes: const [
              ('perguntar', 'Perguntar'),
              ('palpitar', 'Palpitar'),
            ],
            selecionada: _abaPalpite ? 'palpitar' : 'perguntar',
            cor: quemSouEuCor,
            onEscolher: (id) => setState(() => _abaPalpite = id == 'palpitar'),
          ),
          const SizedBox(height: 18),
        ],
        if (_abaPalpite || chanceFinal)
          _formularioPalpite()
        else
          _formularioPergunta(),
        const SizedBox(height: 16),
        PartyButton(
          label: 'Passar a vez',
          icone: Icons.skip_next_rounded,
          cor: TurmoraColors.surface,
          corTexto: TurmoraColors.paper,
          compacto: true,
          onPressed: () => _acao('passar'),
        ),
      ],
    );
  }

  Widget _formularioPergunta() {
    final perguntas = pvMapList(view['perguntasProntas']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Perguntas prontas', tamanho: 18),
        const SizedBox(height: 6),
        const Text(
          'O app responde na hora, pela sua identidade secreta.',
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (var i = 0; i < perguntas.length; i++)
              _chipPergunta(perguntas[i], i),
          ],
        ),
        if (pvBool(view['perguntaLivreLigada'])) ...[
          const SizedBox(height: 24),
          const PartyTitulo('Ou escreva a sua pergunta', tamanho: 18),
          const SizedBox(height: 6),
          const Text(
            'A turma vota Sim, Não ou Não sei — a maioria decide.',
            style: TextStyle(
              color: TurmoraColors.muted,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _perguntaLivre,
            maxLength: 120,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _enviarPerguntaLivre(),
            style: const TextStyle(
              color: TurmoraColors.paper,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
            decoration: _decoracaoCampo('Ex.: Eu uso chapéu?'),
          ),
          const SizedBox(height: 12),
          PartyButton(
            label: 'Perguntar para a turma',
            icone: Icons.campaign_rounded,
            cor: TurmoraColors.yellow,
            onPressed: _enviarPerguntaLivre,
          ),
        ],
      ],
    );
  }

  Widget _chipPergunta(Map<String, Object?> pergunta, int indice) {
    final jaPerguntei = pvBool(pergunta['jaPerguntei']);
    return GestureDetector(
      onTap: jaPerguntei
          ? null
          : () {
              ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
              _acao('pergunta_pronta', {'perguntaId': pvStr(pergunta['id'])});
            },
      child: Opacity(
        opacity: jaPerguntei ? 0.4 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _corCard(indice),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: TurmoraColors.ink, width: 2.5),
            boxShadow: jaPerguntei
                ? const []
                : [partySombraDura(TurmoraColors.ink, 3)],
          ),
          child: Text(
            pvStr(pergunta['texto']),
            style: TextStyle(
              color: TurmoraColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w900,
              decoration: jaPerguntei ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
      ),
    );
  }

  void _enviarPerguntaLivre() {
    final texto = _perguntaLivre.text.trim();
    if (texto.length < 3) return;
    _acao('pergunta_livre', {'texto': texto});
    _perguntaLivre.clear();
  }

  Widget _formularioPalpite() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Quem você acha que é?', tamanho: 18),
        const SizedBox(height: 12),
        TextField(
          controller: _palpite,
          maxLength: 60,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _enviarPalpite(),
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
          decoration: _decoracaoCampo('Ex.: Dragão'),
        ),
        const SizedBox(height: 12),
        PartyButton(
          label: 'Palpitar!',
          icone: Icons.lightbulb_rounded,
          cor: TurmoraColors.mint,
          onPressed: _enviarPalpite,
        ),
        const SizedBox(height: 8),
        const Text(
          'Errou, perde a vez e o palpite fica no histórico da mesa.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  void _enviarPalpite() {
    final texto = _palpite.text.trim();
    if (texto.length < 2) return;
    _acao('palpite', {'texto': texto});
    _palpite.clear();
  }

  Widget _painelResposta() {
    final pergunta = pvMap(view['perguntaAtual']);
    final autor = _jogadorPorId(pvStr(pergunta['autorId']));
    final souAutor = pvBool(pergunta['souAutor']);
    final meuVoto = pergunta['meuVoto'];
    final votaram = pvStrList(pergunta['votaram']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PartyCard(
          cor: TurmoraColors.yellow,
          child: Column(
            children: [
              Text(
                souAutor
                    ? 'Você perguntou para a turma:'
                    : '${pvStr(autor?['nome'], 'Alguém')} perguntou:',
                style: const TextStyle(
                  color: TurmoraColors.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                pvStr(pergunta['texto']),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: TurmoraColors.ink,
                  fontSize: 23,
                  height: 1.25,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (souAutor)
          const Text(
            'A turma está votando a resposta…',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: TurmoraColors.muted,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          )
        else if (meuVoto is String)
          Text(
            'Seu voto: ${_rotuloResposta(meuVoto)} — esperando a turma…',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TurmoraColors.muted,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          )
        else ...[
          const PartyTitulo('Qual é a resposta?', tamanho: 20),
          const SizedBox(height: 6),
          const Text(
            'Olhe a identidade no cartão de quem perguntou e vote. '
            'O voto trava.',
            style: TextStyle(
              color: TurmoraColors.muted,
              fontSize: 13.5,
              height: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PartyButton(
                  label: 'Sim',
                  icone: Icons.check_rounded,
                  cor: TurmoraColors.mint,
                  onPressed: () => _acao('votar_resposta', {'voto': 'sim'}),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: PartyButton(
                  label: 'Não',
                  icone: Icons.close_rounded,
                  cor: TurmoraColors.coral,
                  corTexto: TurmoraColors.paper,
                  onPressed: () => _acao('votar_resposta', {'voto': 'nao'}),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: PartyButton(
                  label: 'Não sei',
                  icone: Icons.help_rounded,
                  cor: TurmoraColors.yellow,
                  onPressed: () => _acao('votar_resposta', {'voto': 'nao_sei'}),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final jogador in _jogadores)
              if (pvStr(jogador['id']) != pvStr(pergunta['autorId']))
                PartyJogadorChip(
                  jogador: jogador,
                  tamanho: 34,
                  confirmado: votaram.contains(pvStr(jogador['id'])),
                  apagado: jogador['conectado'] == false,
                ),
          ],
        ),
      ],
    );
  }

  String _rotuloResposta(String resposta) => switch (resposta) {
    'sim' => 'Sim',
    'nao' => 'Não',
    _ => 'Não sei',
  };

  Color _corResposta(String resposta) => switch (resposta) {
    'sim' => TurmoraColors.mint,
    'nao' => TurmoraColors.coral,
    _ => TurmoraColors.yellow,
  };

  /// Histórico público da mesa, agrupado por jogador.
  Widget _historicoDaMesa() {
    final comHistorico = [
      for (final jogador in _jogadores)
        if (pvMapList(jogador['historico']).isNotEmpty) jogador,
    ];
    if (comHistorico.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartyTitulo('Histórico da mesa', tamanho: 19),
        const SizedBox(height: 14),
        for (final jogador in comHistorico) ...[
          Row(
            children: [
              PlayerAvatar(
                avatarId: pvAvatarId(jogador),
                corId: pvCorId(jogador),
                size: 28,
              ),
              const SizedBox(width: 9),
              Text(
                pvStr(jogador['id']) == _meuId
                    ? 'Você'
                    : pvStr(jogador['nome']),
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final entrada in pvMapList(jogador['historico']))
            _linhaHistorico(entrada),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _linhaHistorico(Map<String, Object?> entrada) {
    final tipo = pvStr(entrada['tipo']);
    final (texto, selo, corSelo) = switch (tipo) {
      'pronta' || 'livre' => (
        pvStr(entrada['pergunta']),
        _rotuloResposta(pvStr(entrada['resposta'], 'nao_sei')),
        _corResposta(pvStr(entrada['resposta'], 'nao_sei')),
      ),
      'palpite' => (
        'Palpitou "${pvStr(entrada['palpite'])}"',
        entrada['acertou'] == true
            ? 'Acertou! +${pvInt(entrada['pontos'])}'
            : 'Não era',
        entrada['acertou'] == true ? TurmoraColors.mint : TurmoraColors.coral,
      ),
      _ => (pvStr(entrada['texto'], 'Passou a vez.'), null, null),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: TurmoraColors.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: TurmoraColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                texto,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 13.5,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (selo != null) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: corSelo,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: TurmoraColors.ink, width: 1.8),
                ),
                child: Text(
                  selo,
                  style: const TextStyle(
                    color: TurmoraColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------
  // Revelação (deitada, cabe inteira sem rolagem)
  // -----------------------------------------------------------------

  Widget _telaRevelacao() {
    final revelacao = pvMapList(view['revelacao']);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, widget.topInset > 20 ? 10 : 8, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'REVELAÇÃO · RODADA $_rodada DE $_totalRodadas',
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
                const BotaoDeSom(tamanho: 30),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final total = revelacao.length;
                  final colunas = total <= 3
                      ? total
                      : total <= 6
                      ? 3
                      : total <= 8
                      ? 4
                      : 6;
                  final linhas = (total / colunas).ceil();
                  const espacamento = 10.0;
                  final alturaCard =
                      (constraints.maxHeight - espacamento * (linhas - 1)) /
                      linhas;
                  return GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: colunas,
                      mainAxisSpacing: espacamento,
                      crossAxisSpacing: espacamento,
                      mainAxisExtent: alturaCard,
                    ),
                    itemCount: total,
                    itemBuilder: (context, indice) =>
                        _cardRevelacao(revelacao[indice], indice),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            PartyConfirmBar(
              jogadores: _jogadores,
              confirmados: pvStrList(view['confirmados']),
              euConfirmei: pvBool(view['euConfirmei']),
              compacto: true,
              rotulo: _rodada >= _totalRodadas
                  ? 'Ver o pódio'
                  : 'Próxima rodada',
              cor: quemSouEuCor,
              onConfirmar: () => _acao('confirmar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardRevelacao(Map<String, Object?> item, int indice) {
    final jogador = _jogadorPorId(pvStr(item['jogadorId']));
    final souEu = pvStr(item['jogadorId']) == _meuId;
    final acertou = pvBool(item['acertou']);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: souEu ? quemSouEuCor : _corCard(indice),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TurmoraColors.ink, width: 2.5),
        boxShadow: [partySombraDura(TurmoraColors.ink, 3)],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (jogador != null)
                  PlayerAvatar(
                    avatarId: pvAvatarId(jogador),
                    corId: pvCorId(jogador),
                    size: 30,
                  ),
                const SizedBox(width: 8),
                Text(
                  souEu ? 'Você' : pvStr(item['nome']),
                  style: TextStyle(
                    color: souEu ? TurmoraColors.paper : TurmoraColors.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              pvStr(item['identidade'], '???'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: souEu ? TurmoraColors.paper : TurmoraColors.ink,
                fontSize: 19,
                height: 1.1,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${pvStr(item['categoriaNome'])} · '
              '${pvInt(item['perguntasFeitas'])} perguntas',
              style: TextStyle(
                color: (souEu ? TurmoraColors.paper : TurmoraColors.ink)
                    .withValues(alpha: 0.75),
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: acertou ? TurmoraColors.mint : TurmoraColors.coral,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: TurmoraColors.ink, width: 1.8),
              ),
              child: Text(
                acertou
                    ? 'Acertou! +${pvInt(item['pontosRodada'])} pts'
                    : 'Não descobriu',
                style: const TextStyle(
                  color: TurmoraColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------
  // Pódio
  // -----------------------------------------------------------------

  Widget _telaFim() {
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(22, widget.topInset, 22, 28),
        child: PartyPodio(
          placar: _placar,
          meuId: _meuId,
          isHost: widget.isHost,
          titulo: 'Fim do Quem sou eu?',
          onRevanche: () => _acao('revanche'),
          onSair: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}
