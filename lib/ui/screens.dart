/// Fluxo completo do jogo num único celular: o aparelho narra cada etapa,
/// passa de mão em mão e protege os segredos entre jogadores.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/content.dart';
import '../game/engine.dart';
import '../game/models.dart';
import 'theme.dart';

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
  interrogateSetup,
  interrogatePass,
  interrogateAnswer,
  accuseSetup,
  refutePass,
  refuteShow,
  refuteBackPass,
  votePass,
  vote,
  voteResult,
  chasePass,
  chaseThief,
  chaseGuardPass,
  chaseGuard,
  end,
}

class MansaoApp extends StatelessWidget {
  const MansaoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'A Mansão dos Segredos',
      debugShowCheckedModeBanner: false,
      theme: mansaoTheme(),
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

  // Passagem do celular / turnos
  int current = 0;
  final Map<int, NightAction> actions = {};
  ThiefSpecial thiefSpecial = ThiefSpecial.nenhum;
  int? thiefTarget;
  int? thiefDest;
  final Map<int, int?> votes = {};
  VoteResult? voteResult;

  // Dia
  Timer? timer;
  int secondsLeft = 180;
  bool timerRunning = false;

  // Interrogatório e acusação
  int interrogator = 0;
  int interrogated = 1;
  Interrogation? interrogation;
  int accuser = 0;
  int? accuseSuspect;
  int? accuseRoom;
  String? accuseObject;
  AccusationResult? accusationResult;

  // Perseguição final
  int? chaseThiefChoice;
  final Map<int, int> chaseGuards = {};
  List<int> chaseOrder = [];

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

  Game get g => game!;

  void _startGame() {
    final names = nameControllers
        .map((c) => c.text.trim())
        .where((n) => n.isNotEmpty)
        .toList();
    if (names.length < 4) return;
    _saveNames(names);
    game = Game(names: names, maxNights: maxNights);
    current = 0;
    actions.clear();
    votes.clear();
    chaseGuards.clear();
    _buzz(heavy: true);
    _go(Phase.revealPass);
  }

  // ---------- construção geral ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MansaoBackground(
        cover: phase == Phase.home,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          child: KeyedSubtree(
            key: ValueKey('$phase-$current-${gOrNull?.night}'),
            child: _screen(),
          ),
        ),
      ),
    );
  }

  Game? get gOrNull => game;

  Widget _screen() {
    return switch (phase) {
      Phase.home => _home(),
      Phase.howto => _howto(),
      Phase.setup => _setup(),
      Phase.revealPass => _pass(g.players[current].name,
          'Você vai conhecer seu personagem em segredo.', () => _go(Phase.reveal)),
      Phase.reveal => _reveal(),
      Phase.nightIntro => _nightIntro(),
      Phase.nightPass => _pass(g.players[current].name,
          'A noite ${g.night} continua. Só você deve ver a próxima tela.',
          () => _go(Phase.nightTurn)),
      Phase.nightTurn => _nightTurn(),
      Phase.morning => _morning(),
      Phase.day => _day(),
      Phase.interrogateSetup => _interrogateSetup(),
      Phase.interrogatePass => _pass(g.players[interrogated].name,
          'Você será interrogado. Responda como quiser — até mentindo.',
          () => _go(Phase.interrogateAnswer)),
      Phase.interrogateAnswer => _interrogateAnswer(),
      Phase.accuseSetup => _accuseSetup(),
      Phase.refutePass => _pass(g.players[accusationResult!.refuter!].name,
          'Você pode desmentir a acusação. Mostre sua carta em segredo.',
          () => _go(Phase.refuteShow)),
      Phase.refuteShow => _refuteShow(),
      Phase.refuteBackPass => _pass(g.players[accuser].name,
          'Veja a carta que desmente sua acusação. Anote no caderno!',
          () => _go(Phase.day)),
      Phase.votePass => _pass(g.players[current].name,
          'Leia suas notícias privadas e vote em segredo.',
          () => _go(Phase.vote)),
      Phase.vote => _vote(),
      Phase.voteResult => _voteResultScreen(),
      Phase.chasePass => _pass(g.thief.name,
          'A última noite chegou. Fuja sem ser cercado.',
          () => _go(Phase.chaseThief)),
      Phase.chaseThief => _chaseThief(),
      Phase.chaseGuardPass => _pass(g.players[chaseOrder[current]].name,
          'Escolha um cômodo para cercar o ladrão.',
          () => _go(Phase.chaseGuard)),
      Phase.chaseGuard => _chaseGuard(),
      Phase.end => _end(),
    };
  }

  Widget _scroll(List<Widget> children) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: children,
    );
  }

  Widget _gap([double h = 16]) => SizedBox(height: h);

  Widget _option(String label, VoidCallback onTap, {String? sub}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: OutlinedButton(
        onPressed: () {
          _buzz();
          onTap();
        },
        child: Column(
          children: [
            Text(label, textAlign: TextAlign.center),
            if (sub != null)
              Text(sub,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 13, color: MansaoColors.muted)),
          ],
        ),
      ),
    );
  }

  // ---------- telas iniciais ----------
  Widget _home() {
    return _scroll([
      _gap(40),
      const TitleText('A MANSÃO', size: 40),
      const TitleText('DOS SEGREDOS', size: 40),
      _gap(12),
      const BodyText(
          'Um jogo de investigação para 4 a 12 pessoas\nnum único celular.',
          muted: true),
      _gap(36),
      FilledButton(
          onPressed: () => _go(Phase.setup),
          child: const Text('Nova partida')),
      _gap(12),
      OutlinedButton(
          onPressed: () => _go(Phase.howto),
          child: const Text('Como jogar')),
      _gap(12),
      OutlinedButton(
        onPressed: () => setState(() => vibration = !vibration),
        child: Text('Vibração: ${vibration ? 'ligada' : 'desligada'}'),
      ),
      _gap(24),
      const BodyText('Peguem seus cadernos. A noite vai ser longa.',
          muted: true, size: 14),
    ]);
  }

  Widget _howto() {
    const text = '''
Durante uma festa na mansão, um objeto valioso desapareceu. Um dos convidados é o ladrão.

O celular passa de mão em mão. A cada vez que você pegá-lo, lerá informações novas e secretas: anote tudo no seu caderno físico.

À NOITE, cada jogador age em segredo conforme seu papel: o detetive investiga, o guardião protege, o mordomo vigia cômodos, a testemunha recebe fragmentos, o jornalista publica pistas e o ladrão se move escondido pelo mapa da mansão.

DE MANHÃ, o jogo anuncia o que aconteceu e sorteia um evento surpresa: apagão, carta anônima, passagem secreta...

DE DIA, discutam, interroguem uns aos outros (mentir é permitido, mas contradições podem explodir depois), façam uma acusação formal no estilo Detetive — quem, onde e com qual objeto — e votem para expulsar um suspeito. Quem é expulso vira fantasma e continua jogando.

Os investigadores vencem acusando o trio exato, expulsando o ladrão na votação, encurralando-o no mapa ou cercado-o na perseguição final. O ladrão vence escapando na última noite.

Cada partida é sorteada do zero: cenário, objeto, personagens, papéis, objetivos, cartas e eventos. Nunca é a mesma história duas vezes.''';
    return _scroll([
      const TitleText('Como jogar', size: 28),
      _gap(),
      const GoldFrame(child: BodyText(text, size: 15)),
      _gap(20),
      FilledButton(
          onPressed: () => _go(Phase.home), child: const Text('Voltar')),
    ]);
  }

  Widget _setup() {
    final filled =
        nameControllers.where((c) => c.text.trim().isNotEmpty).length;
    return _scroll([
      const TitleText('Os convidados', size: 28),
      _gap(8),
      const BodyText('De 4 a 12 jogadores. Escrevam os nomes reais.',
          muted: true),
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
                  decoration:
                      InputDecoration(hintText: 'Jogador ${i + 1}'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              if (nameControllers.length > 4)
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline,
                      color: MansaoColors.muted),
                  onPressed: () =>
                      setState(() => nameControllers.removeAt(i).dispose()),
                ),
            ],
          ),
        ),
      if (nameControllers.length < 12)
        OutlinedButton(
          onPressed: () =>
              setState(() => nameControllers.add(TextEditingController())),
          child: const Text('Adicionar jogador'),
        ),
      _gap(20),
      const BodyText('Duração da investigação'),
      _gap(8),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final (label, nights) in [
            ('Curta · 3 noites', 3),
            ('Normal · 5', 5),
            ('Longa · 7', 7),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(label),
                selected: maxNights == nights,
                selectedColor: MansaoColors.deepRed,
                onSelected: (_) => setState(() => maxNights = nights),
              ),
            ),
        ],
      ),
      _gap(28),
      FilledButton(
        onPressed: filled >= 4 ? _startGame : null,
        child: Text(filled >= 4
            ? 'Começar a noite'
            : 'Faltam ${4 - filled} jogador(es)'),
      ),
      _gap(10),
      OutlinedButton(
          onPressed: () => _go(Phase.home), child: const Text('Voltar')),
    ]);
  }

  // ---------- passagem e revelação ----------
  Widget _pass(String name, String instruction, VoidCallback onConfirm) {
    return _scroll([
      _gap(60),
      const Icon(Icons.nightlight_round,
          color: MansaoColors.gold, size: 44),
      _gap(20),
      const BodyText('Passe o celular para', muted: true),
      _gap(6),
      TitleText(name, size: 34),
      _gap(16),
      BodyText(instruction, muted: true),
      _gap(36),
      FilledButton(
        onPressed: () {
          _buzz();
          onConfirm();
        },
        child: Text('Sou $name, mostrar'),
      ),
    ]);
  }

  Widget _reveal() {
    final p = g.players[current];
    return _scroll([
      Portrait(female: p.female, height: 240),
      _gap(14),
      TitleText(p.character, size: 26),
      BodyText('${p.name} · ${p.profession}', muted: true),
      _gap(16),
      GoldFrame(
        child: Column(
          children: [
            BodyText('Seu papel secreto: ${p.role.label}', size: 18),
            _gap(6),
            BodyText(p.role.description, size: 14, muted: true),
            _gap(12),
            BodyText('Segredinho: você ${p.secret}.', size: 14),
            BodyText('Motivo possível: você ${p.motive}.', size: 14),
            _gap(12),
            BodyText('Objetivo secreto: ${p.objective.text}', size: 14),
          ],
        ),
      ),
      _gap(16),
      const BodyText('Suas cartas de pista (fora do crime):'),
      _gap(8),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final c in p.cards)
            Chip(
              label: Text('${c.label} · ${c.typeLabel}'),
              backgroundColor: MansaoColors.surfaceLight,
              side: const BorderSide(color: MansaoColors.gold),
            ),
        ],
      ),
      _gap(16),
      const BodyText('Anote tudo no seu caderno físico!',
          muted: true, size: 14),
      _gap(20),
      FilledButton(
        onPressed: () {
          _buzz();
          if (current + 1 < g.players.length) {
            current++;
            _go(Phase.revealPass);
          } else {
            current = 0;
            _go(Phase.nightIntro);
          }
        },
        child: const Text('Entendi, esconder'),
      ),
    ]);
  }

  Widget _nightIntro() {
    return _scroll([
      _gap(30),
      TitleText('Noite ${g.night}', size: 34),
      _gap(10),
      BodyText(
          g.night == 1
              ? '${g.scenario}. ${g.stolenObject} desapareceu. '
                  'A mansão dorme... mas o ladrão está acordado.'
              : 'A mansão volta a dormir. O ladrão fica mais ousado — '
                  'e deixa mais rastros.',
          muted: true),
      _gap(20),
      GoldFrame(child: _map(highlight: const {}, onTap: null)),
      _gap(10),
      const BodyText('Mapa da mansão', muted: true, size: 13),
      _gap(24),
      FilledButton(
        onPressed: () {
          actions.clear();
          thiefSpecial = ThiefSpecial.nenhum;
          thiefTarget = null;
          thiefDest = null;
          current = 0;
          _buzz(heavy: true);
          _go(Phase.nightPass);
        },
        child: const Text('Todos de olhos fechados. Começar'),
      ),
    ]);
  }

  // ---------- mapa ----------
  Widget _map({required Set<int> highlight, void Function(int)? onTap, int? selected, int? thiefAt}) {
    return AspectRatio(
      aspectRatio: 0.92,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          Offset pos(int i) =>
              Offset(rooms[i].x * w, rooms[i].y * h);
          return Stack(
            children: [
              CustomPaint(
                size: Size(w, h),
                painter: _MapPainter(g, pos),
              ),
              for (var i = 0; i < rooms.length; i++)
                Positioned(
                  left: pos(i).dx - 52,
                  top: pos(i).dy - 17,
                  width: 104,
                  child: GestureDetector(
                    onTap: onTap == null ? null : () => onTap(i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 6, horizontal: 4),
                      decoration: BoxDecoration(
                        color: selected == i
                            ? MansaoColors.deepRed
                            : highlight.contains(i)
                                ? MansaoColors.surfaceLight
                                : MansaoColors.surface
                                    .withValues(alpha: 0.85),
                        border: Border.all(
                          color: selected == i || highlight.contains(i)
                              ? MansaoColors.goldLight
                              : MansaoColors.gold.withValues(alpha: 0.5),
                          width: selected == i ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${thiefAt == i ? '◆ ' : ''}${rooms[i].name}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontFamily: 'serif',
                            fontSize: 11,
                            color: MansaoColors.ivory),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ---------- noite ----------
  Widget _nightTurn() {
    final p = g.players[current];
    final inbox = List<String>.from(p.inbox);
    final fainted = g.memoryLossPlayer == current;
    final silenced = p.silenced;

    void finish(NightAction action) {
      actions[current] = action;
      p.inbox.clear();
      if (silenced) p.silenced = false;
      _buzz();
      if (current + 1 < g.players.length) {
        current++;
        _go(Phase.nightPass);
      } else {
        g.resolveNight(actions,
            thiefSpecial: thiefSpecial, thiefTarget: thiefTarget);
        current = 0;
        _buzz(heavy: true);
        _go(Phase.morning);
      }
    }

    final children = <Widget>[
      TitleText(p.name, size: 26),
      BodyText('${p.character} · ${p.role.label}${p.ghost ? ' · fantasma' : ''}',
          muted: true, size: 14),
      _gap(14),
    ];

    if (inbox.isNotEmpty && !fainted) {
      children.add(GoldFrame(
        child: Column(
          children: [
            const BodyText('Suas notícias secretas', size: 15),
            _gap(6),
            for (final m in inbox) BodyText('• $m', size: 14),
            _gap(6),
            const BodyText('Anote no caderno!', muted: true, size: 12),
          ],
        ),
      ));
      children.add(_gap(16));
    }

    if (fainted) {
      children.addAll([
        const BodyText(
            'Você desmaiou e não se lembra de nada desta noite.'),
        _gap(20),
        FilledButton(
            onPressed: () => finish(const NightAction(ActionType.descansar)),
            child: const Text('Continuar')),
      ]);
      return _scroll(children);
    }
    if (silenced) {
      children.addAll([
        const BodyText(
            'Você foi silenciado e não pode agir esta noite. Descanse.'),
        _gap(20),
        FilledButton(
            onPressed: () => finish(const NightAction(ActionType.descansar)),
            child: const Text('Continuar')),
      ]);
      return _scroll(children);
    }

    if (p.ghost) {
      children.add(const BodyText(
          'Como fantasma, envie um sussurro anônimo para a mansão:'));
      children.add(_gap(12));
      final tips = g.ghostTips();
      for (var i = 0; i < tips.length; i++) {
        children.add(_option('"${tips[i]}"',
            () => finish(NightAction(ActionType.dicaFantasma, targetRoom: i))));
      }
      children.add(_option('Ficar em silêncio',
          () => finish(const NightAction(ActionType.descansar))));
      return _scroll(children);
    }

    switch (p.role) {
      case Role.ladrao:
        children.addAll(_thiefTurn(finish));
      case Role.detetive:
        children.add(const BodyText('Investigar um jogador:'));
        children.add(_gap(8));
        for (var i = 0; i < g.players.length; i++) {
          if (i == current || g.players[i].ghost) continue;
          children.add(_option(g.players[i].display,
              () => finish(NightAction(ActionType.investigarJogador,
                  targetPlayer: i))));
        }
        children.add(const BodyText('Ou investigar um cômodo:'));
        children.add(_gap(8));
        children.add(GoldFrame(
            child: _map(
                highlight: {for (var i = 0; i < rooms.length; i++) i},
                onTap: (r) => finish(
                    NightAction(ActionType.investigarComodo, targetRoom: r)))));
      case Role.guardiao:
        children.add(const BodyText('Proteger quem esta noite?'));
        children.add(_gap(8));
        for (var i = 0; i < g.players.length; i++) {
          if (i == current || g.players[i].ghost) continue;
          children.add(_option(g.players[i].display,
              () => finish(
                  NightAction(ActionType.proteger, targetPlayer: i))));
        }
        children.addAll(_guestActions(finish));
      case Role.mordomo:
        children.add(const BodyText(
            'Vigiar qual cômodo? Você saberá quem esteve lá.'));
        children.add(_gap(8));
        children.add(GoldFrame(
            child: _map(
                highlight: {for (var i = 0; i < rooms.length; i++) i},
                onTap: (r) => finish(
                    NightAction(ActionType.vigiarComodo, targetRoom: r)))));
      case Role.jornalista:
        children.add(const BodyText(
            'Publicar uma carta no jornal da manhã (+2 pontos):'));
        children.add(_gap(8));
        for (var i = 0; i < p.cards.length; i++) {
          children.add(_option(
              '${p.cards[i].label} · ${p.cards[i].typeLabel}',
              () => finish(
                  NightAction(ActionType.publicar, targetRoom: i))));
        }
        children.addAll(_guestActions(finish));
      case Role.cumplice:
        if (!g.divertUsed) {
          children.add(_option(
            'Desviar a investigação (uma vez por partida)',
            () => finish(const NightAction(ActionType.desviar)),
            sub: 'Se o detetive investigar o ladrão, ele parecerá inocente',
          ));
        }
        children.addAll(_guestActions(finish));
      case Role.testemunha:
      case Role.convidado:
        children.addAll(_guestActions(finish));
    }
    return _scroll(children);
  }

  List<Widget> _guestActions(void Function(NightAction) finish) {
    return [
      const BodyText('Vasculhar um cômodo (faz barulho!):'),
      _gap(8),
      GoldFrame(
          child: _map(
              highlight: {for (var i = 0; i < rooms.length; i++) i},
              onTap: (r) =>
                  finish(NightAction(ActionType.vasculhar, targetRoom: r)))),
      _gap(14),
      const BodyText('Seguir um suspeito:'),
      _gap(8),
      for (var i = 0; i < g.players.length; i++)
        if (i != current && !g.players[i].ghost)
          _option(g.players[i].display,
              () => finish(NightAction(ActionType.seguir, targetPlayer: i))),
      _option('Ficar em segurança e descansar',
          () => finish(const NightAction(ActionType.descansar)),
          sub: 'Sem informação, sem risco'),
    ];
  }

  List<Widget> _thiefTurn(void Function(NightAction) finish) {
    final reach = g.reachable(g.thiefRoom, g.thiefMoveAllowance);
    return [
      BodyText(
          'Você está em ${rooms[g.thiefRoom].name}. '
          'Mova-se em segredo (até ${g.thiefMoveAllowance} cômodo(s)):'),
      _gap(8),
      GoldFrame(
        child: _map(
          highlight: reach,
          selected: thiefDest,
          thiefAt: g.thiefRoom,
          onTap: (r) {
            if (reach.contains(r)) setState(() => thiefDest = r);
          },
        ),
      ),
      _gap(16),
      const BodyText('E além disso, esta noite você pode:'),
      _gap(8),
      _option('Nada, só me esconder', () {
        thiefSpecial = ThiefSpecial.nenhum;
        finish(NightAction(ActionType.mover,
            targetRoom: thiefDest ?? g.thiefRoom));
      }),
      _option('Plantar uma pista falsa', () {
        thiefSpecial = ThiefSpecial.plantarPista;
        finish(NightAction(ActionType.mover,
            targetRoom: thiefDest ?? g.thiefRoom));
      }, sub: 'Uma pista incriminará um inocente'),
      if (g.night >= 2)
        _option('Roubar outro objeto (+2 pontos)', () {
          thiefSpecial = ThiefSpecial.roubar;
          finish(NightAction(ActionType.mover,
              targetRoom: thiefDest ?? g.thiefRoom));
        }),
      const BodyText('Silenciar um jogador:'),
      _gap(8),
      for (var i = 0; i < g.players.length; i++)
        if (i != current && !g.players[i].ghost)
          _option(g.players[i].display, () {
            thiefSpecial = ThiefSpecial.silenciar;
            thiefTarget = i;
            finish(NightAction(ActionType.mover,
                targetRoom: thiefDest ?? g.thiefRoom));
          }, sub: 'Ele não age na próxima noite'),
    ];
  }

  // ---------- manhã e dia ----------
  Widget _morning() {
    return _scroll([
      _gap(20),
      TitleText('Manhã do dia ${g.night}', size: 30),
      _gap(16),
      GoldFrame(
        child: Column(
          children: [
            if (g.morningNews.isEmpty)
              const BodyText('Uma noite estranhamente silenciosa...'),
            for (final n in g.morningNews) ...[
              BodyText(n, size: 15),
              _gap(8),
            ],
          ],
        ),
      ),
      if (g.eventTitle.isNotEmpty) ...[
        _gap(16),
        GoldFrame(
          child: Column(
            children: [
              BodyText('⚜ ${g.eventTitle}', size: 18),
              _gap(6),
              BodyText(g.eventText, size: 14, muted: true),
            ],
          ),
        ),
      ],
      _gap(24),
      FilledButton(
        onPressed: () {
          if (g.over) {
            _go(Phase.end);
          } else {
            secondsLeft = g.discussionSeconds;
            _go(Phase.day);
          }
        },
        child: Text(g.over ? 'Ver o desfecho' : 'Começar o dia'),
      ),
    ]);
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
    return _scroll([
      TitleText('Dia ${g.night} de ${g.maxNights}', size: 28),
      _gap(6),
      BodyText(
          g.isLastNight
              ? 'Último dia! Ao anoitecer, o ladrão tentará escapar.'
              : 'Discutam, interroguem, acusem. Depois, votem.',
          muted: true),
      _gap(18),
      GoldFrame(
        child: Column(
          children: [
            Text('$mm:$ss',
                style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 44,
                    color: secondsLeft <= 10
                        ? MansaoColors.crimson
                        : MansaoColors.goldLight)),
            _gap(8),
            OutlinedButton(
              onPressed: _toggleTimer,
              child: Text(timerRunning ? 'Pausar discussão' : 'Iniciar discussão'),
            ),
          ],
        ),
      ),
      _gap(18),
      GoldFrame(
        child: Column(
          children: [
            const BodyText('Convidados', size: 15),
            _gap(6),
            for (final p in g.players)
              BodyText(
                  '${p.ghost ? '👻 ' : ''}${p.display} · reputação ${p.reputation}',
                  size: 13,
                  muted: p.ghost),
            if (g.publishedCards.isNotEmpty) ...[
              _gap(8),
              BodyText(
                  'Cartas reveladas: ${g.publishedCards.join(', ')}',
                  size: 12,
                  muted: true),
            ],
          ],
        ),
      ),
      _gap(18),
      if (g.interrogationsToday < 2)
        _option('Interrogar um convidado', () => _go(Phase.interrogateSetup),
            sub: 'Ele pode mentir. Contradições podem explodir depois'),
      if (g.accusationsToday < 1)
        _option('Acusação formal (quem, onde, com o quê)',
            () => _go(Phase.accuseSetup),
            sub: 'Uma por dia. Errar custa reputação'),
      _gap(6),
      FilledButton(
        onPressed: () {
          votes.clear();
          current = 0;
          _buzz(heavy: true);
          _go(Phase.votePass);
        },
        child: const Text('Encerrar o dia e votar'),
      ),
    ]);
  }

  Widget _picker(String title, List<String> labels, int selected,
      void Function(int) onPick) {
    return Column(
      children: [
        BodyText(title),
        _gap(8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < labels.length; i++)
              ChoiceChip(
                label: Text(labels[i]),
                selected: selected == i,
                selectedColor: MansaoColors.deepRed,
                onSelected: (_) => setState(() => onPick(i)),
              ),
          ],
        ),
        _gap(16),
      ],
    );
  }

  Widget _interrogateSetup() {
    final names = [for (final p in g.players) p.name];
    return _scroll([
      const TitleText('Interrogatório', size: 28),
      _gap(18),
      _picker('Quem interroga?', names, interrogator, (i) => interrogator = i),
      _picker('Quem será interrogado?', names, interrogated,
          (i) => interrogated = i),
      FilledButton(
        onPressed: interrogator == interrogated
            ? null
            : () {
                interrogation = g.makeInterrogation(interrogated);
                _go(Phase.interrogatePass);
              },
        child: const Text('Começar interrogatório'),
      ),
      _gap(10),
      OutlinedButton(
          onPressed: () => _go(Phase.day), child: const Text('Voltar')),
    ]);
  }

  Widget _interrogateAnswer() {
    final q = interrogation!;
    return _scroll([
      _gap(30),
      TitleText(g.players[interrogated].name, size: 26),
      _gap(14),
      GoldFrame(child: BodyText(q.question, size: 18)),
      _gap(20),
      for (final option in q.options)
        _option(option, () {
          g.recordAnswer(interrogated, q, option);
          _buzz();
          _go(Phase.day);
        }),
      const BodyText('Responda como quiser. O jogo guarda tudo...',
          muted: true, size: 13),
    ]);
  }

  Widget _accuseSetup() {
    final names = [for (final p in g.players) p.name];
    return _scroll([
      const TitleText('Acusação formal', size: 28),
      _gap(8),
      const BodyText(
          'Quem roubou, em qual cômodo e qual objeto? '
          'Se acertar os três, os investigadores vencem na hora.',
          muted: true),
      _gap(18),
      _picker('Quem acusa?', names, accuser, (i) => accuser = i),
      _picker('Quem roubou?', [for (final p in g.players) p.character],
          accuseSuspect ?? -1, (i) => accuseSuspect = i),
      _picker('Em qual cômodo?', [for (final r in rooms) r.name],
          accuseRoom ?? -1, (i) => accuseRoom = i),
      _picker('Qual objeto?', g.objectsInGame,
          accuseObject == null ? -1 : g.objectsInGame.indexOf(accuseObject!),
          (i) => accuseObject = g.objectsInGame[i]),
      FilledButton(
        onPressed: (accuseSuspect == null ||
                accuseRoom == null ||
                accuseObject == null)
            ? null
            : () {
                accusationResult = g.accuse(
                    accuser, accuseSuspect!, accuseRoom!, accuseObject!);
                _buzz(heavy: true);
                if (g.over) {
                  _go(Phase.end);
                } else if (accusationResult!.refuter != null) {
                  _go(Phase.refutePass);
                } else {
                  _go(Phase.day);
                }
              },
        child: const Text('Fazer a acusação'),
      ),
      _gap(10),
      OutlinedButton(
          onPressed: () => _go(Phase.day), child: const Text('Voltar')),
    ]);
  }

  Widget _refuteShow() {
    final card = accusationResult!.card!;
    return _scroll([
      _gap(40),
      TitleText(g.players[accusationResult!.refuter!].name, size: 26),
      _gap(16),
      GoldFrame(
        child: Column(
          children: [
            const BodyText('Mostre esta carta só para quem acusou:'),
            _gap(10),
            BodyText('${card.label}\n(${card.typeLabel})', size: 20),
          ],
        ),
      ),
      _gap(24),
      FilledButton(
          onPressed: () => _go(Phase.refuteBackPass),
          child: const Text('Pronto, esconder')),
    ]);
  }

  // ---------- votação ----------
  Widget _vote() {
    final p = g.players[current];
    final inbox = List<String>.from(p.inbox);
    void cast(int? target) {
      votes[current] = target;
      p.inbox.clear();
      _buzz();
      if (current + 1 < g.players.length) {
        current++;
        _go(Phase.votePass);
      } else {
        voteResult = g.vote(votes);
        _buzz(heavy: true);
        _go(Phase.voteResult);
      }
    }

    return _scroll([
      TitleText(p.name, size: 26),
      BodyText('${p.character} · reputação ${p.reputation}'
          '${p.ghost ? ' · fantasma' : ''}',
          muted: true, size: 14),
      _gap(14),
      if (inbox.isNotEmpty) ...[
        GoldFrame(
          child: Column(
            children: [
              const BodyText('Suas notícias secretas', size: 15),
              _gap(6),
              for (final m in inbox) BodyText('• $m', size: 14),
              _gap(6),
              const BodyText('Anote no caderno!', muted: true, size: 12),
            ],
          ),
        ),
        _gap(16),
      ],
      const BodyText('Em quem você vota para expulsar?'),
      _gap(10),
      for (var i = 0; i < g.players.length; i++)
        if (i != current && !g.players[i].ghost)
          _option(g.players[i].display, () => cast(i)),
      _option('Abster-me', () => cast(null)),
    ]);
  }

  Widget _voteResultScreen() {
    final r = voteResult!;
    final String text;
    if (g.over) {
      text = g.endReason;
    } else if (r.tie || r.expelled == null) {
      text = 'Empate! Ninguém é expulso hoje. O ladrão sorri nas sombras...';
    } else {
      final p = g.players[r.expelled!];
      text = p.role == Role.cumplice
          ? '${p.character} foi expulso — era o CÚMPLICE! O ladrão está sozinho.'
          : '${p.character} foi expulso, mas era inocente. '
              'Agora vaga pela mansão como fantasma.';
    }
    return _scroll([
      _gap(30),
      const TitleText('Resultado da votação', size: 28),
      _gap(18),
      GoldFrame(child: BodyText(text, size: 16)),
      _gap(24),
      FilledButton(
        onPressed: () {
          if (g.over) {
            _go(Phase.end);
          } else if (g.isLastNight) {
            chaseOrder = [
              for (var i = 0; i < g.players.length; i++)
                if (i != g.truthThief && !g.players[i].ghost) i,
            ];
            chaseGuards.clear();
            _buzz(heavy: true);
            _go(Phase.chasePass);
          } else {
            g.night++;
            _go(Phase.nightIntro);
          }
        },
        child: Text(g.over
            ? 'Ver o desfecho'
            : g.isLastNight
                ? 'A perseguição final'
                : 'Cai a noite ${g.night + 1}'),
      ),
    ]);
  }

  // ---------- perseguição final ----------
  Widget _chaseThief() {
    final reach = g.reachable(g.thiefRoom, 2);
    return _scroll([
      const TitleText('Fuja!', size: 30),
      _gap(10),
      BodyText(
          'Você está em ${rooms[g.thiefRoom].name}. Escolha para onde '
          'fugir (até 2 cômodos). Se um investigador cercar esse cômodo, '
          'você é pego.',
          muted: true),
      _gap(16),
      GoldFrame(
        child: _map(
          highlight: reach,
          selected: chaseThiefChoice,
          thiefAt: g.thiefRoom,
          onTap: (r) {
            if (reach.contains(r)) setState(() => chaseThiefChoice = r);
          },
        ),
      ),
      _gap(20),
      FilledButton(
        onPressed: chaseThiefChoice == null
            ? null
            : () {
                current = 0;
                _buzz(heavy: true);
                _go(Phase.chaseGuardPass);
              },
        child: const Text('Fugir para lá'),
      ),
    ]);
  }

  Widget _chaseGuard() {
    final idx = chaseOrder[current];
    return _scroll([
      TitleText(g.players[idx].name, size: 26),
      _gap(10),
      const BodyText('Cerque um cômodo. Se o ladrão fugir para lá, '
          'ele é pego!'),
      _gap(16),
      GoldFrame(
        child: _map(
          highlight: {for (var i = 0; i < rooms.length; i++) i},
          onTap: (r) {
            chaseGuards[idx] = r;
            _buzz();
            if (current + 1 < chaseOrder.length) {
              current++;
              _go(Phase.chaseGuardPass);
            } else {
              g.finalChase(chaseThiefChoice!, chaseGuards);
              _buzz(heavy: true);
              _go(Phase.end);
            }
          },
        ),
      ),
    ]);
  }

  // ---------- fim ----------
  Widget _end() {
    return _scroll([
      _gap(16),
      TitleText(
          g.investigatorsWon ? 'O ladrão foi pego!' : 'O ladrão escapou!',
          size: 32),
      _gap(14),
      GoldFrame(child: BodyText(g.endReason, size: 16)),
      _gap(20),
      const BodyText('A verdade revelada'),
      _gap(8),
      GoldFrame(
        child: Column(
          children: [
            for (final p in g.players)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: BodyText(
                    '${p.display} — ${p.role.label}'
                    '${p.ghost ? ' (fantasma)' : ''}',
                    size: 14),
              ),
            _gap(8),
            BodyText(
                'O roubo: ${g.thief.character}, em '
                '${rooms[g.truthRoom].name}, levou ${g.stolenObject}.',
                size: 13,
                muted: true),
          ],
        ),
      ),
      _gap(20),
      const BodyText('Placar final'),
      _gap(8),
      GoldFrame(
        child: Column(
          children: [
            for (final (pos, i) in g.ranking().indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: BodyText(
                    '${pos + 1}º ${g.players[i].name} — '
                    '${g.players[i].points} pontos',
                    size: 15),
              ),
          ],
        ),
      ),
      _gap(24),
      FilledButton(
        onPressed: _startGame,
        child: const Text('Jogar de novo (novo sorteio)'),
      ),
      _gap(10),
      OutlinedButton(
          onPressed: () => _go(Phase.home), child: const Text('Início')),
    ]);
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.game, this.pos);
  final Game game;
  final Offset Function(int) pos;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = MansaoColors.gold.withValues(alpha: 0.45)
      ..strokeWidth = 1.5;
    for (var i = 0; i < rooms.length; i++) {
      for (final j in game.neighbors(i)) {
        if (j > i) canvas.drawLine(pos(i), pos(j), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => true;
}
