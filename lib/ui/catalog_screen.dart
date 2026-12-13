/// Catálogo atual da Turmora. Os jogos deste catálogo usam a sala
/// multiplayer: cada pessoa entra no próprio celular.
library;

import 'package:material_ui/material_ui.dart';

import '../multiplayer/cidade_dorme_adapter.dart';
import '../multiplayer/party_adapters.dart';
import 'brand.dart';
import 'complete_frase_screen.dart';
import 'join_room_screen.dart';
import 'multiplayer_entry.dart';

class TurmoraCatalogApp extends StatelessWidget {
  const TurmoraCatalogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Turmora',
      debugShowCheckedModeBanner: false,
      theme: turmoraTheme(),
      home: const GameCatalogScreen(),
    );
  }
}

class GameCatalogScreen extends StatelessWidget {
  const GameCatalogScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(21, 18, 21, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const TurmoraLogo(markSize: 54, showTagline: true),
                const SizedBox(height: 30),
                const Text(
                  'Escolha o próximo jogo.',
                  style: TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 27,
                    fontWeight: FontWeight.w900,
                    height: 1.12,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Cada participante joga no próprio celular. Um aparelho cria a sala; os outros entram pelo código.',
                  style: TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 22),
                TurmoraGameCard(
                  title: 'Cidade Dorme',
                  description: 'Papéis secretos, ações noturnas, discussão e votação.',
                  label: 'Dedução · 4 a 12 jogadores',
                  icon: Icons.nightlight_round,
                  accent: TurmoraColors.mint,
                  onTap: () => _open(
                    context,
                    MultiplayerEntryScreen(adapter: CidadeDormeAdapter()),
                  ),
                ),
                TurmoraGameCard(
                  title: 'Última palavra da frase',
                  description: 'Complete os desafios, surpreenda a turma e vote nas respostas.',
                  label: 'Criatividade · multiplayer',
                  icon: Icons.format_quote,
                  accent: TurmoraColors.coral,
                  onTap: () => _open(context, const CompleteFraseSetupScreen()),
                ),
                TurmoraGameCard(
                  title: 'Infiltrado',
                  description: 'Uma pessoa recebeu outra palavra. Dê pistas e descubra quem está blefando.',
                  label: 'Blefe · 4 a 12 jogadores',
                  icon: Icons.masks,
                  accent: TurmoraColors.yellow,
                  onTap: () => _open(
                    context,
                    MultiplayerEntryScreen(adapter: InfiltradoAdapter()),
                  ),
                ),
                TurmoraGameCard(
                  title: 'Contagem Silenciosa',
                  description: 'A turma precisa contar em sequência sem combinar quem joga em seguida.',
                  label: 'Cooperativo · 2 a 12 jogadores',
                  icon: Icons.timer,
                  accent: TurmoraColors.blue,
                  onTap: () => _open(
                    context,
                    MultiplayerEntryScreen(adapter: ContagemSilenciosaAdapter()),
                  ),
                ),
                TurmoraGameCard(
                  title: 'História em Cadeia',
                  description: 'Cada pessoa continua a mesma história. No fim, leiam a criação do grupo.',
                  label: 'Criatividade · 3 a 12 jogadores',
                  icon: Icons.auto_stories,
                  accent: TurmoraColors.coral,
                  onTap: () => _open(
                    context,
                    MultiplayerEntryScreen(adapter: HistoriaEmCadeiaAdapter()),
                  ),
                ),
                const SizedBox(height: 7),
                Center(
                  child: TurmoraPillButton(
                    label: 'Entrar numa sala',
                    icon: Icons.qr_code_scanner,
                    onTap: () => _open(context, const JoinRoomScreen()),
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
