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

class CidadeDormeView extends StatelessWidget {
  const CidadeDormeView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  Widget build(BuildContext context) {
    final public = _map(view['public']);
    final players = _maps(public['players']);
    final phase = view['phase'] as String? ?? 'night';
    final role = view['role'] as String? ?? '';
    final log = (public['log'] as List? ?? const []).whereType<String>().toList();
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
    final inbox = (view['inbox'] as List? ?? const []).whereType<String>().toList();
    final aliveCount = players.where((player) => player['alive'] == true).length;
    final nightActors = view['nightActorCount'] as int? ?? 0;
    final nightSubmitted = view['nightSubmittedCount'] as int? ?? 0;
    final voteEligible = view['voteEligibleCount'] as int? ?? 0;
    final voteSubmitted = view['voteSubmittedCount'] as int? ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CityPhaseHero(
          phase: phase,
          round: public['night']?.toString() ?? '1',
        ),
        const SizedBox(height: 15),
        _CityRoleCard(
          role: roleLabels[role] ?? role,
          description: view['description'] as String? ?? '',
          isLadrao: role == 'ladrao',
          allies: (view['allies'] as List? ?? const [])
              .map((id) => players.firstWhere(
                    (player) => player['id'] == id,
                    orElse: () => {'name': 'Jogador'},
                  )['name'].toString())
              .toList(),
        ),
        if (inbox.isNotEmpty) ...[
          const SizedBox(height: 12),
          _CitySection(
            title: 'Recado reservado',
            eyebrow: 'SÓ VOCÊ PODE VER',
            icon: Icons.mail_outline,
            accent: TurmoraColors.mint,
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
          eyebrow: aliveCount.toString() + ' DE ' + players.length.toString() + ' RESTANTES',
          icon: Icons.groups,
          accent: TurmoraColors.blue,
          child: Column(
            children: [
              for (final player in players)
                _CityPlayerTile(
                  name: player['name'] as String? ?? 'Jogador',
                  alive: player['alive'] == true,
                  revealedRole: player['alive'] == true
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
            accent: const Color(0xFFB7A3FF),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (view['nightSubmitted'] == true)
                  const _CityWaitingMessage(
                    icon: Icons.lock_outline,
                    title: 'Sua escolha está guardada',
                    message: 'Aguarde os outros participantes concluírem suas ações.',
                  )
                else if (view['nightActor'] == true && nightOptions.isNotEmpty) ...[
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
                      title: option['targetName'] as String? ?? 'Escolher participante',
                      subtitle: option['label'] as String? ?? 'Ação especial',
                      icon: Icons.visibility_off,
                      accent: const Color(0xFFB7A3FF),
                      onTap: () => onAction({
                        'kind': 'acao_noite',
                        'action': option['action'],
                        'targetId': option['targetId'],
                      }),
                    ),
                ] else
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
                  accent: const Color(0xFFB7A3FF),
                ),
              ],
            ),
          ),
        if (phase == 'day')
          _CitySection(
            title: 'Discussão aberta',
            eyebrow: 'CONVERSEM ENTRE SI',
            icon: Icons.wb_sunny,
            accent: TurmoraColors.yellow,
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
                    onPressed: () => onAction({'kind': 'iniciar_votacao'}),
                  ),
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
            accent: TurmoraColors.coral,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (view['canVote'] == true) ...[
                  const Text(
                    'Escolha uma pessoa. Seu voto só será revelado quando a votação terminar.',
                    style: TextStyle(
                      color: TurmoraColors.muted,
                      height: 1.4,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final target in voteTargets)
                    _CityChoiceButton(
                      title: target['name'] as String? ?? 'Participante',
                      subtitle: 'Registrar voto',
                      icon: Icons.person_remove_alt_1,
                      accent: TurmoraColors.coral,
                      onTap: () => onAction({
                        'kind': 'voto',
                        'targetId': target['id'],
                      }),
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
                  accent: TurmoraColors.coral,
                ),
              ],
            ),
          ),
        if (phase == 'hunterReaction')
          _CitySection(
            title: 'Último movimento',
            eyebrow: 'AÇÃO DO CAÇADOR',
            icon: Icons.bolt,
            accent: TurmoraColors.yellow,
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
                      subtitle: 'Escolher como alvo',
                      icon: Icons.bolt,
                      accent: TurmoraColors.yellow,
                      onTap: () => onAction({
                        'kind': 'tiro_cacador',
                        'targetId': target['id'],
                      }),
                    ),
                  const SizedBox(height: 5),
                  TurmoraOutlineButton(
                    label: 'Não levar ninguém',
                    icon: Icons.check,
                    onPressed: () => onAction({'kind': 'tiro_cacador'}),
                  ),
                ] else
                  const _CityWaitingMessage(
                    icon: Icons.hourglass_empty,
                    title: 'Ação em andamento',
                    message: 'A última escolha do Caçador está sendo resolvida.',
                  ),
              ],
            ),
          ),
        if (phase == 'ended') ...[
          const SizedBox(height: 12),
          _CitySection(
            title: 'Fim da partida',
            eyebrow: 'RESULTADO FINAL',
            icon: Icons.emoji_events,
            accent: TurmoraColors.yellow,
            child: Column(
              children: [
                Icon(
                  Icons.emoji_events,
                  color: TurmoraColors.yellow,
                  size: 52,
                ),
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

class _CityPhaseHero extends StatelessWidget {
  const _CityPhaseHero({required this.phase, required this.round});

  final String phase;
  final String round;

  @override
  Widget build(BuildContext context) {
    final night = phase == 'night';
    final voting = phase == 'voting';
    final ended = phase == 'ended';
    final accent = night
        ? const Color(0xFFB7A3FF)
        : voting
            ? TurmoraColors.coral
            : ended
                ? TurmoraColors.yellow
                : TurmoraColors.mint;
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

    return Container(
      padding: const EdgeInsets.fromLTRB(19, 18, 16, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF29204F), Color(0xFF17142F)],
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
          Container(
            width: 70,
            height: 82,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: accent.withValues(alpha: 0.26)),
            ),
            child: Icon(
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
              size: 39,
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
  });

  final String role;
  final String description;
  final bool isLadrao;
  final List<String> allies;

  @override
  Widget build(BuildContext context) {
    final accent = isLadrao ? TurmoraColors.coral : TurmoraColors.mint;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF30264F),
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
                  role.isEmpty ? 'Aguardando distribuição' : role,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (description.isNotEmpty) ...[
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
                if (allies.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  Text(
                    'Aliados: ' + allies.join(', '),
                    style: const TextStyle(
                      color: TurmoraColors.coral,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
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
        color: const Color(0xE91F193B),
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
    final accent = alive ? TurmoraColors.mint : TurmoraColors.coral;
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
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: accent.withValues(alpha: 0.3)),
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
                Icon(Icons.chevron_right, color: accent, size: 14),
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
        Icon(icon, color: TurmoraColors.mint, size: 22),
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
    final fraction = total <= 0 ? 0.0 : (current / total).clamp(0.0, 1.0).toDouble();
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
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 7,
            backgroundColor: Colors.white.withValues(alpha: 0.09),
            valueColor: AlwaysStoppedAnimation<Color>(accent),
          ),
        ),
      ],
    );
  }
}

class InfiltradoView extends StatefulWidget {
  const InfiltradoView({
    super.key,
    required this.view,
    required this.onAction,
  });

  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  State<InfiltradoView> createState() => _InfiltradoViewState();
}

class _InfiltradoViewState extends State<InfiltradoView> {
  final _clueController = TextEditingController();
  final _guessController = TextEditingController();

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
              ? 'Fim da rodada'
              : 'Infiltrado · Rodada ' + (widget.view['round'] ?? 1).toString(),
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
              Text(
                widget.view['isInfiltrator'] == true
                    ? 'Sua palavra secreta · cuidado para não se revelar'
                    : 'Sua palavra secreta',
                style: const TextStyle(
                  color: TurmoraColors.yellow,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.view['word'] as String? ?? '',
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                widget.view['isInfiltrator'] == true
                    ? 'Sua palavra é parecida com a do grupo. Descubra a palavra deles sem ser descoberto.'
                    : 'Todos do grupo receberam a mesma palavra. Há uma pessoa com uma palavra diferente.',
                style: const TextStyle(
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
              'Dê uma pista curta sem falar a palavra secreta.',
              style: TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _clueController,
              maxLength: 70,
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
            const Text(
              'Sua pista foi enviada. Aguarde os outros participantes.',
              style: TextStyle(color: TurmoraColors.muted),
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
                      Text(
                        player['clue'] as String,
                        style: const TextStyle(
                          color: TurmoraColors.yellow,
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
              const Text(
                'Seu voto foi registrado. Aguarde a decisão do grupo.',
                style: TextStyle(color: TurmoraColors.muted),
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
              decoration: const InputDecoration(hintText: 'Qual era a palavra do grupo?'),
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
                  widget.view['winner'] == 'grupo'
                      ? Icons.groups
                      : Icons.masks,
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
                  style: const TextStyle(color: TurmoraColors.paper, height: 1.4),
                ),
                const SizedBox(height: 12),
                Text(
                  'Palavra do grupo: ' + (widget.view['groupWord'] ?? '').toString() + '\n' +
                  'Palavra do infiltrado: ' + (widget.view['infiltratorWord'] ?? '').toString() + '\n' +
                  'Infiltrado: ' + (widget.view['infiltratorName'] ?? '').toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: TurmoraColors.muted, height: 1.5),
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
    final finished = view['phase'] == 'finished';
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
        const SizedBox(height: 10),
        TurmoraPanel(
          child: Column(
            children: [
              Text(
                count.toString(),
                style: const TextStyle(
                  color: TurmoraColors.yellow,
                  fontSize: 72,
                  fontWeight: FontWeight.w900,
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
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: Colors.white12,
                  color: TurmoraColors.mint,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          view['message'] as String? ?? '',
          textAlign: TextAlign.center,
          style: const TextStyle(color: TurmoraColors.paper, height: 1.4),
        ),
        const SizedBox(height: 12),
        Text(
          'Erros da turma: ' + (view['failures'] ?? 0).toString(),
          textAlign: TextAlign.center,
          style: const TextStyle(color: TurmoraColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 18),
        if (!finished)
          TurmoraActionButton(
            label: 'Enviar ' + (view['nextNumber'] ?? count + 1).toString(),
            icon: Icons.touch_app,
            onPressed: () => onAction({
              'kind': 'next_number',
              'number': view['nextNumber'] ?? count + 1,
            }),
          )
        else
          TurmoraPanel(
            child: Column(
              children: [
                const Icon(Icons.emoji_events, color: TurmoraColors.yellow, size: 42),
                const SizedBox(height: 8),
                const Text(
                  'Desafio concluído em equipe!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: TurmoraColors.yellow,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
                if (view['isHost'] == true) ...[
                  const SizedBox(height: 12),
                  TurmoraActionButton(
                    label: 'Tentar novamente',
                    icon: Icons.replay,
                    onPressed: () => onAction({'kind': 'jogar_de_novo'}),
                  ),
                ],
              ],
            ),
          ),
        if (view['lastPlayer'] != null) ...[
          const SizedBox(height: 12),
          Text(
            'Último número: ' + (view['lastPlayer'] as String),
            textAlign: TextAlign.center,
            style: const TextStyle(color: TurmoraColors.muted, fontSize: 12),
          ),
        ],
        const SizedBox(height: 12),
        const Text(
          'Cada número precisa ser enviado por uma pessoa diferente da anterior. Sem combinar a ordem: só atenção e sintonia.',
          textAlign: TextAlign.center,
          style: TextStyle(color: TurmoraColors.muted, fontSize: 12, height: 1.4),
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
              ? 'A história ficou pronta.'
              : 'Vez de ' + (widget.view['currentPlayer'] ?? 'um participante').toString() +
                  ' · ' + (widget.view['turn'] ?? 0).toString() +
                  '/' + (widget.view['maxTurns'] ?? 0).toString(),
          textAlign: TextAlign.center,
          style: const TextStyle(color: TurmoraColors.muted, height: 1.4),
        ),
        const SizedBox(height: 12),
        TurmoraPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (story.isEmpty)
                const Text(
                  'Era uma vez...',
                  style: TextStyle(
                    color: TurmoraColors.yellow,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              for (final entry in story)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry['name'] as String? ?? '',
                        style: const TextStyle(
                          color: TurmoraColors.mint,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry['text'] as String? ?? '',
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 17,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (yourTurn && !finished) ...[
          const Text(
            'Continue a história com uma frase ou pequeno trecho. Sua contribuição será exibida para todo mundo.',
            style: TextStyle(color: TurmoraColors.muted, height: 1.4),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _textController,
            maxLength: 90,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'O que acontece agora?',
              counterText: '',
            ),
          ),
          const SizedBox(height: 9),
          TurmoraActionButton(
            label: 'Adicionar à história',
            icon: Icons.edit,
            onPressed: () {
              final text = _textController.text.trim();
              if (text.isEmpty) return;
              widget.onAction({'kind': 'story_word', 'text': text});
              _textController.clear();
            },
          ),
        ] else if (!finished)
          const TurmoraPanel(
            child: Text(
              'Aguarde sua vez. Você verá cada contribuição assim que ela for enviada.',
              textAlign: TextAlign.center,
              style: TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
          )
        else
          TurmoraPanel(
            child: Column(
              children: [
                const Icon(Icons.auto_stories, color: TurmoraColors.yellow, size: 40),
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


class DueloDePreferenciasView extends StatelessWidget {
  const DueloDePreferenciasView({super.key, required this.view, required this.onAction});
  final Map<String, Object?> view;
  final void Function(Map<String, Object?>) onAction;

  @override
  Widget build(BuildContext context) {
    final players = _maps(view['players']);
    final options = _maps(view['options']);
    final phase = view['phase'] as String? ?? 'choose';
    final winner = view['winner'] as String?;
    final round = view['round'] as int? ?? 1;
    final submitted = view['submittedCount'] as int? ?? 0;
    final continued = view['continuedCount'] as int? ?? 0;
    final matched = view['matched'] == true;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(23),
          gradient: const LinearGradient(colors: [Color(0xFF4C1E72), Color(0xFF22204E)]),
          border: Border.all(color: TurmoraColors.coral.withValues(alpha: 0.5)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('DUELO 1 CONTRA 1', style: TextStyle(color: TurmoraColors.yellow,
            fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
          const SizedBox(height: 10),
          Text(phase == 'finished' ? 'Duelo encerrado!' : (view['topic'] as String? ?? 'Duelo'),
            style: const TextStyle(color: TurmoraColors.paper, fontSize: 25, fontWeight: FontWeight.w900)),
          if (phase != 'finished') ...[
            Text('RODADA $round DE 5', style: const TextStyle(color: TurmoraColors.muted,
              fontSize: 11, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(view['question'] as String? ?? '',
              style: const TextStyle(color: TurmoraColors.paper, fontSize: 14)),
          ],
        ]),
      ),
      const SizedBox(height: 13),
      Row(children: [
        for (var i = 0; i < players.length; i++) ...[
          Expanded(child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: TurmoraColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: i == 0 ? TurmoraColors.mint : TurmoraColors.blue)),
            child: Column(children: [
              Text(players[i]['name'] as String? ?? 'Jogador', maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: TurmoraColors.paper, fontSize: 12, fontWeight: FontWeight.w800)),
              Text((players[i]['score'] ?? 0).toString(),
                style: TextStyle(color: i == 0 ? TurmoraColors.mint : TurmoraColors.blue,
                  fontSize: 28, fontWeight: FontWeight.w900)),
              if (phase == 'result')
                Text((players[i]['choice'] == 'a'
                    ? options.firstWhere((o) => o['id'] == 'a', orElse: () => {'label':'A'})['label']
                    : options.firstWhere((o) => o['id'] == 'b', orElse: () => {'label':'B'})['label']).toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: TurmoraColors.muted, fontSize: 10)),
            ]),
          )),
          if (i == 0) const SizedBox(width: 9),
        ],
      ]),
      const SizedBox(height: 14),
      if (phase == 'choose') ...[
        if (view['canChoose'] == true) ...[
          const Text('Escolha em segredo. A resposta só aparece quando os dois decidirem.',
            style: TextStyle(color: TurmoraColors.muted, fontSize: 12, height: 1.4)),
          const SizedBox(height: 10),
          for (final option in options)
            Padding(padding: const EdgeInsets.only(bottom: 10),
              child: Material(color: TurmoraColors.surface, borderRadius: BorderRadius.circular(18),
                child: InkWell(borderRadius: BorderRadius.circular(18),
                  onTap: () => onAction({'kind':'escolher','choice':option['id']}),
                  child: Container(padding: const EdgeInsets.all(19),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: option['id'] == 'a' ? TurmoraColors.mint : TurmoraColors.coral)),
                    child: Row(children: [
                      Expanded(child: Text(option['label'] as String? ?? '',
                        style: const TextStyle(color: TurmoraColors.paper, fontSize: 17, fontWeight: FontWeight.w900))),
                      const Icon(Icons.arrow_forward, color: TurmoraColors.yellow),
                    ]),
                  ),
                ),
              ),
            ),
        ] else
          const _CityWaitingMessage(icon: Icons.lock_clock, title: 'Escolha registrada',
            message: 'Aguarde o outro jogador decidir para revelar as respostas.'),
        _CityProgress(label: 'Escolhas recebidas', current: submitted, total: 2, accent: TurmoraColors.mint),
      ],
      if (phase == 'result')
        _CitySection(
          title: matched ? 'Vocês combinaram!' : 'Respostas diferentes',
          eyebrow: matched ? '+1 PONTO PARA CADA UM' : 'SEM PONTOS NESTA RODADA',
          icon: matched ? Icons.favorite : Icons.bolt,
          accent: matched ? TurmoraColors.mint : TurmoraColors.yellow,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(matched ? 'Pensaram igual. Os dois ganharam um ponto!'
              : 'As escolhas foram diferentes. Tentem combinar na próxima.',
              style: const TextStyle(color: TurmoraColors.paper, fontSize: 13, height: 1.4)),
            const SizedBox(height: 12),
            if (view['canContinue'] == true)
              TurmoraActionButton(label: 'Próxima rodada', icon: Icons.arrow_forward,
                onPressed: () => onAction({'kind':'continuar'}))
            else
              const _CityWaitingMessage(icon: Icons.hourglass_empty, title: 'Aguardando o outro jogador',
                message: 'A próxima rodada começa quando ambos confirmarem.'),
            const SizedBox(height: 10),
            _CityProgress(label: 'Prontos para continuar', current: continued, total: 2, accent: TurmoraColors.blue),
          ]),
        ),
      if (phase == 'finished')
        _CitySection(
          title: winner == 'empate' ? 'Empate!' : 'Duelo encerrado',
          eyebrow: 'PLACAR FINAL',
          icon: Icons.emoji_events,
          accent: TurmoraColors.yellow,
          child: Column(children: [
            const Icon(Icons.emoji_events, color: TurmoraColors.yellow, size: 48),
            const SizedBox(height: 8),
            Text(winner == 'empate' ? 'Os dois terminaram iguais!'
              : 'Vitória de ' + players.firstWhere((p) => p['id'] == winner, orElse: () => {'name':'um jogador'})['name'].toString() + '!',
              textAlign: TextAlign.center,
              style: const TextStyle(color: TurmoraColors.paper, fontSize: 17, fontWeight: FontWeight.w900)),
            if (view['isHost'] == true) ...[
              const SizedBox(height: 14),
              TurmoraActionButton(label: 'Jogar novamente', icon: Icons.refresh,
                onPressed: () => onAction({'kind':'jogar_de_novo'})),
            ],
          ]),
        ),
    ]);
  }
}
