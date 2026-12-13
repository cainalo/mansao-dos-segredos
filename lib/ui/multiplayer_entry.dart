/// Ponto de entrada do multiplayer local.
///
/// O catálogo de jogos deve ligar um botão/card para [MultiplayerEntryScreen]
/// (ou empurrar [HostRoomScreen]/[JoinRoomScreen] direto, passando o
/// adaptador do jogo escolhido para a tela do anfitrião).
library;

import 'package:material_ui/material_ui.dart';

import '../multiplayer/room.dart';
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'theme.dart';

class MultiplayerEntryScreen extends StatelessWidget {
  const MultiplayerEntryScreen({super.key, this.adapter});

  /// Jogo escolhido no catálogo; sem adaptador, a sala roda a demonstração.
  final GameAdapter? adapter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MansaoBackground(
        child: Column(
          children: [
            FloatingTopBar(
              leading: const GlassPill(
                label: 'Cada um no seu celular',
                icon: Icons.people,
                accent: true,
              ),
              trailing: IconButton(
                icon: const Icon(Icons.close, color: MansaoColors.ivory),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const TitleText('Jogar em grupo', size: 30),
                    const SizedBox(height: 8),
                    const BodyText(
                      'Um celular cria a sala e mostra o QR code; os amigos '
                      'entram pelo próprio celular, todos na mesma rede '
                      'Wi-Fi.',
                      muted: true,
                      size: 15,
                    ),
                    const SizedBox(height: 22),
                    OptionTile(
                      title: 'Criar sala (anfitrião)',
                      subtitle:
                          'Seu celular coordena a partida e mostra os QR codes',
                      icon: Icons.wifi_tethering,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => HostRoomScreen(adapter: adapter),
                        ),
                      ),
                    ),
                    OptionTile(
                      title: 'Entrar na sala',
                      subtitle:
                          'Escanear o QR code do anfitrião ou digitar '
                          'IP e código',
                      icon: Icons.qr_code_scanner,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const JoinRoomScreen(),
                        ),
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
