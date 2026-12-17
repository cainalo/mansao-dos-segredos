/// Lobby compartilhado da Turmora e visão de demonstração.
library;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'host_presenter.dart';
import 'motion.dart';

class LobbyView extends StatelessWidget {
  const LobbyView({
    super.key,
    required this.lobby,
    required this.myPlayerId,
    required this.isHost,
    this.onReadyChanged,
    this.onStart,
  });

  final Map<String, Object?> lobby;
  final String? myPlayerId;
  final bool isHost;
  final ValueChanged<bool>? onReadyChanged;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final players = (lobby['players'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (player) =>
              player.map((key, value) => MapEntry(key.toString(), value)),
        )
        .toList();
    final canStart = lobby['canStart'] == true;
    final minPlayers = lobby['minPlayers'] as int? ?? 2;
    final maxPlayers = lobby['maxPlayers'] as int? ?? 12;
    final connected = players
        .where((player) => player['connected'] == true)
        .length;
    final ready = players
        .where(
          (player) => player['connected'] == true && player['ready'] == true,
        )
        .length;
    Map<String, Object?>? me;
    for (final player in players) {
      if (player['id'] == myPlayerId) me = player;
    }
    final iAmReady = me?['ready'] == true;
    final countFraction = maxPlayers <= 0
        ? 0.0
        : (connected / maxPlayers).clamp(0.0, 1.0).toDouble();

    // O Turi conduz a espera: a fala muda com o estado da sala e a
    // troca anima sem interromper quem está confirmando presença.
    final hostMoment = canStart
        ? HostMoment.todosProntos
        : connected < minPlayers
        ? HostMoment.espera
        : HostMoment.quaseLa;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSwitcher(
          duration: TurmoraMotion.swap,
          switchInCurve: TurmoraMotion.curve,
          switchOutCurve: TurmoraMotion.curveIn,
          child: HostSpeechCard(
            key: ValueKey<HostMoment>(hostMoment),
            line: HostLines.forMoment(hostMoment, seed: connected),
            mood: hostMoodForMoment(hostMoment),
            compact: true,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2A2451), Color(0xFF1A1938)],
            ),
            border: Border.all(
              color: TurmoraColors.blue.withValues(alpha: 0.38),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: TurmoraColors.blue.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.groups,
                      color: TurmoraColors.blue,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sala de espera',
                          style: TextStyle(
                            color: TurmoraColors.paper,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Seu grupo está se reunindo',
                          style: TextStyle(
                            color: TurmoraColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: TurmoraColors.mint.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: TurmoraColors.mint.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TurmoraPulseDot(color: TurmoraColors.mint, size: 6),
                        SizedBox(width: 6),
                        Text(
                          'AO VIVO',
                          style: TextStyle(
                            color: TurmoraColors.mint,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  TurmoraAnimatedNumber(
                    value: connected,
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 31,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 5, bottom: 3),
                    child: Text(
                      'de $maxPlayers jogadores',
                      style: const TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TurmoraAnimatedNumber(
                    value: ready,
                    suffix: ' prontos',
                    style: const TextStyle(
                      color: TurmoraColors.mint,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: countFraction),
                  duration: TurmoraMotion.swap,
                  curve: TurmoraMotion.curve,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      TurmoraColors.blue,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 17),
        Row(
          children: [
            const Expanded(
              child: Text(
                'PARTICIPANTES',
                style: TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            Text(
              '$minPlayers MÍNIMO',
              style: const TextStyle(
                color: TurmoraColors.muted,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.9,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var index = 0; index < players.length; index++)
          _LobbyPlayerTile(
            key: ValueKey<Object?>(players[index]['id'] ?? 'jogador-$index'),
            player: players[index],
            isMe: players[index]['id'] == myPlayerId,
            index: index,
          ),
        if (connected <= 1)
          TurmoraEntrance(
            index: 1,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.035),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
              ),
              child: const Row(
                children: [
                  TurmoraPulseDot(color: TurmoraColors.yellow, size: 7),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Aguardando amigos entrarem pelo QR code…',
                      style: TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 10),
        if (!isHost && onReadyChanged != null)
          _LobbyReadyButton(
            ready: iAmReady,
            onTap: () => onReadyChanged!(!iAmReady),
          ),
        if (isHost) ...[
          AnimatedContainer(
            duration: TurmoraMotion.swap,
            curve: TurmoraMotion.curve,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            decoration: BoxDecoration(
              color: canStart
                  ? TurmoraColors.mint.withValues(alpha: 0.09)
                  : Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: canStart
                    ? TurmoraColors.mint.withValues(alpha: 0.35)
                    : TurmoraColors.border,
              ),
            ),
            child: Text(
              canStart
                  ? 'Todos prontos. A mesa está preparada.'
                  : 'A partida começa quando houver pelo menos $minPlayers jogadores conectados e todos estiverem prontos.',
              style: const TextStyle(
                color: TurmoraColors.muted,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 11),
          TurmoraActionButton(
            label: canStart ? 'Começar a partida' : 'Aguardando participantes',
            icon: Icons.play_arrow,
            onPressed: canStart ? onStart : null,
          ),
        ],
      ],
    );
  }
}

class _LobbyPlayerTile extends StatelessWidget {
  const _LobbyPlayerTile({
    super.key,
    required this.player,
    required this.isMe,
    required this.index,
  });

  final Map<String, Object?> player;
  final bool isMe;
  final int index;

  @override
  Widget build(BuildContext context) {
    final name = player['name'] as String? ?? 'Jogador';
    final connected = player['connected'] == true;
    final ready = player['ready'] == true;
    final isHost = player['isHost'] == true;
    final color = !connected
        ? TurmoraColors.coral
        : ready
        ? TurmoraColors.mint
        : isHost
        ? TurmoraColors.yellow
        : TurmoraColors.blue;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return TurmoraEntrance(
      index: index,
      offsetY: 14,
      child: AnimatedContainer(
        duration: TurmoraMotion.swap,
        curve: TurmoraMotion.curve,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: ready && connected
              ? TurmoraColors.mint.withValues(alpha: 0.09)
              : Colors.white.withValues(alpha: isMe ? 0.085 : 0.045),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: isMe
                ? TurmoraColors.yellow.withValues(alpha: 0.45)
                : Colors.white.withValues(alpha: 0.07),
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: TurmoraMotion.swap,
              curve: TurmoraMotion.curve,
              width: 39,
              height: 39,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withValues(
                    alpha: ready && connected ? 0.75 : 0.0,
                  ),
                  width: 1.6,
                ),
              ),
              child: Text(
                initial,
                style: TextStyle(
                  color: color,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$name${isMe ? ' (você)' : ''}',
                    style: const TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isHost ? 'ANFITRIÃO' : 'JOGADOR ${index + 1}',
                    style: TextStyle(
                      color: color,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: TurmoraMotion.swap,
              curve: TurmoraMotion.curve,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(99),
              ),
              child: AnimatedSwitcher(
                duration: TurmoraMotion.micro,
                child: Row(
                  key: ValueKey<String>(
                    !connected
                        ? 'offline'
                        : ready
                        ? 'pronto'
                        : 'aguardando',
                  ),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (ready && connected) ...[
                      Icon(Icons.check_rounded, size: 11, color: color),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      !connected
                          ? 'OFFLINE'
                          : ready
                          ? 'PRONTO'
                          : 'AGUARDANDO',
                      style: TextStyle(
                        color: color,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LobbyReadyButton extends StatelessWidget {
  const _LobbyReadyButton({required this.ready, required this.onTap});

  final bool ready;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = ready ? TurmoraColors.mint : TurmoraColors.yellow;
    return TurmoraPressable(
      child: AnimatedContainer(
        duration: TurmoraMotion.swap,
        curve: TurmoraMotion.curve,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 57,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedSwitcher(
                    duration: TurmoraMotion.micro,
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Icon(
                      ready ? Icons.check_circle : Icons.pan_tool_alt,
                      key: ValueKey<bool>(ready),
                      color: TurmoraColors.ink,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Text(
                    ready ? 'Estou pronto!' : 'Confirmar presença',
                    style: const TextStyle(
                      color: TurmoraColors.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Visão de demonstração para verificar que os celulares estão sincronizados.
class DemoGameView extends StatelessWidget {
  const DemoGameView({super.key, required this.view, required this.onTap});

  final Map<String, Object?> view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final placar =
        (view['placar'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (player) =>
                  player.map((key, value) => MapEntry(key.toString(), value)),
            )
            .toList()
          ..sort(
            (a, b) =>
                (b['toques'] as int? ?? 0).compareTo(a['toques'] as int? ?? 0),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Sala sincronizada!',
          style: TextStyle(
            color: TurmoraColors.paper,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Este é um teste de conexão. Toque no botão e veja o placar mudar em todos os celulares.',
          style: TextStyle(
            color: TurmoraColors.muted,
            height: 1.45,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 16),
        // Exemplo completo da API pública: placar de auditório do Turi.
        HostScoreboard(
          entries: [
            for (final entry in placar)
              HostScoreEntry(
                name: '${entry['nome']}',
                score: entry['toques'] as int? ?? 0,
              ),
          ],
          unit: 'toques',
        ),
        if (view['ultimoToqueDe'] != null) ...[
          const SizedBox(height: 10),
          Text(
            'Último toque: ${view['ultimoToqueDe']}',
            style: const TextStyle(color: TurmoraColors.muted, fontSize: 12),
          ),
        ],
        const SizedBox(height: 16),
        TurmoraActionButton(
          label: 'Toque! (${view['seusToques'] ?? 0})',
          icon: Icons.touch_app,
          onPressed: onTap,
        ),
      ],
    );
  }
}
