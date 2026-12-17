/// Tela inicial da Turmora: um jogo de cada vez.
///
/// Decisão do Cainã (2026-12-17): o catálogo de 25 jogos saiu e o app
/// foca em um jogo por vez. O **Complete a frase** é o jogo atual e
/// define o padrão de qualidade; os próximos só entram depois da
/// aprovação dele. Esta tela apresenta só esse jogo — capa, como
/// jogar, criar sala, entrar na sala — com a identidade Turmora, o
/// apresentador Turi, som e a verificação de atualização do app.
library;

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/app_update_service.dart';
import '../services/sound_service.dart';
import 'brand.dart';
import 'complete_frase_screen.dart';
import 'game_guide.dart';
import 'host_presenter.dart';
import 'join_room_screen.dart';
import 'motion.dart';
import 'player_avatar.dart';
import 'solo_frase_screen.dart';
import 'sound_control.dart';

class TurmoraApp extends StatelessWidget {
  const TurmoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Turmora',
      debugShowCheckedModeBanner: false,
      theme: turmoraTheme(),
      home: const TurmoraHomeScreen(),
    );
  }
}

class TurmoraHomeScreen extends StatefulWidget {
  const TurmoraHomeScreen({super.key});

  @override
  State<TurmoraHomeScreen> createState() => _TurmoraHomeScreenState();
}

class _TurmoraHomeScreenState extends State<TurmoraHomeScreen> {
  final _updateService = AppUpdateService();

  /// Perfil salvo do jogador (personagem, cor e apelido).
  PlayerProfile _profile = const PlayerProfile();

  AppUpdate? _availableUpdate;
  File? _downloadedUpdate;
  bool _checkingUpdate = true;
  bool _updateNoticeShown = false;
  bool _downloadingUpdate = false;
  bool _installPermissionRequired = false;
  double _downloadProgress = 0;
  String? _updateError;

  @override
  void initState() {
    super.initState();
    _checkForUpdates();
    _loadProfile();
    // Tema festivo baixinho na tela inicial (respeita volume/mudo salvos).
    ServicoDeSom.instancia.tocarAmbiente(ClimaSonoro.tema);
  }

  Future<void> _loadProfile() async {
    final profile = await PlayerProfile.load();
    if (mounted) setState(() => _profile = profile);
  }

  Future<void> _personalizar() async {
    final profile = await showPlayerProfileSheet(context, initial: _profile);
    if (profile != null && mounted) {
      setState(() => _profile = profile);
    } else {
      // Fechou arrastando: cada toque já salvou, então recarrega.
      await _loadProfile();
    }
  }

  Future<void> _open(Widget screen) async {
    // Vinheta de abertura; ao voltar, o tema da tela inicial retoma
    // (a tela do jogo pode trocar o clima enquanto estiver aberta).
    ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
    await Navigator.of(context).push(turmoraRoute<void>(screen));
    if (mounted) {
      ServicoDeSom.instancia.tocarAmbiente(ClimaSonoro.tema);
      // O perfil pode ter mudado ao criar/entrar na sala.
      await _loadProfile();
    }
  }

  /// Guia do Complete a frase, tolerante à troca de slug do jogo.
  GameGuide? get _guide {
    final bySlug =
        gameGuideBySlug('complete-a-frase') ??
        gameGuideBySlug('ultima-palavra');
    if (bySlug != null) return bySlug;
    for (final guide in turmoraGameGuides) {
      if (guide.slug.contains('frase') ||
          guide.title.toLowerCase().contains('frase')) {
        return guide;
      }
    }
    return null;
  }

  void _showGuide() {
    final guide = _guide;
    if (guide == null) return;
    showGameGuide(
      context,
      guide,
      colors: const [Color(0xFFB83262), Color(0xFFE65364), Color(0xFFEF8050)],
      accent: const Color(0xFFFFD65A),
      onPlay: () => _open(const CompleteFraseSetupScreen()),
    );
  }

  static const String _downloadPageUrl =
      'https://github.com/cainalo/mansao-dos-segredos/releases/latest';

  void _showDownloadQr() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: TurmoraColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'BAIXAR A TURMORA',
                style: TextStyle(
                  color: TurmoraColors.yellow,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.7,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Compartilhe o aplicativo',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'A pessoa aponta a câmera para este código e abre a página da versão mais recente.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 11,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 17),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: QrImageView(
                  data: _downloadPageUrl,
                  size: 218,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Fechar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _checkForUpdates() async {
    setState(() {
      _checkingUpdate = true;
      _updateError = null;
    });
    try {
      final update = await _updateService.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _availableUpdate = update;
        _downloadedUpdate = null;
        _installPermissionRequired = false;
        _checkingUpdate = false;
      });
      if (update != null && !_updateNoticeShown) {
        _updateNoticeShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          showDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              backgroundColor: TurmoraColors.surface,
              title: const Text(
                'Nova atualização disponível',
                style: TextStyle(
                  color: TurmoraColors.paper,
                  fontWeight: FontWeight.w900,
                ),
              ),
              content: Text(
                '${update.releaseName} está pronta para baixar. A atualização será instalada por cima da versão atual, preservando seus dados.',
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  height: 1.45,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Depois'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    _downloadUpdate();
                  },
                  child: const Text('Baixar agora'),
                ),
              ],
            ),
          );
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _checkingUpdate = false;
        _updateError = 'Não foi possível verificar as atualizações agora.';
      });
    }
  }

  Future<void> _downloadUpdate() async {
    final update = _availableUpdate;
    if (update == null) return;
    setState(() {
      _downloadingUpdate = true;
      _downloadProgress = 0;
      _updateError = null;
    });
    try {
      final file = await _updateService.downloadApk(
        update,
        onProgress: (progress) {
          if (!mounted) return;
          if (progress == 1 || progress - _downloadProgress >= 0.01) {
            setState(() => _downloadProgress = progress);
          }
        },
      );
      if (!mounted) return;
      setState(() {
        _downloadedUpdate = file;
        _downloadingUpdate = false;
        _downloadProgress = 1;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _downloadingUpdate = false;
        _updateError = 'O download não foi concluído. Verifique a conexão e tente novamente.';
      });
    }
  }

  Future<void> _installUpdate() async {
    final file = _downloadedUpdate;
    if (file == null) return;
    try {
      final result = await _updateService.installApk(file);
      if (!mounted) return;
      setState(() {
        _installPermissionRequired =
            result == ApkInstallResult.permissionRequired;
        _updateError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _updateError = 'Não foi possível abrir o instalador. Tente novamente.';
      });
    }
  }

  Widget _updatePanel() {
    if (_checkingUpdate) {
      return const Padding(
        padding: EdgeInsets.only(top: 14),
        child: Row(
          children: [
            SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: TurmoraColors.mint,
              ),
            ),
            SizedBox(width: 9),
            Text(
              'Verificando atualizações...',
              style: TextStyle(color: TurmoraColors.muted, fontSize: 11),
            ),
          ],
        ),
      );
    }
    if (_availableUpdate == null && _updateError == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 13),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: TurmoraColors.mint,
              size: 15,
            ),
            const SizedBox(width: 7),
            const Expanded(
              child: Text(
                'Aplicativo atualizado',
                style: TextStyle(color: TurmoraColors.muted, fontSize: 11),
              ),
            ),
            GestureDetector(
              onTap: _checkForUpdates,
              child: const Text(
                'Verificar',
                style: TextStyle(
                  color: TurmoraColors.mint,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (_availableUpdate == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 13),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Não foi possível verificar atualizações.',
                style: TextStyle(color: TurmoraColors.muted, fontSize: 11),
              ),
            ),
            TextButton(
              onPressed: _checkForUpdates,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }
    final update = _availableUpdate!;
    final sizeMb = (update.apkSize / (1024 * 1024)).toStringAsFixed(0);
    final actionLabel = _downloadingUpdate
        ? 'Baixando ${(_downloadProgress * 100).round()}%'
        : _downloadedUpdate != null
        ? (_installPermissionRequired
              ? 'Concluir instalação'
              : 'Instalar atualização')
        : 'Baixar atualização · $sizeMb MB';
    return Container(
      margin: const EdgeInsets.only(top: 17),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF253B49),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TurmoraColors.mint.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.system_update_alt,
                color: TurmoraColors.mint,
                size: 22,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'ATUALIZAÇÃO DISPONÍVEL',
                  style: TextStyle(
                    color: TurmoraColors.mint,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Text(
                update.version,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            update.releaseName,
            style: const TextStyle(
              color: TurmoraColors.paper,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _downloadedUpdate == null
                ? 'Baixe o APK aqui e depois abra o instalador do Android. Seus dados serão preservados.'
                : _installPermissionRequired
                ? 'Permita que a Turmora instale aplicativos nesta tela de configuração. Depois volte e toque em Concluir instalação.'
                : 'Download concluído. A atualização está pronta para ser instalada.',
            style: const TextStyle(
              color: TurmoraColors.muted,
              fontSize: 11,
              height: 1.4,
            ),
          ),
          if (_downloadingUpdate) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: _downloadProgress,
                minHeight: 7,
                color: TurmoraColors.mint,
                backgroundColor: Colors.white.withValues(alpha: 0.13),
              ),
            ),
          ],
          if (_updateError != null) ...[
            const SizedBox(height: 8),
            Text(
              _updateError!,
              style: const TextStyle(color: TurmoraColors.coral, fontSize: 11),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: _downloadingUpdate
                  ? null
                  : (_downloadedUpdate == null
                        ? _downloadUpdate
                        : _installUpdate),
              icon: Icon(
                _downloadedUpdate == null
                    ? Icons.download_rounded
                    : Icons.install_mobile,
              ),
              label: Text(actionLabel),
              style: FilledButton.styleFrom(
                backgroundColor: TurmoraColors.mint,
                foregroundColor: TurmoraColors.ink,
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(19, 16, 19, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TurmoraEntrance(
                  index: 0,
                  offsetY: 14,
                  child: Row(
                    children: [
                      const TurmoraLogo(
                        markSize: 43,
                        showTagline: false,
                        compact: true,
                      ),
                      const Spacer(),
                      const BotaoDeSom(),
                      const SizedBox(width: 8),
                      TurmoraPressable(
                        scale: 0.94,
                        child: GestureDetector(
                          onTap: _showDownloadQr,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: TurmoraColors.border),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.qr_code_2_rounded,
                                  color: TurmoraColors.mint,
                                  size: 14,
                                ),
                                SizedBox(width: 7),
                                Text(
                                  'BAIXAR APP',
                                  style: TextStyle(
                                    color: TurmoraColors.paper,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedSize(
                  duration: TurmoraMotion.swap,
                  curve: TurmoraMotion.curve,
                  alignment: Alignment.topCenter,
                  child: _updatePanel(),
                ),
                const SizedBox(height: 22),
                const TurmoraEntrance(
                  index: 1,
                  child: _SectionLabel(text: 'O JOGO DA TURMA'),
                ),
                const SizedBox(height: 10),
                const TurmoraEntrance(
                  index: 2,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'Complete\n'),
                        TextSpan(
                          text: 'a frase!',
                          style: TextStyle(color: TurmoraColors.yellow),
                        ),
                      ],
                    ),
                    style: TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                      letterSpacing: -1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const TurmoraEntrance(
                  index: 3,
                  child: Text(
                    'Todo mundo recebe o mesmo começo de frase, escreve o final mais engraçado no próprio celular e vota no favorito da turma.',
                    style: TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 14.5,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                TurmoraEntrance(
                  index: 4,
                  child: HostSpeechCard(
                    line: HostLines.forMoment(HostMoment.boasVindas),
                    mood: HostMood.welcome,
                    compact: true,
                  ),
                ),
                const SizedBox(height: 18),
                TurmoraEntrance(
                  index: 5,
                  child: _GameCover(
                    onTap: () => _open(const CompleteFraseSetupScreen()),
                  ),
                ),
                const SizedBox(height: 14),
                const TurmoraEntrance(
                  index: 6,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _InfoChip(
                        icon: Icons.groups_rounded,
                        label: '3–12 jogadores',
                      ),
                      _InfoChip(
                        icon: Icons.phone_iphone_rounded,
                        label: 'Cada um no seu celular',
                      ),
                      _InfoChip(
                        icon: Icons.wifi_rounded,
                        label: 'Mesma rede Wi-Fi',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TurmoraEntrance(
                  index: 7,
                  child: PlayerProfileCard(
                    profile: _profile,
                    onTap: _personalizar,
                  ),
                ),
                const SizedBox(height: 14),
                TurmoraEntrance(
                  index: 8,
                  child: TurmoraActionButton(
                    label: 'Criar sala e mostrar QR codes',
                    icon: Icons.qr_code_2_rounded,
                    onPressed: () => _open(const CompleteFraseSetupScreen()),
                  ),
                ),
                const SizedBox(height: 11),
                TurmoraEntrance(
                  index: 9,
                  child: TurmoraOutlineButton(
                    label: 'Jogar sozinho (simulado)',
                    icon: Icons.smart_toy_rounded,
                    onPressed: () => _open(const SoloFraseSetupScreen()),
                  ),
                ),
                const SizedBox(height: 11),
                TurmoraEntrance(
                  index: 10,
                  child: TurmoraOutlineButton(
                    label: 'Entrar na sala',
                    icon: Icons.qr_code_scanner_rounded,
                    onPressed: () => _open(const JoinRoomScreen()),
                  ),
                ),
                const SizedBox(height: 11),
                TurmoraEntrance(
                  index: 11,
                  child: TurmoraOutlineButton(
                    label: 'Como jogar',
                    icon: Icons.menu_book_rounded,
                    onPressed: _guide == null ? null : _showGuide,
                  ),
                ),
                const SizedBox(height: 24),
                const TurmoraEntrance(
                  index: 12,
                  child: Text(
                    'Novos jogos chegam um de cada vez, com o mesmo capricho.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: TurmoraColors.muted,
                      fontSize: 12,
                      height: 1.4,
                    ),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 25,
          height: 3,
          decoration: BoxDecoration(
            color: TurmoraColors.yellow,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(width: 9),
        Text(
          text,
          style: const TextStyle(
            color: TurmoraColors.yellow,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.1,
          ),
        ),
      ],
    );
  }
}

/// Capa do Complete a frase: cartaz do jogo, tocável para configurar
/// a partida.
class _GameCover extends StatelessWidget {
  const _GameCover({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(27),
        child: InkWell(
          borderRadius: BorderRadius.circular(27),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(27),
              border: Border.all(
                color: TurmoraColors.coral.withValues(alpha: 0.55),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: TurmoraColors.coral.withValues(alpha: 0.22),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Stack(
                children: [
                  Image.asset(
                    'assets/images/complete-frase/capa.webp',
                    height: 240,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.55),
                          ],
                          stops: const [0.45, 1],
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 18,
                    right: 18,
                    bottom: 16,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CRIATIVIDADE  /  VOTAÇÃO',
                                style: TextStyle(
                                  color: Color(0xFFFFD65A),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.6,
                                ),
                              ),
                              SizedBox(height: 5),
                              Text(
                                'Complete. Surpreenda. Conquiste votos.',
                                style: TextStyle(
                                  color: TurmoraColors.paper,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  height: 1.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 10),
                        Icon(
                          Icons.play_circle_fill_rounded,
                          color: TurmoraColors.paper,
                          size: 38,
                        ),
                      ],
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

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: TurmoraColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: TurmoraColors.mint),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: TurmoraColors.paper,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
