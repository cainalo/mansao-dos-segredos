/// Seleção do modo de entrada numa partida Turmora.
library;

import 'package:material_ui/material_ui.dart';

import '../multiplayer/room.dart';
import 'brand.dart';
import 'host_room_screen.dart';
import 'join_room_screen.dart';
import 'motion.dart';

class MultiplayerEntryScreen extends StatelessWidget {
  const MultiplayerEntryScreen({super.key, this.adapter});

  /// Jogo selecionado no catálogo.
  final GameAdapter? adapter;

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(turmoraRoute<void>(screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 10, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: TurmoraLogo(
                        markSize: 40,
                        compact: true,
                        showTagline: false,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Voltar',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: TurmoraColors.paper),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(19, 20, 19, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: TurmoraColors.yellow.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: TurmoraColors.yellow.withValues(alpha: 0.32),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.wifi_tethering,
                              size: 13,
                              color: TurmoraColors.yellow,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'PARTIDA MULTIPLAYER',
                              style: TextStyle(
                                color: TurmoraColors.yellow,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 13),
                      const Text(
                        'Como você\nvai jogar?',
                        style: TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          letterSpacing: -1.0,
                        ),
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'Cada pessoa participa pelo próprio celular.',
                        style: TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 25),
                      TurmoraEntrance(
                        index: 1,
                        child: _EntryChoice(
                          number: '01',
                          title: 'Criar uma sala',
                          subtitle: 'Seu celular será o anfitrião',
                          detail: 'Gere um código e mostre o QR para seus amigos entrarem.',
                          icon: Icons.add_to_home_screen,
                          accent: TurmoraColors.yellow,
                          onTap: () =>
                              _open(context, HostRoomScreen(adapter: adapter)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TurmoraEntrance(
                        index: 2,
                        child: _EntryChoice(
                          number: '02',
                          title: 'Entrar numa sala',
                          subtitle: 'Você já recebeu um convite',
                          detail: 'Leia o QR code do anfitrião ou informe o endereço e o código.',
                          icon: Icons.qr_code_scanner,
                          accent: TurmoraColors.mint,
                          onTap: () => _open(context, const JoinRoomScreen()),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.055),
                          borderRadius: BorderRadius.circular(19),
                          border: Border.all(color: TurmoraColors.border),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.wifi,
                              color: TurmoraColors.blue,
                              size: 21,
                            ),
                            SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Na mesma rede Wi-Fi',
                                    style: TextStyle(
                                      color: TurmoraColors.paper,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Para esta modalidade, anfitrião e convidados precisam estar conectados à mesma rede.',
                                    style: TextStyle(
                                      color: TurmoraColors.muted,
                                      fontSize: 11,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryChoice extends StatelessWidget {
  const _EntryChoice({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.detail,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String number;
  final String title;
  final String subtitle;
  final String detail;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      scale: 0.98,
      child: Material(
        color: TurmoraColors.surface,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: accent.withValues(alpha: 0.4)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: 0.16),
                  TurmoraColors.surface.withValues(alpha: 0.96),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.17),
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Icon(icon, color: accent, size: 26),
                    ),
                    const Spacer(),
                    Text(
                      number,
                      style: TextStyle(
                        color: accent.withValues(alpha: 0.8),
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(Icons.arrow_forward, color: accent, size: 21),
                  ],
                ),
                const SizedBox(height: 17),
                Text(
                  subtitle.toUpperCase(),
                  style: TextStyle(
                    color: accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  detail,
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
