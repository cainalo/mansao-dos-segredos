/// **Jogar sozinho** no REMATE (complete a frase): partida completa contra
/// jogadores simulados, sem Wi-Fi nem turma, para testar o jogo a
/// qualquer hora.
///
/// A mecânica é a mesma da sala, um contra um: o humano recebe duas
/// frases secretas por rodada, responde uma por vez e vota confronto
/// a confronto contra os bots (nos confrontos em que é autor, só
/// acompanha a revelação). A tela de configuração é curta (modo,
/// quantidade de bots e ritmo) e a partida usa a mesma tela de
/// mural da sala ([CompleteFraseView]), alimentada pela
/// [SoloSession] local — a visão e as ações são exatamente as do
/// contrato da sala (`meusDesafios`, `confrontoAtual`, `responder`,
/// `votar`). Os
/// prompts recentes das partidas solo ficam salvos no aparelho e
/// saem do baralho da próxima, para não parecer reprise. As frases
/// criadas pela turma guardadas no aparelho também são carregadas
/// para a partida (categoria "Criada pela turma").
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/complete_frase_phrases.dart' show FrasePrompt;
import '../game/complete_frase_engine.dart';
import '../game/solo_session.dart';
import '../services/sound_service.dart';
import 'complete_frase_screen.dart';
import 'integracao_turmora.dart' show carregarPerfilLocal;
import 'player_avatar.dart';

const String _recentPromptsKey = 'turmora_solo_prompts_recentes';
const int _recentPromptsLimit = 60;

Future<List<String>> carregarPromptsRecentesSolo() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getStringList(_recentPromptsKey) ?? const [];
}

Future<void> _saveRecentPrompts(List<String> previous, Set<String> seen) async {
  final merged = <String>[...seen, ...previous];
  final deduped = <String>[];
  for (final text in merged) {
    if (!deduped.contains(text)) deduped.add(text);
    if (deduped.length >= _recentPromptsLimit) break;
  }
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(_recentPromptsKey, deduped);
}

/// Configuração rápida da partida solo.
class SoloFraseSetupScreen extends StatefulWidget {
  const SoloFraseSetupScreen({super.key});

  @override
  State<SoloFraseSetupScreen> createState() => _SoloFraseSetupScreenState();
}

class _SoloFraseSetupScreenState extends State<SoloFraseSetupScreen> {
  String _modo = FraseConfig.modoClassico;
  int _botCount = 5;
  bool _fastPace = true;
  PlayerProfile _profile = const PlayerProfile();

  @override
  void initState() {
    super.initState();
    // Já dentro do jogo: a trilha base é a da escrita até a partida
    // começar e os momentos assumirem (criação, votação...).
    ServicoDeSom.instancia.tocarMomento(MomentoSonoro.escrita);
    carregarPerfilLocal().then((profile) {
      if (mounted) setState(() => _profile = profile);
    });
  }

  Future<void> _start() async {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
    final recent = await carregarPromptsRecentesSolo();
    final frasesGuardadas = await carregarPromptsFrasesCriadas();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SoloFraseGameScreen(
          profile: _profile,
          config: SoloConfig(
            fraseConfig: FraseConfig(modo: _modo),
            botCount: _botCount,
            fastPace: _fastPace,
          ),
          recentPromptTexts: recent,
          frasesGuardadas: frasesGuardadas,
        ),
      ),
    );
    // Voltou da partida (pódio ou saiu no meio): a configuração solo
    // retoma a trilha base do jogo, sem ficar no momento do pódio.
    if (mounted) {
      ServicoDeSom.instancia.tocarMomento(MomentoSonoro.escrita);
    }
  }

  Widget _chip(
    String label,
    bool selected,
    VoidCallback onTap, {
    Color color = FraseColors.turquesa,
  }) {
    return RemateChip(
      label: label,
      selected: selected,
      color: color,
      onTap: () => setState(onTap),
    );
  }

  Color _corDoModo(String id) => switch (id) {
    FraseConfig.modoPolemica => FraseColors.rosa,
    FraseConfig.modoFamilia => FraseColors.verde,
    FraseConfig.modoRelampago => FraseColors.laranja,
    FraseConfig.modoMaratona => FraseColors.azul,
    _ => FraseColors.turquesa,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RemateBackground(
        accent: FraseColors.rosa,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: FraseColors.tinta,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'JOGAR SOZINHO',
                    style: TextStyle(
                      color: FraseColors.rosa,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.8,
                    ),
                  ),
                  const Spacer(),
                  const RemateSom(tamanho: 36),
                ],
              ),
              const SizedBox(height: 10),
              const RemateTitle('REMATE', size: 40),
              const SizedBox(height: 4),
              const Text(
                'complete a frase · você contra a turma simulada!',
                style: TextStyle(
                  color: FraseColors.rosa,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Partida completa do REMATE com jogadores '
                'simulados: você recebe duas frases secretas por '
                'rodada e enfrenta um bot em cada confronto, um '
                'contra um. Sem Wi-Fi, sem esperar ninguém — e nunca '
                'a mesma partida duas vezes.',
                style: TextStyle(
                  color: FraseColors.suave,
                  fontSize: 14.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              // O card de perfil compartilhado é claro sobre escuro:
              // no mural ele vira um papel de tinta colado na parede.
              Container(
                decoration: BoxDecoration(
                  color: FraseColors.fundo,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: FraseColors.tinta, width: 3),
                  boxShadow: const [
                    BoxShadow(color: FraseColors.rosa, offset: Offset(5, 5)),
                  ],
                ),
                child: PlayerProfileCard(
                  profile: _profile,
                  onTap: () async {
                    final profile = await showPlayerProfileSheet(
                      context,
                      initial: _profile,
                    );
                    if (profile != null && mounted) {
                      setState(() => _profile = profile);
                    }
                  },
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Modo da partida',
                style: TextStyle(
                  color: FraseColors.tinta,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final modo in FraseConfig.modos)
                    _chip(
                      modo.nome,
                      _modo == modo.id,
                      () => _modo = modo.id,
                      color: _corDoModo(modo.id),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Jogadores simulados',
                style: TextStyle(
                  color: FraseColors.tinta,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final count in const [3, 5, 7, 9])
                    _chip('$count bots', _botCount == count, () {
                      _botCount = count;
                    }),
                ],
              ),
              const SizedBox(height: 22),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Ritmo rápido para testar',
                  style: TextStyle(
                    color: FraseColors.tinta,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: const Text(
                  'Tempos menores para escrever as duas frases e votar '
                  'nos confrontos.',
                  style: TextStyle(color: FraseColors.suave),
                ),
                value: _fastPace,
                activeThumbColor: Colors.white,
                activeTrackColor: FraseColors.rosa,
                onChanged: (value) {
                  ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
                  setState(() => _fastPace = value);
                },
              ),
              const SizedBox(height: 26),
              RemateButton(
                label: 'Começar partida solo',
                icon: Icons.play_arrow_rounded,
                onPressed: _start,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Partida solo em andamento, na mesma tela de mural da sala.
class SoloFraseGameScreen extends StatefulWidget {
  const SoloFraseGameScreen({
    super.key,
    required this.profile,
    required this.config,
    this.recentPromptTexts = const [],
    this.frasesGuardadas = const [],
  });

  final PlayerProfile profile;
  final SoloConfig config;
  final List<String> recentPromptTexts;

  /// Frases criadas pela turma guardadas neste aparelho, para entrarem
  /// no sorteio da partida solo.
  final List<FrasePrompt> frasesGuardadas;

  @override
  State<SoloFraseGameScreen> createState() => _SoloFraseGameScreenState();
}

class _SoloFraseGameScreenState extends State<SoloFraseGameScreen> {
  late final SoloSession _session;
  Timer? _timer;
  bool _historySaved = false;

  @override
  void initState() {
    super.initState();
    final nome = widget.profile.nome.trim();
    _session = SoloSession(
      humanName: nome.isEmpty ? 'Você' : nome,
      humanAvatarId: widget.profile.avatarId,
      humanCorId: widget.profile.corId,
      humanEstilo: widget.profile.estilo.encode(),
      config: widget.config,
      recentPromptTexts: widget.recentPromptTexts,
      // Frases criadas pela turma guardadas neste aparelho entram no
      // sorteio. A frase que o humano criar nesta partida é guardada
      // pela própria tela de criação no envio (dedupe no store).
      frasesGuardadas: widget.frasesGuardadas,
    );
    _session.start(DateTime.now());
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final changed = _session.step(DateTime.now());
      if (!mounted) return;
      // Redesenha a cada segundo para a contagem regressiva andar,
      // e na hora quando algo muda (bot agiu, fase virou).
      setState(() {});
      if (_session.isFinished && !_historySaved) {
        _historySaved = true;
        _saveRecentPrompts(widget.recentPromptTexts, _session.seenPromptTexts);
      }
      if (!changed && _session.isFinished) {
        // Pódio parado: sem redesenho à toa.
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (!_historySaved) {
      _saveRecentPrompts(widget.recentPromptTexts, _session.seenPromptTexts);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Partida em tela inteira, sem moldura nem margem de card:
          // o respiro no topo é só para o X de sair não cobrir o
          // cronômetro.
          Positioned.fill(
            child: CompleteFraseView(
              view: _session.view(DateTime.now()),
              isHost: true,
              topInset: 56,
              onAction: (action) {
                _session.humanAction(action, DateTime.now());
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
                  color: FraseColors.tinta.withValues(alpha: 0.75),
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
