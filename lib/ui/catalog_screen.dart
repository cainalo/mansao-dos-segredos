/// Catálogo visual da Turmora, com partidas individuais e multiplayer.
library;

import 'solo_classics_screen.dart';
import 'solo_games_screen.dart';
import '../multiplayer/board_games_adapter.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../multiplayer/dupla_games_adapter.dart';
import '../multiplayer/group_games_adapter.dart';
import '../multiplayer/party_adapters.dart';
import '../multiplayer/drawing_games_adapter.dart';
import '../services/app_update_service.dart';
import '../services/sound_service.dart';

import '../multiplayer/cidade_dorme_adapter.dart';
import 'brand.dart';
import 'complete_frase_screen.dart';
import 'game_guide.dart';
import 'host_presenter.dart';
import 'join_room_screen.dart';
import 'motion.dart';
import 'sound_control.dart';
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

class GameCatalogScreen extends StatefulWidget {
  const GameCatalogScreen({super.key});
  @override
  State<GameCatalogScreen> createState() => _GameCatalogScreenState();
}

class _GameCatalogScreenState extends State<GameCatalogScreen> {
  final _updateService = AppUpdateService();
  final _scrollController = ScrollController();
  bool _showFloatingBar = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    final show = notification.metrics.pixels > 430;
    if (show != _showFloatingBar) {
      setState(() => _showFloatingBar = show);
    }
    return false;
  }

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
    // Tema festivo baixinho no catálogo (respeita volume/mudo salvos).
    ServicoDeSom.instancia.tocarAmbiente(ClimaSonoro.tema);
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
                ? 'Baixe o APK aqui e depois abra o instalador do Android. Seus dados e salas salvas serão preservados.'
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

  Future<void> _open(BuildContext context, Widget screen) async {
    // Vinheta de abertura do jogo; ao voltar, o tema do catálogo retoma
    // (a tela do jogo pode trocar o clima enquanto estiver aberta).
    ServicoDeSom.instancia.efeito(EfeitoSonoro.vinheta);
    await Navigator.of(context).push(turmoraRoute<void>(screen));
    if (mounted) {
      ServicoDeSom.instancia.tocarAmbiente(ClimaSonoro.tema);
    }
  }

  void _showGameModePicker(
    BuildContext context, {
    required String gameTitle,
    required Widget soloScreen,
    required Widget multiplayerScreen,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (sheetContext) => Container(
        decoration: const BoxDecoration(
          color: TurmoraColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(27)),
          border: Border(top: BorderSide(color: TurmoraColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 21, 18, 14),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const Text(
                'ESCOLHA COMO JOGAR',
                style: TextStyle(
                  color: TurmoraColors.yellow,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                gameTitle,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              _GameModeChoice(
                title: 'Jogar sozinho',
                subtitle: 'Uma partida individual, direto no aparelho.',
                icon: Icons.person_rounded,
                accent: TurmoraColors.mint,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _open(context, soloScreen);
                },
              ),
              const SizedBox(height: 10),
              _GameModeChoice(
                title: 'Jogar com pessoas',
                subtitle: 'Crie uma sala ou entre na sala de alguém.',
                icon: Icons.groups_rounded,
                accent: TurmoraColors.yellow,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _open(context, multiplayerScreen);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(
        child: Stack(
          children: [
            SafeArea(
              child: NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(19, 16, 19, 96),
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
                                    border: Border.all(
                                      color: TurmoraColors.border,
                                    ),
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
                      const SizedBox(height: 20),
                      Row(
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
                          const Text(
                            'NOITE DE JOGOS',
                            style: TextStyle(
                              color: TurmoraColors.yellow,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: 'Qual vai ser\n'),
                            TextSpan(
                              text: 'a brincadeira?',
                              style: TextStyle(color: TurmoraColors.mint),
                            ),
                          ],
                        ),
                        style: TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          height: 1.02,
                          letterSpacing: -1.2,
                        ),
                      ),
                      const SizedBox(height: 18),
                      // O Turi recebe a turma e apresenta a noite;
                      // dispensável no X e some da frente do catálogo.
                      HostSpeechCard(
                        line: HostLines.forMoment(HostMoment.boasVindas),
                        mood: HostMood.welcome,
                        compact: true,
                      ),
                      const SizedBox(height: 20),
                      Row(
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
                          const Text(
                            'TODOS OS JOGOS',
                            style: TextStyle(
                              color: TurmoraColors.yellow,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      _GamePoster(
                        guideSlug: 'cidade-dorme',
                        index: 1,
                        eyebrow: 'MISTÉRIO  /  DEDUÇÃO',
                        title: 'Cidade\nDorme',
                        detail: 'Descubra em quem confiar.',
                        players: '4–12 JOGADORES',
                        height: 255,
                        colors: const [
                          Color(0xFF142D62),
                          Color(0xFF253B82),
                          Color(0xFF4E3B91),
                        ],
                        painter: _NightCityPainter(),
                        accent: TurmoraColors.yellow,
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(adapter: CidadeDormeAdapter()),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'ultima-palavra',
                        index: 2,
                        eyebrow: 'CRIATIVIDADE  /  VOTAÇÃO',
                        title: 'Última palavra\nda frase',
                        detail: 'Complete. Surpreenda. Conquiste votos.',
                        players: '3–12 JOGADORES',
                        height: 228,
                        colors: const [
                          Color(0xFFB83262),
                          Color(0xFFE65364),
                          Color(0xFFEF8050),
                        ],
                        painter: _PhraseBubblesPainter(),
                        accent: const Color(0xFFFFD65A),
                        onTap: () =>
                            _open(context, const CompleteFraseSetupScreen()),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'sintonia',
                        index: 3,
                        eyebrow: 'COOPERATIVO  /  SINTONIA',
                        title: 'Sintonia',
                        detail: 'Descubram quantas escolhas combinam.',
                        players: '2–8 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF087D86),
                          Color(0xFF13A89B),
                          Color(0xFF2D7F91),
                        ],
                        painter: _SintoniaPainter(),
                        accent: const Color(0xFFFFD66B),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(adapter: SintoniaAdapter()),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'duelo-de-pistas',
                        index: 4,
                        eyebrow: 'COMPETITIVO  /  ADIVINHAÇÃO',
                        title: 'Duelo de Pistas',
                        detail: 'Dê pistas. O grupo tenta descobrir.',
                        players: '2–8 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF813C21),
                          Color(0xFFC05D31),
                          Color(0xFF8A3C56),
                        ],
                        painter: _PistasPainter(),
                        accent: const Color(0xFFFFD078),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(adapter: DueloPistasAdapter()),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'quiz-em-equipe',
                        index: 5,
                        eyebrow: 'EQUIPES  /  CONHECIMENTO',
                        title: 'Quiz em Equipe',
                        detail: 'Disputa de conhecimento em tempo real.',
                        players: '2–12 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF9C4C18),
                          Color(0xFFE28B31),
                          Color(0xFFB64D58),
                        ],
                        painter: _QuizGroupPainter(),
                        accent: const Color(0xFFFFD66B),
                        onTap: () => _showGameModePicker(
                          context,
                          gameTitle: 'Quiz em Equipe',
                          soloScreen: const SoloQuizScreen(),
                          multiplayerScreen: MultiplayerEntryScreen(
                            adapter: QuizEmEquipeAdapter(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'quiz-classico',
                        index: 6,
                        eyebrow: 'QUIZ  /  DISPUTA INDIVIDUAL',
                        title: 'Quiz Clássico',
                        detail: 'Dez perguntas. Cada pessoa responde no próprio celular.',
                        players: '2–8 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF9C4C18),
                          Color(0xFFE28B31),
                          Color(0xFFB64D58),
                        ],
                        painter: _QuizGroupPainter(),
                        accent: const Color(0xFFFFD66B),
                        onTap: () => _showGameModePicker(
                          context,
                          gameTitle: 'Quiz Clássico',
                          soloScreen: const SoloQuizScreen(),
                          multiplayerScreen: MultiplayerEntryScreen(
                            adapter: QuizClassicoAdapter(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'forca-cooperativa',
                        index: 7,
                        eyebrow: 'PALAVRAS  /  COOPERAÇÃO',
                        title: 'Forca Cooperativa',
                        detail: 'A equipe divide as letras e as tentativas.',
                        players: '2–8 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF5F2E36),
                          Color(0xFFBD6757),
                          Color(0xFF80516B),
                        ],
                        painter: _BoardGameScenePainter(kind: 6),
                        accent: const Color(0xFFFFD477),
                        onTap: () => _showGameModePicker(
                          context,
                          gameTitle: 'Palavra Oculta / Forca Cooperativa',
                          soloScreen: const SoloWordScreen(),
                          multiplayerScreen: MultiplayerEntryScreen(
                            adapter: ForcaCooperativaAdapter(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'mimica-relampago',
                        index: 8,
                        eyebrow: 'IMPROVISO  /  ADIVINHAÇÃO',
                        title: 'Mímica Relâmpago',
                        detail: 'Interprete sem falar. Faça o grupo acertar.',
                        players: '2–12 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF9B3F68),
                          Color(0xFFD75D78),
                          Color(0xFF7D4E92),
                        ],
                        painter: _MimePosterPainter(),
                        accent: const Color(0xFFFFD66B),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(
                            adapter: MimicaRelampagoAdapter(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'stop-da-turma',
                        index: 9,
                        eyebrow: 'PALAVRAS  /  VELOCIDADE',
                        title: 'Stop da Turma',
                        detail:
                            'Uma letra. Cinco categorias. Quem para primeiro?',
                        players: '2–12 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF176A62),
                          Color(0xFF269A80),
                          Color(0xFF4A9872),
                        ],
                        painter: _StopPosterPainter(),
                        accent: const Color(0xFFB9F18B),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(adapter: StopDaTurmaAdapter()),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'desenho-relampago',
                        index: 10,
                        eyebrow: 'DESENHO  /  PALPITES',
                        title: 'Desenho Relâmpago',
                        detail: 'Transforme uma palavra em traços.',
                        players: '2–12 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF23539B),
                          Color(0xFF477FCA),
                          Color(0xFF654A9B),
                        ],
                        painter: _DrawingPosterPainter(),
                        accent: const Color(0xFFB9D8FF),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(
                            adapter: DesenhoRelampagoAdapter(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'telefone-desenhado',
                        index: 11,
                        eyebrow: 'TELEFONE  /  CRIATIVIDADE',
                        title: 'Telefone Desenhado',
                        detail:
                            'Frase, desenho e uma interpretação inesperada.',
                        players: '3–12 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF4F387F),
                          Color(0xFF7757B5),
                          Color(0xFFB05D91),
                        ],
                        painter: _TelephonePosterPainter(),
                        accent: const Color(0xFFE7B7FF),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(
                            adapter: TelefoneDesenhadoAdapter(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'infiltrado',
                        index: 12,
                        eyebrow: 'BLEFE  /  OBSERVAÇÃO  /  VOTAÇÃO',
                        title: 'Infiltrado',
                        detail: 'Descubra quem recebeu uma palavra diferente.',
                        players: '4–12 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF54274F),
                          Color(0xFF8B375D),
                          Color(0xFFB45A61),
                        ],
                        painter: _InfiltradoPosterPainter(),
                        accent: const Color(0xFFFFD66B),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(adapter: InfiltradoAdapter()),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'contagem-silenciosa',
                        index: 13,
                        eyebrow: 'COOPERAÇÃO  /  RITMO',
                        title: 'Contagem Silenciosa',
                        detail: 'Contem juntos sem combinar a próxima pessoa.',
                        players: '2–12 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF164E67),
                          Color(0xFF247A86),
                          Color(0xFF259E91),
                        ],
                        painter: _CountPosterPainter(),
                        accent: const Color(0xFFBDF8E7),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(
                            adapter: ContagemSilenciosaAdapter(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'historia-em-cadeia',
                        index: 14,
                        eyebrow: 'HISTÓRIA  /  IMAGINAÇÃO',
                        title: 'História em Cadeia',
                        detail: 'Cada pessoa acrescenta um trecho à aventura.',
                        players: '3–12 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF50366E),
                          Color(0xFF8356A5),
                          Color(0xFFB05D91),
                        ],
                        painter: _StoryPosterPainter(),
                        accent: const Color(0xFFE7B7FF),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(
                            adapter: HistoriaEmCadeiaAdapter(),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'rastro-sombrio',
                        index: 15,
                        eyebrow: 'PERSEGUIÇÃO  /  ESTRATÉGIA',
                        title: 'Rastro Sombrio',
                        detail: 'Uma cidade inteira. Um fugitivo. Uma caçada.',
                        players: '2–6 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF17284B),
                          Color(0xFF304A79),
                          Color(0xFF6B4B81),
                        ],
                        painter: _BoardGameScenePainter(kind: 0),
                        accent: const Color(0xFFFFD477),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(
                            adapter: RastroSombrioAdapter(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'territorios',
                        index: 16,
                        eyebrow: 'CONQUISTA  /  TÁTICA',
                        title: 'Territórios',
                        detail: 'Comande exércitos e redesenhe as fronteiras.',
                        players: '2–5 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF174C4A),
                          Color(0xFF287B68),
                          Color(0xFFB18A49),
                        ],
                        painter: _BoardGameScenePainter(kind: 1),
                        accent: const Color(0xFFFFD477),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(adapter: TerritoriosAdapter()),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'mansao-13',
                        index: 17,
                        eyebrow: 'INVESTIGAÇÃO  /  DEDUÇÃO',
                        title: 'Mansão 13',
                        detail:
                            'Um caso impossível. Cartas, suspeitos e segredos.',
                        players: '3–6 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF342B4F),
                          Color(0xFF67405E),
                          Color(0xFF9B6457),
                        ],
                        painter: _BoardGameScenePainter(kind: 2),
                        accent: const Color(0xFFFFD477),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(adapter: Mansao13Adapter()),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'perfil-secreto',
                        index: 18,
                        eyebrow: 'CONHECIMENTO  /  PISTAS',
                        title: 'Perfil Secreto',
                        detail: 'Leia as pistas. Descubra quem está por trás do mistério.',
                        players: '2–8 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF4A3568),
                          Color(0xFF7B4D91),
                          Color(0xFFB36B83),
                        ],
                        painter: _BoardGameScenePainter(kind: 3),
                        accent: const Color(0xFFEBC7FF),
                        onTap: () => _showGameModePicker(
                          context,
                          gameTitle: 'Perfil Secreto',
                          soloScreen: const SoloProfileScreen(),
                          multiplayerScreen: MultiplayerEntryScreen(
                            adapter: PerfilSecretoAdapter(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'imperio-urbano',
                        index: 19,
                        eyebrow: 'ECONOMIA  /  NEGÓCIOS',
                        title: 'Império Urbano',
                        detail: 'Construa seu império, propriedade por propriedade.',
                        players: '2–6 JOGADORES',
                        height: 225,
                        colors: const [
                          Color(0xFF68411F),
                          Color(0xFF9A632B),
                          Color(0xFFB68B49),
                        ],
                        painter: _BoardGameScenePainter(kind: 4),
                        accent: const Color(0xFFFFE08A),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(
                            adapter: ImperioUrbanoAdapter(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'grande-expedicao',
                        index: 20,
                        eyebrow: 'AVENTURA  /  COOPERAÇÃO',
                        title: 'A Grande Expedição',
                        detail: 'Explore ruínas antigas e atravesse o desconhecido.',
                        players: '2–6 JOGADORES · COOPERATIVO',
                        height: 225,
                        colors: const [
                          Color(0xFF1D574D),
                          Color(0xFF367A62),
                          Color(0xFF9B8751),
                        ],
                        painter: _BoardGameScenePainter(kind: 5),
                        accent: const Color(0xFFFFD477),
                        onTap: () => _open(
                          context,
                          MultiplayerEntryScreen(
                            adapter: GrandeExpedicaoAdapter(),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'cronicas-valedorn',
                        index: 21,
                        eyebrow: 'AVENTURA  /  RPG',
                        title: 'Crônicas de\nValedorn',
                        detail: 'Uma história em 5 capítulos: escolhas, aliados e batalhas.',
                        players: 'JOGO INDIVIDUAL',
                        height: 225,
                        colors: const [
                          Color(0xFF282E63),
                          Color(0xFF5B4B91),
                          Color(0xFF9B638F),
                        ],
                        painter: _BoardGameScenePainter(kind: 0),
                        accent: const Color(0xFFE7C5FF),
                        onTap: () => _open(context, const SoloRpgScreen()),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'memoria',
                        index: 22,
                        eyebrow: 'MEMÓRIA  /  RACIOCÍNIO',
                        title: 'Memória',
                        detail:
                            'Encontre os pares e tente superar seu recorde.',
                        players: 'JOGO INDIVIDUAL',
                        height: 225,
                        colors: const [
                          Color(0xFF126B68),
                          Color(0xFF269A91),
                          Color(0xFF3F718B),
                        ],
                        painter: _StopPosterPainter(),
                        accent: const Color(0xFFBDF8E7),
                        onTap: () => _open(context, const SoloMemoryScreen()),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'dossie-vespera',
                        index: 23,
                        eyebrow: 'INVESTIGAÇÃO  /  DEDUÇÃO',
                        title: 'Dossiê Véspera',
                        detail: 'Cruze depoimentos e evidências para resolver o caso.',
                        players: 'CAMPANHA SOLO',
                        height: 225,
                        colors: const [
                          Color(0xFF3A2C46),
                          Color(0xFF75505C),
                          Color(0xFFB17A59),
                        ],
                        painter: _BoardGameScenePainter(kind: 2),
                        accent: const Color(0xFFE9C58F),
                        onTap: () => _open(
                          context,
                          soloCampaignPage(SoloCampaignKind.dossier),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'linha-de-ruptura',
                        index: 24,
                        eyebrow: 'SOBREVIVÊNCIA  /  RECURSOS',
                        title: 'Linha de Ruptura',
                        detail:
                            'Gerencie recursos e resista em uma região remota.',
                        players: 'CAMPANHA SOLO',
                        height: 225,
                        colors: const [
                          Color(0xFF174C4A),
                          Color(0xFF287B68),
                          Color(0xFF9B8751),
                        ],
                        painter: _BoardGameScenePainter(kind: 5),
                        accent: const Color(0xFFBDE6C7),
                        onTap: () => _open(
                          context,
                          soloCampaignPage(SoloCampaignKind.expedition),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _GamePoster(
                        guideSlug: 'conselho-de-ferro',
                        index: 25,
                        eyebrow: 'ESTRATÉGIA  /  POLÍTICA',
                        title: 'Conselho de Ferro',
                        detail: 'Governe uma Coroa em crise e enfrente suas consequências.',
                        players: 'CAMPANHA SOLO',
                        height: 225,
                        colors: const [
                          Color(0xFF4A3433),
                          Color(0xFF80534A),
                          Color(0xFFB58C5A),
                        ],
                        painter: _BoardGameScenePainter(kind: 1),
                        accent: const Color(0xFFFFD69A),
                        onTap: () => _open(
                          context,
                          soloCampaignPage(SoloCampaignKind.council),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const SizedBox(height: 19),
                      Material(
                        color: TurmoraColors.paper,
                        borderRadius: BorderRadius.circular(22),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: () => _open(context, const JoinRoomScreen()),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
                            child: Row(
                              children: [
                                Container(
                                  width: 43,
                                  height: 43,
                                  decoration: BoxDecoration(
                                    color: TurmoraColors.ink,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.qr_code_scanner,
                                    color: TurmoraColors.yellow,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Já tem uma sala?',
                                        style: TextStyle(
                                          color: TurmoraColors.ink,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Entre pelo QR code ou código da sala',
                                        style: TextStyle(
                                          color: Color(0xFF655C75),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward,
                                  color: TurmoraColors.ink,
                                  size: 22,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const _PlayTogetherStrip(),
                    ],
                  ),
                ),
              ),
            ),
            // Barra flutuante: aparece ao rolar a vitrine e some no
            // topo, sem ocupar faixa fixa da tela.
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: SafeArea(
                top: false,
                child: IgnorePointer(
                  ignoring: !_showFloatingBar,
                  child: AnimatedSlide(
                    offset: _showFloatingBar
                        ? Offset.zero
                        : const Offset(0, 1.6),
                    duration: TurmoraMotion.swap,
                    curve: TurmoraMotion.curve,
                    child: AnimatedOpacity(
                      opacity: _showFloatingBar ? 1 : 0,
                      duration: TurmoraMotion.micro,
                      child: _CatalogFloatingBar(
                        onJoin: () => _open(context, const JoinRoomScreen()),
                        onDownload: _showDownloadQr,
                        onTop: () => _scrollController.animateTo(
                          0,
                          duration: TurmoraMotion.page,
                          curve: TurmoraMotion.curve,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ações sempre ao alcance do polegar enquanto a vitrine rola:
/// entrar numa sala, compartilhar o app e voltar ao topo.
class _CatalogFloatingBar extends StatelessWidget {
  const _CatalogFloatingBar({
    required this.onJoin,
    required this.onDownload,
    required this.onTop,
  });

  final VoidCallback onJoin;
  final VoidCallback onDownload;
  final VoidCallback onTop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: TurmoraColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: TurmoraColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.38),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TurmoraPressable(
              child: Material(
                color: TurmoraColors.paper,
                borderRadius: BorderRadius.circular(17),
                child: InkWell(
                  borderRadius: BorderRadius.circular(17),
                  onTap: onJoin,
                  child: const SizedBox(
                    height: 48,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.qr_code_scanner,
                          color: TurmoraColors.ink,
                          size: 19,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Entrar na sala',
                          style: TextStyle(
                            color: TurmoraColors.ink,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _FloatingBarIcon(
            icon: Icons.qr_code_2_rounded,
            tooltip: 'Baixar o aplicativo',
            onTap: onDownload,
          ),
          const SizedBox(width: 8),
          _FloatingBarIcon(
            icon: Icons.arrow_upward_rounded,
            tooltip: 'Voltar ao topo',
            onTap: onTop,
          ),
        ],
      ),
    );
  }
}

class _FloatingBarIcon extends StatelessWidget {
  const _FloatingBarIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: TurmoraPressable(
        scale: 0.92,
        child: Material(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(17),
          child: InkWell(
            borderRadius: BorderRadius.circular(17),
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(icon, color: TurmoraColors.paper, size: 20),
            ),
          ),
        ),
      ),
    );
  }
}

class _GameModeChoice extends StatelessWidget {
  const _GameModeChoice({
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
    return TurmoraPressable(
      child: Material(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: accent.withValues(alpha: 0.36)),
            ),
            child: Row(
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: accent, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 10,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_rounded, color: accent, size: 19),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Capas ilustradas por jogo (integração da revisão jogo a jogo).
/// Jogos sem capa própria continuam com o pôster pintado em código.
const _coverBySlug = <String, String>{
  'cidade-dorme': 'assets/images/cidade-dorme/capa.webp',
  'ultima-palavra': 'assets/images/complete-frase/capa.webp',
  'quiz-em-equipe': 'assets/images/quiz/capa.webp',
  'quiz-classico': 'assets/images/quiz/capa.webp',
  'mimica-relampago': 'assets/images/mimica-relampago/capa.webp',
  'stop-da-turma': 'assets/images/stop-da-turma/capa.webp',
  'desenho-relampago': 'assets/images/desenho-relampago/capa.webp',
  'infiltrado': 'assets/images/infiltrado/capa.webp',
};

/// Vídeo de abertura por jogo, exibido uma vez ao abrir o jogo pelo
/// catálogo (pulável ao toque, com reserva para a capa).
const _openingVideoBySlug = <String, String>{
  'cidade-dorme': 'assets/videos/cidade-dorme/abertura.mp4',
  'quiz-em-equipe': 'assets/videos/quiz/abertura.mp4',
  'quiz-classico': 'assets/videos/quiz/abertura.mp4',
  'mimica-relampago': 'assets/videos/mimica-relampago/abertura.mp4',
  'stop-da-turma': 'assets/videos/stop-da-turma/abertura.mp4',
  'desenho-relampago': 'assets/videos/desenho-relampago/abertura.mp4',
  'infiltrado': 'assets/videos/infiltrado/abertura.mp4',
};

class _GamePoster extends StatefulWidget {
  const _GamePoster({
    this.index = 0,
    required this.guideSlug,
    required this.eyebrow,
    required this.title,
    required this.detail,
    required this.players,
    required this.height,
    required this.colors,
    required this.painter,
    required this.accent,
    required this.onTap,
  });

  final int index;
  final String guideSlug;
  final String eyebrow;
  final String title;
  final String detail;
  final String players;
  final double height;
  final List<Color> colors;
  final CustomPainter painter;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_GamePoster> createState() => _GamePosterState();
}

class _GamePosterState extends State<_GamePoster> {
  bool _pressed = false;
  bool _opening = false;

  Future<void> _handleTap() async {
    if (_opening) return;
    _opening = true;
    // Vinheta de abertura do programa: o Turi apresenta o jogo (com o
    // vídeo/capa quando existirem), curta e pulável ao toque.
    await showHostOpening(
      context,
      slug: widget.guideSlug,
      gameTitle: widget.title.replaceAll('\n', ' '),
      eyebrow: widget.eyebrow,
      accent: widget.accent,
      colors: widget.colors,
      videoAsset: _openingVideoBySlug[widget.guideSlug],
      posterAsset: _coverBySlug[widget.guideSlug],
    );
    _opening = false;
    // Clima sonoro próprio do jogo enquanto a tela dele estiver aberta;
    // ao voltar, o _open retoma o tema do catálogo.
    ServicoDeSom.instancia.tocarAmbiente(
      climaParaJogo(widget.title.replaceAll('\n', ' ')),
    );
    if (mounted) widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final eyebrow = widget.eyebrow;
    final title = widget.title;
    final detail = widget.detail;
    final players = widget.players;
    final height = widget.height;
    final colors = widget.colors;
    final painter = widget.painter;
    final accent = widget.accent;
    final guide = gameGuideBySlug(widget.guideSlug);
    final radius = BorderRadius.circular(28);
    return TurmoraEntrance(
      index: widget.index,
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: Material(
          color: colors.first,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            splashColor: accent.withValues(alpha: 0.22),
            highlightColor: Colors.white.withValues(alpha: 0.06),
            onTap: _handleTap,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 22,
                    offset: const Offset(0, 11),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_coverBySlug[widget.guideSlug] != null) ...[
                      Image.asset(
                        _coverBySlug[widget.guideSlug]!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            CustomPaint(painter: painter),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x22000000),
                              Color(0x00000000),
                              Color(0x99000000),
                            ],
                            stops: [0, 0.45, 1],
                          ),
                        ),
                      ),
                    ] else
                      CustomPaint(painter: painter),
                    Positioned(
                      top: 16,
                      left: 17,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Text(
                          eyebrow,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 18,
                      right: 94,
                      bottom: 18,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              height: 0.98,
                              letterSpacing: -0.8,
                              shadows: [
                                Shadow(
                                  color: Color(0x55000000),
                                  blurRadius: 12,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              players,
                              style: const TextStyle(
                                color: Color(0xFF20143A),
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (guide != null)
                      Positioned(
                        top: 14,
                        right: 14,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(99),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(99),
                            onTap: () => showGameGuide(
                              context,
                              guide,
                              colors: colors,
                              accent: accent,
                              onPlay: _handleTap,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    color: Colors.white,
                                    size: 13,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'Como jogar',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: 17,
                      bottom: 18,
                      child: AnimatedSlide(
                        offset: _pressed ? const Offset(0.14, 0) : Offset.zero,
                        duration: TurmoraMotion.press,
                        curve: Curves.easeOut,
                        child: Container(
                          width: 49,
                          height: 49,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.arrow_forward,
                            color: Color(0xFF21183E),
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayTogetherStrip extends StatelessWidget {
  const _PlayTogetherStrip();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 82,
          height: 42,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 3,
                child: _MiniPhone(color: TurmoraColors.blue),
              ),
              Positioned(
                left: 27,
                top: 0,
                child: _MiniPhone(color: TurmoraColors.coral),
              ),
              Positioned(
                left: 54,
                top: 3,
                child: _MiniPhone(color: TurmoraColors.mint),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'UMA TELA PARA CADA PESSOA',
                style: TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Todo mundo participa pelo próprio celular.',
                style: TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 11,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniPhone extends StatelessWidget {
  const _MiniPhone({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 39,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: TurmoraColors.paper, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x50000000),
            blurRadius: 5,
            offset: Offset(1, 3),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: TurmoraColors.ink.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: 8,
            height: 2,
            margin: const EdgeInsets.only(bottom: 3),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cidade vista de cima, com lua grande, janelas acesas e silhuetas.
class _NightCityPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..isAntiAlias = true;

    paint.color = const Color(0xFFFFD96A).withValues(alpha: 0.95);
    canvas.drawCircle(Offset(w * 0.78, h * 0.29), 42, paint);
    paint.color = const Color(0xFF293A7A);
    canvas.drawCircle(Offset(w * 0.80, h * 0.25), 42, paint);

    paint.color = Colors.white.withValues(alpha: 0.8);
    for (var i = 0; i < 22; i++) {
      final x = (i * 67.0 + 29) % w;
      final y = (i * 37.0 + 23) % (h * 0.52);
      canvas.drawCircle(Offset(x, y), i % 3 == 0 ? 1.7 : 1.0, paint);
    }

    final buildings = [
      Rect.fromLTWH(w * 0.51, h * 0.48, w * 0.16, h * 0.42),
      Rect.fromLTWH(w * 0.67, h * 0.38, w * 0.18, h * 0.52),
      Rect.fromLTWH(w * 0.84, h * 0.54, w * 0.18, h * 0.36),
      Rect.fromLTWH(w * 0.42, h * 0.62, w * 0.12, h * 0.28),
    ];
    final buildingColors = [
      const Color(0xFF111B43),
      const Color(0xFF18234F),
      const Color(0xFF101A3D),
      const Color(0xFF20295B),
    ];
    for (var i = 0; i < buildings.length; i++) {
      paint.color = buildingColors[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(buildings[i], const Radius.circular(5)),
        paint,
      );
      final rect = buildings[i];
      paint.color = const Color(0xFFFFD66B).withValues(alpha: 0.85);
      for (var row = 0; row < 4; row++) {
        for (var col = 0; col < 2; col++) {
          final x = rect.left + 9 + col * 15;
          final y = rect.top + 13 + row * 18;
          if (x < rect.right - 5 && y < rect.bottom - 5) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, 5, 8),
                const Radius.circular(1),
              ),
              paint,
            );
          }
        }
      }
    }

    paint.color = const Color(0xFF0D1432);
    final hill = Path()
      ..moveTo(0, h * 0.88)
      ..quadraticBezierTo(w * 0.35, h * 0.72, w * 0.61, h * 0.88)
      ..quadraticBezierTo(w * 0.82, h * 0.98, w, h * 0.81)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill, paint);

    final figures = [
      Offset(w * 0.71, h * 0.77),
      Offset(w * 0.85, h * 0.79),
      Offset(w * 0.93, h * 0.77),
    ];
    final figureColors = [
      TurmoraColors.coral,
      TurmoraColors.yellow,
      TurmoraColors.mint,
    ];
    for (var i = 0; i < figures.length; i++) {
      final p = figures[i];
      paint.color = figureColors[i];
      canvas.drawCircle(p.translate(0, -9), 5, paint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: p.translate(0, 4), width: 12, height: 20),
          const Radius.circular(5),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Balões gráficos em camadas para a experiência de completar frases.
class _PhraseBubblesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    final w = size.width;
    final h = size.height;

    canvas.save();
    canvas.translate(w * 0.72, h * 0.37);
    canvas.rotate(-0.11);
    paint.color = const Color(0xFFFFD65A);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-66, -46, 134, 74),
        const Radius.circular(18),
      ),
      paint,
    );
    final tailOne = Path()
      ..moveTo(18, 25)
      ..lineTo(46, 52)
      ..lineTo(42, 18)
      ..close();
    canvas.drawPath(tailOne, paint);
    paint.color = const Color(0xFF43204F);
    canvas.drawCircle(const Offset(-30, -10), 5, paint);
    canvas.drawCircle(const Offset(-6, -10), 5, paint);
    canvas.drawCircle(const Offset(18, -10), 5, paint);
    canvas.restore();

    canvas.save();
    canvas.translate(w * 0.88, h * 0.68);
    canvas.rotate(0.12);
    paint.color = const Color(0xFF34205A);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-60, -32, 120, 65),
        const Radius.circular(18),
      ),
      paint,
    );
    final tailTwo = Path()
      ..moveTo(-24, 25)
      ..lineTo(-43, 47)
      ..lineTo(-3, 27)
      ..close();
    canvas.drawPath(tailTwo, paint);
    paint.color = const Color(0xFFFFF5E5);
    for (var i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-35 + i * 24, -4, 14, 7),
          const Radius.circular(4),
        ),
        paint,
      );
    }
    canvas.restore();

    paint.color = const Color(0xFFFFF5E5).withValues(alpha: 0.22);
    canvas.drawCircle(Offset(w * 0.96, h * 0.14), 30, paint);
    paint.color = const Color(0xFFFFD65A).withValues(alpha: 0.8);
    canvas.drawCircle(Offset(w * 0.56, h * 0.22), 4, paint);
    canvas.drawCircle(Offset(w * 0.94, h * 0.46), 3, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SintoniaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    final centerY = size.height * 0.42;
    final left = Offset(size.width * 0.69, centerY);
    final right = Offset(size.width * 0.9, centerY);
    paint
      ..color = const Color(0xFFFFD66B).withValues(alpha: 0.8)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(left, right, paint);
    paint.style = PaintingStyle.fill;
    paint.color = const Color(0xFFFFD66B);
    canvas.drawCircle(left, 31, paint);
    paint.color = const Color(0xFFBDF8E7);
    canvas.drawCircle(right, 31, paint);
    paint.color = const Color(0xFF087D86);
    canvas.drawCircle(left, 12, paint);
    canvas.drawCircle(right, 12, paint);
    paint.color = Colors.white.withValues(alpha: 0.7);
    canvas.drawCircle(Offset(size.width * 0.83, size.height * 0.19), 4, paint);
    canvas.drawCircle(Offset(size.width * 0.97, size.height * 0.57), 3, paint);
    paint
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(Offset(size.width * 0.81, size.height * 0.42), 65, paint);
    canvas.drawCircle(Offset(size.width * 0.81, size.height * 0.42), 80, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PistasPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    canvas.save();
    canvas.translate(size.width * 0.82, size.height * 0.39);
    canvas.rotate(-0.12);
    paint.color = const Color(0xFFFFD078);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-62, -48, 105, 112),
        const Radius.circular(14),
      ),
      paint,
    );
    paint.color = const Color(0xFF8A3C56);
    for (var i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-45, -24 + i * 20, 65, 5),
          const Radius.circular(3),
        ),
        paint,
      );
    }
    paint
      ..color = const Color(0xFF241A30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;
    canvas.drawCircle(const Offset(30, 22), 32, paint);
    paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xFF241A30)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(53, 46), const Offset(82, 75), paint);
    canvas.restore();
    paint.color = const Color(0xFFFFF2DD).withValues(alpha: 0.75);
    canvas.drawCircle(Offset(size.width * 0.63, size.height * 0.17), 4, paint);
    canvas.drawCircle(Offset(size.width * 0.96, size.height * 0.72), 3, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _QuizGroupPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = true;
    final w = size.width;
    final h = size.height;
    p.color = Colors.white.withValues(alpha: 0.12);
    canvas.drawCircle(Offset(w * 0.83, h * 0.34), 76, p);
    canvas.save();
    canvas.translate(w * 0.77, h * 0.43);
    canvas.rotate(-0.12);
    p.color = const Color(0xFFFFF1D5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-73, -54, 120, 91),
        const Radius.circular(12),
      ),
      p,
    );
    p.color = const Color(0xFF8C471F);
    for (var i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-55, -34 + i * 20, 76, 6),
          const Radius.circular(3),
        ),
        p,
      );
    }
    p.color = const Color(0xFFE28B31);
    canvas.drawCircle(const Offset(47, -20), 19, p);
    p.color = const Color(0xFF3D2858);
    canvas.drawCircle(const Offset(47, -20), 8, p);
    canvas.restore();
    p.color = const Color(0xFFFFD66B);
    canvas.drawCircle(Offset(w * 0.91, h * 0.18), 7, p);
    canvas.drawCircle(Offset(w * 0.62, h * 0.75), 4, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MimePosterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = true;
    final center = Offset(size.width * 0.79, size.height * 0.47);
    p.color = const Color(0xFFFFD66B);
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(-33, 0), width: 67, height: 91),
      p,
    );
    p.color = const Color(0xFF3C1C54);
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(-47, -9), width: 19, height: 12),
      p,
    );
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(-18, -9), width: 19, height: 12),
      p,
    );
    p
      ..color = const Color(0xFF3C1C54)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: center.translate(-32, 17), width: 35, height: 24),
      0.15,
      2.8,
      false,
      p,
    );
    p
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFFFD66B);
    canvas.drawCircle(center.translate(43, -33), 18, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center.translate(43, 5), width: 38, height: 54),
        const Radius.circular(16),
      ),
      p,
    );
    p.color = const Color(0xFF3C1C54);
    canvas.drawCircle(center.translate(38, -36), 2.5, p);
    canvas.drawCircle(center.translate(49, -36), 2.5, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StopPosterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = true;
    final centers = [
      Offset(size.width * 0.69, size.height * 0.45),
      Offset(size.width * 0.86, size.height * 0.34),
      Offset(size.width * 0.84, size.height * 0.67),
    ];
    final colors = [
      const Color(0xFFFFD66B),
      const Color(0xFFFFF1D5),
      const Color(0xFFB9F18B),
    ];
    const letters = ['S', 'T', 'P'];
    for (var i = 0; i < centers.length; i++) {
      canvas.save();
      canvas.translate(centers[i].dx, centers[i].dy);
      canvas.rotate((i - 1) * 0.12);
      p.color = const Color(0x44000000);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-29, -31, 62, 66),
          const Radius.circular(10),
        ),
        p,
      );
      p.color = colors[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-34, -36, 62, 66),
          const Radius.circular(10),
        ),
        p,
      );
      final text = TextPainter(
        text: TextSpan(
          text: letters[i],
          style: const TextStyle(
            color: Color(0xFF164B43),
            fontSize: 37,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(-text.width / 2 - 3, -text.height / 2 - 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DrawingPosterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..isAntiAlias = true
      ..color = const Color(0xFFFFF5E6)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(size.width * 0.64, size.height * 0.63)
      ..cubicTo(
        size.width * 0.70,
        size.height * 0.27,
        size.width * 0.88,
        size.height * 0.23,
        size.width * 0.89,
        size.height * 0.50,
      )
      ..cubicTo(
        size.width * 0.92,
        size.height * 0.75,
        size.width * 0.69,
        size.height * 0.81,
        size.width * 0.64,
        size.height * 0.63,
      );
    canvas.drawPath(path, p);
    p
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFFFD66B);
    canvas.drawCircle(Offset(size.width * 0.68, size.height * 0.24), 12, p);
    p.color = const Color(0xFFB9D8FF);
    canvas.drawCircle(Offset(size.width * 0.93, size.height * 0.70), 9, p);
    p.color = const Color(0xFFFF8B68);
    canvas.drawCircle(Offset(size.width * 0.55, size.height * 0.78), 7, p);
    p
      ..color = const Color(0xFFFFF5E6)
      ..strokeWidth = 9
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(size.width * 0.81, size.height * 0.62),
      Offset(size.width * 0.95, size.height * 0.86),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TelephonePosterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = true;
    final centers = [
      Offset(size.width * 0.68, size.height * 0.40),
      Offset(size.width * 0.82, size.height * 0.57),
      Offset(size.width * 0.91, size.height * 0.34),
    ];
    final colors = [
      const Color(0xFFFFD66B),
      const Color(0xFFB9F18B),
      const Color(0xFFE7B7FF),
    ];
    for (var i = 0; i < centers.length; i++) {
      p.color = colors[i];
      canvas.save();
      canvas.translate(centers[i].dx, centers[i].dy);
      canvas.rotate((i - 1) * 0.16);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-28, -35, 57, 70),
          const Radius.circular(12),
        ),
        p,
      );
      p.color = const Color(0xFF34245D);
      for (var line = 0; line < 3; line++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(-17, -17 + line * 14, 33, 5),
            const Radius.circular(3),
          ),
          p,
        );
      }
      canvas.restore();
    }
    p
      ..color = const Color(0xFFFFF5E6)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(centers[0], centers[1], p);
    canvas.drawLine(centers[1], centers[2], p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _InfiltradoPosterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = true;
    final center = Offset(size.width * 0.82, size.height * 0.48);
    p.color = const Color(0xFFFFD66B);
    canvas.drawCircle(center, 44, p);
    p.color = const Color(0xFF54274F);
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(-14, 0), width: 14, height: 20),
      p,
    );
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(14, 0), width: 14, height: 20),
      p,
    );
    p.color = const Color(0xFF21183E);
    canvas.drawCircle(center.translate(-14, 0), 5, p);
    canvas.drawCircle(center.translate(14, 0), 5, p);
    p.color = Colors.white.withValues(alpha: 0.18);
    canvas.drawCircle(center.translate(0, 0), 58, p);
    p
      ..color = const Color(0xFFFFD66B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 65),
      -2.5,
      1.4,
      false,
      p,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 65),
      0.8,
      1.3,
      false,
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CountPosterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = true;
    final centers = [
      Offset(size.width * 0.66, size.height * 0.42),
      Offset(size.width * 0.83, size.height * 0.42),
      Offset(size.width * 0.92, size.height * 0.68),
    ];
    const labels = ['1', '2', '3'];
    final colors = [
      const Color(0xFFBDF8E7),
      const Color(0xFFFFD66B),
      const Color(0xFFFFF5E6),
    ];
    for (var i = 0; i < centers.length; i++) {
      p.color = colors[i];
      canvas.drawCircle(centers[i], 28, p);
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(
            color: Color(0xFF164E67),
            fontSize: 28,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, centers[i] - Offset(tp.width / 2, tp.height / 2));
    }
    p
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(size.width * 0.81, size.height * 0.48),
        width: 185,
        height: 155,
      ),
      -2.7,
      2.7,
      false,
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StoryPosterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = true;
    canvas.save();
    canvas.translate(size.width * 0.79, size.height * 0.45);
    canvas.rotate(-0.1);
    p.color = const Color(0xFFFFF5E6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-70, -55, 124, 100),
        const Radius.circular(13),
      ),
      p,
    );
    p.color = const Color(0xFF50366E);
    for (var i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-54, -34 + i * 19, 90 - i * 8, 5),
          const Radius.circular(3),
        ),
        p,
      );
    }
    canvas.restore();
    p.color = const Color(0xFFE7B7FF);
    canvas.drawCircle(Offset(size.width * 0.91, size.height * 0.17), 7, p);
    p.color = const Color(0xFFFFD66B);
    canvas.drawCircle(Offset(size.width * 0.62, size.height * 0.72), 5, p);
    p
      ..color = Colors.white.withValues(alpha: 0.65)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(size.width * 0.65, size.height * 0.27)
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.1,
        size.width * 0.94,
        size.height * 0.36,
      );
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BoardGameScenePainter extends CustomPainter {
  _BoardGameScenePainter({required this.kind});
  final int kind;

  void _hero(
    Canvas canvas,
    Offset point,
    Color outfit,
    Color skin, {
    double scale = 1,
    bool cloak = false,
  }) {
    final p = Paint()..isAntiAlias = true;
    p.color = const Color(0x29000000);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(point.dx, point.dy + 42 * scale),
        width: 42 * scale,
        height: 9 * scale,
      ),
      p,
    );
    if (cloak) {
      p.color = outfit.withValues(alpha: .65);
      final cape = Path()
        ..moveTo(point.dx - 12 * scale, point.dy + 5 * scale)
        ..lineTo(point.dx + 13 * scale, point.dy + 5 * scale)
        ..lineTo(point.dx + 25 * scale, point.dy + 41 * scale)
        ..lineTo(point.dx - 23 * scale, point.dy + 41 * scale)
        ..close();
      canvas.drawPath(cape, p);
    }
    p.color = outfit;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(point.dx, point.dy + 22 * scale),
          width: 29 * scale,
          height: 35 * scale,
        ),
        Radius.circular(8 * scale),
      ),
      p,
    );
    p.strokeWidth = 6 * scale;
    p.strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(point.dx - 9 * scale, point.dy + 33 * scale),
      Offset(point.dx - 14 * scale, point.dy + 50 * scale),
      p,
    );
    canvas.drawLine(
      Offset(point.dx + 9 * scale, point.dy + 33 * scale),
      Offset(point.dx + 14 * scale, point.dy + 50 * scale),
      p,
    );
    canvas.drawLine(
      Offset(point.dx - 11 * scale, point.dy + 12 * scale),
      Offset(point.dx - 22 * scale, point.dy + 27 * scale),
      p,
    );
    canvas.drawLine(
      Offset(point.dx + 11 * scale, point.dy + 12 * scale),
      Offset(point.dx + 22 * scale, point.dy + 21 * scale),
      p,
    );
    p.color = skin;
    canvas.drawCircle(point, 8 * scale, p);
    p.color = const Color(0xFF493442);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(point.dx, point.dy - 3 * scale),
        width: 20 * scale,
        height: 14 * scale,
      ),
      3.1,
      3.2,
      false,
      Paint()
        ..color = p.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * scale,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final cx = w * .78, cy = h * .42;
    final p = Paint()..isAntiAlias = true;
    p.color = Colors.white.withValues(alpha: .08);
    canvas.drawCircle(Offset(cx, cy), 82, p);
    canvas.drawCircle(
      Offset(cx, cy),
      60,
      Paint()..color = Colors.white.withValues(alpha: .045),
    );

    if (kind == 0) {
      p.color = const Color(0xFF101D3C);
      for (var i = 0; i < 4; i++) {
        final x = w * (.55 + i * .105);
        final bh = h * (.26 + (i % 2) * .13);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, h * .66 - bh, w * .09, bh),
            const Radius.circular(5),
          ),
          p,
        );
        for (var row = 0; row < 3; row++) {
          canvas.drawRect(
            Rect.fromLTWH(x + 7 + (row % 2) * 9, h * .5 + row * 13, 4, 5),
            Paint()..color = const Color(0xFFFFD477),
          );
        }
      }
      _hero(
        canvas,
        Offset(w * .76, h * .34),
        const Color(0xFFE0B85C),
        const Color(0xFFE6B995),
        scale: .9,
      );
      _hero(
        canvas,
        Offset(w * .94, h * .51),
        const Color(0xFF344B73),
        const Color(0xFFC99A7E),
        scale: .68,
        cloak: true,
      );
      p.color = const Color(0xFFFFD477);
      canvas.drawCircle(Offset(w * .9, h * .2), 17, p);
      canvas.drawCircle(
        Offset(w * .91, h * .18),
        17,
        Paint()..color = const Color(0xFF304A79),
      );
      p
        ..color = const Color(0xFFFFD477)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(w * .7, h * .72), radius: 22),
        .2,
        2.5,
        false,
        p,
      );
    } else if (kind == 1) {
      final map = Path()
        ..moveTo(w * .56, h * .3)
        ..lineTo(w * .73, h * .15)
        ..lineTo(w * .93, h * .28)
        ..lineTo(w * .99, h * .56)
        ..lineTo(w * .81, h * .83)
        ..lineTo(w * .62, h * .73)
        ..lineTo(w * .51, h * .51)
        ..close();
      canvas.drawPath(
        map,
        Paint()..color = const Color(0xFFB6A16A).withValues(alpha: .75),
      );
      p
        ..color = const Color(0xFF356A59)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      for (var i = 0; i < 3; i++) {
        canvas.drawLine(
          Offset(w * (.62 + i * .1), h * .28),
          Offset(w * (.58 + i * .12), h * .68),
          p,
        );
      }
      p.style = PaintingStyle.fill;
      _hero(
        canvas,
        Offset(w * .77, h * .34),
        const Color(0xFFB54D42),
        const Color(0xFFDBAF88),
        scale: .88,
        cloak: true,
      );
      p.color = const Color(0xFFFFD477);
      canvas.drawLine(
        Offset(w * .9, h * .45),
        Offset(w * .95, h * .12),
        p..strokeWidth = 3,
      );
      final flag = Path()
        ..moveTo(w * .95, h * .12)
        ..lineTo(w * .99, h * .17)
        ..lineTo(w * .95, h * .23)
        ..close();
      canvas.drawPath(flag, Paint()..color = const Color(0xFFD35E4E));
    } else if (kind == 2) {
      final mansion = Path()
        ..moveTo(w * .54, h * .45)
        ..lineTo(w * .76, h * .18)
        ..lineTo(w * .97, h * .45)
        ..lineTo(w * .94, h * .84)
        ..lineTo(w * .57, h * .84)
        ..close();
      canvas.drawPath(mansion, Paint()..color = const Color(0xFF261F39));
      p.color = const Color(0xFFD5B982);
      canvas.drawRect(Rect.fromLTWH(w * .71, h * .56, w * .08, h * .28), p);
      for (var i = 0; i < 3; i++) {
        canvas.drawRect(
          Rect.fromLTWH(w * (.62 + i * .1), h * .48, w * .04, h * .08),
          Paint()..color = const Color(0xFFFFD477),
        );
      }
      _hero(
        canvas,
        Offset(w * .79, h * .37),
        const Color(0xFF4E627C),
        const Color(0xFFE3BA99),
        scale: .8,
        cloak: true,
      );
      p
        ..color = const Color(0xFFFFE6A9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5;
      canvas.drawCircle(Offset(w * .95, h * .64), 18, p);
      canvas.drawLine(Offset(w * .96, h * .78), Offset(w * .99, h * .87), p);
    } else if (kind == 3) {
      p.color = const Color(0xFFFFE9C8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * .64, h * .22, w * .28, h * .53),
          const Radius.circular(10),
        ),
        p,
      );
      p.color = const Color(0xFF684B78);
      for (var i = 0; i < 4; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              w * .68,
              h * (.32 + i * .09),
              w * (.19 - i * .015),
              4,
            ),
            const Radius.circular(3),
          ),
          p,
        );
      }
      _hero(
        canvas,
        Offset(w * .77, h * .46),
        const Color(0xFF9B5C8E),
        const Color(0xFFDAAB8A),
        scale: .68,
      );
      p
        ..color = const Color(0xFFFFE9C8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(Offset(w * .92, h * .43), 21, p);
      canvas.drawLine(Offset(w * .94, h * .59), Offset(w * .99, h * .68), p);
      canvas.drawCircle(
        Offset(w * .91, h * .2),
        7,
        Paint()..color = const Color(0xFFFFD477),
      );
      canvas.drawCircle(
        Offset(w * .59, h * .63),
        6,
        Paint()..color = const Color(0xFF9FD3CF),
      );
    } else if (kind == 4) {
      for (var i = 0; i < 4; i++) {
        final x = w * (.55 + i * .105);
        final bh = h * (.27 + (i % 2) * .13);
        p.color = const Color(0xFF43301F);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, h * .82 - bh, w * .09, bh),
            const Radius.circular(4),
          ),
          p,
        );
        for (var row = 0; row < 3; row++) {
          canvas.drawRect(
            Rect.fromLTWH(
              x + 7 + (row % 2) * 9,
              h * .59 - bh * .1 + row * 13,
              4,
              5,
            ),
            Paint()..color = const Color(0xFFFFD477),
          );
        }
      }
      _hero(
        canvas,
        Offset(w * .78, h * .35),
        const Color(0xFF4F745F),
        const Color(0xFFE2B28B),
        scale: .78,
      );
      p.color = const Color(0xFFFFD477);
      canvas.drawCircle(Offset(w * .93, h * .65), 16, p);
      canvas.drawCircle(
        Offset(w * .93, h * .65),
        10,
        Paint()..color = const Color(0xFF9A632B),
      );
    } else if (kind == 5) {
      final mountain = Path()
        ..moveTo(w * .55, h * .66)
        ..lineTo(w * .73, h * .16)
        ..lineTo(w * .93, h * .66)
        ..close();
      canvas.drawPath(mountain, Paint()..color = const Color(0xFF1C433C));
      final snow = Path()
        ..moveTo(w * .69, h * .28)
        ..lineTo(w * .73, h * .16)
        ..lineTo(w * .78, h * .29)
        ..lineTo(w * .74, h * .26)
        ..close();
      canvas.drawPath(snow, Paint()..color = const Color(0xFFE5DCC6));
      p.color = const Color(0xFFB79A69);
      canvas.drawRect(Rect.fromLTWH(w * .81, h * .49, w * .15, h * .34), p);
      for (var i = 0; i < 3; i++) {
        final x = w * (.55 + i * .12);
        final tree = Path()
          ..moveTo(x, h * .75)
          ..lineTo(x + 12, h * .49)
          ..lineTo(x + 24, h * .75)
          ..close();
        canvas.drawPath(tree, Paint()..color = const Color(0xFF6E8B61));
      }
      _hero(
        canvas,
        Offset(w * .69, h * .39),
        const Color(0xFFB45B45),
        const Color(0xFFD9AA87),
        scale: .7,
        cloak: true,
      );
      _hero(
        canvas,
        Offset(w * .9, h * .45),
        const Color(0xFFD3A34D),
        const Color(0xFFCC9B7B),
        scale: .66,
      );
    } else {
      p.color = const Color(0xFF795637);
      canvas.drawLine(
        Offset(w * .62, h * .84),
        Offset(w * .62, h * .15),
        p
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(Offset(w * .62, h * .15), Offset(w * .9, h * .15), p);
      canvas.drawLine(Offset(w * .9, h * .15), Offset(w * .9, h * .25), p);
      p.color = const Color(0xFFE9DCC6);
      canvas.drawCircle(
        Offset(w * .9, h * .34),
        12,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      canvas.drawLine(
        Offset(w * .9, h * .46),
        Offset(w * .9, h * .64),
        p..style = PaintingStyle.stroke,
      );
      canvas.drawLine(Offset(w * .9, h * .5), Offset(w * .85, h * .59), p);
      canvas.drawLine(Offset(w * .9, h * .5), Offset(w * .95, h * .59), p);
      canvas.drawLine(Offset(w * .9, h * .64), Offset(w * .86, h * .75), p);
      canvas.drawLine(Offset(w * .9, h * .64), Offset(w * .94, h * .75), p);
      p
        ..color = const Color(0xFFFFD477)
        ..style = PaintingStyle.fill;
      for (var i = 0; i < 5; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * (.55 + i * .085), h * .72, 20, 24),
            const Radius.circular(4),
          ),
          p,
        );
      }
      _hero(
        canvas,
        Offset(w * .72, h * .38),
        const Color(0xFFB95D66),
        const Color(0xFFDDB08C),
        scale: .72,
        cloak: true,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BoardGameScenePainter oldDelegate) =>
      oldDelegate.kind != kind;
}
