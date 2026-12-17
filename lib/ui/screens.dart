/// Fluxo do jogo num único celular, simplificado: uma decisão por tela,
/// sempre claro quem pega o aparelho, o que aconteceu e o que fazer agora.
/// Visual moderno flutuante sobre a pintura clássica escura.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/content.dart';
import '../game/engine.dart';
import '../game/models.dart';
import 'complete_frase_screen.dart';
import 'join_room_screen.dart';
import 'theme.dart';
import 'transitions.dart';
import 'simple_mode.dart';
import 'brand.dart';

enum Phase {
  home,
  howto,
  setup,
  revealPass,
  reveal,
  nightIntro,
  nightPass,
  nightTurn,
  morning,
  day,
  accuse,
  votePass,
  vote,
  voteResult,
  chasePass,
  chaseThief,
  chaseGuardPass,
  chaseGuard,
  end,
}

/// Modos de ação da noite apresentados na interface.
enum _Mode {
  mover('Mover em segredo', Icons.directions_walk),
  investigarJogador('Investigar jogador', Icons.person_search),
  investigarComodo('Investigar cômodo', Icons.search),
  vigiar('Vigiar cômodo', Icons.visibility),
  publicar('Publicar carta', Icons.newspaper),
  vasculhar('Vasculhar cômodo', Icons.travel_explore),
  seguir('Seguir suspeito', Icons.remove_red_eye),
  espiar('Espiar uma carta', Icons.auto_awesome),
  examinar('Examinar objeto', Icons.diamond),
  furtar('Furtar uma carta', Icons.back_hand),
  descansar('Descansar', Icons.bedtime);

  const _Mode(this.label, this.icon);
  final String label;
  final IconData icon;
}

class TurmoraApp extends StatelessWidget {
  const TurmoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Turmora',
      debugShowCheckedModeBanner: false,
      theme: turmoraTheme(),
      home: const GameFlow(),
    );
  }
}

class GameFlow extends StatefulWidget {
  const GameFlow({super.key});

  @override
  State<GameFlow> createState() => _GameFlowState();
}

class _GameFlowState extends State<GameFlow> {
  Phase phase = Phase.home;
  Game? game;
  bool vibration = true;

  // Cadastro
  final List<TextEditingController> nameControllers = [
    for (var i = 0; i < 6; i++) TextEditingController(),
  ];
  int maxNights = 5;
  String mapId = 'mansao';

  // Ordem de passagem do celular
  List<int> order = [];
  int turnIndex = 0;
  int get current => order[turnIndex];

  // Noite e votação
  final Map<int, NightAction> actions = {};
  final Map<int, int?> votes = {};
  VoteResult? voteResult;

  // Seleção atual da tela de decisão
  _Mode? mode;
  int? selPlayer;
  int? selRoom;
  int? selCard;
  String? selObject;

  // Dia
  Timer? timer;
  int secondsLeft = 180;
  bool timerRunning = false;
  String? dayBanner;

  // Acusação
  int accuser = 0;
  int? accuseSuspect;
  int? accuseRoom;
  String? accuseObject;
  int? accusationNight;

  // Vídeo de transição em tela cheia (abertura, noite, manhã...)
  TransitionVideo? _transitionVideo;
  String _transitionTitle = '';
  String? _transitionSubtitle;
  VoidCallback? _afterTransition;
  int _transitionSeq = 0;

  // Perseguição final
  int? chaseChoice;
  final Map<int, int> chaseGuards = {};

  Game get g => game!;

  @override
  void initState() {
    super.initState();
    _loadNames();
  }

  @override
  void dispose() {
    timer?.cancel();
    for (final c in nameControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadNames() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('jogadores') ?? [];
    if (saved.length >= 4 && mounted) {
      setState(() {
        nameControllers
          ..clear()
          ..addAll(saved.map((n) => TextEditingController(text: n)));
      });
    }
  }

  Future<void> _saveNames(List<String> names) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('jogadores', names);
  }

  void _buzz({bool heavy = false}) {
    if (!vibration) return;
    if (heavy) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  void _go(Phase p) {
    timer?.cancel();
    timerRunning = false;
    setState(() => phase = p);
  }

  /// Mostra o vídeo de transição e, ao fim (ou ao toque), segue o fluxo.
  void _showTransition(
    TransitionVideo video,
    String title,
    String? subtitle,
    VoidCallback then,
  ) {
    setState(() {
      _transitionVideo = video;
      _transitionTitle = title;
      _transitionSubtitle = subtitle;
      _afterTransition = then;
      _transitionSeq++;
    });
  }

  void _goNightIntro() {
    _showTransition(
      TransitionVideo.noite,
      'Noite ${g.night}',
      g.isLastNight
          ? 'A última noite. O ladrão tentará escapar.'
          : 'Todos dormem... menos o ladrão.',
      () => _go(Phase.nightIntro),
    );
  }

  void _resetSelection() {
    mode = null;
    selPlayer = null;
    selRoom = null;
    selCard = null;
    selObject = null;
  }

  List<int> get _activeOrder => [
    for (var i = 0; i < g.players.length; i++)
      if (!g.players[i].ghost) i,
  ];

  void _startGame() {
    final names = nameControllers
        .map((c) => c.text.trim())
        .where((n) => n.isNotEmpty)
        .toList();
    if (names.length < 4) return;
    _saveNames(names);
    game = Game(names: names, maxNights: maxNights, mapId: mapId);
    order = [for (var i = 0; i < names.length; i++) i];
    turnIndex = 0;
    actions.clear();
    votes.clear();
    chaseGuards.clear();
    dayBanner = null;
    _resetSelection();
    _buzz(heavy: true);
    _showTransition(
      TransitionVideo.abertura,
      'A Mansão dos Segredos',
      '${g.scenario}. ${g.stolenObject} desapareceu ${g.venuePhrase}.',
      () => _go(Phase.revealPass),
    );
  }

  // ---------- estrutura da tela ----------
  @override
  Widget build(BuildContext context) {
    final screen = AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(
        key: ValueKey('$phase-$turnIndex-${game?.night}'),
        child: _screen(),
      ),
    );

    final background = phase == Phase.home
        ? TurmoraBackground(child: screen)
        : MansaoBackground(cover: false, child: screen);

    return Theme(
      data: phase == Phase.home ? turmoraTheme() : mansaoTheme(),
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            background,
            if (_transitionVideo != null)
              Positioned.fill(
                child: VideoTransition(
                  key: ValueKey('transicao-$_transitionSeq'),
                  video: _transitionVideo!,
                  title: _transitionTitle,
                  subtitle: _transitionSubtitle,
                  onDone: () {
                    final then = _afterTransition;
                    setState(() {
                      _transitionVideo = null;
                      _afterTransition = null;
                    });
                    then?.call();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Tela padrão: conteúdo rolável com barra superior flutuante e,
  /// quando há decisão principal, barra de ação flutuante embaixo.
  Widget _shell({
    required List<Widget> children,
    Widget? bottom,
    bool topBar = true,
  }) {
    return Stack(
      children: [
        Positioned.fill(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              topBar ? 92 : 28,
              20,
              bottom == null ? 36 : 150,
            ),
            children: children,
          ),
        ),
        if (topBar)
          Align(
            alignment: Alignment.topCenter,
            child: FloatingTopBar(
              leading: _phasePill(),
              trailing: _topTrailing(),
            ),
          ),
        if (bottom != null)
          Align(
            alignment: Alignment.bottomCenter,
            child: FloatingActionBar(child: bottom),
          ),
      ],
    );
  }

  Widget _phasePill() {
    final (icon, label) = switch (phase) {
      Phase.home => (Icons.castle, 'A Mansão dos Segredos'),
      Phase.howto => (Icons.menu_book, 'Como jogar'),
      Phase.setup => (Icons.group, 'Nova partida'),
      Phase.revealPass ||
      Phase.reveal => (Icons.theater_comedy, 'Os convidados'),
      Phase.nightIntro || Phase.nightPass || Phase.nightTurn => (
        Icons.nightlight_round,
        'Noite ${g.night} de ${g.maxNights}',
      ),
      Phase.morning => (Icons.wb_sunny, 'Manhã do dia ${g.night}'),
      Phase.day ||
      Phase.accuse => (Icons.light_mode, 'Dia ${g.night} de ${g.maxNights}'),
      Phase.votePass ||
      Phase.vote ||
      Phase.voteResult => (Icons.how_to_vote, 'Votação'),
      Phase.chasePass ||
      Phase.chaseThief ||
      Phase.chaseGuardPass ||
      Phase.chaseGuard => (Icons.directions_run, 'Perseguição final'),
      Phase.end => (Icons.emoji_events, 'Desfecho'),
    };
    return GlassPill(icon: icon, label: label, accent: true);
  }

  Widget? _topTrailing() {
    if (phase == Phase.home) {
      return _iconPill(
        vibration ? Icons.vibration : Icons.phone_android,
        () => setState(() => vibration = !vibration),
      );
    }
    if (game != null && phase != Phase.setup && phase != Phase.howto) {
      return GlassPill(icon: Icons.map, label: g.mapName);
    }
    return null;
  }

  Widget _iconPill(IconData icon, VoidCallback onTap) {
    return Material(
      color: MansaoColors.surface.withValues(alpha: 0.66),
      shape: const CircleBorder(
        side: BorderSide(color: MansaoColors.gold, width: 0.8),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          _buzz();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 19, color: MansaoColors.goldLight),
        ),
      ),
    );
  }

  Widget _gap([double h = 16]) => SizedBox(height: h);

  Widget _screen() {
    return switch (phase) {
      Phase.home => _home(),
      Phase.howto => _howto(),
      Phase.setup => _setup(),
      Phase.revealPass => _pass(
        g.players[current].name,
        'Você vai conhecer seu personagem e seu papel secreto.',
        () => _go(Phase.reveal),
      ),
      Phase.reveal => _reveal(),
      Phase.nightIntro => _nightIntro(),
      Phase.nightPass => _pass(
        g.players[current].name,
        'Suas notícias e sua ação da noite ${g.night}. '
        'Só você deve ver a próxima tela.',
        () {
          _prepareNightTurn();
          _go(Phase.nightTurn);
        },
      ),
      Phase.nightTurn => _nightTurn(),
      Phase.morning => _morning(),
      Phase.day => _day(),
      Phase.accuse => _accuse(),
      Phase.votePass => _pass(
        g.players[current].name,
        'Leia suas notícias privadas e vote em segredo.',
        () {
          _resetSelection();
          _go(Phase.vote);
        },
      ),
      Phase.vote => _vote(),
      Phase.voteResult => _voteResultScreen(),
      Phase.chasePass => _pass(
        g.thief.name,
        'A última noite chegou. Fuja sem ser cercado.',
        () {
          _resetSelection();
          selRoom = g.thiefRoom;
          _go(Phase.chaseThief);
        },
      ),
      Phase.chaseThief => _chaseThief(),
      Phase.chaseGuardPass => _pass(
        g.players[current].name,
        'Escolha um cômodo para cercar o ladrão.',
        () {
          _resetSelection();
          _go(Phase.chaseGuard);
        },
      ),
      Phase.chaseGuard => _chaseGuard(),
      Phase.end => _end(),
    };
  }

  // ---------- telas iniciais ----------
  Widget _home() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(21, 18, 21, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: TurmoraLogo(markSize: 54, showTagline: true),
                ),
                Material(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: vibration
                        ? 'Vibração ligada'
                        : 'Vibração desligada',
                    onPressed: () => setState(() => vibration = !vibration),
                    icon: Icon(
                      vibration ? Icons.vibration : Icons.phone_android,
                      color: vibration
                          ? TurmoraColors.mint
                          : TurmoraColors.muted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 36),
            const Text(
              'A próxima rodada começa aqui.',
              style: TextStyle(
                color: TurmoraColors.paper,
                fontSize: 27,
                fontWeight: FontWeight.w900,
                height: 1.12,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Escolha um jogo, reúna a turma e deixe o resto com a Turmora.',
              style: TextStyle(
                color: TurmoraColors.muted,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            TurmoraGameCard(
              title: 'Cidade Dorme',
              description: 'Papéis secretos, ações noturnas e votação.',
              label: 'Rápido · um celular',
              icon: Icons.nightlight_round,
              accent: TurmoraColors.mint,
              onTap: () {
                _buzz();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SimpleModeScreen(),
                  ),
                );
              },
            ),
            TurmoraGameCard(
              title: 'A Mansão dos Segredos',
              description: 'Investigue pistas, descubra o ladrão e escape.',
              label: 'Mistério · investigação',
              icon: Icons.search,
              accent: TurmoraColors.yellow,
              onTap: () {
                _buzz();
                _go(Phase.setup);
              },
            ),
            TurmoraGameCard(
              title: 'Última palavra da frase',
              description: 'Complete a frase, conquiste votos e vença o pódio.',
              label: 'Festa · multiplayer',
              icon: Icons.format_quote,
              accent: TurmoraColors.coral,
              onTap: () {
                _buzz();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CompleteFraseSetupScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 7),
            Center(
              child: TurmoraPillButton(
                label: 'Entrar numa sala',
                icon: Icons.qr_code_scanner,
                onTap: () {
                  _buzz();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const JoinRoomScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 27),
            const Center(
              child: Text(
                'Uma plataforma. Vários jeitos de jogar junto.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 12,
                  letterSpacing: 0.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _howto() {
    Widget card(IconData icon, String title, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionLabel(title, icon: icon),
            _gap(8),
            BodyText(text, size: 15, align: TextAlign.left),
          ],
        ),
      ),
    );
    return _shell(
      bottom: PrimaryButton(
        label: 'Entendi, vamos jogar',
        icon: Icons.nightlight_round,
        onPressed: () => _go(Phase.setup),
      ),
      children: [
        const TitleText('Como jogar', size: 30),
        _gap(8),
        const BodyText(
          'O celular passa de mão em mão e guia tudo. '
          'Cada vez que pegá-lo, você lê algo novo: anote no caderno.',
          muted: true,
          size: 15,
        ),
        _gap(20),
        card(
          Icons.diamond,
          'O crime',
          'Um objeto valioso sumiu. Suas cartas mostram quem, onde e o quê '
              'NÃO fazem parte do crime. O trio que sobrar é a verdade.',
        ),
        card(
          Icons.nightlight_round,
          'À noite',
          'Cada um age em segredo conforme seu papel: o detetive investiga, '
              'o mordomo vigia, a testemunha recebe pistas e o ladrão se '
              'move escondido pelo mapa.',
        ),
        card(
          Icons.wb_sunny,
          'De manhã',
          'O jogo conta o que aconteceu e revela uma pista pública. '
              'Suas notícias privadas esperam na sua vez de pegar o celular.',
        ),
        card(
          Icons.light_mode,
          'De dia',
          'Discutam livremente, façam uma acusação formal — quem, onde e '
              'qual objeto — e votem para expulsar um suspeito.',
        ),
        card(
          Icons.emoji_events,
          'Como vencer',
          'Investigadores vencem com a acusação perfeita, expulsando o '
              'ladrão na votação, encurralando-o no mapa ou cercado-o na '
              'perseguição final. O ladrão vence escapando na última noite.',
        ),
        const BodyText(
          'Cada partida é sorteada do zero: cenário, objeto, personagens, '
          'papéis e cartas. Nunca é a mesma história duas vezes.',
          muted: true,
          size: 14,
        ),
      ],
    );
  }

  Widget _setup() {
    final filled = nameControllers
        .where((c) => c.text.trim().isNotEmpty)
        .length;
    final roles = filled >= 4 ? Game.rolesFor(filled) : const <Role>[];
    return _shell(
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: filled >= 4
                ? 'Começar a noite'
                : 'Faltam ${4 - filled} jogador(es)',
            icon: Icons.nightlight_round,
            onPressed: filled >= 4 ? _startGame : null,
          ),
          _gap(10),
          GhostButton(label: 'Voltar', onPressed: () => _go(Phase.home)),
        ],
      ),
      children: [
        const TitleText('Os convidados', size: 30),
        _gap(8),
        const BodyText(
          'De 4 a 12 jogadores. Escrevam os nomes reais.',
          muted: true,
          size: 15,
        ),
        _gap(20),
        for (var i = 0; i < nameControllers.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: nameControllers[i],
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(
                      fontFamily: 'serif',
                      color: MansaoColors.ivory,
                    ),
                    decoration: InputDecoration(hintText: 'Jogador ${i + 1}'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (nameControllers.length > 4)
                  IconButton(
                    icon: const Icon(
                      Icons.remove_circle_outline,
                      color: MansaoColors.muted,
                    ),
                    onPressed: () =>
                        setState(() => nameControllers.removeAt(i).dispose()),
                  ),
              ],
            ),
          ),
        if (nameControllers.length < 12)
          GhostButton(
            label: 'Adicionar jogador',
            icon: Icons.person_add,
            onPressed: () =>
                setState(() => nameControllers.add(TextEditingController())),
          ),
        _gap(24),
        const SectionLabel('Onde acontece o crime?', icon: Icons.map),
        _gap(12),
        for (final map in scenarioMaps)
          OptionTile(
            title: map.name,
            subtitle: 'O roubo acontece ${map.venuePhrase}',
            icon: switch (map.id) {
              'trem-noturno' => Icons.train,
              'navio' => Icons.directions_boat,
              'teatro' => Icons.theater_comedy,
              'museu' => Icons.museum,
              _ => Icons.castle,
            },
            selected: mapId == map.id,
            onTap: () {
              _buzz();
              setState(() => mapId = map.id);
            },
          ),
        _gap(14),
        const SectionLabel('Duração da investigação', icon: Icons.schedule),
        _gap(12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, nights) in [
              ('Curta · 3 noites', 3),
              ('Normal · 5 noites', 5),
              ('Longa · 7 noites', 7),
            ])
              ChoicePill(
                label: label,
                selected: maxNights == nights,
                onTap: () {
                  _buzz();
                  setState(() => maxNights = nights);
                },
              ),
          ],
        ),
        if (roles.isNotEmpty) ...[
          _gap(24),
          SectionLabel(
            'Papéis com $filled jogadores',
            icon: Icons.theater_comedy,
          ),
          _gap(12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final role in roles) GlassPill(label: role.label)],
          ),
          _gap(8),
          const BodyText(
            'Os papéis são sorteados em segredo. Grupos maiores ganham '
            'papéis especiais.',
            muted: true,
            size: 13.5,
          ),
        ],
      ],
    );
  }

  // ---------- passagem do celular e revelação ----------
  Widget _pass(String name, String instruction, VoidCallback onConfirm) {
    // A vela tremulando em loop é o fundo da troca de celular: imersivo,
    // sem atrasar a passagem e sem mostrar nenhuma informação secreta.
    return AmbientVideoBackground(
      video: TransitionVideo.passeCelular,
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: FloatingTopBar(
              leading: _phasePill(),
              trailing: _topTrailing(),
            ),
          ),
          Positioned.fill(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 110, 20, 150),
              children: [
                _gap(40),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: MansaoColors.surface.withValues(alpha: 0.66),
                      border: Border.all(
                        color: MansaoColors.gold.withValues(alpha: 0.5),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.nightlight_round,
                      color: MansaoColors.goldLight,
                      size: 42,
                    ),
                  ),
                ),
                _gap(26),
                const BodyText('Passe o celular para', muted: true, size: 16),
                _gap(8),
                TitleText(name, size: 36),
                _gap(16),
                GlassCard(child: BodyText(instruction, muted: true, size: 15)),
                if (order.length > 1) ...[
                  _gap(18),
                  Center(
                    child: GlassPill(
                      icon: Icons.group,
                      label: '${turnIndex + 1} de ${order.length}',
                    ),
                  ),
                ],
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: FloatingActionBar(
              child: PrimaryButton(
                label: 'Sou $name — mostrar',
                icon: Icons.visibility,
                onPressed: () {
                  _buzz();
                  onConfirm();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Descrição curta e atual de cada papel (as regras simplificadas).
  String _roleHint(Role role) => switch (role) {
    Role.ladrao =>
      'Você roubou o objeto. Mova-se em segredo pelo mapa e sobreviva '
          'até a última noite — ou escape na perseguição final.',
    Role.cumplice =>
      'Você ajuda o ladrão sem saber quem ele é. Aja como um convidado '
          'comum e desvie as suspeitas.',
    Role.detetive =>
      'A cada noite, investigue um jogador ou um cômodo e descubra '
          'onde o ladrão anda.',
    Role.guardiao =>
      'Vasculhe cômodos e siga suspeitos para proteger a investigação.',
    Role.mordomo =>
      'Você conhece o local como ninguém. A cada noite, vigie um '
          'cômodo e saiba quem esteve lá.',
    Role.testemunha =>
      'Você viu algo na noite do roubo. A cada noite recebe uma pista '
          'verdadeira: decida com quem compartilhar.',
    Role.jornalista =>
      'A cada noite, publique uma carta no jornal da manhã para todos '
          'verem — ou investigue por conta própria.',
    Role.vidente =>
      'Uma vez por partida, veja em segredo uma carta da mão de alguém.',
    Role.herdeiro =>
      'Uma vez por partida, examine um objeto e descubra se ele é o '
          'objeto roubado.',
    Role.colecionador =>
      'Você ajuda o ladrão sem saber quem ele é. Uma vez por partida, '
          'furte uma carta da mão de alguém.',
    Role.convidado =>
      'Vasculhe cômodos e siga suspeitos. Suas cartas e anotações '
          'valem ouro.',
  };

  IconData _cardIcon(CardType type) => switch (type) {
    CardType.personagem => Icons.person,
    CardType.comodo => Icons.door_front_door,
    CardType.objeto => Icons.diamond,
  };

  Widget _clueChips(List<ClueCard> cards) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in cards)
          GlassPill(icon: _cardIcon(c.type), label: c.label),
      ],
    );
  }

  Widget _reveal() {
    final p = g.players[current];
    return _shell(
      bottom: PrimaryButton(
        label: 'Entendi, esconder',
        icon: Icons.visibility_off,
        onPressed: () {
          _buzz();
          if (turnIndex + 1 < order.length) {
            turnIndex++;
            _go(Phase.revealPass);
          } else {
            _goNightIntro();
          }
        },
      ),
      children: [
        Portrait(female: p.female, height: 250),
        _gap(18),
        TitleText(p.character, size: 27),
        _gap(6),
        BodyText('${p.name} · ${p.profession}', muted: true, size: 15),
        _gap(18),
        GlassCard(
          tint: MansaoColors.deepRed,
          borderAlpha: 0.55,
          child: Column(
            children: [
              GlassPill(
                icon: Icons.theater_comedy,
                label: 'Seu papel secreto: ${p.role.label}',
                accent: true,
              ),
              _gap(12),
              BodyText(_roleHint(p.role), size: 15.5),
            ],
          ),
        ),
        _gap(12),
        GlassCard(
          child: Column(
            children: [
              BodyText('Segredinho: você ${p.secret}.', size: 14.5),
              _gap(6),
              BodyText(
                'Motivo possível: você ${p.motive}.',
                size: 14.5,
                muted: true,
              ),
            ],
          ),
        ),
        _gap(20),
        const SectionLabel('Suas cartas — fora do crime', icon: Icons.style),
        _gap(6),
        const BodyText(
          'Quem, onde e o quê estiver nas suas cartas NÃO é a verdade.',
          muted: true,
          size: 13.5,
        ),
        _gap(12),
        _clueChips(p.cards),
        _gap(18),
        const Center(
          child: GlassPill(
            icon: Icons.edit_note,
            label: 'Anote tudo no seu caderno físico!',
          ),
        ),
      ],
    );
  }

  Widget _nightIntro() {
    return _shell(
      bottom: PrimaryButton(
        label: 'Todos de olhos fechados. Começar',
        icon: Icons.nightlight_round,
        onPressed: () {
          actions.clear();
          order = _activeOrder;
          turnIndex = 0;
          _buzz(heavy: true);
          _go(Phase.nightPass);
        },
      ),
      children: [
        _gap(10),
        TitleText('Noite ${g.night}', size: 36),
        _gap(12),
        BodyText(
          g.night == 1
              ? '${g.scenario}. ${g.stolenObject} desapareceu '
                    '${g.venuePhrase}. Todos dormem... menos o ladrão.'
              : g.isLastNight
              ? 'A última noite. Se o ladrão sobreviver ao dia, '
                    'ele tentará escapar na perseguição final.'
              : 'A noite cai de novo ${g.venuePhrase}. O ladrão fica '
                    'mais ousado — e deixa mais rastros.',
          muted: true,
          size: 15.5,
        ),
        _gap(22),
        SectionLabel('Mapa: ${g.mapName}', icon: Icons.map),
        _gap(12),
        _mapCard(highlight: null),
        _gap(14),
        const BodyText(
          'O celular vai passar por cada jogador. '
          'Só quem estiver com ele pode olhar a tela.',
          muted: true,
          size: 14,
        ),
      ],
    );
  }

  // ---------- mapa ----------
  /// Mapa do cenário ativo. [highlight] nulo = todos os cômodos tocáveis;
  /// conjunto vazio = só leitura.
  Widget _mapCard({
    required Set<int>? highlight,
    int? selected,
    int? thiefAt,
    void Function(int)? onTap,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: AspectRatio(
        aspectRatio: 0.95,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            Offset pos(int i) =>
                Offset(g.mapRooms[i].x * w, g.mapRooms[i].y * h);
            return Stack(
              children: [
                CustomPaint(size: Size(w, h), painter: _MapPainter(g, pos)),
                for (var i = 0; i < g.mapRooms.length; i++)
                  Positioned(
                    left: pos(i).dx - 54,
                    top: pos(i).dy - 18,
                    width: 108,
                    child: _roomPill(
                      i,
                      tappable:
                          onTap != null &&
                          (highlight == null || highlight.contains(i)),
                      highlighted: highlight == null || highlight.contains(i),
                      selected: selected == i,
                      thiefHere: thiefAt == i,
                      onTap: onTap == null ? null : () => onTap(i),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _roomPill(
    int i, {
    required bool tappable,
    required bool highlighted,
    required bool selected,
    required bool thiefHere,
    VoidCallback? onTap,
  }) {
    final borderRadius = BorderRadius.circular(16);
    return Opacity(
      opacity: highlighted ? 1 : 0.45,
      child: Material(
        color:
            (selected
                    ? MansaoColors.deepRed
                    : highlighted
                    ? MansaoColors.surfaceLight
                    : MansaoColors.surface)
                .withValues(alpha: selected ? 0.92 : 0.85),
        borderRadius: borderRadius,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: tappable ? onTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 5),
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(
                color: MansaoColors.gold.withValues(
                  alpha: selected
                      ? 1
                      : highlighted
                      ? 0.75
                      : 0.35,
                ),
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Text(
              '${thiefHere ? '◆ ' : ''}${g.mapRooms[i].name}',
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 11,
                height: 1.15,
                color: selected
                    ? MansaoColors.ivory
                    : MansaoColors.ivory.withValues(alpha: 0.92),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- noite ----------
  List<_Mode> _modesFor(Player p) => switch (p.role) {
    Role.ladrao => const [_Mode.mover],
    Role.detetive => const [
      _Mode.investigarJogador,
      _Mode.investigarComodo,
      _Mode.descansar,
    ],
    Role.mordomo => const [_Mode.vigiar, _Mode.descansar],
    Role.jornalista => [
      if (p.cards.any((c) => !g.publishedCards.contains(c.label)))
        _Mode.publicar,
      _Mode.vasculhar,
      _Mode.seguir,
      _Mode.descansar,
    ],
    Role.vidente => [if (!p.usedVision) _Mode.espiar, _Mode.descansar],
    Role.herdeiro => [if (!p.usedHeirloom) _Mode.examinar, _Mode.descansar],
    Role.colecionador => [if (!p.usedCollection) _Mode.furtar, _Mode.descansar],
    Role.cumplice ||
    Role.testemunha ||
    Role.guardiao ||
    Role.convidado => const [_Mode.vasculhar, _Mode.seguir, _Mode.descansar],
  };

  void _prepareNightTurn() {
    _resetSelection();
    final p = g.players[current];
    mode = _modesFor(p).first;
    if (p.role == Role.ladrao) selRoom = g.thiefRoom;
  }

  String _modeHint(_Mode m, Player p) => switch (m) {
    _Mode.mover =>
      'Você está em ${g.mapRooms[g.thiefRoom].name}. '
          'Pode se mover até ${g.thiefMoveAllowance} cômodo(s).',
    _Mode.investigarJogador =>
      'Descubra se a pessoa é suspeita ou parece inocente.',
    _Mode.investigarComodo =>
      'Descubra se há rastros recentes do ladrão no cômodo.',
    _Mode.vigiar => 'Você saberá quem esteve no cômodo esta noite.',
    _Mode.publicar =>
      'A carta sai no jornal da manhã: todos saberão que ela está '
          'fora do crime.',
    _Mode.vasculhar =>
      'Se o ladrão estiver lá, você verá a sombra dele fugindo.',
    _Mode.seguir => 'Descubra em qual cômodo a pessoa esteve.',
    _Mode.espiar => 'Uma vez por partida: veja uma carta da mão de alguém.',
    _Mode.examinar => 'Uma vez por partida: descubra se o objeto é o roubado.',
    _Mode.furtar => 'Uma vez por partida: roube uma carta da mão de alguém.',
    _Mode.descansar => 'Sem informação nova, sem risco.',
  };

  NightAction? _nightAction() {
    return switch (mode) {
      _Mode.mover =>
        selRoom == null
            ? null
            : NightAction(ActionType.mover, targetRoom: selRoom),
      _Mode.investigarJogador =>
        selPlayer == null
            ? null
            : NightAction(
                ActionType.investigarJogador,
                targetPlayer: selPlayer,
              ),
      _Mode.investigarComodo =>
        selRoom == null
            ? null
            : NightAction(ActionType.investigarComodo, targetRoom: selRoom),
      _Mode.vigiar =>
        selRoom == null
            ? null
            : NightAction(ActionType.vigiarComodo, targetRoom: selRoom),
      _Mode.publicar =>
        selCard == null
            ? null
            : NightAction(ActionType.publicar, targetRoom: selCard),
      _Mode.vasculhar =>
        selRoom == null
            ? null
            : NightAction(ActionType.vasculhar, targetRoom: selRoom),
      _Mode.seguir =>
        selPlayer == null
            ? null
            : NightAction(ActionType.seguir, targetPlayer: selPlayer),
      _Mode.espiar =>
        selPlayer == null
            ? null
            : NightAction(ActionType.espiarCarta, targetPlayer: selPlayer),
      _Mode.examinar =>
        selObject == null
            ? null
            : NightAction(ActionType.examinarObjeto, targetObject: selObject),
      _Mode.furtar =>
        selPlayer == null
            ? null
            : NightAction(ActionType.furtarCarta, targetPlayer: selPlayer),
      _Mode.descansar => const NightAction(ActionType.descansar),
      null => null,
    };
  }

  Widget _playerPicker({required bool Function(int) include}) {
    return Column(
      children: [
        for (var i = 0; i < g.players.length; i++)
          if (include(i))
            OptionTile(
              title: g.players[i].name,
              subtitle: g.players[i].character,
              icon: Icons.person,
              selected: selPlayer == i,
              onTap: () {
                _buzz();
                setState(() => selPlayer = i);
              },
            ),
      ],
    );
  }

  Widget _nightPicker(Player p) {
    return switch (mode) {
      _Mode.mover => _mapCard(
        highlight: g.reachable(g.thiefRoom, g.thiefMoveAllowance),
        selected: selRoom,
        thiefAt: g.thiefRoom,
        onTap: (r) {
          _buzz();
          setState(() => selRoom = r);
        },
      ),
      _Mode.investigarComodo || _Mode.vigiar || _Mode.vasculhar => _mapCard(
        highlight: null,
        selected: selRoom,
        onTap: (r) {
          _buzz();
          setState(() => selRoom = r);
        },
      ),
      _Mode.investigarJogador || _Mode.seguir || _Mode.espiar || _Mode.furtar =>
        _playerPicker(include: (i) => i != current && !g.players[i].ghost),
      _Mode.publicar => Column(
        children: [
          for (var i = 0; i < p.cards.length; i++)
            if (!g.publishedCards.contains(p.cards[i].label))
              OptionTile(
                title: p.cards[i].label,
                subtitle: p.cards[i].typeLabel,
                icon: _cardIcon(p.cards[i].type),
                selected: selCard == i,
                onTap: () {
                  _buzz();
                  setState(() => selCard = i);
                },
              ),
        ],
      ),
      _Mode.examinar => Column(
        children: [
          for (final object in g.objectsInGame)
            if (!g.publishedCards.contains(object))
              OptionTile(
                title: object,
                icon: Icons.diamond,
                selected: selObject == object,
                onTap: () {
                  _buzz();
                  setState(() => selObject = object);
                },
              ),
        ],
      ),
      _Mode.descansar || null => const GlassCard(
        child: BodyText(
          'Você dorme em segurança e acorda sem novidades.',
          size: 15,
          muted: true,
        ),
      ),
    };
  }

  Widget _inboxCard(Player p) {
    return GlassCard(
      tint: MansaoColors.deepRed,
      borderAlpha: 0.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Suas notícias secretas', icon: Icons.mail),
          _gap(10),
          for (final m in p.inbox) ...[
            BodyText('• $m', size: 15, align: TextAlign.left),
            _gap(6),
          ],
          const BodyText(
            'Anote no caderno antes de passar o celular.',
            size: 13,
            muted: true,
            align: TextAlign.left,
          ),
        ],
      ),
    );
  }

  Widget _nightTurn() {
    final p = g.players[current];
    final modes = _modesFor(p);
    final action = _nightAction();
    return _shell(
      bottom: PrimaryButton(
        label: turnIndex + 1 < order.length
            ? 'Confirmar e passar o celular'
            : 'Confirmar — amanhecer',
        icon: Icons.check,
        onPressed: action == null
            ? null
            : () {
                actions[current] = action;
                p.inbox.clear();
                _buzz();
                if (turnIndex + 1 < order.length) {
                  turnIndex++;
                  _go(Phase.nightPass);
                } else {
                  g.resolveNight(actions);
                  _buzz(heavy: true);
                  _showTransition(
                    TransitionVideo.manha,
                    'Manhã do dia ${g.night}',
                    'O que a noite escondeu, a manhã revela.',
                    () => _go(Phase.morning),
                  );
                }
              },
      ),
      children: [
        TitleText(p.name, size: 29),
        _gap(8),
        Center(
          child: GlassPill(
            icon: Icons.theater_comedy,
            label: '${p.character} · ${p.role.label}',
          ),
        ),
        if (p.inbox.isNotEmpty) ...[_gap(18), _inboxCard(p)],
        _gap(22),
        const SectionLabel(
          'Sua ação desta noite',
          icon: Icons.nightlight_round,
        ),
        if (modes.length > 1) ...[
          _gap(12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in modes)
                ChoicePill(
                  label: m.label,
                  icon: m.icon,
                  selected: mode == m,
                  onTap: () {
                    _buzz();
                    setState(() {
                      mode = m;
                      selPlayer = null;
                      selRoom = null;
                      selCard = null;
                      selObject = null;
                    });
                  },
                ),
            ],
          ),
        ],
        _gap(12),
        BodyText(_modeHint(mode ?? modes.first, p), muted: true, size: 14.5),
        _gap(14),
        _nightPicker(p),
        _gap(16),
        const SectionLabel('Suas cartas', icon: Icons.style),
        _gap(10),
        _clueChips(p.cards),
      ],
    );
  }

  // ---------- manhã e dia ----------
  Widget _morning() {
    return _shell(
      bottom: PrimaryButton(
        label: g.over ? 'Ver o desfecho' : 'Começar o dia',
        icon: g.over ? Icons.emoji_events : Icons.light_mode,
        onPressed: () {
          if (g.over) {
            _go(Phase.end);
          } else {
            secondsLeft = 180;
            dayBanner = null;
            _go(Phase.day);
          }
        },
      ),
      children: [
        _gap(8),
        TitleText('Manhã do dia ${g.night}', size: 32),
        _gap(20),
        if (g.morningNews.isEmpty)
          const GlassCard(
            child: BodyText(
              'Uma noite estranhamente silenciosa...',
              size: 15.5,
            ),
          )
        else
          for (final n in g.morningNews)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GlassCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.campaign,
                      size: 20,
                      color: MansaoColors.goldLight,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BodyText(n, size: 15.5, align: TextAlign.left),
                    ),
                  ],
                ),
              ),
            ),
        if (g.eventTitle.isNotEmpty) ...[
          _gap(6),
          GlassCard(
            tint: MansaoColors.deepRed,
            borderAlpha: 0.55,
            child: Column(
              children: [
                SectionLabel(g.eventTitle, icon: Icons.auto_awesome),
                _gap(8),
                BodyText(g.eventText, size: 15, align: TextAlign.left),
              ],
            ),
          ),
        ],
        _gap(16),
        const BodyText(
          'Conversem sobre o que descobriram. '
          'As notícias privadas de cada um chegam na votação.',
          muted: true,
          size: 14,
        ),
      ],
    );
  }

  void _toggleTimer() {
    if (timerRunning) {
      timer?.cancel();
      setState(() => timerRunning = false);
    } else {
      setState(() => timerRunning = true);
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || phase != Phase.day) {
          t.cancel();
          return;
        }
        setState(() {
          if (secondsLeft > 0) {
            secondsLeft--;
            if (secondsLeft == 10) _buzz(heavy: true);
          } else {
            t.cancel();
            timerRunning = false;
            _buzz(heavy: true);
          }
        });
      });
    }
  }

  Widget _day() {
    final mm = (secondsLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (secondsLeft % 60).toString().padLeft(2, '0');
    return _shell(
      bottom: PrimaryButton(
        label: 'Encerrar o dia e votar',
        icon: Icons.how_to_vote,
        onPressed: () {
          votes.clear();
          order = _activeOrder;
          turnIndex = 0;
          _buzz(heavy: true);
          _showTransition(
            TransitionVideo.tensao,
            'A votação',
            'Quem é o ladrão? Decidam em segredo.',
            () => _go(Phase.votePass),
          );
        },
      ),
      children: [
        TitleText('Dia ${g.night} de ${g.maxNights}', size: 30),
        _gap(8),
        BodyText(
          g.isLastNight
              ? 'Último dia! Ao anoitecer, o ladrão tentará escapar.'
              : 'Discutam, acusem se tiverem certeza e depois votem.',
          muted: true,
          size: 15,
        ),
        if (dayBanner != null) ...[
          _gap(16),
          GlassCard(
            tint: MansaoColors.deepRed,
            borderAlpha: 0.55,
            child: BodyText(dayBanner!, size: 15),
          ),
        ],
        _gap(20),
        GlassCard(
          child: Column(
            children: [
              Text(
                '$mm:$ss',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 46,
                  color: secondsLeft <= 10
                      ? MansaoColors.crimson
                      : MansaoColors.goldLight,
                ),
              ),
              _gap(10),
              GhostButton(
                label: timerRunning ? 'Pausar discussão' : 'Iniciar discussão',
                icon: timerRunning ? Icons.pause : Icons.play_arrow,
                onPressed: _toggleTimer,
              ),
            ],
          ),
        ),
        _gap(16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('Convidados', icon: Icons.group),
              _gap(12),
              for (final p in g.players)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(
                        p.ghost ? Icons.person_off : Icons.person,
                        size: 18,
                        color: p.ghost
                            ? MansaoColors.muted
                            : MansaoColors.goldLight,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: BodyText(
                          p.display,
                          size: 15,
                          muted: p.ghost,
                          align: TextAlign.left,
                        ),
                      ),
                      if (p.ghost) const GlassPill(label: 'expulso'),
                    ],
                  ),
                ),
              if (g.publishedCards.isNotEmpty) ...[
                _gap(8),
                const SectionLabel(
                  'Cartas reveladas — fora do crime',
                  icon: Icons.style,
                ),
                _gap(10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final label in g.publishedCards)
                      GlassPill(label: label),
                  ],
                ),
              ],
            ],
          ),
        ),
        _gap(18),
        if (accusationNight != g.night)
          OptionTile(
            title: 'Acusação formal',
            subtitle:
                'Quem roubou, onde e qual objeto. Acertar os três vence '
                'na hora. Uma por dia.',
            icon: Icons.gavel,
            onTap: () {
              _buzz();
              accuser = _activeOrder.first;
              accuseSuspect = null;
              accuseRoom = null;
              accuseObject = null;
              _go(Phase.accuse);
            },
          )
        else
          const GlassCard(
            child: BodyText(
              'A acusação de hoje já foi feita. '
              'Resta discutir e votar.',
              size: 14.5,
              muted: true,
            ),
          ),
      ],
    );
  }

  Widget _accuse() {
    final ready =
        accuseSuspect != null && accuseRoom != null && accuseObject != null;
    Widget picker(
      String title,
      IconData icon,
      List<String> labels,
      int selected,
      void Function(int) onPick,
    ) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(title, icon: icon),
          _gap(10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < labels.length; i++)
                ChoicePill(
                  label: labels[i],
                  selected: selected == i,
                  onTap: () {
                    _buzz();
                    setState(() => onPick(i));
                  },
                ),
            ],
          ),
          _gap(20),
        ],
      );
    }

    return _shell(
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: 'Fazer a acusação',
            icon: Icons.gavel,
            onPressed: ready
                ? () {
                    final result = g.accuse(
                      accuser,
                      accuseSuspect!,
                      accuseRoom!,
                      accuseObject!,
                    );
                    accusationNight = g.night;
                    _buzz(heavy: true);
                    if (g.over || result.correct) {
                      _go(Phase.end);
                    } else {
                      dayBanner =
                          'Acusação incorreta de ${g.players[accuser].name}. '
                          'A investigação continua.';
                      _go(Phase.day);
                    }
                  }
                : null,
          ),
          _gap(10),
          GhostButton(label: 'Voltar', onPressed: () => _go(Phase.day)),
        ],
      ),
      children: [
        const TitleText('Acusação formal', size: 30),
        _gap(10),
        const BodyText(
          'Acertar quem, onde e qual objeto vence na hora.',
          muted: true,
          size: 15,
        ),
        _gap(24),
        picker(
          'Quem acusa?',
          Icons.person,
          [for (final p in g.players) p.name],
          accuser,
          (i) => accuser = i,
        ),
        picker(
          'Quem roubou?',
          Icons.theater_comedy,
          [for (final p in g.players) p.character],
          accuseSuspect ?? -1,
          (i) => accuseSuspect = i,
        ),
        picker(
          'Em qual cômodo?',
          Icons.door_front_door,
          [for (final r in g.mapRooms) r.name],
          accuseRoom ?? -1,
          (i) => accuseRoom = i,
        ),
        picker(
          'Qual objeto?',
          Icons.diamond,
          g.objectsInGame,
          accuseObject == null ? -1 : g.objectsInGame.indexOf(accuseObject!),
          (i) => accuseObject = g.objectsInGame[i],
        ),
      ],
    );
  }

  // ---------- votação ----------
  Widget _vote() {
    final p = g.players[current];
    return _shell(
      bottom: PrimaryButton(
        label: turnIndex + 1 < order.length
            ? 'Confirmar voto e passar'
            : 'Confirmar voto — resultado',
        icon: Icons.how_to_vote,
        onPressed: () {
          votes[current] = selPlayer;
          p.inbox.clear();
          _buzz();
          if (turnIndex + 1 < order.length) {
            turnIndex++;
            _go(Phase.votePass);
          } else {
            voteResult = g.vote(votes);
            _buzz(heavy: true);
            _go(Phase.voteResult);
          }
        },
      ),
      children: [
        TitleText(p.name, size: 29),
        _gap(8),
        Center(
          child: GlassPill(
            icon: Icons.theater_comedy,
            label: '${p.character} · ${p.role.label}',
          ),
        ),
        if (p.inbox.isNotEmpty) ...[_gap(18), _inboxCard(p)],
        _gap(22),
        const SectionLabel(
          'Em quem você vota para expulsar?',
          icon: Icons.how_to_vote,
        ),
        _gap(14),
        _playerPicker(include: (i) => i != current && !g.players[i].ghost),
        OptionTile(
          title: 'Abster-me',
          subtitle: 'Não votar em ninguém hoje',
          icon: Icons.remove_circle_outline,
          selected: selPlayer == null,
          onTap: () {
            _buzz();
            setState(() => selPlayer = null);
          },
        ),
        _gap(10),
        const SectionLabel('Suas cartas', icon: Icons.style),
        _gap(10),
        _clueChips(p.cards),
      ],
    );
  }

  Widget _voteResultScreen() {
    final r = voteResult!;
    final String text;
    if (g.over) {
      text = g.endReason;
    } else if (r.tie || r.expelled == null) {
      text =
          'Empate! Ninguém é expulso hoje. '
          'O ladrão sorri nas sombras...';
    } else {
      final p = g.players[r.expelled!];
      text = p.role == Role.cumplice
          ? '${p.character} foi expulso — era o CÚMPLICE! '
                'O ladrão está sozinho agora.'
          : '${p.character} foi expulso, mas era inocente. '
                'O ladrão continua entre vocês.';
    }
    final tally = r.counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return _shell(
      bottom: PrimaryButton(
        label: g.over
            ? 'Ver o desfecho'
            : g.isLastNight
            ? 'A perseguição final'
            : 'Cai a noite ${g.night + 1}',
        icon: g.over
            ? Icons.emoji_events
            : g.isLastNight
            ? Icons.directions_run
            : Icons.nightlight_round,
        onPressed: () {
          if (g.over) {
            _go(Phase.end);
          } else if (g.isLastNight) {
            order = [
              for (final i in _activeOrder)
                if (i != g.truthThief) i,
            ];
            chaseGuards.clear();
            _buzz(heavy: true);
            _showTransition(
              TransitionVideo.perseguicao,
              'A perseguição final',
              'Cerquem o ladrão antes que ele escape!',
              () => _go(Phase.chasePass),
            );
          } else {
            g.night++;
            _goNightIntro();
          }
        },
      ),
      children: [
        _gap(16),
        const TitleText('Resultado da votação', size: 29),
        _gap(20),
        GlassCard(
          tint: MansaoColors.deepRed,
          borderAlpha: 0.55,
          child: BodyText(text, size: 16.5),
        ),
        if (tally.isNotEmpty) ...[
          _gap(16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('Votos', icon: Icons.how_to_vote),
                _gap(12),
                for (final e in tally)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: BodyText(
                            g.players[e.key].display,
                            size: 15,
                            align: TextAlign.left,
                          ),
                        ),
                        GlassPill(
                          label: '${e.value} voto${e.value == 1 ? '' : 's'}',
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ---------- perseguição final ----------
  Widget _chaseThief() {
    return _shell(
      bottom: PrimaryButton(
        label: 'Fugir para lá',
        icon: Icons.directions_run,
        onPressed: selRoom == null
            ? null
            : () {
                chaseChoice = selRoom;
                turnIndex = 0;
                _buzz(heavy: true);
                _go(Phase.chaseGuardPass);
              },
      ),
      children: [
        const TitleText('Fuja!', size: 34),
        _gap(12),
        BodyText(
          'Você está em ${g.mapRooms[g.thiefRoom].name}. '
          'Escolha para onde fugir (até 2 cômodos). '
          'Se um investigador cercar esse cômodo, você é pego.',
          muted: true,
          size: 15,
        ),
        _gap(20),
        _mapCard(
          highlight: g.reachable(g.thiefRoom, 2),
          selected: selRoom,
          thiefAt: g.thiefRoom,
          onTap: (r) {
            _buzz();
            setState(() => selRoom = r);
          },
        ),
      ],
    );
  }

  Widget _chaseGuard() {
    final idx = current;
    return _shell(
      bottom: PrimaryButton(
        label: turnIndex + 1 < order.length
            ? 'Cercar e passar o celular'
            : 'Cercar — revelar o destino',
        icon: Icons.shield,
        onPressed: selRoom == null
            ? null
            : () {
                chaseGuards[idx] = selRoom!;
                _buzz();
                if (turnIndex + 1 < order.length) {
                  turnIndex++;
                  _go(Phase.chaseGuardPass);
                } else {
                  g.finalChase(chaseChoice!, chaseGuards);
                  _buzz(heavy: true);
                  _go(Phase.end);
                }
              },
      ),
      children: [
        TitleText(g.players[idx].name, size: 29),
        _gap(12),
        const BodyText(
          'Cerque um cômodo. Se o ladrão fugir para lá, ele é pego!',
          size: 15.5,
        ),
        _gap(20),
        _mapCard(
          highlight: null,
          selected: selRoom,
          onTap: (r) {
            _buzz();
            setState(() => selRoom = r);
          },
        ),
      ],
    );
  }

  // ---------- fim ----------
  Widget _end() {
    return _shell(
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: 'Jogar de novo (novo sorteio)',
            icon: Icons.refresh,
            onPressed: _startGame,
          ),
          _gap(10),
          GhostButton(
            label: 'Início',
            icon: Icons.castle,
            onPressed: () => _go(Phase.home),
          ),
        ],
      ),
      children: [
        _gap(10),
        Center(
          child: Icon(
            g.investigatorsWon ? Icons.emoji_events : Icons.nightlight_round,
            size: 52,
            color: MansaoColors.goldLight,
          ),
        ),
        _gap(16),
        TitleText(
          g.investigatorsWon ? 'O ladrão foi pego!' : 'O ladrão escapou!',
          size: 32,
        ),
        _gap(18),
        GlassCard(
          tint: MansaoColors.deepRed,
          borderAlpha: 0.55,
          child: BodyText(g.endReason, size: 16),
        ),
        _gap(20),
        const SectionLabel('A verdade revelada', icon: Icons.theater_comedy),
        _gap(12),
        GlassCard(
          child: Column(
            children: [
              for (final p in g.players)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: BodyText(
                          p.display,
                          size: 15,
                          muted: p.ghost,
                          align: TextAlign.left,
                        ),
                      ),
                      GlassPill(
                        label: p.ghost
                            ? '${p.role.label} · expulso'
                            : p.role.label,
                        accent: p.role == Role.ladrao,
                      ),
                    ],
                  ),
                ),
              _gap(4),
              BodyText(
                'O roubo: ${g.thief.character}, em '
                '${g.mapRooms[g.truthRoom].name}, levou ${g.stolenObject}.',
                size: 14,
                muted: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.game, this.pos);
  final Game game;
  final Offset Function(int) pos;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = MansaoColors.gold.withValues(alpha: 0.4)
      ..strokeWidth = 1.6;
    for (final link in game.mapLinks) {
      canvas.drawLine(pos(link[0]), pos(link[1]), paint);
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => true;
}
