// ignore_for_file: prefer_interpolation_to_compose_strings
/// Interfaces dos jogos multiplayer, com estado privado apresentado
/// exclusivamente no aparelho do participante correspondente.
library;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';

Map<String, Object?> _map(Object? value) {
  if (value is! Map) return {};
  return value.map((key, item) => MapEntry(key.toString(), item));
}

List<Map<String, Object?>> _maps(Object? value) {
  if (value is! List) return [];
  return value.whereType<Map>().map(_map).toList();
}

/// Paleta própria do Cidade Dorme: pintura clássica escura, vela,
/// vermelho profundo e dourado.
abstract final class _CityColors {
  static const gold = Color(0xFFD9A441);
  static const candle = Color(0xFFF2C879);
  static const deepRed = Color(0xFF7E1B2E);
  static const ember = Color(0xFFE05260);
  static const wine = Color(0xFF3A0E1C);
  static const night = Color(0xFF160A14);
}

class CidadeDormeView extends StatefulWidget {
  const CidadeDormeView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<CidadeDormeView> createState() => _CidadeDormeViewState();
}

class _CidadeDormeViewState extends State<CidadeDormeView> {
  /// Escolha tocada mas ainda não confirmada (evita voto/ataque acidental).
  String? _pendingKey;
  Map<String, Object?>? _pendingAction;
  String _pendingLabel = '';
  bool _roleHidden = false;

  Map<String, Object?> get view => widget.view;

  void _select(String key, String label, Map<String, Object?> action) {
    setState(() {
      _pendingKey = key;
      _pendingLabel = label;
      _pendingAction = action;
    });
  }

  void _confirm() {
    final action = _pendingAction;
    setState(() {
      _pendingKey = null;
      _pendingAction = null;
    });
    if (action != null) widget.onAction(action);
  }

  Widget _confirmBar(String prefix) {
    if (_pendingKey == null || !_pendingKey!.startsWith(prefix)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: TurmoraActionButton(
        label: 'Confirmar: ' + _pendingLabel,
        icon: Icons.check,
        onPressed: _confirm,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final public = _map(view['public']);
    final players = _maps(public['players']);
    final phase = view['phase'] as String? ?? 'night';
    final role = view['role'] as String? ?? '';
    final log = (public['log'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final roleLabels = {
      'ladrao': 'Ladrão',
      'detetive': 'Detetive',
      'guardiao': 'Guardião',
      'vidente': 'Vidente',
      'cacador': 'Caçador',
      'cidadao': 'Cidadão',
    };
    final voteTargets = _maps(view['voteTargets']);
    final nightOptions = _maps(view['nightOptions']);
    final hunterTargets = _maps(view['hunterTargets']);
    final inbox = (view['inbox'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final aliveCount = players
        .where((player) => player['alive'] == true)
        .length;
    final nightActors = view['nightActorCount'] as int? ?? 0;
    final nightSubmitted = view['nightSubmittedCount'] as int? ?? 0;
    final voteEligible = view['voteEligibleCount'] as int? ?? 0;
    final voteSubmitted = view['voteSubmittedCount'] as int? ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 550),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: _CityPhaseHero(
            key: ValueKey(phase + (public['night']?.toString() ?? '1')),
            phase: phase,
            round: public['night']?.toString() ?? '1',
            secondsLeft: view['secondsLeft'] as int?,
          ),
        ),
        const SizedBox(height: 15),
        _CityRoleCard(
          hidden: _roleHidden,
          onToggleHidden: () => setState(() => _roleHidden = !_roleHidden),
          role: roleLabels[role] ?? role,
          description: view['description'] as String? ?? '',
          isLadrao: role == 'ladrao',
          allies: (view['allies'] as List? ?? const [])
              .map(
                (id) => players
                    .firstWhere(
                      (player) => player['id'] == id,
                      orElse: () => {'name': 'Jogador'},
                    )['name']
                    .toString(),
              )
              .toList(),
        ),
        if (inbox.isNotEmpty) ...[
          const SizedBox(height: 12),
          _CitySection(
            title: 'Recado reservado',
            eyebrow: 'SÓ VOCÊ PODE VER',
            icon: Icons.mail_outline,
            accent: _CityColors.candle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final message in inbox)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        height: 1.45,
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 15),
        _CitySection(
          title: 'Quem está na cidade',
          eyebrow:
              aliveCount.toString() +
              ' DE ' +
              players.length.toString() +
              ' RESTANTES',
          icon: Icons.groups,
          accent: _CityColors.gold,
          child: Column(
            children: [
              for (final player in players)
                _CityPlayerTile(
                  name: player['name'] as String? ?? 'Jogador',
                  alive: player['alive'] == true,
                  revealedRole: player['alive'] == true && phase != 'ended'
                      ? null
                      : (roleLabels[player['role']] ?? 'Eliminado'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (phase == 'night')
          _CitySection(
            title: 'A noite está acontecendo',
            eyebrow: 'AÇÕES SECRETAS',
            icon: Icons.nightlight_round,
            accent: _CityColors.gold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (view['nightSubmitted'] == true)
                  const _CityWaitingMessage(
                    icon: Icons.lock_outline,
                    title: 'Sua escolha está guardada',
                    message: 'Aguarde os outros participantes concluírem suas ações.',
                  )
                else if (view['nightActor'] == true) ...[
                  const Text(
                    'Escolha seu alvo. Esta decisão fica visível apenas no seu celular.',
                    style: TextStyle(
                      color: TurmoraColors.muted,
                      height: 1.4,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 11),
                  for (final option in nightOptions)
                    _CityChoiceButton(
                      title:
                          option['targetName'] as String? ??
                          'Escolher participante',
                      subtitle: option['label'] as String? ?? 'Ação especial',
                      icon: Icons.visibility_off,
                      accent: _CityColors.gold,
                      selected:
                          _pendingKey ==
                          'noite-' + option['targetId'].toString(),
                      onTap: () => _select(
                        'noite-' + option['targetId'].toString(),
                        (option['label'] as String? ?? 'ação') +
                            ' — ' +
                            (option['targetName'] as String? ?? ''),
                        {
                          'kind': 'acao_noite',
                          'action': option['action'],
                          'targetId': option['targetId'],
                        },
                      ),
                    ),
                  _confirmBar('noite-'),
                  if (view['canPassNight'] == true)
                    TurmoraOutlineButton(
                      label:
                          view['passNightLabel'] as String? ??
                          'Não agir nesta noite',
                      icon: Icons.bedtime,
                      onPressed: () => _select(
                        'noite-passar',
                        (view['passNightLabel'] as String? ??
                                'não agir nesta noite')
                            .toLowerCase(),
                        {'kind': 'passar_noite'},
                      ),
                    ),
                ] else if (view['thiefWaitingAlly'] == true)
                  const _CityWaitingMessage(
                    icon: Icons.masks,
                    title: 'Seu aliado escolhe a vítima',
                    message: 'Um dos ladrões registra a decisão do grupo nesta noite. Combinem em silêncio.',
                  )
                else if (view['firstNightPeaceful'] == true)
                  const _CityWaitingMessage(
                    icon: Icons.bedtime,
                    title: 'Primeira noite tranquila',
                    message: 'Em mesa pequena ninguém é atacado na primeira noite: os ladrões só se reconhecem.',
                  )
                else
                  const _CityWaitingMessage(
                    icon: Icons.bedtime,
                    title: 'Aguarde o amanhecer',
                    message: 'Seu papel não realiza uma ação nesta etapa.',
                  ),
                const SizedBox(height: 14),
                _CityProgress(
                  label: 'Ações recebidas',
                  current: nightSubmitted,
                  total: nightActors,
                  accent: _CityColors.gold,
                ),
              ],
            ),
          ),
        if (phase == 'day')
          _CitySection(
            title: 'Discussão aberta',
            eyebrow: 'CONVERSEM ENTRE SI',
            icon: Icons.wb_sunny,
            accent: _CityColors.gold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  log.isEmpty
                      ? 'A cidade pode discutir o que aconteceu durante a noite.'
                      : log.last,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    height: 1.5,
                    fontSize: 14,
                  ),
                ),
                if (view['canStartVoting'] == true) ...[
                  const SizedBox(height: 14),
                  TurmoraActionButton(
                    label: 'Abrir votação',
                    icon: Icons.how_to_vote,
                    onPressed: () => _select('discussao', 'abrir a votação', {
                      'kind': 'iniciar_votacao',
                    }),
                  ),
                  _confirmBar('discussao'),
                ] else
                  const Padding(
                    padding: EdgeInsets.only(top: 11),
                    child: Text(
                      'Quando terminarem de conversar, uma pessoa viva poderá abrir a votação.',
                      style: TextStyle(
                        color: TurmoraColors.muted,
                        height: 1.4,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (phase == 'voting')
          _CitySection(
            title: 'Quem deve sair?',
            eyebrow: 'VOTO SECRETO',
            icon: Icons.how_to_vote,
            accent: _CityColors.deepRed,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (view['canVote'] == true) ...[
                  Text(
                    'Toque em uma pessoa e confirme. A mais votada sai, se alcançar '
                            'pelo menos ' +
                        (view['requiredVotesToExpel']?.toString() ?? '1') +
                        ' voto(s); empate não elimina ninguém.',
                    style: const TextStyle(
                      color: TurmoraColors.muted,
                      height: 1.4,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final target in voteTargets)
                    _CityChoiceButton(
                      title: target['name'] as String? ?? 'Participante',
                      subtitle: 'Votar para eliminar',
                      icon: Icons.person_remove_alt_1,
                      accent: _CityColors.ember,
                      selected:
                          _pendingKey == 'voto-' + target['id'].toString(),
                      onTap: () => _select(
                        'voto-' + target['id'].toString(),
                        'votar em ' + (target['name'] as String? ?? ''),
                        {'kind': 'voto', 'targetId': target['id']},
                      ),
                    ),
                  _confirmBar('voto-'),
                  TurmoraOutlineButton(
                    label: 'Abster-se',
                    icon: Icons.do_not_disturb_on,
                    onPressed: () =>
                        _select('voto-abster', 'abster-se', {'kind': 'voto'}),
                  ),
                ] else
                  _CityWaitingMessage(
                    icon: view['hasVoted'] == true
                        ? Icons.check_circle
                        : Icons.person_off,
                    title: view['hasVoted'] == true
                        ? 'Voto registrado'
                        : 'Você não participa desta votação',
                    message: view['hasVoted'] == true
                        ? 'Seu voto está guardado. Aguarde o resultado.'
                        : 'Acompanhe a decisão dos participantes que continuam na cidade.',
                  ),
                const SizedBox(height: 14),
                _CityProgress(
                  label: 'Votos recebidos',
                  current: voteSubmitted,
                  total: voteEligible,
                  accent: _CityColors.deepRed,
                ),
              ],
            ),
          ),
        if (phase == 'hunterReaction')
          _CitySection(
            title: 'Último movimento',
            eyebrow: 'AÇÃO DO CAÇADOR',
            icon: Icons.bolt,
            accent: _CityColors.gold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (view['hunterCanAct'] == true) ...[
                  const Text(
                    'Antes de deixar a partida, escolha alguém para levar junto ou encerre sua ação.',
                    style: TextStyle(
                      color: TurmoraColors.muted,
                      height: 1.4,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final target in hunterTargets)
                    _CityChoiceButton(
                      title: target['name'] as String? ?? 'Participante',
                      subtitle: 'Levar junto',
                      icon: Icons.bolt,
                      accent: _CityColors.gold,
                      selected:
                          _pendingKey == 'cacador-' + target['id'].toString(),
                      onTap: () => _select(
                        'cacador-' + target['id'].toString(),
                        'levar ' + (target['name'] as String? ?? ''),
                        {'kind': 'tiro_cacador', 'targetId': target['id']},
                      ),
                    ),
                  _confirmBar('cacador-'),
                  const SizedBox(height: 5),
                  TurmoraOutlineButton(
                    label: 'Não levar ninguém',
                    icon: Icons.check,
                    onPressed: () => _select(
                      'cacador-ninguem',
                      'não levar ninguém',
                      {'kind': 'tiro_cacador'},
                    ),
                  ),
                ] else
                  const _CityWaitingMessage(
                    icon: Icons.hourglass_empty,
                    title: 'Ação em andamento',
                    message:
                        'A última escolha do Caçador está sendo resolvida.',
                  ),
              ],
            ),
          ),
        if ((view['lastVoteCounts'] as List? ?? const []).isNotEmpty &&
            phase != 'voting') ...[
          const SizedBox(height: 12),
          _CitySection(
            title: 'Última votação',
            eyebrow: 'CONTAGEM PÚBLICA',
            icon: Icons.poll,
            accent: _CityColors.gold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final entry in _maps(view['lastVoteCounts']))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry['name'] as String? ?? 'Participante',
                            style: const TextStyle(
                              color: TurmoraColors.paper,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          (entry['votes']?.toString() ?? '0') + ' voto(s)',
                          style: const TextStyle(
                            color: _CityColors.candle,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                if ((view['lastVoteAbstentions'] as int? ?? 0) > 0)
                  Text(
                    'Abstenções: ' + view['lastVoteAbstentions'].toString(),
                    style: const TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (phase == 'ended') ...[
          const SizedBox(height: 12),
          _CitySection(
            title: 'Fim da partida',
            eyebrow: 'RESULTADO FINAL',
            icon: Icons.emoji_events,
            accent: _CityColors.gold,
            child: Column(
              children: [
                Icon(Icons.emoji_events, color: _CityColors.gold, size: 52),
                const SizedBox(height: 8),
                Text(
                  public['winner'] == 'guests'
                      ? 'Vitória dos convidados!'
                      : 'Vitória dos ladrões!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  public['endReason'] as String? ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    height: 1.45,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CityPhaseHero extends StatefulWidget {
  const _CityPhaseHero({
    super.key,
    required this.phase,
    required this.round,
    this.secondsLeft,
  });

  final String phase;
  final String round;
  final int? secondsLeft;

  @override
  State<_CityPhaseHero> createState() => _CityPhaseHeroState();
}

class _CityPhaseHeroState extends State<_CityPhaseHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flicker = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _flicker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = widget.phase;
    final round = widget.round;
    final night = phase == 'night';
    final voting = phase == 'voting';
    final ended = phase == 'ended';
    final accent = night
        ? _CityColors.gold
        : voting
        ? _CityColors.ember
        : ended
        ? _CityColors.gold
        : _CityColors.candle;
    final title = night
        ? 'A cidade dorme'
        : voting
        ? 'Chegou a hora de votar'
        : phase == 'hunterReaction'
        ? 'Uma última escolha'
        : ended
        ? 'A cidade decidiu'
        : 'A cidade acordou';
    final subtitle = night
        ? 'Noite ' + round + ' · Silêncio na cidade'
        : voting
        ? 'Escolha com cuidado. Seu voto é secreto.'
        : phase == 'hunterReaction'
        ? 'O Caçador ainda pode mudar o destino.'
        : ended
        ? 'Esta rodada chegou ao fim.'
        : 'Conversem, investiguem e encontrem os suspeitos.';
    final seconds = widget.secondsLeft;
    final countdown = seconds == null
        ? null
        : (seconds ~/ 60).toString() +
              ':' +
              (seconds % 60).toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.fromLTRB(19, 18, 16, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_CityColors.wine, _CityColors.night],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    night
                        ? 'FASE NOTURNA'
                        : voting
                        ? 'VOTAÇÃO'
                        : ended
                        ? 'PARTIDA ENCERRADA'
                        : phase == 'hunterReaction'
                        ? 'ÚLTIMA AÇÃO'
                        : 'FASE DIURNA',
                    style: TextStyle(
                      color: accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                Text(
                  title,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 25,
                    height: 1.03,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AnimatedBuilder(
            animation: _flicker,
            builder: (context, child) => Container(
              width: 70,
              height: 82,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.10 + _flicker.value * 0.08),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: accent.withValues(alpha: 0.26)),
                boxShadow: [
                  BoxShadow(
                    color: _CityColors.candle.withValues(
                      alpha: 0.10 + _flicker.value * 0.22,
                    ),
                    blurRadius: 18 + _flicker.value * 14,
                    spreadRadius: _flicker.value * 3,
                  ),
                ],
              ),
              child: child,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  night
                      ? Icons.nightlight_round
                      : voting
                      ? Icons.how_to_vote
                      : ended
                      ? Icons.emoji_events
                      : phase == 'hunterReaction'
                      ? Icons.bolt
                      : Icons.wb_sunny,
                  color: accent,
                  size: 34,
                ),
                if (countdown != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    countdown,
                    style: TextStyle(
                      color: accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CityRoleCard extends StatelessWidget {
  const _CityRoleCard({
    required this.role,
    required this.description,
    required this.isLadrao,
    required this.allies,
    this.hidden = false,
    this.onToggleHidden,
  });

  final String role;
  final String description;
  final bool isLadrao;
  final List<String> allies;
  final bool hidden;
  final VoidCallback? onToggleHidden;

  @override
  Widget build(BuildContext context) {
    final accent = isLadrao ? _CityColors.ember : _CityColors.candle;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _CityColors.wine,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              isLadrao ? Icons.visibility_off : Icons.shield,
              color: accent,
              size: 25,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SEU PAPEL SECRETO',
                  style: TextStyle(
                    color: accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hidden
                      ? 'Papel escondido'
                      : role.isEmpty
                      ? 'Aguardando distribuição'
                      : role,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (!hidden && description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
                if (!hidden && allies.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  Text(
                    'Aliados: ' + allies.join(', '),
                    style: const TextStyle(
                      color: _CityColors.deepRed,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: hidden ? 'Mostrar meu papel' : 'Esconder meu papel',
            onPressed: onToggleHidden,
            icon: Icon(
              hidden ? Icons.visibility : Icons.visibility_off,
              color: accent,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _CitySection extends StatelessWidget {
  const _CitySection({
    required this.title,
    required this.eyebrow,
    required this.icon,
    required this.accent,
    required this.child,
  });

  final String title;
  final String eyebrow;
  final IconData icon;
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xE9260D18),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.13),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      eyebrow,
                      style: TextStyle(
                        color: accent,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _CityPlayerTile extends StatelessWidget {
  const _CityPlayerTile({
    required this.name,
    required this.alive,
    required this.revealedRole,
  });

  final String name;
  final bool alive;
  final String? revealedRole;

  @override
  Widget build(BuildContext context) {
    final accent = alive ? _CityColors.candle : _CityColors.deepRed;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.055)),
      ),
      child: Row(
        children: [
          Container(
            width: 33,
            height: 33,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Text(
              initial,
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                color: TurmoraColors.paper,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              alive ? 'NA CIDADE' : (revealedRole ?? 'ELIMINADO').toUpperCase(),
              style: TextStyle(
                color: accent,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CityChoiceButton extends StatelessWidget {
  const _CityChoiceButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
    this.selected = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: accent.withValues(alpha: selected ? 0.24 : 0.09),
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: accent.withValues(alpha: selected ? 0.95 : 0.3),
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(icon, color: accent, size: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle : Icons.chevron_right,
                  color: accent,
                  size: selected ? 18 : 14,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CityWaitingMessage extends StatelessWidget {
  const _CityWaitingMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _CityColors.candle, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                message,
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CityProgress extends StatelessWidget {
  const _CityProgress({
    required this.label,
    required this.current,
    required this.total,
    required this.accent,
  });

  final String label;
  final int current;
  final int total;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final fraction = total <= 0
        ? 0.0
        : (current / total).clamp(0.0, 1.0).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              current.toString() + ' / ' + total.toString(),
              style: TextStyle(
                color: accent,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: fraction),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOut,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.09),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ),
      ],
    );
  }
}

class InfiltradoView extends StatefulWidget {
  const InfiltradoView({super.key, required this.view, required this.onAction});

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<InfiltradoView> createState() => _InfiltradoViewState();
}

class _InfiltradoViewState extends State<InfiltradoView> {
  final _clueController = TextEditingController();
  final _guessController = TextEditingController();
  bool _wordVisible = true;

  @override
  void dispose() {
    _clueController.dispose();
    _guessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = widget.view['phase'] as String? ?? 'clues';
    final players = _maps(widget.view['players']);
    final candidates = _maps(widget.view['voteCandidates']);
    final isAlive = widget.view['alive'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          phase == 'finished'
              ? 'Fim da partida'
              : 'Infiltrado · Rodada ' +
                    (widget.view['round'] ?? 1).toString() +
                    ' de ' +
                    (widget.view['maxRounds'] ?? '?').toString(),
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        TurmoraPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sua palavra secreta' +
                          ((widget.view['category'] as String? ?? '').isEmpty
                              ? ''
                              : ' · ' + (widget.view['category'] as String)),
                      style: const TextStyle(
                        color: TurmoraColors.yellow,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _wordVisible
                        ? 'Esconder a palavra'
                        : 'Mostrar a palavra',
                    icon: Icon(
                      _wordVisible ? Icons.visibility_off : Icons.visibility,
                      color: TurmoraColors.muted,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _wordVisible = !_wordVisible),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: Text(
                  _wordVisible
                      ? (widget.view['word'] as String? ?? '')
                      : '••••••••',
                  key: ValueKey(_wordVisible),
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 29,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Quase todos receberam a mesma palavra. Uma pessoa recebeu uma palavra parecida, da mesma categoria — e nem ela sabe. Dê uma pista que prove que você sabe, sem entregar a palavra.',
                style: TextStyle(
                  color: TurmoraColors.muted,
                  height: 1.4,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (phase == 'clues' && isAlive) ...[
          if (widget.view['canSubmitClue'] == true) ...[
            const Text(
              'Dê uma pista curta (até três palavras), sem falar a palavra secreta. As pistas só aparecem quando todos enviarem.',
              style: TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _clueController,
              maxLength: 40,
              decoration: const InputDecoration(
                hintText: 'Sua pista',
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            TurmoraActionButton(
              label: 'Enviar pista',
              icon: Icons.send,
              onPressed: () {
                final text = _clueController.text.trim();
                if (text.isEmpty) return;
                widget.onAction({'kind': 'clue', 'text': text});
                _clueController.clear();
              },
            ),
          ] else
            Text(
              'Sua pista foi guardada em segredo. Já enviaram ' +
                  (widget.view['cluesSubmitted'] ?? 0).toString() +
                  ' de ' +
                  (widget.view['aliveCount'] ?? 0).toString() +
                  ' participantes.',
              style: const TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
        ],
        if (!isAlive && phase != 'finished') ...[
          const SizedBox(height: 12),
          const TurmoraPanel(
            child: Text(
              'Você saiu nesta partida, mas pode continuar assistindo às pistas e às votações. Sem soprar, hein?',
              style: TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
          ),
        ],
        if (phase == 'clues' || phase == 'votes') ...[
          const SizedBox(height: 14),
          _section('Participantes', Icons.groups, [
            for (final player in players)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(
                      player['alive'] == true ? Icons.circle : Icons.person_off,
                      color: player['alive'] == true
                          ? TurmoraColors.mint
                          : TurmoraColors.coral,
                      size: 12,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        player['name'] as String? ?? '',
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (player['clue'] != null)
                      Flexible(
                        child: Text(
                          player['clue'] as String,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            color: TurmoraColors.yellow,
                            fontSize: 12,
                          ),
                        ),
                      )
                    else if (phase == 'clues' && player['alive'] == true)
                      Icon(
                        player['clueSubmitted'] == true
                            ? Icons.check_circle
                            : Icons.hourglass_top,
                        color: player['clueSubmitted'] == true
                            ? TurmoraColors.mint
                            : TurmoraColors.muted,
                        size: 16,
                      ),
                  ],
                ),
              ),
          ]),
        ],
        if ((widget.view['lastVoteTally'] as List? ?? const []).isNotEmpty &&
            phase != 'votes') ...[
          const SizedBox(height: 14),
          _section('Apuração da última votação', Icons.how_to_vote, [
            for (final entry
                in (widget.view['lastVoteTally'] as List).whereType<Map>())
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry['name'] as String? ?? '',
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      (entry['votes'] ?? 0).toString() +
                          ((entry['votes'] ?? 0) == 1 ? ' voto' : ' votos'),
                      style: const TextStyle(
                        color: TurmoraColors.yellow,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
          ]),
        ],
        if (phase == 'votes' && isAlive) ...[
          const SizedBox(height: 14),
          _section('Quem parece estar blefando?', Icons.how_to_vote, [
            if (widget.view['canVote'] == true) ...[
              const Text(
                'Vote em segredo em quem você acha que recebeu a palavra diferente.',
                style: TextStyle(color: TurmoraColors.muted, height: 1.4),
              ),
              const SizedBox(height: 9),
              for (final player in candidates)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TurmoraOutlineButton(
                    label: player['name'] as String? ?? '',
                    icon: Icons.person_search,
                    onPressed: () => widget.onAction({
                      'kind': 'vote',
                      'targetId': player['id'],
                    }),
                  ),
                ),
            ] else
              Text(
                'Seu voto foi registrado em segredo. Já votaram ' +
                    (widget.view['votesSubmitted'] ?? 0).toString() +
                    ' de ' +
                    (widget.view['aliveCount'] ?? 0).toString() +
                    '.',
                style: const TextStyle(color: TurmoraColors.muted, height: 1.4),
              ),
          ]),
        ],
        if (phase == 'guess' && widget.view['canGuess'] == true) ...[
          const SizedBox(height: 14),
          _section('Última chance', Icons.psychology_alt, [
            const Text(
              'O grupo descobriu quem você é. Tente adivinhar a palavra recebida pelos demais.',
              style: TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _guessController,
              decoration: const InputDecoration(
                hintText: 'Qual era a palavra do grupo?',
              ),
            ),
            const SizedBox(height: 10),
            TurmoraActionButton(
              label: 'Arriscar a palavra',
              icon: Icons.lightbulb,
              onPressed: () {
                final text = _guessController.text.trim();
                if (text.isEmpty) return;
                widget.onAction({'kind': 'guess', 'text': text});
                _guessController.clear();
              },
            ),
          ]),
        ],
        if (phase == 'guess' && widget.view['canGuess'] != true)
          const TurmoraPanel(
            child: Text(
              'O infiltrado tem uma última chance de adivinhar a palavra do grupo.',
              style: TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
          ),
        if (phase == 'finished') ...[
          const SizedBox(height: 14),
          TurmoraPanel(
            child: Column(
              children: [
                Icon(
                  widget.view['winner'] == 'grupo' ? Icons.groups : Icons.masks,
                  color: TurmoraColors.yellow,
                  size: 42,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.view['winner'] == 'grupo'
                      ? 'O grupo venceu!'
                      : 'O infiltrado venceu!',
                  style: const TextStyle(
                    color: TurmoraColors.yellow,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.view['result'] as String? ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Palavra do grupo: ' +
                      (widget.view['groupWord'] ?? '').toString() +
                      '\n' +
                      'Palavra do infiltrado: ' +
                      (widget.view['infiltratorWord'] ?? '').toString() +
                      '\n' +
                      'Infiltrado: ' +
                      (widget.view['infiltratorName'] ?? '').toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    height: 1.5,
                  ),
                ),
                if (widget.view['isHost'] == true) ...[
                  const SizedBox(height: 14),
                  TurmoraActionButton(
                    label: 'Jogar novamente',
                    icon: Icons.replay,
                    onPressed: () => widget.onAction({'kind': 'jogar_de_novo'}),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (widget.view['result'] != null && phase != 'finished')
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              widget.view['result'] as String,
              style: const TextStyle(color: TurmoraColors.yellow, height: 1.4),
            ),
          ),
      ],
    );
  }
}

class ContagemSilenciosaView extends StatelessWidget {
  const ContagemSilenciosaView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  Widget build(BuildContext context) {
    final count = view['count'] as int? ?? 0;
    final target = view['target'] as int? ?? 12;
    final level = view['level'] as int? ?? 1;
    final best = view['best'] as int? ?? 0;
    final finished = view['phase'] == 'finished';
    final youCountedLast = view['youCountedLast'] == true;
    final nearEnd = !finished && target - count <= 3 && count > 0;
    final progress = target == 0 ? 0.0 : (count / target).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Contagem Silenciosa',
          style: TextStyle(
            color: TurmoraColors.paper,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Nível ' +
              level.toString() +
              ' · contem até ' +
              target.toString() +
              ' sem combinar a ordem',
          style: const TextStyle(
            color: TurmoraColors.muted,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        TurmoraPanel(
          child: Column(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: Tween<double>(begin: 0.6, end: 1).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutBack,
                    ),
                  ),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: Text(
                  count.toString(),
                  key: ValueKey(count),
                  style: TextStyle(
                    color: nearEnd ? TurmoraColors.coral : TurmoraColors.yellow,
                    fontSize: 72,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                'de ' + target.toString(),
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 13),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 10,
                    backgroundColor: Colors.white12,
                    color: nearEnd ? TurmoraColors.coral : TurmoraColors.mint,
                  ),
                ),
              ),
              if (nearEnd) ...[
                const SizedBox(height: 10),
                const Text(
                  'Quase lá. Respirem e sintam o ritmo da turma.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: TurmoraColors.coral,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          child: Text(
            view['message'] as String? ?? '',
            key: ValueKey(view['message'] as String? ?? ''),
            textAlign: TextAlign.center,
            style: const TextStyle(color: TurmoraColors.paper, height: 1.4),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tropeços da turma: ' +
              (view['failures'] ?? 0).toString() +
              (best > 0 ? ' · recorde da sessão: ' + best.toString() : ''),
          textAlign: TextAlign.center,
          style: const TextStyle(color: TurmoraColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 18),
        if (!finished)
          TurmoraActionButton(
            label: youCountedLast
                ? 'Você contou o ' +
                      count.toString() +
                      ' — aguarde outra pessoa'
                : 'Enviar ' + (view['nextNumber'] ?? count + 1).toString(),
            icon: youCountedLast ? Icons.hourglass_top : Icons.touch_app,
            onPressed: youCountedLast
                ? null
                : () => onAction({
                    'kind': 'next_number',
                    'number': view['nextNumber'] ?? count + 1,
                  }),
          )
        else
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutBack,
            builder: (context, value, child) => Opacity(
              opacity: value.clamp(0.0, 1.0),
              child: Transform.scale(scale: 0.92 + 0.08 * value, child: child),
            ),
            child: TurmoraPanel(
              child: Column(
                children: [
                  const Icon(
                    Icons.emoji_events,
                    color: TurmoraColors.yellow,
                    size: 42,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Nível ' + level.toString() + ' concluído em equipe!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TurmoraColors.yellow,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'O próximo nível pede contar até ' +
                        (target + 4).toString() +
                        '.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 13,
                    ),
                  ),
                  if (view['isHost'] == true) ...[
                    const SizedBox(height: 12),
                    TurmoraActionButton(
                      label: 'Subir para o nível ' + (level + 1).toString(),
                      icon: Icons.trending_up,
                      onPressed: () => onAction({'kind': 'jogar_de_novo'}),
                    ),
                  ] else ...[
                    const SizedBox(height: 8),
                    const Text(
                      'O anfitrião pode levar a turma ao próximo nível.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (!finished && view['lastPlayer'] != null) ...[
          const SizedBox(height: 12),
          Text(
            'Último número: ' + (view['lastPlayer'] as String),
            textAlign: TextAlign.center,
            style: const TextStyle(color: TurmoraColors.muted, fontSize: 12),
          ),
        ],
        if (!finished && view['isHost'] == true) ...[
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () => onAction({'kind': 'jogar_de_novo'}),
            icon: const Icon(Icons.replay, size: 16),
            label: const Text('Recomeçar este nível (anfitrião)'),
          ),
        ],
        const SizedBox(height: 12),
        const Text(
          'Se duas pessoas enviarem o mesmo número, a contagem volta ao zero. A mesma pessoa não pode contar duas vezes seguidas: só atenção e sintonia.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: TurmoraColors.muted,
            fontSize: 12,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class HistoriaEmCadeiaView extends StatefulWidget {
  const HistoriaEmCadeiaView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<HistoriaEmCadeiaView> createState() => _HistoriaEmCadeiaViewState();
}

class _HistoriaEmCadeiaViewState extends State<HistoriaEmCadeiaView> {
  final _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final story = _maps(widget.view['story']);
    final finished = widget.view['phase'] == 'finished';
    final yourTurn = widget.view['yourTurn'] == true;
    final turn = widget.view['turn'] as int? ?? 0;
    final maxTurns = widget.view['maxTurns'] as int? ?? 0;
    final opening = widget.view['opening'] as String? ?? '';
    final twist = widget.view['twist'] as String?;
    final isFinalTurn = widget.view['isFinalTurn'] == true;
    final upcoming =
        (widget.view['upcoming'] as List?)?.whereType<String>().toList() ??
        const <String>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'História em Cadeia',
          style: TextStyle(
            color: TurmoraColors.paper,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          finished
              ? 'A história ficou pronta. Leiam em voz alta!'
              : 'Trecho ' +
                    (turn + 1).toString() +
                    ' de ' +
                    maxTurns.toString() +
                    ' · vez de ' +
                    (widget.view['currentPlayer'] ?? 'um participante')
                        .toString(),
          textAlign: TextAlign.center,
          style: const TextStyle(color: TurmoraColors.muted, height: 1.4),
        ),
        if (!finished && maxTurns > 0) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: turn / maxTurns),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 7,
                backgroundColor: Colors.white12,
                color: TurmoraColors.mint,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        TurmoraPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (finished && widget.view['storyTitle'] != null) ...[
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 560),
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) => Opacity(
                    opacity: value.clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, 10 * (1 - value)),
                      child: child,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'A TURMA APRESENTA',
                        style: TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.view['storyTitle'] as String,
                        style: const TextStyle(
                          color: TurmoraColors.yellow,
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (opening.isNotEmpty) ...[
                const Text(
                  'ABERTURA SORTEADA',
                  style: TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  opening,
                  style: const TextStyle(
                    color: TurmoraColors.yellow,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (story.isEmpty && !finished)
                const Text(
                  'Quem abre a história continua daí...',
                  style: TextStyle(color: TurmoraColors.muted, height: 1.4),
                ),
              for (var index = 0; index < story.length; index++)
                TweenAnimationBuilder<double>(
                  key: ValueKey('trecho-$index'),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 460),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) => Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, 12 * (1 - value)),
                      child: child,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          story[index]['name'] as String? ?? '',
                          style: const TextStyle(
                            color: TurmoraColors.mint,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          story[index]['text'] as String? ?? '',
                          style: const TextStyle(
                            color: TurmoraColors.paper,
                            fontSize: 17,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (yourTurn && !finished) ...[
          if (twist != null) ...[
            TurmoraPanel(
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    color: TurmoraColors.yellow,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CARTA SECRETA SÓ PARA VOCÊ',
                          style: TextStyle(
                            color: TurmoraColors.yellow,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          twist,
                          style: const TextStyle(
                            color: TurmoraColors.paper,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            isFinalTurn
                ? 'Último trecho: feche a história com um final que a turma não espera.'
                : 'Continue a história com uma frase ou pequeno trecho — e deixe um gancho para a próxima pessoa.',
            style: const TextStyle(color: TurmoraColors.muted, height: 1.4),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _textController,
            maxLength: 110,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: isFinalTurn
                  ? 'E foi assim que tudo terminou...'
                  : 'O que acontece agora?',
              counterText: '',
            ),
          ),
          const SizedBox(height: 9),
          TurmoraActionButton(
            label: isFinalTurn ? 'Fechar a história' : 'Adicionar à história',
            icon: Icons.edit,
            onPressed: () {
              final text = _textController.text.trim();
              if (text.length < 3) return;
              widget.onAction({'kind': 'story_word', 'text': text});
              _textController.clear();
            },
          ),
        ] else if (!finished)
          TurmoraPanel(
            child: Column(
              children: [
                Text(
                  'Aguarde sua vez. ' +
                      (widget.view['currentPlayer'] ?? 'Alguém').toString() +
                      ' está escrevendo o próximo trecho.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    height: 1.4,
                  ),
                ),
                if (upcoming.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Depois: ' + upcoming.join(' → '),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          )
        else
          TurmoraPanel(
            child: Column(
              children: [
                const Icon(
                  Icons.auto_stories,
                  color: TurmoraColors.yellow,
                  size: 40,
                ),
                const SizedBox(height: 8),
                const Text(
                  'História concluída!',
                  style: TextStyle(
                    color: TurmoraColors.yellow,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (widget.view['isHost'] == true) ...[
                  const SizedBox(height: 12),
                  TurmoraActionButton(
                    label: 'Criar outra história',
                    icon: Icons.replay,
                    onPressed: () => widget.onAction({'kind': 'jogar_de_novo'}),
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  const Text(
                    'O anfitrião pode sortear uma nova abertura.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: TurmoraColors.muted, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

Widget _section(String title, IconData icon, List<Widget> children) {
  return TurmoraPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: TurmoraColors.yellow, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: TurmoraColors.yellow,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...children,
      ],
    ),
  );
}
