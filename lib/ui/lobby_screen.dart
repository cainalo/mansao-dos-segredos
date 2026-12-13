/// Lobby compartilhado da Turmora e visão de demonstração.
library;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';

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

  Widget _status(String label, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final players = (lobby['players'] as List? ?? const [])
        .whereType<Map>()
        .map((player) => player.map((key, value) => MapEntry(key.toString(), value)))
        .toList();
    final canStart = lobby['canStart'] == true;
    final minPlayers = lobby['minPlayers'] as int? ?? 2;
    final connected = players.where((player) => player['connected'] == true).length;
    Map<String, Object?>? me;
    for (final player in players) {
      if (player['id'] == myPlayerId) me = player;
    }
    final iAmReady = me?['ready'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Jogadores na sala',
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontWeight: FontWeight.w900,
            fontSize: 17,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          '$connected de ${lobby['maxPlayers'] ?? 12} conectados',
          style: const TextStyle(color: TurmoraColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        for (final player in players)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TurmoraPanel(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    player['isHost'] == true ? Icons.workspace_premium : Icons.person,
                    size: 20,
                    color: player['isHost'] == true
                        ? TurmoraColors.yellow
                        : TurmoraColors.blue,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${player['name']}'
                      '${player['id'] == myPlayerId ? ' (você)' : ''}'
                      '${player['isHost'] == true ? ' · anfitrião' : ''}',
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (player['connected'] != true)
                    _status('desconectado', TurmoraColors.coral)
                  else if (player['ready'] == true)
                    _status('pronto', TurmoraColors.mint, icon: Icons.check)
                  else
                    _status('aguardando', TurmoraColors.muted),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (!isHost && onReadyChanged != null)
          TurmoraActionButton(
            label: iAmReady ? 'Desfazer prontidão' : 'Estou pronto',
            icon: Icons.check_circle,
            onPressed: () => onReadyChanged!(!iAmReady),
          ),
        if (isHost) ...[
          Text(
            canStart
                ? 'Todo mundo pronto. A partida pode começar.'
                : 'Aguarde pelo menos $minPlayers jogadores conectados e todos prontos.',
            style: const TextStyle(color: TurmoraColors.muted, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 12),
          TurmoraActionButton(
            label: 'Começar a partida',
            icon: Icons.play_arrow,
            onPressed: canStart ? onStart : null,
          ),
        ],
      ],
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
    final placar = (view['placar'] as List? ?? const [])
        .whereType<Map>()
        .map((player) => player.map((key, value) => MapEntry(key.toString(), value)))
        .toList()
      ..sort(
        (a, b) => (b['toques'] as int? ?? 0).compareTo(a['toques'] as int? ?? 0),
      );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Sala sincronizada!',
          style: TextStyle(color: TurmoraColors.paper, fontSize: 26, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        const Text(
          'Este é um teste de conexão. Toque no botão e veja o placar mudar em todos os celulares.',
          style: TextStyle(color: TurmoraColors.muted, height: 1.45, fontSize: 14),
        ),
        const SizedBox(height: 16),
        TurmoraPanel(
          child: Column(
            children: [
              for (final entry in placar)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${entry['nome']}',
                          style: const TextStyle(
                            color: TurmoraColors.paper,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _scorePill('${entry['toques']} toques'),
                    ],
                  ),
                ),
              if (view['ultimoToqueDe'] != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Último toque: ${view['ultimoToqueDe']}',
                  style: const TextStyle(color: TurmoraColors.muted, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        TurmoraActionButton(
          label: 'Toque! (${view['seusToques'] ?? 0})',
          icon: Icons.touch_app,
          onPressed: onTap,
        ),
      ],
    );
  }

  Widget _scorePill(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: TurmoraColors.yellow.withValues(alpha: 0.14),
          border: Border.all(color: TurmoraColors.yellow.withValues(alpha: 0.45)),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: TurmoraColors.yellow,
            fontWeight: FontWeight.w800,
            fontSize: 11,
          ),
        ),
      );
}
