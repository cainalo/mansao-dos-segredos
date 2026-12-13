/// Lobby compartilhado da sala multiplayer e visão de demonstração.
///
/// Usado tanto pela tela do anfitrião quanto pela do convidado: lista de
/// jogadores em tempo real, prontidão e início da partida. Quando um jogo
/// de verdade for ligado à sala, a visão dele substitui [DemoGameView].
library;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Lista de jogadores da sala a partir do JSON do lobby.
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
        .map((p) => p.map((k, v) => MapEntry(k.toString(), v)))
        .toList();
    final canStart = lobby['canStart'] == true;
    final minPlayers = lobby['minPlayers'] as int? ?? 2;
    final connected = players.where((p) => p['connected'] == true).length;
    Map<String, Object?>? me;
    for (final player in players) {
      if (player['id'] == myPlayerId) me = player;
    }
    final iAmReady = me?['ready'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          'Jogadores na sala ($connected de ${lobby['maxPlayers'] ?? 12})',
          icon: Icons.groups,
        ),
        const SizedBox(height: 10),
        for (final player in players)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              radius: MansaoRadius.tile,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    player['isHost'] == true
                        ? Icons.workspace_premium
                        : Icons.person,
                    size: 20,
                    color: MansaoColors.goldLight,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${player['name']}'
                      '${player['id'] == myPlayerId ? ' (você)' : ''}'
                      '${player['isHost'] == true ? ' · anfitrião' : ''}',
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 16,
                        color: MansaoColors.ivory,
                      ),
                    ),
                  ),
                  if (player['connected'] != true)
                    const GlassPill(label: 'desconectado')
                  else if (player['ready'] == true)
                    const GlassPill(
                      label: 'pronto',
                      icon: Icons.check,
                      accent: true,
                    )
                  else
                    const GlassPill(label: 'aguardando'),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (!isHost && onReadyChanged != null)
          PrimaryButton(
            label: iAmReady ? 'Pronto! Toque para desfazer' : 'Estou pronto',
            icon: Icons.check_circle,
            onPressed: () => onReadyChanged!(!iAmReady),
          ),
        if (isHost) ...[
          BodyText(
            canStart
                ? 'Todo mundo pronto. Pode começar!'
                : 'Espere pelo menos $minPlayers jogadores conectados e '
                      'todos prontos para começar.',
            muted: true,
            size: 14.5,
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: 'Começar a partida',
            icon: Icons.play_arrow,
            onPressed: canStart ? onStart : null,
          ),
        ],
      ],
    );
  }
}

/// Visão do adaptador de demonstração: placar de toques ao vivo, só para
/// provar que cada celular está sincronizado com o anfitrião.
class DemoGameView extends StatelessWidget {
  const DemoGameView({super.key, required this.view, required this.onTap});

  final Map<String, Object?> view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final placar =
        (view['placar'] as List? ?? const [])
            .whereType<Map>()
            .map((p) => p.map((k, v) => MapEntry(k.toString(), v)))
            .toList()
          ..sort(
            (a, b) =>
                (b['toques'] as int? ?? 0).compareTo(a['toques'] as int? ?? 0),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TitleText('Sala sincronizada!', size: 26),
        const SizedBox(height: 8),
        const BodyText(
          'Isto é só uma demonstração da conexão: toque no botão e veja o '
          'placar mudar em todos os celulares ao mesmo tempo. Os jogos de '
          'verdade entram aqui.',
          muted: true,
          size: 14.5,
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            children: [
              for (final entry in placar)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${entry['nome']}',
                          style: const TextStyle(
                            fontFamily: 'serif',
                            fontSize: 16.5,
                            color: MansaoColors.ivory,
                          ),
                        ),
                      ),
                      GlassPill(label: '${entry['toques']} toques'),
                    ],
                  ),
                ),
              if (view['ultimoToqueDe'] != null) ...[
                const SizedBox(height: 8),
                BodyText(
                  'Último toque: ${view['ultimoToqueDe']}',
                  muted: true,
                  size: 13.5,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'Toque! (${view['seusToques'] ?? 0})',
          icon: Icons.touch_app,
          onPressed: onTap,
        ),
      ],
    );
  }
}
