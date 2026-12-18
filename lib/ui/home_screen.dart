/// Tela inicial da Turmora: catálogo de jogos da turma.
///
/// Decisão do Cainã (2026-12-17): o catálogo de 25 jogos saiu e o app
/// foca em um jogo por vez, na fila decidida por ele: **Complete a
/// frase** e agora o **Stop!**, cada um no padrão de qualidade do
/// anterior. Esta tela é o **catálogo** da Turmora: perfil do
/// jogador e um card por jogo; criar partida, jogar sozinho, entrar
/// na sala e como jogar ficam dentro de cada jogo.
library;

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/app_update_service.dart';
import '../services/sound_service.dart';
import 'brand.dart';
import 'complete_frase_screen.dart';
import 'desenho_screen.dart';
import 'impostor_screen.dart';
import 'mimica_screen.dart';
import 'quem_sou_eu_screen.dart';
import 'game_guide.dart';
import 'motion.dart';
import 'player_avatar.dart';
import 'stop_screen.dart';
import 'sound_control.dart';
import 'update_modal.dart';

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

class _TurmoraHomeScreenState extends State<TurmoraHomeScreen>
    with WidgetsBindingObserver {
  final _updateService = AppUpdateService();

  /// Perfil salvo do jogador (personagem, cor e apelido).
  PlayerProfile _profile = const PlayerProfile();

  AppUpdate? _availableUpdate;
  File? _downloadedUpdate;
  bool _checkingUpdate = true;
  bool _updateCheckInFlight = false;

  /// Regra do Cainã (2026-12-17): atualização disponível bloqueia o
  /// app com modal em tela cheia; sem atualização, a primeira abertura
  /// após atualizar mostra o tour de novidades uma única vez.
  bool _modalAtualizacaoMostrado = false;
  bool _tourVerificado = false;
  bool _downloadingUpdate = false;
  bool _installPermissionRequired = false;
  double _downloadProgress = 0;
  String? _updateError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkForUpdates();
    _loadProfile();
    // Trilha do app no catálogo (respeita volume/mudo salvos).
    ServicoDeSom.instancia.tocarTrilhaApp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted &&
        (ModalRoute.of(context)?.isCurrent ?? true)) {
      _checkForUpdates();
    }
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
    // Vinheta de abertura; ao voltar de um jogo, a trilha do app
    // retoma (dentro do jogo quem manda é o momento da partida).
    ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
    await Navigator.of(context).push(turmoraRoute<void>(screen));
    if (mounted) {
      ServicoDeSom.instancia.tocarTrilhaApp();
      // O perfil pode ter mudado ao criar/entrar na sala.
      await _loadProfile();
      _checkForUpdates();
    }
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
    if (!mounted || _updateCheckInFlight) return;
    _updateCheckInFlight = true;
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
      if (update != null) {
        // Atualização disponível: modal bloqueante em tela cheia, sem
        // fechar/pular. O tour de novidades fica para a primeira
        // abertura já na versão nova.
        if (!_modalAtualizacaoMostrado) {
          _modalAtualizacaoMostrado = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            mostrarModalAtualizacaoBloqueante(context, update: update);
          });
        }
      } else {
        await _mostrarTourSePendente();
      }
    } catch (_) {
      // Sem internet/sem como verificar: não bloqueia e não inventa
      // atualização. O tour de uma atualização já instalada pode
      // aparecer mesmo assim.
      if (!mounted) return;
      setState(() {
        _checkingUpdate = false;
        _updateError = 'Não foi possível verificar as atualizações agora.';
      });
      await _mostrarTourSePendente();
    } finally {
      _updateCheckInFlight = false;
    }
  }

  /// Tour de novidades da primeira abertura após atualizar (uma vez
  /// só; a persistência fica em `update_modal.dart`).
  Future<void> _mostrarTourSePendente() async {
    if (_tourVerificado) return;
    _tourVerificado = true;
    final versaoInstalada = await _updateService.installedVersion();
    if (!mounted || versaoInstalada == null) return;
    await mostrarTourSePendente(context, versaoInstalada: versaoInstalada);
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
                      const Flexible(
                        child: TurmoraLogo(
                          markSize: 43,
                          showTagline: false,
                          compact: true,
                        ),
                      ),
                      const SizedBox(width: 8),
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
                  child: _SectionLabel(text: 'JOGOS DA TURMA'),
                ),
                const SizedBox(height: 10),
                const TurmoraEntrance(
                  index: 2,
                  child: Text(
                    'Escolha um jogo para a noite.',
                    style: TextStyle(
                      color: TurmoraColors.paper,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                TurmoraEntrance(
                  index: 3,
                  child: PlayerProfileCard(
                    profile: _profile,
                    onTap: _personalizar,
                  ),
                ),
                const SizedBox(height: 20),
                // Catálogo: um card por jogo. Criar partida, jogar
                // sozinho, entrar na sala e como jogar ficam dentro
                // de cada jogo, não aqui fora.
                TurmoraEntrance(
                  index: 4,
                  child: _GameCard(
                    nome: 'Complete a frase!',
                    jogadores: '1 a 12 jogadores',
                    capa: 'assets/images/complete-frase/capa.webp',
                    onTap: () => _open(const CompleteFraseSetupScreen()),
                    onComoJogar: () {
                      final guide = gameGuideBySlug('complete-a-frase');
                      if (guide == null) return;
                      showGameGuide(
                        context,
                        guide,
                        colors: const [
                          TurmoraColors.backgroundLight,
                          TurmoraColors.background,
                        ],
                        accent: TurmoraColors.yellow,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                TurmoraEntrance(
                  index: 5,
                  child: _GameCard(
                    nome: 'Stop!',
                    jogadores: '1 a 12 jogadores',
                    capa: 'assets/images/stop/capa.webp',
                    onTap: () => _open(const StopSetupScreen()),
                    onComoJogar: () {
                      final guide = gameGuideBySlug('stop');
                      if (guide == null) return;
                      showGameGuide(
                        context,
                        guide,
                        colors: const [
                          TurmoraColors.backgroundLight,
                          TurmoraColors.background,
                        ],
                        accent: TurmoraColors.coral,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                TurmoraEntrance(
                  index: 6,
                  child: _GameCard(
                    nome: 'Desenho',
                    jogadores: '1 a 12 jogadores',
                    capa: 'assets/images/desenho/capa.webp',
                    onTap: () => _open(const DesenhoSetupScreen()),
                    onComoJogar: () {
                      final guide = gameGuideBySlug('desenho');
                      if (guide == null) return;
                      showGameGuide(
                        context,
                        guide,
                        colors: const [
                          TurmoraColors.backgroundLight,
                          TurmoraColors.background,
                        ],
                        accent: TurmoraColors.mint,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                TurmoraEntrance(
                  index: 7,
                  child: _GameCard(
                    nome: 'Impostor',
                    jogadores: '1 a 12 jogadores',
                    capa: 'assets/images/impostor/capa.webp',
                    onTap: () => _open(const ImpostorSetupScreen()),
                    onComoJogar: () {
                      final guide = gameGuideBySlug('impostor');
                      if (guide == null) return;
                      showGameGuide(
                        context,
                        guide,
                        colors: const [
                          TurmoraColors.backgroundLight,
                          TurmoraColors.background,
                        ],
                        accent: TurmoraColors.coral,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                TurmoraEntrance(
                  index: 8,
                  child: _GameCard(
                    nome: 'Mímica',
                    jogadores: '1 a 12 jogadores',
                    capa: 'assets/images/mimica/capa.webp',
                    onTap: () => _open(const MimicaSetupScreen()),
                    onComoJogar: () {
                      final guide = gameGuideBySlug('mimica');
                      if (guide == null) return;
                      showGameGuide(
                        context,
                        guide,
                        colors: const [
                          TurmoraColors.backgroundLight,
                          TurmoraColors.background,
                        ],
                        accent: TurmoraColors.yellow,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                TurmoraEntrance(
                  index: 9,
                  child: _GameCard(
                    nome: 'Quem sou eu?',
                    jogadores: '1 a 12 jogadores',
                    capa: 'assets/images/quem-sou-eu/capa.webp',
                    onTap: () => _open(const QuemSouEuSetupScreen()),
                    onComoJogar: () {
                      final guide = gameGuideBySlug('quem-sou-eu');
                      if (guide == null) return;
                      showGameGuide(
                        context,
                        guide,
                        colors: const [
                          TurmoraColors.backgroundLight,
                          TurmoraColors.background,
                        ],
                        accent: TurmoraColors.blue,
                      );
                    },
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

/// Card de um jogo no catálogo: a capa ocupa o card inteiro e só
/// aparecem o nome do jogo e a quantidade de jogadores. Sem
/// descrição nem chips — quem quiser entender o jogo toca no
/// botãozinho de "como jogar" no canto; tocar no card abre a tela
/// do jogo, onde ficam criar partida, jogar sozinho e entrar.
class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.nome,
    required this.jogadores,
    required this.capa,
    required this.onTap,
    required this.onComoJogar,
  });

  final String nome;
  final String jogadores;
  final String capa;
  final VoidCallback onTap;
  final VoidCallback onComoJogar;

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      child: Semantics(
        button: true,
        label: '$nome, $jogadores',
        child: Container(
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: TurmoraColors.coral.withValues(alpha: 0.45),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(23),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(capa, fit: BoxFit.cover),
                // Véu só na base, para o nome ficar legível sobre a capa.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xCC120D2B)],
                      stops: [0.45, 1],
                    ),
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 15),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: TurmoraColors.paper,
                              fontSize: 23,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.groups_rounded,
                                size: 15,
                                color: TurmoraColors.paper,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                jogadores,
                                style: const TextStyle(
                                  color: TurmoraColors.paper,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.38),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Como jogar',
                      visualDensity: VisualDensity.compact,
                      iconSize: 20,
                      icon: const Icon(
                        Icons.menu_book_rounded,
                        color: TurmoraColors.paper,
                      ),
                      onPressed: onComoJogar,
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
